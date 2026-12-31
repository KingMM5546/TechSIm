extends "res://tests/fidelity4.gd"
## Mounted instruments only. All controls, including held keys and Esc, pass
## through the viewport. The fixture selects the ticket and reads the result.
var misses:=PackedStringArray()

func _edge(code:int,down:bool,echo:=false,ctrl:=false):
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	event.echo=echo
	event.ctrl_pressed=ctrl
	root.push_input(event,true)

func _observe(ok:bool,message:String):
	count+=1
	if not ok:misses.append(context+" "+message)

func _trace(action:String,sent:int):
	var handled:=Time.get_ticks_usec()-sent
	var frame:=Engine.get_process_frames()
	var drawn:=-1
	if capture:
		await RenderingServer.frame_post_draw
		drawn=Time.get_ticks_usec()-sent
	print("INPUT ",context," ",action," tick=",frame," dispatched_us=",handled," frame_post_draw_us=",drawn,
		" record=",dock.available("record")," observed=",m.note," progress=",m.detail," prompt=",m.hint)

func _keyboard_edges():
	await _open("keyboard",0,15)
	if errors:return
	await Route.press(self,"type")
	for k in [KEY_SPACE,KEY_SPACE,KEY_A,KEY_A]:await key(k)
	expect(not dock.available("record"),"one repeated letter cannot count twice")
	_edge(KEY_S,true)
	_edge(KEY_S,true,true)
	expect(not dock.available("record"),"a held key cannot be logged")
	var sent:=Time.get_ticks_usec()
	_edge(KEY_ESCAPE,true)
	await _trace("cancel last letter",sent)
	_edge(KEY_ESCAPE,false)
	_edge(KEY_S,false)
	_observe(not dock.instruments.keyboard_live and not dock.available("record"),"Esc cannot finish a held letter")
	_observe("keyS" not in m._visited_keys and "keyS" not in m._attempts,"interrupted letter left no evidence")
	await snap("keys_interrupted")
	await Route.press(self,"record")
	expect(not b.r.casefile.has("trials") and b.r.casefile.before.is_empty(),"disabled Record refuses an interrupted pair")
	await Route.press(self,"type")
	_edge(KEY_S,false)
	_observe(not dock.available("record"),"orphan release ignored")
	_edge(KEY_S,true)
	sent=Time.get_ticks_usec()
	_edge(KEY_S,false)
	await _trace("actual release",sent)
	expect(dock.available("record") and m.detail.ends_with("1 held"),"stuck switch remains observable after a real release")
	await key(KEY_ESCAPE)
	await snap("keys_stuck")
	expect(b.r.casefile.before.is_empty(),"nothing written without Record")
	await Route.press(self,"record")
	expect(b.r.casefile.before=={"response":true},"record sticky response")
	var receipt:String=b.r.casefile.get("trials",{}).get("before","")
	expect(receipt.begins_with("4 contacts") and receipt.ends_with("1 held"),"receipt counts completed contacts and sticky output")
	await _open("keyboard",2,12,true)
	if errors:return
	await Route.press(self,"type")
	for k in [KEY_A,KEY_S,KEY_SPACE]:await key(k)
	_edge(KEY_SPACE,true)
	await key(KEY_ESCAPE)
	_edge(KEY_SPACE,false)
	_observe(not dock.available("record") and not m.caught(1),"abandoned second Space contact does not count")
	await Route.press(self,"type")
	await key(KEY_SPACE)
	_observe(m.selected=="spaceR","retry addresses unfinished side")
	expect(dock.available("record") and not true in m._visited_keys.values(),"silent hardware still records real pairs")

func _chords():
	await _open("keyboard",7,7)
	if errors:return
	await Route.press(self,"type")
	_edge(KEY_A,true)
	_edge(KEY_S,true)
	_edge(KEY_S,false,false,true)
	expect(m._held_keys.keys()==["keyA"] and m._visited_keys.keys()==["keyS"],"Ctrl during release does not strand a key")
	await Route.press(self,"keyA")
	expect(not m._visited_keys.has("keyA") and m._held_keys.has("keyA"),"click cannot release typed key")
	await key(KEY_ESCAPE)
	_edge(KEY_A,false)
	expect(m._held_keys.is_empty() and m._visited_keys.keys()==["keyS"],"only the completed pair survives chord interruption")
	for id in ["spaceL","keyF"]:await Route.press(self,id)
	var right:=Route.point(self,"spaceR")
	motion(right)
	mouse(right,true)
	await key(KEY_ESCAPE)
	mouse(right,false)
	expect(not dock.available("record") and not m.caught(1),"pointer interruption also rolls back")
	await Route.press(self,"spaceR")
	expect(dock.available("record") and m.detail.contains("missed"),"mixed input keeps missing responses")
	await _open("synth",7,7)
	if errors:return
	for id in ["tone0","note0","note24","note12"]:await Route.press(self,id)
	expect(dock.available("record") and m._visited_keys.note0 and not m._visited_keys.note24,"shared key handling preserves synth voice loss")

