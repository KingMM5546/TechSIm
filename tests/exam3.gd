extends "res://tests/build3.gd"
## Full intake through payment with an optional inspection on both faces.
const Notes=preload("res://bench/part_notes.gd")
const T=preload("res://bench/teardown.gd")
const Gauge=preload("res://ui/contact_meter.gd")
const Spot=preload("res://bench/spot.gd")

func select_case():
	game.d.visits[0].variant=6
	game.persist()

func sweep(reverse:=false):
	var dial=game.exam.dial
	var a:Vector2=dial.global_position+Gauge.A
	var b:Vector2=dial.global_position+Gauge.B
	await click(b,a) if reverse else await click(a,b)
	await frames(3)

func inspect_front():
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	var prev:Dictionary=r.duplicate(true)
	motion(target("td_main"))
	await frames(2)
	await key(KEY_I)
	var exam=game.exam
	expect(game.mode=="examine" and exam.id=="td_main","hover over board")
	if errors:return
	await frames(9)
	await snap("01_front")
	await button("Low light")
	motion(Vector2(1132,304))
	await frames(5)
	expect(exam.stage.dimmed and exam.stage.pieces>0,"oblique light")
	var point:=Vector2(948,318)
	var rot:float=exam.stage.yaw
	await click(point,point+Vector2(118,67))
	expect(exam.stage.yaw>rot+.81,"turn real model")
	mouse(point,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(point,false,MOUSE_BUTTON_WHEEL_UP)
	expect(exam.stage.scale_factor>1.1,"zoom")
	motion(point)
	mouse(point,true,MOUSE_BUTTON_RIGHT)
	motion(point+Vector2(-85,53),MOUSE_BUTTON_MASK_RIGHT)
	mouse(active_cursor,false,MOUSE_BUTTON_RIGHT)
	expect(exam.stage.pan.length()>55. and not exam.stage.upside,"pan")
	await frames(9)
	await snap("02_raking")
	await button("Fit in view")
	expect(exam.stage.pan==Vector2.ZERO and exam.stage.scale_factor==1.,"fit")
	await button("Flip over")
	expect(exam.stage.upside,"flip over")
	await button("Next part")
	expect(exam.id=="td_wire","separate loom")
	await key(KEY_RIGHT)
	expect(exam.id=="battery","pack")
	await key(KEY_LEFT)
	expect(exam.id=="td_wire","loom")
	await key(KEY_I)
	expect(game.mode=="bench" and b.parts and prev==r,"inspection left repair intact")
	motion(target("motor_l"))
	await frames()
	await key(KEY_I)
	expect(exam.id=="motor_l","hover opens own part")
	if errors:return
	await sweep()
	expect(not r.casefile.has("spots") and not exam.dial.done,"select range first")
	await button("Vf")
	await sweep()
	expect(not r.casefile.has("spots") and exam.dial.meter=="RANGE","wrong range no record")
	await button("Ω")
	await sweep(true)
	expect(exam.dial.done and r.casefile.spots.motor_l==["0.14","0.14"],"resistance both ways")
	await frames(8)
	await snap("03_motor")
	await button("Return to Parts")
	check_data()

func capture_teardown(view:String):
	if errors:return
	var r:Dictionary=game.bench.r
	var exam=game.exam
	if view=="vacant":
		motion(target("td_main"))
		await frames(2)
		await key(KEY_I)
		expect(exam.id=="td_main" and T.is_out(r,"td_card"),"empty card connector")
		await frames(10)
		await snap("08_vacant")
		await key(KEY_ESCAPE)
		return
	if view!="reverse":return
	motion(target("td_edge"))
	await frames(3)
	await key(KEY_I)
	expect(exam.id=="td_edge","focus the fingers")
	if errors:return
	if exam.low:await button("Even light")
	await button("Ω")
	await sweep()
	var actual:Array=T.probe(r,"td_edge")
	expect(exam.dial.done and exam.dial.caution and r.casefile.spots.td_edge==[actual[0],actual[0]],"edge high")
	await snap("04_contact")
	await button("Previous part")
	await frames(10)
	await snap("05_reverse")
	await key(KEY_ESCAPE)
	motion(target("td_card"))
	await frames(3)
	await key(KEY_I)
	expect(exam.id=="td_card","C1")
	if errors:return
	await button("Vf")
	await sweep(true)
	expect(exam.dial.meter=="REVERSE" and not r.casefile.spots.has("td_card"),"polarity")
	await sweep()
	expect(exam.dial.meter=="0.08 V" and r.casefile.spots.td_card==["0.08","0.08"],"C1 actual")
	await snap("06_interface")
	await button("Next part")
	expect(exam.id=="td_link","L1")
	await button("Next part")
	expect(exam.id=="td_new_card","compare spare")
	await button("Vf")
	await sweep()
	expect(exam.dial.meter=="0.63 V" and r.casefile.spots.td_new_card==["0.63","0.63"],"C1 comparison")
	await snap("07_reference")
	expect(r.casefile.mistakes==0 and not r.teardown.work,"fixture does not discharge a repair")
	await button("Return to Parts")
	check_data()

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	folder="res://build/three/exam/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await service("dual")
	if errors:return
	await collect("09")
	expect(game.d.last.variant==6 and game.d.last.mistakes==0,"same payment with optional sampling")
	await finish()
