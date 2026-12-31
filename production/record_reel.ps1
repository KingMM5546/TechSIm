param([Parameter(Mandatory=$true)][string]$Engine,[Parameter(Mandatory=$true)][string]$Project,[Parameter(Mandatory=$true)][string]$Output,[string]$Name='Reel',[string]$Size='1600x900',[ValidatePattern('^-?\d+,-?\d+$')][string]$WindowOrigin='',[switch]$Future,[switch]$Inspection,[switch]$HomeLife,[switch]$Company)
$ErrorActionPreference='Stop'
$oldData=$env:APPDATA
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
try {
 try {$acquired=$mutex.WaitOne(1800000)} catch [Threading.AbandonedMutexException] {$acquired=$true}
 if (!$acquired) {throw 'Engine lock timed out'}
 $privateProfile=Join-Path $Output ('recorder-'+$Name)
 New-Item -Path $privateProfile -ItemType Directory -Force|Out-Null
 $env:APPDATA=(Resolve-Path -LiteralPath $privateProfile).Path
 $log=Join-Path $Output ($Name+'.log')
 $avi=Join-Path $Output ($Name+'.avi')
 if(Test-Path -LiteralPath $avi){throw 'Use a new movie name'}
 $scene = if($Company){'tests/tour_company4.gd'}elseif($HomeLife){'tests/tour_home3.gd'}elseif($Inspection){'tests/tour_parts3.gd'}else{'tests/tour3.gd'}
 $cli=@('--disable-vsync','--resolution',$Size,'--fixed-fps','30','--write-movie',('"'+$avi+'"'),'--quit-after','12400','--log-file',('"'+$log+'"'),'-s',$scene,'--','--fixture')
 if($Future){$cli+=@('--future')}
 if($WindowOrigin){$cli=@('--position',$WindowOrigin)+$cli}
 $style=if($WindowOrigin){'Normal'}else{'Hidden'}
 $p=Start-Process -FilePath $Engine -ArgumentList $cli -WorkingDirectory $Project -WindowStyle $style -PassThru
 if(!$p.WaitForExit(3600000)){ throw 'Recorder still running' }
 $p.Refresh()
 Set-Content -LiteralPath (Join-Path $Output ($Name+'.exit')) -Value $p.ExitCode
 $lines=Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load|^PASS|End reel frame|ObjectDB instances|WARNING:|Movie Writer|Movie duration'
 $lines|ForEach-Object { $_.Line.Substring(0,[Math]::Min(190,$_.Line.Length)) }
 if($p.ExitCode -ne 0 -or !($lines.Line -match '^PASS') -or $lines.Line -match 'ERROR:|SCRIPT ERROR|^FAIL'){throw 'Check reel log'}
 Get-Item $avi|Select-Object FullName,Length
} finally {$env:APPDATA=$oldData; if($acquired){$mutex.ReleaseMutex()}; $mutex.Dispose()}
