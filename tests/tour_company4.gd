extends "res://tests/tour3.gd"
## Career footage, 30 fps. The two in-game dates are independent retained
## appointments produced by career4. There is one edit between their shoots.
## Bodies follow rehearsed camera marks. The station ray, case interface,
## hardware and controller are the live game's own input paths.
const Devices=preload("res://specialists/catalog.gd")
const Measure=preload("res://specialists/instruments.gd")
const Line=preload("res://campaign/line.gd")
const Owner=preload("res://campaign/firm.gd")
const RouteMap=preload("res://locations/plan.gd")
const Guides=preload("res://audio/player_lines.gd")
const SNAPSHOTS="res://build/four/routes/"
const OWN_SAVE="user://company_reel.save"
const PROOFS="res://build/four/film4/"
var run_label:=""
var still_label:=""
var stills:=0
var elapsed_live:=0
var arm_first:=-1
var arm_ticks:=0
var phase_start:=0.
var wrist_start:=Vector3.ZERO
var wrist_sweep:=.0
var featured_ticks:=0
var voice_clear_at:=0
var crew_start:=.0
var result_before:Image
var result_stamp:=-1
var result_hits:=0
var gestures:=0
var transcripts:=[]

func _valid_shot(d:Dictionary,tier:int)->bool:
	if not Journal.valid(d) or not d.has("career") or d.phase!="open" or not d.tech:return false
	if tier not in [1,4] or d.carried or not d.career.active or d.career.homecoming:return false
	var c:Dictionary=d.career
	var ticket:Dictionary=c.active.ticket
	if c.done.has("beacon") or c.site!=(1 if tier==1 else 2):return false
	if ticket.tier!=tier or ticket.id!=("loop" if tier==1 else "whorl"):return false
	if c.active.state.rev or Owner.Orders.bench_error(d):return false
	if tier==4 and (c.machines<4 or not c.auto or not c.lot or c.lot.tier!=2):return false
	return true

func _get_shot(tier:int)->Dictionary:
	var path:=SNAPSHOTS+"tier-"+str(tier)+".bin"
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	var d:Variant=f.get_var(false)
	f.close()
	if not d is Dictionary or not _valid_shot(d,tier):return {}
	print("Call sheet ",path.get_file(),"   ",FileAccess.get_sha256(path),"   day ",d.day,"  ",d.career.active.ticket.id,"   ticket ",d.career.active.ticket.roll)
	return d

func _stage(account:Dictionary):
	expect(is_instance_valid(game) and game.fixture and game.shop.save_path==OWN_SAVE,"private session")
	if errors:return
	if game.mode=="specialist":
		expect(not game.specialist.capture and not game.specialist.platform.busy(),"clean cut after an operation")
		game.clear_specialist()
	game.shop.data=account
	game.shop.events.clear()
	game.d=account
	# Do what boot does with unlocks earned before this save was opened.
	game.shop.achievements.record_saved_career(account)
	game.shop.achievements.pop_unlocks()
	game.guide_voice.recall()
	game.walk()
	game.persist()
	expect(room.site==account.career.site and game.mode=="walk" and not game.save_error,"one loaded site")
	context="opening position"
	active_cursor=Vector2.ZERO
	dot.left=0.

func check_data():
	if errors:return
	expect(game.fixture and game.shop.save_path==OWN_SAVE and not game.save_error,"private write")
	var loaded=game.Shop.new()
	loaded.save_path=OWN_SAVE
	expect(loaded.load_game().is_empty(),"fresh load")
	if errors:return
	expect(Journal.valid(loaded.data) and loaded.data.career==game.d.career and loaded.data.cents==game.d.cents,"true case, shipment and balance")

func _final_line():
	if speaking:transcripts.append({"who":speaking.actor,"duration":speaking.seconds,"in":speaking.frame,"out":Engine.get_process_frames()})
	super._final_line()

func _mark(label:String):
	context=label
	print("Reel ",label," ",snappedf((Engine.get_process_frames()-start_frame)/float(FPS),.01)," ",game.mode)

func _still(label:String):
	if run_label:still_label=label

func _now_column()->Image:
	var frame:=root.get_texture().get_image()
	var scale:=frame.get_width()/1280.
	return frame.get_region(Rect2i(1187*scale,239*scale,52*scale,199*scale))

