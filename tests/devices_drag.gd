extends "res://tests/hardware.gd"
## Real viewport events on the loose component and visible destination. Tech
## precision previews may move geometry, never the stored repair or supplies.
const Devices = preload("res://shop/new_devices.gd")
const Gestures = preload("res://bench/neighborhood/gestures.gd")
var count := 0
var gallery:Image

func fixture(kind:String,id:String) -> void:
	station = kind
	tech = true
	b = B.new()
	root.add_child(b)
	var r := Fit.fresh(kind)
	r.stage = "inside"
	r.turns = [0,0,0,0]
	for step in Devices.STEPS[kind]:
		if step[0]==id: break
		r.step += 1
	var before:int = r.step
	var supplies := Catalog.CAP.duplicate()
	b.start(r,B.new_layout(),true,false,supplies)
	b.changed.connect(commit)
	b.equip(Fit.current(r)[1])
	var end:String = Devices.DRAG[kind][id]
	check(Gestures.CONTACT.has(id),kind+" gesture data")
	for use_lens in [false,true]:
		if use_lens: key(KEY_C)
		var a := target(id)
		var z := target(end)
		var stored:Dictionary = r.duplicate(true)
		var stock:Dictionary = supplies.duplicate(true)
		button(a,true)
		motion(a.lerp(z,.55))
		check(r==stored and supplies==stock,kind+" holding does not commit")
		var pts:Dictionary = b.model.points
		check("bend" in pts or "grip" in pts,kind+" drag preview")
		if "grip" in pts:
			var current:Vector3 = pts.grip.position
			check(current.distance_to(pts.grip_pose.origin)>.154,kind+" moving contact")
		if "cord" in pts:
			check("bend" in pts and pts.cord.material_override==pts.bend,kind+" tether")
		if capture and use_lens:
			await process_frame
			await RenderingServer.frame_post_draw
			var lens := root.get_texture().get_image().get_region(Rect2i(344,64,592,592))
			lens.resize(312,312,Image.INTERPOLATE_LANCZOS)
			gallery.blit_rect(lens,Rect2i(0,0,312,312),Vector2i((count%5)*312,312*floori(count/5.)))
		if use_lens:
			motion(z)
			button(z,false)
			check(r.step==before+1 and Fit.valid(r),kind+" correct lens target accepted")
		else:
			button(a,false)
			check(r==stored and supplies==stock,kind+" wrong drop rolls back")
			check(not b.model.points.has("bend"),kind+" restored static cable")
			if b.model.points.has("grip"):
				var node:Node3D = b.model.points.grip
				check(node.transform.is_equal_approx(b.model.points.grip_pose),kind+" restored source")
		if fail: break
	count += 1
	root.remove_child(b)
	b.free()
	await process_frame

func run():
	await process_frame
	if capture:
		gallery = Image.create_empty(1560,936,false,Image.FORMAT_RGBA8)
		gallery.fill(Color("0d181b"))
	for kind in Devices.IDS:
		for id in Devices.DRAG[kind]:
			print("gesture ",kind," ",id)
			await fixture(kind,id)
			if fail: break
		if fail: break
	if capture: gallery.save_png("res://build/two/devices_drag.png")
	print("Drag checks ",passes,", gestures ",count,", failed ",fail)
	quit(1 if fail else 0)
