extends "res://tests/instruments.gd"
## A station sits on the game CanvasLayer. We never construct the player's
## shop or access a personal save. Pointer gestures use real viewport input.
const Micro=preload("res://bench/micro.gd")
const Station=preload("res://ui/reflow.gd")
const Route3=preload("res://tests/reflow_route.gd")
const Sounds=preload("res://audio/extension.gd")
var panel
var m:Dictionary
var changes:=0
var closed:=false
var output:="res://build/three/reflow/"

class CueLog:
	var played:=[]
	func play(id:String):played.append(id)

func commit():
	changes+=1
	expect(Micro.valid(m),"valid on every operation")

func show_station(state:Dictionary,tech:=true,assisted:=false,practice_mode:=false):
	if panel:panel.free()
	m=state
	closed=false
	changes=0
	game={"d":{"tech":tech},"mode":"micro","assist":assisted,"reduced":assisted,"cues":CueLog.new(),"ui":ui}
	panel=Station.new()
	ui.add_child(panel)
	panel.setup(game,m,practice_mode)
	panel.changed.connect(commit)
	panel.close_requested.connect(on_leave)
	await frames(3)

func on_leave():
	closed=true
	if panel and panel.get_parent():panel.get_parent().remove_child(panel)

func photo(tag:String):
	if not capture or errors:return
	await frames(2)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(output+tag+".png")==OK,"image")
	captures+=1

func hit(id:String):
	await Route3.press(self,panel,id)

func test_station():
	context="Fixture and interrupted heat"
	await show_station(Micro.fresh())
	await photo("00_first")
	expect(panel.at(Station.PADS[0]-Vector2(0,114))=="a","pad labels work as input")
	await hit("tips")
	expect(panel.tips and not panel.targets().has("a"),"notes isolate buttons")
	await photo("01_notes")
	await hit("resume")
	await Route3.heat(self,panel,0)
	expect(changes==0,"interlock blocks heating")
	for id in Micro.SETUP:await hit(id)
	expect(Micro.grounded(m),"station grounded")
	var dial:=Route3.point(self,panel,"dial")
	await Route.path(self,[dial,dial+Vector2(20.,0.)])
	expect(panel.drive==6,"dial dragged")
	await hit("minus")
	await hit("minus")
	expect(panel.drive==4,"push controls")
	var a:=Route3.point(self,panel,"a")
	mouse(a,true)
	await frames(10)
	panel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(a,false)
	expect(changes==3 and m.wear==[0,0],"focus loss cancels")
	mouse(a,true)
	await frames(8)
	motion(a+Vector2(120.,0.),MOUSE_BUTTON_MASK_LEFT)
	mouse(a+Vector2(120.,0.),false)
	expect(changes==3 and m.wear==[0,0],"dragging away cancels")
	mouse(a,true)
	await frames(32)
	await photo("02_molten")
	mouse(a,false)
	expect(m.joints==[0,1] and changes==4,"wick one bond")
	await hit("tweezers")
	await Route3.drag(self,panel,"board","tray")
	expect(m.link=="original","second pad holds link")
	await hit("leave")
	expect(closed and not panel.is_inside_tree(),"partial close removes panel")
	await show_station(m.duplicate(true))
	expect(m.joints==[0,1],"state restored")
	await Route3.heat(self,panel,1)
	await hit("tweezers")
	var center:=Route3.point(self,panel,"board")
	mouse(center,true)
	motion(center+Vector2(110.,73.),MOUSE_BUTTON_MASK_LEFT)
	await photo("03_lift")
	mouse(center,false)
	expect(m.link=="original","off-target drop restores link")
	await Route3.drag(self,panel,"board","tray")
	await photo("04_spare")
	await Route3.drag(self,panel,"tray","board")
	expect(m.link=="new","spare seated")
	await hit("flux")
	await hit("b")
	await photo("05_flux")
	await hit("solder")
	await Route3.heat(self,panel,0)
	await Route3.heat(self,panel,1,83.)
	expect(m.joints==[Micro.COLD,Micro.BRIDGE],"cold joint and bridge")
	await hit("check")
	await hit("b")
	await hit("a")
	expect(panel.outcome=="short" and m.damage==0,"recoverable test failure")
	await photo("05_bridge")
	await hit("b")
	expect(not panel.outcome and panel.probes==2,"repeated verification clears stale return")
	await Route3.solve(self,panel)
	expect(Micro.complete(m) and m.wear==[4,4] and not m.damage,"recovered without damage")
	await frames(10)
	await photo("06_verified")
	await hit("wick")
	await Route3.heat(self,panel,1,102.)
	expect(m.damage==1 and not Micro.complete(m),"excess heat invalidates verification")
	await photo("07_wear")
	await Route3.solve(self,panel)
	expect(Micro.complete(m) and m.damage==1,"verified with wear")
	await hit("leave")
	expect(closed,"finished job can leave")
	for id in game.cues.played:
		expect(id in Sounds.TOOLS or id in Sounds.UI or id=="back","known sound "+id)

