extends "res://tests/home3_view.gd"
## Offline matched camera exposures for the before/after renovation slider.
## These are captured in the actual game scene. No ingredient lights or models
## are substituted for the playable upgrade tiers.
func run():
	if not OS.has_feature("editor") or not "--plates" in OS.get_cmdline_user_args():
		quit(2)
		return
	var folder:="res://assets/plates/garage/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var photo:=SubViewport.new()
	photo.size=Vector2i(2048,1152)
	photo.msaa_3d=Viewport.MSAA_4X
	photo.own_world_3d=true
	root.add_child(photo)
	photo.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	room=Garage.new()
	photo.add_child(room)
	room.set_active(true)
	data.closed=false
	data.sleeve="lofi"
	data.automation=false
	data.machine_label="STANDBY"
	data.clock_minutes=904
	room.sync(data)
	await frames(7)
	var camera:=Camera3D.new()
	room.add_child(camera)
	camera.fov=57.3
	camera.near=.042
	camera.far=96.
	camera.look_at_from_position(Vector3(-1.59,1.59,1.59),Vector3(-1.72,1.463,4.19))
	camera.current=true
	for i in 4:
		s.tier=i
		room.sync(data)
		room._process(1.25)
		await frames(4)
		await RenderingServer.frame_post_draw
		var image:=photo.get_texture().get_image()
		check(image.get_size()==photo.size and image.save_png(folder+str(i)+".png")==OK,"tier "+str(i))
		print("Tier ",i," at ",image.get_size())
	photo.queue_free()
	await frames(3)
	quit(int(errors>0))
