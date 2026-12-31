param([Parameter(Mandatory=$true,Position=0)][string]$Log,[Parameter(ValueFromRemainingArguments=$true)][string[]]$EngineArgs)
$engine=if($env:TECHSIM_GODOT){$env:TECHSIM_GODOT}else{'C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'}
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
$originalProfile=$env:APPDATA
try {
 if ($EngineArgs -contains '--fixture') {
  $testProfile=Join-Path (Get-Location) 'build\four\editor-test-profile'
  New-Item -Path $testProfile -ItemType Directory -Force | Out-Null
  $env:APPDATA=$testProfile
 }
 try { $acquired=$mutex.WaitOne(1800000) } catch [Threading.AbandonedMutexException] { $acquired=$true }
 if(!$acquired){ throw 'Engine lock wait timed out' }
 & $engine @EngineArgs *> $Log
 $exit=$LASTEXITCODE
 $bad=Select-String -LiteralPath $Log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load' | Select-Object -First 8
 if($bad) { $bad | ForEach-Object Line; $exit=1 }
 Get-Content -LiteralPath $Log -Tail 4 | ForEach-Object { $_.Substring(0,[Math]::Min($_.Length,180)) }
} finally { $env:APPDATA=$originalProfile; if($acquired){$mutex.ReleaseMutex()}; $mutex.Dispose() }
exit $exit
