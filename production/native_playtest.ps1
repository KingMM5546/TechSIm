# Local validation only. Call packed_probe.py first. Uses a verified copy
# of the Windows executable, a separate profile and an external driver. The
# guard runs before any campaign script and requires that profile. Ordinary
# playtest files, production resources and the user's campaign stay intact.
param(
  [Parameter(Mandatory=$true)][string]$Directory,
  [Parameter(Mandatory=$true)][string]$Checks,
  [Parameter(Mandatory=$true)][string]$Name,
  [string]$Script='build3',
  [string]$Window='',
  [ValidatePattern('^-?\d+,-?\d+$')][string]$WindowOrigin='',
  [string[]]$Options=@()
)
$ErrorActionPreference='Stop'
if($Script -notin ('menu4','coach4','lifecycle4','build3','practice3','assignment3','wavebench3','exam3','portfolio3','postcards3','notebook3','factory3','business4','trade4','darkroom4','keepsakes4') -or $Name -notmatch '^[a-z0-9\-]{2,35}$'){throw 'Select a campaign test.'}
$exe=(Resolve-Path -LiteralPath (Join-Path $Directory 'TechSim.exe')).Path
$checksPath=(Resolve-Path -LiteralPath $Checks).Path
$seeded=$Script -in ('lifecycle4','practice3','wavebench3','portfolio3','postcards3','notebook3','factory3','business4','trade4','darkroom4','keepsakes4')
$root=Join-Path $checksPath ('native-sessions\'+$Name)
if(Test-Path -LiteralPath $root){throw "Use a fresh session name."}
New-Item -ItemType Directory -Path $root|Out-Null
$inDir=Join-Path $checksPath 'pack-fixtures'
$testDir=Join-Path $root 'probes'
New-Item -ItemType Directory -Path $testDir|Out-Null
function Convert-SlashPath([string]$PathText){return $PathText.Replace('\','/')}
$log=Join-Path $checksPath ('native-'+$Name+'.log')
$folder=Join-Path $root 'Player'
New-Item -ItemType Directory -Path $folder|Out-Null
$want=Convert-SlashPath (Join-Path $folder 'Godot\app_userdata\TechSim - Build 4')
$guard='if OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--native-playtest") or OS.get_user_data_dir().replace("\\","/")!="'+$want+'":'
$found=$false
$advanced=$Script -in ('business4','trade4','darkroom4','keepsakes4')
$advancedGuard=$false
if($advanced){
 $seedTree=Join-Path ([IO.Path]::GetDirectoryName($checksPath)) 'source\build\four\routes'
 if(!(Test-Path -LiteralPath (Join-Path $seedTree 'endless.bin'))){throw 'Run the career4 and survey4 fixture campaigns before this driver.'}
 if($Script -eq 'darkroom4' -and !(Test-Path -LiteralPath (Join-Path $seedTree 'survey-ready5.bin'))){throw 'Run the survey4 fixture campaign before this driver.'}
 $seeds=Join-Path $testDir 'screens\four\routes'
 New-Item -ItemType Directory -Path $seeds -Force|Out-Null
 foreach($source in Get-ChildItem -LiteralPath $seedTree -File -Filter '*.bin'){
  if($source.Name -notmatch '^[a-z0-9\-]+\.bin$' -or ($source.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid save fixture.'}
  Copy-Item -LiteralPath $source.FullName -Destination (Join-Path $seeds $source.Name)
 }
}
foreach($file in Get-ChildItem -LiteralPath $inDir -File -Filter '*.gd'){
 $raw=[IO.File]::ReadAllText($file.FullName)
 $raw=$raw.Replace((Convert-SlashPath $inDir),(Convert-SlashPath $testDir))
 if(!$seeded){
  $raw=$raw.Replace('game=Scene.instantiate()','game=get_tree().current_scene')
  $raw=$raw.Replace('root.add_child(game)','assert(game.is_inside_tree())')
 }
 if($file.Name -eq 'build2.gd'){
  $raw=$raw.Replace('if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):',$guard)
  $raw=$raw.Replace('extends SceneTree','extends "user://isolated.gd"')
  $raw=$raw.Replace('user://build2_test.save','user://home.save')
  # An archived appointment list is part of the two week regressions.
  # Like the entry guard, the scenario guard must verify this fresh profile
  # in the *packed* game. Only the external editor fixture is translated.
  $target='not game.fixture and game.shop.save_path=="user://home.save" and OS.get_user_data_dir().replace("\\","/")=="'+$want+'" and account.phase'
  $raw=$raw.Replace('game.fixture and account.phase',$target)
  $found=$raw.Contains($guard) -and $raw.Contains($target)
 }
 if($advanced -and $file.Name -eq 'specialist_input.gd'){
  $raw=$raw.Replace('extends SceneTree','extends "user://isolated.gd"')
  $raw=$raw.Replace('func _process(_delta:float):','func _process(_delta:float)->void:')
  $raw=$raw.Replace("`treturn false","`treturn")
 }
 if($advanced -and $file.Name -eq 'trade4.gd'){
  $raw=$raw.Replace('if not args.has("--fixture") or not OS.has_feature("editor"):',$guard)
  $raw=$raw.Replace('g.fixture and g.shop.save_path=="user://build2_test.save"','not g.fixture and g.shop.save_path=="user://home.save"')
  $advancedGuard=$raw.Contains($guard) -and $raw.Contains('not g.fixture and g.shop.save_path=="user://home.save"')
 }
 if($advanced -and $file.Name -in ('darkroom4.gd','keepsakes4.gd')){
  $raw=$raw.Replace('expect(game.fixture,','expect(not game.fixture and game.shop.save_path=="user://home.save",')
 }
 [IO.File]::WriteAllText((Join-Path $testDir $file.Name),$raw,(New-Object System.Text.UTF8Encoding($false)))
}
if(!$found -or ($advanced -and !$advancedGuard)){throw 'Missing isolated campaign path guard'}
$driver=(Resolve-Path -LiteralPath (Join-Path $testDir ($Script+'.gd'))).Path
$releaseHash=(Get-FileHash -LiteralPath $exe).Hash
$templateDir=Join-Path $checksPath ('native-qa-'+$releaseHash.Substring(0,12))
New-Item -ItemType Directory -Path $templateDir -Force|Out-Null
$copy=Join-Path $templateDir 'TechSim.exe'
if(!(Test-Path -LiteralPath $copy)){Copy-Item -LiteralPath $exe -Destination $copy}
if($releaseHash -ne (Get-FileHash -LiteralPath $copy).Hash){throw 'Native executable mismatch'}
$exe=$copy
$utf8=New-Object System.Text.UTF8Encoding($false)
$override=@"
[autoload]
PrivateChecks="*user://start.gd"
"@

$start=@"
extends Node
func _ready():
    if OS.get_user_data_dir().replace("\\","/")!="WANT" or not "--native-playtest" in OS.get_cmdline_user_args():
        get_tree().quit(82)
        return
    print("QA: isolated binary test ", OS.get_executable_path(), " ",OS.get_user_data_dir())
    var scene=get_tree().current_scene
    for i in 17000:
        await get_tree().process_frame
        scene=get_tree().current_scene
        if is_instance_valid(scene) and scene.name=="TechSim":break
        OS.delay_msec(2)
    if not is_instance_valid(scene) or scene.name!="TechSim" or scene.mode!="title":
        get_tree().quit(84)
        return
    print("QA: ordinary startup reached title")
    if SEEDED:
        scene.queue_free()
        await get_tree().process_frame
        await get_tree().process_frame
    var driver=load("SPEC")
    if not driver:
        get_tree().quit(83)
        return
    var test=driver.new()
    add_child(test)
    test._initialize()
"@
$shim=@"
extends Node
var root:Window
signal process_frame
func _ready():
    root=get_tree().root
    get_tree().process_frame.connect(process_frame.emit)
func quit(code:int=0):
    get_tree().quit(code)
"@
New-Item -ItemType Directory -Path $want -Force|Out-Null
[IO.File]::WriteAllText((Join-Path $templateDir 'override.cfg'),$override,$utf8)
[IO.File]::WriteAllText((Join-Path $want 'start.gd'),$start.Replace('SEEDED',($seeded.ToString().ToLowerInvariant())).Replace('WANT',$want).Replace('SPEC',(Convert-SlashPath $driver)),$utf8)
[IO.File]::WriteAllText((Join-Path $want 'isolated.gd'),$shim,$utf8)
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
$remember=$env:APPDATA
try {
 try{$acquired=$mutex.WaitOne(1800000)}catch [Threading.AbandonedMutexException]{$acquired=$true}
 if(!$acquired){throw 'Engine unavailable'}
 $env:APPDATA=$folder
 $cli=@('--fixed-fps','30','--quit-after','21000','--audio-driver','Dummy','--disable-vsync','--log-file',('"'+$log+'"'))
 if($Window){$cli+=@('--resolution',$Window)}else{$cli+=@('--headless')}
 if($Window -and $WindowOrigin){$cli+=@('--position',$WindowOrigin)}
 $style=if($Window -and $WindowOrigin){'Normal'}else{'Hidden'}
 $cli+=@('--verbose','--','--native-playtest')
 $cli+=$Options
 $p=Start-Process -FilePath $exe -ArgumentList $cli -WorkingDirectory $templateDir -WindowStyle $style -PassThru
 Write-Output ('Testing '+$Name+' with PID '+$p.Id)
 if(!$p.WaitForExit(1200000)){throw 'Check native driver'}
 $p.Refresh()
 if(!(Test-Path -LiteralPath $log)){throw 'Expected a game log'}
 Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load|^PASS|WARNING:|TechSim Build 4' | Select-Object -First 8 |ForEach-Object{$_.Line.Substring(0,[math]::Min(177,$_.Line.Length))}
 if($p.ExitCode -ne 0 -or !(Select-String -LiteralPath $log -Pattern '^PASS') -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load')){throw ('Check '+$log+' exit '+$p.ExitCode)}
 Set-Content -LiteralPath (Join-Path $root 'TESTED.txt') -Value ($releaseHash+'  '+$Script+'  '+($Options -join ' ')) -Encoding ASCII
 Write-Output ('PASS native '+$Script)
} finally {
 $env:APPDATA=$remember
 if($acquired){$mutex.ReleaseMutex()}
 $mutex.Dispose()
}
