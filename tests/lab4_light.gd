extends SceneTree
## Side-by-side lighting probes on the game's real hardware under the
## same turntable angle and camera. No career, UI checkout or user files.
const Model=preload("res://ui/practice_model.gd")
const UI=preload("res://ui/interface.gd")
const SKY=preload("res://assets/maps/studio_small_08_1k.hdr")
const PATH:="res://build/four/lab4/light/"

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	run.call_deferred()

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATH))
	var ui=UI.new()
	root.add_child(ui)
	await process_frame
	ui.fullscreen()
	var game:={"ui":ui,"mode":"practice","reduced":true}
	var v=Model.new()
	v.setup(game)
	v.position=Vector2(326,72)
	var bars:=[]
	for object in v.stage.get_children():
		if object is DirectionalLight3D:bars.append(object)
	var standard:Environment=v.camera.environment
	var values=[]
	for light in bars:values.append(light.light_energy)
	var ceiling:=Sky.new()
	var room:=PanoramaSkyMaterial.new()
	room.panorama=SKY
	ceiling.sky_material=room
	var poses:=OS.get_cmdline_user_args().has("--poses")
	var models:Array=preload("res://ui/practice.gd").DEVICES if poses else ["pad","gpu","keyboard","pc","camera","radio"]
	var tower:=OS.get_cmdline_user_args().has("--tower")
	var photographed:=0
	var bad:=0
	if tower:models=["pc"]
	for kind in models:
		v.display(kind,0)
		for i in (range(6,18) if tower else range(4,6) if poses else range(4)):
			if OS.get_cmdline_user_args().has("--final") and i>0:continue
			var env:Environment=standard.duplicate()
			if i==1 or i>=3:
				env.sky=ceiling
				env.sky_rotation.y=.67
				env.background_energy_multiplier=.68
				env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
				env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY if i==1 else Environment.AMBIENT_SOURCE_COLOR
				env.ambient_light_color=Color("fff5ec")
				env.ambient_light_energy=.55 if i==1 else .48
				if i>=4:
					env.ambient_light_color=Color("f5f6f3")
					env.ambient_light_energy=.44
					env.background_energy_multiplier=.54
					v.upside=i==5
					v.yaw=.23+v.front+(PI if v.upside else 0.)
					v.applied=Vector2(v.pitch,v.yaw)
					v.roll=v.front+(PI if v.upside else 0.)
					if tower:
						v.yaw=-.54-.34*float((i-6)%4)
						v.pitch=[-.87,-1.16,-1.31][(i-6)/4]
						v.front=[0.,0.,PI][(i-6)/4]
						v.yaw*=(-1. if v.front else 1.)
						v.roll=v.front
						v.applied=Vector2(v.pitch,v.yaw)
			if i in [1,2]:
				env.tonemap_mode=Environment.TONE_MAPPER_ACES
				env.tonemap_exposure=.94 if i==1 else .83
			v.camera.environment=env
			var gains:Array=[values,[.53,.24,.67],[.79,.54,1.02],[.45,.24,.73],[.32,.17,.64],[.32,.17,.64]][mini(5,i)]
			for n in 3:bars[n].light_energy=gains[n]
			for n in (3 if poses else 6):await process_frame
			await RenderingServer.frame_post_draw
			var pic:Image=v.stage.get_texture().get_image()
			if pic.save_png(PATH+kind+"_"+str(i)+".png")!=OK:bad+=1
			photographed+=1
			var total:=0
			var white:=0
			var dark:=0
			var luma:=0.
			for y in range(0,pic.get_height(),4):
				for x in range(0,pic.get_width(),4):
					var c:=pic.get_pixel(x,y)
					if c.a<.93:continue
					total+=1
					luma+=c.get_luminance()
					if minf(c.r,minf(c.g,c.b))>=.994:white+=1
					if maxf(c.r,maxf(c.g,c.b))<=.03:dark+=1
			# A broad guard for a missing turntable or crushed exposure.
			if total<1000 or white>.12*total or dark>.18*total or luma<.05*total or luma>.96*total:
				bad+=1
				printerr("FAIL unusable surface ",kind," ",i)
			print("Model ",kind," light ",i," coverage ",total," white %.1f%% black %.1f%% luma %.3f"%[100.*white/maxi(1,total),100.*dark/maxi(1,total),luma/maxi(1,total)])
	ui.free()
	await process_frame
	if not photographed or (poses and not tower and photographed!=models.size()*2):bad+=1
	print("PASS" if not bad else "FAIL"," albedo ",photographed," frames, ",bad," errors")
	quit(1 if bad else 0)
