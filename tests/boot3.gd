extends SceneTree
## Demand the same configured entry and transition as the release.
var last:=""
var directory:="res://build/three/"
var count:=0
var started:int
var captured:=false
var capture:=false
func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	begin.call_deferred()

func begin():
	capture=OS.get_cmdline_user_args().has("--capture")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	started=Time.get_ticks_msec()
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		printerr("FAIL opening")
		quit(1)
		return
	for i in 24000:
		await process_frame
		# A fixed-step headless process would consume 24000 empty frames in a fraction of a second.
		if DisplayServer.get_name()=="headless":OS.delay_msec(10)
		if Time.get_ticks_msec()-started>=180000:break
		if not current_scene:continue
		if current_scene.name!=last:
			last=current_scene.name
			print("Boot ",last," at ",Time.get_ticks_msec()-started," ms")
			if capture:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(directory+"boot_"+last+".png")
		if last=="TechSim":
			for n in 8:await process_frame
			if current_scene.mode=="title" and current_scene.fixture:
				print("PASS real menu ready in ",Time.get_ticks_msec()-started," ms")
				current_scene.finish_quit()
				return
	printerr("FAIL failed to reach title ",last)
	quit(1)
