; -----------------------------------------------------------------------------
; RWCStudio v1.0 - Pure x86-64 Assembly RWC v0.2 Studio Player (16-bit & 8-bit)
; Adapted from GorkemMP3 Dark-Theme Studio UI + waveOut Engine.
;
; Concept & Architecture : Erdogan Tan
; Algorithm & Code       : Google Gemini (Google AI)
; Date                   : December 22, 2026
; License                : Free / Public Domain
; -----------------------------------------------------------------------------

bits 64
default rel

%define WS_OVERLAPPED       0x00000000
%define WS_CAPTION          0x00C00000
%define WS_SYSMENU          0x00080000
%define WS_MINIMIZEBOX      0x00020000
%define WS_WIN_STYLE        (WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX)

%define WM_CREATE           0x0001
%define WM_DESTROY          0x0002
%define WM_PAINT            0x000F
%define WM_ERASEBKGND       0x0014
%define WM_KEYDOWN          0x0100
%define WM_TIMER            0x0113
%define WM_MOUSEMOVE        0x0200
%define WM_LBUTTONDOWN      0x0201
%define WM_LBUTTONUP        0x0202
%define WM_DROPFILES        0x0233

%define VK_SPACE            0x20
%define VK_LEFT             0x25
%define VK_UP               0x26
%define VK_RIGHT            0x27
%define VK_DOWN             0x28
%define VK_E                0x45
%define VK_M                0x4D
%define VK_N                0x4E
%define VK_O                0x4F
%define VK_P                0x50
%define VK_R                0x52
%define VK_S                0x53
%define VK_V                0x56
%define MAX_PLAYLIST        64

%define ID_TIMER_UI         2001

%define OFN_NOCHANGEDIR     0x0008
%define OFN_PATHMUSTEXIST   0x0800
%define OFN_FILEMUSTEXIST   0x1000
%define OFN_EXPLORER        0x00080000

%define STATE_STOPPED       0
%define STATE_PLAYING       1
%define STATE_PAUSED        2

%define WIN_CLIENT_W        760
%define WIN_CLIENT_H        424

%define BTN_NONE            0
%define BTN_OPEN            1
%define BTN_PREV            2
%define BTN_PLAY            3
%define BTN_NEXT            4
%define BTN_STOP            5
%define BTN_MUTE            6
%define BTN_EQ              7
%define BTN_VIS             8
%define BTN_REPEAT          9

%define OPEN_X              24
%define OPEN_Y              364
%define OPEN_W              90
%define OPEN_H              38

%define PREV_X              180
%define PREV_Y              364
%define PREV_W              44
%define PREV_H              38

%define PLAY_X              232
%define PLAY_Y              357
%define PLAY_W              120
%define PLAY_H              50

%define NEXT_X              360
%define NEXT_Y              364
%define NEXT_W              44
%define NEXT_H              38

%define STOP_X              412
%define STOP_Y              364
%define STOP_W              78
%define STOP_H              38

%define RPT_X               498
%define RPT_Y               364
%define RPT_W               48
%define RPT_H               38

%define MUTE_X              558
%define MUTE_Y              364
%define MUTE_W              42
%define MUTE_H              38

%define VOL_X               610
%define VOL_Y               380
%define VOL_W               122
%define VOL_H               6

%define EQ_X                564
%define EQ_Y                226
%define EQ_W                158
%define EQ_H                20

%define DT_LEFT             0x0000
%define DT_CENTER           0x0001
%define DT_RIGHT            0x0002
%define DT_VCENTER          0x0004
%define DT_SINGLELINE       0x0020
%define DT_NOPREFIX         0x0800
%define DT_END_ELLIPSIS     0x8000

%define SRCCOPY             0x00CC0020
%define TRANSPARENT         1
%define PS_SOLID            0
%define NULL_BRUSH          5
%define CLEARTYPE_QUALITY   5
%define IDC_ARROW           32512
%define IDC_HAND            32649

%define COL_BG              0x0017110F
%define COL_HEADER          0x001D1613
%define COL_CARD            0x00241B18
%define COL_CARD_INNER      0x002C221E
%define COL_BORDER          0x003C2D28
%define COL_PILL_BG         0x00332621
%define COL_BTN_BG          0x002E2420
%define COL_BTN_HOVER       0x0041332D
%define COL_BTN_PRESS       0x00221A17

%define COL_ACCENT          0x00B0E500
%define COL_ACCENT_HOVER    0x00C6F52E
%define COL_ACCENT_DARK     0x0080A800
%define COL_BLUE            0x00F6823B
%define COL_CORAL           0x00725CFF
%define COL_TEXT_PRI        0x00F9F5F1
%define COL_TEXT_SEC        0x00AD998E
%define COL_TEXT_MUTED      0x00735F56
%define COL_TEXT_DARK       0x0014100E
%define COL_DISC_OUTER      0x0014100E
%define COL_DISC_RING       0x002B221E
%define COL_TRACK_BG        0x00352A26
%define COL_VIS_IDLE        0x00382C28

extern GetModuleHandleA
extern GetSystemMetrics
extern LoadCursorA
extern SetCursor
extern RegisterClassExA
extern AdjustWindowRectEx
extern CreateWindowExA
extern ShowWindow
extern UpdateWindow
extern GetMessageA
extern TranslateMessage
extern DispatchMessageA
extern DefWindowProcA
extern PostQuitMessage
extern InvalidateRect
extern SetCapture
extern ReleaseCapture
extern SetTimer
extern KillTimer
extern BeginPaint
extern EndPaint
extern GetClientRect
extern CreateCompatibleDC
extern CreateCompatibleBitmap
extern SelectObject
extern DeleteObject
extern DeleteDC
extern BitBlt
extern FillRect
extern CreateSolidBrush
extern CreatePen
extern GetStockObject
extern CreateFontA
extern SetBkMode
extern SetTextColor
extern RoundRect
extern Ellipse
extern Polygon
extern MoveToEx
extern LineTo
extern DrawTextA
extern GetOpenFileNameA
extern CreateFileA
extern GetFileSizeEx
extern ReadFile
extern CloseHandle
extern VirtualAlloc
extern VirtualFree
extern CreateThread
extern WaitForSingleObject
extern Sleep
extern wsprintfA
extern DragAcceptFiles
extern DragQueryFileA
extern DragFinish

; Pure-ASM RWC v0.2 decoder & waveOut audio engine
extern rwc_scan
extern rwc_seek_chunk
extern rwc_decode_chunk
extern mp3_audio_init_lock
extern mp3_audio_open
extern mp3_audio_write_pcm
extern mp3_audio_pause
extern mp3_audio_resume
extern mp3_audio_drain
extern mp3_audio_reset
extern mp3_audio_close
extern mp3_audio_set_volume
extern mp3_audio_set_eq_mode

global WinMain
global WndProc
global PlaybackThreadProc

section .rdata
class_name              db 'RWCStudioWindow',0
window_title            db 'RWC Studio v0.2  |  Erdogan Tan - Pure x64 ASM Player',0
font_name               db 'Segoe UI',0

brand_title             db 'RWC STUDIO',0
badge_asm               db 'RWC v0.2 ASM',0
header_right            db '16/8-Bit  |  4-Mode Delta - EQ',0

text_open_btn           db 'Ac',0
text_play_btn           db 'Oynat',0
text_pause_btn          db 'Duraklat',0
text_stop_btn           db 'Dur',0

text_no_file_title      db 'Bir RWC dosyasi secin',0
text_no_file_sub        db 'Dosyayi pencereye surukleyip birakabilir veya "Ac" tusuna basabilirsin.',0
text_status_loaded      db 'Yuklendi  -  Oynatmak icin Oynat veya Space tusuna basin.',0
text_status_playing     db 'Oynatiliyor  -  Saf Assembly RWC v0.2 Decoder aktif',0
text_status_paused      db 'Duraklatildi  -  Devam etmek icin Space veya Oynat',0
text_status_stopped     db 'Durduruldu.',0
text_status_ended       db 'Bitti  -  Tekrar oynatmak icin Oynat veya Space tusuna basin.',0
text_status_no_frames   db 'Gecerli RWC v0.2 basligi veya ses blogu bulunamadi.',0
text_status_read_error  db 'Dosya okunamadi veya boyut siniri asildi.',0
text_status_audio_err   db 'Windows waveOut ses aygiti acilamadi.',0

text_ch_stereo          db 'Stereo',0
text_ch_mono            db 'Mono',0
text_pill_br_fmt        db '%u kbps',0
text_pill_sr_fmt        db '%u Hz',0
text_pill_fr_fmt        db '%u-bit',0
text_pill_dash          db '---',0
text_time_fmt           db '%u:%02u',0
text_frame_prog_fmt     db 'Blok %u / %u',0
text_vis_label          db 'SPEKTRUM',0
text_prev_sym           db '|<',0
text_next_sym           db '>|',0
text_mute_on            db 'M',0
text_mute_off           db 'V',0
text_rpt_off            db 'R0',0
text_rpt_all            db 'RA',0
text_rpt_one            db 'R1',0
text_eq_flat            db 'EQ: Flat',0
text_eq_bass            db 'EQ: Bass+',0
text_eq_vocal           db 'EQ: Vocal',0
text_eq_bright          db 'EQ: Bright',0
text_vis_label_wave     db 'OSILOSKOP',0
text_vis_hint           db '32-Bant PCM  (Tikla: Degistir)',0
text_pl_fmt             db '%u / %u',0

open_dialog_title       db 'RWC ses dosyasi sec',0
rwc_filter              db 'RWC dosyalari (*.rwc)',0,'*.rwc',0,'Tum dosyalar (*.*)',0,'*.*',0,0

section .bss
alignb 8
g_hInstance             resq 1
g_hWnd                  resq 1
g_hThread               resq 1
g_hCursorArrow          resq 1
g_hCursorHand           resq 1

g_hFontBrand            resq 1
g_hFontTitle            resq 1
g_hFontBody             resq 1
g_hFontSmall            resq 1
g_hFontBadge            resq 1
g_hFontBtn              resq 1

g_hBrBg                 resq 1
g_hBrHeader             resq 1
g_hBrCard               resq 1
g_hBrCardInner          resq 1
g_hBrPill               resq 1
g_hBrBtn                resq 1
g_hBrBtnHover           resq 1
g_hBrBtnPress           resq 1
g_hBrAccent             resq 1
g_hBrAccentHover        resq 1
g_hBrAccentDark         resq 1
g_hBrBlue               resq 1
g_hBrCoral              resq 1
g_hBrTrackBg            resq 1
g_hBrVisIdle            resq 1
g_hBrDiscOuter          resq 1
g_hBrDiscRing           resq 1

g_hPenBorder            resq 1
g_hPenAccent            resq 1
g_hPenDiscRing          resq 1
g_hPenNull              resq 1

g_wndClass              resb 80
g_msg                   resb 48
g_ofn                   resb 152
g_ps                    resb 72
g_rect                  resb 16
g_adjRect               resb 16
g_polyPts               resd 6

g_filePath              resb 260
g_displayName           resb 260
g_pillBr                resb 32
g_pillSr                resb 32
g_pillFr                resb 32