func _tablet_edges():
	await _open("tablet",0,3)
	if errors:return
	var p:=Route.point(self,"canvas")
	var s:=Route.span(self,"canvas")
	var a:=p-s*Vector2(.43,0.)
	var c:=p+s*Vector2(.43,0.)
	motion(a)
	mouse(a,true)
	motion(c,MOUSE_BUTTON_MASK_LEFT)
	expect(m.hint.begins_with("Keep drawing") and not dock.available("record"),"while down, extend the stroke")
	var sent:=Time.get_ticks_usec()
	mouse(c,false)
	await _trace("flat pen lift",sent)
	_observe(m.hint.contains("new") and m.hint.contains("angled") and not m.hint.contains("Keep drawing"),"request a new angled stroke after lift")
	expect(not dock.available("record") and m.seen==7,"all bands alone do not qualify")
	await snap("tablet_flat")
	motion(a)
	mouse(a,true)
	motion(c+s*Vector2(0.,.23),MOUSE_BUTTON_MASK_LEFT)
	await key(KEY_ESCAPE)
	mouse(active_cursor,false)
	expect(m.hint.contains("new") and not dock.available("record"),"aborted retry restores pen-up instruction")
	await Route.path(self,[a,a+s*Vector2(0.,.22)])
	expect(not dock.available("record") and m.seen==1,"separate strokes do not combine")
	motion(a)
	mouse(a,true)
	motion(p+s*Vector2(0.,.11),MOUSE_BUTTON_MASK_LEFT)
	mouse(c+s*Vector2(0.,.22),false)
	expect(dock.available("record") and m._lost==1,"one diagonal reveals the faulty strip")
	await snap("tablet_diagonal")
	await Route.press(self,"record")
	expect(b.r.casefile.before=={"response":true},"log only the corrected stroke")
	expect("1 gap" in b.r.casefile.get("trials",{}).get("before",""),"diagonal receipt includes the measured gap")

func _mouse_edges(v:int):
	await _open("mouse",v,5,v==2)
	if errors:return
	for id in ["mouseL","mouseR"]:await Route.press(self,id)
	var wheel:=Route.point(self,"wheel")
	for direction in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		for step in 4:mouse(wheel,true,direction)
	expect(m.enough(4) and not m.caught(4),"switch and encoder checks alone")
	var center:=Route.point(self,"track")
	var size:=Route.span(self,"track")
	var end:=center+size*Vector2(1.4,0.)
	var driver=dock.instruments.deck.driver
	if v==7:
		await snap("mouse_ready")
		var compensated:=end+Vector2(0.,size.y*1.75*.26)
		await Route.path(self,[center,compensated])
		expect(not m.caught(4) and m._tracking.distance_to(Vector2.RIGHT)<.02,"steering only the bad sensor into the ring cannot qualify")
		_observe(m.note.to_lower().contains("palm"),"retry message identifies the physical palm")
	motion(center)
	mouse(center,true)
	for i in range(1,12):motion(center.lerp(end,i/12.),MOUSE_BUTTON_MASK_LEFT)
	var sent:=Time.get_ticks_usec()
	motion(end,MOUSE_BUTTON_MASK_LEFT)
	await _trace("hand on target",sent)
	_observe("_palm" in driver and driver._palm.visible and driver._pointer.visible,"independent physical crosshair and sensor dot")
	_observe(driver._target.position.y>dock.instruments.deck.top(),"ring above the shell")
	_observe(m.hint.to_lower().contains("palm") and m.hint.to_lower().contains("sensor"),"separate aim and return instructions")
	expect(not dock.available("record") and m.travel.distance_to(Vector2.RIGHT)<.005,"ready on target, release still required")
	var target:Vector2=b.camera.unproject_position(driver._target.global_position)
	var palm:Vector2=b.camera.unproject_position(driver._palm.global_position)
	var sensor:Vector2=b.camera.unproject_position(driver._pointer.global_position)
	expect(target.distance_to(end)<.01 and palm.distance_to(target)<.01,"crosshair and ring match the acceptance plane")
	expect(sensor.distance_to(center+size*Vector2(1.4,1.75)*m._tracking)<.01,"dot shows true sensor position")
	expect(driver._target_tag.text=="RELEASE","visible release cue")
	expect(driver._trail[0].visible==(v!=2),"no fabricated path on a dead link")
	if v==7:expect(m._tracking.distance_to(Vector2(1.,-.26))<.005,"offset sensor preserved")
	if v==2:expect(m._tracking==Vector2.ZERO,"silent sensor stays at origin")
	await snap("mouse_"+str(v)+"_drag")
	mouse(end,false)
	expect(dock.available("record") and m._attempts.track==(v<0),"physical target qualifies independently of response")
	await snap("mouse_"+str(v)+"_release")
	if v==7:
		var saved:PackedVector2Array=m._sensor_path.duplicate()
		motion(center)
		mouse(center,true)
		motion(center.lerp(end,.6),MOUSE_BUTTON_MASK_LEFT)
		await key(KEY_ESCAPE)
		mouse(active_cursor,false)
		expect(dock.available("record") and m._sensor_path==saved,"cancelled retry retains the prior sample and trace")
	await Route.press(self,"record")
	var rows:Dictionary=b.r.casefile.before if v>=0 else b.r.casefile.after
	expect(rows=={"response":v>=0},"ledger reflects the actual fault")
	var receipt:String=b.r.casefile.get("trials",{}).get("before" if v>=0 else "after","")
	expect(receipt.ends_with("Sensor offset" if v==7 else "No tracking" if v==2 else "On target"),"receipt reports return independently of successful hand travel")

