@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "SELF=%~f0"
set "MODE=%~1"
set "LOG=%~dp0windows-unfreeze-ultimate.log"

if /I "%MODE%"=="--selftest" goto :selftest

net session >nul 2>&1
if not "%errorlevel%"=="0" (
  echo Requesting Administrator privileges...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%ComSpec%' -Verb RunAs -ArgumentList '/c','\"%SELF%\" --elevated'" >nul 2>&1
  exit /b
)

echo [%date% %time%] starting > "%LOG%"

call :step "Disable re-entry tasks" ^
  "schtasks /change /tn ""\HermesDockerServiceEventGuard"" /disable" ^
  "schtasks /change /tn ""\MichStartupMaster\CustomStartup_HermesTray_064be82f"" /disable" ^
  "schtasks /change /tn ""\Codex\PerfPermanentGuard"" /disable" ^
  "schtasks /change /tn ""\Codex Ultimate Power Plan Guard"" /disable" ^
  "schtasks /change /tn ""\Codex Ultimate Power Plan Boot Enforcer"" /disable"

call :step "Stop Hermes and watcher relaunchers" ^
  "powershell -NoProfile -ExecutionPolicy Bypass -Command ""Stop-Process -Name HermesTray -Force -ErrorAction SilentlyContinue; Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'node.exe' -and $_.CommandLine -match 'task-complete-alert-watcher\.mjs|wsl\.localhost' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"""

call :step "Stop WSLg client processes" ^
  "powershell -NoProfile -ExecutionPolicy Bypass -Command ""Stop-Process -Name msrdc,wslhost,wslrelay,wsl -Force -ErrorAction SilentlyContinue"""

call :step "Shutdown WSL and Docker UI" ^
  "wsl --shutdown" ^
  "if exist ""C:\Program Files\Docker\Docker\DockerCli.exe"" ""C:\Program Files\Docker\Docker\DockerCli.exe"" -Shutdown"

call :step "Apply graphics stability registry" ^
  "reg add ""HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"" /v HwSchMode /t REG_DWORD /d 1 /f" ^
  "reg add ""HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"" /v TdrDelay /t REG_DWORD /d 10 /f" ^
  "reg add ""HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"" /v TdrDdiDelay /t REG_DWORD /d 20 /f"

call :step "Reduce update scan pressure" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Report policies"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Schedule Maintenance Work"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Schedule Scan"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Schedule Scan Static Task"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Schedule Wake To Work"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Schedule Work"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\Start Oobe Expedite Work"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScanAfterUpdate"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\StartOobeAppsScan_LicenseAccepted"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\UIEOrchestrator"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\USO_UxBroker"" /disable" ^
  "schtasks /change /tn ""\Microsoft\Windows\UpdateOrchestrator\UUS Failover Task"" /disable"

call :step "Switch heavy services to manual and stop them" ^
  "sc config com.docker.service start= demand" ^
  "sc config wslservice start= demand" ^
  "sc config bits start= demand" ^
  "sc config wuauserv start= demand" ^
  "sc config DoSvc start= demand" ^
  "net stop ""Docker Desktop Service""" ^
  "net stop ""WSL Service""" ^
  "net stop bits" ^
  "net stop wuauserv" ^
  "net stop DoSvc" ^
  "net stop TrustedInstaller"

call :verify
echo.
echo Log written to:
echo %LOG%
exit /b

:selftest
echo Self-test for:
echo %SELF%
echo.
echo Admin:
net session >nul 2>&1 && echo yes || echo no
echo.
echo Required commands:
where schtasks
where powershell
where reg
where sc
where wsl
echo.
echo Optional Docker CLI:
if exist "C:\Program Files\Docker\Docker\DockerCli.exe" (
  echo C:\Program Files\Docker\Docker\DockerCli.exe
) else (
  echo not found
)
echo.
echo Target tasks:
schtasks /query /tn "\HermesDockerServiceEventGuard" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:"
schtasks /query /tn "\MichStartupMaster\CustomStartup_HermesTray_064be82f" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:"
schtasks /query /tn "\Codex\PerfPermanentGuard" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:"
exit /b

:step
set "STEP_NAME=%~1"
shift
echo.
echo == %STEP_NAME% ==
:step_loop
if "%~1"=="" exit /b
echo CMD: %~1
>> "%LOG%" echo.
>> "%LOG%" echo == %STEP_NAME% ==
>> "%LOG%" echo CMD: %~1
cmd /c %~1 >> "%LOG%" 2>&1
shift
goto :step_loop

:verify
echo.
echo == Verification ==
echo Graphics:
reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v HwSchMode
reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v TdrDelay
reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v TdrDdiDelay
echo.
echo Tasks:
schtasks /query /tn "\HermesDockerServiceEventGuard" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:" /C:"Status:"
schtasks /query /tn "\MichStartupMaster\CustomStartup_HermesTray_064be82f" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:" /C:"Status:"
schtasks /query /tn "\Codex\PerfPermanentGuard" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:" /C:"Status:"
schtasks /query /tn "\Codex Ultimate Power Plan Guard" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:" /C:"Status:"
schtasks /query /tn "\Codex Ultimate Power Plan Boot Enforcer" /fo list /v 2>nul | findstr /B /C:"TaskName:" /C:"Scheduled Task State:" /C:"Status:"
echo.
echo Services:
sc qc com.docker.service
sc qc wslservice
sc qc bits
sc qc wuauserv
sc qc DoSvc
echo.
echo Processes:
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-Process vmmemWSL,wslservice,com.docker.service,HermesTray,TiWorker,dwm,MsMpEng -ErrorAction SilentlyContinue | Select-Object ProcessName,Id,CPU,PM,WS,StartTime | Format-Table -AutoSize"
echo.
echo Power requests:
powercfg /requests
exit /b
