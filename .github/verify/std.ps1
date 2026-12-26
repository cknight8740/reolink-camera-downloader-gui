# The per-user steps, as a brand-new account without administrator rights.
$d='C:\v'; New-Item -ItemType Directory -Force $d | Out-Null
$blocks=@(@('### Step 1',0),@('### Step 1',1),@('### Step 2',0),@('### Step 2',1),@('### Step 3',0),@('### Step 5',0))
$pw=ConvertTo-SecureString 'Tmp-Verify-9x!7' -AsPlainText -Force
New-LocalUser reader -Password $pw | Out-Null; Add-LocalGroupMember Users reader -ErrorAction SilentlyContinue
icacls $d /grant 'reader:(OI)(CI)F' | Out-Null
$cred=New-Object Management.Automation.PSCredential("$env:COMPUTERNAME\reader",$pw)
$n=0
foreach ($b in $blocks) {
  $t=@(python .github/verify/x.py README.md $b[0] $b[1]) | Where-Object { $_ -notlike 'winget*' }   # Git is already on the runner
  $last=$b[0] -eq '### Step 5'
  if ($last) { $t='$j=Start-Job { Start-Sleep 25; Get-Process powershell | Where-Object MainWindowTitle | Select-Object -Expand MainWindowTitle; Get-Process powershell | Where-Object MainWindowTitle -like "Reolink*" | Stop-Process -Force }',($t -join "`n"),'"window: " + (Receive-Job $j -Wait)' }
  $pre='$env:USERPROFILE="C:\Users\reader"; $env:Path=[Environment]::GetEnvironmentVariable("Path","Machine")+";"+[Environment]::GetEnvironmentVariable("Path","User"); "user $(whoami), admin: $(([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(544)), home $HOME"'
  Set-Content "$d\$n.ps1" (@($pre)+$t) -Encoding UTF8
  Write-Host "===== $($b[0]) [$($b[1])]"; $t | Write-Host
  $p=Start-Process powershell.exe -Credential $cred -LoadUserProfile -WorkingDirectory $d -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',"$d\$n.ps1" -RedirectStandardOutput "$d\$n.o" -RedirectStandardError "$d\$n.e" -PassThru
  if (!$p.WaitForExit(150000)) { 'TIMED OUT'; $p.Kill() }
  Write-Host '-- output'; Get-Content "$d\$n.o","$d\$n.e" | Select-Object -Last 14; $n++
}
exit 0
