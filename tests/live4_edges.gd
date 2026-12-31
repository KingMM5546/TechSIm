extends "res://tests/live4.gd"
## Exercise real pointer capture, key routing, lead interlocks and interruptions.
## Prepare synthetic jobs only. All interactions are delivered by the viewport.
var timings:=[]
var to_visible:=[]
var stage_receipts:=0

func connector():
	context="plug"
	expect(dock.instruments.linking(),"physical adapter mounted")
	var lead:=Route.point(self,"lead")
	var state:Dictionary=b.r.duplicate(true)
	await Route.path(self,[lead,lead+Vector2.RIGHT*80.])
	expect(not b.tester_connected and b.r==state,"wrong-way drag refused")
	if errors:return
	await snap("edge_plug")
	var target:=lead-Vector2.RIGHT*Route.span(self,"lead").x*1.274
	await Route.path(self,[lead,target])
	expect(b.tester_connected and not dock.instruments.operating(),"keyed lead connected")
	await snap("edge_menu")

func optics():
	context="camera"
	await Route.press(self,"response")
	if errors:return
	var start:=Route.point(self,"left")
	var mid:Vector2=start
	for i in 6:
		mouse(mid,true,MOUSE_BUTTON_WHEEL_UP)
		mouse(mid,false,MOUSE_BUTTON_WHEEL_UP)
	expect(Route.point(self,"left").distance_to(start)<.1,"zoom anchored to point")
	var held:Vector2=Route.point(self,"left")
	var p:=held+Vector2(76.,-54.)
	mouse(held,true,MOUSE_BUTTON_RIGHT)
	motion(p,MOUSE_BUTTON_MASK_RIGHT)
	mouse(p,false,MOUSE_BUTTON_RIGHT)
	expect(Route.point(self,"left").distance_to(p)<.1,"right drag tracked")
	await key(KEY_R)
	expect(Route.point(self,"left").distance_to(start)<.1,"camera refit")
	var a:=Route.point(self,"left")
	var width:=Route.span(self,"left").x
	mouse(a,true)
	for i in 25:
		var tick:=Time.get_ticks_usec()
		motion(a+Vector2.from_angle(i*.24)*width*.436,MOUSE_BUTTON_MASK_LEFT)
		timings.append(Time.get_ticks_usec()-tick)
		if capture:
			await RenderingServer.frame_post_draw
			to_visible.append(Time.get_ticks_usec()-tick)
	expect(dock.instruments.meter._banks.left==15,"full travel")
	expect(not dock.instruments.meter.caught(0),"click separate from motion")
	await snap("edge_pad_sweep")
	mouse(a,true,MOUSE_BUTTON_RIGHT)
	mouse(a,false,MOUSE_BUTTON_RIGHT)
	mouse(a,false)
	expect(not dock.instruments.meter.pressed and not dock.instruments.meter.seen and not dock.instruments.meter._banks.left,"canceled sweep rolls back")
	await Route.press(self,"guide")
	expect(dock.instruments._guide,"guide entered")
	await snap("edge_guide")
	if "diagram" in dock.targets():
		await Route.press(self,"diagram")
		expect(dock.instruments._zoom,"expanded guide")
		await snap("edge_diagram")
		await key(KEY_ESCAPE)
		expect(not dock.instruments._zoom and dock.instruments._guide,"close zoom")
	await key(KEY_ESCAPE)
	expect(not dock.instruments._guide and dock.instruments.operating(),"resume")
	await key(KEY_G)
	expect(not b.dock_open and b.device.visible,"G closes live head")
	await key(KEY_G)
	await Route.settle(self)
	expect(dock.instruments.now()=="list","fresh list")

func pair(first:String,to:String):
	await Route.path(self,[Route.point(self,first),Route.point(self,to)])

