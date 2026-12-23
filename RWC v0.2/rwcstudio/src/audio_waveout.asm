; -----------------------------------------------------------------------------
; GorkemMP3 v2.0 - Thread-safe Multi-buffered Windows PCM output + Volume + EQ
; Pure x86-64 NASM, Windows x64 ABI. No C runtime audio code.
;
; Features:
;   - Win32 CRITICAL_SECTION protects waveOut handle & headers across threads
;   - 8-buffer ring queue (8 x 4608-byte PCM slots) for gapless streaming
;   - Persistent hardware volume (waveOutSetVolume, 0..100%)
;   - Real-time 3-band SSE2 EQ (Flat / Bass+ / Vocal / Bright)
; -----------------------------------------------------------------------------

bits 64
default rel

global mp3_audio_init_lock
global mp3_audio_open
global mp3_audio_play_pcm
global mp3_audio_write_pcm
global mp3_audio_pause
global mp3_audio_resume
global mp3_audio_drain
global mp3_audio_wait
global mp3_audio_reset
global mp3_audio_close
global mp3_audio_set_volume
global mp3_audio_set_eq_mode

extern waveOutOpen
extern waveOutPrepareHeader
extern waveOutWrite
extern waveOutUnprepareHeader
extern waveOutPause
extern waveOutRestart
extern waveOutReset
extern waveOutClose
extern waveOutSetVolume
extern Sleep
extern InitializeCriticalSection
extern EnterCriticalSection
extern LeaveCriticalSection

%define WAVE_MAPPER             0xffffffff
%define WAVE_FORMAT_PCM         1
%define WHDR_DONE               0x0001
%define WHDR_PREPARED           0x0002
%define WAVEHDR_SIZE            48
%define NUM_BUFFERS             8
; 22/12/2026 - RWC Player - Google AI
;%define SLOT_BYTES             4608    ; 1152 samples * 2 channels * 2 bytes
%define SLOT_BYTES              8192    ; Supports 4096B (16-bit) and 8192B (8-bit->16-bit) RWC chunks

section .rdata
align 8
eq_alpha_low    dq 0.045
eq_alpha_mid    dq 0.28
eq_clamp_min    dq -32768.0
eq_clamp_max    dq 32767.0

; Gain tables (low, mid, high) for modes 0..3
eq_gain_low     dq 1.0, 1.85, 0.80, 1.00
eq_gain_mid     dq 1.0, 0.95, 1.55, 0.95
eq_gain_high    dq 1.0, 1.15, 1.25, 1.80

section .data
audio_vol_pct   dd 85                   ; default 85% volume
audio_eq_mode   dd 0                    ; 0=Flat, 1=Bass+, 2=Vocal, 3=Bright

section .bss
alignb 8
audio_cs:           resb 40
audio_cs_ready:     resd 1
alignb 8
audio_hwo:          resq 1
audio_format:       resb 18
alignb 4
audio_next_slot:    resd 1
audio_channels:     resd 1
alignb 8
audio_eq_lp_low:    resq 2              ; per-channel lowpass state
audio_eq_lp_mid:    resq 2              ; per-channel midpass state
alignb 8
audio_headers:      resb WAVEHDR_SIZE * NUM_BUFFERS
alignb 16
audio_slots:        resb SLOT_BYTES * NUM_BUFFERS

section .text

; void mp3_audio_init_lock(void)
mp3_audio_init_lock:
    sub rsp, 40
    cmp dword [rel audio_cs_ready], 1
    je .il_done
    lea rcx, [rel audio_cs]
    call InitializeCriticalSection
    mov dword [rel audio_cs_ready], 1
.il_done:
    add rsp, 40
    ret

audio_lock:
    sub rsp, 40
    cmp dword [rel audio_cs_ready], 1
    jne .al_done
    lea rcx, [rel audio_cs]
    call EnterCriticalSection
.al_done:
    add rsp, 40
    ret

audio_unlock:
    sub rsp, 40
    cmp dword [rel audio_cs_ready], 1
    jne .au_done
    lea rcx, [rel audio_cs]
    call LeaveCriticalSection
.au_done:
    add rsp, 40
    ret

