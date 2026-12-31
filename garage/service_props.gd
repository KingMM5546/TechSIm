## Project the same device identity at intake, while carried, and in the bay.
## The four original props use metres. New bench models are in centimetres.
extends RefCounted

const Devices = preload("res://shop/new_devices.gd")
const Assembly = preload("res://bench/neighborhood/assembly.gd")
const LEGACY := {"Maya":"gamepad","Eli":"gamepad","Jo":"console","Sam":"pc","Nina":"tv"}
const OLD := {
	"gamepad":Vector3(.172,.054,.117), "console":Vector3(.309,.089,.238),
	"pc":Vector3(.245,.333,.315), "tv":Vector3(.562,.319,.154)
}


static func key(who: String, request: String) -> String:
	if request=="pad": return "gamepad"
	if OLD.has(request) or Devices.IDS.has(request): return request
	return LEGACY.get(who,"gamepad")


static func dimensions(kind: String) -> Vector3:
	if OLD.has(kind): return OLD[kind]
	var extent: Vector2 = Devices.EXTENT[kind]
	return Vector3(extent.x*2.,Devices.HEIGHT[kind],extent.y*2.)*.01


static func create(kind: String, in_queue := false) -> Node3D:
	if OLD.has(kind):
		return (load("res://assets/props/"+kind+".glb") as PackedScene).instantiate() as Node3D
	var model := Node3D.new()
	var item := Assembly.display_model(kind,in_queue)
	item.scale = Vector3.ONE*.01
	model.add_child(item)
	return model
