## Verifies clearances for live prop meshes, all five physical ticket slots and
## the projected hand view at the game's 1280×720 reference resolution.
extends SceneTree
const Garage = preload("garage.gd")
const OWNERS := ["Maya","Eli","Jo","Sam","Nina"]

var garage := Garage.new()
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("FAIL ", reason)
		failed = true


func vertices(item: Node3D, relative_to: Node3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for instance: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
		var xform := relative_to.global_transform.affine_inverse() * instance.global_transform
		for i in instance.mesh.get_surface_count():
			var points: PackedVector3Array = instance.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			result.append_array(xform * points)
	check(not result.is_empty(),"empty mesh " + str(item.name))
	return result


func bounds(item: Node3D, local: Node3D) -> AABB:
	var points := vertices(item,local)
	var box := AABB(points[0],Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _run() -> void:
	garage.set_motion(false)
	root.add_child(garage)
	check(not garage._ambience.visible and not garage.is_processing(),"motion preference before ready")
	garage.set_active(true)
	for name in ["mat","lamp","meter","loupe","iron","solder","supplies","scope"]:
		var item: Node3D = garage.get_node(name)
		var envelope := bounds(item,garage)
		check(envelope.position.z > -4.408 and envelope.end.z < -3.392,"counter depth "+name)
		check(envelope.position.x > -.935 and envelope.end.x < 2.215,"counter width "+name)
		check(envelope.position.y >= .916 and envelope.position.y < .929,"worktop contact "+name)
	var data := {"tickets":{},"bays":["","","","",""],"carried":0,"tray_ids":[]}
	for i in 5:
		data.tickets[OWNERS[i]] = i+1
		data.tray_ids.append(i+1)
	garage.sync(data)
	var tray: Node3D = garage.tray_anchor
	var occupied: Array[AABB] = []
	check(tray.get_child_count() == 5, "full intake")
	for device: Node3D in tray.get_children():
		var box := bounds(device,tray)
		print(device.name," tray ",box)
		check(absf(box.position.y) < .002,"tray floor "+str(device.name))
		check(box.position.x > -.349 and box.end.x < .349 and box.position.z > -.354 and box.end.z < .354,"trolley rail "+str(device.name))
		for other in occupied:
			check(not other.grow(.002).intersects(box),"trolley clearance "+str(device.name))
		occupied.append(box)
	data.tray_ids.clear()
	for i in 5:
		data.bays[i] = "#%03d %s"%[i+1, "READY" if i==4 else OWNERS[i]]
	garage.sync(data)
	for i in 5:
		var part: Node3D = garage._bays[i].part
		var box := bounds(part,part)
		print(OWNERS[i]," shelf ",box)
		check(absf(box.position.y + .0005) < .001,"shelf floor "+OWNERS[i])
		check(box.position.x > -.316 and box.end.x < .316 and box.position.z > -.244 and box.end.z < .260 and box.end.y < .357,"bay rails "+OWNERS[i])
		check(garage._bays[i].label.text == data.bays[i],"label "+OWNERS[i])
	for i in 5:
		data.carried = i+1
		data.bays[i] = ""
		garage.sync(data)
		check(not garage._staging.is_processing(),"carried bob disabled")
		var camera: Camera3D = garage.camera
		var points := vertices(garage.carried_anchor,camera)
		var focal := 360./tan(deg_to_rad(camera.fov)*.5)
		var visible := Rect2()
		var first := true
		for p in points:
			if p.z >= -camera.near or p.length() > .275:
				check(false,"outside viewmodel shell "+OWNERS[i])
				break
			var pixel := Vector2(640.,360.)+Vector2(p.x,-p.y)*focal/-p.z
			if first:
				visible = Rect2(pixel,Vector2.ZERO)
				first = false
			else:
				visible = visible.expand(pixel)
		print(OWNERS[i]," carried ",visible," bottom y ",visible.end.y)
		# Keep 16 px clear for the full ±2.1 mm gait and ±1° wrist rotation.
		check(visible.position.x > 676 and visible.position.y > 366 and visible.end.x < 1262 and visible.end.y < 624,"clear of HUD "+OWNERS[i])
	garage.set_motion(true)
	check(garage._ambience.visible and garage._staging.is_processing() and garage.is_processing(),"restore ambient movement")
	garage._staging._process(.23)
	garage._process(.23)
	garage.set_motion(false)
	check(garage.carried_anchor.rotation.is_zero_approx() and is_equal_approx(garage._dog.scale.y,1.065),"static pose")
	data.carried = 0
	garage.sync(data)
	check(garage._staging._devices.is_empty(),"release all")
	print("FAIL" if failed else "PASS five incoming, shelf and first-person clearances, motion settings")
	quit(1 if failed else 0)
