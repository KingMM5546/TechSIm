extends SceneTree
## Real viewport input through the interactive scene. No command edits and
## no campaign save files. The host owns the I/O boundary, as main does.
const Bench=preload("res://specialists/bench.gd")
const P=Bench.Stage
const C=Bench.C
const K=C.Kit
const L=C.Lab
const Card=P.Back.Card
const F=preload("res://specialists/fabrication.gd")
const UI=preload("res://ui/interface.gd")
const Sounds=preload("res://audio/cues.gd")
const Lines=preload("res://audio/player_lines.gd")
const LMB=MOUSE_BUTTON_LEFT
const RMB=MOUSE_BUTTON_RIGHT

class Host:
	extends Node
	var ui:=UI.new()
	var cues:=Sounds.new()
	var reduced:=false
	var assist:=false
	var active_window:=true
	var exiting:=false
	var mode:="specialist"
	var bindings:={}
	var messages:=[]
	var scene:Bench
	var specialist:Bench:
		get:return scene
	var mute_keys:=0
	var stops:=0

	func _ready():
		add_child(ui)
		add_child(cues)

	func _input(e:InputEvent):
		if e is InputEventKey and e.pressed and not e.echo and Bench.Bindings.mute_event(self,e):
			mute_keys+=1
			get_viewport().set_input_as_handled()

	func special_say(id:String):
		messages.append(id)
		var entry:Array=Lines.LINES[id]
		scene.caption(entry[0],float(entry[1])+.22)

	func special_cancel():
		stops+=1

var game:=Host.new()
var scene:Bench
var stage:P
var hud:Bench.Hud
var s:Dictionary
var checks:=0
var errors:=0
var actions:=0
var saved:=0
var exits:=0
var images:=0
var model_count:=0
var selected:=PackedStringArray()
var revision:="Input"
var folder:=""
var render:=false
var full:=false
var photo:=false
var brief:=false
var traces:=[]
var record:=[]
var cursor:=Vector2.ZERO
var context:=""
var states:={}
var slips:={}
var tech:=true
var roll:=352
var deadline:=0
var started:=0
var telemetry:=false
var speed:=false
var active_script:=false
var edge_frame:=-1
var edge_usec:=0
var max_frame:=0
var max_visible:=0
var max_sync_usec:=0
var tested_holds:={}

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--fixture"):
		quit(2)
		return
	render=args.has("--capture")
	full=args.has("--all")
	photo=args.has("--photos")
	brief=args.has("--brief")
	tech=not args.has("--cozy")
	telemetry=args.has("--timing")
	speed=args.has("--quick")
	game.reduced=args.has("--reduced")
	game.assist=args.has("--assist")
	for arg in args:
		if arg.begins_with("--models="):selected=arg.trim_prefix("--models=").split(",",false)
		if arg.begins_with("--roll="):roll=int(arg.trim_prefix("--roll="))
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_filename() or revision.begins_with(".") or roll<1 or roll>K.LIMIT:
		quit(2)
		return
	folder=ProjectSettings.globalize_path("res://build/four/specialist/"+revision)
	if render or telemetry:DirAccess.make_dir_recursive_absolute(folder)
	started=Time.get_ticks_msec()
	deadline=started+360000
	active_script=true
	call_deferred("_all")

func _process(_delta:float):
	if active_script and Time.get_ticks_msec()>deadline:
		print("FAIL timeout ",context)
		quit(1)
	return false

