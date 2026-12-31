extends "res://tests/instruments.gd"
## Reachable and unreachable states use the same mouse / keyboard paths.
## These fixtures never use user progress or overwrite player preferences.
func probe_and_load():
	context="Interruption, permission and load controls"
	await setup("pad",2)
	b.equipment.clear()
	expect(b.next_check()=="missing","tool withheld")
	dock.activate("connect")
	dock.activate("supply")
	expect(not b.tester_connected and not dock.instruments.screen,"cannot bypass missing tester")
	b.equipment[b.tester_key()]=true
	await Route.press(self,"connect")
	await Route.press(self,"supply")
	await Route.press(self,"feed")
	var m=dock.instruments.meter
	var p:=Route.point(self,"black")
	var q:=Route.point(self,"input")
	await Route.path(self,[p,q])
	expect(not dock.available("record"),"one lead cannot record")
	var red:=Route.point(self,"red")
	await Route.path(self,[red,q])
	expect(m.plugs.red=="" and m.plugs.black=="input","same port rejected")
	await Route.path(self,[red,Route.point(self,"output")])
	print("Circuit wrong ",m.plugs," ",m.rail_samples," press ",m.pressed," ",m.hint)
	expect(not dock.available("record"),"wrong reference rejected")
	dock.activate("record")
	expect(not b.r.casefile.before,"no fake reading")
	await Route.path(self,[Route.point(self,"black"),Route.point(self,"common")])
	print("Circuit COM ",m.plugs," ",m.rail_samples," press ",m.pressed," ",m.hint)
	expect(m.plugs.black=="common" and m.rail_samples.has("output") and not dock.available("record"),"other end still pending")
	await Route.path(self,[Route.point(self,"red"),Route.point(self,"input")])
	print("Circuit IN ",m.plugs," ",m.rail_samples," press ",m.pressed," ",m.hint)
	expect(dock.available("record"),"corrected lead placement")
	await Route.press(self,"record")
	expect(b.r.casefile.before=={"supply":true},"recorded only by deliberate action")
	dock.activate("record")
	expect(b.r.casefile.before.size()==1,"duplicate releases ignored")
	await Route.press(self,"load")
	var dial:=Route.point(self,"dial")
	await Route.path(self,[dial,dial+Vector2(90.,0.)])
	await Route.press(self,"apply")
	expect(m.tripped and not m.complete,"breaker opens on excessive setting")
	await snap("tripped")
	await Route.press(self,"apply")
	expect(m.setting==0 and not m.tripped,"manual reset")
	await Route.press(self,"apply")
	expect(not m.complete,"zero is not the target")
	await Route.press(self,"plus")
	await Route.press(self,"plus")
	var gate:=Route.point(self,"apply")
	mouse(gate,true)
	await frames(4)
	mouse(gate,false)
	await frames(30)
	expect(not m.complete and not dock.available("record"),"release too early")
	mouse(gate,true)
	await frames(6)
	dock.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(gate,false)
	await frames(30)
	expect(not b.r.casefile.before.has("load") and dock.instruments.now()=="list","focus loss cancels active load")
	await Route.test(self,"load")
	expect(b.r.casefile.before.get("load",false),"correct power captured")
	await Route.press(self,"load")
	var before:=b.camera.global_transform as Transform3D
	mouse(dial,true,MOUSE_BUTTON_RIGHT)
	motion(dial+Vector2(65.,-12.),MOUSE_BUTTON_MASK_RIGHT)
	mouse(dial+Vector2(65.,-12.),false,MOUSE_BUTTON_RIGHT)
	await frames(2)
	expect(b.dock_open and not b.drag,"right drag preserves panel")
	expect(not b.camera.global_transform.is_equal_approx(before),"right drag pans over dial")
	await key(KEY_ESCAPE)
	expect(b.dock_open and dock.instruments.now()=="list","escape navigates to list")
	await key(KEY_ESCAPE)
	expect(not b.dock_open,"second escape leaves tests")

