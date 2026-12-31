extends "res://tests/build3.gd"
## Keyboard controls on modal instruments must take priority over mute.
## Rebind through the game's actual map. No preferences are written.
const Keys=preload("res://ui/bindings.gd")
const Station=preload("res://ui/reflow.gd")
const Micro=preload("res://bench/micro.gd")
var pressed_g:=false

func set_test_keys(changes:Dictionary):
	game.bindings={}
	for old in changes:
		expect(Keys.assign(game.bindings,old,changes[old])=="","legal swap")
	expect(Keys.valid(game.bindings),"no duplicates")
	game.apply_preferences()

func button(label:String):
	if label=="Open Tests" and game.mode=="lesson":
		set_test_keys({KEY_G:KEY_RIGHT,KEY_J:KEY_LEFT,KEY_E:KEY_SPACE,KEY_H:KEY_DOWN})
		await key(KEY_RIGHT)
		expect(game.mode=="lesson" and not game.bench.dock_open,"arrow stays on first-visit sheet")
		if errors:return
		set_test_keys({KEY_G:KEY_P})
		await key(KEY_P)
		expect(game.mode=="bench" and game.bench.dock_open,"remapped letter opens first lesson")
		if errors:return
		await Meter.settle(self)
		set_test_keys({KEY_G:KEY_RIGHT,KEY_J:KEY_LEFT,KEY_E:KEY_SPACE,KEY_H:KEY_DOWN})
		await key(KEY_RIGHT)
		expect(not game.bench.dock_open,"remapped arrow closes Tests at bench")
		await frames(16)
		await key(KEY_RIGHT)
		pressed_g=game.mode=="bench" and game.bench.dock_open
		return
	await super.button(label)

func modal_keys():
	var c=game.cues
	set_test_keys({KEY_M:KEY_SPACE})
	await Meter.press(self,"connect")
	await Meter.press(self,"waveform")
	expect(game.mode=="wavebench","scope opened")
	if errors:return
	var acq=game.ui.modal.electrical
	var paused:bool=acq.paused
	await key(KEY_SPACE)
	expect(acq.paused!=paused and not c.muted,"scope hold wins over mute")
	set_test_keys({KEY_M:KEY_R})
	await key(KEY_A)
	await key(KEY_1)
	expect(acq.jack[0]==0,"physical channel A patched")
	await key(KEY_R)
	expect(acq.jack[0]==5 and not c.muted,"scope reset wins over mute")
	set_test_keys({KEY_M:KEY_Z})
	await key(KEY_Z)
	expect(c.muted,"free key still toggles audio")
	await key(KEY_Z)
	await key(KEY_ESCAPE)
	if errors:return
	expect(game.mode=="bench" and not c.muted,"resume panel")
	await Meter.settle(self)
	set_test_keys({KEY_G:KEY_SPACE,KEY_E:KEY_LEFT,KEY_H:KEY_DOWN,KEY_J:KEY_RIGHT})
	await snap("02-space-title")
	await key(KEY_SPACE)
	await frames(16)
	expect(not game.bench.dock_open,"Space binding closes tests")
	await snap("03-remapped")
	set_test_keys({KEY_M:KEY_SPACE})
	await key(KEY_F8)
	var p=game.photos
	expect(game.mode=="photo" and p.folder.begins_with("res://build/three/camera/roll-"),"private photo roll")
	if errors:return
	var n:int=p.images.size()
	await key(KEY_SPACE)
	for i in 100:
		if not p.saving:break
		await frames(1)
	expect(not c.muted,"shutter never mutes")
	if DisplayServer.get_name()!="headless":expect(n+1==p.images.size(),"space took a photo")
	else:expect("graphics display" in game.ui.result.text,"shutter received even headless")
	set_test_keys({KEY_M:KEY_H})
	await key(KEY_H)
	expect(p.screen.clean and not c.muted,"H hides controls")
	await key(KEY_H)
	await key(KEY_F8)
	expect(game.mode=="bench","left photo mode")
	if errors:return
	var record:=Micro.fresh()
	game.overlay("micro")
	var panel:=Station.new()
	game.ui.add_child(panel)
	panel.setup(game,record,true)
	await frames(2)
	for code in [KEY_G,KEY_S,KEY_C]:
		set_test_keys({KEY_M:code})
		await key(code)
		expect(not c.muted,"station owns "+OS.get_keycode_string(code))
	expect(Micro.grounded(record),"station interlocks")
	set_test_keys({KEY_M:KEY_SPACE})
	# Keep these key presses in the same frame. Background mouse motion in
	# a visible local playtest legitimately changes station focus.
	for code in [KEY_TAB,KEY_SPACE]:
		var ev:=InputEventKey.new()
		ev.keycode=code
		ev.physical_keycode=code
		ev.pressed=true
		root.push_input(ev,true)
		ev.pressed=false
		root.push_input(ev,true)
		if code==KEY_TAB:expect(panel.focus=="earth","focus on station "+panel.focus)
	expect(not Micro.grounded(record),"Space toggled earth")
	expect(not c.muted,"station Space cannot change audio")
	set_test_keys({KEY_M:KEY_Z})
	await key(KEY_Z)
	expect(c.muted,"unassigned station key reaches mixer")
	await key(KEY_Z)
	panel.queue_free()
	set_test_keys({})
	game.return_to_bench()
	await frames(5)

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	expect(pressed_g,"remapped arrow opens Tests at bench")
	await Meter.settle(self)
	folder="res://build/four/keycaps"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var h=game.ui.paper
	for code in [KEY_SPACE,KEY_RIGHT,KEY_LEFT,KEY_DOWN,KEY_UP]:
		var k:=OS.get_keycode_string(code)
		var width:float=game.ui.medium.get_string_size(Keys.cap(k),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		expect(h._cap_width(k)>width and h._cap_width(k)<=60.,"fits key "+k)
	await snap("01-arrow-tests")
	if errors:return
	await modal_keys()
	if errors:return
	game.close_bench()
	set_test_keys({KEY_E:KEY_SPACE})
	await frames(4)
	await snap("04-interaction")
	set_test_keys({KEY_M:KEY_SPACE})
	await key(KEY_SPACE)
	expect(game.cues.muted,"Space mutes back in garage")
	await key(KEY_SPACE)
	set_test_keys({})
	await finish()
