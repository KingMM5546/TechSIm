extends SceneTree
## Isolated in-memory tickets. The viewport receives all pointer gestures.
const Bench=preload("res://bench/bench.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const Route=preload("res://tests/swab4_input.gd")
const Pointer=Route.Pointer
const KINDS=["mouse","reader","phone","handheld","laptop","mini","gpu","console","pc"]
var b
var checks:=0
var errors:=0
var changed:=0
var before:Dictionary
var stock:Dictionary
var id:String
var message:=""

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	run.call_deferred()

func expect(ok:bool,tag:String):
	checks+=1
	if ok:return
	errors+=1
	print("FAIL ",b.kind()," / ",tag,"  step=",b.r.step," swabs=",b.stock.swab," message=",message)

func mount(kind:String,manual:=true):
	if is_instance_valid(b):b.free()
	b=Bench.new()
	root.add_child(b)
	var r:=Fit.fresh(kind)
	r.stage="inside"
	r.turns=[0,0,0,0]
	while Fit.current(r)[1]!="swab":r.step+=1
	id=Fit.current(r)[0]
	b.start(r,Bench.new_layout(),manual,true,Catalog.CAP.duplicate(),true)
	b.equip("swab")
	b.feedback.connect(func(msg:String,_ok:bool):message=msg)
	b.changed.connect(func():changed+=1)
	before=r.duplicate(true)
	stock=b.stock.duplicate()
	changed=0
	message=""
	expect(b.at(Route.surface(b).origin)==id,"surface visible")

func untouched(tag:String):
	expect(b.r==before and b.stock==stock and b.tool=="swab" and not changed,tag)

func counterexamples(kind:String):
	mount(kind)
	var p:=Route.surface(b).origin
	var away:=p+Vector2(340.,134.)
	Pointer.button(b,p,true)
	Pointer.motion(b,away,p)
	Pointer.button(b,away,false)
	untouched("flick away")
	if changed:mount(kind)
	Pointer.button(b,p,true)
	for i in 25:
		Pointer.motion(b,p+Vector2.RIGHT*2.,p)
		Pointer.motion(b,p,p+Vector2.RIGHT*2.)
	Pointer.button(b,p,false)
	untouched("2 px jitter")
	var path:=Route.path(b)
	Pointer.button(b,path[0],true)
	var stroke=b.swab
	expect(stroke and is_instance_valid(stroke.residue),"visible residue")
	var coverage:=[]
	for i in range(1,path.size()):
		Pointer.motion(b,path[i],path[i-1])
		coverage.append(snappedf(stroke.amount(),.001))
		untouched("preview only")
	print("SWEEP ",kind," ",stroke.region," ",stroke.radius," ",coverage)
	Pointer.button(b,path[-1],false)
	expect(b.r.step==before.step+1 and b.stock.swab==stock.swab-1 and changed==1,"complete pass")
	Pointer.button(b,path[-1],false)
	expect(b.r.step==before.step+1 and b.stock.swab==stock.swab-1 and changed==1,"duplicate release")

func key(code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func completed(tag:String):
	expect(b.r.step==before.step+1 and b.stock.swab==stock.swab-1 and changed==1,tag)
	expect(b.tool=="hand" and not b.drag and not b.swab and Fit.valid(b.r),"clean handoff "+tag)
	expect(Fit.consumed(b.r).count("swab")==1,"single supply history "+tag)

func hold(path:PackedVector2Array):
	Pointer.button(b,path[0],true)
	for i in range(1,path.size()):Pointer.motion(b,path[i],path[i-1])

func interrupt(kind:String):
	mount(kind)
	var path:=Route.path(b)
	var p:=path[-1]
	for reason in ["escape","blur","pause","right","lost","outside","slip"]:
		hold(path)
		var mark=b.swab
		expect(mark and mark.amount()==1. and b.drag.has("swab"),"ready before "+reason)
		if not mark:return
		untouched("pending "+reason)
		match reason:
			"escape":key(KEY_ESCAPE)
			"blur":b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"pause":
				b.set_active(false)
				b.set_active(true)
			"right":
				Pointer.button(b,p,true,MOUSE_BUTTON_RIGHT)
				Pointer.button(b,p,false,MOUSE_BUTTON_RIGHT)
			"lost":Pointer.motion(b,p+Vector2.RIGHT,p,0)
			"outside":Pointer.button(b,Vector2(-5.,12.),false)
			"slip":Pointer.button(b,p+Vector2(280.,115.),false)
		Pointer.button(b,p,false)
		untouched("no stale commit after "+reason)
		expect(not b.drag and not b.swab,"discard pending "+reason)
		expect(mark.originals.is_empty() and not mark.residue.get_surface_override_material(0),"restore dirt "+reason)
	# A journey off the part must not synthesize coverage on re-entry.
	Pointer.button(b,path[0],true)
	var away:=p+Vector2(287.,106.)
	for q in path:
		Pointer.motion(b,away,b.cursor)
		Pointer.motion(b,q,away)
	expect(not b.swab.covered,"no off-part interpolation")
	Pointer.button(b,p,false)
	untouched("off-part strokes")
	b.act(id,id,0.,900.)
	untouched("pixel count cannot bypass surface")

func guarded(kind:String):
	mount(kind)
	for distance in [NAN,INF,-INF]:
		expect(not Fit.apply(b.r,id,"swab",true,false,id,0.,-1,b.stock,distance)[0],"non-finite pass blocked")
	untouched("invalid service inputs")
	var calls:=[]
	b.supply_guard=func():
		calls.append(b.r.step)
		return "Reserved for another ticket."
	var p:=Route.surface(b).origin
	Pointer.button(b,p,true)
	Pointer.button(b,p,false)
	expect(calls.is_empty(),"incomplete pass skips stock guard")
	expect(not Route.trace(b),"supply reservation")
	untouched("guard refuses complete work")
	expect(calls.size()==1 and not b.swab and message.begins_with("Reserved"),"guard on release")
	b.supply_guard=Callable()
	var path:=Route.path(b)
	hold(path)
	b.stock.swab=0
	Pointer.button(b,path[-1],false)
	expect(not b.stock.swab and message.begins_with("Out of stock"),"inventory refreshed on release")
	b.stock.swab=stock.swab
	untouched("stock gone before release")
	expect(Route.trace(b),"fresh payment allowed")
	completed("after recovery")

func access(kind:String):
	for mode in ["tap","enter","cozy"]:
		mount(kind,mode!="cozy")
		b.assist=mode!="cozy"
		var p:=Route.surface(b).origin
		if mode=="enter":key(KEY_ENTER)
		else:
			Pointer.button(b,p,true)
			Pointer.button(b,p,false)
		completed(mode)

func views(kind:String):
	for view in ["table","device","scope"]:
		mount(kind)
		match view:
			"table":
				key(KEY_T)
				for i in 4:Pointer.button(b,Route.surface(b).origin,true,MOUSE_BUTTON_WHEEL_DOWN)
			"device":
				b.tilt=.38
				b.spin=.48
				b.pose()
				for i in 4:Pointer.button(b,Route.surface(b).origin,true,MOUSE_BUTTON_WHEEL_UP)
			"scope":key(KEY_C)
		var size:=Route.surface(b).get_scale()
		if view=="table":expect(is_equal_approx(b.zoom,.8),"minimum zoom")
		var p:=Route.surface(b).origin
		Pointer.button(b,p,true)
		for i in 30:
			var jitter:=p+Vector2.RIGHT*(2. if i%2 else -2.)
			Pointer.motion(b,jitter,b.cursor)
		Pointer.button(b,p,false)
		untouched(view+" jitter")
		expect(Route.trace(b),view+" path "+str(size))
		completed(view)

func split_strokes(kind:String):
	mount(kind)
	var path:=Route.path(b)
	hold(path.slice(0,2))
	var stroke=b.swab
	var first:float=stroke.amount()
	expect(first>0. and first<1., "incomplete first stripe")
	Pointer.button(b,path[1],false)
	untouched("one stripe")
	expect(b.swab==stroke and not b.drag,"resume on same assembly")
	hold(path.slice(0,2))
	expect(is_equal_approx(first,stroke.amount()),"duplicate stripe buys no coverage")
	Pointer.button(b,path[1],false)
	untouched("duplicate stripe")
	hold(path.slice(2))
	untouched("pending return pass")
	Pointer.button(b,path[-1],false)
	completed("separate passes")

func microscope(kind:String):
	mount(kind)
	key(KEY_C)
	for i in 10:Pointer.button(b,Route.surface(b).origin,true,MOUSE_BUTTON_WHEEL_UP)
	var plane:=Route.surface(b)
	expect(is_equal_approx(b.scope_zoom,2.23),"maximum power")
	var p:=plane.origin
	var q:=p+Vector2.RIGHT*6.
	Pointer.button(b,p,true)
	Pointer.motion(b,q,p)
	Pointer.button(b,q,false)
	untouched("one tiny dab at maximum zoom")
	b.cancel()
	# Short overlapping passes fit inside the visible lens.
	var span:=minf(.32,215./plane.x.length())
	var depth:=minf(.17,114./plane.y.length())
	var path:=PackedVector2Array()
	for row in 5:
		var sign_x:=-1. if row%2==0 else 1.
		for side in [sign_x,-sign_x]:
			var at:=plane*Vector2(span*side,depth*(row-2)*.5)
			expect(b.at(at)==id,"visible under lens")
			path.append(at)
	hold(path)
	Pointer.button(b,path[-1],false)
	completed("maximum power")

const OUT:="res://build/four/swab4/"
const TILE:=Vector2i(312,246)
var sheet:Image

func capture(row:int,col:int,center:Vector2):
	var frame:=root.get_texture().get_image()
	var region:=Rect2i(Vector2i(center)-TILE/2,TILE)
	sheet.blit_rect(frame,region,Vector2i(col,row)*TILE)
	if b.kind()=="gpu":
		expect(frame.save_png(OUT+"gpu-%d.png"%col)==OK,"full frame")

func rendered():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await RenderingServer.frame_post_draw
	var format:=root.get_texture().get_image().get_format()
	sheet=Image.create_empty(TILE.x*4,TILE.y*KINDS.size(),false,format)
	for i in KINDS.size():
		var kind:String=KINDS[i]
		mount(kind)
		if i==0:
			var prime:=Time.get_ticks_usec()
			expect(b.swab and b.swab.texture and not b.swab.covered,"preview prepared on equip")
			await RenderingServer.frame_post_draw
			print("EQUIP first post_draw_us=",Time.get_ticks_usec()-prime)
		if kind in ["mouse","phone","reader","gpu"]:key(KEY_C)
		else:
			for tick in 5:Pointer.button(b,Route.surface(b).origin,true,MOUSE_BUTTON_WHEEL_UP)
		var center:=Route.surface(b).origin
		var path:=Route.path(b)
		Pointer.motion(b,path[0],b.cursor,0)
		for tick in 3:await RenderingServer.frame_post_draw
		capture(i,0,center)
		Pointer.button(b,path[0],true)
		var tick:=Engine.get_frames_drawn()
		var start:=Time.get_ticks_usec()
		Pointer.motion(b,path[1],path[0])
		var response:=Time.get_ticks_usec()-start
		var partial:float=b.swab.amount()
		expect(partial>0. and partial<1. and b.swab.texture,"same-event progress and dirt mask")
		expect(b.hud().task==b.guide() and b.guide().begins_with("Wipe"),"visible stroke cue")
		await RenderingServer.frame_post_draw
		print("RENDER ",kind," progress=",snappedf(partial,.001)," dispatch_us=",response,
			" post_draw_us=",Time.get_ticks_usec()-start," frame_delta=",Engine.get_frames_drawn()-tick)
		capture(i,1,center)
		for j in range(2,path.size()):Pointer.motion(b,path[j],path[j-1])
		expect(b.hud().task.begins_with("Release"),"release cue")
		await RenderingServer.frame_post_draw
		capture(i,2,center)
		untouched("rendered preview")
		Pointer.button(b,path[-1],false)
		await RenderingServer.frame_post_draw
		capture(i,3,center)
		completed("rendered")
	expect(sheet.save_png(OUT+"strokes.png")==OK,"comparison sheet")

func run():
	await process_frame
	print("Swab viewport ",Engine.get_version_info()," ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	for kind in KINDS:
		counterexamples(kind)
		interrupt(kind)
		split_strokes(kind)
		guarded(kind)
		views(kind)
		microscope(kind)
		access(kind)
	if DisplayServer.get_name()!="headless":await rendered()
	b.free()
	print("Swab checks ",checks," errors ",errors)
	quit(1 if errors else 0)
