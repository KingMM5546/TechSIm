extends "res://tests/live4.gd"
## Per-pitch fault marks, per-actuation counts and the reference pad are independent.
const Evidence=preload("res://ui/meters/sample_log.gd")

func _abort(id:String):
	var p:=Route.point(self,id)
	motion(p)
	mouse(p,true)
	await frames(1)
	await key(KEY_ESCAPE)
	mouse(p,false)
	await frames(1)

func _repeat(v:int):
	context="Repeated notes "+str(v)
	await setup("synth",maxi(0,v),v<0)
	await Route.press(self,"connect")
	if b.wide and v<0:await Route.press(self,"isolate")
	await Route.press(self,"response")
	if errors:return
	var m=dock.instruments.meter
	await _abort("tone0")
	expect(not m.caught(3) and not m._reference_returned,"backing out cannot leave a tone reading")
	await Route.press(self,"tone0")
	var reference:bool=m._attempts.tone0
	var sends:=[]
	for id in ["note0","note0","note0","note0","note0","note0","note12","note24"]:
		await Route.press(self,id)
		if errors:return
		sends.append(m._visited_keys[id])
	if v==7:expect(sends==[true,false,true,false,true,false,true,false],"failed second voice")
	if v<0:expect(not sends.has(false) and reference,"fixed keys and test tone")
	var report:="8 presses   ·   %d missed"%sends.count(false)
	var record:=report
	if sends.has(false):
		var lost_a:=0
		for i in range(0,sends.size(),2):lost_a+=int(not sends[i])
		record+=" (A %d, B %d)"%[lost_a,sends.count(false)-lost_a]
	record+="   ·   Tone "+("OK" if reference else "silent")
	expect(m.detail==report and Evidence.take(m)==record,"note count is based on actual attempts")
	expect(dock.available("record"),"eligible for written report")
	await _abort("note0")
	expect(m.detail==report and Evidence.take(m)==record,"abort restores last accepted report")
	await Route.press(self,"tone0")
	expect(Evidence.take(m)==record,"more reference checks do not add note presses")
	if v in [7,-1]:await snap("repeat_synth_"+str(v))
	await Route.press(self,"record")
	var phase:="after" if v<0 else "before"
	expect(b.r.casefile.trials[phase]==record,"saved report matches the instrument")
	print("Lark ",v," ",record)

func _check_keyboard(m,contacts:int,misses:int,held:int):
	var noun:="contact" if contacts==1 else "contacts"
	var shown:="%d %s · %d missed · %d held"%[contacts,noun,misses,held]
	expect(m.detail==shown,"show distinct contacts regardless of Space goals, expected "+shown)
	if errors:return
	var missed:=0
	for id in m._keys:
		if m.missed_contact(id):missed+=1
	expect(missed==misses,"one persistent mark for every contact that missed")
	if m.complete:
		expect(m.detail==Evidence.take(m).replace("   ·   "," · "),"sample matches the instrument")

func _contacts():
	context="Repeated keyboard contacts"
	await setup("keyboard",7)
	for id in ["connect","response","type"]:await Route.press(self,id)
	var m=dock.instruments.meter
	_check_keyboard(m,0,0,0)
	if errors:return
	for k in [KEY_SPACE,KEY_SPACE,KEY_A,KEY_Q,KEY_A,KEY_A,KEY_A,KEY_A]:await key(k)
	await key(KEY_ESCAPE)
	expect(m._events==8 and m._visited_keys.size()==4,"four distinct contacts in eight presses")
	expect(Evidence.take(m)=="4 contacts   ·   2 missed   ·   0 held","two unique contacts have missed a return")
	_check_keyboard(m,4,2,0)
	if errors:return
	expect(m.missed_contact("keyA") and m._visited_keys.keyA,"a successful repeat keeps the earlier miss marked")
	await snap("keyboard_repeat")
	await Route.press(self,"type")
	for k in [KEY_W,KEY_E,KEY_R,KEY_T,KEY_Y,KEY_U,KEY_I,KEY_O,KEY_P]:await key(k)
	await key(KEY_ESCAPE)
	_check_keyboard(m,13,6,0)
	if errors:return
	expect(is_equal_approx(m.progress,1.) and m.complete,"a longer test still meets the four goals")
	await snap("keyboard_thirteen")
	await _abort("keyK")
	_check_keyboard(m,13,6,0)
	if errors:return
	await Route.press(self,"record")
	expect(b.r.casefile.trials.before=="13 contacts   ·   6 missed   ·   0 held","one saved entry for all thirteen contacts")