func direction_and_guides():
	await setup("pc",3,false,true)
	context="Polarity, equipment controls, and reading guide"
	await Route.press(self,"connect")
	await Route.press(self,"supply")
	await Route.press(self,"feed")
	var m=dock.instruments.meter
	await Route.press(self,"output")
	expect(m.plugs.black.is_empty(),"unassisted socket tap needs an actual probe")
	b.assist=true
	await Route.press(self,"output")
	await Route.press(self,"common")
	expect(m._grade.begins_with("-") and not dock.available("record"),"reversed rail is signed and unrecordable")
	await Route.press(self,"list")
	await Route.press(self,"path")
	await Route.press(self,"isolator")
	await Route.press(self,"output")
	await Route.press(self,"input")
	expect(m._grade=="OL" and dock.available("record"),"isolated test permits either direction")
	await Route.press(self,"guide")
	expect("record" not in dock.targets(),"guide hides recording")
	dock.activate("record")
	expect(not b.r.casefile.before,"hidden submit inactive")
	await key(KEY_ESCAPE)
	expect("record" in dock.targets() and dock.available("record"),"guide preserves sample")
	await Route.press(self,"record")
	expect(b.r.casefile.before.get("path",false),"reverse continuity persisted")
	await Route.press(self,"load")
	b.assist=true
	for i in m.watts:await key(KEY_RIGHT)
	await Route.press(self,"apply")
	await frames(35)
	expect(dock.available("record"),"hold assistance respects rating")
	await Route.press(self,"record")
	expect(not Diagnosis.ready(b.r) and Diagnosis.candidates(b.r)==2,"open link may conceal a harness problem")
	await Route.test(self,"supply")
	expect(Diagnosis.ready(b.r),"upstream reading distinguishes open link")

func fixture_lead():
	await setup("pc",0,false,true)
	context="Drag-to-connect, isolate and restore"
	var start:=Route.point(self,"lead")
	var slide:=Vector2.RIGHT*Route.span(self,"lead").x*1.296
	await Route.path(self,[start,start-slide*.31])
	expect(not b.tester_connected,"incomplete connection snaps back")
	mouse(start,true)
	motion(start-slide*.92,MOUSE_BUTTON_MASK_LEFT)
	await key(KEY_ESCAPE)
	mouse(start-slide*.92,false)
	expect(not b.tester_connected and b.dock_open,"escape breaks a pending connection")
	await frames(2)
	await Route.path(self,[start,start-slide])
	expect(b.tester_connected,"lead inserted")
	await Route.test(self,"response")
	await Route.test(self,"supply")
	await Route.diagnose(self,0)
	expect(b.r.stage=="isolate","power cutoff required")
	start=Route.point(self,"lead")
	slide=Vector2.RIGHT*Route.span(self,"lead").x*1.296
	await Route.path(self,[start,start-slide])
	expect(b.tester_connected and b.r.stage=="isolate","pushing inward never disconnects")
	await Route.path(self,[start,start+slide])
	expect(not b.tester_connected and b.r.stage=="loosen","lead released")
	await setup("pc",0,true,true)
	await Route.press(self,"connect")
	await Route.press(self,"lead")
	expect(b.r.applied and b.next_check()=="observe","restore with test switch")

func hypotheses():
	for tech in [true,false]:
		for variant in 8:
			await setup("pad",variant,false,tech)
			context="Diagnosis "+str(variant)+" tech "+str(tech)
			await Route.press(self,"connect")
			expect(not dock.available("report"),"no diagnosis without readings")
			await Route.test(self,"response")
			await Route.press(self,"report")
			await Route.press(self,"fault"+str(variant))
			expect(dock.available("submit")!=tech,"minimum evidence requirement")
			if tech:
				await Route.press(self,"submit")
				expect(not b.r.casefile.diagnosed and not b.r.casefile.mistakes,"incomplete evidence does not cost a guess")
				await Route.press(self,"list")
				await Route.test(self,"supply")
				if variant in [1,2,5,6]:
					expect(not Diagnosis.ready(b.r),"same symptom supports multiple explanations")
					await Route.press(self,"report")
					await Route.press(self,"fault"+str(variant))
					expect(not dock.available("submit"),"ambiguous diagnosis locked")
					expect("causes" in dock.instruments._status(),"ambiguity explained without an answer")
					if variant==5:await snap("ambiguous")
					await Route.press(self,"submit")
					expect(not b.r.casefile.mistakes,"ambiguous evidence never charged")
					await Route.press(self,"list")
					await Route.test(self,"load" if variant in [1,6] else "path")
				expect(Diagnosis.ready(b.r),"sufficient evidence")
				await Route.diagnose(self,(variant+1)%8)
				expect(not b.r.casefile.diagnosed and b.r.casefile.mistakes==1,"one incorrect call")
				await Route.press(self,"fault"+str(variant))
				await Route.press(self,"submit")
				expect(not b.r.casefile.diagnosed and b.r.casefile.mistakes==1,"second call locked")
				await Route.press(self,"list")
				await Route.test(self,"supply")
				expect(not Diagnosis.ready(b.r),"same reading cannot lift lock")
				await Route.test(self,"visual")
				expect(Diagnosis.ready(b.r),"new reading lifts lock")
				await Route.press(self,"report")
				expect(not dock.available("fault"+str((variant+1)%8)),"failure eliminated")
				await Route.press(self,"fault"+str(variant))
				if variant==6:await snap("paired")
			await Route.press(self,"submit")
			expect(b.r.casefile.diagnosed and b.r.stage=="loosen","diagnosed")
			if errors:return

