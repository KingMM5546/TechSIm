extends SceneTree
const Boot=preload("res://service/load_queue.gd")
func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():
		quit(2)
		return
	begin.call_deferred()

func begin():
	var split:=not "--old" in OS.get_cmdline_user_args()
	var boot=Boot.new(split)
	for opt in OS.get_cmdline_user_args():
		if not opt.begins_with("--warm="):continue
		var targets:=opt.substr(7).split(",",false)
		boot.list.resize(boot.ITEMS.size())
		for item in targets:boot.list.append("res://"+item+".gd")
		boot.list.append(Boot.SCENE)
		boot.reweigh()
	var since:=Time.get_ticks_msec()
	var worst:=0
	var last:=0.
	for i in 60000:
		await process_frame
		var t:=Time.get_ticks_msec()
		boot.pump()
		worst=maxi(worst,Time.get_ticks_msec()-t)
		if boot.error or boot.amount()<last or t-since>120000:
			print("FAIL queue ",boot.error)
			quit(1)
			return
		last=boot.amount()
		if boot.scene:break
		if DisplayServer.get_name()=="headless":OS.delay_msec(3)
	if last!=1. or not boot.scene:
		printerr("FAIL final stage ",last)
		quit(1)
		return
	print("class-load ",boot.durations)
	print("LOAD split=",split," wall-ms=",Time.get_ticks_msec()-since," worst-pump-ms=",worst)
	var stage:=Time.get_ticks_msec()
	var game=boot.scene.instantiate()
	var building:=Time.get_ticks_msec()
	root.add_child(game)
	var end:=Time.get_ticks_msec()
	boot=null
	for j in 8:await process_frame
	print("TICKS init ",building-stage," ready ",end-building," total ",Time.get_ticks_msec()-since)
	if game.mode!="title" or not game.fixture:
		quit(3)
		return
	print("PASS loaded interactive game")
	game.cues.shutdown()
	game.queue_free()
	for j in 5:await process_frame
	quit()
