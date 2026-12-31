extends "res://tests/teardown.gd"
## Exercise board gestures on the real mat. Deeper parts use the same fixture
## as teardown.gd. Diagnostic readings here are just setup for each ticket.
const Pieces=preload("res://bench/components.gd")
const OUTPUT:="res://build/four/board4/"
var folder_name:=""
var samples:=0
var defects:=0
var metrics:={}
var before_run:=false
var suite:=""
var device_count:=0
var edge_frames:=[]
var announcements:=[]
var snapshots:=0

func tick(n:=1):
	for i in n:await process_frame

func note(ok:bool,why:String):
	samples+=1
	if not ok:
		defects+=1
		metrics[why]=int(metrics.get(why,0))+1
		if metrics[why]<3:print("OBS ",case_id," ",why," cursor ",cursor," hit ",game.bench.at(cursor)," hovered ",game.bench.hover," last ",last)
	if not before_run:expect(ok,why)

func shot(label:String):
	if not capture:return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	expect(img.save_png(folder_name+label+".png")==OK,"write "+label)
	snapshots+=1

func pointer(p:Vector2,mask:=0):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.relative=p-cursor
	e.screen_relative=e.relative
	e.button_mask=mask
	root.push_input(e,true)
	cursor=p

func aux(p:Vector2,code:int,pressed:=true):
	var e:=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=code
	e.pressed=pressed
	root.push_input(e,true)
	cursor=p

func fresh(k:String,v:int,manual:=true,reduced:=false,assisted:=false):
	tech=manual
	setup(k,v,true)
	var b=game.bench
	b.reduced=reduced
	b.held.reduced=reduced
	b.changed.connect(func():edge_frames.append(Engine.get_process_frames()))
	b.feedback.connect(func(msg:String,ok:bool):announcements.append([Engine.get_process_frames(),msg,ok]))
	open()
	if errors:return
	key(KEY_SPACE)
	key(KEY_V)
	expect(b.parts and b.view=="device","exposed tray")
	b.assist=assisted
	if errors:return
	if k=="pad":
		await Helper.use(self,"plug","tweezers")
		for id in ["battery","motor_l","motor_r"]:await Helper.use(self,id,"hand")
	await Helper.use(self,"td_wire","tweezers")
	await Helper.clear_front(self)
	await Helper._studs(self,"td_main")
	key(KEY_SPACE)
	expect(b.tool=="hand","lift by hand")
	if errors:return
	var pos:=target("td_main")
	var at:=Engine.get_process_frames()
	var start:=Time.get_ticks_usec()
	var changes:=edge_frames.size()
	pointer(pos)
	click(pos)
	expect(Deep.lifted(b.r) and b.view=="device" and b.parts,"lift accepted")
	note(edge_frames.size()==changes+1 and edge_frames[-1]==at,"one synchronous state change")
	note(announcements[-1][0]==at and announcements[-1][2],"same-tick feedback")
	print("LIFT ",case_id," frame=",at," changed=",edge_frames[-1]," feedback=",announcements[-1][0]," event_processing_us=",Time.get_ticks_usec()-start," reduced=",reduced," assisted=",assisted)
	if capture:
		await shot("lift_"+k+"_"+str(at))
		print("DRAW ",case_id," next post_draw frame=",Engine.get_process_frames()," engine_dt=",Engine.get_process_frames()-at)

func dispose():
	if is_instance_valid(game.bench):game.bench.free()
	await tick()

func center(id:String)->Vector2:
	var b=game.bench
	for entry in b.model.targets:
		if entry[1]==id:return b.camera.unproject_position(entry[0].to_global(entry[2].get_center()))
	return Vector2.INF

func copper(x:float,z:float)->Vector2:
	var b=game.bench
	# Contact film is centred on 5.336, 3.465 at 0.421 board height.
	return b.camera.unproject_position(b.model.models.td_main.to_global(Vector3(5.336+x,.421,3.465+z)))

