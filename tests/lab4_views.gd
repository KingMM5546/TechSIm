extends "res://tests/factory3.gd"
## Paired before/after render script. Input follows the live routes.
var baseline:=OS.get_cmdline_user_args().has("--before")

func take(label:String):
	if errors:return
	await frames(4)
	var ui=game.ui
	var natural:=0
	if is_instance_valid(ui.scroll) and ui.scroll.is_inside_tree():
		natural=roundi(maxf(0.,ui.body.size.y-ui.scroll.size.y))
	var owner=root.gui_get_focus_owner()
	print("UI ",label," overflow ",natural," initial focus ",owner.text if owner is Button else str(owner))
	await snap(label)

func run():
	tech=true
	var dest:="before" if baseline else "after"
	if OS.get_cmdline_user_args().has("--final"):dest="final"+str(DisplayServer.window_get_size().x)
	folder="res://build/four/lab4/"+dest+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"fixture")
	await button("Practice")
	await take("01_devices")
	await button("Choose a fault")
	await take("02_faults")
	await button(Diagnosis.Book.title("pad",0))
	await take("03_plan")
	await button("Back to faults")
	await button("Back to devices")
	await button("Graphics card")
	await button("Blind case")
	await take("04_blind")
	await key(KEY_ESCAPE)
	await button("Back to title")
	await button("Continue")
	await key(KEY_TAB)
	await button("Letters")
	await take("05_letters")
	await button("Rosa")
	await take("06_card")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	game.life.interact("local:pencil")
	await take("07_notes")
	await click(game.notebook.buttons[2].get_global_rect().get_center())
	await click(game.notebook.buttons[1].get_global_rect().get_center())
	await click(game.notebook.buttons[1].get_global_rect().get_center())
	await take("08_tag")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await button("Field notes")
	await button("Instrument guide")
	await take("09_guide")
	await button("Compare healthy reading")
	await take("10_ref")
	await button("Enlarge")
	await take("11_look")
	await key(KEY_EQUAL)
	await take("12_zoom")
	await key(KEY_ESCAPE)
	await button("Back")
	game.notes._detail("laptop",7,false,game.notes.index.bind(0))
	await take("13_seat")
	if errors:return
	await finish()
