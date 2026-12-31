extends "res://tests/live4.gd"
## Run through the actual viewport and the same deck mapper as a player.
## Each isolated setup uses a fresh service record and a private APPDATA.
const Drive=preload("res://tests/live4_signal_driver.gd")
const KINDS=["tv","camera","radio","player","speaker","router","reader","tablet","phone"]
const Return=preload("res://ui/meters/signals.gd").Return
const CASES=[Return.LOCAL,Return.BURST,Return.SILENT,Return.SILENT,Return.CORRUPT,Return.SILENT,Return.BURST,Return.MODULE]
var suite:=OS.get_cmdline_user_args()
var displays:=0
var timing:=0
var blocked:=0

func run():
	path="res://build/four/signals/"
	var variants:=[0]
	if full:variants=[0,1,2,3,4,5,6,7,-1]
	if "--pairs" in suite:variants=[7,-1]
	if "--healthy" in suite:variants=[-1]
	if "--compact" in suite:path+="small_"
	if "--v2" in suite:path+="v2_"
	if "--v3" in suite:path+="v3_"
	if "--v4" in suite:path+="v4_"
	print("ENGINE ",Engine.get_version_info()," graphics=",RenderingServer.get_video_adapter_name()," viewport=",root.size," window=",DisplayServer.window_get_size()," fixed=30")
	for kind in KINDS:
		if "--pick" in suite and kind not in suite:continue
		for variant in variants:
			if errors:return
			await _exercise(kind,variant)
			if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS signals ",count," checks ",displays," mounts ",captures," captures ",timing," timing probes ",blocked," rejections")
	quit()

func _exercise(kind:String,v:int):
	await setup(kind,maxi(v,0),v<0)
	context=kind+" / "+str(v)
	if "--reduced" in suite:b.reduced=true
	var name:=kind+"_"+("ok" if v<0 else "v"+str(v))
	if v==0:
		var before:Dictionary=b.r.duplicate(true)
		b.equipment[b.tester_key()]=false
		await frames(2)
		expect(not dock.available("connect") and not dock.available("response"),"wrong equipment")
		expect("response" not in dock.targets(),"wrong tester can't start response")
		expect(before==b.r,"wrong equipment left no record")
		b.equipment[b.tester_key()]=true
		await frames(2)
		blocked+=1
	if errors:return
	await Route.press(self,"connect")
	if b.wide and v<0:await Route.press(self,"isolate")
	var before:Dictionary=b.r.duplicate(true)
	await Route.press(self,"response")
	if errors:return
	expect(dock.instruments.operating(),"physical response active")
	if errors:return
	var deck=dock.instruments.deck
	var m=dock.instruments.meter
	var reading:=Diagnosis.reading(b.r,"response")
	expect(m.reading==reading,"same diagnosed reading")
	expect(m.response_profile==(CASES[v] if v>=0 else Return.CLEAN),"expected live response")
	expect(not dock.available("record"),"need sample")
	expect(not b.device.visible,"original stowed")
	expect(m.controls.size()==deck.areas.size() and deck.areas.size()>0,"all controls registered")
	for id in deck.areas:
		var p:=Route.point(self,id)
		expect(deck.FRAME.grow(5).has_point(p),id+" accessible at "+str(p))
		expect(dock.at(p)==id,"physical object "+id+" got "+dock.at(p))
		expect(deck.tips.get(id,"")!="","missing tip for "+id)
		var q:Vector2=deck.project(id,p)
		expect(q.distance_to(m.controls[id].get_center())<.02,"mapping "+id)
	if errors:return
	displays+=1
	if v==0:
		# Pressing record prematurely, tapping empty mat or triggering a
		# second control while the first is down must produce no record.
		await Route.press(self,"record")
		expect(before==b.r and not m.complete,"premature record")
		var miss:=Vector2(62.,93.)
		motion(miss)
		mouse(miss,true)
		mouse(miss,false)
		expect(m.seen==0 and m.pressed=="","miss hits no controls")
		blocked+=2
		if "--negative" in suite:await _interrupt(kind,before)
	if errors:return
	if capture:
		if v==0 or "--extra" in suite:await snap(name+"_idle")
		if kind=="tv":await _pixel_probe("pattern0")
		await _visuals(kind,name)
	if errors:return
	var start:=Time.get_ticks_usec()
	await Drive.response(self)
	if errors:return
	expect(dock.available("record") and m.complete and is_equal_approx(m.progress,1.),"all required stimuli")
	expect(m.pressed=="","released")
	expect(before==b.r,"sampling cannot mutate case")
	expect(m.reading==reading,"reading unchanged by stimuli")
	_validate(kind,m)
	print("SAMPLE ",context," seen=",m.seen," expected=",reading.value," note=",m.note," profile=",m.response_profile," us_with_driver_waits=",Time.get_ticks_usec()-start)
	if errors:return
	if capture:await snap(name)
	await Route.press(self,"record")
	if errors:return
	var findings:Dictionary=b.r.casefile.after if v<0 else b.r.casefile.before
	expect(findings.get("response",null)==reading.suspect,"record once with matching suspect flag")
	expect(not dock.instruments.operating() and b.device.visible and not b.has_node("LiveTest"),"clean exit")
	expect(not b.r.tested,"no checkout on response alone")

