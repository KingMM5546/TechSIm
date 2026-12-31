extends SceneTree
## Exercise three scene changes including release of sky, task and audio resources.
func _initialize():
	check.call_deferred()

func frames(n:int):
	for _i in n: await process_frame

func check():
	var opts:=OS.get_cmdline_user_args()
	if "--fixture" not in opts: quit(1);return
	if "--app" in opts:
		var game=load("res://main.tscn").instantiate()
		root.add_child(game)
		await frames(5)
		game.cues.play("ticket")
		await frames(3)
		game.quit_game()
		return
	for _i in 3:
		var b=load("res://bench/bench.gd").new()
		root.add_child(b)
		b.start(b.new_repair(),b.new_layout(),false,false)
		if "--no-sky" in opts:
			b.camera.environment=null
		if "--no-shadow" in opts:
			b.key_light.shadow_enabled=false
		await frames(6)
		b.queue_free()
		await frames(5)
		print("vram ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	await frames(16)
	quit()
