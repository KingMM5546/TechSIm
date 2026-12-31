extends RefCounted

const Devices = preload("res://shop/new_devices.gd")
const Assembly = preload("res://bench/neighborhood/assembly.gd")
const Gestures = preload("res://bench/neighborhood/gestures.gd")
const Interventions = preload("res://bench/neighborhood/interventions.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")

static func build(hw,parent:Node3D,state:Dictionary,_selected:int) -> void:
	var kind:String = state.kind
	var h:float = Devices.HEIGHT[kind]
	var e:Vector2 = Devices.EXTENT[kind]
	Assembly.body(hw.pad,kind)
	if state.stage == "inside":
		_park(hw,parent,kind,e)
		Interventions.new().show(hw,state)
		hw.hit(hw.pad,"inside",Vector3(0.,Shell.deck(kind)-.18,0.),Vector3(e.x*1.8,.4,e.y*1.78))
	else:
		if hw.has_meta("previous_service"): hw.remove_meta("previous_service")
		if hw.has_meta("preview"): hw.remove_meta("preview")
		var lid := Assembly.cover(hw.pad,kind)
		lid.position.y = h
		hw.models.cover = lid
		var col:String = "6affd3" if state.tested else "ffc16b"
		if state.stage=="isolate" or state.tested:
			var side := -.32 if kind=="mouse" else e.x*.38
			var center:float = (h-Shell.lid_depth(kind)+Shell.CASE[kind][4])*.5
			hw.pulse = hw.disk(hw.pad,Vector3(side,center,e.y+.037),.128,.076,col)
			hw.pulse.rotation.x = PI*.5
		hw.hit(hw.pad,"rear",Vector3(0.,h-.15,0.),Vector3(e.x*1.89,.336,e.y*1.88))

static func _park(hw,parent:Node3D,kind:String,e:Vector2) -> void:
	var angle := 1.27
	var half_w := e.x*cos(angle)+.98
	var cradle:Node3D = hw.group(parent,Vector3(-e.x-half_w-1.05,.193,.679))
	preload("res://bench/desk_fittings.gd").new().carrier(cradle,kind,half_w,2.*e.y+.89,false)
	var support:Node3D = hw.group(cradle,Vector3(0.,.37+e.x*sin(angle),0.))
	support.rotation.z = -angle
	Assembly.cover(support,kind)
	hw.models.rear = support
	hw.hit(support,"cover",Vector3(0.,-.11,0.),Vector3(1.987*e.x,.938,1.955*e.y))

static func update(hw,_dt:float,testing:String,reduced:bool) -> void:
	if not is_instance_valid(hw.pulse): return
	var lamp:MeshInstance3D = hw.pulse
	if reduced or testing.is_empty():
		lamp.scale.x = 1.
		lamp.scale.z = 1.
		return
	var gain := .91+.26*sin(hw.elapsed*7.6)
	lamp.scale.x = gain
	lamp.scale.z = gain

static func respond(hw,id:String,powered:bool) -> bool:
	if hw.r.stage!="inside" or id=="rear": return false
	if id=="wind" and hw.points.has("spin"):
		var wheel:Node3D = hw.points.spin
		var spin := wheel.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		spin.tween_property(wheel,"rotation:y",0.,.61).from(-TAU)
		return true
	var moves:Array = hw.points.get("motions",[])
	if moves.is_empty(): return false
	for move:Array in moves:
		var piece:Node3D = move[0]
		var start:Transform3D = move[1]
		var target := piece.transform
		var tween := piece.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var duration := .22 if powered else .262
		if (id.begins_with("bolt") or id.begins_with("seat")) and piece == hw.models.get(id):
			var twist := -TAU if id.begins_with("bolt") else TAU
			tween.tween_property(piece,"rotation:y",piece.rotation.y,duration).from(piece.rotation.y+twist)
			tween.parallel().tween_property(piece,"position:y",target.origin.y,duration).from(start.origin.y)
		else:
			tween.tween_property(piece,"transform",target,duration).from(start)
	return true

static func drag(hw,origin:Vector3,direction:Vector3) -> void:
	Gestures.move(hw,origin,direction)
