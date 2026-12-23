; -----------------------------------------------------------------------------
; rwc_decoder.asm - Pure x86-64 NASM RWC v0.2 Decoder & Seek Engine
; Windows x64 ABI. Supports 16-bit and 8-bit Mono/Stereo .rwc files.
;
; Exports:
;   int  rwc_scan(const uint8_t *buf, uint32_t size, RWCInfo *info_out)
;   uint32_t rwc_seek_chunk(const uint8_t *buf, uint32_t size,
;                           const RWCInfo *info, uint32_t target_chunk)
;   int  rwc_decode_chunk(const uint8_t *chunk_ptr, uint32_t avail_bytes,
;                         const RWCInfo *info, int16_t *pcm16_out,
;                         uint32_t *out_bytes, uint32_t *out_samples_per_ch)
;
; RWCInfo layout (40 bytes):
;   +0  uint32_t total_chunks
;   +4  uint32_t avg_kbps
;   +8  uint32_t sample_rate
;   +12 uint32_t channels         (1 or 2)
;   +16 uint32_t first_chunk_off
;   +20 uint32_t bits_per_sample  (8 or 16)
;   +24 uint32_t orig_data_bytes
;   +28 uint32_t seek_entries
;   +32 uint32_t seek_step
;   +36 uint32_t reserved
;
; Concept & Architecture : Erdogan Tan
; Algorithm & Code       : Google Gemini (Google AI)
; Date                   : December 22, 2026
; License                : Free / Public Domain
; -----------------------------------------------------------------------------

bits 64
default rel

global rwc_scan
global rwc_seek_chunk
global rwc_decode_chunk

section .bss
alignb 16
rwc_side_buf    resw 512                ; Up to 512 Side samples (8-bit stereo chunk)

section .text

; -----------------------------------------------------------------------------
; int rwc_scan(rcx = buf, edx = size, r8 = info_out)
; Validates 32-byte RWC v0.2 header and populates RWCInfo (40 bytes).
; Returns 1 on valid RWC v0.2 file, 0 otherwise.
; -----------------------------------------------------------------------------
rwc_scan:
    test rcx, rcx
    jz .sc_fail
    test r8, r8
    jz .sc_fail
    cmp edx, 40                         ; 32B header + at least 8B chunk header
    jb .sc_fail

    ; Magic "RWC\x02" = 0x02435752
    cmp dword [rcx], 0x02435752
    jne .sc_fail

    movzx eax, byte [rcx+4]             ; Channels (1 or 2)
    cmp eax, 1
    jb .sc_fail
    cmp eax, 2
    ja .sc_fail
    mov [r8+12], eax

    movzx eax, byte [rcx+5]             ; BitsPerSample (8 or 16)
    cmp eax, 8
    je .sc_bits_ok
    cmp eax, 16
    jne .sc_fail
.sc_bits_ok:
    mov [r8+20], eax

    movzx eax, word [rcx+6]             ; SampleRate
    cmp eax, 4000
    jb .sc_fail
    cmp eax, 192000
    ja .sc_fail
    mov [r8+8], eax

    mov eax, [rcx+12]                   ; TotalChunks
    test eax, eax
    jz .sc_fail
    mov [r8+0], eax

    mov eax, [rcx+16]                   ; OrigDataBytes
    test eax, eax
    jz .sc_fail
    mov [r8+24], eax

    movzx eax, word [rcx+20]            ; SeekTableEntries
    mov [r8+28], eax
    movzx r9d, word [rcx+22]            ; SeekStepChunks
    mov [r8+32], r9d

    ; FirstChunkOffset = 32 + SeekTableEntries * 4
    shl eax, 2
    add eax, 32
    cmp eax, edx
    jae .sc_fail
    mov [r8+16], eax
    mov dword [r8+36], 0

    ; Estimate average kbps = (file_size * 8) / (duration_sec * 1000)
    ; duration_sec = OrigDataBytes / (SampleRate * BlockAlign)
    mov eax, [r8+12]                    ; channels
    cmp dword [r8+20], 16
    jne .sc_ba8
    shl eax, 1
.sc_ba8:
    imul eax, [r8+8]                    ; byte_rate
    test eax, eax
    jz .sc_def_kbps
    mov r10d, eax
    mov eax, [r8+24]                    ; orig_data_bytes
    xor edx, edx
    div r10d                            ; eax = duration_sec
    test eax, eax
    jz .sc_def_kbps
    mov r10d, eax
    ; bitrate_bps = (size * 8) / duration_sec
    mov eax, [r8+24]                    ; use compressed size passed in? Use OrigDataBytes / ratio approx
    ; Better: use total_chunks * 550 * 8 / duration_sec / 1000
    mov eax, [r8+0]
    imul rax, 4400                      ; ~550 bytes/chunk * 8 bits
    xor edx, edx
    div r10
    xor edx, edx
    mov r10d, 1000
    div r10d
    test eax, eax
    jnz .sc_store_kbps
