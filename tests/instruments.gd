extends SceneTree
## Real tester events on isolated callouts. Exercises all twenty kinds.
## No save data or production callbacks are written by this fixture.
const Teardown=preload("res://bench/teardown.gd")
const Bench=preload("res://bench/bench.gd")
const UI=preload("res://ui/interface.gd")
const Dock=preload("res://ui/diagnostics.gd")
const Catalog=preload("res://shop/catalog.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Fit=preload("res://bench/service.gd")
const Route=preload("res://tests/live4_driver.gd")
var game:Dictionary={}
var b
var ui
var dock
var errors:=0
var count:=0
var captures:=0
var context:=""
var active_cursor:=Vector2.ZERO
var capture:=OS.get_cmdline_user_args().has("--capture")
var full:=OS.get_cmdline_user_args().has("--full")
var path:="res://build/three/instruments/"
var gallery:=OS.get_cmdline_user_args().has("--gallery")
var captured:=0

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	if "--compact" in OS.get_cmdline_user_args():path+="small_"
	call_deferred("run")

func expect(ok:bool,what:String):
	count+=1
	if ok:return
	errors+=1
	if errors>1:return
	printerr("FAIL ",context," ",what)
	if dock and dock.instruments:
		var m=dock.instruments.meter
		print("mode ",m.mode," seen ",m.seen," detail ",m.detail," pressed ",m.pressed," targets ",dock.targets().keys())
		print(b.r)
	quit(1)

func frames(n:=2):
	for i in n:await process_frame

func mouse(p:Vector2,down:bool,idx:=MOUSE_BUTTON_LEFT):
	var e:=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=idx
	e.pressed=down
	root.push_input(e,true)
	active_cursor=p

func motion(p:Vector2,mask:=0):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.relative=p-active_cursor
	e.screen_relative=e.relative
	e.button_mask=mask
	root.push_input(e,true)
	active_cursor=p

func key(k:int):
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)
	await frames()

func setup(kind:String,variant:=0,post:=false,tech:=true):
	if ui:ui.free()
	if b:b.free()
	var r:=Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
	r.casefile=Diagnosis.fresh(variant,tech,false,count+1)
	r.teardown=Teardown.fresh(kind)
	if post:
		r.stage="test"
		r.connected=true
		r.routed=true
		r.casefile.diagnosed=true
		r.casefile.before={"response":true,"supply":false}
		if kind!="pad" and not variant:r.step=Fit.STEPS[kind].size()
		if kind!="pad" and variant:r.connected=false;r.routed=false
	b=Bench.new()
	root.add_child(b)
	b.start(r,Bench.new_layout(),tech,false,Catalog.INITIAL.duplicate(),false)
	b.equipment[b.tester_key()]=true
	ui=UI.new()
	root.add_child(ui)
	ui.show_hud(true)
	dock=Dock.new()
	dock.attach(ui,b)
	game={"dock":dock,"bench":b}
	context="setup "+kind
	await frames(2)
	await key(KEY_G)
	await Route.settle(self)
	expect(b.dock_open,"open by G")

func snap(label:String):
	if not capture or errors:return
	var info:Dictionary=b.hud()
	info.merge({"number":"#01","name":"Maya’s "+Catalog.DEVICE[b.kind()].to_lower().replace(" pc"," PC").replace(" tv"," TV"),"device":Catalog.MODEL[b.kind()]+"   /   "+Catalog.FAULT[b.kind()],"when":"Day 1","line":"1 pickup","cash":"$12.00"})
	ui.paper.state(true,info)
	b.pointer.queue_redraw()
	await frames(3)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(path+label+".png")==OK,"capture")
	captures+=1

