extends SceneTree
## Rebuild the two inventory sheets using only this game's own meshes,
## orientation and studio lighting. Editor and private test profile only.
const Furniture=preload("res://bench/furniture.gd")
const CELL:=Vector2i(352,168)
const MODELS:=["driver","pick","tweezers","meter","swab","paste","ribbon","tape"]
var rack:SubViewport
var photo_light:Environment

func _initialize():
	if not OS.has_feature("editor") or DisplayServer.get_name()=="headless" or not "--fixture" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	var folder:="res://build/four/tool_art/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for powered in [false,true]:
		_setup_rack(powered)
		for t in 3:await process_frame
		rack.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var tex:=rack.get_texture().get_image()
		if tex==null or tex.get_size()!=CELL*Vector2i(4,2):
			quit(3)
			return
		for i in MODELS.size():
			var tile:=Vector2i(i%4,floori(i/4.))*CELL
			var a:=tex.get_region(Rect2i(tile,CELL)).get_used_rect()
			if not (a.size.x>74 and a.size.y>24 and a.position.x>0 and a.position.y>0 and a.end.x<CELL.x and a.end.y<CELL.y):
				printerr("FAIL ",MODELS[i]," ",a)
				quit(4)
				return
		var name0:="tools_"+("electric" if powered else "manual")+".png"
		if tex.save_png(folder+name0)!=OK:
			quit(5)
			return
		print("Tool art ",name0)
		rack.queue_free()
		await process_frame
	print("PASS 16 offscreen model renders")
	quit()

func _setup_rack(powered:bool):
	# Render the eight parts at better than two device pixels per UI pixel.
	rack=SubViewport.new()
	rack.name="ToolPortraits"
	rack.size=CELL*Vector2i(4,2)
	rack.render_target_update_mode=SubViewport.UPDATE_ONCE
	rack.own_world_3d=true
	rack.transparent_bg=true
	rack.msaa_3d=Viewport.MSAA_4X
	rack.gui_disable_input=true
	root.add_child(rack)
	var camera:=Camera3D.new()
	rack.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position=Vector3(0.,0.,660.)
	camera.size=float(rack.size.y)
	camera.far=1200.
	if not photo_light:
		photo_light=Environment.new()
		var sky:=Sky.new()
		var room:=PanoramaSkyMaterial.new()
		room.panorama=preload("res://assets/maps/studio_small_08_1k.hdr")
		sky.sky_material=room
		photo_light.sky=sky
		photo_light.sky_rotation.y=.5
		photo_light.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		photo_light.ambient_light_energy=.72
		photo_light.ambient_light_color=Color("e2eff0")
		photo_light.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	camera.environment=photo_light
	_light(Vector3(-39.,-36.,0.),Color("ffecd6"),.86)
	_light(Vector3(-9.,53.,0.),Color("d8ebff"),.46)
	_light(Vector3(24.,-165.,0.),Color("fff2dd"),1.28)
	for i in MODELS.size():
		var id:String=MODELS[i]
		var source:=Furniture.tool_mesh(id,powered) as MeshInstance3D
		rack.add_child(source)
		var tile:=Vector2i(i%4,floori(i/4.))*CELL
		var cx:=float(tile.x+CELL.x/2-rack.size.x/2)
		var cy:=float(rack.size.y/2-tile.y-CELL.y/2)
		# The tool tip is local zero. Place the projected center of its
		# bounds at the center of the cell, independent of handle length.
		source.basis=Basis(Vector3.BACK,.26)*Basis(Vector3.UP,1.31)*Basis(Vector3.BACK,1.43)
		var fit:AABB=source.transform*source.get_aabb()
		var scale0:=minf((CELL.x-18.)/fit.size.x,(CELL.y-17.)/fit.size.y)
		source.scale=Vector3.ONE*scale0
		source.position=Vector3(cx,cy,0.)-scale0*fit.get_center()

func _light(deg:Vector3,color:Color,energy:float):
	var light:=DirectionalLight3D.new()
	rack.add_child(light)
	light.light_color=color
	light.light_energy=energy
	light.rotation_degrees=deg