func expect(ok:bool,what:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=20:print("FAIL ",context,"  ",what)

func frames(n:=1):
	for i in n:await process_frame

func wait_motion():
	await frames(2)
	for i in 69:
		if not stage.busy():break
		await process_frame
	expect(not stage.busy(),"Motion completes in time")
	await process_frame

func snap(tag:String,always:=true):
	if not render or (not always and not photo):return
	if brief and tag not in ["02Results","04Modules","09Proof"]:return
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	var path:String=folder+"/"+s.id+"-"+tag+".jpg"
	expect(frame.save_jpg(path,.957)==OK,"Capture "+tag)
	images+=1

func dispatch(event:InputEvent):
	edge_frame=Engine.get_process_frames()
	edge_usec=Time.get_ticks_usec()
	root.push_input(event,true)

func measure_box()->Image:
	# The NOW column only, in actual viewport pixels. No spinning hardware,
	# effects, subtitles, pointer halo, reference or path labels.
	var frame:=root.get_texture().get_image()
	var k:=frame.get_width()/1280.
	return frame.get_region(Rect2i(1187*k,239*k,52*k,199*k))

func changed_pixels(before:Image,after:Image)->int:
	var count:=0
	for y in before.get_height():
		for x in before.get_width():
			var v:=before.get_pixel(x,y)-after.get_pixel(x,y)
			if maxf(absf(v.r),maxf(absf(v.g),absf(v.b)))>.134:count+=1
	return count

func latency(before:Image,i:int,accepted:bool):
	# A blocked attempt should leave the display unchanged. A completed
	# action has two render opportunities to reach the result column.
	var tick:=edge_frame
	var boot:=edge_usec
	var n:=0
	var frames_drawn:=0
	while frames_drawn<2:
		await RenderingServer.frame_post_draw
		frames_drawn+=1
		n=changed_pixels(before,measure_box())
		if n>=12 or not accepted:break
	var observed:=Engine.get_process_frames()-tick
	if accepted:
		expect(observed<=2 and n>=12,"Display changed within two frames "+str([s.id,i,observed,n]))
		max_visible=maxi(max_visible,observed)
	else:expect(n<12,"Cancelled input has no false readout")
	traces.append({"id":s.id,"input":i,"revision":s.rev,"expect_change":accepted,"process_frames":observed,"renders":frames_drawn,"pixels":n,"observer_us":Time.get_ticks_usec()-boot})

func move(point:Vector2):
	var e:=InputEventMouseMotion.new()
	e.position=point
	e.relative=point-cursor
	cursor=point
	dispatch(e)

func mouse(point:Vector2,down:bool,button:=LMB):
	var e:=InputEventMouseButton.new()
	e.position=point
	e.button_index=button
	e.pressed=down
	cursor=point
	dispatch(e)

func keycode(k:int,shift:=false,echo:=false):
	var event:=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.shift_pressed=shift
	event.pressed=true
	event.echo=echo
	dispatch(event)
	event.pressed=false
	dispatch(event)

func seek(name:String)->Dictionary:
	var obj:=scene.reach.find(name)
	expect(not obj.is_empty(),"Missing target "+name+"   "+str(scene.reach.hits.map(func(h):return h.key)))
	return obj

func projected(hit:Dictionary)->Vector2:
	var point:Vector2=hit.point
	expect(Rect2(0,0,1280,720).has_point(point),"On screen "+hit.key+" "+str(point))
	expect(hud.hit(point)=="","Control unobstructed "+hit.key+" "+str(point)+" region "+hud.hit(point))
	expect(scene.reach.over(point).get("key","")==hit.key,"Target independently clickable "+hit.key)
	return point

func all_visible():
	if errors:return
	for hit in scene.reach.hits:projected(hit)
	expect(hud.spills.is_empty(),"Text bounds "+str(hud.spills))

func point_on(key:String)->Vector2:
	var item:=seek(key)
	return projected(item) if item else Vector2.ZERO

func tap(at:Vector2):
	move(at)
	mouse(at,true)
	mouse(at,false)
	actions+=1

func drag(begin:Vector2,end:Vector2):
	move(begin)
	mouse(begin,true)
	for i in 7:move(begin.lerp(end,(i+1)/7.))
	mouse(end,false)
	actions+=1

func arc(center:Vector2,r:float,clock:bool):
	var begin:=center+Vector2.UP*r
	move(begin)
	mouse(begin,true)
	for i in 11:
		var a:float=(i+1)*PI*.053*(1. if clock else -1.)
		move(center+F.ray(a,r))
	mouse(cursor,false)
	actions+=1

func _save():
	var elapsed:=Time.get_ticks_usec()-edge_usec
	var frames_taken:=Engine.get_process_frames()-edge_frame
	max_frame=maxi(max_frame,frames_taken)
	max_sync_usec=maxi(max_sync_usec,elapsed)
	expect(frames_taken==0,"Save observed in originating input frame")
	expect(C.valid(s),"State valid on changed signal")
	record.append({"id":s.id,"revision":s.rev,"frame":edge_frame,"elapsed_frames":frames_taken,"sync_us":elapsed,"context":context})
	saved+=1

func _back():
	exits+=1

func panel(key:String):
	if errors:return
	expect(hud.areas.has(key),"UI control "+key+" "+str(hud.areas.keys()))
	if errors:return
	var r:Rect2=hud.areas[key]
	expect(Rect2(.0,.0,1280.,720.).encloses(r),"Interactable area "+key)
	tap(r.get_center())
	await frames(2)

func hold_to_move(at:Vector2,feel:String):
	var backup:=s.duplicate(true)
	mouse(at,true)
	if not tested_holds.has(feel):
		# Release below the threshold. The part must return to rest.
		for i in 30:
			if not scene.capture or scene.capture.elapsed>.527:break
			await process_frame
		expect(scene.capture and not scene.capture.ready,"Assist stays under threshold")
		mouse(at,false)
		expect(s==backup and not scene.capture,"Short hold cannot commit "+feel)
		await frames(2)
		tested_holds[feel]=true
		mouse(at,true)
	for i in 39:
		if not scene.capture or scene.capture.ready:break
		await process_frame
	expect(scene.capture and scene.capture.ready and scene.capture.elapsed>=.68,"Assist reaches threshold")
	expect(s==backup,"Hold preview alone has no authority")
	mouse(at,false)
	actions+=1

func action(key:String):
	if errors:return
	context=s.id+"   "+key
	var obj:=seek(key)
	if errors:return
	var at:=projected(obj)
	if errors:return
	if game.assist and obj.feel in ["counter","clockwise","pull","push","slide out","sweep"]:
		await hold_to_move(at,obj.feel)
		await wait_motion()
		return
	match obj.feel:
		"tap","wire","press":tap(at)
		"counter","clockwise":arc(at,14.,obj.feel=="clockwise")
		"pull","push","slide out":drag(at,at+Vector2.DOWN*(71. if obj.feel!="pull" else -71.))
		"sweep":drag(at-Vector2(obj.half.x*.831,0.),at+Vector2(obj.half.x*.831,0.))
		_:expect(false,"Unhandled gesture "+obj.feel)
	await wait_motion()

func trial(i:int):
	if errors:return
	context=s.id+"     test "+str(i)
	var f:=stage.face
	var key:="run"+str(i if f.motion=="tap" else -1)
	all_visible()
	var start:=point_on(key)
	if errors:return
	var sample:=measure_box() if telemetry and render else null
	if sample and i==0 and not s.signed:
		mouse(start,true)
		keycode(KEY_ESCAPE)
		mouse(start,false)
		await latency(sample,i,false)
		await process_frame
		sample=measure_box()
	if f.motion=="tap":tap(start)
	else:
		var end:=stage.frame(f.in_world(f.gates[i]))
		if start.distance_to(end)<6.:end+=Vector2(8.,.0)
		drag(start,end)
	if sample:await latency(sample,i,true)
	await frames(3)
	expect(stage.face.selected==i,"Physical trial "+str(i)+"   "+hud.result)
	var left:=K.faults(s.id,s.roll)&~int(s.fixed)
	expect(int(f.observed)==K.response(s.id,s.roll,i,left),"Actual response follows fault")
	expect(hud.output(i)==int(f.observed),"Visible test log agrees with instrument")
	expect(bool((s.proof if s.signed else s.survey)&(1<<i)),"Durable observation")
	if not speed:await frames(5)

func scan(i:int):
	if errors:return
	await action("view"+str(i))
	if errors:return
	all_visible()
	var q:=K.pole(s.id,s.roll,i)
	var origin:=point_on("scan"+str(i))
	if errors:return
	var end:=stage.frame(stage.scanner.body.to_global(stage.scanner.witness(q)))
	drag(origin,end)
	await frames(3)
	expect(bool(s.scans&(1<<i)),"Reader locks expected trace "+hud.result)
	expect(stage.glass.begins_with(str(K.reading(s.id,s.roll,i,K.faults(s.id,s.roll)))),"Actual measured value")
	if i==1:await snap("05Reader")
	await panel("retract")
	await wait_motion()
	expect(stage.pane==-1,"Return from reader")

func repair(i:int):
	if errors:return
	await action("lift"+str(i))
	if errors:return
	expect(s.tray==i and not (s.fixed&(1<<i)),"Lifted one unadjusted part")
	var m:Card=stage.bay.cards[i]
	var kind:=m.mode
	context=s.id+"   restore "+kind
	var target:=L.target(s,i)
	all_visible()
	await snap("07"+kind)
	if errors:return
	match kind:
		"drive":
			var center:=point_on("adjust0")
			drag(center,center+F.ray(target*TAU/12.,59.))
			await frames(2)
		"clean":
			for pin in 3:await action("adjust"+str(pin))
		"bridge","weave":
			for order in L.sequence(s,i):await action("adjust"+str(order))
		"ribbon":
			for j in 3:
				var where:=m.flex_spot(j,L.digit(target,j))
				drag(point_on("adjust"+str(j)),stage.frame(m.root.to_global(where)))
				await frames(2)
		"orbit":
			for j in 3:
				var mark:=L.digit(target,j)
				if L.digit(s.work[i],j)==mark:continue
				var center:=stage.frame(m.root.to_global(m.MIDDLE))
				drag(point_on("adjust"+str(j)),center+F.ray(mark*TAU/6.,98.))
				await frames(2)
		"chorus":
			for j in 3:
				for repeat in posmod(L.digit(target,j,4)-L.digit(s.work[i],j,4),4):
					await action("adjust"+str(j))
	expect(s.work[i]==target,"Adjustment reached "+kind+" "+str([s.work[i],target]))
	await action("bond"+str(i))
	expect(bool(s.fixed&(1<<i)),"Physical lock accepted "+hud.result)
	await snap("08"+kind,false)
	await action("seat"+str(i))
	expect(s.tray==-1,"Original seat restored")

func _edge_cases():
	context=s.id+"   input edges"
	var instruction:=scene.voice
	var pos:=point_on("plug-1")
	mouse(pos,true)
	mouse(pos,true)
	scene.lost_focus()
	mouse(pos,false)
	expect(not s.isolated and not scene.capture,"Cancel on blur, duplicate press")
	mouse(pos,true)
	keycode(KEY_ESCAPE)
	mouse(pos,false)
	expect(not s.isolated and not scene.capture and scene.active,"Esc consumes only held gesture")
	move(Vector2(600,400))
	mouse(cursor,true,MOUSE_BUTTON_WHEEL_UP)
	expect(stage.zoom>1.,"Wheel zoom")
	mouse(cursor,true,RMB)
	move(Vector2(719.,327.))
	mouse(cursor,false,RMB)
	expect(stage.pan.x>0 and stage.pan.y<0,"Right drag pan upper right")
	keycode(KEY_R)
	expect(stage.zoom==1. and stage.pan==Vector2.ZERO,"Reset")
	keycode(KEY_H,false,true)
	expect(not hud.guide,"Key echo ignored")
	keycode(KEY_H)
	expect(hud.guide,"Guide toggles")
	await snap("01Guide",false)
	keycode(KEY_H)
	await panel("keys")
	expect(hud.help,"Help")
	await snap("01Help",false)
	keycode(KEY_ESCAPE)
	await frames(2)
	expect(not hud.help and scene.active,"Back exits help")
	expect(scene.voice==instruction and hud.talking=="","F3 retains current instruction across help and blur")

func expected_corrections()->int:
	return 0

func expected_returns()->int:
	return 1

func _case(id:String):
	context=id+"   initial"
	var previous_saves:=saved
	var previous_exits:=exits
	s=C.fresh(id,roll,tech)
	scene=Bench.new()
	game.scene=scene
	game.add_child(scene)
	scene.changed.connect(_save)
	scene.leave.connect(_back)
	scene.setup(game,s)
	stage=scene.platform
	hud=scene.hud
	await frames(4)
	expect(scene.active,"Live scene setup")
	expect(is_equal_approx(stage.pivot.position.y,P.Cradle.AXIS),"Initial spindle height")
	expect(is_equal_approx(stage.pivot.rotation.x,.0),"Initial orientation")
	if errors:return
	all_visible()
	await snap("00Bench")
	if model_count==0 or full:await _edge_cases()
	for i in 3:await trial(i)
	await snap("02Results")
	if errors:return
	await action("plug-1")
	expect(s.isolated and not s.open,"Disconnect and invert")
	all_visible()
	await snap("03Cover")
	for i in C.lock_count(id):await action("turn"+str(i))
	expect(s.locks==C.full_mask(id),"All captive keepers released")
	await action("case-1")
	expect(s.open and s.tray==-1,"Cover removed before inspection")
	if errors:return
	all_visible()
	await snap("04Modules")
	for i in 3:await scan(i)
	if errors:return
	var faults:=K.faults(id,roll)
	for i in 3:
		if faults&(1<<i):await panel("mark"+str(i))
	await snap("06Marked")
	await panel("sign")
	expect(s.signed and s.fixed==0,"Deduced by hand")
	for i in 3:
		if faults&(1<<i):await repair(i)
	if errors:return
	all_visible()
	await action("case-1")
	expect(not s.open,"Reassembly")
	for i in C.lock_count(id):await action("turn"+str(i))
	expect(s.locks==0,"All captive keepers seated")
	await action("plug-1")
	expect(not s.isolated and not s.proof,"Front retest required")
	for i in 3:await trial(i)
	expect(C.solved(s) and C.mistakes(s)==expected_corrections(),"Verified with expected corrections")
	all_visible()
	if id=="beacon":
		await snap("09Wake",false)
		if not game.reduced:await frames(74)
		expect(is_equal_approx(stage.face.dawn,1.) and stage.face.sky.visible,"Final constellation visible")
	await snap("09Proof")
	await panel("finish")
	expect(saved-previous_saves==s.rev,"Save signal exactly once per edit")
	expect(exits==previous_exits+expected_returns(),"One return signal per exit")
	print("Input ",id," rev ",s.rev," cues ",game.cues.played.size()," errors ",errors)
	game.remove_child(scene)
	scene.free()
	await process_frame
	model_count+=1

func _all():
	root.add_child(game)
	await frames(3)
	for tier in range(1,5):
		var ids:=C.models(tier)
		if tier==4:ids.append("beacon")
		for id in ids:
			if selected.size() and id not in selected:continue
			await _case(id)
			if errors:break
		if errors:break
	expect(model_count>0,"At least one scene")
	var report:={"checks":checks,"models":model_count,"ms":Time.get_ticks_msec()-started,"images":images,"errors":errors,"actions":actions,"save_signals":saved,"returns":exits,"cues":game.cues.played.size(),"size":str(root.size)}
	if telemetry:
		report.merge({"max_sync_us":max_sync_usec,"max_command_frames":max_frame,"max_visible_frames":max_visible,"measured_outputs":traces.size(),"hold_edges":tested_holds.keys()})
		var timeline:=FileAccess.open(folder+"/feedback.json",FileAccess.WRITE)
		expect(timeline!=null,"Telemetry path")
		if timeline:
			timeline.store_string(JSON.stringify({"summary":report,"events":record,"results":traces},"  "))
			timeline.close()
	print("SPECIALIST INPUT ",JSON.stringify(report))
	if not errors:print("PASS specialist controls and mechanisms")
	game.cues.shutdown()
	var drain:=Time.get_ticks_msec()+320
	while Time.get_ticks_msec()<drain:await process_frame
	game.free()
	await frames(3)
	active_script=false
	quit(1 if errors else 0)

