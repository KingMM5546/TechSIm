extends SceneTree
## Viewport tests of the real bench. Only fixture tickets live in memory.
## --capture writes PNGs into build/four/seams. --quick limits image review.
const Bench=preload("res://bench/bench.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const InputRoute=preload("res://tests/seam4_input.gd")
const Visual=preload("res://bench/pick_visual.gd")
const Sounds=preload("res://audio/cues.gd")
const OUT:="res://build/four/seams/"
var errors:=0
var checks:=0
var b
var capture:=false
var quick:=false
var label:=""
var changed:=0
var cues:=[]
var last:=""
var times:=PackedInt64Array()
var completed:=0
var renders:=0

func _initialize(): run.call_deferred()

func expect(ok:bool,why:String):
	checks+=1
	if ok: return
	errors+=1
	if errors<=20: print("FAIL ",label," / ",why," / ",last," / ",b.r)

func frames(n:=1):
	for i in n: await RenderingServer.frame_post_draw

func save(path:String):
	var image:=root.get_texture().get_image()
	expect(image.save_png(OUT+path+".png")==OK,"capture "+path)
	renders+=1

func key(code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(p:Vector2):
	InputRoute.button(b,p,true)
	InputRoute.button(b,p,false)

func make(kind:String,stocked:=false,state:Dictionary={},reduced:=true):
	if is_instance_valid(b): b.free()
	b=Bench.new()
	root.add_child(b)
	label=kind
	var r:=state
	if not r:
		r=Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
		r.stage="loosen"
		if not stocked: r.turns=[0,0,0,0]
	b.start(r,Bench.new_layout(),true,true,Catalog.CAP.duplicate(),reduced)
	b.feedback.connect(func(msg:String,_success:bool): last=msg)
	b.sound.connect(func(id:String):
		cues.push_back(id)
		expect(id in Sounds.LEVELS or id in Sounds.Actions.BENCH or id in Sounds.Extension.TOOLS or id in Sounds.Contact.LEVELS,"registered cue "+id)
	)
	b.changed.connect(func():
		changed+=1
		expect(Bench.valid_state(b.r,b.slots),"valid after command")
	)
	changed=0
	cues.clear()
	if not stocked: key(KEY_2)

func section(path:PackedVector2Array,a:int,z:int,mask:=MOUSE_BUTTON_MASK_LEFT):
	var dir:=1 if a<z else -1
	for i in range(a+dir,z+dir,dir):
		InputRoute.motion(b,path[i],path[i-dir],mask)

func route_is_visible(route:PackedVector2Array) -> bool:
	for p in route:
		if not b.get_viewport().get_visible_rect().has_point(p): return false
	return route.size()>0

func preview(index:int,kind:String):
	make(kind,false,{},not capture)
	expect(b.seam_ready(), "pick ready")
	var reverse:=index%2!=0
	var route:PackedVector2Array=b.seam_path(reverse)
	expect(route.size()==145 and route[0].is_equal_approx(route[-1]) and route_is_visible(route),"complete visible path")
	var home:Vector2=b.camera.unproject_position(b.model.models.cover.global_transform*b.model.models.cover.mesh.get_aabb().get_center())
	expect(not b.seam_over(home),"cover centre is not a rim")
	click(home)
	expect(not changed and not b.seam_active() and not b.seam_progress(),"centre click blocked")
	click(route[0])
	expect(not changed and not b.seam_active() and not b.seam_progress(),"edge click blocked")
	b.act("rear","rear",360.,4000.)
	expect(not changed and b.r.stage=="loosen","arc and travel cannot pay for a trace")
	var stock:Dictionary=b.stock.duplicate(true)
	if capture:
		InputRoute.motion(b,route[0]+Vector2.DOWN*46.,home,0)
		await frames(12 if kind=="pad" else 2)
		if kind=="pad": save("motion/00-ready")
	var f0:=Engine.get_frames_drawn()
	InputRoute.button(b,route[0],true)
	expect(b.seam_active() and not changed,"contact registered in mouse-down dispatch")
	if capture and kind=="pad":
		await frames()
		save("motion/01-contact")
		print("FEEDBACK first contact sampled at rendered frame offset ",Engine.get_frames_drawn()-f0)
	var shot:int=[54,108,38,91,66,51,35,95,84,29][index%10]
	var previous:=0.
	var anchor:Vector3=b.model.models.cover.global_position
	var chip_count:=0
	var monotonic:=true
	for i in range(1,route.size()):
		var t:=Time.get_ticks_usec()
		InputRoute.motion(b,route[i],route[i-1])
		if i<144: times.push_back(Time.get_ticks_usec()-t)
		var progress:float=b.seam_progress()
		if progress<previous or progress>float(i)/144.+.01 or progress<float(i)/144.-.01: monotonic=false
		previous=progress
		if i==1: expect(progress>0. and not changed,"first movement in event dispatch, no disk churn")
		if i==72: expect(not changed and b.r.stage=="loosen" and not b.pick_motion.trace.complete,"halfway")
		if i==143: expect(not changed and b.r.stage=="loosen","last untraced length matters")
		if not capture: continue
		if kind=="pad" or i%8==0 or i==shot: await frames()
		if i==shot:
			if kind!="pad": await frames(13)
			save("capture/%02d"%index)
			expect(anchor.distance_to(b.model.models.cover.global_position)>.001,"released side lifts before separation")
		if kind=="pad":
			if i in [1,12,28,44,66,72,108,136,143,144]: save("motion/%03d-slide"%i)
			if i==1: print("FEEDBACK first slide sampled at rendered frame offset ",Engine.get_frames_drawn()-f0-1)
			if i==72: chip_count=cues.size()
	expect(monotonic,"progress agrees with travelled distance")
	InputRoute.button(b,route[-1],false)
	expect(b.r.stage=="inside" and b.seam_progress()==1. and not b.seam_active(),"full circuit opens")
	expect(changed==1 and cues.count("release")==1,"one release command, one final sound")
	expect(b.r.get("seam_run",false) and not b.r.has("seam"),"continuous hand achievement, clean save")
	expect(b.stock==stock and b.r.turns.count(0)==4,"stock and parked screws conserved")
	if b.r.stage=="inside": completed+=1
	if capture:
		if kind=="pad": expect(chip_count>=5,"distinct clip cues during passage")
		var panel:=Visual.panel(b)
		var low:=INF
		var first:=panel.global_position
		for j in 36:
			await frames()
			var box:=panel.global_transform*panel.mesh.get_aabb()
			low=minf(low,box.position.y)
			if j==10: save("lift/%02d"%index)
			if kind in ["pad","pc","mouse"] and j in [4,8,14,18,24,34]:
				save("motion/"+kind+"-%02d"%j)
		expect(first.distance_to(panel.global_position)>1.,"panel carried to tray")
		expect(low>-.10,"no panel under worktop "+str(low))
		print("CAPTURE ",index," ",kind," min panel height=",snappedf(low,.001)," cues=",cues)
	else: print("ROUTE ",index," ",kind," reverse=",reverse," progress=",snappedf(previous,.001)," saves=",changed)

func run():
	var flags:=OS.get_cmdline_user_args()
	if "--fixture" not in flags:
		quit(2)
		return
	capture="--capture" in flags
	quick="--quick" in flags
	if capture:
		for folder in ["capture","lift","motion"]:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+folder))
	await process_frame
	var kinds:=["pad"]+Fit.STEPS.keys()
	for i in kinds.size():
		if quick and i not in [0,2,5,10]: continue
		await preview(i,kinds[i])
	if not quick: await extreme()
	if not quick and not capture:
		negative()
		accessibility()
		reopen()
		angles()
		freehand()
	b.free()
	times.sort()
	print("INPUT ordinary motion dispatch, n=",times.size()," median=",times[floori(.5*times.size())],"us p95=",times[floori(.95*times.size())],"us. Fixture CPU time only.")
	print("SEAMS completed=",completed," renders=",renders," checks=",checks," errors=",errors)
	quit(1 if errors else 0)

