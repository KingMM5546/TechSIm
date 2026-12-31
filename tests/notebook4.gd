extends "res://tests/build3.gd"
## Maya's real input grid, real reassembly, the notebook, and a fresh scene.
var saved_readings:={}

func snap(label:String):
	if not label.begins_with("compare_"):return
	folder="res://build/four/notebook"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await super(label)

func read_chart(tag:String,after:bool):
	context=tag
	if errors:return
	var entry:Dictionary=game.bench.r.casefile.get("trials",{}).duplicate()
	expect(entry.has("before") and not entry.before.is_empty(),"recorded controller input failure")
	expect(after==("after" in entry),"paired only after real re-test")
	if after:
		expect(entry.after!=entry.before,"different physical results")
		if saved_readings:expect(saved_readings==entry,"pair survived closing the scene")
		else:saved_readings=entry.duplicate()
	await key(KEY_J)
	await button("Measurements")
	if errors:return
	var chart=game.notes.chart
	await click(chart.global_position+Vector2(105.,chart.TOP+chart.row_h*3.5))
	await frames(19)
	expect(chart.focus_id==3 and "Response" in game.notes.topic.text,"select test")
	expect("motor" in game.notes.interpret.text,"help matches the actual controller")
	expect(entry.before in game.notes.observations.text,"intake readout carried through")
	expect(entry.before in chart.accessibility_description,"spoken reading includes sample")
	if after:
		expect(game.notes.verified.visible and entry.after in game.notes.verified.text,"observable before and after")
		expect(game.notes.chart.accessibility_description.contains("In range"),"after text accessible")
	else:expect(not game.notes.verified.visible,"blank retest stays absent")
	await snap("compare_"+tag)
	print("CHART ",entry," scroll ",game.ui.scroll.get_v_scroll_bar().visible)
	await button("Return to bench")
	expect(game.bench.r.casefile.trials==entry,"read only")

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	await diagnose("opened")
	await read_chart("before",false)
	if errors:return
	await inside("notebook")
	if errors:return
	await verify("retested")
	if errors:return
	await interact("bench")
	await read_chart("after",true)
	if errors:return
	await leave_bench()
	await key(KEY_ESCAPE)
	await button("Save and return")
	expect(game.mode=="title","return to title")
	game.cues.shutdown()
	game.free()
	await frames(4)
	game=Scene.instantiate()
	root.add_child(game)
	await frames(9)
	expect(game.shop.save_path==SAVE and game.save_exists,"private checkpoint")
	await button("Continue")
	await frames(5)
	expect(game.mode=="walk","restore garage")
	if not game.d.carried:
		await interact("shelf")
		await button("01")
	await interact("bench")
	await read_chart("reboot",true)
	await finish()