func _readback():
	if not run_label or errors:return
	if result_before:
		var after:=_now_column()
		var changed:=0
		for y in after.get_height():
			for x in after.get_width():
				var delta:=result_before.get_pixel(x,y)-after.get_pixel(x,y)
				if maxf(absf(delta.r),maxf(absf(delta.g),absf(delta.b)))>.134:changed+=1
		var ticks:=Engine.get_process_frames()-result_stamp
		if changed>=12:
			print("Release -> visible reading ",ticks," frames, ",changed," pixels, ",context)
			result_before=null
			result_hits+=1
		elif ticks>=2:expect(false,"no live feedback in two process frames")
	if still_label:
		var file:=PROOFS+run_label+"/%02d-%s.jpg"%[stills,still_label]
		expect(root.get_texture().get_image().save_jpg(file,.952)==OK,"proof "+file)
		stills+=1
		still_label=""

func _pose(at:Vector3,to:Vector3,fov:float,cut:bool):
	var local:Vector3=at-Vector3.UP*room.camera.position.y
	var floor_y:=RouteMap.DECK if at.y>3. else .0
	local.y=floor_y+.002
	var plan:RouteMap=room.locations.current.plan
	if floor_y==0.:
		expect(plan.open(Vector2(local.x,local.z)),"camera outside cabinetry "+str(local))
	else:expect(local.z>RouteMap.DECK_START+.31 and local.z<6.8,"loft position")
	if errors:return
	room.body.position=plan.offset+local
	room.body.rotation.y=atan2(at.x-to.x,at.z-to.z)
	room.camera.rotation.x=asin((to-at).normalized().y)
	room.camera.fov=fov
	if cut:
		room.body.velocity=Vector3.ZERO
		room.body.reset_physics_interpolation()
		game.last_step=room.body.position

func _track(tag:String,from:Vector3,to:Vector3,look_from:Vector3,look_to:Vector3,n:int,wide:float,close:float):
	if errors:return
	_mark(tag)
	var follows_line:bool=room.site==2
	var rig=room.locations.current.line
	for i in n:
		var t:=float(i)/(n-1)
		var k:=smoothstep(.0,1.,t)
		_pose(from.lerp(to,k),look_from.lerp(look_to,k),lerpf(wide,close,k),i==0)
		if errors:return
		if i in [2,roundi(n*.48),n-2]:_still(tag+"-"+str(i))
		if follows_line:
			expect(rig.running and rig.cargo.visible and rig.product_id==game.d.career.lot.id,"live lot")
			if errors:return
			var arm=rig.lanes[rig.selected].arms[1]
			if arm.active and arm.power>.65:
				if arm_first<0:
					arm_first=Engine.get_process_frames()
					phase_start=arm.last_phase
				arm_ticks+=1
				if tag=="The precision cell":
					var wrist:Node3D=arm.arms[0].fingers
					var p:Vector2=room.camera.unproject_position(wrist.global_position)/root.get_visible_rect().size
					expect(wrist.is_visible_in_tree() and Rect2(.14,.08,.72,.745).has_point(p),"tool inside picture "+str(p))
					if featured_ticks==0:wrist_start=wrist.position
					wrist_sweep=maxf(wrist_sweep,wrist_start.distance_to(wrist.position))
					featured_ticks+=1
					if i==127:_still("working-stroke")
			elapsed_live+=1
		await process_frame

func _settle():
	if errors:return
	await frames(2)
	for i in 50:
		if not game.specialist.platform.busy():break
		await process_frame
	expect(not game.specialist.platform.busy(),"mechanical settle")
	await process_frame
	expect(game.specialist.hud.spills.is_empty(),"all notes fit")

