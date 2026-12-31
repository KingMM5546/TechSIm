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
var path:="res://build/four/live/"
var gallery:=OS.get_cmdline_user_args().has("--gallery")
var captured:=0

class BindingProbe extends Node:
	var keys:=[]
	func _input(e):
		if e is InputEventKey and e.pressed:keys.append(e.keycode)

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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path((path+label+".png").get_base_dir()))
	await frames(2)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(path+label+".png")==OK,"capture")
	captures+=1

func verify_mute(listener:BindingProbe):
	var bindings:Dictionary=b.bindings.duplicate(true)
	expect(dock.Bindings.assign(b.bindings,KEY_M,KEY_Z)=="","mute remapped")
	listener.keys.clear()
	await key(KEY_Z)
	await key(KEY_M)
	expect(listener.keys==[KEY_Z],"pass remapped mute to the main scene, consume former binding")
	b.bindings=bindings

func run():
	var listener:=BindingProbe.new()
	root.add_child(listener)
	var modes=["response"]
	var list=["pad","handheld","arcade","keyboard","synth","mouse"]
	if "--thermal" in OS.get_cmdline_user_args():list=["pc","console","mini","laptop","gpu"]
	if "--shared" in OS.get_cmdline_user_args():
		modes=["supply","path","load","visual"]
		list=["pad","tv","phone","keyboard","pc"]
	if "--all" in OS.get_cmdline_user_args():list=Catalog.MODEL.keys()
	if "--sweep" in OS.get_cmdline_user_args():
		modes=["response","supply","path","load","visual"]
		list=Catalog.MODEL.keys()
	if "--visual" in OS.get_cmdline_user_args():modes=["visual"]
	var variants:=[0,7,-1] if full else [0]
	for kind in list:
		for variant in variants:
			if errors:return
			await setup(kind,maxi(0,variant),variant==-1)
			await Route.press(self,"connect")
			if b.wide and variant<0:await Route.press(self,"isolate")
			for mode in modes:
				context=kind+" "+mode+" "+str(variant)
				var before:Dictionary=b.r.duplicate(true)
				var start:=Time.get_ticks_usec()
				await Route.press(self,mode)
				print("Opened ",context," at ",Time.get_ticks_usec()-start," us incl. frame waits")
				expect(dock.instruments.operating(),"live surface")
				expect(not dock.available("record"),"needs physical checks")
				if errors:return
				if kind=="keyboard" and mode=="response":await verify_mute(listener)
				var d=dock.instruments.deck
				for id in d.areas:
					var point:=Route.point(self,id)
					expect(d.FRAME.grow(4).has_point(point),"reachable "+id)
					expect(dock.at(point)==id,"registered target "+id+" got "+dock.at(point))
				if errors:return
				await snap("test_"+kind+"_"+mode)
				await Route.measure(self,mode)
				expect(dock.available("record"),"gesture accepted")
				if errors:return
				await snap("done_"+kind+"_"+mode)
				expect(before==b.r,"nothing committed yet")
				await Route.press(self,"record")
				expect(not dock.instruments.operating(),"closed")
				expect(mode in (b.r.casefile.after if variant==-1 else b.r.casefile.before),"logged")
				expect(b.device.visible and not b.has_node("LiveTest"),"restored")
				if errors:return
	if ui:ui.free()
	if b:b.free()
	listener.free()
	await frames()
	print("PASS live checks ",count," captures ",captures," failures ",errors)
	quit()
