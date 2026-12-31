extends "res://bench/bench_test.gd"

func shot(name:String):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png("res://frames/"+name+".png")
	print("capture ",name," ",image.get_size())

func run():
	await process_frame
	b=B.new()
	root.add_child(b)
	var r=B.new_repair()
	b.start(r,B.new_layout(),true,true)
	await shot("table")
	key(KEY_Z)
	await shot("face")
	click("power")
	key(KEY_X)
	await shot("rear")
	key(KEY_1)
	for i in 4: click("screw"+str(i),Vector2.UP*38)
	key(KEY_2)
	click("rear")
	key(KEY_SPACE)
	await create_timer(.25).timeout
	await shot("board")
	key(KEY_T)
	await shot("overview")
	key(KEY_C)
	await shot("scope")
	key(KEY_3)
	move_item("plug","socket")
	key(KEY_2)
	click("lead")
	await shot("seated")
	key(KEY_3)
	click("plug")
	key(KEY_SPACE)
	key(KEY_X)
	click("battery")
	await shot("bare")
	for id in ["motor_l","motor_r","board"]:click(id)
	key(KEY_T)
	await create_timer(.24).timeout
	await shot("trays")
	quit()