; Apply current audio_vol_pct to waveOut handle (caller must hold audio_lock)
audio_apply_volume_locked:
    sub rsp, 40
    mov rcx, [rel audio_hwo]
    test rcx, rcx
    jz .av_done
    mov eax, [rel audio_vol_pct]
    cmp eax, 100
    jbe .av_ok
    mov eax, 100
.av_ok:
    imul eax, 65535
    xor edx, edx
    mov r8d, 100
    div r8d                             ; eax = 0..65535
    mov edx, eax
    shl edx, 16
    or edx, eax                         ; stereo DWORD (R<<16 | L)
    call waveOutSetVolume
.av_done:
    add rsp, 40
    ret

; void mp3_audio_set_volume(uint32_t pct_0_100)
mp3_audio_set_volume:
    sub rsp, 40
    cmp ecx, 100
    jbe .sv_ok
    mov ecx, 100
.sv_ok:
    mov [rel audio_vol_pct], ecx
    call audio_lock
    call audio_apply_volume_locked
    call audio_unlock
    add rsp, 40
    ret

; void mp3_audio_set_eq_mode(uint32_t mode_0_3)
mp3_audio_set_eq_mode:
    and ecx, 3
    mov [rel audio_eq_mode], ecx
    ret

; Apply lightweight 3-band SSE2 EQ in-place on int16 slot buffer
; rcx = int16_t *buf, edx = byte_count (multiple of 2)
audio_apply_eq_inplace:
    mov eax, [rel audio_eq_mode]
    test eax, eax
    jz .eq_done
    cmp eax, 3
    ja .eq_done
    mov r8d, edx
    shr r8d, 1                          ; total int16 samples
    test r8d, r8d
    jz .eq_done

    lea r9, [rel eq_gain_low]
    movsd xmm3, [r9 + rax*8]            ; g_low
    lea r9, [rel eq_gain_mid]
    movsd xmm4, [r9 + rax*8]            ; g_mid
    lea r9, [rel eq_gain_high]
    movsd xmm5, [r9 + rax*8]            ; g_high

    movsd xmm6, [rel eq_alpha_low]
    movsd xmm7, [rel eq_alpha_mid]

    lea r10, [rel audio_eq_lp_low]
    lea r11, [rel audio_eq_lp_mid]
    mov r9d, [rel audio_channels]
    cmp r9d, 1
    je .eq_loop_start
    mov r9d, 2

.eq_loop_start:
    xor edx, edx                        ; channel toggle (0 or 1)
.eq_loop:
    movsx eax, word [rcx]
    cvtsi2sd xmm0, eax                  ; x

    ; low += alpha_low * (x - low)
    movsd xmm1, [r10 + rdx*8]
    movapd xmm2, xmm0
    subsd xmm2, xmm1
    mulsd xmm2, xmm6
    addsd xmm1, xmm2
    movsd [r10 + rdx*8], xmm1           ; xmm1 = low

    ; lp_mid += alpha_mid * (x - lp_mid)
    movsd xmm2, [r11 + rdx*8]
    movapd xmm8, xmm0
    subsd xmm8, xmm2
    mulsd xmm8, xmm7
    addsd xmm2, xmm8
    movsd [r11 + rdx*8], xmm2           ; xmm2 = lp_mid

    ; high = x - lp_mid, mid = lp_mid - low
    subsd xmm0, xmm2                    ; xmm0 = high
    subsd xmm2, xmm1                    ; xmm2 = mid

    mulsd xmm1, xmm3                    ; low * g_low
    mulsd xmm2, xmm4                    ; mid * g_mid
    mulsd xmm0, xmm5                    ; high * g_high
    addsd xmm0, xmm1
    addsd xmm0, xmm2

    ; Clamp to [-32768, 32767]
    maxsd xmm0, [rel eq_clamp_min]
    minsd xmm0, [rel eq_clamp_max]
    cvtsd2si eax, xmm0
    mov word [rcx], ax

    add rcx, 2
    inc edx
    cmp edx, r9d
    jb .eq_next
    xor edx, edx
.eq_next:
    dec r8d
    jnz .eq_loop
.eq_done:
    ret

