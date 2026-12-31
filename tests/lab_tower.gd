extends SceneTree
## Isolated shelf prop check. Use --audio-driver Dummy --fixed-fps 30 for PNG.
const Tower=preload("res://lab/tower.gd")
func _initialize():
	start.call_deferred()

func start():
	var host:=Node3D.new()
	root.add_child(host)
	var compact:=Tower.display({"brand":"Alder","finish":"196553"})
	host.add_child(compact)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-32,28,0)
	light.light_energy=1.11
	host.add_child(light)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.60
	camera.near=.002
	host.add_child(camera)
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("153636")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("f7efe4")
	camera.environment.ambient_light_energy=.8
	camera.look_at_from_position(Vector3(.54,.51,.82),Vector3.UP*.17)
	for i in 4: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/playtest/lab-tower.png")
	var builder:=Tower.new()
	var design:={"parts":[3,2,3,2,3,2],"finish":0}
	var full:=builder.assemble(design,"Alder")
	compact.hide()
	host.add_child(full)
	full.scale=Vector3.ONE*.01
	for i in 3:
		builder.expose(1. if i==2 else 0.)
		builder.panel.visible=i==0
		camera.look_at_from_position(Vector3(.82,.51,.54),Vector3.UP*.17)
		builder.spin(.7*i)
		for f in 3: await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/playtest/lab-assembled%d.png"%i)
	print("Shelf model with ",compact.find_children("*","MeshInstance3D",true,false).size()," surfaces")
	host.queue_free()
	await process_frame
	quit()
