# Run a selected Godot editor fixture in a private, project-local profile.
# A normal player launch never needs this script.
param(
 [Parameter(Mandatory=$true)][string]$Engine,
 [Parameter(Mandatory=$true)][ValidatePattern('^[a-z0-9_]+$')][string]$Test,
 [ValidatePattern('^([0-9]{3,4}x[0-9]{3,4})?$')][string]$Window='',
 [string[]]$Options=@(),
 [switch]$Capture
)
$ErrorActionPreference='Stop'
$project=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$binary=(Resolve-Path -LiteralPath $Engine).Path
$driver='tests/'+$Test+'.gd'
if(!(Test-Path -LiteralPath (Join-Path $project $driver) -PathType Leaf)){throw "Unknown fixture $Test"}
if($Capture -and !$Window){throw 'For a capture choose an explicit window size.'}
$original=$env:APPDATA
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
$locked=$false
try {
 try{$locked=$mutex.WaitOne(1800000)}catch [Threading.AbandonedMutexException]{$locked=$true}
 if(!$locked){throw 'Another test is still running.'}
 $work=Join-Path $project 'build'
 foreach($folder in @('two','three','four','four\editor-test-profile')){
  New-Item -ItemType Directory -Path (Join-Path $work $folder) -Force|Out-Null
 }
 $ignore=Join-Path $work '.gdignore'
 if(!(Test-Path -LiteralPath $ignore)){New-Item -ItemType File -Path $ignore|Out-Null}
 $env:APPDATA=(Resolve-Path -LiteralPath (Join-Path $work 'four\editor-test-profile')).Path
 $log=Join-Path $work ('four\'+$Test+'-'+[Guid]::NewGuid().ToString('N')+'.log')
 $cli=@('--path',$project,'--fixed-fps','30','--quit-after','30000')
 if($Window){$cli+=@('--resolution',$Window,'--audio-driver','Dummy','--disable-vsync')}else{$cli+='--headless'}
 $cli+=@('-s',('res://'+$driver),'--','--fixture')
 if($Capture){$cli+='--capture'}
 $cli+=$Options
 Write-Output ('Fixture log '+$log)
 $ErrorActionPreference='Continue'
 & $binary @cli *> $log
 $code=$LASTEXITCODE
 $ErrorActionPreference='Stop'
 Get-Content -LiteralPath $log -Tail 5
 $bad=Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load'
 if($code -ne 0 -or $bad){
  $bad | Select-Object -First 4 | ForEach-Object { $_.Line }
  throw "Fixture failed. See $log"
 }
 if(!(Select-String -LiteralPath $log -Quiet -Pattern 'PASS|passed|errors[= ]0|failed[= ]0|checks|verified|validated')){
  Write-Warning "Check the completion message in $log before accepting this run."
 }
} finally {
 $env:APPDATA=$original
 if($locked){$mutex.ReleaseMutex()}
 $mutex.Dispose()
}