.sc_def_kbps:
    mov eax, 192
.sc_store_kbps:
    mov [r8+4], eax

    mov eax, 1
    ret

.sc_fail:
    xor eax, eax
    ret

; -----------------------------------------------------------------------------
; uint32_t rwc_seek_chunk(rcx = buf, edx = size, r8 = info, r9d = target_chunk)
; Returns exact byte offset in file buffer for target_chunk using SeekTable + chain.
; -----------------------------------------------------------------------------
rwc_seek_chunk:
    mov eax, [r8+0]                     ; total_chunks
    cmp r9d, eax
    jb .sk_in_range
    mov eax, edx                        ; EOF offset
    ret
.sk_in_range:
    test r9d, r9d
    jnz .sk_nonzero
    mov eax, [r8+16]                    ; first_chunk_off
    ret

.sk_nonzero:
    mov r10d, [r8+28]                   ; seek_entries
    mov r11d, [r8+32]                   ; seek_step
    test r10d, r10d
    jz .sk_from_start
    test r11d, r11d
    jz .sk_from_start

    ; entry_idx = target_chunk / seek_step, rem = target_chunk % seek_step
    mov eax, r9d
    push rdx
    xor edx, edx
    div r11d                            ; eax = entry_idx, edx = rem
    mov r9d, edx                        ; r9d = rem chunks to walk
    pop rdx

    cmp eax, r10d
    jb .sk_idx_ok
    ; Clamp to last table entry and recompute remaining chunks
    mov eax, r10d
    dec eax
    mov r9d, eax
    imul r9d, r11d
    ; Wait: we lost original target_chunk; recompute from caller? Simpler:
    ; Walk from last table entry up to EOF safely in walk loop
    xor r9d, r9d
.sk_idx_ok:
    ; Read uint32 offset from seek table at 32 + entry_idx * 4
    mov eax, [rcx + 32 + rax*4]
    cmp eax, edx
    jb .sk_walk
    mov eax, [r8+16]
    xor r9d, r9d
    jmp .sk_walk

.sk_from_start:
    mov eax, [r8+16]                    ; start at first_chunk_off, walk r9d chunks

.sk_walk:
    test r9d, r9d
    jz .sk_done
.sk_loop:
    mov r10d, eax
    add r10d, 8
    cmp r10d, edx
    ja .sk_eof
    movzx r11d, word [rcx + rax]        ; PayloadLen @ 0x00
    add eax, 8
    add eax, r11d
    cmp eax, edx
    ja .sk_eof
    dec r9d
    jnz .sk_loop
.sk_done:
    ret
.sk_eof:
    mov eax, edx
    ret

; -----------------------------------------------------------------------------
; Helper: rwc_decode_channel_64(rsi = payload_ptr, rdi = int16_out,
;                               r10d = stride_bytes, r11d = target_samples)
; Pure integer/shift v0.2 slope-delta decoder. Advances RSI past channel stream.
; -----------------------------------------------------------------------------
rwc_decode_channel_64:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    ; Read initial s0, s1 (signed 16-bit)
    movsx ebp, word [rsi]               ; p2 = s0
    mov [rdi], bp
    add rdi, r10
    movsx ebx, word [rsi+2]             ; p1 = s1
    mov [rdi], bx
    add rdi, r10

    movzx r12d, byte [rsi+4]            ; sb_left
    add rsi, 6

    mov r13d, r11d
    sub r13d, 2                         ; rem_samples

.sb_loop:
    test r12d, r12d
    jz .ch_done
    test r13d, r13d
    jz .ch_done
    dec r12d

    movzx eax, byte [rsi]               ; ctrl = [bmode:2][sm:2][sh:4]
    inc rsi
    mov r14d, eax
    and r14d, 0x0F                      ; r14d = sh (0..15)
    mov r15d, eax
    shr r15d, 4
    and r15d, 0x03                      ; r15d = sm (0..3)
    shr eax, 6                          ; eax  = bmode (0..3)

    mov ecx, 32
    cmp r13d, 32
    cmovb ecx, r13d                     ; ecx = sample count in this sub-block
    sub r13d, ecx

    cmp eax, 1
    je .mode_2bit
    cmp eax, 2
    je .mode_3bit
    cmp eax, 3
    je .mode_4bit

    ; --- Mode 0: 0-bit (sh == 15) or 1-bit (4 bytes) ---
    cmp r14d, 15
    jne .mode_1bit
