extends RefCounted
## Live preview for the Tech drag. The service state remains untouched. Every
## animated endpoint lives under the current board only, including tethers.
const Devices = preload("res://shop/new_devices.gd")
const TETHER = preload("res://bench/neighborhood/tether.gdshader")

# Moving rigid part, flexible part, rigid tail radius, fixed point distance.
const CONTACT := {
	"pin":["eyelet","wire",.89,3.17], "axle":["wheel","",0.,0.],
	"coax_a":["stud0","wire0",.49,2.36], "coax_b":["stud1","wire1",.49,2.36],
	"belt":["","belt",.91,3.79], "sensor":["tab","flex",.96,3.28],
	"bar":["","wire",.31,2.96], "woofer":["plug","pair",.53,3.10],
	"pad_edge":["pad","",0.,0.], "digitizer":["tab","cable",.88,3.374],
	"return_leg":["","spring",.18,.79], "flex_in":["tab","ribbon",.72,2.624],
	"bus":["bus","",0.,0.], "bank":["memory","",0.,0.],
	"fan_plug":["plug","wire",.46,3.284]
}

static func prepare(hw,key:String,node:MeshInstance3D,active:String) -> void:
	if active not in CONTACT: return
	var spec:Array = CONTACT[active]
	if key==spec[0]:
		hw.points["grip"] = node
		hw.points["grip_pose"] = node.transform
	elif key==spec[1]:
		hw.points["cord"] = node
		hw.points["span"] = spec

static func _target(hw,id:String,local:Transform3D) -> Variant:
	for hit in hw.targets:
		if hit[1]==id:
			return local*hit[0].to_global(hit[2].get_center())
	return null

static func move(hw,origin:Vector3,direction:Vector3) -> void:
	var pts:Dictionary = hw.points
	if not pts.has("grip") and not pts.has("cord"): return
	var id:String = Devices.STEPS[hw.kind][hw.r.step][0]
	var source:MeshInstance3D = pts.get("grip",pts.get("cord"))
	var frame := source.get_parent_node_3d().global_transform.affine_inverse()
	var from:Vector3 = _target(hw,id,frame)
	var to:Vector3 = _target(hw,Devices.DRAG[hw.kind][id],frame)
	var ray := frame * origin
	var aim := frame.basis * direction
	if absf(aim.y)<.0001: return
	var slide := ray + aim*((from.y-ray.y)/aim.y)-from
	var dest := to-from
	dest.y = 0.
	var reach := dest.length()
	var diff := slide-dest
	if diff.length()<.64: slide = dest
	else:
		# A rigid cable or rail permits some overshoot, without carrying a
		# component across the whole table or into another customer's tray.
		var along := slide.dot(dest)/maxf(.001,reach*reach)
		var sideways := slide-dest*along
		slide = dest*clampf(along,-.24,1.17)+sideways.limit_length(1.18)
	var delta := slide
	delta.y = .18 + .196*sin(clampf(slide.length()/maxf(.1,reach),0.,1.)*PI)
	if pts.has("grip"):
		var part:MeshInstance3D = pts.grip
		var pose:Transform3D = pts.grip_pose
		part.position = pose.origin+delta
		if not hw.has_meta("preview"):
			hw.set_meta("preview",{"step":hw.r.step,"poses":{}})
		var preview:Dictionary = hw.get_meta("preview")
		preview.step = hw.r.step
		preview.poses[CONTACT[id][0]] = part.transform
	if pts.has("cord"):
		var cable:MeshInstance3D = pts.cord
		if not pts.has("bend"):
			var mat := ShaderMaterial.new()
			mat.shader = TETHER
			mat.set_shader_parameter("grab",cable.transform.affine_inverse()*from)
			mat.set_shader_parameter("width",pts.span[2])
			mat.set_shader_parameter("reach",pts.span[3])
			mat.set_shader_parameter("sheen",.62 if id in ["return_leg","bar"] else .05)
			cable.material_override = mat
			cable.extra_cull_margin = reach+.8
			pts.bend = mat
		pts.bend.set_shader_parameter("travel",cable.basis.inverse()*delta)
