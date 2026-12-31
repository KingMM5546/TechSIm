extends "res://tests/build2.gd"
# Override only the storage backend and run route. The inherited helpers inject real viewport inputs.
const Meter=preload("res://tests/live4_driver.gd")
class PrivateShop:
	extends "res://shop/season.gd"
	func available()->bool:
		save_path="res://build/three/qa-review3/first-%d.save"%OS.get_process_id()
		return false
	func save_game()->String:
		if not save_path.begins_with("res://build/three/qa-review3/"):return "Fixture save path rejected"
		return super.save_game()
	func load_game()->String:
		if not save_path.begins_with("res://build/three/qa-review3/"):return "Fixture load path rejected"
		return super.load_game()

func card(label:String):
	await frames(3)
	var ui=game.ui
	print("CARD ",label," mode=",game.mode," viewport=",root.get_visible_rect())
	if not is_instance_valid(ui.modal):return
	var lines:=[]
	for l in ui.modal.find_children("*","Label",true,false):
		if l.is_visible_in_tree():lines.append(l.text.strip_edges().replace("\n"," "))
	print("  ",lines)
	if not is_instance_valid(ui.scroll):return
	var rd:Rect2=ui.scroll.get_global_rect()
	var actions:=[]
	for b in ui.modal.find_children("*","Button",true,false):
		if b.is_visible_in_tree():
			var bounds:Rect2=rd if ui.scroll.is_ancestor_of(b) else root.get_visible_rect()
			actions.append(("VISIBLE " if bounds.encloses(b.get_global_rect()) else "CLIPPED ")+b.text)
	print("  Scroll=",ui.scroll.get_v_scroll_bar().visible," off=",ui.scroll.scroll_vertical," visible=",rd," ",actions)

func state(label:String):
	var b=game.bench
	var inst=game.dock.instruments
	print("BENCH ",label," mode=",game.mode," stage=",b.r.stage," task=",b.hud().get("task")," detail=",b.hud().get("detail")," guided=",b.r.casefile.guided," coach=",b.coach," next=",b.next_check()," pane=",inst.now()," seen=",game.d.skill.seen)
	if inst.now() in ["list","report"]:print("  status=",inst._status()," guide=",inst._guide_note()," report=",inst.enabled("report")," submit=",inst.enabled("submit"))
	if inst.now() in ["visual","supply","response","path","load"]:print("  meter=",inst.meter.hint," detail=",inst.meter.detail," complete=",inst.meter.complete)
	expect(game.save_error.is_empty() and Journal.valid(game.d),"valid journal at "+label)

func enter(id:String):
	await interact("shelf")
	await card("shelf")
	await button(id)
	print("WAYPOINT ",game.goal())
	await interact("bench")
	if game.mode=="lesson":await card("orientation")
	state("entered "+id)

func exit_bench():
	for i in 7:
		if game.mode=="walk":break
		await key(KEY_ESCAPE)
	expect(game.mode=="walk","bench exit")

func morning():
	await key(KEY_ESCAPE)
	expect(game.garage.station()=="door","switch")
	await key(KEY_E)
	await skip(44.)
	await interact("intake")
	await card("intake")
	await button("Review everyone")
	await card("accept all")
	await button("Take all")
	expect(game.d.jobs.size()==5,"all accepted")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/three/qa-review3"))
	game=Scene.instantiate()
	game.shop=PrivateShop.new()
	root.add_child(game)
	await frames(8)
	expect(game.fixture and game.shop.save_path.begins_with("res://build/three/qa-review3/"),"private campaign")
	await card("title")
	await button("Start Engineering")
	await morning()
	# Radio first, with no signal meter. Open Tests, abandon and switch to Maya’s controller.
	await enter("05")
	if game.mode=="lesson":
		var match_open=false
		for button_node in game.ui.modal.find_children("*","Button",true,false):
			if button_node.text.begins_with("Open Tests"):match_open=true
		if match_open:await button("Open Tests")
		else:await key(KEY_ESCAPE)
	if game.mode=="bench" and not game.bench.dock_open:await key(KEY_G)
	await frames(10)
	state("first tests without gear")
	await exit_bench()
	await enter("01")
	if game.mode=="lesson":await button("Open Tests")
	if not game.bench.dock_open:await key(KEY_G)
	await Meter.press(self,"connect")
	state("connected")
	await Meter.press(self,"supply")
	state("supply before first measurement")
	await Meter.measure(self,"supply")
	state("measured")
	await Meter.press(self,"record")
	state("after one")
	await Meter.press(self,"report")
	await Meter.press(self,"fault0")
	state("selected before extra evidence")
	await Meter.press(self,"submit")
	await frames(5)
	if game.mode=="lesson":
		await card("first fault lesson")
		await button("Back to the repair")
	state("return to repair")
	await exit_bench()
	await interact("bench")
	state("revisited lesson device")
	await exit_bench()
	# New run: skip orientation instead, inspect agency and first-use popups.
	await key(KEY_ESCAPE)
	await button("Save and return to title")
	await button("Start Engineering")
	await button("Replace and start")
	await morning()
	await enter("01")
	await button("Skip guided testing")
	state("skip")
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.test(self,"supply")
	await Meter.press(self,"report")
	await Meter.press(self,"fault0")
	state("skip before second evidence")
	await Meter.press(self,"list")
	await Meter.test(self,"visual")
	await Meter.diagnose(self,0)
	await frames(4)
	if game.mode=="lesson":
		await card("after choosing explore")
		await button("Back to the repair")
	state("after choosing explore")
	await key(KEY_1)
	await key(KEY_H)
	state("toggled guide on")
	await key(KEY_H)
	state("toggled guide off")
	await exit_bench()
	print("Headless first path complete validations=",count," errors=",errors," file ",game.shop.save_path)
	game.cues.shutdown()
	await frames(2)
	root.remove_child(game)
	game.free()
	await frames(2)
	quit(int(errors>0))