func _validate(kind:String,m):
	var local:bool=m.response_profile==Return.LOCAL
	var module:bool=m.response_profile==Return.MODULE
	var clean:bool=m.response_profile==Return.CLEAN
	var silent:bool=m.response_profile==Return.SILENT
	match kind:
		"tv":
			expect(m._mode=="pattern3" and m.seen==15,"four patterns")
		"camera":
			expect(m._mode=="review" and m.shots>0,"played known photo")
			if local or silent:expect(not m.camera_live() and not m.frame_written,"absent live stream")
			if clean:expect(m.camera_live() and m.frame_written,"good shot")
			if module:expect(m.camera_live() and (m.shots%2==0)==m.frame_written,"storage drops")
		"radio":
			expect(is_equal_approx(m.fm_mhz(),106.),"last carrier")
			if local or silent:expect(m.station<0 and m._level==0.,"no reception")
			if module:expect(m.station==2 and m.peak<m._level,"RF lock, audio drops")
			if clean:expect(m.station==2 and m.peak==1.,"RF and audio")
		"player":
			expect(m._mode=="play","transport mode")
			if local:expect(m.motor_rpm>0 and m.tape_rate==0. and m.reel_angles==Vector2.ZERO,"idle tape")
			if module:expect(m.tape_hz<3000 and m.tape_rate>0.,"drive slip")
			if clean:
				expect(m.tape_hz==3150 and is_equal_approx(m.tape_rate,4.76),"nominal speed")
				if not b.reduced:expect(not is_equal_approx(m.reel_angles.x,m.reel_angles.y),"independent spools")
			if silent:expect(m.motor_rpm==0,"idle motor")
		"speaker":
			if local:expect(m.sweep[0]==Vector2.ZERO and m.sweep[-1].x>.8,"bass vs treble")
			if module:expect(m.sweep[24].x>.8 and m.sweep[24].y==0.,"one band lost")
			if clean:expect(m.sweep[0].x>.8 and m.sweep[-1].y>.8,"both channels")
			if silent:expect(m.output==Vector2.ZERO,"no output")
		"router":
			if local or silent:expect(m.echoes==0,"no gateway at far end")
			if module:expect(m.echoes==3,"weaker far link")
			if clean:expect(m.echoes==10 and m.rssi> -65,"far replies")
		"reader":
			if local:expect(m._pages==35,"next silent")
			if module or clean:expect(m._pages==36 and m.last_page==37,"physical and touch register")
			if silent:expect(not m.page_event and m._pages==35,"no power")
		"tablet":
			expect(m._pen.size()==m.ink_valid.size() and m._pen.size()<=800,"bounded samples")
			if local:expect(m._lost==1,"one strip")
			if module:expect(m._lost>=2,"sustained dropouts")
			if clean:expect(m._lost==0,"continuous line")
			if silent:expect(not m.ink_valid.has(1),"no coordinates")
		"phone":
			expect(m.plugged(),"grip seated")
			if local:expect(m.usb_samples==[3,0,1],"movement interrupts contacts")
			if module:expect(m.usb_samples==[3,1,1],"power holds while data drops")
			if clean:expect(m.usb_samples==[3,3,3],"power and data across fixture")
			if silent:expect(m.usb_samples==[0,0,0],"offline")

