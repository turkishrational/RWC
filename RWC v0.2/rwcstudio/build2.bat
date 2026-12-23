@echo off
setlocal
cd /d "%~dp0"

where nasm >nul 2>nul
if errorlevel 1 (
    echo [ERROR] NASM bulunamadi. NASM'i kurup PATH'e ekleyin.
    exit /b 1
)
where gcc >nul 2>nul
if errorlevel 1 (
    echo [ERROR] GCC bulunamadi. MSYS2 UCRT64 MinGW-w64 GCC kurup PATH'e ekleyin.
    exit /b 1
)

if not exist build mkdir build

echo [1/4] main.asm derleniyor...
nasm -f win64 src\main.asm -o build\main.obj || exit /b 1

echo [2/4] rwc_decoder.asm derleniyor...
nasm -f win64 src\rwc_decoder.asm -o build\rwc_decoder.obj || exit /b 1

echo [3/4] audio_waveout.asm derleniyor...
nasm -f win64 src\audio_waveout.asm -o build\audio_waveout.obj || exit /b 1

echo [4/4] RWCStudio.exe baglaniyor...
C:\TDM-GCC-64\bin\gcc -mwindows -o build\RWCStudio.exe ^
    build\main.obj ^
    build\rwc_decoder.obj ^
    build\audio_waveout.obj ^
    -lcomdlg32 -luser32 -lwinmm -lkernel32 -lgdi32 -lshell32
if errorlevel 1 exit /b 1

echo.
echo [OK] build\RWCStudio.exe olusturuldu.
endlocal
