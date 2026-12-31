extends "res://bench/bench_test.gd"
## Keyboard-only ARC route, assist, physical remaps, replay, interrupted
## gestures and repeated input. The fixture uses actual viewport events.
const Bindings=preload("res://ui/bindings.gd")

func enter_test(id:String):
	check(b.next_check()==id,"expected test "+id)
	key(KEY_ENTER)
	dock._process(2.)

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	var map:Dictionary={}
	for pair in [[KEY_G,KEY_P],[KEY_1,KEY_7],[KEY_2,KEY_8],[KEY_3,KEY_9],[KEY_C,KEY_V]]:
		check_map(Bindings.assign(map,pair[0],pair[1]).is_empty(),"remap available")
	check_map(Bindings.valid(map),"valid remap")
	b=B.new()
	b.bindings=map
	b.assist=true
	root.add_child(b)
	var r:=B.new_repair()
	b.start(r,B.new_layout(),true,false,{},false)
	b.changed.connect(commit)
	b.feedback.connect(receive)
	attach_dock()
	check(b.hud().action=="P","mapped tester instruction")
	key(KEY_G)
	check(not b.dock_open,"previous key disconnected")
	key(KEY_P)
	dock._process(.25)
	enter_test("connect")
	key(KEY_ENTER)
	dock._process(.1)
	dock.frozen=true
	b.set_active(false)
	dock._process(3.)
	check(not b.testing and r.stage=="diagnose","overlay invalidates pending observations")
	b.set_active(true)
	dock.frozen=false
	enter_test("power")
	check(r.stage=="loosen" and b.hud().action=="7","mapped driver instruction")
	key(KEY_7)
	check(b.tool=="driver" and b.hud().tool_key=="7","mapped held driver")
	for i in 8: key(KEY_ENTER)
	check(r.turns==[0,0,0,0] and b.hud().action=="8","keyboard loosening")
	key(KEY_8)
	key(KEY_ENTER)
	check(r.stage=="inside" and b.hud().action=="V","scope prompt remapped")
	key(KEY_V)
	check(b.view=="scope" and b.hud().action=="9","scope entered")
	key(KEY_9)
	key(KEY_ENTER)
	check(r.connected,"keyboard plug")
	key(KEY_8)
	key(KEY_ENTER)
	check(r.routed,"keyboard guide")
	key(KEY_T)
	key(KEY_SPACE)
	key(KEY_ENTER)
	check(r.stage=="tighten","cover placed")
	key(KEY_7)
	for i in 4:
		key(KEY_ENTER)
		check(b.selected>=0,"selected a screw")
		key(KEY_ENTER)
		key(KEY_ENTER)
	check(r.stage=="test" and r.turns==[2,2,2,2],"keyboard reassembly")
	key(KEY_P)
	dock._process(.25)
	for id in ["connect","power","left","right","dpad","buttons","led","done"]:
		enter_test(id)
	check(b.complete() and not b.dock_open,"all keyboard checks")
	key(KEY_U)
	check(not r.tested and r.checks.is_empty(),"keyboard rework")
	key(KEY_H)
	check(not b.lesson.showing(b),"coach toggle off")
	key(KEY_H)
	check(b.lesson.showing(b),"coach replay")
	print("Assistance checks ",passes,", failure ",fail,", commits ",commit_count)
	hud.free()
	b.free()
	quit(1 if fail else 0)

func check_map(ok:bool,label:String):
	if not ok:
		fail=true
		print("FAIL ",label)
	else: passes+=1