func _aim_edges():
	await _open("mouse",7,2,true)
	if errors:return
	var outside:=Vector2(499.,381.)
	mouse(outside,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(outside,true,MOUSE_BUTTON_RIGHT)
	motion(outside+Vector2(25.,-11.),MOUSE_BUTTON_MASK_RIGHT)
	mouse(active_cursor,false,MOUSE_BUTTON_RIGHT)
	var start:=Route.point(self,"track")
	var size:=Route.span(self,"track")
	var end:=start+size*Vector2(1.4,0.)
	var driver=dock.instruments.deck.driver
	expect(dock.instruments.deck.zoom>1. and b.camera.unproject_position(driver._target.global_position).distance_to(end)<.01,"target stays registered after zoom and pan")
	var grip:=start+size*Vector2(.25,.24)
	motion(grip)
	mouse(grip,true)
	motion(grip+size*Vector2(1.4,.171*1.75),MOUSE_BUTTON_MASK_LEFT)
	expect(not m.palm_on_target() and driver._target_tag.text=="TARGET","just outside the ring")
	mouse(active_cursor,false)
	expect(not m.caught(4),"outside release refused")
	motion(grip)
	mouse(grip,true)
	motion(grip+size*Vector2(1.4,.169*1.75),MOUSE_BUTTON_MASK_LEFT)
	expect(m.palm_on_target() and driver._target_tag.text=="RELEASE","off-center grip just inside")
	mouse(active_cursor,false)
	expect(m.caught(4) and not m._attempts.track,"compensation cannot conceal tracking error")
	motion(start)
	mouse(start,true)
	mouse(end,false)
	expect(m.caught(4) and m._tracking.distance_to(Vector2(1.,-.26))<.005,"up event can carry final travel")
	motion(start)
	mouse(start,true)
	for i in 44:motion(start.lerp(end,.25 if i%2 else .9),MOUSE_BUTTON_MASK_LEFT)
	expect(m._sensor_path.size()==24,"long sensor traces bounded")
	mouse(active_cursor,false)

func run():
	capture=DisplayServer.get_name()!="headless"
	path="res://build/four/device_pass4/"
	DirAccess.make_dir_recursive_absolute(path)
	print("BUILD ",Engine.get_version_info()," fixed=30 display=",DisplayServer.get_name()," adapter=",RenderingServer.get_video_adapter_name())
	await _keyboard_edges()
	if errors:return
	await _tablet_edges()
	for v in [7,2,-1]:
		if errors:return
		await _mouse_edges(v)
	if errors:return
	await _chords()
	if errors:return
	await _aim_edges()
	if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	for failure in misses:printerr("FAIL ",failure)
	print("PASS" if not misses else "FAILED"," device_pass4 ",count," checks ",sessions," mounts ",misses.size()," mismatches ",captures," captures")
	quit(0 if not misses else 1)
