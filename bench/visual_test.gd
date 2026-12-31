extends SceneTree
## Runtime captures of the bench and paper HUD. The ticket identity, money,
## and repair stages are fixture inputs. No save file or customer state is read.
const Bench=preload("res://bench/bench.gd")
const UI=preload("res://ui/interface.gd")
const Dock=preload("res://ui/diagnostics.gd")
const Paper=preload("res://ui/paper_hud.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
var b
var ui
var dock
var prefix:="bench_"
var captures:=0

func _initialize(): run.call_deferred()

func setup(kind:String,stage:String,tech:=false,motor:=false):
	if ui: ui.free()
	if b: b.free()
	var r:=Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
	r.stage=stage
	if stage in ["inside","tighten"]: r.turns=[0,0,0,0]
	if stage in ["test","tighten"]:
		r.connected=true
		r.routed=true
		if kind!="pad": r.step=Fit.STEPS[kind].size()
	b=Bench.new()
	root.add_child(b)
	b.start(r,Bench.new_layout(),tech,motor,Catalog.INITIAL.duplicate(),true)
	b.equipment[b.tester_key()]=true
	ui=UI.new()
	root.add_child(ui)
	ui.show_hud(true)
	dock=Dock.new()
	dock.attach(ui,b)

func snap(id:String,target:=""):
	if target:
		b.cursor=b.target_at(target)
		b.hover=b.at(b.cursor)
	var info:Dictionary=b.hud()
	info.merge({"number":"#01","name":"Maya’s "+Catalog.DEVICE[b.kind()].to_lower().replace(" pc"," PC").replace(" tv"," TV"),"device":Catalog.MODEL[b.kind()]+"   /   "+Catalog.FAULT[b.kind()],"when":"Day 1","line":"1 pickup","cash":"$12.00"})
	ui.paper.state(true,info)
	b.pointer.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var file:="res://build/two/"+prefix+id+".png"
	var result:=root.get_texture().get_image().save_png(file)
	if result!=OK:
		push_error("Capture failed "+id)
		quit(1)
	print("Saved ",file," result ",result," task ",info.task," hidden ",info.clear_zones)
	captures+=1

func run():
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless":
		print("Visual fixture requires a rendered window.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/two"))
	if "--compact" in args: prefix="compact_"
	setup("pad","diagnose")
	await snap("start")
	dock.activate("tab")
	await snap("connect")
	dock.activate("connect")
	await snap("power")
	dock.activate("power")
	dock._process(2.)
	b.shortcut(KEY_1)
	await snap("driver","screw0")
	b._turn_press("screw0")
	for i in 14: b.drag.dial.sample(Vector2.from_angle(-i*.2)*24.)
	await snap("circle","screw0")
	b.cancel()
	b.shortcut(KEY_D)
	await snap("drawer")
	b.shortcut(KEY_A)
	await snap("arrange")
	setup("pad","inside",true)
	b.shortcut(KEY_C)
	b.shortcut(KEY_3)
	await snap("scope","plug")
	setup("pad","tighten",true)
	b.shortcut(KEY_1)
	await snap("tray","slot0")
	b.act("slot1","",0.)
	await snap("match","screw0")
	setup("pad","test",true)
	dock.activate("tab")
	dock.activate("connect")
	dock.activate("power")
	dock._process(2.)
	await snap("input")
	setup("console","loosen",true,true)
	b.shortcut(KEY_1)
	await snap("motor","screw0")
	b.zoom=1.61
	b.pose()
	await snap("edge","screw0")
	b.zoom=1.
	b.spin=.26
	b.tilt=.55
	b.pose()
	await snap("tilt","screw1")
	setup("tv","diagnose")
	b.equipment.clear()
	dock.activate("tab")
	await snap("missing")
	setup("tv","test")
	dock.activate("tab")
	dock.activate("connect")
	dock.activate("isolate")
	dock.activate("power")
	dock._process(2.)
	dock.activate("load")
	await snap("color")
	dock._process(2.)
	dock.activate("signal")
	dock._process(2.)
	await snap("results")
	setup("pc","diagnose")
	dock.activate("tab")
	dock.activate("connect")
	dock.activate("power")
	dock._process(2.)
	await snap("fault")
	setup("pc","test")
	dock.activate("tab")
	dock.activate("connect")
	dock.activate("isolate")
	dock.activate("power")
	dock._process(2.)
	dock.activate("load")
	await snap("load")
	setup("radio","diagnose")
	await snap("radio")
	setup("tv","tighten")
	b.shortcut(KEY_1)
	await snap("tvscrews","screw0")
	print("Captured ",captures)
	quit()