func device(kind:String):
	await setup(kind)
	if kind=="pad":await snap("connect")
	await Route.press(self,"connect")
	expect(b.tester_connected,"lead connected")
	var order:=["response","supply"]
	if full or kind=="pad":order=["response","supply","path","load","visual"]
	if kind=="pad":await snap("list")
	for id in order:
		context=kind+" "+id
		var before:Dictionary=b.r.duplicate(true)
		await Route.press(self,id)
		expect(dock.instruments.screen==id,"selected")
		expect(not dock.available("record"),"incomplete measurements locked")
		dock.activate("record")
		expect(before==b.r,"no early commit")
		if kind=="pad" and (id=="supply" or gallery):
			await Route.press(self,"guide")
			await snap("guide" if id=="supply" else "guide_"+id)
			if ResourceLoader.exists("res://assets/plates/"+id+".png"):
				expect("diagram" in dock.targets(),"illustrated guide")
				await Route.press(self,"diagram")
				expect(dock.instruments._zoom,"picture expanded")
				if id=="supply":await snap("guide_large")
				await key(KEY_ESCAPE)
				expect("diagram" in dock.targets() and not dock.instruments._zoom,"return to guide")
			await key(KEY_ESCAPE)
			expect(dock.instruments.screen==id and not dock.available("record"),"guide dismissed")
		if (gallery or "--compact" in OS.get_cmdline_user_args()) and kind=="keyboard" and id=="response":
			await Route.press(self,"guide")
			expect(dock.instruments._guide_device,"keyboard reference matches product")
			await snap("guide_keyboard")
			await key(KEY_ESCAPE)
		if gallery and id=="response" and kind in ["handheld","pad"]:
			var origin:=Route.point(self,"right")
			mouse(origin,true)
			for i in 23:
				motion(origin+Vector2.from_angle(i*.25)*29.,MOUSE_BUTTON_MASK_LEFT)
				await frames(1)
			await snap(kind+"_sweep")
			mouse(origin,false)
		if gallery and id=="response" and kind=="phone":
			var origin:=Route.point(self,"plug")
			await Route.path(self,[origin,origin+Vector2(0,-61)])
			expect(dock.instruments.meter.caught(0),"connected cable")
			var grip:Vector2=dock.position+Vector2(162.,235.)
			expect(dock.at(grip)=="plug","re-grab fitted plug")
			await Route.path(self,[grip,grip+Vector2(60,0),grip+Vector2(-60,0)])
			expect(dock.instruments.meter.complete,"mobile left and right on re-grab")
		await Route.measure(self,id)
		if kind=="pad" and id=="response":
			expect(dock.instruments.meter.note=="No return","unpowered pad reports no digital returns")
		expect(dock.available("record"),"gesture accepted")
		if id=="response" or kind=="pad":await snap(kind+"_"+id)
		if errors:return
		await Route.press(self,"record")
		expect(b.r.casefile.before.has(id),"recorded")
		expect(b.r.stage=="diagnose" and not b.complete(),"observation does not choose cause")
	expect(Diagnosis.ready(b.r),"evidence sufficient")
	if kind=="pad":
		await snap("notes")
		await Route.press(self,"report")
		await Route.press(self,"fault3")
		await snap("report")
		await Route.press(self,"submit")
		expect(b.r.casefile.mistakes==1 and b.r.stage=="diagnose","wrong call penalized")
		await snap("wrong")
		await Route.press(self,"list")
	await Route.diagnose(self,0)
	if b.wide:await Route.press(self,"isolate")
	expect(b.r.stage=="loosen" and not b.dock_open and not b.tester_connected,"isolated")
	print("Device ",kind," case tested ",b.r.casefile.before)

func repaired(kind:String):
	await setup(kind,0,true)
	context=kind+" recheck"
	await Route.press(self,"connect")
	if b.wide:await Route.press(self,"isolate")
	for id in Diagnosis.requirements(b.r):
		await Route.test(self,id)
		expect(id in b.r.casefile.after and not b.r.casefile.after[id],"recheck logged "+id)
	expect(b.complete(),"verified")
	if kind=="pad":await snap("pass")
	await Route.press(self,"done")
	expect(not b.dock_open,"exit verified")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/three/instruments"))
	await frames(1)
	for kind in Catalog.MODEL:
		if "--spot" in OS.get_cmdline_user_args() and not kind in ["pad","keyboard","handheld"]:continue
		if gallery and not kind in ["pad","keyboard","handheld","phone","pc","gpu","mouse","speaker","tv"]:continue
		await device(kind)
		if errors:return
		if full or kind=="pad":await repaired(kind)
		if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS meter checks ",count," captures ",captures," failures ",errors)
	quit(0)