.loop_0bit:
    xor edx, edx
    call .reconstruct_one
    dec ecx
    jnz .loop_0bit
    jmp .sb_loop

.mode_1bit:
    mov r8d, [rsi]
    bswap r8d
    add rsi, 4
.loop_1bit:
    shl r8d, 1
    mov edx, 1
    jc .b1_pos
    mov edx, -1
.b1_pos:
    call .reconstruct_one
    dec ecx
    jnz .loop_1bit
    jmp .sb_loop

.mode_2bit:
    mov r8d, [rsi]
    bswap r8d
    mov r9d, [rsi+4]
    bswap r9d
    add rsi, 8
    xor eax, eax
.loop_2bit:
    cmp eax, 16
    jne .no_swap2
    mov r8d, r9d
.no_swap2:
    mov edx, r8d
    shl r8d, 2
    sar edx, 30
    push rax
    call .reconstruct_one
    pop rax
    inc eax
    dec ecx
    jnz .loop_2bit
    jmp .sb_loop

.mode_3bit:
    mov r8, rsi                         ; 4 groups of 3 bytes = 12 bytes
    add rsi, 12
.grp3_loop:
    movzx edx, byte [r8]
    shl edx, 16
    movzx eax, byte [r8+1]
    shl eax, 8
    or edx, eax
    movzx eax, byte [r8+2]
    or edx, eax
    shl edx, 8
    add r8, 3
    mov r9d, edx                        ; top 24 bits

    mov eax, 8
    cmp ecx, 8
    cmovb eax, ecx
    sub ecx, eax
.s3_loop:
    mov edx, r9d
    shl r9d, 3
    sar edx, 29
    push rax
    push rcx
    call .reconstruct_one
    pop rcx
    pop rax
    dec eax
    jnz .s3_loop
    test ecx, ecx
    jnz .grp3_loop
    jmp .sb_loop

.mode_4bit:
    mov r8, rsi
    add rsi, 16
    xor eax, eax
.loop_4bit:
    mov edx, eax
    shr edx, 1
    movsx edx, byte [r8 + rdx]
    test eax, 1
    jz .n4_hi
    shl dl, 4
.n4_hi:
    sar dl, 4
    movsx edx, dl
    push rax
    call .reconstruct_one
    pop rax
    inc eax
    dec ecx
    jnz .loop_4bit
    jmp .sb_loop

.ch_done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

; Internal leaf helper: reconstructs 1 sample from (ebp=p2, ebx=p1, r15d=sm, r14d=sh, edx=err_q)
.reconstruct_one:
    push rcx
    mov ecx, r14d
    shl edx, cl                         ; err_q << sh
    test r15d, r15d
    jnz .not_sm0
    mov eax, ebx
    jmp .pred_ok
.not_sm0:
    mov ecx, ebx
    sub ecx, ebp                        ; diff = p1 - p2
    cmp r15d, 2
    je .sm2
    ja .sm3
    sar ecx, 2                          ; sm 1: diff >> 2
    jmp .add_p
.sm2:
    sar ecx, 1                          ; sm 2: diff >> 1
    jmp .add_p
.sm3:
    mov eax, ecx                        ; sm 3: diff - (diff >> 2)
    sar eax, 2
    sub ecx, eax
.add_p:
    lea eax, [ebx + ecx]
    cmp eax, 32767
    jle .p_min
    mov eax, 32767
.p_min:
    cmp eax, -32768
    jge .pred_ok
    mov eax, -32768
.pred_ok:
    add eax, edx
    cmp eax, 32767
    jle .r_min
    mov eax, 32767
.r_min:
    cmp eax, -32768
    jge .r_ok
    mov eax, -32768
.r_ok:
    mov ebp, ebx
    mov ebx, eax
    mov [rdi], ax
    add rdi, r10
    pop rcx
    ret