func brush_start(k:String="pad",assisted:=false,cozy:=false):
	await fresh(k,6,not cozy,false,assisted)
	if errors:return
	await Helper.use(self,"td_clean","")
	expect(game.bench.tool=="cleaner","held contact pen")

func gesture(points:Array):
	var start:Vector2=points[0]
	pointer(start)
	raw(start,true)
	for i in range(1,points.size()):pointer(points[i],MOUSE_BUTTON_MASK_LEFT)
	raw(cursor,false)

func wrong_strokes():
	for style in ["vertical","jitter","miss","cancel","blur","right"]:
		await brush_start()
		if errors:return
		var b=game.bench
		var old:Dictionary=b.r.duplicate(true)
		var stock:Dictionary=b.stock.duplicate()
		var first:=copper(0.,0.)
		context=style+" stroke"
		match style:
			"vertical":
				gesture([first,copper(0.,-2.5)])
			"jitter":
				var line:=[first]
				for i in 12:line.append(copper(.12 if i%2 else -.12,0.))
				gesture(line)
			"miss":
				gesture([first,copper(0.,-3.),copper(1.8,-3.),copper(.32,.15)])
			_:
				raw(first,true)
				pointer(copper(1.634,.24),MOUSE_BUTTON_MASK_LEFT)
				if style=="cancel":key(KEY_ESCAPE)
				elif style=="blur":b.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
				else:
					aux(cursor,MOUSE_BUTTON_RIGHT)
					aux(cursor,MOUSE_BUTTON_RIGHT,false)
				raw(cursor,false)
		note(b.r==old and b.stock==stock and Deep.cost(b.r)==Deep.cost(old) and not b.drag,"reject "+style)
		if not before_run:
			var band:Vector2=b.jig.film.get_shader_parameter("wipe_band")
			expect(band.x>band.y,"rejected wipe clears its preview")
		if style in ["jitter","vertical","miss"]:
			note(not announcements[-1][2] and last.length()>15,"recovery "+style)
		await dispose()
		if errors:return

func good_stroke(k:String,assist:bool,cozy:bool,rotated:bool):
	await brush_start(k,assist,cozy)
	if errors:return
	var b=game.bench
	if rotated:
		var start:=Vector2(450.,181.)
		raw(start,true)
		pointer(start+Vector2(133,93),MOUSE_BUTTON_MASK_LEFT)
		raw(cursor,false)
		expect(absf(b.spin)>.55 and b.tilt>.35,"orbit into contact face")
		for i in 11:aux(copper(0.,0.),MOUSE_BUTTON_WHEEL_UP)
		expect(b.zoom>3.44,"magnification")
	var p:=copper(.036,.023)
	var q:=copper(-1.702,.117) if rotated else p+Vector2(44.,0.)
	var cost:=Deep.cost(b.r)
	var before:=edge_frames.size()
	var tick_start:=Engine.get_process_frames()
	if assist or cozy:click(p)
	else:
		raw(p,true)
		for i in 6:pointer(p.lerp(q,(i+1)/6.),MOUSE_BUTTON_MASK_LEFT)
		if not before_run:
			var band:Vector2=b.jig.film.get_shader_parameter("wipe_band")
			expect(band.y-band.x>1. and not "contacts" in b.r.teardown.work,"preview only")
			expect(Deep.cost(b.r)==cost and edge_frames.size()==before,"no charge while holding")
		if capture:await shot("stroke_"+k+"_"+str(tick_start))
		raw(q,false)
	expect("contacts" in b.r.teardown.work and Deep.cost(b.r)==cost+80,"one completed cleaning")
	expect(edge_frames.size()==before+1 and announcements[-1][2],"one change from a valid pass")
	var copy:Dictionary=b.r.duplicate(true)
	raw(q,false)
	expect(copy==b.r and not b.drag,"duplicate release")
	if capture:await shot("clean_"+k+"_"+str(tick_start))
	await dispose()