func negative():
	for kind in ["pad","pc","keyboard","mouse"]:
		make(kind,true)
		label+=" interruptions"
		key(KEY_2)
		expect(not b.seam_ready() and b.seam_path().is_empty(),"blocked while screwed")
		click(b.target_at("rear"))
		expect(b.r.stage=="loosen" and not b.r.has("seam"),"cannot lift with screws in")
		key(KEY_1)
		for i in 4:
			click(b.target_at("screw"+str(i)))
			expect(b.r.turns[i]==0,"driver parks screw "+str(i))
		expect(not b.seam_ready(),"wrong tool")
		key(KEY_2)
		expect(b.seam_ready(),"eligible after parking")
		var route:PackedVector2Array=b.seam_path()
		changed=0
		InputRoute.button(b,route[0],true)
		InputRoute.motion(b,route[72],route[0])
		section(route,72,74)
		expect(b.seam_active() and not b.seam_progress() and b.pick_motion.slipped,"no jumping between sides")
		InputRoute.motion(b,route[0],route[74])
		section(route,0,31)
		var old:float=b.seam_progress()
		expect(old>.20 and old<.22,"recovered at slipped point")
		section(route,31,9)
		section(route,9,31)
		expect(old==b.seam_progress(),"scrubbing backward and forward adds nothing")
		InputRoute.button(b,route[31],false)
		expect(changed==1 and not b.seam_active(),"one partial commit")
		InputRoute.button(b,route[73],true)
		section(route,73,80)
		InputRoute.button(b,route[80],false)
		expect(old==b.seam_progress() and changed==1,"cannot insert at disconnected point")
		for i in range(0,144,4): click(route[i])
		expect(old==b.seam_progress() and changed==1,"isolated clicks do not release the rest")
		var copy:Dictionary=bytes_to_var(var_to_bytes(b.r))
		expect(copy==b.r and Bench.valid_state(copy,b.slots),"round trip in memory")
		make(kind,false,copy)
		expect(b.seam_progress()==old,"restored distance")
		InputRoute.button(b,route[31],true)
		section(route,31,46)
		b.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		expect(not b.seam_active() and changed==1 and b.seam_progress()>old,"focus loss preserves gain")
		var focus:float=b.seam_progress()
		InputRoute.button(b,route[46],false)
		InputRoute.motion(b,route[47],route[46])
		expect(focus==b.seam_progress() and changed==1,"stale release or motion ignored")
		InputRoute.button(b,route[46],true)
		section(route,46,52)
		key(KEY_ESCAPE)
		expect(not b.seam_active() and b.view=="device" and changed==2,"Escape pauses only this stroke")
		InputRoute.button(b,route[52],true)
		section(route,52,55)
		InputRoute.motion(b,route[56],route[55],0)
		expect(not b.seam_active() and changed==3,"lost button pauses safely")
		InputRoute.button(b,route[55],true)
		section(route,55,60)
		InputRoute.button(b,route[60],true,MOUSE_BUTTON_RIGHT)
		expect(not b.seam_active() and b.drag.get("right",false) and changed==4,"right pan interrupts")
		var pan:=route[60]+Vector2(19,8)
		InputRoute.motion(b,pan,route[60],MOUSE_BUTTON_MASK_RIGHT)
		InputRoute.button(b,pan,false,MOUSE_BUTTON_RIGHT)
		expect(b.offset!=Vector3.ZERO and not b.drag,"camera moved")
		key(KEY_R)
		key(KEY_SPACE)
		expect(not b.seam_ready() and b.seam_progress()>.40,"tool swap preserves distance")
		key(KEY_2)
		key(KEY_G)
		expect(not b.seam_ready() and b.dock_open,"instruments suspend the pick")
		key(KEY_G)
		expect(InputRoute.trace(b,true) and changed==5,"finish from opposite end")
		expect(not b.r.get("seam_run",false) and not b.r.has("seam"),"no single-stroke award after interruption")