func paired_faults():
	for variant in [5,6]:
		await setup("pc",variant,false,true)
		context="Paired evidence "+str(variant)
		await Route.press(self,"connect")
		await Route.test(self,"path")
		expect(not Diagnosis.ready(b.r),"one fault line cannot confirm a pair")
		await Route.test(self,"supply" if variant==5 else "load")
		expect(Diagnosis.ready(b.r),"independent measurements explain both faults")
		await Route.diagnose(self,variant)
		expect(b.r.casefile.diagnosed and b.r.stage=="isolate","paired fault confirmed")
		await Route.press(self,"isolate")
		expect(not b.tester_connected and b.r.stage=="loosen","isolated before opening")

func retest():
	for kind in ["keyboard","pad","pc","console"]:
		await setup(kind,4,true)
		context="Failed retest "+kind
		await Route.press(self,"connect")
		if b.wide:await Route.press(self,"isolate")
		await Route.test(self,"response")
		expect(b.r.casefile.after.get("response",false) and not b.complete(),"wrong repair caught")
		expect(not b.r.tested and "reopen" in dock.targets(),"button shows after failed test")
		await Route.test(self,"response")
		expect(b.r.casefile.mistakes==1,"one retest penalty only")
		if kind=="keyboard":await snap("failed")
		if kind in ["pad","console"]:await Route.press(self,"reopen")
		else:await key(KEY_U)
		expect(not b.dock_open and b.r.stage=="loosen" and not b.tester_connected,"U or button isolates")
		expect(not b.r.casefile.after and not b.r.get("applied",false),"reopening clears test")
		if errors:return

func physical_keys():
	await setup("keyboard",0,false)
	context="Keyboard input"
	await Route.press(self,"connect")
	await Route.press(self,"response")
	await Route.press(self,"type")
	expect(dock.instruments.keyboard_live,"physical keyboard enabled")
	await key(KEY_F)
	await key(KEY_G)
	await key(KEY_ENTER)
	await key(KEY_LEFT)
	await key(KEY_SLASH)
	var keys:Dictionary=dock.instruments.meter._visited_keys
	expect(keys.has_all(["keyF","keyG","keyEnter","key←","key/"]),"letter, navigation and punctuation returns")
	expect(b.dock_open and dock.instruments.keyboard_live,"letter G stays in keyboard test")
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	expect(dock.available("record"),"two keys and both halves")
	await snap("typing")
	await key(KEY_ESCAPE)
	expect(not dock.instruments.keyboard_live and b.dock_open,"escape returns shortcuts")
	await Route.press(self,"record")
	expect(b.r.casefile.before=={"response":true},"keyboard saved")

func labels():
	context="Readability"
	var largest:=0.
	for kind in Catalog.MODEL:
		var r:=Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
		r.casefile=Diagnosis.fresh(0,true,false,1)
		for answer in Diagnosis.options(r):
			var width:float=dock.bold.get_string_size(answer,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
			expect(width<=262.,kind+" answer "+answer)
			largest=maxf(width,largest)
		for variant in 8:
			r.casefile.variant=variant
			for id in Diagnosis.PROBES:
				var data:=Diagnosis.reading(r,id)
				var height:float=dock.regular.get_multiline_string_size(data.detail,HORIZONTAL_ALIGNMENT_LEFT,366.,16).y
				expect(height<=2.1*dock.regular.get_height(16),kind+" note "+data.detail)
				expect(dock.mono.get_string_size(dock.instruments._display_value(data),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=119.,"value "+id)
	print("Longest answer width ",largest," of 262 pixels")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/three/instruments"))
	await frames()
	await probe_and_load()
	if errors:return
	await physical_keys()
	if errors:return
	await direction_and_guides()
	if errors:return
	await fixture_lead()
	if errors:return
	labels()
	if errors:return
	await retest()
	if errors:return
	await hypotheses()
	if errors:return
	await paired_faults()
	if ui:ui.free()
	if b:b.free()
	print("PASS challenge ",count," captures ",captures," failures ",errors)
	quit(1 if errors else 0)

