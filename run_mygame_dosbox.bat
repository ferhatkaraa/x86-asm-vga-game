@echo off
setlocal

REM mygame.exe bu klasorde olacak
set "GAME_DIR=%~dp0"
set "EXE_NAME=mygame.exe"

if not exist "%GAME_DIR%\%EXE_NAME%" (
    echo Hata: "%EXE_NAME%" bulunamadi.
    echo Konum: "%GAME_DIR%"
    pause
    exit /b 1
)

REM 1) PATH'ten dosbox dene
where dosbox >nul 2>&1
if %errorlevel%==0 (
    set "DOSBOX_CMD=dosbox"
    goto :run
)

REM 2) Yaygin kurulum yollarini dene (DOSBox ve DOSBox-X)
if exist "C:\Program Files (x86)\DOSBox-0.74-3\DOSBox.exe" (
    set "DOSBOX_CMD=C:\Program Files (x86)\DOSBox-0.74-3\DOSBox.exe"
    goto :run
)
if exist "C:\Program Files\DOSBox-0.74-3\DOSBox.exe" (
    set "DOSBOX_CMD=C:\Program Files\DOSBox-0.74-3\DOSBox.exe"
    goto :run
)
if exist "C:\Program Files\DOSBox-X\dosbox-x.exe" (
    set "DOSBOX_CMD=C:\Program Files\DOSBox-X\dosbox-x.exe"
    goto :run
)
if exist "C:\Program Files (x86)\DOSBox-X\dosbox-x.exe" (
    set "DOSBOX_CMD=C:\Program Files (x86)\DOSBox-X\dosbox-x.exe"
    goto :run
)

echo DOSBox bulunamadi.
echo Lutfen DOSBox veya DOSBox-X kur ve tekrar dene.
echo.
echo Elle calistirma komutlari:
echo   mount c "%GAME_DIR%"
echo   c:
echo   %EXE_NAME%
pause
exit /b 1

:run
echo DOSBox ile oyun baslatiliyor...
"%DOSBOX_CMD%" -c "mount c \"%GAME_DIR%\"" -c "c:" -c "%EXE_NAME%"

endlocal
