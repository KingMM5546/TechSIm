extends RefCounted
## Screen-free captures of the live 3D world. The album is a separate personal
## collection. It never changes campaign time, tickets, the camera or inventory.
const Screen=preload("res://ui/viewfinder.gd")
const PX=Vector2i(2560,1440)
const PINE="user://Photos"
const ZONES=["Shop clock","Morning","Noon","Golden hour","Dusk"]
const HOURS=[-1.,539.,724.,969.,1071.]
var g
var ui
var folder:=PINE
var images:PackedStringArray=[]
var pinned:=""
var original:Material
var screen
var view:Camera3D
var source:Camera3D
var previous:=""
var bench:=false
var saving:=false
var shot=""
var tint:=0
var archive:Texture2D
var wall:Texture2D
var _clock:=Vector2.ZERO
var _light_moving:=false
var _aim:=Vector3.ZERO
var _turn:=Vector2.ZERO
var _distance:=0.
var _magnify:=1.
var _shift:=Vector2.ZERO

func attach(game):
	g=game
	ui=game.ui
	if game.fixture:
		folder="res://build/three/camera/roll-"+str(OS.get_process_id())
	original=g.garage.fit.landscape.material_override
	_index()
	if game.fixture:return
	var choice:Variant=g.config.get_value("gallery","framed","")
	if choice is String and choice in images:
		var print_texture:=_read(choice)
		if print_texture:_hang(choice,print_texture)

func _index():
	images=[]
	if not DirAccess.dir_exists_absolute(folder):return
	var matcher:=RegEx.new()
	matcher.compile("^TechSim_[0-9]{8}_[0-9]{6}_[0-9]{3}[0-9]*_(Bench|Garage)\\.png$")
	for file in DirAccess.get_files_at(folder):
		if matcher.search(file):images.append(file)
	images.sort()
	images.reverse()

func _read(file:String)->Texture2D:
	if not file in images or file.get_file()!=file:return null
	var path:=folder.path_join(file)
	if not FileAccess.file_exists(path):return null
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>18*1024*1024 or f.get_length()<32:return null
	f.big_endian=true
	if f.get_32()!=0x89504E47 or f.get_32()!=0x0D0A1A0A:return null
	f.seek(16)
	if f.get_32()!=PX.x or f.get_32()!=PX.y:return null
	f.seek(0)
	var data:=f.get_buffer(f.get_length())
	f.close()
	var picture:=Image.new()
	if picture.load_png_from_buffer(data)!=OK or picture.get_size()!=PX:return null
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

func _hang(file:String,art:Texture2D):
	pinned=file
	wall=art
	var frame:MeshInstance3D=g.garage.fit.landscape
	if not file or not art:
		frame.material_override=original
		return
	var paper:=original.duplicate() as StandardMaterial3D if original else StandardMaterial3D.new()
	paper.albedo_texture=art
	paper.emission_texture=art
	frame.material_override=paper
	frame.show()

func hang():
	if not shot:return
	if pinned==shot:_hang("",null)
	elif archive:_hang(shot,archive)
	else:return
	g.config.set_value("gallery","framed",pinned)
	if not g.save_options(false):
		ui.toast("Frame changed for this visit. We’ll retry saving your choice.",false)
	else:ui.toast("Framed beside the house keys." if pinned else "Original print restored.")
	ui.note.position.y=maxf(5.,32.-ui.note.size.y*.5)
	g.cues.play("align")
	screen.queue_redraw()

func enter():
	if saving or g.mode not in ["walk","pause","bench"]:return
	bench=g.mode=="bench"
	if bench and (g.bench.testing or g.bench.drag or g.bench.dock_open or g.bench.view not in ["device","table"]):
		ui.toast("Finish your action and return to the mat for a photo.",false)
		return
	if not bench and (g.garage.living.busy() or g.garage.living.props.held):
		ui.toast("Finish your action or put down the item first.",false)
		return
	source=g.bench.camera if bench else g.garage.camera
	previous=g.mode
	g.press=""
	if bench:
		g.overlay("photo")
	else:
		g.garage.set_active(false)
		g.mode="photo"
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		var d=g.garage.daylight
		_clock=Vector2(d.minute,d.desired)
		_light_moving=d.motion
		d.set_motion(false)
		d.clock(_clock.x)
		tint=0
	g.back=leave
	ui.clear()
	view=Camera3D.new()
	g.add_child(view)
	from_camera(view,source)
	view.current=true
	var b=g.bench
	if bench:
		_distance=108. if b.wide or b.parts else 31. if b.view=="device" else 100.
		_aim=source.global_position-source.global_basis.z*_distance
	reset()
	shot=""
	archive=null
	screen=Screen.new()
	ui.side_view=0
	ui.modal=screen
	ui.add_child(screen)
	screen.setup(self)
	ui.move_child(ui.note,-1)
	g.cues.play("scope_in")

func from_camera(dest:Camera3D,src:Camera3D):
	dest.projection=src.projection
	dest.fov=src.fov
	dest.near=src.near
	dest.far=src.far
	dest.size=src.size
	dest.cull_mask=src.cull_mask
	dest.environment=src.environment
	dest.keep_aspect=src.keep_aspect
	dest.global_transform=src.global_transform