func practice():
	context="Reduced motion and practice"
	await show_station(Micro.fresh(),false,true,true)
	await photo("08_practice")
	await Route3.solve(self,panel)
	expect(Micro.complete(m) and panel.clock==0.,"reduced motion verified")
	await photo("09_repeat")
	await hit("restart")
	expect(m==Micro.fresh(),"practice reset")
	for id in Micro.SETUP:await hit(id)
	for i in 2:await Route3.heat(self,panel,i)
	await hit("tweezers")
	await hit("board")
	expect(panel.carried=="board" and m.link=="original","tap to lift keeps part in escrow")
	panel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not panel.carried and m.link=="original","loss of focus returns carried part")
	for id in ["board","tray","tray","board"]:await hit(id)
	expect(not panel.carried and m.link=="new","tap to pick and place")

func key_bond(code:int,tag:=""):
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=true
	root.push_input(ev,true)
	expect(panel.holding>=0,"key starts tool")
	if panel.assist:
		ev.pressed=false
		root.push_input(ev,true)
	for i in 240:
		if panel.energy>=63. or panel.holding<0 or errors:break
		await frames(1)
	if tag:await photo(tag)
	if panel.assist:await key(code)
	else:
		ev.pressed=false
		root.push_input(ev,true)
		await frames()
	expect(panel.holding<0,"key releases tool")

func keys_only(assisted:bool):
	context="Keys only, assisted "+str(assisted)
	await show_station(Micro.fresh(),true,assisted,true)
	await key(KEY_T)
	expect(panel.tips,"keyboard opens tips")
	await key(KEY_G)
	expect(not m.earth,"tips cover fixture")
	await key(KEY_T)
	await key(KEY_TAB)
	await key(KEY_ENTER)
	expect(m.earth,"keyboard focus activation")
	await key(KEY_G)
	expect(not m.earth,"dedicated mat key")
	for code in [KEY_G,KEY_S,KEY_C,KEY_1]:await key(code)
	await key_bond(KEY_A)
	await key_bond(KEY_B)
	expect(Micro.loose(m),"keys clear joints")
	await key(KEY_2)
	for i in 2:await key(KEY_SPACE)
	expect(m.link=="empty","keyboard drops in tray")
	for i in 2:await key(KEY_SPACE)
	expect(m.link=="new","keyboard installs link")
	for code in [KEY_3,KEY_A,KEY_B,KEY_4]:await key(code)
	await key_bond(KEY_A,"05_solder" if not assisted else "")
	await key_bond(KEY_B)
	for code in [KEY_5,KEY_A,KEY_A]:await key(code)
	expect(not Micro.complete(m) and panel.probes==1,"one probe cannot verify")
	await key(KEY_B)
	expect(Micro.complete(m) and m.wear==[2,2] and m.damage==0,"keyboard verifies")
	for i in 16:
		if panel.focus=="leave":break
		await key(KEY_TAB)
	await key(KEY_ENTER)
	expect(closed and not panel.is_inside_tree(),"keyboard leave")

func run():
	if "--compact" in OS.get_cmdline_user_args():output+="small_"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/three/reflow"))
	ui=UI.new()
	root.add_child(ui)
	await frames(2)
	await test_station()
	if errors:return
	await practice()
	if errors:return
	for assist_keys in [false,true]:
		await keys_only(assist_keys)
		if errors:return
	if panel and not panel.is_inside_tree():panel.free()
	ui.free()
	await frames()
	print("PASS live micro ",count," screenshots ",captures," errors ",errors)
	quit(0)
