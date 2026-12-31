extends RefCounted
## Public props and workbench projections are made from the same baked parts.
const Devices = preload("res://shop/new_devices.gd")
const Face = preload("res://bench/neighborhood/faces.gd")
const StreetProp = preload("res://bench/neighborhood/street_prop.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")

static func body(parent:Node3D,kind:String,detail:=true) -> void:
	var shell := Shell.new()
	shell.part(parent,kind+"_body",shell.draw_body.bind(kind),detail)
	var face := Face.new()
	var controls := face.part(parent,kind+"_face",face.draw_face.bind(kind),detail)
	controls.position.y = Shell.CASE[kind][4]
	controls.rotation.x = PI

static func cover(parent:Node3D,kind:String,detail:=true) -> MeshInstance3D:
	var shell := Shell.new()
	return shell.part(parent,kind+"_lid",shell.draw_lid.bind(kind),detail)

static func display_model(kind:String,low_detail:=false) -> Node3D:
	var model := Node3D.new()
	model.name = Devices.MODEL[kind]
	if low_detail:
		var stand_in := StreetProp.new()
		stand_in.low_detail = true
		var mesh := stand_in.part(model,kind+"_street",stand_in.draw.bind(kind),false)
		mesh.position.y = -mesh.get_aabb().position.y
		return model
	var assembly := Node3D.new()
	model.add_child(assembly)
	body(assembly,kind,false)
	var lid := cover(assembly,kind,false)
	lid.position.y = Devices.HEIGHT[kind]
	var shell := Shell.new()
	shell.part(lid,kind+"_shipped",shell.draw_shipped.bind(kind),false)
	assembly.rotation.x = PI
	assembly.position.y = lid.position.y + maxf(.079,lid.get_aabb().end.y)
	return model