func _goals():
	context="Additional contacts before the Space checks"
	await setup("keyboard",0,true)
	for id in ["connect","isolate","response","type"]:await Route.press(self,id)
	var m=dock.instruments.meter
	await key(KEY_F)
	_check_keyboard(m,1,0,0)
	expect("different letter" in m.keyboard_prompt(true) and "twice" in m.keyboard_prompt(true),"both goals update after a first letter")
	if errors:return
	for k in [KEY_D,KEY_S,KEY_A,KEY_G,KEY_H,KEY_J,KEY_K]:await key(k)
	_check_keyboard(m,8,0,0)
	expect(is_equal_approx(m.progress,.5) and not m.complete and not dock.available("record"),"letters cannot stand in for the Space contacts")
	expect(m.keyboard_prompt(true)=="Tap Space twice. Esc ends typing." and m.hint=="Press both ends of Space.","only Space is left")
	await snap("keyboard_letters")
	await key(KEY_SPACE)
	_check_keyboard(m,9,0,0)
	expect(is_equal_approx(m.progress,.75) and not m.complete,"one Space contact still required")
	expect("again" in m.keyboard_prompt(true) and "right end" in m.hint,"guide matches remaining side")
	await key(KEY_SPACE)
	await key(KEY_ESCAPE)
	_check_keyboard(m,10,0,0)
	expect(m.complete and dock.available("record"),"all goals met")
	await snap("keyboard_repaired")
	if errors:return
	await setup("keyboard",0)
	for id in ["connect","response","type"]:await Route.press(self,id)
	m=dock.instruments.meter
	for k in [KEY_SPACE,KEY_SPACE,KEY_Q,KEY_W]:await key(k)
	await key(KEY_ESCAPE)
	_check_keyboard(m,4,0,1)
	expect(m._sticky_space(),"held and missed are different results")
	await snap("keyboard_held")

func _only_letters():
	context="Only letters meet the letter comparison"
	await setup("keyboard",0)
	for id in ["connect","response","type"]:await Route.press(self,id)
	var m=dock.instruments.meter
	for k in [KEY_1,KEY_2,KEY_SPACE,KEY_SPACE]:await key(k)
	_check_keyboard(m,4,0,1)
	expect(not m.complete and not dock.available("record"),"digits cannot prove that letters work")
	expect(is_equal_approx(m.progress,.5) and m.hint=="Try two letters.","two ends tested, still need letters")
	if errors:return
	await key(KEY_ESCAPE)
	for id in ["keyShift","key↑","key;"]:await Route.press(self,id)
	_check_keyboard(m,7,0,1)
	expect(not m.complete and m.hint=="Try two letters.","modifier, arrow and punctuation are optional")
	await Route.press(self,"keyZ")
	await Route.press(self,"keyZ")
	_check_keyboard(m,8,0,1)
	expect(not m.complete and not dock.available("record") and m.hint=="Try a different letter.","two distinct letters required")
	await Route.press(self,"type")
	await key(KEY_A)
	await key(KEY_ESCAPE)
	_check_keyboard(m,9,0,1)
	expect(m.complete and dock.available("record"),"both input methods qualify letters")
	expect(m.detail==Evidence.take(m).replace("   ·   "," · "),"optional contacts remain on the report")
	await snap("keyboard_optional")

func _edge(k:int,down:bool):
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	root.push_input(ev,true)

