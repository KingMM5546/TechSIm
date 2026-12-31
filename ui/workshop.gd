extends RefCounted
## Ticket and parts desk. All purchases and repair decisions go through Shop.
const Bindings=preload("res://ui/bindings.gd")
const STATIONS=["intake","shelf","bench","pickup","phone","sofa","door","delivery","rent","upgrades","radio","coffee","career","automation","specialist"]
var prefs:=preload("res://ui/preferences.gd").new()
var g
var ui
var shop
var map
var panel
var settings_return:Callable
var controls_return:Callable
var key_group:="Garage"
var remapping:=0
var preview_keys:Dictionary={}
var book_page:=0

func attach(game):
	g=game
	ui=g.ui
	shop=g.shop
	prefs.setup(game)

func board():
	g.cues.play("board")
	preload("res://ui/planner.gd").new().draw(g)

func accounts():
	g.cues.play("accounts")
	preload("res://ui/planner.gd").new().draw(g,1)

func collection(index:=0):
	book_page=clampi(index,0,3)
	g.cues.play("notes")
	preload("res://ui/planner.gd").new().draw(g,2)

func draw_map(at:=Vector2(593.,116.)):
	panel=ui.plate(ui.modal,at.x,at.y,642,477,Color("0c2928f7"),12)
	map=preload("res://ui/floor_plan.gd").new()
	panel.add_child(map)
	ui.rect(map,0,0,642,477)
	map.setup(self)

func directions():
	g.cues.play("directions")
	preload("res://ui/planner.gd").new().draw(g,3)

func pin(id:String):
	ui.pinned=id
	g.cues.play("pin")
	g.walk()

func sound_page():
	if g.mode in ["pause","title"] or not settings_return.is_valid():
		settings_return=g.front.again if g.mode=="title" else g.pause_page
		prefs.reset()
	else:prefs.show_page()

func keys():
	preview_keys=g.bindings.duplicate()
	remapping=0
	key_group="Garage"
	group(key_group)

func group(name:String):
	if name!=key_group:remapping=0
	key_group=name
	prefs.show_keys(name)

func reset_keys():
	preview_keys.clear()
	group(key_group)

func listen(key:int):
	remapping=key
	g.page("Controls",Bindings.TITLES[key],0,455)
	if not g.started:ui.backdrop("dusk")
	g.mode="remap"
	g.back=group.bind(key_group)
	ui.line("Press a letter, digit, arrow key or Space. Esc cancels.",18)
	ui.slim("Cancel",g.navigate(g.back))

func remap(code:int):
	if code==KEY_ESCAPE: group(key_group); return
	var error:=Bindings.assign(preview_keys,remapping,code)
	if error: ui.toast(error,false)
	else:
		g.cues.play("keys")
		group(key_group)

func commit_keys():
	if not Bindings.valid(preview_keys): ui.toast("Choose a different key.",false); return
	g.bindings=preview_keys.duplicate()
	g.settings()
	g.cues.play("agreement")
	sound_page()

func controls():
	var at_bench:bool=g.mode=="bench"
	if at_bench:
		controls_return=g.return_to_bench
		if g.active_window:g.dock.pause_for_help()
		g.overlay("controls","guide_open")
	else:
		controls_return=g.pause_page if g.mode=="pause" else g.walk
		g.press=""
		g.garage.set_active(false)
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	preload("res://ui/controls.gd").new().setup(g,at_bench)

func exit_bench():
	g.return_to_bench()
	g.close_bench()

func caddy():
	if not is_instance_valid(g.bench) or g.bench.drag or g.bench.testing: return
	g.overlay("caddy","caddy")
	preload("res://ui/caddy.gd").new().setup(g)

func choose(key:String):
	g.return_to_bench()
	if g.bench.dock_open: g.bench.toggle_dock()
	if g.bench.view=="arrange": g.bench.switch("device",false)
	if g.bench.tool!=key: g.bench.equip(key)

func swap():
	var err:String=shop.equip_driver(not g.d.powered)
	if err: ui.toast(err,false); return
	g.bench.powered=g.d.powered
	# A contact pen borrows the swab mesh. Equip the new driver directly
	# instead of asking the drawer to construct a "cleaner" mesh.
	if g.bench.tool=="driver":
		g.bench.held.set_tool("driver",g.d.powered)
	g.persist()
	g.cues.play("swap")
	choose("driver")