g_timeLeft              resb 24
g_timeRight             resb 24
g_frameProg             resb 48
g_statusText            resb 160
g_fileSize              resq 1
g_bytesRead             resd 1
g_rwcInfo               resd 10         ; RWCInfo (40 bytes)
g_hFile                 resq 1
g_pBuffer               resq 1
g_hasValidFile          resd 1
g_playState             resd 1
g_stopFlag              resd 1
g_curFrame              resd 1
g_curSamples            resq 1
g_totalSeconds          resd 1
g_animTick              resd 1
g_hoverBtn              resd 1
g_pressBtn              resd 1
g_seeking               resd 1
g_seekReq               resd 1
g_seekTargetByte        resd 1
g_seekTargetFrame       resd 1
g_seekTargetSamples     resq 1
g_startByte             resd 1
g_startFrame            resd 1
g_startSamples          resq 1
g_endReached            resd 1
g_audioErrFlag          resd 1
g_hoverSeek             resd 1
alignb 16
g_visTarget             resd 32
g_visBars               resd 32
g_visPeaks              resd 32
g_waveBuf               resw 128
g_visMode               resd 1
g_eqMode                resd 1
g_volume                resd 1
g_muted                 resd 1
g_volDragging           resd 1
g_repeatMode            resd 1
g_plCount               resd 1
g_plIndex               resd 1
g_plPill                resb 24
g_playlist              resb (64 * 260)
alignb 16
g_pcmBuf                resb 8192
section .text
WinMain:
push rbp
mov rbp, rsp
sub rsp, 128
mov [rel g_hInstance], rcx
test rcx, rcx
jnz .have_inst
xor ecx, ecx
call GetModuleHandleA
mov [rel g_hInstance], rax
.have_inst:
xor ecx, ecx
mov edx, IDC_ARROW
call LoadCursorA
mov [rel g_hCursorArrow], rax
xor ecx, ecx
mov edx, IDC_HAND
call LoadCursorA
mov [rel g_hCursorHand], rax
lea rax, [rel g_wndClass]
mov dword [rax], 80
mov dword [rax+4], 3
lea rdx, [rel WndProc]
mov [rax+8], rdx
mov dword [rax+16], 0
mov dword [rax+20], 0
mov rdx, [rel g_hInstance]
mov [rax+24], rdx
mov qword [rax+32], 0
mov rdx, [rel g_hCursorArrow]
mov [rax+40], rdx
mov ecx, COL_BG
call CreateSolidBrush
lea rdx, [rel g_wndClass]
mov [rdx+48], rax
mov rax, rdx
mov qword [rax+56], 0
lea rdx, [rel class_name]
mov [rax+64], rdx
mov qword [rax+72], 0
lea rcx, [rel g_wndClass]
call RegisterClassExA
test ax, ax
jz .exit_err
lea rax, [rel g_adjRect]
mov dword [rax], 0
mov dword [rax+4], 0
mov dword [rax+8], WIN_CLIENT_W
mov dword [rax+12], WIN_CLIENT_H
mov rcx, rax
mov edx, WS_WIN_STYLE
xor r8d, r8d
xor r9d, r9d
call AdjustWindowRectEx
mov r10d, [rel g_adjRect+8]
sub r10d, [rel g_adjRect]
mov r11d, [rel g_adjRect+12]
sub r11d, [rel g_adjRect+4]
mov [rbp-16], r10d
mov [rbp-20], r11d
xor ecx, ecx
call GetSystemMetrics
sub eax, [rbp-16]
sar eax, 1
mov [rbp-24], eax
mov ecx, 1
call GetSystemMetrics
sub eax, [rbp-20]
sar eax, 1
mov [rbp-28], eax
xor ecx, ecx
lea rdx, [rel class_name]
lea r8, [rel window_title]
mov r9d, WS_WIN_STYLE
movsxd rax, dword [rbp-24]
mov [rsp+32], rax
movsxd rax, dword [rbp-28]
mov [rsp+40], rax
mov eax, [rbp-16]
mov [rsp+48], rax
mov eax, [rbp-20]
mov [rsp+56], rax
mov qword [rsp+64], 0
mov qword [rsp+72], 0
mov rax, [rel g_hInstance]
mov [rsp+80], rax
mov qword [rsp+88], 0
call CreateWindowExA
test rax, rax
jz .exit_err
mov [rel g_hWnd], rax
mov rcx, rax
mov edx, 1
call ShowWindow
mov rcx, [rel g_hWnd]
call UpdateWindow
.msg_loop:
lea rcx, [rel g_msg]
xor edx, edx
xor r8d, r8d
xor r9d, r9d
call GetMessageA
test eax, eax
jz .quit
cmp eax, -1
je .exit_err
lea rcx, [rel g_msg]
call TranslateMessage
lea rcx, [rel g_msg]
call DispatchMessageA
jmp .msg_loop
.quit:
mov eax, dword [rel g_msg+16]
jmp .done
.exit_err:
mov eax, 1
.done:
add rsp, 128
pop rbp
ret
MakeFont:
push rbp
mov rbp, rsp
sub rsp, 128
mov eax, edx
mov [rsp+32], rax
xor rdx, rdx
xor r8d, r8d
xor r9d, r9d
mov qword [rsp+40], 0
mov qword [rsp+48], 0
mov qword [rsp+56], 0
mov qword [rsp+64], 0
mov qword [rsp+72], 0
mov qword [rsp+80], 0
mov qword [rsp+88], CLEARTYPE_QUALITY
mov qword [rsp+96], 0
lea rax, [rel font_name]
mov [rsp+104], rax
call CreateFontA
add rsp, 128
pop rbp
ret
CreateThemeResources:
sub rsp, 40
mov ecx, -16
mov edx, 700
call MakeFont
mov [rel g_hFontBrand], rax
mov ecx, -20
mov edx, 600
call MakeFont
mov [rel g_hFontTitle], rax
mov ecx, -13
mov edx, 400
call MakeFont
mov [rel g_hFontBody], rax
mov ecx, -12
mov edx, 400
call MakeFont
mov [rel g_hFontSmall], rax
mov ecx, -11
mov edx, 700
call MakeFont
mov [rel g_hFontBadge], rax
mov ecx, -14
mov edx, 600
call MakeFont
mov [rel g_hFontBtn], rax
mov ecx, COL_BG
call CreateSolidBrush
mov [rel g_hBrBg], rax
mov ecx, COL_HEADER
call CreateSolidBrush
mov [rel g_hBrHeader], rax
mov ecx, COL_CARD
call CreateSolidBrush
mov [rel g_hBrCard], rax
mov ecx, COL_CARD_INNER
call CreateSolidBrush
mov [rel g_hBrCardInner], rax
mov ecx, COL_PILL_BG
call CreateSolidBrush
mov [rel g_hBrPill], rax
mov ecx, COL_BTN_BG
call CreateSolidBrush
mov [rel g_hBrBtn], rax
mov ecx, COL_BTN_HOVER
call CreateSolidBrush
mov [rel g_hBrBtnHover], rax
mov ecx, COL_BTN_PRESS
call CreateSolidBrush
mov [rel g_hBrBtnPress], rax
mov ecx, COL_ACCENT
call CreateSolidBrush
mov [rel g_hBrAccent], rax
mov ecx, COL_ACCENT_HOVER
call CreateSolidBrush
mov [rel g_hBrAccentHover], rax
mov ecx, COL_ACCENT_DARK
call CreateSolidBrush
mov [rel g_hBrAccentDark], rax
mov ecx, COL_BLUE
call CreateSolidBrush
mov [rel g_hBrBlue], rax
mov ecx, COL_CORAL
call CreateSolidBrush
mov [rel g_hBrCoral], rax
mov ecx, COL_TRACK_BG
call CreateSolidBrush
mov [rel g_hBrTrackBg], rax
mov ecx, COL_VIS_IDLE
call CreateSolidBrush
mov [rel g_hBrVisIdle], rax
mov ecx, COL_DISC_OUTER
call CreateSolidBrush
mov [rel g_hBrDiscOuter], rax
mov ecx, COL_DISC_RING
call CreateSolidBrush
mov [rel g_hBrDiscRing], rax
mov ecx, PS_SOLID
mov edx, 1
mov r8d, COL_BORDER
call CreatePen
mov [rel g_hPenBorder], rax
mov ecx, PS_SOLID
mov edx, 2
mov r8d, COL_ACCENT
call CreatePen
mov [rel g_hPenAccent], rax
mov ecx, PS_SOLID
mov edx, 1
mov r8d, COL_DISC_RING
call CreatePen
mov [rel g_hPenDiscRing], rax
mov ecx, 8
call GetStockObject
mov [rel g_hPenNull], rax
add rsp, 40
ret
DestroyThemeResources:
push rbx
sub rsp, 32
lea rbx, [rel g_hFontBrand]
mov ecx, 26
.dtr_loop:
push rcx
mov rcx, [rbx]
test rcx, rcx
jz .dtr_skip
call DeleteObject
mov qword [rbx], 0
.dtr_skip:
pop rcx
add rbx, 8
dec ecx
jnz .dtr_loop
add rsp, 32
pop rbx
ret
CopyString:
test r8d, r8d
jz .cs_done
dec r8d
.cs_loop:
test r8d, r8d
jz .cs_term
mov al, [rdx]
mov [rcx], al
test al, al
jz .cs_done
inc rcx
inc rdx
dec r8d
jmp .cs_loop
.cs_term:
mov byte [rcx], 0
.cs_done:
ret
ExtractBasename:
mov r8, rdx
mov r9, rdx
.eb_scan:
mov al, [r8]
test al, al
jz .eb_copy
cmp al, '\'
je .eb_mark
cmp al, '/'
je .eb_mark
inc r8
jmp .eb_scan
.eb_mark:
lea r9, [r8+1]
inc r8
jmp .eb_scan
.eb_copy:
mov rdx, r9
mov r8d, 259
jmp CopyString
HitTestButton:
cmp ecx, OPEN_X
jl .ht_play
cmp ecx, OPEN_X + OPEN_W
jg .ht_play
cmp edx, OPEN_Y
jl .ht_play
cmp edx, OPEN_Y + OPEN_H
jg .ht_play
mov eax, BTN_OPEN
ret
.ht_play:
cmp ecx, PLAY_X
jl .ht_prev
cmp ecx, PLAY_X + PLAY_W
jg .ht_prev
cmp edx, PLAY_Y
jl .ht_prev
cmp edx, PLAY_Y + PLAY_H
jg .ht_prev
mov eax, BTN_PLAY
ret
.ht_prev:
cmp ecx, PREV_X
jl .ht_next
cmp ecx, PREV_X + PREV_W
jg .ht_next
cmp edx, PREV_Y
jl .ht_next
cmp edx, PREV_Y + PREV_H
jg .ht_next
mov eax, BTN_PREV
ret
.ht_next:
cmp ecx, NEXT_X
jl .ht_stop
cmp ecx, NEXT_X + NEXT_W
jg .ht_stop
cmp edx, NEXT_Y
jl .ht_stop
cmp edx, NEXT_Y + NEXT_H
jg .ht_stop
mov eax, BTN_NEXT
ret
.ht_stop:
cmp ecx, STOP_X
jl .ht_rpt
cmp ecx, STOP_X + STOP_W
jg .ht_rpt
cmp edx, STOP_Y
jl .ht_rpt
cmp edx, STOP_Y + STOP_H
jg .ht_rpt
mov eax, BTN_STOP
ret
.ht_rpt:
cmp ecx, RPT_X
jl .ht_mute
cmp ecx, RPT_X + RPT_W
jg .ht_mute
cmp edx, RPT_Y
jl .ht_mute
cmp edx, RPT_Y + RPT_H
jg .ht_mute
mov eax, BTN_REPEAT
ret
.ht_mute:
cmp ecx, MUTE_X
jl .ht_eq
cmp ecx, MUTE_X + MUTE_W
jg .ht_eq
cmp edx, MUTE_Y
jl .ht_eq
cmp edx, MUTE_Y + MUTE_H
jg .ht_eq
mov eax, BTN_MUTE
ret
.ht_eq:
cmp ecx, EQ_X
jl .ht_vis
cmp ecx, EQ_X + EQ_W
jg .ht_vis
cmp edx, EQ_Y
jl .ht_vis
cmp edx, EQ_Y + EQ_H
jg .ht_vis
mov eax, BTN_EQ
ret
.ht_vis:
cmp ecx, 28
jl .ht_none
cmp ecx, 732
jg .ht_none
cmp edx, 248
jl .ht_none
cmp edx, 312
jg .ht_none
mov eax, BTN_VIS
ret
.ht_none:
xor eax, eax
ret
HitTestVolBar:
cmp ecx, VOL_X - 6
jl .htv_no
cmp ecx, VOL_X + VOL_W + 6
jg .htv_no
cmp edx, VOL_Y - 12
jl .htv_no
cmp edx, VOL_Y + 18
jg .htv_no
mov eax, 1
ret
.htv_no:
xor eax, eax
ret
ComputeVolumeFromX:
sub rsp, 40
sub ecx, VOL_X
test ecx, ecx
jns .cv_min
xor ecx, ecx
.cv_min:
cmp ecx, VOL_W
jle .cv_max
mov ecx, VOL_W
.cv_max:
mov eax, ecx
imul eax, 100
xor edx, edx
mov r8d, VOL_W
div r8d
mov [rel g_volume], eax
mov dword [rel g_muted], 0
mov ecx, eax
call mp3_audio_set_volume
add rsp, 40
ret
PlaylistAddPath:
push rbx
push rsi
push rdi
mov eax, [rel g_plCount]
cmp eax, MAX_PLAYLIST
jae .pap_done
mov ebx, eax
imul eax, 260
lea rdi, [rel g_playlist]
add rdi, rax
mov rsi, rcx
mov r8d, 259
.pap_copy:
test r8d, r8d
jz .pap_term
mov al, [rsi]
mov [rdi], al
test al, al
jz .pap_inc
inc rsi
inc rdi
dec r8d
jmp .pap_copy
.pap_term:
mov byte [rdi], 0
.pap_inc:
inc ebx
mov [rel g_plCount], ebx
.pap_done:
pop rdi
pop rsi
pop rbx
ret
PlaylistLoadIndex:
sub rsp, 40
cmp ecx, [rel g_plCount]
jae .pli_done
mov [rel g_plIndex], ecx
mov eax, ecx
imul eax, 260
lea rdx, [rel g_playlist]
add rdx, rax
lea rcx, [rel g_filePath]
mov r8d, 259
call CopyString
call LoadAndScanRWC
.pli_done:
add rsp, 40
ret
PerformRelativeSeek:
sub rsp, 40
cmp dword [rel g_hasValidFile], 1
jne .prs_done
mov eax, [rel g_totalSeconds]
test eax, eax
jz .prs_done
mov r10d, [rel g_rwcInfo+8]
test r10d, r10d
jz .prs_done
mov rax, [rel g_curSamples]
xor edx, edx
div r10
add eax, ecx
test eax, eax
jns .prs_min_ok
xor eax, eax
.prs_min_ok:
mov r8d, [rel g_totalSeconds]
cmp eax, r8d
jle .prs_max_ok
mov eax, r8d
.prs_max_ok:
imul eax, 712
xor edx, edx
div r8d
add eax, 24
mov ecx, eax
call ComputeSeekFromX
mov [rel g_seekTargetByte], eax
mov [rel g_seekTargetFrame], r8d
mov [rel g_seekTargetSamples], r9
mov [rel g_startByte], eax
mov [rel g_startFrame], r8d
mov [rel g_startSamples], r9
cmp dword [rel g_playState], STATE_STOPPED
je .prs_done
mov dword [rel g_seekReq], 1
call mp3_audio_reset
.prs_done:
add rsp, 40
ret
HitTestSeekBar:
cmp ecx, 18
jl .hts_no
cmp ecx, 742
jg .hts_no
cmp edx, 318
jl .hts_no
cmp edx, 348
jg .hts_no
mov eax, 1
ret
.hts_no:
xor eax, eax
ret
; ComputeSeekFromX(ecx=mouse_x) -> uses rwc_seek_chunk for exact RWC offset!
ComputeSeekFromX:
push rbp
mov rbp, rsp
sub rsp, 48
sub ecx, 24
test ecx, ecx
jns .cs_min_ok
xor ecx, ecx
.cs_min_ok:
cmp ecx, 712
jle .cs_max_ok
mov ecx, 712
.cs_max_ok:
mov r10d, ecx                       ; pos_px (0..712)
; target_chunk = total_chunks * pos_px / 712
mov eax, [rel g_rwcInfo]
mul r10d
mov ecx, 712
div ecx
mov [rbp-8], eax                    ; target_chunk
; samples_per_chunk_per_ch = (bits==16 ? 2048 : 4096) / channels
mov ecx, 2048
cmp dword [rel g_rwcInfo+20], 8
jne .cs_spc16
mov ecx, 4096
.cs_spc16:
cmp dword [rel g_rwcInfo+12], 2
jne .cs_spc_ok
shr ecx, 1
.cs_spc_ok:
mov eax, [rbp-8]
imul rax, rcx
mov [rbp-16], rax                   ; target_samples
; Exact file byte offset via rwc_seek_chunk
mov rcx, [rel g_pBuffer]
mov edx, [rel g_bytesRead]
lea r8, [rel g_rwcInfo]
mov r9d, [rbp-8]
call rwc_seek_chunk
mov r8d, [rbp-8]
mov r9, [rbp-16]
mov [rel g_curFrame], r8d
mov [rel g_curSamples], r9
add rsp, 48
pop rbp
ret
FillRoundedBox:
push rbp
mov rbp, rsp
sub rsp, 112
mov [rbp-8], rcx
mov [rbp-12], edx
mov [rbp-16], r8d
mov [rbp-20], r9d
mov rdx, [rbp+72]
call SelectObject
mov [rbp-32], rax
mov rcx, [rbp-8]
mov rdx, [rbp+64]
call SelectObject
mov [rbp-40], rax
mov rcx, [rbp-8]
mov edx, [rbp-12]
mov r8d, [rbp-16]
mov r9d, [rbp-20]
mov eax, [rbp+48]
mov [rsp+32], rax
mov eax, [rbp+56]
mov [rsp+40], rax
mov [rsp+48], rax
call RoundRect
mov rcx, [rbp-8]
mov rdx, [rbp-40]
call SelectObject
mov rcx, [rbp-8]
mov rdx, [rbp-32]
call SelectObject
add rsp, 112
pop rbp
ret
DrawTextBox:
push rbp
mov rbp, rsp
sub rsp, 112
mov [rbp-8], rcx
mov [rbp-16], rdx
mov [rbp-32], r8d
mov [rbp-28], r9d
mov eax, [rbp+48]
mov [rbp-24], eax
mov eax, [rbp+56]
mov [rbp-20], eax
mov edx, [rbp+64]
call SetTextColor
mov rcx, [rbp-8]
mov rdx, [rbp-16]
mov r8d, -1
lea r9, [rbp-32]
mov eax, [rbp+72]
mov [rsp+32], rax
call DrawTextA
add rsp, 112
pop rbp
ret
UpdateVisualizerFromPCM:
push rbx
push rsi
push rdi
mov rsi, rcx
mov r8d, edx
cmp r8d, 4096
jbe .uv_max_ok
mov r8d, 4096
.uv_max_ok:
cmp r8d, 64
jb .uv_done
mov eax, r8d
shr eax, 5
test eax, eax
jz .uv_done
mov r9d, eax
push rsi
push r8
lea rdi, [rel g_waveBuf]
mov eax, r8d
shr eax, 7
test eax, eax
jnz .wv_step_ok
mov eax, 1
.wv_step_ok:
mov r10d, eax
xor ecx, ecx
.wv_loop:
cmp ecx, 128
jae .wv_done
mov ax, [rsi]
mov [rdi + rcx*2], ax
lea rsi, [rsi + r10*2]
inc ecx
jmp .wv_loop
.wv_done:
pop r8
pop rsi
lea rdi, [rel g_visTarget]
xor ecx, ecx
.uv_band_loop:
cmp ecx, 32
jae .uv_done
xor ebx, ebx
mov r10d, r9d
.uv_sample_loop:
test r10d, r10d
jz .uv_store
movsx eax, word [rsi]
add rsi, 2
test eax, eax
jns .uv_pos
neg eax
.uv_pos:
cmp eax, ebx
cmovg ebx, eax
dec r10d
jmp .uv_sample_loop
.uv_store:
mov eax, ebx
imul eax, 68
shr eax, 15
cmp eax, 60
jbe .uv_clamp_ok
mov eax, 60
.uv_clamp_ok:
mov [rdi + rcx*4], eax
inc ecx
jmp .uv_band_loop
.uv_done:
pop rdi
pop rsi
pop rbx
ret
StepVisualizerAnimation:
lea r8, [rel g_visTarget]
lea r9, [rel g_visBars]
lea r10, [rel g_visPeaks]
mov r11d, [rel g_playState]
xor ecx, ecx
.sva_loop:
cmp ecx, 32
jae .sva_done
mov eax, [r9 + rcx*4]
cmp r11d, STATE_PLAYING
jne .sva_idle
mov edx, [r8 + rcx*4]
cmp edx, eax
jle .sva_decay
sub edx, eax
shr edx, 1
inc edx
add eax, edx
cmp eax, 60
jbe .sva_store
mov eax, 60
jmp .sva_store
.sva_idle:
xor edx, edx
.sva_decay:
cmp eax, 3
jbe .sva_zero
sub eax, 3
jmp .sva_store
.sva_zero:
xor eax, eax
.sva_store:
mov [r9 + rcx*4], eax
mov edx, [r10 + rcx*4]
cmp eax, edx
jge .sva_peak_set
test edx, edx
jz .sva_peak_done
dec edx
mov [r10 + rcx*4], edx
jmp .sva_peak_done
.sva_peak_set:
mov [r10 + rcx*4], eax
.sva_peak_done:
inc ecx
jmp .sva_loop
.sva_done:
ret
RenderUI:
push rbp
mov rbp, rsp
push rbx
push rsi
push rdi
push r12
push r13
push r14
push r15
sub rsp, 104
mov [rbp-64], rcx
xor r13d, r13d
mov qword [rbp-72], 0
mov rcx, [rbp-64]
call CreateCompatibleDC
test rax, rax
jz .dc_fallback
mov r12, rax
mov rcx, [rbp-64]
mov edx, WIN_CLIENT_W
mov r8d, WIN_CLIENT_H
call CreateCompatibleBitmap
test rax, rax
jz .dc_del_fallback
mov r13, rax
mov rcx, r12
mov rdx, r13
call SelectObject
mov [rbp-72], rax
jmp .dc_ready
.dc_del_fallback:
mov rcx, r12
call DeleteDC
.dc_fallback:
mov r12, [rbp-64]
xor r13d, r13d
.dc_ready:
mov rcx, r12
mov edx, TRANSPARENT
call SetBkMode
lea rax, [rel g_rect]
mov dword [rax], 0
mov dword [rax+4], 0
mov dword [rax+8], WIN_CLIENT_W
mov dword [rax+12], WIN_CLIENT_H
mov rcx, r12
mov rdx, rax
mov r8, [rel g_hBrBg]
call FillRect
lea rax, [rel g_rect]
mov dword [rax], 0
mov dword [rax+4], 0
mov dword [rax+8], WIN_CLIENT_W
mov dword [rax+12], 48
mov rcx, r12
mov rdx, rax
mov r8, [rel g_hBrHeader]
call FillRect
lea rax, [rel g_rect]
mov dword [rax], 0
mov dword [rax+4], 47
mov dword [rax+8], WIN_CLIENT_W
mov dword [rax+12], 48
mov rcx, r12
mov rdx, rax
mov r8, [rel g_hBrTrackBg]
call FillRect
mov rcx, r12
mov rdx, [rel g_hPenNull]
call SelectObject
mov rcx, r12
mov rdx, [rel g_hBrAccent]
call SelectObject
mov rcx, r12
mov edx, 24
mov r8d, 18
mov r9d, 36
mov qword [rsp+32], 30
call Ellipse
mov rcx, r12
mov rdx, [rel g_hFontBrand]
call SelectObject
mov rcx, r12
lea rdx, [rel brand_title]
mov r8d, 46
mov r9d, 10
mov qword [rsp+32], 168
mov qword [rsp+40], 38
mov qword [rsp+48], COL_TEXT_PRI
mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
mov edx, 166
mov r8d, 14
mov r9d, 268
mov qword [rsp+32], 34
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov rdx, [rel g_hFontBadge]
call SelectObject
mov rcx, r12
lea rdx, [rel badge_asm]
mov r8d, 166
mov r9d, 14
mov qword [rsp+32], 268
mov qword [rsp+40], 34
mov qword [rsp+48], COL_ACCENT
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
mov rdx, [rel g_hFontSmall]
call SelectObject
mov rcx, r12
lea rdx, [rel header_right]
mov r8d, 520
mov r9d, 10
mov qword [rsp+32], 736
mov qword [rsp+40], 38
mov qword [rsp+48], COL_TEXT_MUTED
mov qword [rsp+56], DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
; Main Now-Playing Card
mov rcx, r12
mov edx, 24
mov r8d, 64
mov r9d, 736
mov qword [rsp+32], 208
mov qword [rsp+40], 16
mov rax, [rel g_hBrCard]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov edx, 42
mov r8d, 82
mov r9d, 150
mov qword [rsp+32], 190
mov qword [rsp+40], 14
mov rax, [rel g_hBrCardInner]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov rdx, [rel g_hPenDiscRing]
call SelectObject
mov rcx, r12
mov rdx, [rel g_hBrDiscOuter]
call SelectObject
mov rcx, r12
mov edx, 52
mov r8d, 92
mov r9d, 140
mov qword [rsp+32], 180
call Ellipse
mov rcx, r12
mov rdx, [rel g_hPenDiscRing]
call SelectObject
mov rcx, r12
mov rdx, [rel g_hBrDiscOuter]
call SelectObject
mov rcx, r12
mov edx, 64
mov r8d, 104
mov r9d, 128
mov qword [rsp+32], 168
call Ellipse
mov eax, 0
cmp dword [rel g_playState], STATE_PLAYING
jne .disc_static
mov eax, [rel g_animTick]
and eax, 7
cmp eax, 4
jle .disc_static
mov eax, 2
.disc_static:
mov ebx, eax
mov rcx, r12
mov rdx, [rel g_hPenNull]
call SelectObject
mov rcx, r12
mov rdx, [rel g_hBrAccent]
call SelectObject
mov rcx, r12
mov edx, 80
sub edx, ebx
mov r8d, 120
sub r8d, ebx
mov r9d, 112
add r9d, ebx
mov eax, 152
add eax, ebx
mov [rsp+32], rax
call Ellipse
mov rcx, r12
mov rdx, [rel g_hBrDiscOuter]
call SelectObject
mov rcx, r12
mov edx, 92
mov r8d, 132
mov r9d, 100
mov qword [rsp+32], 140
call Ellipse
mov rcx, r12
mov rdx, [rel g_hFontTitle]
call SelectObject
mov rcx, r12
lea rdx, [rel g_displayName]
mov r8d, 174
mov r9d, 86
mov qword [rsp+32], 714
mov qword [rsp+40], 118
mov qword [rsp+48], COL_TEXT_PRI
mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
mov edx, 174
mov r8d, 128
mov r9d, 266
mov qword [rsp+32], 152
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov edx, 276
mov r8d, 128
mov r9d, 368
mov qword [rsp+32], 152
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov edx, 378
mov r8d, 128
mov r9d, 474
mov qword [rsp+32], 152
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov edx, 484
mov r8d, 128
mov r9d, 560
mov qword [rsp+32], 152
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov rdx, [rel g_hFontBadge]
call SelectObject
mov rcx, r12
lea rdx, [rel g_pillBr]
mov r8d, 174
mov r9d, 128
mov qword [rsp+32], 266
mov qword [rsp+40], 152
mov qword [rsp+48], COL_ACCENT
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
lea rdx, [rel g_pillSr]
mov r8d, 276
mov r9d, 128
mov qword [rsp+32], 368
mov qword [rsp+40], 152
mov qword [rsp+48], COL_TEXT_PRI
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
lea rdx, [rel g_pillFr]
mov r8d, 378
mov r9d, 128
mov qword [rsp+32], 474
mov qword [rsp+40], 152
mov qword [rsp+48], COL_TEXT_PRI
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
lea rdx, [rel text_pill_dash]
cmp dword [rel g_hasValidFile], 1
jne .ch_label_ok
lea rdx, [rel text_ch_stereo]
cmp dword [rel g_rwcInfo+12], 1
jne .ch_label_ok
lea rdx, [rel text_ch_mono]
.ch_label_ok:
mov rcx, r12
mov r8d, 484
mov r9d, 128
mov qword [rsp+32], 560
mov qword [rsp+40], 152
mov qword [rsp+48], COL_BLUE
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
cmp dword [rel g_plCount], 0
jle .pl_pill_skip
mov rcx, r12
mov edx, 570
mov r8d, 128
mov r9d, 646
mov qword [rsp+32], 152
mov qword [rsp+40], 10
mov rax, [rel g_hBrPill]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
lea rdx, [rel g_plPill]
mov r8d, 570
mov r9d, 128
mov qword [rsp+32], 646
mov qword [rsp+40], 152
mov qword [rsp+48], COL_TEXT_SEC
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
.pl_pill_skip:
mov rcx, r12
mov rdx, [rel g_hFontBody]
call SelectObject
mov rcx, r12
lea rdx, [rel g_statusText]
mov r8d, 174
mov r9d, 162
mov qword [rsp+32], 714
mov qword [rsp+40], 188
mov qword [rsp+48], COL_TEXT_SEC
mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS | DT_NOPREFIX
call DrawTextBox
; Live 32-Band Visualizer Card
mov rcx, r12
mov edx, 24
mov r8d, 222
mov r9d, 736
mov qword [rsp+32], 316
mov qword [rsp+40], 14
mov rax, [rel g_hBrCard]
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
mov rcx, r12
mov rdx, [rel g_hFontBadge]
call SelectObject
lea rdx, [rel text_vis_label]
cmp dword [rel g_visMode], 1
jne .vh_lbl_ok
lea rdx, [rel text_vis_label_wave]
.vh_lbl_ok:
mov rcx, r12
mov r8d, 40
mov r9d, 228
mov qword [rsp+32], 140
mov qword [rsp+40], 244
mov qword [rsp+48], COL_TEXT_MUTED
mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rcx, r12
mov rdx, [rel g_hFontSmall]
call SelectObject
mov rcx, r12
lea rdx, [rel text_vis_hint]
mov r8d, 150
mov r9d, 228
mov qword [rsp+32], 420
mov qword [rsp+40], 244
mov qword [rsp+48], COL_TEXT_MUTED
mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
mov rax, [rel g_hBrPill]
cmp dword [rel g_hoverBtn], BTN_EQ
jne .eq_bg_ok
mov rax, [rel g_hBrBtnHover]
.eq_bg_ok:
mov rcx, r12
mov edx, EQ_X
mov r8d, EQ_Y
mov r9d, EQ_X + EQ_W
mov qword [rsp+32], EQ_Y + EQ_H
mov qword [rsp+40], 8
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
lea rdx, [rel text_eq_flat]
cmp dword [rel g_eqMode], 1
jne .eq_t2
lea rdx, [rel text_eq_bass]
jmp .eq_t_ok
.eq_t2:
cmp dword [rel g_eqMode], 2
jne .eq_t3
lea rdx, [rel text_eq_vocal]
jmp .eq_t_ok
.eq_t3:
cmp dword [rel g_eqMode], 3
jne .eq_t_ok
lea rdx, [rel text_eq_bright]
.eq_t_ok:
mov rcx, r12
mov r8d, EQ_X
mov r9d, EQ_Y
mov qword [rsp+32], EQ_X + EQ_W
mov qword [rsp+40], EQ_Y + EQ_H
mov qword [rsp+48], COL_ACCENT
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
cmp dword [rel g_visMode], 1
jne .vis_bars_mode
mov rcx, r12
mov rdx, [rel g_hPenAccent]
call SelectObject
mov [rbp-80], rax
lea r14, [rel g_waveBuf]
xor ebx, ebx
.wave_loop:
cmp ebx, 128
jae .wave_end
mov eax, ebx
imul eax, 672
shr eax, 7
add eax, 44
mov esi, eax
movsx eax, word [r14 + rbx*2]
imul eax, 26
sar eax, 15
mov edi, 278
sub edi, eax
test ebx, ebx
jnz .wave_lineto
mov rcx, r12
mov edx, esi
mov r8d, edi
xor r9d, r9d
call MoveToEx
jmp .wave_next
.wave_lineto:
mov rcx, r12
mov edx, esi
mov r8d, edi
call LineTo
.wave_next:
inc ebx
jmp .wave_loop
.wave_end:
mov rcx, r12
mov rdx, [rbp-80]
call SelectObject
jmp .vis_done

