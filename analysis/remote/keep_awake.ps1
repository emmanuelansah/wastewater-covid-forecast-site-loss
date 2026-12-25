# Keeps the Tulane PC out of sleep (Modern Standby froze the run for 2.5 h on 2 Nov 2026) while the queue
# runner is alive; exits when the runner stops. The screen may still turn off and lock. No admin rights needed.
# Started by remote/start_runner_windows.ps1.
Add-Type -Name Power -Namespace Win32 -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
$ES_CONTINUOUS = [uint32]2147483648; $ES_SYSTEM_REQUIRED = [uint32]1; $ES_DISPLAY_REQUIRED = [uint32]2
# 4 Nov 2026: SYSTEM_REQUIRED alone did not stop Modern Standby (PC slept 13:34 to 15:06 once the screen went off),
# so the display is held on too. Released automatically when this helper exits.
[Win32.Power]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED -bor $ES_DISPLAY_REQUIRED) | Out-Null
Start-Sleep -Seconds 60
while (Get-CimInstance Win32_Process -Filter "Name='bash.exe'" | Where-Object { $_.CommandLine -match 'run_queue_local' }) {
  Start-Sleep -Seconds 60
}
[Win32.Power]::SetThreadExecutionState($ES_CONTINUOUS) | Out-Null