func probes():
	context="voltage"
	var before:Dictionary=b.r.duplicate(true)
	await Route.press(self,"supply")
	var m=dock.instruments.meter
	await pair("black","output")
	await pair("red","common")
	expect(not m.complete and m._grade=="— —","standby does not reveal reading")
	await Route.press(self,"feed")
	expect(not m.complete and m._grade.ends_with(" V"),"reversed is a distinct unqualified reading")
	await Route.press(self,"record")
	expect(b.r==before,"reject early record")
	await pair("red","output")
	expect(not m.plugs.red and not m.complete,"occupied target rejected")
	await pair("black","common")
	await pair("red","input")
	expect(not m.complete and m._grade=="5.00 V","supply-side reference active")
	await pair("red","output")
	expect(m.complete and dock.available("record"),"voltage accepted")
	expect(m.rail_samples.keys()==["input","output"],"both readings retained")
	var src:=Route.point(self,"black")
	mouse(src,true)
	await frames(1)
	expect(m.rail_samples.is_empty() and not m.complete,"reference in transit")
	m.cancel()
	mouse(src,false)
	await frames(1)
	expect(m.rail_samples.size()==2 and m.complete,"cancel restores both observations")
	await pair("black","input")
	expect(m.rail_samples.is_empty() and not m.complete,"reference movement withdraws capture")
	await pair("black","common")
	expect(m.rail_samples.keys()==["output"] and not m.complete,"only connected lead remeasured")
	await pair("red","input")
	await pair("red","output")
	expect(m.complete,"fresh capture")
	await snap("edge_voltage")
	await Route.press(self,"isolator")
	expect(not m.complete and not dock.available("record"),"power loss withdraws capture")
	await Route.press(self,"feed")
	expect(not m.complete and m.rail_samples.keys()==["output"],"power loss invalidates stored input")
	await pair("red","input")
	expect(m.complete and m._grade=="5.00 V","IN measured last without corrupting actual reading")
	await Route.press(self,"record")
	expect(b.r.casefile.before.keys()==["supply"],"record once")
	context="resistance"
	await Route.press(self,"path")
	await Route.press(self,"feed")
	expect(not m._feed and not m.complete,"hazardous state blocked")
	await snap("edge_interlock")
	await Route.press(self,"isolator")
	await pair("black","common")
	await pair("red","output")
	expect(not m.complete and m._grade=="OL","misplaced common rejected")
	await pair("black","input")
	expect(m.complete,"correct resistance path")
	await Route.press(self,"feed")
	expect(not m.complete,"interlocked after capture too")
	await Route.press(self,"isolator")
	await Route.press(self,"record")
	expect(b.r.casefile.before.size()==2,"both readings logged")

func demand():
	context="demand"
	var before:Dictionary=b.r.duplicate(true)
	await Route.press(self,"load")
	var m=dock.instruments.meter
	for i in m.watts+1:await Route.press(self,"plus")
	await Route.press(self,"apply")
	expect(m.tripped and not m.complete and b.r==before,"limit trip")
	await Route.press(self,"apply")
	expect(not m.tripped and m.setting==0,"reset")
	var p:=Route.point(self,"dial")
	for i in m.watts:
		mouse(p,true,MOUSE_BUTTON_WHEEL_DOWN)
		mouse(p,false,MOUSE_BUTTON_WHEEL_DOWN)
	expect(m.setting==m.watts,"physical dial detents")
	var gate:=Route.point(self,"apply")
	mouse(gate,true)
	await frames(6)
	expect(m._load_progress>0. and not m.complete,"sample in progress")
	mouse(gate,false)
	expect(is_zero_approx(m._load_progress) and b.r==before,"short sample discarded")
	mouse(gate,true)
	await frames(31)
	mouse(gate,false)
	expect(m.complete,"sample settled")
	await Route.press(self,"record")
	expect("load" in b.r.casefile.before,"load saved")