.vis_bars_mode:
    lea r14, [rel g_visBars]
    lea r15, [rel g_visPeaks]
    xor ebx, ebx
.vis_loop:
    cmp ebx, 32
    jae .vis_done

    mov eax, ebx
    imul eax, 21
    add eax, 41
    mov esi, eax
    add eax, 14
    mov edi, eax

    lea rax, [rel g_rect]
    mov [rax], esi
    mov dword [rax+4], 248
    mov [rax+8], edi
    mov dword [rax+12], 304
    mov rcx, r12
    mov rdx, rax
    mov r8, [rel g_hBrVisIdle]
    call FillRect

    mov eax, [r14 + rbx*4]
    cmp eax, 56
    jbe .vis_h_ok
    mov eax, 56
.vis_h_ok:
    test eax, eax
    jz .vis_next

    mov r8, [rel g_hBrBlue]
    cmp eax, 20
    jb .vis_col_ok
    mov r8, [rel g_hBrAccent]
    cmp eax, 42
    jb .vis_col_ok
    mov r8, [rel g_hBrCoral]
.vis_col_ok:
    mov edx, 304
    sub edx, eax
    lea rax, [rel g_rect]
    mov [rax], esi
    mov [rax+4], edx
    mov [rax+8], edi
    mov dword [rax+12], 304
    mov rcx, r12
    mov rdx, rax
    call FillRect

    mov eax, [r15 + rbx*4]
    cmp eax, 54
    jbe .vis_pk_ok
    mov eax, 54
