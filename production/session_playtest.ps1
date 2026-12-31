# Native single-writer smoke test. Every process uses the same private copy
# of the Windows build and the same disposable directory with no prior saves.
param(
 [Parameter(Mandatory=$true)][string]$Directory,
 [Parameter(Mandatory=$true)][string]$Checks,
 [Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z0-9-]+$')][string]$Name
)
$ErrorActionPreference='Stop'
$original=(Resolve-Path -LiteralPath (Join-Path $Directory 'TechSim.exe')).Path
$checksPath=(Resolve-Path -LiteralPath $Checks).Path
$work=Join-Path $checksPath ('native-sessions\'+$Name)
if(Test-Path -LiteralPath $work){throw 'Use a fresh QA profile'}
$profileDir=Join-Path $work 'Player'
$userdata=Join-Path $profileDir 'Godot\app_userdata\TechSim - Build 4'
New-Item -ItemType Directory -Path $userdata | Out-Null
$hash=(Get-FileHash -LiteralPath $original).Hash
$container=Join-Path $checksPath ('native-qa-'+$hash.Substring(0,12))
New-Item -ItemType Directory -Path $container -Force | Out-Null
$exe=Join-Path $container 'TechSim.exe'
$override="[autoload]"+[char]10+'PrivateChecks="*user://start.gd"'+[char]10
$utf8=New-Object System.Text.UTF8Encoding($false)
$scriptBody=@"
extends Node
var role:=""
var tree:SceneTree
func _ready():
	tree=get_tree()
	var args:=OS.get_cmdline_user_args()
	if OS.has_feature("editor") or OS.get_user_data_dir().replace("\\","/")!="QA_FOLDER" or "--native-playtest" not in args:
		tree.quit(86)
		return
	role=args[-1]
	if role!="deny":call_deferred("scenario")

func point(x:float):
	var p:=Vector2(x,606)
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	motion.global_position=p
	tree.root.push_input(motion,true)
	for down in [true,false]:
		var button:=InputEventMouseButton.new()
		button.position=p
		button.global_position=p
		button.button_index=MOUSE_BUTTON_LEFT
		button.pressed=down
		tree.root.push_input(button,true)

func reached(label:String):
	var f:=FileAccess.open("user://"+label+".ok",FileAccess.WRITE)
	f.store_line(role)
	f.close()
	print("SESSION ",role," ",label)

func scenario():
	for i in 8:await tree.process_frame
	if role in ["cancel","retry"]:
		var screen=tree.current_scene
		if not screen or not "blocked" in screen or screen.blocked!=ERR_ALREADY_IN_USE:
			tree.quit(18)
			return
		point(585.)
		for i in 5:await tree.process_frame
		if screen.blocked!=ERR_ALREADY_IN_USE or not screen.repeated or screen.waiting or tree.root.has_meta("workshop_session"):
			tree.quit(19)
			return
		reached(role+"_blocked")
		if role=="cancel":
			point(695.)
			return
		while not FileAccess.file_exists("user://retry.signal"):
			await tree.process_frame
			OS.delay_msec(8)
		point(585.)
	for i in 17000:
		await tree.process_frame
		var scene=tree.current_scene
		if is_instance_valid(scene) and scene.name=="TechSim" and scene.mode=="title":
			if not tree.root.has_meta("workshop_session"):
				tree.quit(21)
				return
			if role=="owner":
				if scene.save_exists or scene.fixture:
					tree.quit(22)
					return
				scene.start(true)
				for j in 10:await tree.process_frame
				scene.garage.skip_morning()
				for j in 4:await tree.process_frame
				scene.return_home()
				if not scene.save_exists or scene.save_error or scene.mode!="title":
					tree.quit(23)
					return
				reached("owner_ready")
				while not FileAccess.file_exists("user://close.signal"):
					await tree.process_frame
					OS.delay_msec(10)
			elif role=="retry":
				if not scene.save_exists or scene.save_error or not scene.d.tech or scene.front._menu.Continue.disabled:
					tree.quit(24)
					return
				reached("continued")
			scene.quit_game()
			return
		OS.delay_msec(3)
	tree.quit(25)
"@
[IO.File]::WriteAllText((Join-Path $userdata 'start.gd'),$scriptBody.Replace('QA_FOLDER',$userdata.Replace('\','/')),$utf8)
$launched=@{}
function Start-TechSimProbe([string]$Role){
 $log=Join-Path $work ($Role+'.log')
 $cli=@('--headless','--audio-driver','Dummy','--fixed-fps','30','--log-file',('"'+$log+'"'),'--','--native-playtest')
 if($Role -eq 'deny'){$cli+='--fixture'}
 $cli+=$Role
 $proc=Start-Process -FilePath $exe -ArgumentList $cli -WorkingDirectory $container -WindowStyle Hidden -PassThru
 $launched[$Role]=$proc
 Write-Output ($Role+' PID '+$proc.Id)
}
function Wait-TechSimSignal([string]$Role,[string]$Expected){
 $marker=Join-Path $userdata ($Expected+'.ok')
 $timer=[Diagnostics.Stopwatch]::StartNew()
 while(!(Test-Path -LiteralPath $marker)){
  if($launched[$Role].HasExited -or $timer.Elapsed.TotalSeconds -gt 180){throw ('Missing '+$marker)}
  Start-Sleep -Milliseconds 100
 }
}
function Confirm-TechSimProcess([string]$Role,[int]$Code){
 $proc=$launched[$Role]
 if(!$proc.WaitForExit(180000)){throw ('Timed out '+$Role)}
 $proc.Refresh()
 $log=Join-Path $work ($Role+'.log')
 if($proc.ExitCode -ne $Code -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load')){throw ('Inspect '+$log+' exit '+$proc.ExitCode)}
}
function Confirm-TechSimSnapshot {
 $save=Join-Path $userdata 'home.save'
 if($snapshot -ne (Get-FileHash -LiteralPath $save).Hash){throw 'A duplicate changed the save'}
}
$mutex=New-Object System.Threading.Mutex($false,'TechSimPlaytestEngine')
$before=$env:APPDATA
try{
 try{$acquired=$mutex.WaitOne(1800000)}catch [Threading.AbandonedMutexException]{$acquired=$true}
 if(!$acquired){throw 'Engine unavailable'}
 if(!(Test-Path -LiteralPath $exe)){Copy-Item -LiteralPath $original -Destination $exe}
 if($hash -ne (Get-FileHash -LiteralPath $exe).Hash){throw 'QA executable mismatch'}
 [IO.File]::WriteAllText((Join-Path $container 'override.cfg'),$override,$utf8)
 $env:APPDATA=$profileDir
 Start-TechSimProbe owner
 Wait-TechSimSignal owner owner_ready
 $snapshot=(Get-FileHash -LiteralPath (Join-Path $userdata 'home.save')).Hash
 Start-TechSimProbe cancel
 Confirm-TechSimProcess cancel 0
 if(!(Test-Path -LiteralPath (Join-Path $userdata 'cancel_blocked.ok'))){throw 'Second window did not block'}
 Confirm-TechSimSnapshot
 Start-TechSimProbe retry
 Wait-TechSimSignal retry retry_blocked
 Confirm-TechSimSnapshot
 New-Item -ItemType File -Path (Join-Path $userdata 'close.signal')|Out-Null
 Confirm-TechSimProcess owner 0
 New-Item -ItemType File -Path (Join-Path $userdata 'retry.signal')|Out-Null
 Confirm-TechSimProcess retry 0
 if(!(Test-Path -LiteralPath (Join-Path $userdata 'continued.ok'))){throw 'Retry did not reach Continue'}
 Confirm-TechSimSnapshot
 Start-TechSimProbe deny
 Confirm-TechSimProcess deny 2
 Confirm-TechSimSnapshot
 if(Get-ChildItem -LiteralPath $userdata -Filter 'techsim-open.*.lock' -Force){throw 'Leaked marker'}
 Set-Content -LiteralPath (Join-Path $work 'TESTED.txt') -Value ($hash+'  session guard  '+$snapshot) -Encoding ASCII
 Write-Output 'PASS installed owner, duplicate Retry, Quit, handoff, Continue and fixture denial. Original career bytes unchanged.'
}finally{
 foreach($proc in $launched.Values){
  if(!$proc.HasExited -and !$proc.WaitForExit(1000)){$proc.Kill();$proc.WaitForExit()}
  $proc.Dispose()
 }
 $env:APPDATA=$before
 if($acquired){$mutex.ReleaseMutex()}
 $mutex.Dispose()
}