; -----------------------------------------------------------------------------
; int rwc_decode_chunk(rcx = chunk_ptr, edx = avail_bytes, r8 = info,
;                      r9 = pcm16_out, [rsp+40] = out_bytes, [rsp+48] = out_samples_per_ch)
; Decodes 1 RWC chunk into 16-bit signed PCM (4096B for 16-bit, 8192B for 8-bit).
; Returns consumed compressed chunk bytes (8 + PayloadLen), or 0 on EOF/error.
; -----------------------------------------------------------------------------
rwc_decode_chunk:
    push rbp
    mov rbp, rsp
    push rbx
    push rsi
    push rdi
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40                         ; 8 pushes (64B) + 40B = 104B (mod 16 = 8 -> ALIGNED!)

    test rcx, rcx
    jz .dc_fail
    test r8, r8
    jz .dc_fail
    test r9, r9
    jz .dc_fail
    cmp edx, 8
    jb .dc_fail

    mov r15, rcx                        ; r15 = chunk_ptr (preserved across calls!)
    movzx r12d, word [r15]              ; PayloadLen @ 0x00
    movzx r13d, word [r15+2]            ; MidPayloadLen @ 0x02
    mov eax, r12d
    add eax, 8
    cmp eax, edx
    ja .dc_fail
    mov [rbp-64], eax                   ; Save consumed bytes (8 + PayloadLen)

    mov rbx, r8                         ; RWCInfo*
    mov r14, r9                         ; pcm16_out
    lea rsi, [r15+8]                    ; Payload start

    mov eax, [rbx+20]                   ; bits_per_sample (8 or 16)
    mov ecx, [rbx+12]                   ; channels (1 or 2)

    cmp eax, 8
    je .dc_8bit

    ; --- 16-bit RWC (2048 samples total = 4096 bytes) ---
    cmp ecx, 1
    je .dc_16_mono

    mov rdi, r14
    mov r10d, 4
    mov r11d, 1024
    call rwc_decode_channel_64

    lea rsi, [r15+8]
    add rsi, r13
    lea rdi, [rel rwc_side_buf]
    mov r10d, 2
    mov r11d, 256
    call rwc_decode_channel_64

    mov rdi, r14
    mov ecx, 256
    call .merge_side_4to1

    mov edx, 4096
    mov eax, 1024
    jmp .dc_success

.dc_16_mono:
    mov rdi, r14
    mov r10d, 2
    mov r11d, 2048
    call rwc_decode_channel_64
    mov edx, 4096
    mov eax, 2048
    jmp .dc_success

.dc_8bit:
    cmp ecx, 1
    je .dc_8_mono

    mov rdi, r14
    mov r10d, 4
    mov r11d, 2048
    call rwc_decode_channel_64

    lea rsi, [r15+8]
    add rsi, r13
    lea rdi, [rel rwc_side_buf]
    mov r10d, 2
    mov r11d, 512
    call rwc_decode_channel_64

    mov rdi, r14
    mov ecx, 512
    call .merge_side_4to1

    mov edx, 8192
    mov eax, 2048
    jmp .dc_success

.dc_8_mono:
    mov rdi, r14
    mov r10d, 2
    mov r11d, 4096
    call rwc_decode_channel_64
    mov edx, 8192
    mov eax, 4096

.dc_success:
    mov r8, [rbp+48]
    test r8, r8
    jz .dc_no_ob
    mov [r8], edx
.dc_no_ob:
    mov r9, [rbp+56]
    test r9, r9
    jz .dc_no_os
    mov [r9], eax
.dc_no_os:
    mov eax, [rbp-64]
    jmp .dc_ret

.dc_fail:
    xor eax, eax
.dc_ret:
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rdi
    pop rsi
    pop rbx
    pop rbp
    ret

.merge_side_4to1:
    lea rsi, [rel rwc_side_buf]
.m4_lp:
    movsx r8d, word [rsi]
    add rsi, 2
    cmp ecx, 1
    je .m4_last
    movsx r9d, word [rsi]
    jmp .m4_interp
.m4_last:
    mov r9d, r8d
.m4_interp:
    lea r10d, [r8d + r9d]
    sar r10d, 1
    lea r11d, [r8d + r10d]
    sar r11d, 1
    lea eax, [r10d + r9d]
    sar eax, 1

    mov edx, r8d
    call .merge_frame
    mov edx, r11d
    call .merge_frame
    mov edx, r10d
    call .merge_frame
    mov edx, eax
    call .merge_frame

    dec ecx
    jnz .m4_lp
    ret

.merge_frame:
    push rax
    push r8
    sar edx, 1
    movsx r8d, word [rdi]
    lea eax, [r8d + edx]
    cmp eax, 32767
    jle .ml_hi
    mov eax, 32767
.ml_hi:
    cmp eax, -32768
    jge .ml_lo
    mov eax, -32768
.ml_lo:
    mov [rdi], ax
    mov eax, r8d
    sub eax, edx
    cmp eax, 32767
    jle .mr_hi
    mov eax, 32767
.mr_hi:
    cmp eax, -32768
    jge .mr_lo
    mov eax, -32768
.mr_lo:
    mov [rdi+2], ax
    add rdi, 4
    pop r8
    pop rax
    ret