.vis_pk_ok:
    test eax, eax
    jz .vis_next
    mov edx, 302
    sub edx, eax
    lea rax, [rel g_rect]
    mov [rax], esi
    mov [rax+4], edx
    mov [rax+8], edi
    add edx, 2
    mov [rax+12], edx
    mov rcx, r12
    mov rdx, rax
    mov r8, [rel g_hBrAccentHover]
    call FillRect

.vis_next:
    inc ebx
    jmp .vis_loop
.vis_done:

    ; 5) Progress bar rail (x=24..736, y=330..336)
    mov rcx, r12
    mov edx, 24
    mov r8d, 330
    mov r9d, 736
    mov qword [rsp+32], 336
    mov qword [rsp+40], 6
    mov rax, [rel g_hBrTrackBg]
    mov [rsp+48], rax
    mov rax, [rel g_hPenNull]
    mov [rsp+56], rax
    call FillRoundedBox

    xor r14d, r14d
    mov ecx, [rel g_rwcInfo]            ; total_chunks
    test ecx, ecx
    jz .prog_zero
    mov eax, [rel g_curFrame]
    cmp eax, ecx
    jbe .prog_calc
    mov eax, ecx
.prog_calc:
    imul rax, 712
    xor edx, edx
    div rcx
    mov r14d, eax
