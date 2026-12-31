extends "res://tests/fidelity4.gd"
## Live evidence regression around the minimal counterexamples. Every operation
## below enters via the viewport. Fixture data only chooses a ticket.

func _quick_keys():
	await _open("keyboard",6,17,true)
	if errors:return
	await _focus("type")
	await key(KEY_ENTER)
	for code in [KEY_A,KEY_S,KEY_SPACE,KEY_SPACE]:await key(code)
	expect(m.complete and false in m._visited_keys.values(),"typing and clicking share the event counter")
	await key(KEY_SPACE)
	expect(m.selected=="spaceL" and dock.instruments.keyboard_live,"physical retry starts on the left")
	await key(KEY_SPACE)
	expect(m.selected=="spaceR" and m._held_keys.is_empty(),"physical retry releases the right contact")
	await key(KEY_ESCAPE)
	expect(m.complete and not dock.instruments.keyboard_live,"ending capture preserves measured drops")
	await _open("synth",7,14)
	if errors:return
	for id in ["tone0","note0","note24","note12"]:await Route.press(self,id)
	expect(m.complete and not m._visited_keys.note24,"high pitch failed on voice B")
	await Route.press(self,"note24")
	await Route.press(self,"note24")
	expect(m._voice=="A" and m._visited_keys.note24,"the same pitch plays on voice A")
	expect(m.detail.contains("5 presses") and m.detail.contains("2 missed"),"two failed B notes remain counted after voice A recovers the same pitch")
	await snap("alternate_voice")

func _thermal_repeat():
	await _open("pc",7,16)
	if errors:return
	await Route.response(self)
	expect(m._memory_gb[2]==16 and not m._bus_errors and m._memory_errors==13,"bank error isolated to a fully enumerated pair")
	await snap("ram_B")
	await Route.press(self,"idle")
	expect(m._step_id=="idle" and not m.complete,"new ramp holds Record")
	await key(KEY_R)
	expect(m._operating_point=="stress" and m.complete and m._heat==m._junction,"cancel restores the settled test")
	await _open("laptop",1,6,true)
	if errors:return
	await Route.response(self)
	expect(m.complete and m._bus_errors and m._memory_errors==0,"link drop does not accuse a memory bank")
	expect(m.note=="L %d   R %d rpm"%[roundi(m._speed),roundi(m._second_fan)],"both laptop displays use the same fan precision")
	await snap("laptop_bus")

func _signal_repeat():
	await _open("camera",7,4,true)
	if errors:return
	for id in ["finder","focus","capture","review"]:await Route.press(self,id)
	expect(m.complete and m.writes==0 and m.shots==1 and m.camera_fps()==30,"write failure distinguished from preview loss")
	await Route.press(self,"capture")
	expect(m.writes==1 and m.shots==2 and m.detail.contains("1/2"),"camera retains a failed attempt after a successful shot")
	await snap("camera_writes")
	await _open("camera",1,7)
	if errors:return
	await Route.press(self,"finder")
	await frames(5)
	var shutter:=Route.point(self,"capture")
	motion(shutter)
	var source_frame:=floori(m.time*12.)
	var sent:=Time.get_ticks_usec()
	mouse(shutter,true)
	var accepted:=Time.get_ticks_usec()-sent
	expect(m.camera_fps()==12 and m.image_frame==source_frame,"shot samples the actual preview cadence")
	if capture:
		await RenderingServer.frame_post_draw
		print("TRIGGER camera viewport_us=",accepted," post_draw_us=",Time.get_ticks_usec()-sent)
	await key(KEY_ESCAPE)
	mouse(shutter,false)
	expect(not m.shots and not m.writes and not m.caught(0),"abandoned shot rolls back")
	await _open("player",7,7,true)
	if errors:return
	await Route.press(self,"play")
	var initial_hz:int=m.tape_hz
	await frames(9)
	expect(m.reel_angles==Vector2.ZERO and initial_hz!=m.tape_hz,"reduced motion leaves slip telemetry alive")
	await _open("radio",0,7)
	if errors:return
	for i in 3:await Route.press(self,"plus")
	expect(m.caught(0) and m.station<0 and m.fm_mhz()==91.,"step keys reach the requested silent carrier")
	await Route.press(self,"preset1")
	await Route.press(self,"preset2")
	expect(m.complete and m.peak==0.,"a failed receiver can still be logged")
	expect(m.fm_samples==[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO] and m.detail.contains("0 RF"),"dead stations retain no RF")
	await snap("radio_no_lock")
	await _open("reader",0,3,true)
	if errors:return
	await Route.response(self)
	expect(m.complete and m.page_steps==[1,0,1],"only the printed forward key failed")
	await snap("page_key")
	await _open("router",0,5,true)
	if errors:return
	await Route.response(self)
	var before:Array=m.range_replies.duplicate()
	expect(before[0]==10 and before[1]<10 and before[2]==0,"rail retains the range curve")
	expect(dock.instruments.deck.driver._pieces.mark2.text=="FAR  0","retained measurement reached physical rail")
	await snap("range_loss")
	await Route.press(self,"list")
	await Route.press(self,"response")
	var c:=Route.point(self,"range")
	motion(c)
	mouse(c,true)
	expect(m.caught(1),"valid middle point")
	await key(KEY_ESCAPE)
	mouse(c,false)
	expect(m.range_replies==[-1,-1,-1] and not m.seen,"abandoned range sweep restores labels")

func _analog():
	await _open("mouse",7,5)
	if errors:return
	var c:=Route.point(self,"track")
	var s:=Route.span(self,"track")
	var aim:=c+s*Vector2(1.4,.2275)
	await Route.path(self,[c,aim])
	expect(m.caught(4) and m._tracking.distance_to(Vector2.RIGHT)<.17,"cursor inside ring after compensating for drift")
	expect(not m._attempts.track,"compensation cannot hide tracking error")
	for device in ["handheld","arcade"]:
		await _open(device,7,3,true)
		if errors:return
		await Route.response(self)
		var failed:="right_gate_0" if device=="handheld" else "joystick_gate_7"
		expect(m.complete and not m._attempts.get(failed,true),"measured failed gate retained")
		expect(m._attempts.values().count(false)==1,"other axes respond")
		await snap(device+"_gates")

func run():
	path=evidence_dir
	DirAccess.make_dir_recursive_absolute(path)
	await _quick_keys()
	if errors:return
	await _thermal_repeat()
	if errors:return
	await _signal_repeat()
	if errors:return
	await _analog()
	if errors:return
	await super.run()
