@echo off
setlocal enabledelayedexpansion

:: ============================================================
:: STUN Binding Success Response - LIVE IPv4 Monitor
:: ============================================================

:: --- Configuration ---
set "TSHARK_PATH=C:\Program Files\Wireshark\tshark.exe"
set "INTERFACE="

:: --- Check if tshark exists ---
if not exist "%TSHARK_PATH%" (
    echo [ERROR] tshark.exe not found at: %TSHARK_PATH%
    echo Please install Wireshark or update the TSHARK_PATH variable.
    pause
    exit /b 1
)

:: --- Check for admin privileges ---
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] This script requires Administrator privileges.
    echo Right-click the .bat file and select "Run as administrator"
    pause
    exit /b 1
)

:: --- List available interfaces ---
echo.
echo ============================================
echo   STUN Live Monitor - Interface Selection
echo ============================================
echo.
"%TSHARK_PATH%" -D 2>nul
echo.
echo ============================================
set /p "INTERFACE=Enter interface number: "

if "%INTERFACE%"=="" (
    echo [ERROR] No interface selected. Exiting.
    pause
    exit /b 1
)

cls
echo ============================================================
echo   STUN LIVE MONITOR
echo ============================================================
echo   Interface:  %INTERFACE%
echo   Started:    %date% %time%
echo   Press CTRL+C to stop
echo ============================================================
echo.

:: --- METHOD 1: Two-pass approach ---
:: Capture raw STUN traffic first, then read and filter

echo [*] Capturing STUN traffic for 30 seconds...
echo.

"%TSHARK_PATH%" -i %INTERFACE% -f "udp port 3478 or udp port 19302 or udp port 19305 or udp portrange 49152-65535" -a duration:30 -w "%~dp0stun_temp.pcapng" 2>nul

echo.
echo [*] Analyzing captured packets...
echo.
echo  SOURCE              DEST                MAPPED IPv4           PORT
echo  ------------------  ------------------  --------------------  ------

"%TSHARK_PATH%" -r "%~dp0stun_temp.pcapng" -Y "stun.type == 0x0101" -T fields -e ip.src -e ip.dst -e stun.att.ipv4 -e stun.att.port -E separator="	" -E occurrence=a 2>nul

echo.
echo ============================================================
echo.

:: --- Ask if user wants to keep monitoring ---
set /p "AGAIN=Capture again? (y/n): "
if /i "%AGAIN%"=="y" (
    echo.
    echo [*] Capturing another 30 seconds...
    echo.
    
    "%TSHARK_PATH%" -i %INTERFACE% -f "udp port 3478 or udp port 19302 or udp port 19305 or udp portrange 49152-65535" -a duration:30 -w "%~dp0stun_temp.pcapng" 2>nul
    
    echo.
    echo [*] Results:
    echo.
    echo  SOURCE              DEST                MAPPED IPv4           PORT
    echo  ------------------  ------------------  --------------------  ------
    
    "%TSHARK_PATH%" -r "%~dp0stun_temp.pcapng" -Y "stun.type == 0x0101" -T fields -e ip.src -e ip.dst -e stun.att.ipv4 -e stun.att.port -E separator="	" -E occurrence=a 2>nul
)

echo.
echo ============================================================
echo   Monitor stopped at %date% %time%
echo ============================================================

:: --- Cleanup temp file ---
if exist "%~dp0stun_temp.pcapng" del "%~dp0stun_temp.pcapng"

pause
exit /b 0