func _resume(id:String):
	if errors:return
	expect(room.station()=="specialist","desk in reach, found "+room.station())
	if errors:return
	await key(KEY_E)
	expect(game.mode=="career","intake at specialist bench")
	if errors:return
	_still(id+"-manifest")
	await hold(1.23,"Contracts at "+Owner.SITES[room.site])
	await button("Resume")
	if errors:return
	_still(id+"-report")
	await hold(1.97,"Customer report")
	await button("Resume repair")
	if errors:return
	expect(game.mode=="specialist" and is_instance_valid(game.specialist),"specialist camera")
	if errors:return
	var scene=game.specialist
	expect(scene.active and scene.s.id==id and is_same(scene.s,game.d.career.active.state),"signed hardware")
	expect(not room.is_inside_tree(),"single camera owner")
	if id=="loop":
		expect(scene.voice=="spec1" and game.cues.instruction=="spec1" and scene.hud.talking==Guides.LINES.spec1[0],"full recorded hint")
		# The audio device in a dry run can advance on a different clock.
		# Reserve the whole recorded line in the export's frame domain.
		voice_clear_at=Engine.get_process_frames()+ceili(FPS*game.cues.narration.stream.get_length())+9
	await _settle()
	_still(id+"-nameplate")
	await hold(1.23,Devices.label(id))

func _aim(key_id:String):
	if errors:return {}
	var scene=game.specialist
	var hit:Dictionary=scene.reach.find(key_id)
	expect(not hit.is_empty(),"missing "+key_id)
	if errors:return {}
	expect(Rect2(4.,4.,1272.,712.).has_point(hit.point) and not scene.hud.hit(hit.point),"free center "+key_id)
	expect(scene.reach.over(hit.point).get("key","")==key_id,"unobstructed target "+key_id)
	return hit

func _approach(hit:Dictionary,at:Vector2):
	if errors:return
	var scene=game.specialist
	expect(scene.reach.over(at).get("key","")==hit.key and not scene.hud.hit(at),"physical grip "+hit.key)
	if errors:return
	var begin:=active_cursor
	var n:=clampi(roundi(6.+begin.distance_to(at)*.014),6,16)
	for i in range(1,n+1):
		motion(begin.lerp(at,smoothstep(0.,n,i)))
		await process_frame
	await frames(3)
	mouse(at,true)
	expect(scene.capture and scene.capture.hit.key==hit.key,"capture begins on "+hit.key)
	await frames(3)

func _release(previous:Dictionary,readback:=false,change:=true):
	if errors:return
	var scene=game.specialist
	expect(scene.s==previous,"no commit during preview")
	var rev:int=previous.rev
	if readback and run_label:
		expect(not result_before,"previous result visible")
		result_before=_now_column()
		result_stamp=Engine.get_process_frames()
	var stamp:=Engine.get_process_frames()
	mouse(active_cursor,false)
	expect(not scene.capture and scene.s.rev==rev+int(change),"one release, one action "+str(scene.hud.result))
	expect(Engine.get_process_frames()==stamp,"synchronous release")
	expect(not game.save_error and Journal.valid(game.d),"save after operation")
	print("Stroke ",context,"   ",stamp,"  rev ",rev," -> ",scene.s.rev)
	gestures+=1
	await _settle()

func _trial(index:int,n:int,wait:int):
	if errors:return
	var scene=game.specialist
	var s:Dictionary=scene.s
	var f=scene.platform.face
	_mark(Measure.mark(s.id,index)+" comparison")
	var hit:Dictionary=_aim("run-1")
	if errors:return
	expect(hit.feel=="dial" and f.motion=="turn","turning instrument")
	var before:=s.duplicate(true)
	var src:float=f.dial
	var at:Vector2=scene.platform.frame(f.in_world(f.spot(src)))
	await _approach(hit,at)
	if errors:return
	for j in range(1,n+1):
		var t:=lerpf(src,float(index),smoothstep(.0,n,j))
		var point:Vector2=scene.platform.frame(f.in_world(f.spot(t)))
		motion(point,MOUSE_BUTTON_MASK_LEFT)
		if j==roundi(n*.6):_still(s.id+"-turn"+str(index))
		await process_frame
	await _release(before,true)
	if errors:return
	var expected:=Measure.response(s.id,s.roll,index,Measure.faults(s.id,s.roll))
	expect(s.survey==int(before.survey|(1<<index)) and f.selected==index and f.observed==expected,"mechanical response at mark")
	expect(scene.hud.output(index)==expected,"comparison reaches the notebook")
	_still(s.id+"-response"+str(index))
	await frames(wait)

