extends "res://tests/build3.gd"
## Native offscreen image, isolated profile. No shell, photo or save under the
## player's real campaign. Requires a rendering driver.
func control(id:String):
	if errors:return
	var screen=game.photos.screen
	await frames(3)
	expect(screen.areas.has(id),"photo controls "+id)
	if not errors:await click(screen.areas[id].get_center())

func take():
	if errors:return
	var p=game.photos
	var start:int=p.images.size()
	await control("take")
	for i in 90:
		if not p.saving:break
		await process_frame
	expect(not p.saving and p.images.size()==start+1,"one new picture")
	if errors:return
	var tex:Texture2D=p._read(p.images[0])
	expect(tex!=null and tex.get_size()==Vector2(2560,1440),"full resolution")
	if errors:return
	var frame:=tex.get_image()
	var lo:=1.
	var hi:=0.
	for row in 25:
		for col in 40:
			var c:=frame.get_pixel(20+60*col,12+55*row)
			lo=minf(lo,c.get_luminance())
			hi=maxf(hi,c.get_luminance())
	expect(hi-lo>.45,"rendered game image")
	print("Photo ",p.images[0]," range ",lo,"…",hi)

func run():
	tech=true
	folder="res://build/three/camera/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(6)
	var room=game.garage
	var p=game.photos
	expect(game.shop.save_path==SAVE and p.folder.begins_with(folder) and p.original,"private fixture")
	if errors:return
	game.start(true)
	room.skip_morning()
	await frames(3)
	await interact("door")
	await frames(9)
	room._process(2.5)
	room.body.position=Vector3(-3.67,.002,-.328)
	room.body.rotation.y=PI*.5
	room.camera.rotation.x=-.019
	await frames()
	var at:Transform3D=room.camera.global_transform
	await key(KEY_F8)
	expect(game.mode=="photo" and p.view.current,"garage camera")
	if errors:return
	var frozen:Dictionary=game.d.duplicate(true)
	# Build 4 records one career flag on the first successful garage shot.
	# Construct the empty ledger on the copy only, then compare the entire save.
	var ledger:Dictionary=preload("res://shop/merits.gd")._book(frozen)
	ledger.flags.photo=true
	var actual:float=p._clock.x
	await control("grid")
	await control("time")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	expect(room.daylight.minute==1071. and p.tint==4,"lighting preview")
	await snap("01_camera")
	await key(KEY_H)
	expect(p.screen.clean,"hide guide")
	await key(KEY_ESCAPE)
	expect(not p.screen.clean and game.mode=="photo","show guide")
	var pt:=Vector2(955,312)
	await click(pt,pt+Vector2(-91,90))
	mouse(pt,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(pt,false,MOUSE_BUTTON_WHEEL_UP)
	expect(not p.view.global_transform.is_equal_approx(at) and p.view.fov<room.camera.fov,"focus and zoom")
	await key(KEY_R)
	expect(p.view.global_transform.is_equal_approx(at),"reset view")
	await take()
	if errors:return
	await control("roll")
	expect(is_instance_valid(p.archive) and p.shot.ends_with("Garage.png"),"read photo")
	var first:String=p.shot
	await control("frame")
	expect(p.pinned==first and room.fit.landscape.material_override.albedo_texture==p.wall,"print in room")
	await snap("02_album")
	await control("hide")
	await snap("03_full")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.d==frozen,"camera leaves lease and hours alone")
	await key(KEY_F8)
	if errors:return
	expect(game.mode=="walk" and room.camera.current and at.is_equal_approx(room.camera.global_transform),"camera returned")
	expect(absf(room.daylight.minute-actual)<.2,"natural light restored")
	room.body.position=Vector3(3.13,.002,-1.62)
	room.body.rotation.y=-PI*.5
	room.camera.rotation.x=.154
	await snap("04_framed")
	await key(KEY_ESCAPE)
	await snap("05_pause")
	await button("Photo mode")
	await control("roll")
	await control("frame")
	expect(p.pinned=="" and p.original==room.fit.landscape.material_override,"restore artwork")
	await key(KEY_F8)
	expect(game.mode=="pause","pause restored")
	await button("Back to the garage")
	await skip(61.)
	game.shop.accept_all()
	expect(game.shop.take(1)=="","select job")
	game.sync_world()
	game.open_bench()
	await frames(3)
	if game.mode=="lesson":await button("Open Tests")
	if game.bench.dock_open:await key(KEY_G)
	await frames(19)
	await key(KEY_X)
	await frames(18)
	at=game.bench.camera.global_transform
	var state:Dictionary=game.bench.r.duplicate(true)
	await key(KEY_F8)
	expect(game.mode=="photo" and p.bench,"bench camera")
	if errors:return
	await click(pt,pt+Vector2(54,-77))
	motion(pt)
	mouse(pt,true,MOUSE_BUTTON_RIGHT)
	motion(pt+Vector2(-43,67),MOUSE_BUTTON_MASK_RIGHT)
	mouse(active_cursor,false,MOUSE_BUTTON_RIGHT)
	expect(p._shift.length()>0. and not p.view.global_transform.is_equal_approx(at),"bench camera moves")
	await snap("06_bench")
	await take()
	if errors:return
	await control("roll")
	expect(p.shot.ends_with("Bench.png"),"second photo")
	await control("next")
	expect(p.shot==first,"older photo accessible")
	await control("prev")
	expect(p.shot!=first,"new photo accessible")
	await control("back")
	await control("exit")
	expect(game.mode=="bench" and game.bench.r==state and game.bench.camera.current,"restored live work")
	expect(at.is_equal_approx(game.bench.camera.global_transform),"original bench angle")
	await key(KEY_G)
	expect(game.bench.dock_open,"tester works after photography")
	await key(KEY_F8)
	expect(game.mode=="bench","never interrupt tester")
	await key(KEY_G)
	await leave_bench()
	if errors:return
	await finish()
