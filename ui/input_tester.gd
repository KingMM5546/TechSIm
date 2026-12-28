extends Control
## In-game telemetry for the fictional ARC R1. Commit only completed gestures.
## Direction masks use positive X, positive Y, negative X, negative Y in pad space.
const AXES = ["left","right"]
const BANKS = ["left","right","dpad","buttons"]
const LABELS = ["Left stick","Right stick","D-pad","Face keys"]
const DIRECTIONS = ["R","D","L","U"]
const KEYS = ["B","A","X","Y"]
const THROW = .62
const FULL = .88
var bench
var ui
var pressed := ""
var target:Node3D
var initial:Vector3
var start := Vector2.ZERO
var sample := Vector2.ZERO
var seen := 0
var last := "left"

func attach(hud,work):
	ui = hud
	bench = work
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(22,164)
	size = Vector2(222,350)
	ui.add_child(self)

func enabled()->bool:
	return is_instance_valid(bench) and bench.tech and bench.r.tested and not bench.rear and bench.view in ["device","table"] and bench.tool=="hand"

func _process(_dt):
	if not enabled() and pressed:
		cancel()
	visible = enabled() and bench.view=="device" and bench.zoom<=1.25
	if visible:
		queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()

func cancel():
	if pressed in AXES and is_instance_valid(target):
		target.position = initial
	pressed = ""
	sample = Vector2.ZERO
	seen = 0

func mask(id:String)->int:
	if id in bench.r.checks: return 15
	return bench.r.get("samples",{}).get(id,0)

func first_pending()->String:
	for id in BANKS:
		if mask(id)!=15: return id
	return ""

func guide()->String:
	if not enabled():
		return ""
	var id := pressed if pressed else first_pending()
	if id.is_empty(): return ""
	var label:String = LABELS[BANKS.find(id)]
	if bench.view=="table":
		return "Press Z for input diagnostics. Check both sticks, all directions, each face key and the light."
	if id in AXES:
		return label+"   /   Drag to full travel in all four directions, then release to center."
	if id=="buttons": return "Press each face button on the controller.   A   B   X   Y"
	return "Click each arm of the D-pad. Test all four directions."

func local_point(pos:Vector2,center:Vector3)->Vector2:
	var camera:Camera3D = bench.camera
	var origin:Vector3 = camera.project_ray_origin(pos)
	var normal:Vector3 = target.global_basis.y
	var hit = Plane(normal,center).intersects_ray(origin,camera.project_ray_normal(pos))
	if hit == null: return Vector2.ZERO
	var delta:Vector3 = target.global_basis.inverse()*(hit-center)
	return Vector2(delta.x,delta.z)

func sector(vec:Vector2)->int:
	return posmod(roundi(vec.angle()/(PI*.5)),4)

func deflect(pos:Vector2):
	var pivot:Vector3 = target.get_parent().to_global(initial)+target.global_basis.y*1.05
	sample = ((local_point(pos,pivot)-local_point(start,pivot))/THROW).limit_length()
	target.position = initial+Vector3(sample.x,0,sample.y)*THROW
	if absf(sample.x)>=FULL or absf(sample.y)>=FULL:
		seen |= 1<<sector(sample)

func _input(e):
	if pressed and e is InputEventKey and e.pressed:
		if e.keycode == KEY_ESCAPE: cancel()
		get_viewport().set_input_as_handled()
		return
	if not enabled() or bench.drag: return
	if pressed and e is InputEventMouseMotion:
		if pressed in AXES: deflect(e.position)
		get_viewport().set_input_as_handled()
		return
	if e is not InputEventMouseButton: return
	if e.button_index!=MOUSE_BUTTON_LEFT:
		if pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT: cancel()
			get_viewport().set_input_as_handled()
		return
	if e.pressed:
		var id:String = bench.at(e.position)
		if id not in BANKS or id in bench.r.checks: return
		for entry in bench.model.targets:
			if entry[1]==id:
				target = entry[0]
				break
		if not is_instance_valid(target): return
		pressed = id
		last = id
		initial = target.position
		start = e.position
		seen = mask(id)
	elif pressed:
		var id := pressed
		if id in AXES:
			deflect(e.position)
		elif bench.at(e.position)==id and start.distance_to(e.position)<12:
			var center := target.global_position+target.global_basis.y*.43
			var pos := local_point(e.position,center)
			if pos.length()>.4:
				seen |= 1<<sector(pos)
		var measured := seen
		cancel()
		if measured==15:
			bench.act(id,"",0)
		elif measured!=mask(id):
			if not bench.r.has("samples"): bench.r.samples = {}
			bench.r.samples[id] = measured
			bench.changed.emit()
		else:
			bench.feedback.emit("Move the stick farther from center." if id in AXES else "Press an untested direction or button.",false)
	else:
		return
	get_viewport().set_input_as_handled()

func _draw():
	var bg = ui.style(ui.DEEP,10)
	draw_style_box(bg,Rect2(0,0,222,350))
	write(16,27,"ARC  /  INPUT TEST",ui.HONEY,17)
	var center := Vector2(111,112)
	draw_circle(center,57,Color("214948"))
	draw_arc(center,57,0,TAU,64,ui.MINT,1.5,true)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(center-56*axis,center+56*axis,ui.SUB,1.5,true)
	draw_circle(center+sample*55,6,ui.HONEY)
	write(25,193,"X %+4d%%   Y %+4d%%" % [roundi(sample.x*100),roundi(-sample.y*100)],ui.CREAM,16)
	for i in BANKS.size():
		var id:String = BANKS[i]
		var bits := seen if pressed==id else mask(id)
		var labels := KEYS if id=="buttons" else DIRECTIONS
		var y := 222+i*26
		write(14,y,LABELS[i],ui.CREAM if first_pending()!=id else ui.HONEY,15)
		for j in 4:
			var done := (bits & (1<<j))!=0
			draw_rect(Rect2(119+j*22,y-15,19,20),ui.MINT if done else Color("395653"))
			write(124+j*22,y,labels[j],ui.INK if done else ui.CREAM,15)
	write(14,333,"Lamp    "+("PASS" if "led" in bench.r.checks else "Awaiting check"),ui.MINT,15)

func write(x,y,copy,color,px):
	draw_string(ui.mono,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