func _handle(id:String):
	if errors:return
	var hit:Dictionary=_aim(id)
	if errors:return
	context=id
	var scene=game.specialist
	var before:Dictionary=scene.s.duplicate(true)
	var at:Vector2=hit.point
	var counter:bool=hit.feel=="counter"
	await _approach(hit,at+Vector2.UP*13. if counter else at)
	if errors:return
	if counter:
		for j in range(1,15):
			var a:float=-PI*.575*smoothstep(.0,14.,j)
			motion(at+Vector2(sin(a),-cos(a))*13.,MOUSE_BUTTON_MASK_LEFT)
			if j==10:_still("quarter-"+id)
			await process_frame
	elif hit.feel=="pull":
		for j in range(1,18):
			motion(at+Vector2.UP*72.*smoothstep(.0,17.,j),MOUSE_BUTTON_MASK_LEFT)
			if j==11:_still("cover-lift")
			await process_frame
	else:expect(hit.feel=="tap","handle kind")
	await _release(before,false,hit.code!="view")
	await frames(3)

func _read_module(index:int):
	if errors:return
	_mark("Spectral reader")
	await _handle("view"+str(index))
	if errors:return
	var scene=game.specialist
	var s:Dictionary=scene.s
	var before:=s.duplicate(true)
	var stage=scene.platform
	var reader=stage.scanner
	context="scan"+str(index)
	var hit:Dictionary=_aim(context)
	if errors:return
	expect(stage.pane==index and hit.feel=="dial","optical reader active")
	var target:=Measure.pole(s.id,s.roll,index)
	await frames(14)
	await _approach(hit,stage.frame(reader.body.to_global(reader.witness(.0))))
	if errors:return
	for j in range(1,32):
		var v:=lerpf(.0,float(target),smoothstep(0.,31.,j))
		motion(stage.frame(reader.body.to_global(reader.witness(v))),MOUSE_BUTTON_MASK_LEFT)
		if j==16:_still("spectral")
		await process_frame
	await _release(before)
	expect(s.scans==(1<<index) and stage.glass.begins_with(str(Measure.reading(s.id,s.roll,index,Measure.faults(s.id,s.roll)))),"actual measured trace")
	if errors:return
	await frames(18)
	_still("trace")
	await hold(1.44,"Measured trace")

func _corner():
	var shop_y:=1.632
	_pose(Vector3(-.336,shop_y,.872),Vector3(-5.22,1.485,.428),57.,true)
	await frames(6)
	await _track("Pine & Third",Vector3(-.336,shop_y,.872),Vector3(-2.644,shop_y,-.567),Vector3(-5.22,1.485,.428),Vector3(-5.414,1.412,.793),106,57.,52.)
	await _track("From shelf to bench",Vector3(-2.824,shop_y,2.161),Vector3(-.753,shop_y,.706),Vector3(-.681,1.376,-3.558),Vector3(1.587,1.361,-2.593),94,61.,60.)
	await _track("The specialist bench",Vector3(-.753,shop_y,.706),Vector3(1.64,shop_y,-.644),Vector3(1.587,1.361,-2.593),Vector3(3.394,1.399,-1.117),98,60.,57.)
	await hold(.40)
	await _resume("loop")
	if errors:return
	for i in 3:await _trial(i,17,23)
	if errors:return
	expect(game.specialist.s.survey==7,"all three speed readings")
	var remaining:=voice_clear_at-Engine.get_process_frames()
	if remaining>0:await frames(remaining)
	expect(not game.specialist.hud.talking and voice_clear_at>0,"recorded line and subtitle have finished")
	_still("last-reading")
	_mark("Release the housing")
	await _handle("plug-1")
	_still("keeper")
	for i in 2:await _handle("turn"+str(i))
	await _handle("case-1")
	if errors:return
	expect(game.specialist.s.open and game.specialist.s.isolated,"real isolated bay")
	_still("cards")
	await hold(1.06,"Three service modules")
	await _read_module(1)
	if errors:return
	# The service line accrues time even while the reading is on screen.
	game.persist()
	check_data()