; int mp3_audio_open(uint32_t sample_rate, uint32_t channels)
mp3_audio_open:
    push rbp
    mov rbp, rsp
    push rbx
    push rdi
    sub rsp, 64                         ; 3 pushes (24B) + 64B = 88B (mod16=8 -> ALIGNED!)

    mov ebx, ecx
    cmp ebx, 8000
    jb .open_bad_nolock
    cmp ebx, 192000
    ja .open_bad_nolock
    cmp edx, 1
    jb .open_bad_nolock
    cmp edx, 2
    ja .open_bad_nolock

    mov [rbp-24], edx
    call audio_lock
    mov edx, [rbp-24]

    cmp qword [rel audio_hwo], 0
    jne .open_already

    mov [rel audio_channels], edx
    mov qword [rel audio_eq_lp_low], 0
    mov qword [rel audio_eq_lp_low+8], 0
    mov qword [rel audio_eq_lp_mid], 0
    mov qword [rel audio_eq_lp_mid+8], 0

    mov word [rel audio_format], WAVE_FORMAT_PCM
    mov word [rel audio_format+2], dx
    mov dword [rel audio_format+4], ebx
    mov eax, ebx
    imul eax, edx
    shl eax, 1
    mov dword [rel audio_format+8], eax
    mov eax, edx
    shl eax, 1
    mov word [rel audio_format+12], ax
    mov word [rel audio_format+14], 16
    mov word [rel audio_format+16], 0

    lea rdi, [rel audio_headers]
    xor eax, eax
    mov ecx, (WAVEHDR_SIZE * NUM_BUFFERS) / 8
    cld
    rep stosq
    mov dword [rel audio_next_slot], 0

    lea rcx, [rel audio_hwo]
    mov edx, WAVE_MAPPER
    lea r8, [rel audio_format]
    xor r9d, r9d
    mov qword [rsp+32], 0
    mov qword [rsp+40], 0
    call waveOutOpen
    test eax, eax
    jnz .open_fail_unlock

    call audio_apply_volume_locked
    call audio_unlock
    mov eax, 1
    jmp .open_done

.open_already:
    call audio_unlock
    mov eax, 1
    jmp .open_done

.open_fail_unlock:
    mov qword [rel audio_hwo], 0
    call audio_unlock
.open_bad_nolock:
    xor eax, eax
.open_done:
    add rsp, 64
    pop rdi
    pop rbx
    pop rbp
    ret

; int mp3_audio_write_pcm(const int16_t *pcm, uint32_t byte_count)
mp3_audio_write_pcm:
mp3_audio_play_pcm:
    push rbp
    mov rbp, rsp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    sub rsp, 40                         ; 6 pushes (48B) + 40B = 88B (mod16=8 -> ALIGNED!)

    mov rbx, rcx
    mov r13d, edx
    test rbx, rbx
    jz .ws_bad
    test r13d, r13d
    jz .ws_bad
    cmp r13d, SLOT_BYTES
    ja .ws_bad

    mov r12d, [rel audio_next_slot]
    mov eax, r12d
    imul eax, WAVEHDR_SIZE
    lea rdi, [rel audio_headers]
    add rdi, rax

.ws_wait:
    call audio_lock
    cmp qword [rel audio_hwo], 0
    je .ws_bad_unlock
    mov eax, [rdi+24]
    test eax, WHDR_PREPARED
    jz .ws_ready_locked
    test eax, WHDR_DONE
    jnz .ws_unprep_locked
    call audio_unlock
    mov ecx, 2
    call Sleep
    jmp .ws_wait

.ws_unprep_locked:
    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutUnprepareHeader

.ws_ready_locked:
    mov eax, r12d
    imul eax, SLOT_BYTES
    lea r9, [rel audio_slots]
    add r9, rax

    push rdi
    push r9
    mov rsi, rbx
    mov rdi, r9
    mov ecx, r13d
    cld
    rep movsb
    pop r9
    pop rdi

    ; Apply 3-band EQ in-place on slot buffer (leaf SSE2 helper, safe)
    mov rcx, r9
    mov edx, r13d
    mov rbx, r9
    call audio_apply_eq_inplace
    mov r9, rbx

    mov [rdi], r9
    mov [rdi+8], r13d
    mov dword [rdi+12], 0
    mov qword [rdi+16], 0
    mov dword [rdi+24], 0
    mov dword [rdi+28], 0
    mov qword [rdi+32], 0
    mov qword [rdi+40], 0

    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutPrepareHeader
    test eax, eax
    jnz .ws_bad_unlock

    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutWrite
    test eax, eax
    jnz .ws_unprep_err_locked

    inc r12d
    and r12d, (NUM_BUFFERS - 1)
    mov [rel audio_next_slot], r12d
    call audio_unlock
    mov eax, 1
    jmp .ws_done