.prog_zero:
    cmp r14d, 4
    jb .prog_thumb
    mov rcx, r12
    mov edx, 24
    mov r8d, 330
    mov r9d, 24
    add r9d, r14d
    mov qword [rsp+32], 336
    mov qword [rsp+40], 6
    mov rax, [rel g_hBrAccent]
    mov [rsp+48], rax
    mov rax, [rel g_hPenNull]
    mov [rsp+56], rax
    call FillRoundedBox

.prog_thumb:
    mov rcx, r12
    mov rdx, [rel g_hPenNull]
    call SelectObject
    mov rcx, r12
    mov rdx, [rel g_hBrAccentHover]
    call SelectObject
    mov eax, 24
    add eax, r14d
    mov rcx, r12
    mov edx, eax
    sub edx, 6
    mov r8d, 327
    mov r9d, eax
    add r9d, 6
    mov qword [rsp+32], 339
    call Ellipse

    ; Timestamps & chunk counter
    mov rcx, r12
    mov rdx, [rel g_hFontSmall]
    call SelectObject

    mov rcx, r12
    lea rdx, [rel g_timeLeft]
    mov r8d, 24
    mov r9d, 339
    mov qword [rsp+32], 120
    mov qword [rsp+40], 356
    mov qword [rsp+48], COL_TEXT_SEC
    mov qword [rsp+56], DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    mov rcx, r12
    lea rdx, [rel g_frameProg]
    mov r8d, 260
    mov r9d, 339
    mov qword [rsp+32], 500
    mov qword [rsp+40], 356
    mov qword [rsp+48], COL_TEXT_MUTED
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    mov rcx, r12
    lea rdx, [rel g_timeRight]
    mov r8d, 640
    mov r9d, 339
    mov qword [rsp+32], 736
    mov qword [rsp+40], 356
    mov qword [rsp+48], COL_TEXT_SEC
    mov qword [rsp+56], DT_RIGHT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    ; 6) Transport Buttons
    mov rax, [rel g_hBrBtn]
    cmp dword [rel g_hoverBtn], BTN_OPEN
    jne .ob_br1
    mov rax, [rel g_hBrBtnHover]
.ob_br1:
    cmp dword [rel g_pressBtn], BTN_OPEN
    jne .ob_br2
    mov rax, [rel g_hBrBtnPress]
.ob_br2:
    mov rcx, r12
    mov edx, OPEN_X
    mov r8d, OPEN_Y
    mov r9d, OPEN_X + OPEN_W
    mov qword [rsp+32], OPEN_Y + OPEN_H
    mov qword [rsp+40], 12
    mov [rsp+48], rax
    mov rax, [rel g_hPenBorder]
    mov [rsp+56], rax
    call FillRoundedBox

    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_open_btn]
    mov r8d, OPEN_X
    mov r9d, OPEN_Y
    mov qword [rsp+32], OPEN_X + OPEN_W
    mov qword [rsp+40], OPEN_Y + OPEN_H
    mov qword [rsp+48], COL_TEXT_PRI
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    ; Previous Track Button
    mov rax, [rel g_hBrBtn]
    cmp dword [rel g_hoverBtn], BTN_PREV
    jne .prv_ok
    mov rax, [rel g_hBrBtnHover]
.prv_ok:
    mov rcx, r12
    mov edx, PREV_X
    mov r8d, PREV_Y
    mov r9d, PREV_X + PREV_W
    mov qword [rsp+32], PREV_Y + PREV_H
    mov qword [rsp+40], 12
    mov [rsp+48], rax
    mov rax, [rel g_hPenBorder]
    mov [rsp+56], rax
    call FillRoundedBox
    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_prev_sym]
    mov r8d, PREV_X
    mov r9d, PREV_Y
    mov qword [rsp+32], PREV_X + PREV_W
    mov qword [rsp+40], PREV_Y + PREV_H
    mov qword [rsp+48], COL_TEXT_PRI
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    ; Play / Pause Pill Button
    mov rax, [rel g_hBrAccent]
    cmp dword [rel g_hoverBtn], BTN_PLAY
    jne .pb_br1
    mov rax, [rel g_hBrAccentHover]
.pb_br1:
    cmp dword [rel g_pressBtn], BTN_PLAY
    jne .pb_br2
    mov rax, [rel g_hBrAccentDark]
.pb_br2:
    mov rcx, r12
    mov edx, PLAY_X
    mov r8d, PLAY_Y
    mov r9d, PLAY_X + PLAY_W
    mov qword [rsp+32], PLAY_Y + PLAY_H
    mov qword [rsp+40], 24
    mov [rsp+48], rax
    mov rax, [rel g_hPenNull]
    mov [rsp+56], rax
    call FillRoundedBox

    cmp dword [rel g_playState], STATE_PLAYING
    je .draw_pause_icon
    lea rax, [rel g_polyPts]
    mov dword [rax],    PLAY_X + 22
    mov dword [rax+4],  PLAY_Y + 17
    mov dword [rax+8],  PLAY_X + 22
    mov dword [rax+12], PLAY_Y + 33
    mov dword [rax+16], PLAY_X + 35
    mov dword [rax+20], PLAY_Y + 25
    mov rcx, r12
    mov rdx, [rel g_hPenNull]
    call SelectObject
    mov rcx, r12
    mov rdx, [rel g_hBrBg]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel g_polyPts]
    mov r8d, 3
    call Polygon
    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_play_btn]
    mov r8d, PLAY_X + 42
    mov r9d, PLAY_Y
    mov qword [rsp+32], PLAY_X + PLAY_W - 12
    mov qword [rsp+40], PLAY_Y + PLAY_H
    mov qword [rsp+48], COL_TEXT_DARK
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox
    jmp .draw_next_btn

.draw_pause_icon:
    lea rax, [rel g_rect]
    mov dword [rax],    PLAY_X + 20
    mov dword [rax+4],  PLAY_Y + 17
    mov dword [rax+8],  PLAY_X + 25
    mov dword [rax+12], PLAY_Y + 33
    mov rcx, r12
    mov rdx, rax
    mov r8, [rel g_hBrBg]
    call FillRect
    lea rax, [rel g_rect]
    mov dword [rax],    PLAY_X + 29
    mov dword [rax+4],  PLAY_Y + 17
    mov dword [rax+8],  PLAY_X + 34
    mov dword [rax+12], PLAY_Y + 33
    mov rcx, r12
    mov rdx, rax
    mov r8, [rel g_hBrBg]
    call FillRect
    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_pause_btn]
    mov r8d, PLAY_X + 40
    mov r9d, PLAY_Y
    mov qword [rsp+32], PLAY_X + PLAY_W - 8
    mov qword [rsp+40], PLAY_Y + PLAY_H
    mov qword [rsp+48], COL_TEXT_DARK
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

.draw_next_btn:
    mov rax, [rel g_hBrBtn]
    cmp dword [rel g_hoverBtn], BTN_NEXT
    jne .nxt_ok
    mov rax, [rel g_hBrBtnHover]
.nxt_ok:
    mov rcx, r12
    mov edx, NEXT_X
    mov r8d, NEXT_Y
    mov r9d, NEXT_X + NEXT_W
    mov qword [rsp+32], NEXT_Y + NEXT_H
    mov qword [rsp+40], 12
    mov [rsp+48], rax
    mov rax, [rel g_hPenBorder]
    mov [rsp+56], rax
    call FillRoundedBox
    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_next_sym]
    mov r8d, NEXT_X
    mov r9d, NEXT_Y
    mov qword [rsp+32], NEXT_X + NEXT_W
    mov qword [rsp+40], NEXT_Y + NEXT_H
    mov qword [rsp+48], COL_TEXT_PRI
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

.draw_stop_btn:
    mov rax, [rel g_hBrBtn]
    cmp dword [rel g_hoverBtn], BTN_STOP
    jne .sb_br1
    mov rax, [rel g_hBrBtnHover]
.sb_br1:
    cmp dword [rel g_pressBtn], BTN_STOP
    jne .sb_br2
    mov rax, [rel g_hBrBtnPress]
.sb_br2:
    mov rcx, r12
    mov edx, STOP_X
    mov r8d, STOP_Y
    mov r9d, STOP_X + STOP_W
    mov qword [rsp+32], STOP_Y + STOP_H
    mov qword [rsp+40], 12
    mov [rsp+48], rax
    mov rax, [rel g_hPenBorder]
    mov [rsp+56], rax
    call FillRoundedBox
    lea rax, [rel g_rect]
    mov dword [rax],    STOP_X + 14
    mov dword [rax+4],  STOP_Y + 14
    mov dword [rax+8],  STOP_X + 24
    mov dword [rax+12], STOP_Y + 24
    mov rcx, r12
    mov rdx, rax
    mov r8, [rel g_hBrCoral]
    call FillRect
    mov rcx, r12
    mov rdx, [rel g_hFontBtn]
    call SelectObject
    mov rcx, r12
    lea rdx, [rel text_stop_btn]
    mov r8d, STOP_X + 26
    mov r9d, STOP_Y
    mov qword [rsp+32], STOP_X + STOP_W - 6
    mov qword [rsp+40], STOP_Y + STOP_H
    mov qword [rsp+48], COL_TEXT_PRI
    mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
    call DrawTextBox

    ; Repeat Mode Button
    mov rax, [rel g_hBrBtn]
    cmp dword [rel g_hoverBtn], BTN_REPEAT
    jne .rpt_bg
    mov rax, [rel g_hBrBtnHover]
