extends "res://tests/live4.gd"
## Projected physical display and its backing texture must both change.
## Uses reduced motion to hold every idle stimulus fixed across two frames.
const START={"tv":"pattern0","camera":"review","radio":"preset1","player":"play","speaker":"tuner","router":"range","reader":"next","tablet":"canvas","phone":"plug"}
var deck
var panel:MeshInstance3D
var lcd:SubViewport

func run():
	if not capture:
		printerr("FAIL feedback fixture requires graphics and --capture")
		quit(2)
		return
	path="res://build/four/signals/feedback_"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if "--compact" in OS.get_cmdline_user_args():path+="small_"
	if "--v2" in OS.get_cmdline_user_args():path+="v2_"
	if "--v3" in OS.get_cmdline_user_args():path+="v3_"
	print("ENGINE ",Engine.get_version_info()," graphics=",RenderingServer.get_video_adapter_name()," viewport=",root.size," window=",DisplayServer.window_get_size()," fixed=30 reduced=true")
	for kind in START:
		await setup(kind,7)
		context=kind+" projected response"
		b.reduced=true
		await Route.press(self,"connect")
		await Route.press(self,"response")
		if errors:return
		deck=dock.instruments.deck
		lcd=deck.driver.screen.get_parent()
		var panel_name:=str(lcd.name).trim_suffix("Pixels")
		panel=deck.root.find_child(panel_name,true,false)
		expect(is_instance_valid(panel),panel_name+" visible display")
		if errors:return
		await _measure(kind)
		if errors:return
		await Route.press(self,"list")
		if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS feedback ",count," checks ",captures," captures")
	quit()

func _projected(image:Image)->PackedColorArray:
	var center:Vector2=b.camera.unproject_position(panel.global_position)
	var dims:Vector2=panel.mesh.size
	var half_x:Vector2=b.camera.unproject_position(panel.to_global(Vector3(dims.x*.5,0.,0.)))-center
	var half_y:Vector2=b.camera.unproject_position(panel.to_global(Vector3(0.,0.,dims.y*.5)))-center
	var scale:=Vector2(image.get_size())/root.get_visible_rect().size
	var result:=PackedColorArray()
	for i in 53:
		for j in 31:
			var pos:=Vector2i((center+half_x*(i/26.-1.)*.959+half_y*(j/15.-1.)*.959)*scale)
			if pos.x<0 or pos.y<0 or pos.x>=image.get_width() or pos.y>=image.get_height():
				expect(false,"display outside image "+str(pos)+" in "+str(image.get_size()))
				return result
			result.append(image.get_pixelv(pos))
	return result

func _texture()->PackedColorArray:
	var image:=lcd.get_texture().get_image()
	var colors:=PackedColorArray()
	for i in 53:
		for j in 31:
			colors.append(image.get_pixel(floori(image.get_width()*(i+.5)/53.),floori(image.get_height()*(j+.5)/31.)))
	return colors

func _difference(a:PackedColorArray,z:PackedColorArray)->float:
	if a.size()!=z.size():return -1.
	var delta:=0.
	for i in a.size():
		delta+=absf(a[i].r-z[i].r)+absf(a[i].g-z[i].g)+absf(a[i].b-z[i].b)
	return delta

func _measure(kind:String):
	var id:String=START[kind]
	var c:=Route.point(self,id)
	var s:=Route.span(self,id)
	var start:=c
	var end:=c
	match kind:
		"speaker":end+=s*Vector2(.44,0.)
		"phone":end+=s*Vector2(-.44,-.61)
		"tablet":
			start-=s*Vector2(.407,.21)
			end+=s*Vector2(.384,.21)
		"router":start+=s*Vector2(.302,0.)
	motion(start)
	await frames(6)
	await RenderingServer.frame_post_draw
	var control:=_projected(root.get_texture().get_image())
	var tex0:=_texture()
	await RenderingServer.frame_post_draw
	var projected:=_projected(root.get_texture().get_image())
	var tex:=_texture()
	if errors:return
	var idle:=_difference(control,projected)
	var idle_tex:=_difference(tex0,tex)
	expect(idle_tex<.5 and idle<3.,"stationary before input, observed "+str([idle,idle_tex]))
	if errors:return
	var frame:=Engine.get_frames_drawn()
	var serial:int=deck.m.signal_revision
	var begin:=Time.get_ticks_usec()
	mouse(start,true)
	if kind in ["speaker","phone","tablet"]:motion(end,MOUSE_BUTTON_MASK_LEFT)
	var accepted:=Time.get_ticks_usec()-begin
	expect(deck.m.signal_revision>serial and deck.m.seen and Engine.get_frames_drawn()==frame,"synchronous response")
	expect(not dock.available("record"),"no capture commit")
	var changed:=false
	for i in 3:
		await RenderingServer.frame_post_draw
		var elapsed:=Time.get_ticks_usec()-begin
		var after:=root.get_texture().get_image()
		var direct:=_difference(tex,_texture())
		var display:=_difference(projected,_projected(after))
		if direct>4. and display>4.:
			print("TIMING ",kind," state_us=",accepted," frame_post_draw_us=",elapsed," frame_count=",i+1," idle=",idle," projected=",display," texture=",direct)
			changed=true
			expect(i<2,"visible within two rendered frames")
			expect(after.save_png(path+kind+".png")==OK,"capture")
			captures+=1
			break
	expect(changed,"visible response on texture and device")
	mouse(end if kind in ["speaker","phone","tablet"] else start,false)
	await frames(2)

