# Starts the queue runner (remote/run_queue_local.sh) on the Tulane PC (Windows), detached and at
# below-normal priority (child Rscript and Stan processes inherit it). Safe to rerun after a reboot:
# scripts resume from their saved files. Does nothing if a runner is already going.
# Usage, from analysis/:  powershell -ExecutionPolicy Bypass -File remote\start_runner_windows.ps1 [-Jobs 4]
param([int]$Jobs = 4)
Set-Location (Split-Path $PSScriptRoot -Parent)
$running = Get-CimInstance Win32_Process -Filter "Name='bash.exe'" | Where-Object { $_.CommandLine -match 'run_queue_local' }
if ($running) { "runner already running (pid $($running.ProcessId -join ', '))"; exit 0 }
$rhome = "$env:LOCALAPPDATA\Programs\R\R-4.6.2"
$env:RTOOLS45_HOME = "$env:LOCALAPPDATA\rtools45"
$env:Path = "$rhome\bin;$env:Path"
$env:R_LIBS_USER = "$rhome\library"     # the script's default is the laptop's Linux library path
$env:PARALLEL = "$Jobs"
$p = Start-Process "C:\Program Files\Git\bin\bash.exe" -ArgumentList '-c', '"bash remote/run_queue_local.sh > local_run/logs/runner.out 2>&1"' -WindowStyle Hidden -PassThru
Start-Sleep -Seconds 2
$p.PriorityClass = 'BelowNormal'
Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id)" | ForEach-Object { (Get-Process -Id $_.ProcessId).PriorityClass = 'BelowNormal' }
Start-Process powershell -ArgumentList '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\keep_awake.ps1`"" -WindowStyle Hidden
"runner started (pid $($p.Id), $Jobs jobs at once), keep-awake helper started"