func _visuals(kind:String,label:String):
	match kind:
		"tv":
			for i in 3:
				await Route.press(self,"pattern"+str(i))
				await snap(label+"_pattern"+str(i))
		"camera":
			await Route.press(self,"finder")
			await Route.press(self,"focus")
			await frames(10)
			await snap(label+"_focus")
			await Route.press(self,"capture")
			await frames(9)
			await snap(label+"_shot")
		"phone":
			var c:=Route.point(self,"plug")
			var s:=Route.span(self,"plug")
			motion(c)
			mouse(c,true)
			var end:=c-Vector2(.45*s.x,.61*s.y)
			motion(end,MOUSE_BUTTON_MASK_LEFT)
			await snap(label+"_hold")
			mouse(end,false)
		"tablet":
			var c:=Route.point(self,"canvas")
			var s:=Route.span(self,"canvas")
			var a:=c-s*Vector2(.4,.24)
			motion(a)
			mouse(a,true)
			motion(c+s*Vector2(-.18,.11),MOUSE_BUTTON_MASK_LEFT)
			motion(c+s*Vector2(.23,-.138),MOUSE_BUTTON_MASK_LEFT)
			await snap(label+"_hold")
			mouse(active_cursor,false)
		"speaker":
			await Route.press(self,"plus")
			await snap(label+"_bass")
			await Route.press(self,"channel")
			await Route.press(self,"channel")
			await Route.press(self,"channel")
		"player":
			await Route.press(self,"play")
			await frames(7)
			await snap(label+"_spools")
		"router":
			var c:=Route.point(self,"range")
			var a:=c-Vector2(.414*Route.span(self,"range").x,0.)
			await Route.path(self,[a,c])
			await snap(label+"_mid")
		"reader":
			await Route.press(self,"next")
			await frames(11)
			await snap(label+"_forward")
			if dock.instruments.meter.page_event:await Route.press(self,"previous")
		"radio":
			await Route.press(self,"aerial")
			await Route.press(self,"preset1")
			await frames(9)
			await snap(label+"_short")
			await Route.press(self,"aerial")

func _delta(before:Image,after:Image,p:Vector2)->float:
	var size:=Vector2(before.get_size())
	var spot:=Vector2i(p*size/root.get_visible_rect().size)
	var score:=0.
	for j in range(-40,41,4):
		for i in range(-60,61,4):
			var a:=before.get_pixel(spot.x+i,spot.y+j)
			var z:=after.get_pixel(spot.x+i,spot.y+j)
			score+=absf(a.r-z.r)+absf(a.g-z.g)+absf(a.b-z.b)
	return score

func _pixel_probe(id:String):
	var deck=dock.instruments.deck
	var at:=Route.point(self,id)
	var panel:Node3D=deck.face.get_node("Panel")
	var center:Vector2=b.camera.unproject_position(panel.global_position)
	motion(at)
	await frames(2)
	await RenderingServer.frame_post_draw
	var initial:=root.get_texture().get_image()
	expect(is_zero_approx(_delta(initial,initial,center)),"static frame negative")
	var frame:=Engine.get_frames_drawn()
	var start:=Time.get_ticks_usec()
	mouse(at,true)
	var accepted:=Time.get_ticks_usec()
	expect(deck.m.caught(0) and Engine.get_frames_drawn()==frame,"same event state")
	mouse(at,false)
	var changed:=false
	for i in 3:
		await RenderingServer.frame_post_draw
		var elapsed:=Time.get_ticks_usec()-start
		var diff:=_delta(initial,root.get_texture().get_image(),center)
		if diff>50.:
			print("TIMING ",context," state_us=",accepted-start," frame_post_draw_us=",elapsed," frame_count=",i+1," delta=",diff," control=0")
			changed=true
			timing+=1
			expect(i<2,"visible by second rendered frame")
			break
	expect(changed,"projected panel changed")

func _interrupt(kind:String,before:Dictionary):
	var id:String={"tv":"pattern0","camera":"focus","reader":"next","tablet":"canvas","phone":"plug","speaker":"tuner","radio":"tuner","router":"range","player":"play"}[kind]
	var c:=Route.point(self,id)
	motion(c)
	mouse(c,true)
	expect(dock.instruments.meter.pressed==id and not dock.available("record"),"capture")
	await key(KEY_ESCAPE)
	mouse(c,false)
	expect(not dock.instruments.meter.pressed and b.r==before,"interrupted input")
	await Route.press(self,"list")
	await Route.press(self,"response")
	expect(not dock.instruments.meter.seen and not dock.available("record"),"fresh state")
	blocked+=1

