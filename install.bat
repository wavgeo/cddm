@echo off
setlocal EnableDelayedExpansion
title CDDM Live v1.1 - Windows Installer

set "ROOT_DIR=%~dp0"
if "%ROOT_DIR:~-1%"=="\" set "ROOT_DIR=%ROOT_DIR:~0,-1%"
set "PROG_DIR=%ROOT_DIR%\program"
set "VENV_DIR=%ROOT_DIR%\venv"
set "ICO_FILE=%PROG_DIR%\cddis_icon.ico"

echo ============================================================================
echo   CDDM Live v1.1 - NASA CDDIS GNSS Archive Monitor (Windows Setup)
echo ============================================================================
echo.

REM Detect Python launcher (python or py -3)
set "PY_CMD="
python --version >nul 2>&1
if not errorlevel 1 (
    set "PY_CMD=python"
) else (
    py -3 --version >nul 2>&1
    if not errorlevel 1 (
        set "PY_CMD=py -3"
    )
)
if "%PY_CMD%"=="" (
    echo [ERROR] Python 3 was not found in PATH. Please install Python 3.10+ first.
    echo         Make sure to check "Add Python to PATH" during installation.
    pause
    exit /b 1
)

REM Load optional proxy from proxy.conf
set "PIP_PROXY_ARG="
if exist "%ROOT_DIR%\proxy.conf" (
    set /p RAW_PROXY=<"%ROOT_DIR%\proxy.conf"
    if not "!RAW_PROXY!"=="" if /I not "!RAW_PROXY!"=="DIRECT" (
        set "PIP_PROXY_ARG=--proxy !RAW_PROXY!"
        set "HTTP_PROXY=!RAW_PROXY!"
        set "HTTPS_PROXY=!RAW_PROXY!"
        echo Using proxy from proxy.conf: !RAW_PROXY!
    )
)

if not exist "%VENV_DIR%\Scripts\python.exe" (
    echo [1/4] Creating Python virtual environment...
    %PY_CMD% -m venv "%VENV_DIR%"
    if errorlevel 1 (
        echo [ERROR] Failed to create virtual environment.
        pause
        exit /b 1
    )
) else (
    echo [1/4] Virtual environment already exists.
)

echo [2/4] Installing required Python packages (PySide6, requests, certifi, pillow)...
"%VENV_DIR%\Scripts\python.exe" -m pip install %PIP_PROXY_ARG% --upgrade pip
"%VENV_DIR%\Scripts\python.exe" -m pip install %PIP_PROXY_ARG% -r "%ROOT_DIR%\requirements.txt" pillow
if errorlevel 1 (
    echo.
    echo [ERROR] Package installation failed. Check internet connection or proxy.conf.
    pause
    exit /b 1
)

echo [3/4] Generating multi-resolution Windows application icon...
"%VENV_DIR%\Scripts\python.exe" -c "import os; from PIL import Image; p=r'%PROG_DIR%\cddis_icon.png'; o=r'%ICO_FILE%'; Image.open(p).convert('RGBA').save(o, format='ICO', sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)]) if os.path.exists(p) else None"

echo [4/4] Creating Start Menu, Desktop, and Windows Startup shortcuts...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ws = New-Object -ComObject WScript.Shell; " ^
  "$pyw = '%VENV_DIR%\Scripts\pythonw.exe'; " ^
  "$scr = '%PROG_DIR%\cddis_monitor.py'; " ^
  "$wrk = '%ROOT_DIR%'; " ^
  "$ico = '%ICO_FILE%,0'; " ^
  "$targets = @(" ^
  "  @{ Path = \"$env:APPDATA\Microsoft\Windows\Start Menu\Programs\CDDM Live.lnk\"; Args = \"`\"$scr`\"\" }," ^
  "  @{ Path = $(Join-Path ([Environment]::GetFolderPath(\"Desktop\")) \"CDDM Live.lnk\"); Args = \"`\"$scr`\"\" }," ^
  "  @{ Path = \"$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\CDDM Live.lnk\"; Args = \"`\"$scr`\" --autostart\" }" ^
  "); " ^
  "foreach ($t in $targets) { $dir = Split-Path -Parent $t.Path; if (!(Test-Path $dir)) { continue }; " ^
  "  $s = $ws.CreateShortcut($t.Path); " ^
  "  $s.TargetPath = $pyw; " ^
  "  $s.Arguments = $t.Args; " ^
  "  $s.WorkingDirectory = $wrk; " ^
  "  $s.Description = 'CDDM Live v1.1 - NASA CDDIS GNSS Monitor'; " ^
  "  if (Test-Path '%ICO_FILE%') { $s.IconLocation = $ico }; " ^
  "  $s.Save(); " ^
  "}; " ^
  "Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class ShellUtil { [DllImport(\"shell32.dll\")] public static extern void SHChangeNotify(int eventId, int flags, IntPtr item1, IntPtr item2); }'; " ^
  "[ShellUtil]::SHChangeNotify(0x08000000, 0x0000, [IntPtr]::Zero, [IntPtr]::Zero)"

echo.
echo [SUCCESS] Installation complete!
echo You can now launch "CDDM Live" from the Windows Start Menu or Desktop.
pause
