extends "res://tests/factory3.gd"
## Hands-on exercise over an existing save. No access to the player's run.
const Cases=preload("res://ui/practice.gd")
var tour:=OS.get_cmdline_user_args().has("--models")
var before:Dictionary
var files:Dictionary

func signatures()->Dictionary:
	var out:={}
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):out[suffix]=FileAccess.get_sha256(SAVE+suffix)
	return out

func leave_bench():
	for i in 6:
		if game.mode!="bench":break
		if i==0 and game.bench.complete():
			await key(KEY_J)
			await button("Measurements")
			await frames(16)
			var chart=game.notes.chart
			expect(chart.data.supply[0].suspect and not chart.data.supply[1].suspect,"before and after")
			expect(not chart.data.load[0] and not chart.data.path[1],"no invented readings")
			await click(Vector2(337,181))
			expect(chart.focus_id==0 and game.notes.topic.text.contains("Supply"),"row selected")
			await snap("06_evidence")
			await button("Return to bench")
		await key(KEY_ESCAPE)
	expect(game.mode=="practice_result","report instead of shop")

func check_data():
	if game.started and game.mode=="walk":
		super.check_data()
		return
	if game.practice.active:
		expect(game.shop.data==game.d and game.d.day==1,"lab active")
		var j:Dictionary=game.shop.job(1)
		expect(Journal.repair_ok(j,game.d.layout),"intact case")
		expect(before==game.practice.saved.campaign,"campaign untouched")
	else:expect(before==game.d and Journal.valid(game.d),"restored lease")
	expect(files==signatures(),"campaign and backup unmodified")

func run():
	tech=true
	folder="res://build/three/practice/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"fixture")
	before=game.d.duplicate(true)
	files=signatures()
	await snap("00_title")
	await button("Practice")
	var lab=game.practice
	expect(game.mode=="practice" and not lab.active,"catalogue")
	await snap("01_browse")
	if tour:
		for k in Cases.DEVICES:
			await button(Catalog.DEVICE[k])
			expect(lab.device==k and lab.stage.mesh.is_inside_tree() and lab.stage.extent>0.,"3D parts "+k)
			await snap("model_"+k)
		var start_yaw:float=lab.stage.yaw
		await click(Vector2(989,337),Vector2(816,390))
		await frames(9)
		expect(absf(lab.stage.yaw-start_yaw+173.*.009)<.05,"rotate model relative to its front")
		mouse(Vector2(953,386),true,MOUSE_BUTTON_RIGHT)
		mouse(active_cursor,false,MOUSE_BUTTON_RIGHT)
		await frames(12)
		expect(lab.stage.upside,"view back")
		await snap("02_turn")
		await button(Catalog.DEVICE.pad)
	await button("Choose a fault")
	await snap("03_faults")
	await button(Diagnosis.Book.title("pad",0))
	await snap("04_plan")
	await button("Begin practice")
	if errors:return
	expect(lab.active and game.mode=="bench" and game.bench.has_tester() and not game.bench.powered,"manual practice")
	await snap("05_practice")
	await diagnose("06_battery")
	await inside("06_battery")
	await verify("06_battery")
	if errors:return
	await snap("07_results")
	check_data()
	expect(lab.summary==1,"count once")
	await button("Repeat case")
	await button("Driver")
	await button("Mode")
	await button("Begin practice")
	expect(game.bench.powered and not game.d.tech and Diagnosis.guided(game.bench.r),"equipped cozy")
	await key(KEY_B)
	await snap("08_kit")
	await key(KEY_ESCAPE)
	await key(KEY_J)
	await snap("09_order")
	await key(KEY_ESCAPE)
	await leave_bench()
	await snap("10_cancel")
	await button("Keep working")
	await leave_bench()
	await button("Restart case")
	await button("Back to faults")
	await button("Back to devices")
	await button("Graphics card")
	await button("Blind case")
	await snap("11_blind")
	await button("Begin practice")
	expect(game.bench.kind()=="gpu" and game.bench.has_tester() and not Diagnosis.guided(game.bench.r),"blind engineering")
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.test(self,"path")
	await snap("12_graphics")
	game.persist()
	check_data()
	await leave_bench()
	await button("Leave practice")
	await key(KEY_ESCAPE)
	expect(game.mode=="play" and not lab.active,"returned to Play")
	await key(KEY_ESCAPE)
	expect(game.mode=="title" and not lab.active,"career menu")
	check_data()
	await button("Continue")
	expect(game.mode=="walk" and game.d.day==8 and game.d.carried==1,"same day, same device")
	await frames(4)
	expect(game.garage.visible,"room restored")
	# Returning to the floor resumes time. Compare the actual jobs, wallet,
	# player growth and save bytes rather than the active clock.
	expect(game.d.jobs==before.jobs and game.d.cents==before.cents and game.d.skill==before.skill and game.d.powered==before.powered,"same live career")
	expect(files==signatures(),"no write on return")
	await finish()
