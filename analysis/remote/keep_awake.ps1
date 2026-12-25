# Keeps a Windows computer out of sleep (including Modern Standby) while the queue runner is alive, and exits
# when the runner stops. The screen stays on while it runs. No administrator rights needed.
# Started by remote/start_runner_windows.ps1.
Add-Type -Name Power -Namespace Win32 -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
$ES_CONTINUOUS = [uint32]2147483648; $ES_SYSTEM_REQUIRED = [uint32]1; $ES_DISPLAY_REQUIRED = [uint32]2
# SYSTEM_REQUIRED alone does not prevent Modern Standby once the screen turns off, so the display is held on
# too. Both are released automatically when this helper exits.
[Win32.Power]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED -bor $ES_DISPLAY_REQUIRED) | Out-Null
Start-Sleep -Seconds 60
while (Get-CimInstance Win32_Process -Filter "Name='bash.exe'" | Where-Object { $_.CommandLine -match 'run_queue_local' }) {
  Start-Sleep -Seconds 60
}
[Win32.Power]::SetThreadExecutionState($ES_CONTINUOUS) | Out-Null
