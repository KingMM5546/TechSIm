extends "res://tests/design_studio.gd"
## Isolated controls over the actual viewport. No career is opened or written.
const Station=preload("res://ui/reflow.gd")
const Micro=preload("res://bench/micro.gd")
var prior:=OS.get_cmdline_user_args().has("--before")
var defects:=[]
var studio_failures:=0
class GuideFeed extends Node:
	var heard:=0
	func _input(e):
		if e is InputEventKey and e.pressed and e.keycode==KEY_F3:heard+=1

func check(pass_test:bool,description:String):
	print("PROBE ",description," = ",pass_test)
	if not pass_test:defects.append(description)
	if not prior:expect(pass_test,description)

func keyboard(code:int,is_down:bool,reverse:=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.shift_pressed=reverse
	e.pressed=is_down
	root.push_input(e,true)

func studio_edges():
	context="Studio key and release races"
	await show(Commission.fresh(0),true)
	keyboard(KEY_TAB,true,true)
	keyboard(KEY_TAB,false,true)
	check(desk.focus==desk.targets().keys().back(),"reverse Tab starts on the final studio target")
	if errors:return
	await Driver.prepare(self,desk,"heat")
	var end:=Driver.point(self,desk,"lead_tip")
	motion(end)
	mouse(end,true)
	mouse(Vector2(591.,681.),false)
	check(desk.probe==0 and not desk.held,"coalesced release outside the PC leaves the lead attached")
	await click("run")
	expect(desk.running,"heat test started")
	var stop:=Driver.point(self,desk,"run")
	motion(stop)
	mouse(stop,true)
	await Driver.until_done(self,desk)
	expect(draft.measured==["heat"],"CPU test saved once")
	mouse(stop,false)
	await frames(1)
	check(not desk.running and changed==1,"releasing a stale Stop does not start a second test")
	if errors:return
	if desk.running:await key(KEY_ESCAPE)
	await click("parts")
	await click("slot0")
	var prior_parts:Array=draft.draft.parts.duplicate()
	var part:=Driver.point(self,desk,"pick1")
	motion(part)
	mouse(part,true)
	await key(KEY_2)
	mouse(part,false)
	await frames(1)
	check(draft.draft.parts==prior_parts,"changing slot during a press cannot edit another component")
	if errors:return
	desk.free()

func solder_edges(feed:GuideFeed):
	context="Station input ownership"
	var record:=Micro.fresh()
	game={"mode":"micro","ui":ui,"cues":Log.new(),"reduced":true,"assist":false,"d":{"tech":true}}
	var panel:=Station.new()
	ui.add_child(panel)
	panel.setup(game,record,true)
	await frames(3)
	keyboard(KEY_TAB,true,true)
	keyboard(KEY_TAB,false,true)
	check(panel.focus==panel.targets().keys().back(),"reverse Tab starts on the final soldering target")
	if errors:return
	await key(KEY_F3)
	check(feed.heard==1,"F3 reaches player guidance")
	if errors:return
	for code in [KEY_G,KEY_S,KEY_C]:await key(code)
	expect(Micro.grounded(record),"setup complete")
	var down:=Time.get_ticks_usec()
	keyboard(KEY_A,true)
	var event_ms:=(Time.get_ticks_usec()-down)*.001
	expect(panel.holding==0,"A starts a heat hold")
	if capture:await RenderingServer.frame_post_draw
	print("INPUT station tick ",Engine.get_process_frames()," event ms ",event_ms," draw ms ",(Time.get_ticks_usec()-down)*.001," rendered ",capture)
	keyboard(KEY_ENTER,false)
	check(panel.holding==0,"a different key release cannot prematurely cool pad A")
	if errors:return
	if panel.holding<0:keyboard(KEY_A,true)
	for i in 100:
		if panel.energy>=62.:break
		await frames(1)
	expect(panel.energy>=62. and panel.energy<=76.,"controlled dwell")
	keyboard(KEY_A,false)
	expect(record.joints[0]==Micro.BARE and record.wear[0]==1,"release once")
	keyboard(KEY_A,false)
	expect(record.wear[0]==1,"release replay ignored")
	var site:Vector2=Station.PADS[1]
	motion(site)
	mouse(site,true)
	keyboard(KEY_B,false)
	check(panel.holding==1,"a keyboard release cannot finish a pointer hold")
	if errors:return
	panel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(site,false)
	expect(record.wear[1]==0 and panel.holding<0,"focus interruption free of partial wear")
	keyboard(KEY_B,true)
	await frames(2)
	check(panel.holding==1,"B starts the second grip")
	await key(KEY_ESCAPE)
	keyboard(KEY_B,false)
	check(panel.holding<0 and record.wear[1]==0 and panel._active,"Escape safely cancels heat before leaving")
	await key(KEY_T)
	expect(panel.tips,"manual opens")
	await key(KEY_ESCAPE)
	check(not panel.tips,"Escape dismisses instructions before leaving the station")
	panel.free()

func run():
	ui=UI.new()
	root.add_child(ui)
	var feed:=GuideFeed.new()
	ui.add_child(feed)
	await frames(2)
	await studio_edges()
	if errors:return
	await solder_edges(feed)
	if errors:return
	ui.free()
	await frames(3)
	print("OBSERVED issues ",defects.size()," ",defects)
	if prior and defects.is_empty():
		printerr("FAIL expected unmodified controls to expose defects")
		quit(1)
		return
	print("BASELINE recorded" if prior else "PASS controls ",count," checks")
	quit()