func reset():
	_shift=Vector2.ZERO
	_magnify=1.
	var angles:=source.global_basis.get_euler()
	_turn=Vector2(angles.y,angles.x)
	view.global_transform=source.global_transform
	view.size=source.size
	view.fov=source.fov
	if is_instance_valid(screen):screen.queue_redraw()

func lighting(by:int):
	if bench or saving:return
	tint=posmod(tint+by,HOURS.size())
	g.garage.daylight.clock(HOURS[tint] if tint else _clock.x)
	g.cues.play("toggle")
	screen.queue_redraw()

func zoom(steps:int):
	if saving:return
	if shot:
		step(-steps)
		return
	_magnify=clampf(_magnify*pow(1.12,steps),.75 if bench else .88,3.75 if bench else 3.3)
	if bench:view.size=source.size/_magnify
	else:view.fov=clampf(rad_to_deg(2.*atan(tan(deg_to_rad(source.fov)*.5)/_magnify)),14.,84.)
	screen.queue_redraw()

func drag(delta:Vector2,pan:bool):
	if shot or saving:return
	if bench and pan:
		_shift+=Vector2(-delta.x,delta.y)*view.size/720.
		_shift=_shift.clamp(-Vector2.ONE*source.size,Vector2.ONE*source.size)
	else:
		var rate:=.00485/_magnify
		_turn.x-=delta.x*rate
		_turn.y=clampf(_turn.y-delta.y*rate,-1.569,-.218 if bench else 1.48)
	var basis:=Basis.from_euler(Vector3(_turn.y,_turn.x,0.))
	var origin:=_aim+basis.z*_distance+basis.x*_shift.x+basis.y*_shift.y if bench else source.global_position
	view.global_transform=Transform3D(basis,origin)

func browse(which:=""):
	if saving:return
	_index()
	if not images:
		ui.toast("Take a photo to start your album.")
		return
	ui.note.hide()
	shot=which if which in images else images[0]
	screen.invalidate()
	archive=_read(shot)
	g.cues.play("notes")

func back():
	if saving:return
	if shot:
		shot=""
		archive=null
		screen.invalidate()
		g.cues.play("back")
	else:leave()

func step(by:int):
	if not shot or images.size()<=1:return
	screen.invalidate(true)
	ui.note.hide()
	shot=images[posmod(images.find(shot)+by,images.size())]
	archive=_read(shot)
	g.cues.play("notes")

func reveal_folder():
	if g.fixture or not shot:return
	if OS.shell_open(ProjectSettings.globalize_path(folder))!=OK:ui.toast("Your game photos are under "+PINE,false)

func _output()->String:
	var stamp:=Time.get_datetime_string_from_system().replace("-","").replace("T","_").replace(":","")
	var prefix:="TechSim_"+stamp+"_"
	var suffix:="_"+("Bench" if bench else "Garage")+".png"
	var n:=0
	# Share the sequence across cameras so an immediate bench capture is
	# newer in the album than a garage capture in the same second.
	while FileAccess.file_exists(folder.path_join(prefix+("%03d_Garage.png"%n))) or FileAccess.file_exists(folder.path_join(prefix+("%03d_Bench.png"%n))):n+=1
	return prefix+("%03d"%n)+suffix

func capture():
	if shot or saving or g.mode!="photo":return
	if DisplayServer.get_name()=="headless":
		ui.toast("A graphics display is required for photos.",false)
		return
	saving=true
	screen.queue_redraw()
	g.cues.play("device_camera_clamp")
	var snap:=SubViewport.new()
	snap.size=PX
	snap.msaa_3d=Viewport.MSAA_2X
	snap.disable_3d=false
	snap.gui_disable_input=true
	snap.render_target_update_mode=SubViewport.UPDATE_ONCE
	g.add_child(snap)
	snap.world_3d=view.get_world_3d()
	var cam:=Camera3D.new()
	snap.add_child(cam)
	from_camera(cam,view)
	cam.current=true
	await RenderingServer.frame_post_draw
	var photo:=snap.get_texture().get_image()
	snap.queue_free()
	var file:=_output()
	var err:=DirAccess.make_dir_recursive_absolute(folder)
	if err==OK:
		err=photo.save_png(folder.path_join(file)) if photo and photo.get_size()==PX else ERR_CANT_CREATE
	saving=false
	if err==OK:
		_index()
		if not bench:g.milestone("photo")
	if g.mode!="photo" or not is_instance_valid(screen):return
	if err==OK:
		if not screen.clean:ui.toast("Photo saved to your album.")
		screen.pulse=.32 if not g.reduced else 0.
	else:ui.toast("The photo could not be saved. Check the photo folder.",false)
	screen.queue_redraw()

func leave():
	if saving or g.mode!="photo":return
	g.cues.play("scope_out")
	source.current=true
	view.queue_free()
	view=null
	archive=null
	shot=""
	ui.clear()
	screen=null
	if bench:g.return_to_bench()
	else:
		var d=g.garage.daylight
		d.set_motion(_light_moving)
		d.minute=_clock.x
		d.desired=_clock.y
		d._paint()
		if previous=="pause":g.pause_page()
		else:g.walk()