func _depot():
	var machine=room.locations.current.line
	var c:Dictionary=game.d.career
	crew_start=c.load
	var cycles:int=c.cycles
	var y:=RouteMap.DECK+1.632
	await _track("Tramworks",Vector3(4.244,y,5.262),Vector3(7.322,y,5.296),Vector3(9.585,1.79,.176),Vector3(9.39,1.974,-.699),122,57.,53.)
	if errors:return
	await _track("The precision cell",Vector3(8.34,1.634,3.241),Vector3(9.899,1.634,3.141),Vector3(9.216,1.361,1.76),Vector3(9.269,1.331,1.765),171,53.5,50.5)
	if errors:return
	expect(c.cycles==cycles and c.load>crew_start and machine.running and arm_ticks>=90,"moving real shipment "+str([c.load,arm_ticks]))
	expect(arm_first>=0 and absf(machine.lanes[machine.selected].arms[1].last_phase-phase_start)>.02,"arm moved during close shot")
	expect(featured_ticks>=150 and wrist_sweep>.052,"powered wrist travel through the shot")
	print("Line ",Line.label(c.lot),"   ",crew_start," -> ",c.load,"   arm engaged for ",arm_ticks," frames, featured ",featured_ticks," frames, probe travel ",wrist_sweep)
	await _track("Inside the glass lab",Vector3(7.534,1.632,-2.539),Vector3(8.034,1.632,-5.336),Vector3(8.632,1.48,-6.796),Vector3(8.169,1.389,-6.929),124,59.,57.)
	await hold(.37)
	await _resume("whorl")
	if errors:return
	await _trial(0,23,29)
	await _trial(2,34,27)
	if errors:return
	expect(game.specialist.s.survey==5 and not game.specialist.s.signed and not game.specialist.s.open,"unresolved instrument")
	_still("moonlight")
	await hold(2.36,"An unfamiliar shadow")
	game.persist()
	check_data()

func run():
	tech=true
	if "--proof-a" in OS.get_cmdline_user_args():run_label="take-a"
	elif "--proof-b" in OS.get_cmdline_user_args():run_label="take-b"
	var pine:=_get_shot(1)
	var tram:=_get_shot(4)
	expect(not _valid_shot({},1) and not _valid_shot(pine,4),"reject incomplete or mismatched checkpoint")
	expect(not pine.is_empty() and not tram.is_empty(),"Run tests/career4.gd first for the paid appointments")
	if errors:return
	expect(pine.seed_value==tram.seed_value and pine.day<tram.day,"same run, ordered days")
	if errors:return
	if run_label:
		expect(DisplayServer.get_name()!="headless","proof requires rendered frames")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROOFS+run_label))
		RenderingServer.frame_post_draw.connect(_readback)
	start_frame=Engine.get_process_frames()
	game=Scene.instantiate()
	root.add_child(game)
	room=game.garage
	expect(game.fixture and game.shop.save_path==SAVE,"fixture guard")
	if errors:return
	game.shop.save_path=OWN_SAVE
	for actor in game.Lines.LINES:
		for index in 16:
			var line:String=game.Lines.line(actor,index)
			if line:dialogue[game.Lines.path(actor,index)]=[actor,line]
	process_frame.connect(_transcript)
	var layer:=CanvasLayer.new()
	layer.layer=60
	root.add_child(layer)
	dot=Pointer.new()
	layer.add_child(dot)
	_stage(pine)
	if not errors:await _corner()
	if errors:return
	_stage(tram)
	if not errors:await _depot()
	if errors:return
	if run_label:RenderingServer.frame_post_draw.disconnect(_readback)
	process_frame.disconnect(_transcript)
	_final_line()
	var seconds:=(Engine.get_process_frames()-6)/float(FPS)
	expect(seconds>=42. and seconds<=64.,"42 to 64 seconds of footage")
	expect(gestures==11 and not dot.down and not game.specialist.capture,"all 11 complete gestures")
	expect(not game.specialist.hud.talking,"silent final frame")
	expect(elapsed_live>FPS*12 and game.d.career.load>crew_start,"automation continued after reaching the lab")
	if run_label:expect(result_hits==5 and stills>=24,"proof of instrument results")
	if errors:return
	print("Company ",seconds,"s, ",gestures," gestures, ",result_hits," readbacks, ",stills," frames, ",transcripts.size()," spoken cues")
	print("End reel frame ",Engine.get_process_frames())
	game.clear_specialist()
	await finish()