func accessibility():
	for kind in ["pad","mouse","console","reader"]:
		make(kind)
		label+=" keyboard"
		b.assist=true
		for n in 12:
			key(KEY_ENTER)
			if n<11: expect(b.r.stage=="loosen" and absf(b.seam_progress()-(n+1)/12.)<.001,"one step per Enter")
		expect(b.r.stage=="inside" and changed==12 and not b.r.get("seam_run",false),"staged access finishes")
		make(kind)
		label+=" latch"
		b.assist=true
		var path:PackedVector2Array=b.seam_path()
		click(path[0])
		expect(b.seam_active() and b.pick_motion.latch and not b.seam_progress(),"tap latches only")
		section(path,0,40,0)
		click(path[40])
		expect(changed==1 and not b.seam_active() and b.seam_progress()>.27,"tap stops")
		click(path[40])
		section(path,40,144,0)
		expect(b.r.stage=="inside" and changed==2 and not b.seam_active(),"hands-free follow completes")

func reopen():
	make("pad")
	label+=" reassembly"
	expect(InputRoute.trace(b),"initial opening")
	key(KEY_3)
	var plug:Vector2=b.target_at("plug")
	var socket:Vector2=b.target_at("socket")
	InputRoute.button(b,plug,true)
	InputRoute.motion(b,socket,plug)
	InputRoute.button(b,socket,false)
	expect(b.r.connected,"reconnected")
	key(KEY_2)
	click(b.target_at("lead"))
	expect(b.r.routed,"routed")
	key(KEY_SPACE)
	key(KEY_T)
	click(b.target_at("cover"))
	expect(b.r.stage=="tighten","parked shell reseated")
	key(KEY_U)
	key(KEY_2)
	expect(b.seam_ready() and not b.seam_progress(),"new trace required")
	var path:PackedVector2Array=b.seam_path()
	InputRoute.button(b,path[0],true)
	section(path,0,36)
	InputRoute.button(b,path[36],false)
	expect(b.r.has("seam") and b.r.reopens==1,"second inspection")
	key(KEY_U)
	expect(b.r.stage=="tighten" and not b.r.has("seam") and Bench.valid_state(b.r,b.slots),"reseal clears partial distance")
	key(KEY_U)
	expect(b.seam_progress()==0. and InputRoute.trace(b,true),"clean reopen and counterclockwise release")