.rpt_bg:
    mov rcx, r12
    mov edx, RPT_X
    mov r8d, RPT_Y
    mov r9d, RPT_X + RPT_W
    mov qword [rsp+32], RPT_Y + RPT_H
    mov qword [rsp+40], 12
    mov [rsp+48], rax
    mov rax, [rel g_hPenBorder]
    mov [rsp+56], rax
    call FillRoundedBox
    lea rdx, [rel text_rpt_off]
    mov r10d, COL_TEXT_MUTED

cmp dword [rel g_repeatMode], 1
jne .rpt_chk1
lea rdx, [rel text_rpt_all]
mov r10d, COL_ACCENT
jmp .rpt_draw
.rpt_chk1:
cmp dword [rel g_repeatMode], 2
jne .rpt_draw
lea rdx, [rel text_rpt_one]
mov r10d, COL_ACCENT
.rpt_draw:
mov rcx, r12
mov r8d, RPT_X
mov r9d, RPT_Y
mov qword [rsp+32], RPT_X + RPT_W
mov qword [rsp+40], RPT_Y + RPT_H
mov [rsp+48], r10
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
; Mute Button
mov rax, [rel g_hBrBtn]
cmp dword [rel g_hoverBtn], BTN_MUTE
jne .mt_bg
mov rax, [rel g_hBrBtnHover]
.mt_bg:
mov rcx, r12
mov edx, MUTE_X
mov r8d, MUTE_Y
mov r9d, MUTE_X + MUTE_W
mov qword [rsp+32], MUTE_Y + MUTE_H
mov qword [rsp+40], 12
mov [rsp+48], rax
mov rax, [rel g_hPenBorder]
mov [rsp+56], rax
call FillRoundedBox
lea rdx, [rel text_mute_off]
mov r10d, COL_ACCENT
cmp dword [rel g_muted], 1
jne .mt_draw
lea rdx, [rel text_mute_on]
mov r10d, COL_CORAL
.mt_draw:
mov rcx, r12
mov r8d, MUTE_X
mov r9d, MUTE_Y
mov qword [rsp+32], MUTE_X + MUTE_W
mov qword [rsp+40], MUTE_Y + MUTE_H
mov [rsp+48], r10
mov qword [rsp+56], DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX
call DrawTextBox
; Volume Slider
mov rcx, r12
mov edx, VOL_X
mov r8d, VOL_Y
mov r9d, VOL_X + VOL_W
mov qword [rsp+32], VOL_Y + VOL_H
mov qword [rsp+40], 6
mov rax, [rel g_hBrTrackBg]
mov [rsp+48], rax
mov rax, [rel g_hPenNull]
mov [rsp+56], rax
call FillRoundedBox
xor r14d, r14d
cmp dword [rel g_muted], 1
je .vol_fill_ok
mov eax, [rel g_volume]
imul eax, VOL_W
xor edx, edx
mov ecx, 100
div ecx
mov r14d, eax
.vol_fill_ok:
cmp r14d, 4
jb .vol_thumb
mov rcx, r12
mov edx, VOL_X
mov r8d, VOL_Y
mov r9d, VOL_X
add r9d, r14d
mov qword [rsp+32], VOL_Y + VOL_H
mov qword [rsp+40], 6
mov rax, [rel g_hBrAccent]
mov [rsp+48], rax
mov rax, [rel g_hPenNull]
mov [rsp+56], rax
call FillRoundedBox
.vol_thumb:
mov rcx, r12
mov rdx, [rel g_hPenNull]
call SelectObject
mov rcx, r12
mov rdx, [rel g_hBrAccentHover]
call SelectObject
mov eax, VOL_X
add eax, r14d
mov rcx, r12
mov edx, eax
sub edx, 6
mov r8d, VOL_Y - 3
mov r9d, eax
add r9d, 6
mov qword [rsp+32], VOL_Y + 9
call Ellipse
test r13, r13
jz .skip_blit
mov rcx, [rbp-64]
xor edx, edx
xor r8d, r8d
mov r9d, WIN_CLIENT_W
mov qword [rsp+32], WIN_CLIENT_H
mov [rsp+40], r12
mov qword [rsp+48], 0
mov qword [rsp+56], 0
mov qword [rsp+64], SRCCOPY
call BitBlt
mov rcx, r12
mov rdx, [rbp-72]
call SelectObject
mov rcx, r13
call DeleteObject
mov rcx, r12
call DeleteDC
.skip_blit:
add rsp, 104
pop r15
pop r14
pop r13
pop r12
pop rdi
pop rsi
pop rbx
pop rbp
ret
; -----------------------------------------------------------------------------
; RefreshTimeStrings
; -----------------------------------------------------------------------------
RefreshTimeStrings:
    sub rsp, 56
    mov eax, [rel g_rwcInfo+8]
    test eax, eax
    jz .rts_zero

    mov ecx, eax
    mov rax, [rel g_curSamples]
    xor edx, edx
    div rcx
    xor edx, edx
    mov ecx, 60
    div ecx
    mov r8d, eax
    mov r9d, edx
    lea rcx, [rel g_timeLeft]
    lea rdx, [rel text_time_fmt]
    call wsprintfA

    mov eax, [rel g_totalSeconds]
    xor edx, edx
    mov ecx, 60
    div ecx
    mov r8d, eax
    mov r9d, edx
    lea rcx, [rel g_timeRight]
    lea rdx, [rel text_time_fmt]
    call wsprintfA