func settle_points():
	await fresh("pad",6)
	if errors:return
	var b=game.bench
	await tick()
	var edge:=center("td_edge")
	var probe:=edge
	for py in 79:
		var p:=edge-Vector2(0.,py)
		if b.at(p)=="td_edge":probe=p
	pointer(probe)
	note(b.hover=="td_edge","initial hover")
	for i in 13:
		await tick()
		if capture and i in [0,5,12]:await shot("hover"+str(i))
		var actual:String=b.at(b.cursor)
		print("POINT ",i," ",Engine.get_process_frames()," hit=",actual," hover=",b.hover," edge=",center("td_edge")," pointer=",b.cursor)
		note(b.hover==actual,"stationary hover follows settling PCB")
	await dispose()

func trailing_edge():
	await fresh("pad",6)
	if errors:return
	var b=game.bench
	await tick()
	var p:=center("td_edge")
	for offset in 79:
		var q:=center("td_edge")+Vector2(0.,offset)
		if b.at(q)=="td_edge":p=q+Vector2.DOWN
	pointer(p)
	expect(b.hover=="td_main","start on bare board below P1")
	await tick(8)
	expect(b.at(p)=="td_edge","P1 reaches stationary pointer")
	note(b.hover=="td_edge","P1 enters hover without mouse movement")
	print("TRAILING P1 raw=",b.at(p)," hover=",b.hover," location=",p)
	await dispose()

func loose_card():
	await fresh("pad",6)
	if errors:return
	var b=game.bench
	await Helper.use(self,"td_gate","pick")
	await Helper._studs(self,"td_card")
	await Helper.use(self,"td_card","hand")
	if errors:return
	expect(Deep.is_out(b.r,"td_card"),"C1 parked")
	await tick(2)
	var p:=center("td_card")
	pointer(p)
	raw(p,true)
	var changes:=edge_frames.size()
	for i in 13:await tick()
	raw(p,false)
	note(not Deep.is_out(b.r,"td_card") and edge_frames.size()==changes+1,"retain moving C1 on press")
	if not errors and not Deep.is_out(b.r,"td_card"):
		expect(Deep.valid(b.r),"restored board")
		await tick(13)
		var restored:Dictionary=b.r.duplicate(true)
		var q:=center("td_card")
		raw(q,true)
		pointer(q+Vector2(100.,60.),MOUSE_BUTTON_MASK_LEFT)
		raw(cursor,false)
		note(restored==b.r,"orbit cannot re-lift card")
	await dispose()

func front_alignment():
	await fresh("pad",6)
	if errors:return
	var b=game.bench
	await tick(12)
	await Helper.use(self,"td_main","hand")
	if errors:return
	expect(not Deep.lifted(b.r),"turned over")
	for i in 11:
		await tick()
		if capture and i in [0,4,10]:await shot("return"+str(i))
		var model:Node3D=b.model.models.td_main
		var anchor:Vector2=b.camera.unproject_position(model.to_global(Pieces.bounds(model).get_center()))
		var p:=center("td_main")
		print("RETURN ",i," px=",p.distance_to(anchor)," actual=",anchor," projected=",p)
		note(p.distance_to(anchor)<1.,"follow refitted PCB")
	await dispose()

func gesture_suite():
	var args:=OS.get_cmdline_user_args()
	if "--fixture" not in args:quit(2);return
	before_run="--baseline" in args
	capture="--capture" in args
	suite="baseline" if before_run else "after"
	folder_name=OUTPUT+suite+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder_name))
	await tick()
	for fn in [settle_points,trailing_edge,loose_card,front_alignment,wrong_strokes]:
		await fn.call()
		if errors:break
	if not errors:
		await good_stroke("pad",false,false,false)
		await good_stroke("mouse",false,false,true)
		await good_stroke("pc",true,false,false)
		await good_stroke("laptop",false,true,false)
	print("BOARD ",suite," ",checks," checks, ",samples," sampled assertions, ",defects," defects ",metrics,", ",snapshots," captures, ",errors," errors")


func run():
	await gesture_suite()
	quit(1 if errors else 0)
