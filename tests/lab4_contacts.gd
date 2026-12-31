extends "res://tests/practice3.gd"
## Run a real blind-safe practice ticket to the point where the module
## fixture appears, then use the two probes on the rendered mesh.
const Card=preload("res://ui/study.gd")
const Spot=preload("res://bench/spot.gd")

func snap(label:String):
	if game.mode=="lesson":
		await key(KEY_F3)
		await frames(12)
		var bounds:Rect2=game.guide_voice._region
		expect(bounds.has_area(),"lesson caption shown")
		for item in game.ui.modal.get_children():
			if item is Card:
				expect(not item.get_global_rect().intersects(bounds),"captions clear the illustration and controls")
	await super.snap(label)

func point(n:int)->Vector2:
	var q=game.exam.probes
	return q.global_position+q.handles[n]

func focus_part(id:String):
	# The board settles for 0.293 seconds after it is lifted. Choose a
	# point on its final pose and verify the actual ray immediately.
	var b=game.bench
	var initial:=target(id)
	await frames(12)
	var p:=target(id)
	motion(p)
	await frames(2)
	print("Pick ",id," initial ",initial," settled ",p," cursor ",b.cursor," hit ",b.at(b.cursor)," hover ",b.hover)
	expect(b.hover==id and b.at(b.cursor)==id,"pointer is on "+id)
	if errors:return
	await key(KEY_I)
	await frames(12)
	expect(game.mode=="examine" and game.exam.id==id,"inspect "+id+" got "+game.exam.id)
	expect(not game.ui.scroll.get_v_scroll_bar().visible,"all controls on screen "+id)

func reverse_tab():
	var e:=InputEventKey.new()
	e.keycode=KEY_TAB
	e.physical_keycode=KEY_TAB
	e.shift_pressed=true
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await frames(2)

func sample(n:int,m:int):
	var q=game.exam.probes
	expect(not q.clipped and point(0).distance_to(point(1))>46.,"two reachable contacts "+game.exam.id)
	if errors:return
	await click(point(n),point(m))
	await frames(2)

func inspect_front():
	if errors:return
	var r:Dictionary=game.bench.r
	var exam=game.exam
	await focus_part("td_main")
	await snap("01_main")
	await button("Next part")
	expect(exam.id=="td_wire","inspect J1")
	await frames(12)
	await button("Ω")
	await snap("02_plug")
	var board:=r.duplicate(true)
	await click(point(0))
	expect(exam.probes.armed==0 and r==board,"one tap never measures")
	await click(point(0))
	expect(exam.probes.armed==-1 and r==board,"cancel with second tap")
	await click(point(1),point(1)+Vector2(-66,81))
	expect(exam.probes.armed==-1 and r==board,"miss preserves probe log")
	if errors:return
	await click(point(0))
	await click(point(1))
	expect(exam.dial.done and r.casefile.get("spots",{}).has("td_wire"),"two taps measure")
	await snap("03_plug_touched")
	await key(KEY_ESCAPE)
	await focus_part("motor_l")
	await button("Vf")
	await sample(0,1)
	expect(not r.casefile.spots.has("motor_l") and exam.dial.meter=="RANGE","wrong range is recoverable")
	await button("Ω")
	await frames(11)
	await snap("04_motor")
	var original:=point(0)
	await click(Vector2(973,244),Vector2(1006,274))
	await frames(11)
	expect(point(0).distance_to(original)>4.,"probe follows turntable")
	await sample(1,0)
	expect(exam.dial.done and r.casefile.spots.get("motor_l",[])==["0.14","0.14"],"reverse resistance")
	await snap("05_motor_live")
	await button("Return to Parts")
	check_data()

func capture_teardown(view:String):
	if errors or view!="reverse":return
	var r:Dictionary=game.bench.r
	var exam=game.exam
	await focus_part("td_edge")
	await button("Ω")
	await frames(12)
	await snap("06_p1")
	await sample(0,1)
	expect(exam.dial.done and exam.dial.caution,"P1 restriction")
	await snap("07_p1_saved")
	await key(KEY_ESCAPE)
	await focus_part("td_card")
	await button("Vf")
	await sample(1,0)
	expect(exam.dial.meter=="REVERSE" and not r.casefile.spots.has("td_card"),"polarity check")
	await snap("08_c1_reverse")
	await sample(0,1)
	expect(exam.dial.done and exam.dial.meter=="0.08 V","C1 reading")
	await snap("09_c1_saved")
	await button("Next part")
	await frames(12)
	expect(exam.id=="td_link","L1")
	await button("Ω")
	await key(KEY_TAB)
	expect(exam.probes.has_focus(),"keyboard access to meter")
	if errors:return
	var saved:Dictionary=game.bindings.duplicate()
	game.bindings={KEY_I:KEY_DOWN}
	game.apply_preferences()
	await key(KEY_DOWN)
	expect(game.mode=="examine" and is_instance_valid(exam.probes) and exam.probes.key_tip==1,"contact B takes priority over remapped Inspect")
	if errors:return
	await key(KEY_UP)
	expect(exam.probes.key_tip==0,"keyboard back to A")
	game.bindings={KEY_I:KEY_SPACE,KEY_SPACE:KEY_I}
	game.apply_preferences()
	await key(KEY_SPACE)
	expect(game.mode=="examine" and is_instance_valid(exam.probes) and exam.probes.armed==0,"focused Space wins over remapped Inspect")
	if errors:return
	game.bindings=saved
	game.apply_preferences()
	await key(KEY_ENTER)
	expect(exam.dial.done and exam.dial.meter=="0.09 Ω","keyboard A then B")
	await snap("10_link_keyboard")
	await key(KEY_TAB)
	expect(exam.ranges.Vf.has_focus(),"other meter range remains keyboard reachable")
	await key(KEY_ENTER)
	expect(exam.dial.mode=="Vf","switch range by keyboard")
	await reverse_tab()
	expect(exam.fit_button.has_focus(),"reverse focus can leave either meter range")
	game.bindings={KEY_I:KEY_RIGHT}
	game.apply_preferences()
	await key(KEY_RIGHT)
	await frames(12)
	expect(game.mode=="examine" and exam.id=="td_new_card","next part takes priority over rebound Inspect")
	game.bindings=saved
	game.apply_preferences()
	if errors:return
	await button("Vf")
	await sample(0,1)
	expect(exam.dial.meter=="0.63 V","healthy spare")
	expect(r.casefile.mistakes==0 and not r.teardown.work,"observations leave the repair untouched")
	await snap("11_spare")
	await button("Return to Parts")
	check_data()

func run():
	tech=true
	folder="res://build/four/lab4/probes/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"fixture")
	before=game.d.duplicate(true)
	files=signatures()
	await button("Practice")
	await button("Choose a fault")
	await button("Double   /   "+Diagnosis.Book.title("pad",6))
	await button("Begin practice")
	if errors:return
	await diagnose("00")
	await key(KEY_J)
	await button("My notes")
	await frames(13)
	var bounds:Rect2=game.guide_voice._region
	expect(not game.notebook.chart.get_global_rect().intersects(bounds),"notes caption clears chart")
	await snap("00_pencil")
	await key(KEY_ESCAPE)
	await button("Return to bench")
	await inside("00")
	if errors:return
	expect(game.bench.r.stage=="test","reassembled")
	check_data()
	await leave_bench()
	await button("Leave practice")
	await button("Back to title")
	check_data()
	await finish()