lea rcx, [rel g_frameProg]
lea rdx, [rel text_frame_prog_fmt]
mov r8d, [rel g_curFrame]
mov r9d, [rel g_rwcInfo]
call wsprintfA
jmp .rts_done
.rts_zero:
lea rcx, [rel g_timeLeft]
lea rdx, [rel text_time_fmt]
xor r8d, r8d
xor r9d, r9d
call wsprintfA
lea rcx, [rel g_timeRight]
lea rdx, [rel text_time_fmt]
xor r8d, r8d
xor r9d, r9d
call wsprintfA
mov byte [rel g_frameProg], 0
.rts_done:
add rsp, 56
ret
RequestRedraw:
sub rsp, 40
mov rcx, [rel g_hWnd]
test rcx, rcx
jz .rr_done
xor edx, edx
xor r8d, r8d
call InvalidateRect
.rr_done:
add rsp, 40
ret
; -----------------------------------------------------------------------------
; WndProc
; -----------------------------------------------------------------------------
WndProc:
push rbp
mov rbp, rsp
sub rsp, 128
mov [rbp-8], rcx
mov [rbp-16], rdx
mov [rbp-24], r8
mov [rbp-32], r9
cmp dword [rbp-16], WM_CREATE
je .on_create
cmp dword [rbp-16], WM_ERASEBKGND
je .on_erase
cmp dword [rbp-16], WM_PAINT
je .on_paint
cmp dword [rbp-16], WM_MOUSEMOVE
je .on_mousemove
cmp dword [rbp-16], WM_LBUTTONDOWN
je .on_lbuttondown
cmp dword [rbp-16], WM_LBUTTONUP
je .on_lbuttonup
cmp dword [rbp-16], WM_KEYDOWN
je .on_keydown
cmp dword [rbp-16], WM_DROPFILES
je .on_dropfiles
cmp dword [rbp-16], WM_TIMER
je .on_timer
cmp dword [rbp-16], WM_DESTROY
je .on_destroy
.default:
mov rcx, [rbp-8]
mov edx, [rbp-16]
mov r8, [rbp-24]
mov r9, [rbp-32]
call DefWindowProcA
jmp .return
.on_create:
call mp3_audio_init_lock
mov dword [rel g_volume], 85
mov dword [rel g_repeatMode], 1
mov ecx, 85
call mp3_audio_set_volume
call CreateThemeResources
lea rcx, [rel g_displayName]
lea rdx, [rel text_no_file_title]
mov r8d, 259
call CopyString
lea rcx, [rel g_statusText]
lea rdx, [rel text_no_file_sub]
mov r8d, 159
call CopyString
lea rcx, [rel g_pillBr]
lea rdx, [rel text_pill_dash]
mov r8d, 31
call CopyString
lea rcx, [rel g_pillSr]
lea rdx, [rel text_pill_dash]
mov r8d, 31
call CopyString
lea rcx, [rel g_pillFr]
lea rdx, [rel text_pill_dash]
mov r8d, 31
call CopyString
call RefreshTimeStrings
mov rcx, [rbp-8]
mov edx, 1
call DragAcceptFiles
mov rcx, [rbp-8]
mov edx, ID_TIMER_UI
mov r8d, 40
xor r9d, r9d
call SetTimer
xor eax, eax
jmp .return
.on_erase:
mov eax, 1
jmp .return
.on_paint:
mov rcx, [rbp-8]
lea rdx, [rel g_ps]
call BeginPaint
mov rcx, rax
call RenderUI
mov rcx, [rbp-8]
lea rdx, [rel g_ps]
call EndPaint
xor eax, eax
jmp .return
.on_mousemove:
mov eax, dword [rbp-32]
movsx ecx, ax
shr eax, 16
movsx edx, ax
mov [rbp-40], ecx
mov [rbp-44], edx
cmp dword [rel g_volDragging], 1
jne .mm_chk_seek
call ComputeVolumeFromX
call RequestRedraw
mov rcx, [rel g_hCursorHand]
call SetCursor
xor eax, eax
jmp .return
.mm_chk_seek:
cmp dword [rel g_seeking], 1
jne .mm_normal
call ComputeSeekFromX
call RefreshTimeStrings
call RequestRedraw
mov rcx, [rel g_hCursorHand]
call SetCursor
xor eax, eax
jmp .return
.mm_normal:
call HitTestSeekBar
mov [rel g_hoverSeek], eax
mov ecx, [rbp-40]
mov edx, [rbp-44]
call HitTestButton
cmp eax, [rel g_hoverBtn]
je .mm_cursor
mov [rel g_hoverBtn], eax
call RequestRedraw
.mm_cursor:
mov rcx, [rel g_hCursorHand]
cmp dword [rel g_hoverBtn], BTN_NONE
jne .mm_setcur
cmp dword [rel g_hoverSeek], 0
jne .mm_setcur
mov rcx, [rel g_hCursorArrow]
.mm_setcur:
call SetCursor
xor eax, eax
jmp .return
.on_lbuttondown:
mov eax, dword [rbp-32]
movsx ecx, ax
shr eax, 16
movsx edx, ax
mov [rbp-40], ecx
mov [rbp-44], edx
call HitTestVolBar
test eax, eax
jz .lbd_chk_seek
mov dword [rel g_volDragging], 1
mov rcx, [rbp-8]
call SetCapture
mov ecx, [rbp-40]
call ComputeVolumeFromX
call RequestRedraw
xor eax, eax
jmp .return
.lbd_chk_seek:
cmp dword [rel g_hasValidFile], 1
jne .lbd_buttons
call HitTestSeekBar
test eax, eax
jz .lbd_buttons
mov dword [rel g_seeking], 1
mov rcx, [rbp-8]
call SetCapture
mov ecx, [rbp-40]
call ComputeSeekFromX
call RefreshTimeStrings
call RequestRedraw
xor eax, eax
jmp .return
.lbd_buttons:
mov ecx, [rbp-40]
mov edx, [rbp-44]
call HitTestButton
mov [rel g_pressBtn], eax
test eax, eax
jz .lbd_done
call RequestRedraw
.lbd_done:
xor eax, eax
jmp .return
.on_lbuttonup:
mov eax, dword [rbp-32]
movsx ecx, ax
shr eax, 16
movsx edx, ax
mov [rbp-40], ecx
mov [rbp-44], edx
cmp dword [rel g_volDragging], 1
jne .lbu_chk_seek
mov dword [rel g_volDragging], 0
call ReleaseCapture
mov ecx, [rbp-40]
call ComputeVolumeFromX
call RequestRedraw
xor eax, eax
jmp .return
.lbu_chk_seek:
cmp dword [rel g_seeking], 1
jne .lbu_buttons
mov dword [rel g_seeking], 0
call ReleaseCapture
mov ecx, [rbp-40]
call ComputeSeekFromX
mov [rel g_seekTargetByte], eax
mov [rel g_seekTargetFrame], r8d
mov [rel g_seekTargetSamples], r9
mov [rel g_startByte], eax
mov [rel g_startFrame], r8d
mov [rel g_startSamples], r9
cmp dword [rel g_playState], STATE_STOPPED
je .lbu_seek_done
mov dword [rel g_seekReq], 1
call mp3_audio_reset
.lbu_seek_done:
call RefreshTimeStrings
call RequestRedraw
xor eax, eax
jmp .return
.lbu_buttons:
mov ecx, [rbp-40]
mov edx, [rbp-44]
call HitTestButton
mov r10d, [rel g_pressBtn]
mov dword [rel g_pressBtn], BTN_NONE
cmp eax, r10d
jne .lbu_redraw
cmp eax, BTN_OPEN
je .action_open
cmp eax, BTN_PREV
je .action_prev
cmp eax, BTN_PLAY
je .action_toggle_play
cmp eax, BTN_NEXT
je .action_next
cmp eax, BTN_STOP
je .action_stop
cmp eax, BTN_REPEAT
je .action_repeat
cmp eax, BTN_MUTE
je .action_mute
cmp eax, BTN_EQ
je .action_eq
cmp eax, BTN_VIS
je .action_vis
.lbu_redraw:
call RequestRedraw
xor eax, eax
jmp .return
.on_keydown:
mov eax, dword [rbp-24]
cmp eax, VK_SPACE
je .action_toggle_play
cmp eax, VK_O
je .action_open
cmp eax, VK_S
je .action_stop
cmp eax, VK_LEFT
je .action_seek_back
cmp eax, VK_RIGHT
je .action_seek_fwd
cmp eax, VK_UP
je .action_vol_up
cmp eax, VK_DOWN
je .action_vol_down
cmp eax, VK_M
je .action_mute
cmp eax, VK_N
je .action_next
cmp eax, VK_P
je .action_prev
cmp eax, VK_V
je .action_vis
cmp eax, VK_E
je .action_eq
cmp eax, VK_R
je .action_repeat
jmp .default
.action_seek_back:
mov ecx, -5
call PerformRelativeSeek
call RefreshTimeStrings
call RequestRedraw
xor eax, eax
jmp .return
.action_seek_fwd:
mov ecx, 5
call PerformRelativeSeek
call RefreshTimeStrings
call RequestRedraw
xor eax, eax
jmp .return
.action_vol_up:
mov eax, [rel g_volume]
add eax, 5
cmp eax, 100
jbe .vu_ok
mov eax, 100
.vu_ok:
mov [rel g_volume], eax
mov dword [rel g_muted], 0
mov ecx, eax
call mp3_audio_set_volume
call RequestRedraw
xor eax, eax
jmp .return
.action_vol_down:
mov eax, [rel g_volume]
sub eax, 5
jns .vd_ok
xor eax, eax
.vd_ok:
mov [rel g_volume], eax
mov ecx, eax
call mp3_audio_set_volume
call RequestRedraw
xor eax, eax
jmp .return
.action_mute:
xor dword [rel g_muted], 1
mov ecx, [rel g_volume]
cmp dword [rel g_muted], 1
jne .mt_apply
xor ecx, ecx
.mt_apply:
call mp3_audio_set_volume
call RequestRedraw
xor eax, eax
jmp .return
.action_eq:
mov eax, [rel g_eqMode]
inc eax
and eax, 3
mov [rel g_eqMode], eax
mov ecx, eax
call mp3_audio_set_eq_mode
call RequestRedraw
xor eax, eax
jmp .return
.action_vis:
xor dword [rel g_visMode], 1
call RequestRedraw
xor eax, eax
jmp .return
.action_repeat:
mov eax, [rel g_repeatMode]
inc eax
cmp eax, 3
jb .rp_ok
xor eax, eax
.rp_ok:
mov [rel g_repeatMode], eax
call RequestRedraw
xor eax, eax
jmp .return
.action_prev:
cmp dword [rel g_plCount], 0
jle .ap_done
call StopPlayback
mov eax, [rel g_plIndex]
test eax, eax
jz .ap_wrap
dec eax
jmp .ap_load
.ap_wrap:
mov eax, [rel g_plCount]
dec eax
.ap_load:
mov ecx, eax
call PlaylistLoadIndex
cmp dword [rel g_hasValidFile], 1
jne .ap_done
call StartPlayback
.ap_done:
call RequestRedraw
xor eax, eax
jmp .return
.action_next:
cmp dword [rel g_plCount], 0
jle .an_done
call StopPlayback
mov eax, [rel g_plIndex]
inc eax
cmp eax, [rel g_plCount]
jb .an_load
xor eax, eax
.an_load:
mov ecx, eax
call PlaylistLoadIndex
cmp dword [rel g_hasValidFile], 1
jne .an_done
call StartPlayback
.an_done:
call RequestRedraw
xor eax, eax
jmp .return
.on_dropfiles:
call StopPlayback
mov rcx, [rbp-24]
mov edx, 0xFFFFFFFF
xor r8d, r8d
xor r9d, r9d
call DragQueryFileA
mov [rbp-48], eax
xor r10d, r10d
mov [rbp-52], r10d
mov eax, [rel g_plCount]
mov [rbp-56], eax
.drop_loop:
mov eax, [rbp-52]
cmp eax, [rbp-48]
jae .drop_done
mov rcx, [rbp-24]
mov edx, eax
lea r8, [rel g_filePath]
mov r9d, 260
call DragQueryFileA
lea rcx, [rel g_filePath]
call PlaylistAddPath
inc dword [rbp-52]
jmp .drop_loop
.drop_done:
mov rcx, [rbp-24]
call DragFinish
mov ecx, [rbp-56]
cmp ecx, [rel g_plCount]
jb .drop_load
xor ecx, ecx
.drop_load:
call PlaylistLoadIndex
call RequestRedraw
xor eax, eax
jmp .return
.action_open:
call StopPlayback
mov rcx, [rbp-8]
call OpenRWCDialog
call RequestRedraw
xor eax, eax
jmp .return
.action_toggle_play:
cmp dword [rel g_hasValidFile], 1
jne .action_open
cmp dword [rel g_playState], STATE_PLAYING
je .do_pause
cmp dword [rel g_playState], STATE_PAUSED
je .do_resume
call StartPlayback
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_playing]
mov r8d, 159
call CopyString
call RequestRedraw
xor eax, eax
jmp .return
.do_pause:
mov dword [rel g_playState], STATE_PAUSED
call mp3_audio_pause
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_paused]
mov r8d, 159
call CopyString
call RequestRedraw
xor eax, eax
jmp .return
.do_resume:
mov dword [rel g_playState], STATE_PLAYING
call mp3_audio_resume
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_playing]
mov r8d, 159
call CopyString
call RequestRedraw
xor eax, eax
jmp .return
.action_stop:
call StopPlayback
mov dword [rel g_curFrame], 0
mov qword [rel g_curSamples], 0
mov eax, [rel g_rwcInfo+16]
mov [rel g_startByte], eax
mov dword [rel g_startFrame], 0
mov qword [rel g_startSamples], 0
mov dword [rel g_endReached], 0
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_stopped]
mov r8d, 159
call CopyString
call RefreshTimeStrings
call RequestRedraw
xor eax, eax
jmp .return
.on_timer:
inc dword [rel g_animTick]
cmp dword [rel g_endReached], 1
jne .tm_chk_err
mov dword [rel g_endReached], 0
cmp qword [rel g_hThread], 0
je .tm_end_msg
mov rcx, [rel g_hThread]
mov edx, 500
call WaitForSingleObject
mov rcx, [rel g_hThread]
call CloseHandle
mov qword [rel g_hThread], 0
.tm_end_msg:
cmp dword [rel g_repeatMode], 2
jne .tm_chk_next
call StartPlayback
jmp .tm_chk_err
.tm_chk_next:
cmp dword [rel g_plCount], 1
jle .tm_chk_rep_single
mov eax, [rel g_plIndex]
inc eax
cmp eax, [rel g_plCount]
jb .tm_adv_play
cmp dword [rel g_repeatMode], 1
jne .tm_show_ended
xor eax, eax
.tm_adv_play:
mov ecx, eax
call PlaylistLoadIndex
cmp dword [rel g_hasValidFile], 1
jne .tm_show_ended
call StartPlayback
jmp .tm_chk_err
.tm_chk_rep_single:
cmp dword [rel g_repeatMode], 1
jne .tm_show_ended
call StartPlayback
jmp .tm_chk_err
.tm_show_ended:
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_ended]
mov r8d, 159
call CopyString
.tm_chk_err:
cmp dword [rel g_audioErrFlag], 1
jne .tm_anim
mov dword [rel g_audioErrFlag], 0
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_audio_err]
mov r8d, 159
call CopyString
.tm_anim:
call StepVisualizerAnimation
cmp dword [rel g_seeking], 1
je .tm_draw
call RefreshTimeStrings
.tm_draw:
call RequestRedraw
xor eax, eax
jmp .return
.on_destroy:
call StopPlayback
call FreeLoadedBuffer
mov rcx, [rbp-8]
mov edx, ID_TIMER_UI
call KillTimer
call DestroyThemeResources
xor ecx, ecx
call PostQuitMessage
xor eax, eax
.return:
add rsp, 128
pop rbp
ret
; -----------------------------------------------------------------------------
; Buffer & Playback Helpers
; -----------------------------------------------------------------------------
FreeLoadedBuffer:
sub rsp, 40
mov rcx, [rel g_pBuffer]
test rcx, rcx
jz .flb_done
xor edx, edx
mov r8d, 0x8000
call VirtualFree
mov qword [rel g_pBuffer], 0
mov dword [rel g_bytesRead], 0
mov dword [rel g_hasValidFile], 0
.flb_done:
add rsp, 40
ret
StartPlayback:
sub rsp, 56
cmp qword [rel g_hThread], 0
je .sp_no_old
mov rcx, [rel g_hThread]
mov edx, 500
call WaitForSingleObject
mov rcx, [rel g_hThread]
call CloseHandle
mov qword [rel g_hThread], 0
.sp_no_old:
mov dword [rel g_stopFlag], 0
mov dword [rel g_seekReq], 0
mov dword [rel g_endReached], 0
mov dword [rel g_audioErrFlag], 0
mov eax, [rel g_startFrame]
mov [rel g_curFrame], eax
mov rax, [rel g_startSamples]
mov [rel g_curSamples], rax
mov dword [rel g_playState], STATE_PLAYING
xor ecx, ecx
xor edx, edx
lea r8, [rel PlaybackThreadProc]
xor r9d, r9d
mov qword [rsp+32], 0
mov qword [rsp+40], 0
call CreateThread
test rax, rax
jz .sp_fail
mov [rel g_hThread], rax
jmp .sp_done
.sp_fail:
mov dword [rel g_playState], STATE_STOPPED
.sp_done:
add rsp, 56
ret
StopPlayback:
sub rsp, 40
mov dword [rel g_stopFlag], 1
mov dword [rel g_seekReq], 0
mov dword [rel g_playState], STATE_STOPPED
cmp qword [rel g_hThread], 0
je .stp_no_thread
call mp3_audio_reset
mov rcx, [rel g_hThread]
mov edx, 5000
call WaitForSingleObject
mov rcx, [rel g_hThread]
call CloseHandle
mov qword [rel g_hThread], 0
jmp .stp_done
.stp_no_thread:
call mp3_audio_close
.stp_done:
add rsp, 40
ret
; DWORD WINAPI PlaybackThreadProc(LPVOID param) — RWC v0.2 Chunk Streamer
PlaybackThreadProc:
push rbp
mov rbp, rsp
push rbx
push rsi
push rdi
push r12
push r13
push r14
sub rsp, 64
mov ecx, [rel g_rwcInfo+8]          ; sample_rate
mov edx, [rel g_rwcInfo+12]         ; channels
call mp3_audio_open
test eax, eax
jz .pt_audio_err
mov rbx, [rel g_pBuffer]
test rbx, rbx
jz .pt_finish
mov r12d, [rel g_bytesRead]
mov esi, [rel g_startByte]
cmp esi, r12d
jb .pt_start_ok
mov esi, [rel g_rwcInfo+16]
.pt_start_ok:
mov r13d, [rel g_startFrame]
.pt_chunk_loop:
cmp dword [rel g_stopFlag], 0
jne .pt_finish
; Handle live seek request cleanly on worker thread
cmp dword [rel g_seekReq], 1
jne .pt_pause_check
mov dword [rel g_seekReq], 0
mov esi, [rel g_seekTargetByte]
mov r13d, [rel g_seekTargetFrame]
mov rax, [rel g_seekTargetSamples]
mov [rel g_curSamples], rax
mov [rel g_curFrame], r13d
.pt_pause_check:
cmp dword [rel g_stopFlag], 0
jne .pt_finish
cmp dword [rel g_playState], STATE_PAUSED
jne .pt_go
mov ecx, 20
call Sleep
jmp .pt_pause_check
.pt_go:
cmp r13d, [rel g_rwcInfo]           ; total_chunks
jae .pt_natural_end
cmp esi, r12d
jae .pt_natural_end
mov edx, r12d
sub edx, esi                        ; avail_bytes
lea rcx, [rbx+rsi]                  ; chunk_ptr
lea r8, [rel g_rwcInfo]             ; RWCInfo*
lea r9, [rel g_pcmBuf]              ; pcm16_out
lea r10, [rbp-56]                   ; out_bytes
lea r11, [rbp-60]                   ; out_samples_per_ch
mov dword [rbp-56], 0
mov dword [rbp-60], 0
mov [rsp+32], r10
mov [rsp+40], r11
call rwc_decode_chunk
test eax, eax
jz .pt_natural_end
add esi, eax                        ; advance file offset by (8 + PayloadLen)
inc r13d
cmp dword [rel g_seeking], 1
je .pt_skip_ui_cnt
mov [rel g_curFrame], r13d
mov eax, [rbp-60]
add [rel g_curSamples], rax
.pt_skip_ui_cnt:
mov edx, [rbp-56]                   ; out_bytes (4096 or 8192)
test edx, edx
jz .pt_chunk_loop
mov eax, edx
shr eax, 1                          ; total int16 samples
lea rcx, [rel g_pcmBuf]
mov edx, eax
call UpdateVisualizerFromPCM
lea rcx, [rel g_pcmBuf]
mov edx, [rbp-56]
call mp3_audio_write_pcm
jmp .pt_chunk_loop
.pt_natural_end:
cmp dword [rel g_seekReq], 1
je .pt_chunk_loop
cmp dword [rel g_stopFlag], 0
jne .pt_finish
call mp3_audio_drain
call mp3_audio_close
mov dword [rel g_playState], STATE_STOPPED
mov eax, [rel g_rwcInfo+16]
mov [rel g_startByte], eax
mov dword [rel g_startFrame], 0
mov qword [rel g_startSamples], 0
mov dword [rel g_curFrame], 0
mov qword [rel g_curSamples], 0
mov dword [rel g_endReached], 1
xor eax, eax
jmp .pt_done
.pt_finish:
call mp3_audio_close
mov dword [rel g_playState], STATE_STOPPED
xor eax, eax
jmp .pt_done
.pt_audio_err:
mov dword [rel g_audioErrFlag], 1
mov dword [rel g_playState], STATE_STOPPED
mov eax, 1
.pt_done:
add rsp, 64
pop r14
pop r13
pop r12
pop rdi
pop rsi
pop rbx
pop rbp
ret
; -----------------------------------------------------------------------------
; OpenRWCDialog & LoadAndScanRWC
; -----------------------------------------------------------------------------
OpenRWCDialog:
sub rsp, 40
mov byte [rel g_filePath], 0
mov dword [rel g_ofn], 152
mov [rel g_ofn+8], rcx
lea rax, [rel rwc_filter]
mov [rel g_ofn+24], rax
mov dword [rel g_ofn+44], 1
lea rax, [rel g_filePath]
mov [rel g_ofn+48], rax
mov dword [rel g_ofn+56], 260
lea rax, [rel open_dialog_title]
mov [rel g_ofn+88], rax
mov dword [rel g_ofn+96], OFN_NOCHANGEDIR | OFN_PATHMUSTEXIST | OFN_FILEMUSTEXIST | OFN_EXPLORER
lea rcx, [rel g_ofn]
call GetOpenFileNameA
test eax, eax
jz .dialog_cancelled
mov eax, [rel g_plCount]
mov [rel g_plIndex], eax
lea rcx, [rel g_filePath]
call PlaylistAddPath
call LoadAndScanRWC
.dialog_cancelled:
add rsp, 40
ret
LoadAndScanRWC:
sub rsp, 88
call FreeLoadedBuffer
lea rcx, [rel g_displayName]
lea rdx, [rel g_filePath]
call ExtractBasename
lea rcx, [rel g_filePath]
mov edx, 0x80000000
mov r8d, 1
xor r9d, r9d
mov qword [rsp+32], 3
mov qword [rsp+40], 0x80
mov qword [rsp+48], 0
call CreateFileA
mov [rel g_hFile], rax
cmp rax, -1
je .read_error
mov rcx, [rel g_hFile]
lea rdx, [rel g_fileSize]
call GetFileSizeEx
test eax, eax
jz .close_read_error
cmp qword [rel g_fileSize], 40
jb .close_read_error
cmp qword [rel g_fileSize], 0x10000000
ja .close_read_error
xor ecx, ecx
mov rdx, [rel g_fileSize]
add rdx, 16
mov r8d, 0x3000
mov r9d, 4
call VirtualAlloc
test rax, rax
jz .close_read_error
mov [rel g_pBuffer], rax
mov rcx, [rel g_hFile]
mov rdx, [rel g_pBuffer]
mov r8d, dword [rel g_fileSize]
lea r9, [rel g_bytesRead]
mov qword [rsp+32], 0
call ReadFile
test eax, eax
jz .free_read_error
cmp dword [rel g_bytesRead], 40
jb .free_read_error
mov rcx, [rel g_hFile]
call CloseHandle
mov qword [rel g_hFile], 0
mov rcx, [rel g_pBuffer]
mov edx, [rel g_bytesRead]
lea r8, [rel g_rwcInfo]
call rwc_scan
test eax, eax
jz .no_frames
; Duration in seconds = OrigDataBytes / (SampleRate * Channels * (Bits/8))
mov ecx, [rel g_rwcInfo+12]         ; channels
cmp dword [rel g_rwcInfo+20], 16
jne .dur_ba8
shl ecx, 1
.dur_ba8:
imul ecx, [rel g_rwcInfo+8]         ; byte_rate
mov eax, [rel g_rwcInfo+24]         ; orig_data_bytes
xor edx, edx
div ecx
mov [rel g_totalSeconds], eax
; Actual average bitrate (kbps) = (bytesRead * 8) / (totalSeconds * 1000)
test eax, eax
jz .br_def
mov r8d, eax
mov eax, [rel g_bytesRead]
shl rax, 3
xor edx, edx
div r8
xor edx, edx
mov r8d, 1000
div r8d
mov [rel g_rwcInfo+4], eax
.br_def:
cmp dword [rel g_plCount], 0
jle .plp_done
lea rcx, [rel g_plPill]
lea rdx, [rel text_pl_fmt]
mov r8d, [rel g_plIndex]
inc r8d
mov r9d, [rel g_plCount]
call wsprintfA
.plp_done:
lea rcx, [rel g_pillBr]
lea rdx, [rel text_pill_br_fmt]
mov r8d, [rel g_rwcInfo+4]
call wsprintfA
lea rcx, [rel g_pillSr]
lea rdx, [rel text_pill_sr_fmt]
mov r8d, [rel g_rwcInfo+8]
call wsprintfA
lea rcx, [rel g_pillFr]
lea rdx, [rel text_pill_fr_fmt]
mov r8d, [rel g_rwcInfo+20]         ; 8-bit or 16-bit badge!
call wsprintfA
mov eax, [rel g_rwcInfo+16]
mov [rel g_startByte], eax
mov dword [rel g_startFrame], 0
mov qword [rel g_startSamples], 0
mov dword [rel g_curFrame], 0
mov qword [rel g_curSamples], 0
mov dword [rel g_endReached], 0
mov dword [rel g_seeking], 0
mov dword [rel g_seekReq], 0
mov dword [rel g_hasValidFile], 1
call RefreshTimeStrings
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_loaded]
mov r8d, 159
call CopyString
jmp .done
.no_frames:
call FreeLoadedBuffer
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_no_frames]
mov r8d, 159
call CopyString
jmp .done
.free_read_error:
call FreeLoadedBuffer
.close_read_error:
mov rcx, [rel g_hFile]
cmp rcx, -1
je .read_error
test rcx, rcx
jz .read_error
call CloseHandle
mov qword [rel g_hFile], 0
.read_error:
lea rcx, [rel g_statusText]
lea rdx, [rel text_status_read_error]
mov r8d, 159
call CopyString
.done:
add rsp, 88
ret