func _drop_chord(left:int,right:int):
	await key(KEY_ESCAPE)
	_edge(left,false)
	_edge(right,false)
	await frames(2)

func _typed_chords():
	context="Esc before either key is released"
	await setup("keyboard",7)
	for id in ["connect","response","type"]:await Route.press(self,id)
	var m=dock.instruments.meter
	await key(KEY_A)
	_edge(KEY_D,true)
	_edge(KEY_F,true)
	_check_keyboard(m,3,2,0)
	await _drop_chord(KEY_D,KEY_F)
	_check_keyboard(m,1,0,0)
	await Route.press(self,"type")
	await key(KEY_S)
	await key(KEY_SPACE)
	_edge(KEY_D,true)
	_edge(KEY_F,true)
	await _drop_chord(KEY_D,KEY_F)
	await Route.press(self,"type")
	await key(KEY_SPACE)
	await key(KEY_ESCAPE)
	expect(m.complete and m._events==4 and m.missed_count()==2,"abandoned chords cannot consume the dropped pair")
	if errors:return
	_check_keyboard(m,4,2,0)
	expect(not m._visited_keys.has("keyF") and not m._visited_keys.has("keyD"),"only completed keys reported")
	await snap("keyboard_retried")

	context="A held signal under an unresponsive second key"
	await setup("keyboard",7)
	for id in ["connect","response","type"]:await Route.press(self,id)
	m=dock.instruments.meter
	_edge(KEY_A,true)
	_edge(KEY_S,true)
	expect(m._channel.x>.7,"one responding key holds the line high")
	_check_keyboard(m,2,1,1)
	await frames(4)
	await snap("keyboard_chord")
	_edge(KEY_S,false)
	expect(m._channel.x>.7,"a silent release cannot clear the other key")
	await key(KEY_ESCAPE)
	_edge(KEY_A,false)
	_check_keyboard(m,1,1,0)
	expect(is_zero_approx(m._channel.x) and not m._visited_keys.has("keyA"),"cancel clears the line but keeps released S")
	for id in ["spaceL","keyF","spaceR"]:await Route.press(self,id)
	_check_keyboard(m,4,2,0)
	expect(m.complete,"the three next presses and the surviving contact make a cycle")
	if errors:return

	context="Released contacts survive holes in a chord"
	await setup("keyboard",7)
	for id in ["connect","response","type"]:await Route.press(self,id)
	m=dock.instruments.meter
	await key(KEY_A)
	_edge(KEY_D,true)
	_edge(KEY_F,true)
	await key(KEY_S)
	await _drop_chord(KEY_D,KEY_F)
	await Route.press(self,"type")
	await key(KEY_SPACE)
	_edge(KEY_J,true)
	_edge(KEY_K,true)
	await key(KEY_SPACE)
	await _drop_chord(KEY_J,KEY_K)
	_check_keyboard(m,4,0,0)
	expect(not dock.available("record") and not m.complete and m.progress<1. and "3" in m.hint,"interrupted timings need a new sample")
	await snap("keyboard_interrupted")
	if errors:return
	await Route.press(self,"type")
	for k in [KEY_A,KEY_S,KEY_W]:await key(k)
	_check_keyboard(m,5,2,0)
	expect(m.complete and dock.available("record"),"observed the drop before recording")
	_edge(KEY_E,true)
	await key(KEY_A)
	await key(KEY_ESCAPE)
	_edge(KEY_E,false)
	expect(m.complete and not m._visited_keys.has("keyE"),"later interruption does not invalidate completed sample")
	await snap("keyboard_recovered")

func run():
	for v in [7,0,-1,4,1,6,2,3,5]:
		await _repeat(v)
		if errors:return
	await _contacts()
	if errors:return
	await _goals()
	if errors:return
	await _typed_chords()
	if errors:return
	await _only_letters()
	if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames(3)
	print("PASS repeated controls ",count," checks, ",captures," captures")
	quit()