.ws_unprep_err_locked:
    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutUnprepareHeader
.ws_bad_unlock:
    call audio_unlock
.ws_bad:
    xor eax, eax
.ws_done:
    add rsp, 40
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret

; void mp3_audio_pause(void)
mp3_audio_pause:
    sub rsp, 40
    call audio_lock
    mov rcx, [rel audio_hwo]
    test rcx, rcx
    jz .pause_done
    call waveOutPause
.pause_done:
    call audio_unlock
    add rsp, 40
    ret

; void mp3_audio_resume(void)
mp3_audio_resume:
    sub rsp, 40
    call audio_lock
    mov rcx, [rel audio_hwo]
    test rcx, rcx
    jz .res_done
    call waveOutRestart
.res_done:
    call audio_unlock
    add rsp, 40
    ret

; int mp3_audio_drain(void) / mp3_audio_wait(void)
mp3_audio_drain:
mp3_audio_wait:
    push rbp
    mov rbp, rsp
    push rbx
    push rdi
    sub rsp, 32

    xor ebx, ebx
.dr_loop:
    cmp ebx, NUM_BUFFERS
    jae .dr_ok
    mov eax, ebx
    imul eax, WAVEHDR_SIZE
    lea rdi, [rel audio_headers]
    add rdi, rax
.dr_wait_one:
    call audio_lock
    cmp qword [rel audio_hwo], 0
    je .dr_bad_unlock
    mov eax, [rdi+24]
    test eax, WHDR_PREPARED
    jz .dr_next_unlock
    test eax, WHDR_DONE
    jnz .dr_unprep_unlock
    call audio_unlock
    mov ecx, 5
    call Sleep
    jmp .dr_wait_one
.dr_unprep_unlock:
    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutUnprepareHeader
.dr_next_unlock:
    call audio_unlock
    inc ebx
    jmp .dr_loop
.dr_ok:
    mov eax, 1
    jmp .dr_done
.dr_bad_unlock:
    call audio_unlock
    xor eax, eax
.dr_done:
    add rsp, 32
    pop rdi
    pop rbx
    pop rbp
    ret

; void mp3_audio_reset(void)
mp3_audio_reset:
    sub rsp, 40
    call audio_lock
    mov rcx, [rel audio_hwo]
    test rcx, rcx
    jz .reset_done
    call waveOutReset
.reset_done:
    call audio_unlock
    add rsp, 40
    ret

; void mp3_audio_close(void)
mp3_audio_close:
    push rbp
    mov rbp, rsp
    push rbx
    push rdi
    sub rsp, 32

    call audio_lock
    mov rcx, [rel audio_hwo]
    test rcx, rcx
    jz .close_unlock

    call waveOutReset

    xor ebx, ebx
.cl_unprep_loop:
    cmp ebx, NUM_BUFFERS
    jae .cl_close_dev
    mov eax, ebx
    imul eax, WAVEHDR_SIZE
    lea rdi, [rel audio_headers]
    add rdi, rax
    mov eax, [rdi+24]
    test eax, WHDR_PREPARED
    jz .cl_next
    mov rcx, [rel audio_hwo]
    mov rdx, rdi
    mov r8d, WAVEHDR_SIZE
    call waveOutUnprepareHeader
.cl_next:
    mov dword [rdi+24], 0
    inc ebx
    jmp .cl_unprep_loop

.cl_close_dev:
    mov rcx, [rel audio_hwo]
    mov qword [rel audio_hwo], 0
    mov dword [rel audio_next_slot], 0
    call waveOutClose

.close_unlock:
    call audio_unlock
    add rsp, 32
    pop rdi
    pop rbx
    pop rbp
    ret
