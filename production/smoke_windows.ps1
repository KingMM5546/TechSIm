param(
 [Parameter(Mandatory=$true)][string]$Directory,
 [Parameter(Mandatory=$true)][string]$Log,
 [string]$Dimensions='1280x720'
)
# Launch the normal entry in a private environment. Do not click Start.
$ErrorActionPreference='Stop'
$exe=(Resolve-Path -LiteralPath (Join-Path $Directory 'TechSim.exe')).Path
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
$savedAppData=$env:APPDATA
try {
  try { $acquired=$mutex.WaitOne(1800000) } catch [Threading.AbandonedMutexException] { $acquired=$true }
  if (!$acquired){throw 'Engine lock timed out'}
  $scratch=Join-Path (Split-Path -Parent $Log) 'player-test'
  New-Item -ItemType Directory -Force -Path $scratch|Out-Null
  $env:APPDATA=(Resolve-Path -LiteralPath $scratch).Path
  $cli=@('--audio-driver','Dummy','--disable-vsync','--resolution',$Dimensions,'--log-file',('"'+$Log+'"'),'--verbose','--quit-after','168')
  $p=Start-Process -FilePath $exe -ArgumentList $cli -WorkingDirectory $Directory -WindowStyle Hidden -PassThru
  if(!$p.WaitForExit(300000)){throw 'Launch still running'}
  $p.Refresh()
  if($p.ExitCode -ne 0 -or !(Test-Path -LiteralPath $Log)){throw 'No clean exit'}
  $match=Select-String -LiteralPath $Log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load|Godot Engine|OpenGL API|TechSim Build 4|ObjectDB instances|WARNING:'
  $match|Select-Object -First 12|ForEach-Object{$_.Line.Substring(0,[Math]::Min(175,$_.Line.Length))}
  if(!($match.Line -match 'TechSim Build 4.*home screen ready') -or $match.Line -match 'ERROR:|Parse Error|Failed to load|SCRIPT ERROR|^FAIL'){throw 'Check smoke log'}
  Write-Output 'PASS native Windows title and clean exit'
} finally {
  $env:APPDATA=$savedAppData
  if($acquired){$mutex.ReleaseMutex()}
  $mutex.Dispose()
}