func notes():
	context="evidence"
	await Route.test(self,"visual")
	await Route.test(self,"response")
	if errors:return
	await snap("edge_notes")
	await Route.press(self,"report")
	await snap("edge_report")
	await Route.press(self,"fault1")
	await Route.press(self,"submit")
	expect(b.r.casefile.mistakes==1,"guess cost")
	await snap("edge_guess")
	await Route.press(self,"fault0")
	await Route.press(self,"submit")
	expect(b.r.stage=="loosen","correct explanation")
	expect(not b.dock_open and b.device.visible,"returned to live case")

func typing():
	context="typing"
	await setup("keyboard",7)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	await Route.press(self,"type")
	expect(dock.instruments.keyboard_live,"typing capture")
	for code in [KEY_G,KEY_R,KEY_SPACE,KEY_SPACE]:await key(code)
	expect(b.dock_open and dock.instruments.meter.complete,"G and R type while keys captured")
	await key(KEY_ESCAPE)
	expect(not dock.instruments.keyboard_live and dock.instruments.operating(),"escape releases keyboard")
	dock.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not dock.instruments.operating() and b.device.visible and b.r.casefile.before.is_empty(),"focus drop discards sample")
	await frames(2)
	expect(dock.instruments.now()=="list","focus resumes safely")

func thermal():
	context="thermal"
	await setup("pc",7)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	var m=dock.instruments.meter
	await Route.press(self,"temp1")
	expect(not m.seen,"no sample before load")
	await Route.press(self,"idle")
	await Route.press(self,"stress")
	await Route.press(self,"temp2")
	expect(not m.seen,"no instant sample during ramp")
	await frames(28)
	expect(m.caught(1) and not m.caught(0),"interrupted idle discarded")
	await Route.measure(self,"response")
	expect(m.complete and m._memory_errors>0 and m._junction<70.,"memory fault independent of temperature")
	await snap("edge_memory")
	await Route.press(self,"record")
	await setup("laptop",7)
	await Route.press(self,"connect")
	await Route.press(self,"response")
	for code in [KEY_F5,KEY_F6,KEY_F7,KEY_F8]:
		await key(code)
		await frames(30)
	m=dock.instruments.meter
	expect(m.complete and m._memory_gb==[8,8,16] and m._second_fan<m.fan*.35,"paired fans independent from memory")
	await snap("edge_fans")

func recover():
	context="failed repair and fresh hand-off"
	await setup("pad",0,true)
	b.r.connected=false
	b.r.routed=false
	await Route.press(self,"connect")
	await Route.press(self,"supply")
	await Route.measure(self,"supply")
	await Route.press(self,"record")
	expect(dock.available("reopen") and b.r.casefile.after.supply,"reopen on failed retest")
	await Route.press(self,"response")
	await key(KEY_U)
	expect(not b.dock_open and b.r.stage=="loosen" and not b.tester_connected,"U isolated and reopened from live test")
	expect(b.device.visible and b.r.casefile.after.is_empty() and not b.has_node("LiveTest"),"removed failed sample and live head")
	if errors:return
	await setup("pad",1)
	await Route.press(self,"connect")
	var source:Node3D=b.model.pad
	expect(dock.instruments.preview!=null and b.has_node("LinkedDevice"),"preview live")
	var pose:Transform3D=dock.instruments.preview._parked_pose
	b.r.erase("casefile")
	await frames(3)
	expect(dock.instruments.preview==null and source.transform.is_equal_approx(pose),"leaving casefile restores pose")
	expect(b.device.visible and not b.has_node("LinkedDevice"),"removed preview assembly")

func run():
	await setup("pad")
	await connector()
	if errors:return
	await optics()
	if errors:return
	await probes()
	if errors:return
	await demand()
	if errors:return
	await notes()
	if errors:return
	await typing()
	if errors:return
	await thermal()
	if errors:return
	await recover()
	if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	timings.sort()
	to_visible.sort()
	print("Gesture dispatch us median=",timings[12]," max=",timings.back())
	if capture:print("Input event through frame_post_draw us median=",to_visible[12]," max=",to_visible.back())
	print("PASS live edges ",count," captures ",captures," failures ",errors)
	quit()