func angles():
	for kind in ["pad","tv","mini","handheld","phone","speaker"]:
		make(kind)
		label+=" orbital"
		var center:=Vector2(640,342)
		InputRoute.button(b,center,true)
		InputRoute.motion(b,center+Vector2(43,41),center)
		InputRoute.button(b,center+Vector2(43,41),false)
		expect(b.spin!=0. and b.tilt!=0.,"centre drag rotates")
		InputRoute.button(b,center,true,MOUSE_BUTTON_WHEEL_DOWN)
		expect(b.zoom<1. and route_is_visible(b.seam_path()),"zoomed-out route fully on screen")
		expect(InputRoute.trace(b,true),"projected reverse orbit")
		make(kind)
		label+=" table"
		key(KEY_T)
		var path:PackedVector2Array=b.seam_path()
		expect(route_is_visible(path),"whole bench route available")
		if route_is_visible(path): expect(InputRoute.trace(b),"whole bench outline")
		make(kind)
		label+=" close lens"
		for i in 8: InputRoute.button(b,center,true,MOUSE_BUTTON_WHEEL_UP)
		expect(not route_is_visible(b.seam_path()),"cropped route at high zoom")
		b.assist=true
		for i in 16: key(KEY_ENTER)
		expect(b.r.stage=="loosen" and b.seam_progress()<1.,"no hidden keyboard completion")
		key(KEY_R)
		expect(InputRoute.trace(b),"recenter resumes cropped work")

func extreme():
	for kind in ["pad","phone","pc"]:
		make(kind,true,{},not capture)
		label+=" maximum working zoom"
		key(KEY_1)
		for i in [1,2,3]: click(b.target_at("screw"+str(i)))
		var screw:Vector2=b.target_at("screw0")
		for i in 14: InputRoute.button(b,screw,true,MOUSE_BUTTON_WHEEL_UP)
		expect(b.zoom>3.4,"maximum zoom")
		expect(b.target_at("screw0").is_finite(),"screw visible after lens zoom")
		click(b.target_at("screw0"))
		key(KEY_2)
		expect(b.seam_ready(),"pick ready at last screw")
		if not b.seam_ready(): continue
		var path:PackedVector2Array=b.seam_path(false,384)
		expect(not route_is_visible(path),"zoom crops the real case")
		# Walk the camera to the local shoulder. No global reset of earned work.
		var at:=0
		for j in 384:
			if path[j].distance_squared_to(screw)<path[at].distance_squared_to(screw): at=j
		var goal:=Vector2(640,46)
		for i in 8:
			var diff:=path[at]-goal
			if diff.length()<1.: break
			var from:=Vector2(640,360)
			var to:=from+diff.limit_length(250.)
			InputRoute.button(b,from,true,MOUSE_BUTTON_RIGHT)
			InputRoute.motion(b,to,from,MOUSE_BUTTON_MASK_RIGHT)
			InputRoute.button(b,to,false,MOUSE_BUTTON_RIGHT)
			path=b.seam_path(false,384)
		var p:=path[at]
		expect(p.distance_to(goal)<4.,"rim can be reached at top of screen")
		expect(b.seam_over(p) and b.target_at("rear").is_finite(),"top rim picks through screen bounds")
		var dir:=1 if path[(at+1)%384].y>p.y else -1
		InputRoute.button(b,p,true)
		for j in range(1,12):
			var next:=path[posmod(at+dir*j,384)]
			if not root.get_visible_rect().has_point(next): break
			InputRoute.motion(b,next,p)
			p=next
		expect(b.seam_active() and b.seam_progress()>.006,"insert and slide on cropped rim")
		if capture:
			await frames(3)
			save("motion/"+kind+"-maximum")
		var progress:float=b.seam_progress()
		InputRoute.button(b,p,false)
		key(KEY_R)
		expect(b.zoom==1. and b.seam_progress()==progress,"recenter restores framing and the same progress")
		expect(InputRoute.trace(b),"finish zoomed work")
		print("ZOOM ",kind," pointer=",path[at]," progressed=",progress," restored=",b.r.stage)

func freehand():
	var index:=0
	for kind in ["pad"]+Fit.STEPS.keys():
		make(kind)
		label+=" freehand"
		var path:PackedVector2Array=b.seam_path(index%2==0,180)
		var first:=(index*83+19)%180
		var p:=path[first]
		InputRoute.button(b,p,true)
		for i in range(1,181):
			# Subpixel offsets, modest hand variation and arbitrary start points.
			var drift:=Vector2(sin(i*.159),sin(i*.29))*6. if i<180 else Vector2.ZERO
			var next:=path[(first+i)%180]+drift
			InputRoute.motion(b,next,p)
			p=next
		InputRoute.button(b,p,false)
		expect(b.r.stage=="inside","follow freehand from a different start")
		index+=1
	print("FREEHAND 20 alternate starts, both directions and ±6 px drift")
