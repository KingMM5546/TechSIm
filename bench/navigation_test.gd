extends SceneTree
## Quantitative regression sweep through active hit centers, model transforms,
## magnification, overlapping HUD regions, view recovery and focus changes.
const Bench=preload("res://bench/bench.gd")
const Catalog=preload("res://shop/catalog.gd")
const Dock=preload("res://ui/diagnostics.gd")
const HUD=preload("res://ui/paper_hud.gd")
var checks:=0
var failures:=0
var b
var tags:={}

func _initialize(): run.call_deferred()

func check(ok:bool,why:String):
	checks+=1
	if ok: return
	failures+=1
	if failures<30: print("FAIL ",why)

func button(point:Vector2,down:bool,key:int):
	var e:=InputEventMouseButton.new()
	e.position=point
	e.button_index=key
	e.pressed=down
	root.push_input(e,true)

func motion(point:Vector2,step:Vector2,right:=true):
	var e:=InputEventMouseMotion.new()
	e.button_mask=MOUSE_BUTTON_MASK_RIGHT if right else MOUSE_BUTTON_MASK_LEFT
	e.position=point
	e.relative=step
	root.push_input(e,true)

func pan(amount:Vector2,origin:=Vector2(640,360)):
	var original:Transform3D=b.model.pad.global_transform
	var old:Vector2=b.camera.unproject_position(original.origin)
	var held:String=b.tool
	button(origin,true,MOUSE_BUTTON_RIGHT)
	motion(origin+amount,amount)
	button(origin+amount,false,MOUSE_BUTTON_RIGHT)
	var shifted:Vector2=b.camera.unproject_position(original.origin)-old
	check(shifted.distance_to(-amount)<.2,b.view+" right-drag matches camera direction "+str(shifted))
	check(b.tool==held and not b.drag,"tool retained and input released")
	check(b.model.pad.global_transform.is_equal_approx(original),"pan leaves device in place")

func floor_height(node:Node3D)->float:
	var y:=INF
	for item in node.find_children("*","MeshInstance3D",true,false):
		if not item.is_visible_in_tree(): continue
		var bounds:AABB=item.global_transform*item.get_aabb()
		y=minf(y,bounds.position.y)
	return y

func make(kind:String,inside:=false):
	b=Bench.new()
	root.add_child(b)
	var r:=Bench.Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
	r.stage="inside" if inside else "loosen"
	if inside: r.turns=[0,0,0,0]
	b.start(r,Bench.new_layout(),true,false,Catalog.INITIAL.duplicate(),true)

func world(id:String)->Vector3:
	for t in b.model.targets:
		if t[1]==id: return t[0].to_global(t[2].get_center())
	return Vector3.INF

func model(kind:String):
	make(kind)
	b.equip("driver")
	var original:Transform3D=b.model.pad.global_transform
	var min_y:=floor_height(b.model.pad)
	check(min_y>=-.02,kind+" model below work surface y="+str(min_y))
	for motion_xy in [Vector2(-318.,-115.),Vector2(350.,130.),Vector2(88.,0.)]:
		b.shortcut(KEY_R)
		var point:=Vector2(640.,380.)
		button(point,true,MOUSE_BUTTON_LEFT)
		motion(point+motion_xy,motion_xy,false)
		button(point+motion_xy,false,MOUSE_BUTTON_LEFT)
		check(b.model.pad.global_transform.is_equal_approx(original),kind+" anchored during orbit")
		check(floor_height(b.model.pad)>=-.02,kind+" floor at angle")
		var high:Transform3D=b.camera.global_transform
		b.shortcut(KEY_R)
		check(not b.camera.global_transform.is_equal_approx(high),kind+" rotate camera on drag")
	for i in 4:
		var id:="screw"+str(i)
		var start:Vector2=b.target_at(id)
		check(start.is_finite(),kind+" default access "+id)
		if not start.is_finite(): continue
		var anchor:=world(id)
		var point:Vector2=b.camera.unproject_position(anchor)
		check(b.at(point)==id,kind+" center hit "+id+" intercepted by "+b.at(point))
		for tick in 10:
			button(point,true,MOUSE_BUTTON_WHEEL_UP)
			button(point,false,MOUSE_BUTTON_WHEEL_UP)
		var zoomed:Vector2=b.camera.unproject_position(anchor)
		check(point.distance_to(zoomed)<.25 and b.zoom>3.,kind+" zoom stable at "+id+" drift="+str(point.distance_to(zoomed)))
		check(b.at(zoomed)==id,"same target while zoomed")
		pan(Vector2(42.,-28.),zoomed)
		b.shortcut(KEY_R)
		check(b.target_at(id).distance_to(start)<.25,"reset projection")
	print("Device ",kind," y_min=",snappedf(min_y,.0001))
	b.free()

func modes():
	make("pad",true)
	b.shortcut(KEY_3)
	pan(Vector2(62.,-27.))
	var before:Transform3D=b.camera.global_transform
	b.shortcut(KEY_C)
	pan(Vector2(-13.,37.))
	b.shortcut(KEY_C)
	check(b.camera.global_transform.is_equal_approx(before),"scope exit restores entire camera pose")
	b.shortcut(KEY_T)
	pan(Vector2(-80.,16.))
	b.shortcut(KEY_D)
	pan(Vector2(43.,-14.))
	b.shortcut(KEY_A)
	pan(Vector2(42.,21.))
	b.shortcut(KEY_X)
	b.shortcut(KEY_T)
	b.shortcut(KEY_X)
	var ui:=Control.new()
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(ui)
	var dock:=Dock.new()
	dock.attach(ui,b)
	dock.activate("tab")
	check(b.dock_open,"panel opened")
	pan(Vector2(-80.,-41.),Vector2(1115.,292.))
	check(b.dock_open,"secondary drag keeps test panel open")
	dock.activate("tab")
	b.shortcut(KEY_R)
	var origin:=Vector2(302,18)
	button(origin,true,MOUSE_BUTTON_RIGHT)
	motion(origin+Vector2(8,12),Vector2(8,12))
	b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not b.drag and not b.mouse_hold.captured,"focus loss ends camera input")
	ui.free()
	b.free()

func overlap():
	make("console")
	var hud:=HUD.new()
	hud.work=true
	var docking:=Control.new()
	docking.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(docking)
	var dock:=Dock.new()
	dock.attach(docking,b)
	for area in Bench.Lesson.HOT:
		if area=="parts": continue # Build 3 cases only, covered in teardown inputs.
		b.reset_pose()
		b.zoom=1.65
		b.pose()
		var id:="screw0" if area in ["order","guide"] else "screw1"
		if area=="rack": id="screw3"
		if area=="guide": id="screw2"
		var point:Vector2=b.camera.unproject_position(world(id))
		var desired:Vector2=Bench.Lesson.HOT[area].get_center()
		Bench.Viewpoint.pan(b,point-desired,Vector3.ZERO)
		hud.info=b.hud()
		check(area in hud.info.clear_zones,"occluding "+area+" moved away from screw")
		check(hud.over(desired)=="" and dock.at(desired)=="","no HUD intercept "+area)
		check(b.at(desired)==id,"active target under "+area)
		b.shortcut(KEY_R)
		hud.info=b.hud()
		check(area not in hud.info.clear_zones,"restore "+area+" after reset")
	hud.free()
	docking.free()
	b.free()

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	for kind in Catalog.MODEL: model(kind)
	modes()
	overlap()
	print("Navigation checks ",checks,", failures ",failures)
	quit(1 if failures else 0)
