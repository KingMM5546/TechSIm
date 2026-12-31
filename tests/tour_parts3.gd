extends "res://tests/tour3.gd"
## The same tools, in Practice, with a deliberately selected compound case.
const Gauge=preload("res://ui/contact_meter.gd")
const T=preload("res://bench/teardown.gd")
var original:Dictionary

# Anchor the gallery to the completed memory result. Timing the next
# operation would also depend on how long the guide voice was speaking.
func mouse(p:Vector2,down:bool,idx:=MOUSE_BUTTON_LEFT):
	if down and game.mode=="bench" and is_instance_valid(game.dock) and game.dock.instruments.operating():
		var areas:Dictionary=game.dock.targets()
		if areas.has("dual") and areas.has("record") and areas.record.has_point(p-game.dock.position) and game.dock.available("record"):
			print("Reel PC banks ",snappedf((Engine.get_process_frames()-start_frame)/30.,.01)," ",game.mode)
	super.mouse(p,down,idx)

func turn(id:String,wrong:=false):
	if not errors:await click(target(id))

func check_data():
	if not original:return
	if game.practice.active:
		expect(game.practice.saved.campaign==original,"practice isolation")
		expect(Journal.repair_ok(game.shop.job(1),game.d.layout),"valid repair")
	else:expect(game.d==original,"restored")
	expect(not FileAccess.file_exists(SAVE),"no campaign write")

func first_day():
	original=game.d.duplicate(true)
	await button("Practice")
	await hold(1.25,"choose a model")
	await button(Catalog.DEVICE.keyboard)
	await hold(.9,"keyboard")
	await button(Catalog.DEVICE.radio)
	await hold(.95,"radio")
	await button(Catalog.DEVICE.pc)
	await click(Vector2(963,351),Vector2(795,315))
	await hold(.7,"tower")
	await button("Choose a fault")
	await hold(1.03,"fault library")
	await button("Double   /   "+Diagnosis.Book.title("pc",6))
	await button("Driver")
	await hold(1.48,"contact and overload")
	await button("Begin practice")
	if errors:return
	expect(game.bench.powered and game.bench.kind()=="pc","practice PC")
	await hold(1.31,"tower case")
	await diagnose("PC")
	if errors:return
	await inside("PC")
	if errors:return
	await verify("PC")
	if errors:return
	await hold(3.17,"final report")
	check_data()
	await button("Back to title")
	await hold(.86,"back at title")

func snap(label:String):
	await super.snap(label)
	if errors or label!="PC_tests":return
	await Meter.press(self,"waveform",.43)
	if errors:return
	expect(game.mode=="wavebench","see the two traces")
	if errors:return
	var p=game.ui.modal
	await hold(1.34,"find the missing pulses")
	await click(p.entry.ghost.get_center())
	await hold(1.42,"compare with a nominal return")
	await click(p.ORIGIN[1],p.jack_point(2))
	await hold(2.17,"P1 sag")
	await click(p.ORIGIN[0],p.jack_point(4))
	await hold(2.09,"C1 hot under demand")
	await click(p.entry.exit.get_center())
	await hold(.4,"return to the instruments")
	expect(game.mode=="bench" and not game.bench.r.casefile.before,"scope before the first official reading")

func inspect_front():
	await hold(1.57,"service bays")
	motion(target("td_main"))
	await frames(5)
	await key(KEY_I)
	if errors:return
	expect(game.mode=="examine" and game.exam.id=="td_main","system board")
	await hold(1.42,"system board")
	await button("Low light")
	await click(Vector2(865,380),Vector2(1002,318))
	await hold(1.38,"raking light")
	await button("Even light")
	await button("Return to Parts")
	await hold(.73,"before lift")

func capture_teardown(side:String):
	if errors or side!="reverse":return
	await hold(1.44,"underside")
	motion(target("td_edge"))
	await frames(6)
	await key(KEY_I)
	if errors:return
	expect(game.mode=="examine" and game.exam.id=="td_edge","edge contacts")
	await hold(1.14,"edge contacts")
	await button("Ω")
	await sample_socket()
	await hold(1.85,"high resistance")
	await button("Next part")
	await hold(.43)
	await button("Next part")
	expect(game.exam.id=="td_card","C1 reference")
	await button("Vf")
	await sample_socket()
	await hold(1.51,"junction low")
	await button("Next part")
	await hold(.64)
	await button("Next part")
	await button("Vf")
	await sample_socket()
	await hold(1.69,"spare diode")
	await button("Return to Parts")
	await hold(.69,"repair the card")

func sample_socket():
	if errors:return
	var dial=game.exam.dial
	await click(dial.global_position+Gauge.A,dial.global_position+Gauge.B)
	expect(dial.done,"contact recorded")

func leave_bench():
	if errors:return
	await key(KEY_J)
	await button("Measurements")
	await hold(2.51,"intake and retest")
	await button("Probe log")
	await hold(1.73,"probe log")
	await button("Return to bench")
	for i in 6:
		if game.mode!="bench":break
		await key(KEY_ESCAPE)
	expect(game.mode=="practice_result","practice report")

