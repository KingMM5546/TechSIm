extends SceneTree
const Bench=preload("res://bench/bench.gd")
const Dock=preload("res://ui/diagnostics.gd")
const Catalog=preload("res://shop/catalog.gd")
const Fit=preload("res://bench/service.gd")
const Rules=preload("res://bench/repair.gd")
var b
var hud
var dock
var checks:=0
var failures:=0
var saves:=0
var capture:="--capture" in OS.get_cmdline_user_args()

func _initialize(): run.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if ok: return
	failures+=1
	if failures<25: print("FAIL ",label)

func key(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func button(point:Vector2,down:bool):
	var e:=InputEventMouseButton.new()
	e.position=point
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	root.push_input(e,true)

func click(point:Vector2):
	button(point,true)
	button(point,false)

func push(id:String):
	var areas:Dictionary=dock.targets()
	check(areas.has(id),"available target "+id)
	if not areas.has(id): return
	click(dock.position+areas[id].get_center())

func setup(kind:String,tech:bool,after:bool):
	var r:Dictionary=Rules.fresh() if kind=="pad" else Fit.fresh(kind)
	if after:
		r.stage="test"
		r.connected=true
		r.routed=true
		if kind!="pad": r.step=Fit.STEPS[kind].size()
	b=Bench.new()
	root.add_child(b)
	b.start(r,Bench.new_layout(),tech,false,{},true)
	b.changed.connect(func():
		saves+=1
		check(Bench.valid_state(b.r,b.slots),kind+" state validates at commit"))
	saves=0
	hud=Control.new()
	hud.size=Vector2(1280,720)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	dock=Dock.new()
	dock.attach(hud,b)

func screen(tag:String):
	if not capture: return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var path:="res://build/two/bench_"+tag+".png"
	check(root.get_texture().get_image().save_png(path)==OK,"capture "+tag)

func finish():
	hud.free()
	b.free()

func authorize(kind:String,after:bool):
	var copy:Dictionary=b.r.duplicate(true)
	b.act("power","",0.)
	dock.activate("connect")
	dock.activate("power")
	check(b.r==copy and not b.tester_connected,"closed panel blocks tests")
	push("tab")
	check(b.dock_open and b.next_check()=="missing","equipment required")
	dock.activate("connect")
	dock.activate("power")
	check(b.r==copy and not b.tester_connected and saves==0,"absent equipment cannot advance "+kind)
	if after and kind=="tv": await screen("tester_required")
	b.tester_ordered=true
	dock.activate("connect")
	check(not b.tester_connected and "Collect" in b.hud().task,"order still needs collection")
	b.tester_ordered=false
	b.equipment[b.tester_key()]=true
	check(b.next_check()=="connect" and not b.verify("power"),"connection required")
	if kind=="pad" and not after: await screen("tester_connect")
	push("connect")
	check(b.tester_connected and saves==0,"connect "+kind)
	key(KEY_G)
	key(KEY_1)
	check(b.tool=="driver" and not b.dock_open,"pick up tool outside panel")
	key(KEY_G)
	check(b.dock_open and b.tester_connected and b.tool=="hand","return to connected tester after tool change")
	if after and b.wide: push("isolate")
	push("power")
	check(b.testing=="power","started power sweep")
	key(KEY_ESCAPE)
	check(not b.testing and not b.r.tested,"Esc cancels")
	push("power")
	dock._process(.21)
	dock.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not b.testing and not b.r.tested,"focus interruption is atomic")
	push("power")
	dock.activate("power")
	dock._process(2.)
	check(saves==(2 if b.wide and after else 1),"one timed commit per test")

func diagnose(kind:String):
	setup(kind,true,false)
	await authorize(kind,false)
	if kind!="pad":
		check(b.r.stage=="isolate" and b.dock_open,"isolate after power")
		if kind=="pc": await screen("tester_fault")
		push("isolate")
	check(b.r.stage=="loosen" and not b.tester_connected and not b.dock_open,"return to isolated device "+kind)
	key(KEY_G)
	check(b.dock_open and not b.connect_tester(),"cannot run with open case")
	push("back")
	check(not b.dock_open,"back closes panel")
	finish()

func verify(kind:String,tech:bool):
	setup(kind,tech,true)
	await authorize(kind,true)
	check(b.r.tested and b.dock_open,"power restored "+kind)
	if kind=="pad":
		if tech: await screen("tester_inputs")
		for id in Dock.InputTester.BANKS:
			if tech:
				push(id)
				check(id not in b.r.checks,"center click cannot pass "+id)
				for i in 4:
					var point:Vector2=dock.position+dock.tester.center(id)
					var aim:=point+Vector2.from_angle(i*PI*.5)*22.
					if id in ["left","right"]:
						button(point,true)
						button(aim,false)
					else: click(aim)
					check((id in b.r.checks)==(i==3),"all four directions required "+id+" step "+str(i))
			else:
				push(id)
				dock._process(2.)
		push("led")
		dock._process(1.)
	else:
		push("load")
		dock._process(.6)
		if kind in ["console","pc","gpu"]:
			check("\u00b0C" in dock._measurement(),"Celsius readout")
		if kind=="pc": await screen("tester_scan")
		dock._process(2.)
		push("signal")
		if kind in ["mini","laptop"]:
			check("\u00b0C" in dock._measurement(),"Celsius readout")
		dock._process(2.)
	check(b.complete(),"all checks "+kind)
	if kind=="pad" and tech: await screen("tester_verified")
	push("done")
	check(not b.dock_open,"done closes panel")
	key(KEY_U)
	check(b.r.stage=="loosen" and not b.r.tested and not b.r.checks and not b.r.get("samples",{}),"rework invalidates "+kind)
	finish()

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	for kind in Catalog.MODEL:
		await diagnose(kind)
		await verify(kind,true)
	await verify("pad",false)
	print("Dock checks ",checks,", failures ",failures)
	quit(1 if failures else 0)
