extends "res://tests/instruments.gd"
## Pre-integration projection and cleanup harness. Uses the real bench and
## camera, with an empty measuring head for comparing model silhouettes.
const Deck=preload("res://bench/live/deck.gd")

class Head:
	func setup(d):
		d.m.controls.center=Rect2(20,40,80,70)
		d.area("center",Vector3.ZERO,Vector2(2.,2.))
		var tilted:=Node3D.new()
		d.face.add_child(tilted)
		tilted.position=Vector3(2.,1.,-3.)
		tilted.rotation_degrees=Vector3(-17.,24.,0.)
		d.m.controls.skew=Rect2(130,70,80,60)
		d.area("skew",Vector3.ZERO,Vector2(1.5,1.),0,tilted)
		if d.kind=="keyboard":
			var parts=d.group_face(func(p:Vector3):return "middle" if absf(p.x)<1.1 else "")
			assert(parts.has("middle"))
	func update(_dt):pass

func run():
	path="res://build/four/live/"
	for kind in Catalog.MODEL:
		if "--spot" in OS.get_cmdline_user_args() and not kind in ["pad","keyboard","tv","mouse","camera","pc","laptop","gpu"]:continue
		await setup(kind)
		await Route.press(self,"connect")
		await key(KEY_G)
		await frames(7)
		dock.instruments.meter.start("response",Diagnosis.reading(b.r,"response"))
		var original:Transform3D=b.camera.transform
		var width:float=b.camera.size
		dock.hide()
		dock.set_process(false)
		ui.paper.hide()
		var deck=Deck.new()
		deck.begin(b,dock.instruments.meter,Head.new())
		for i in 3:
			for id in ["center","skew"]:
				var exact:Vector2=b.camera.unproject_position(deck.areas[id][0].global_position)
				var actual:Vector2=deck.targets(Vector2.ZERO)[id].get_center()
				expect(exact.distance_to(actual)<.005,"projection %s %s"%[exact,actual])
				expect(deck.at(actual)==id,"hit "+id)
				expect(deck.project(id,exact).distance_to(deck.m.controls[id].get_center())<.02,"local "+id)
			if i==0 and capture:
				await frames(2)
				await RenderingServer.frame_post_draw
				expect(root.get_texture().get_image().save_png(path+"mount_"+kind+".png")==OK,"capture")
			deck.zoom_at(Vector2(756.,207.),-1)
			deck.drag(Vector2(220.,170.),true)
			deck.move_camera(Vector2(130.,180.))
			deck.drag(Vector2.ZERO,false)
		deck.clear()
		await frames()
		expect(b.camera.transform.is_equal_approx(original) and is_equal_approx(width,b.camera.size),"restored camera")
		expect(b.device.visible and not b.has_node("LiveTest"),"restored source")
		print(kind," mounted and released")
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS projection ",count," errors ",errors)
	quit()
