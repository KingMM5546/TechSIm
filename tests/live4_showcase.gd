extends "res://tests/live4.gd"
## Rapid visual integration checks on very small, wide and tall devices.
var rendered_steps:=[]
var dispatch:=[]
var name_tag:=""

func shoot(label:String):
	await snap(name_tag+label)

func collection():
	# Inspect gimbal travel in addition to the post-release sensor readings.
	for kind in ["handheld","arcade","mouse","synth","pc","laptop","mini","console"]:
		await setup(kind,0 if kind in ["handheld","arcade","mouse","synth","mini","console"] else 7)
		await Route.press(self,"connect")
		await Route.press(self,"response")
		if errors:return
		if kind in ["handheld","arcade"]:
			var id:="left" if kind=="handheld" else "joystick"
			var target:=Route.point(self,id)
			var width:=Route.span(self,id).x
			mouse(target,true)
			motion(target+Vector2(.311,-.311)*width,MOUSE_BUTTON_MASK_LEFT)
			await frames(3)
			await shoot(kind+"_travel")
			mouse(target+Vector2(.311,-.311)*width,false)
		await Route.measure(self,"response")
		expect(dock.available("record"),"sampled "+kind)
		if errors:return
		await shoot(kind)
		await Route.press(self,"record")
		if kind=="mini":
			await Route.press(self,"load")
			await Route.measure(self,"load")
			await shoot("load")
			await Route.press(self,"record")

func run():
	name_tag="scene_"+str(DisplayServer.window_get_size().x)+"_"
	await setup("tv",0)
	await Route.press(self,"connect")
	await Route.press(self,"supply")
	await Route.measure(self,"supply")
	await shoot("tv")
	expect(dock.available("record"),"large fixture visible")
	await Route.press(self,"record")
	await Route.press(self,"visual")
	await Route.press(self,"zone0")
	await shoot("edge")
	await Route.press(self,"zone1")
	await shoot("link")
	await Route.press(self,"zone2")
	await shoot("flex")
	await setup("gpu",7)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	await Route.press(self,"render1")
	await frames(6)
	await shoot("3d")
	await Route.press(self,"render2")
	await frames(6)
	await shoot("vram")
	await setup("gpu",0)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	await Route.press(self,"render1")
	await frames(16)
	await shoot("heat")
	await setup("keyboard",7)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	await Route.press(self,"type")
	await key(KEY_R)
	await key(KEY_SPACE)
	await shoot("keys")
	await setup("pad",7)
	await Route.press(self,"connect")
	await shoot("list")
	await Route.press(self,"response")
	var origin:=Route.point(self,"left")
	mouse(origin,true)
	var length:=Route.span(self,"left").x*.48
	for i in 14:
		var tick:=Time.get_ticks_usec()
		motion(origin+Vector2.from_angle(i*.443)*length,MOUSE_BUTTON_MASK_LEFT)
		dispatch.append(Time.get_ticks_usec()-tick)
		if capture:
			await RenderingServer.frame_post_draw
			rendered_steps.append(Time.get_ticks_usec()-tick)
	await shoot("sweep")
	mouse(origin,false)
	expect(dock.instruments.meter._banks.left==15,"axes sampled")
	await Route.press(self,"guide")
	await shoot("notes")
	await Route.press(self,"diagram")
	await shoot("figure")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_G)
	expect(not b.dock_open and b.device.visible,"exit working head")
	if "--collection" in OS.get_cmdline_user_args():await collection()
	if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	dispatch.sort()
	rendered_steps.sort()
	print("Dispatch microseconds median=",dispatch[7]," max=",dispatch.back())
	if capture:print("Event through frame_post_draw microseconds median=",rendered_steps[7]," max=",rendered_steps.back())
	print("PASS rendered ",count," checks ",captures," captures ",errors," failures")
	quit()
