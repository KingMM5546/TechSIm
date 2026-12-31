extends "res://tests/build3.gd"
## Route a real Godot notification through the entire tree, rather than
## simulating just one callback. The test never changes its private save path.
func away(phase:String,held:=false):
	context="focus "+phase
	expect(game.fixture and game.shop.save_path==SAVE and game.active_window,"isolated run")
	if errors:return
	var on_bench:bool=game.mode=="bench"
	var b=game.bench
	var stable:Dictionary=b.r.duplicate(true) if on_bench else {}
	if held:expect(not b.drag.is_empty(),"gesture held "+phase)
	game.fixture=false
	game.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.fixture=true
	expect(not game.active_window,"inactive on same tick")
	if on_bench:
		expect(not b.drag and not b.mouse_hold.captured,"input released before pause")
		mouse(active_cursor,false)
	await frames(4)
	expect(game.mode==("controls" if on_bench else "pause"),"paused with controls")
	game.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames()
	expect(game.active_window,"focused again")
	if on_bench:
		expect(stable==b.r and not b.drag,"focus cannot commit "+phase)
		await button("Resume repair")
		expect(game.mode=="bench" and b.device.is_inside_tree(),"resume bench")
	else:
		await key(KEY_ESCAPE)
		expect(game.mode=="walk","resume garage")
	await frames(4)
	check_data()

func button(label:String):
	if label=="Open Tests" and game.mode=="lesson":
		await key(KEY_G)
		expect(game.mode=="bench" and game.bench.dock_open,"G opens the first lesson as advertised")
		return
	await super.button(label)

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	var b=game.bench
	await Meter.press(self,"connect")
	await Meter.press(self,"supply")
	await Meter.press(self,"feed")
	await Meter.path(self,[Meter.point(self,"black"),Meter.point(self,"common")])
	await Meter.path(self,[Meter.point(self,"red"),Meter.point(self,"input")])
	expect(game.dock.instruments.meter.rail_samples.size()==1,"one valid sample")
	await away("one sample")
	if errors:return
	if not b.dock_open:await key(KEY_G)
	await Meter.settle(self)
	expect(game.dock.instruments.now()=="list" and not b.r.casefile.before,"no automatic capture")
	await Meter.test(self,"supply")
	await Meter.diagnose(self,0)
	if game.mode=="lesson":await button("Back to the repair")
	await frames(4)
	await key(KEY_X)
	await key(KEY_1)
	for i in 4:await turn("screw"+str(i))
	await key(KEY_2)
	var curve:PackedVector2Array=b.seam_path()
	motion(curve[0])
	mouse(curve[0],true)
	for i in range(1,32):motion(curve[i],MOUSE_BUTTON_MASK_LEFT)
	await frames(3)
	await away("held pick",true)
	if errors:return
	expect(preload("res://tests/seam4_input.gd").trace(b),"resume actual rim")
	await frames(4)
	await key(KEY_SPACE)
	motion(target("plug"))
	await key(KEY_C)
	await key(KEY_3)
	var start:=target("plug")
	motion(start)
	mouse(start,true)
	motion(start.lerp(target("socket"),.64),MOUSE_BUTTON_MASK_LEFT)
	await frames(4)
	await away("held plug",true)
	if errors:return
	await click(target("plug"),target("socket"))
	expect(b.r.connected,"working cable after cancel")
	game.close_bench()
	await frames(6)
	await away("garage")
	if errors:return
	await finish()
