extends "res://tests/design_studio.gd"
## Real viewport input on fresh isolated commissions. Mouse, controller and
## keyboard use the shipping control and command path, including modal races.
var actions:=0
var negatives:=0
var rotated:=0
var current:=""

func shot_step(label:String):
	await frames(16)
	if capture:await shot(current+"-"+label,false)

func gamepad(button:int):
	var e:=InputEventJoypadButton.new()
	e.button_index=button
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await frames(2)

func touch(i:int):
	if errors:return
	var at:Vector2=desk.stage.anchor(i)
	var landed:bool=i in desk.stage.rig.out
	expect(desk.at(at)==("well"+str(i) if landed else "model"),"direct physical position %d = %s"%[i,desk.at(at)])
	if errors:return
	if not landed:expect(desk.stage.hit(at)==i,"physical ray "+str(i))
	motion(at)
	mouse(at,true)
	mouse(at,false)

func route(i:int):
	var old:Dictionary=draft.duplicate(true)
	var prior:int=changed
	var landed:bool=i in desk.stage.rig.out
	var frame:=Engine.get_process_frames()
	touch(i)
	if errors:return
	expect(landed!=(i in desk.stage.rig.out) and desk.note_time>0. and Engine.get_process_frames()==frame,"single input tick feedback "+str(i))
	expect(prior==changed and old==draft,"physical movement is local "+str(i))
	actions+=1
	await frames(17)
	var part:Node3D=desk.stage._bounds[i][0]
	if landed:expect(part.transform.is_equal_approx(Transform3D.IDENTITY),"seated pose "+str(i))
	else:expect(desk.stage.well(i).has_point(desk.stage.anchor(i)),"tray capture "+str(i))
	for j in desk.Service.BAYS:
		if j in desk.stage.rig.out:continue
		var other:Node3D=desk.stage._bounds[j][0]
		expect(other.transform.is_equal_approx(Transform3D.IDENTITY),"other installed parts stay fitted "+str(j))
	expect(desk.stage.tower.harness.visible==(4 not in desk.stage.rig.out),"no floating power lead")

func blocked(i:int,reason:String):
	if errors:return
	var old:Dictionary=draft.duplicate(true)
	var tray:Array=desk.stage.rig.out.duplicate()
	touch(i)
	expect(tray==desk.stage.rig.out and desk.warning and desk.note.contains(reason),"blocked with "+reason)
	expect(draft==old,"blocked action cannot spend")
	negatives+=1

func turn_supply():
	await key(KEY_HOME)
	await frames(18)
	for n in 9:
		if n:await key(KEY_LEFT if n<=4 else KEY_RIGHT)
		no_crossings()
		var id:="site4"
		if not desk.targets().has(id):continue
		var tip:Vector2=desk.stage.anchor(4)
		var label:Vector2=desk.stage.watts()
		var box:Rect2=desk.targets()[id]
		var direction:=label.direction_to(tip).dot(tip.direction_to(box.get_center()))
		expect(direction>.54 and desk.stage.hit(tip)==4,"leader travels away from wattage on upper lip")
		expect(box.size==Vector2(32.,32.) and desk.at(box.get_center())==id,"32 unit supply target")
		rotated+=1
		if n==2 and capture:await shot(current+"-psu-angle",false)
		if errors:return
	await key(KEY_HOME)
	await frames(17)

func no_crossings():
	var caps:Dictionary=desk.stage.sites()
	for a in caps:
		for b in caps:
			if a>=b:continue
			var start:Vector2=desk.stage.anchor(int(a.right(1)))
			var end:Vector2=desk.stage.anchor(int(b.right(1)))
			expect(Geometry2D.segment_intersects_segment(start,caps[a].get_center(),end,caps[b].get_center())==null,"distinct leaders "+a+" / "+b)

func task(index:int):
	current=Commission.BRIEFS[index].model
	context=current+" physical"
	await show(Commission.fresh(index),index==1)
	await click("service")
	await shot_step("01-service")
	expect(not desk.stage.rig.out and not desk.targets().has("site0"),"no free separation")
	expect(desk.stage.hit(desk.stage.anchor(0))!=0,"CPU covered")
	await turn_supply()
	if errors:return
	var center:Vector2=desk.stage.anchor(5)
	motion(center)
	mouse(center,true)
	desk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(center,false)
	expect(not desk.stage.rig.out,"focus cancels tentative lift")
	await blocked(1,"first")
	await route(5)
	await shot_step("02-cooler")
	no_crossings()
	await route(0)
	if errors:return
	await blocked(5,"CPU")
	await route(2)
	await route(4)
	await route(1)
	await shot_step("03-clear")
	if errors:return
	expect(desk.stage.rig.out.size()==5 and desk.stage.sites().size()<=1,"five separate actions before full clearance")
	await blocked(0,"mainboard")
	await click("closed")
	expect(desk.stage.mode==2 and desk.warning,"lid interlocked")
	await click("leave")
	expect(desk.modal=="pack" and not closed,"intentional decision on leaving a loose assembly")
	await key(KEY_ESCAPE)
	for n in [1,4,2,0,5]:
		await route(n)
		if errors:return
	await shot_step("04-refitted")
	expect(changed==0 and not desk.stage.rig.out,"all inspection interactions read-only")
	context=current+" sensor"
	await click("tests")
	await click("sensor1")
	await click("run")
	expect(not desk.running and not draft.measured and desk.probe==1,"wrong heat probe")
	await click("sensor0")
	expect(desk.warning and desk.probe==1,"no attaching through cooler")
	await click("handle")
	await frames(18)
	var source:=Driver.point(self,desk,"lead")
	var at:Vector2=desk.stage.anchor(0)
	motion(source)
	mouse(source,true)
	motion(at,MOUSE_BUTTON_MASK_LEFT)
	await shot_step("05-attach")
	mouse(at,false)
	expect(desk.probe==0 and desk.targets().has("lead_tip"),"exposed CPU probe")
	if errors:return
	await shot_step("06-attached")
	await click("run")
	expect(not desk.running and desk.warning,"no running without a cooler")
	await click("well5")
	await frames(18)
	expect(desk.stage.probe_hidden(0),"ring under installed cooler")
	at=Driver.point(self,desk,"lead_tip")
	expect(desk.at(at)=="lead_tip","idle internal CPU ring is the drag grip")
	await click("run")
	await frames(18)
	expect(desk.running and desk.stage._power and desk.stage.tower.panel.visible,"sealed run")
	expect(desk.stage.tower.panel.position==Vector3.ZERO and not desk.targets().has("lead_tip"),"sealed sensor cannot be dragged")
	await shot(current+"-07-under-load",false)
	await click("service")
	expect(desk.running and desk.stage.mode==1 and not desk.stage.rig.out,"no lift under load")
	await Driver.until_done(self,desk)
	expect(changed==1 and draft.measured==["heat"],"one persisted reading")
	await click("lead")
	expect(desk.probe<0 and draft.measured==["heat"],"disconnect preserves measurement")
	await click("leave")
	expect(closed,"leave fully assembled")
	await show(draft,true)
	expect(desk.probe==0 and not desk.stage.rig.out and draft.measured==["heat"],"reopen with fitted sensor")
	await click("heat")
	await shot_step("08-reopened")
	await Driver.solve(self,desk)
	if errors:return
	await click("parts")
	await click("service")
	await frames(18)
	if index==2:
		expect(Parts.SUPPLIES[draft.draft.parts[4]].psu=="ATX","large supply run")
		current+="-ATX"
		await turn_supply()
		await shot_step("09-large")
	await route(5)
	await click("submit")
	expect(not submitted and desk.warning and not desk.modal,"no loose submission")
	await route(5)
	await Driver.submit(self,desk)
	expect(submitted and closed,"submitted assembled")
	if errors:return
	await show(draft,true)
	var before:Dictionary=draft.duplicate(true)
	await click("parts")
	await click("service")
	await key(KEY_1)
	await gamepad(JOY_BUTTON_X)
	expect(not desk.stage.rig.out and changed==0 and draft==before,"archive immutable")
	await click("leave")
	print("Studio ",current," complete. Actions ",actions," negative ",negatives," rotations ",rotated)

func routes():
	context="Keyboard and controller"
	await show(Commission.fresh(0),true)
	var prior:Dictionary=draft.duplicate(true)
	await gamepad(JOY_BUTTON_DPAD_RIGHT)
	expect(desk.focus=="parts","controller target focus")
	await gamepad(JOY_BUTTON_DPAD_LEFT)
	expect(desk.focus==desk.targets().keys().back(),"controller reverse traversal")
	await gamepad(JOY_BUTTON_Y)
	expect(desk.stage.mode==2 and not desk.stage.rig.out,"controller inspect in place")
	await key(KEY_1)
	expect(desk.slot==0 and desk.focus=="handle" and desk.service_action()==5,"CPU shortcut foregrounds cooler")
	await key(KEY_ENTER)
	expect(desk.stage.rig.out==[5],"lift cooler")
	await key(KEY_ENTER)
	expect(desk.stage.rig.out==[5,0],"lift CPU")
	await key(KEY_6)
	await key(KEY_ENTER)
	expect(desk.stage.rig.out==[5],"refit prerequisite")
	await key(KEY_ENTER)
	expect(not desk.stage.rig.out,"refit cooler")
	await gamepad(JOY_BUTTON_RIGHT_SHOULDER)
	expect(desk.slot==0,"controller slot wrap")
	await gamepad(JOY_BUTTON_X)
	await gamepad(JOY_BUTTON_A)
	expect(desk.stage.rig.out==[5,0],"controller lift")
	await gamepad(JOY_BUTTON_B)
	expect(desk.modal=="pack","controller leave guard")
	await gamepad(JOY_BUTTON_B)
	expect(not desk.modal and not closed,"controller cancel")
	await gamepad(JOY_BUTTON_X)
	await gamepad(JOY_BUTTON_X)
	expect(not desk.stage.rig.out and prior==draft and changed==0,"controller assembly and no edits")
	await Driver.uncover(self,desk,3)
	await click("pick1")
	expect(draft.draft.parts[3]==1 and desk.stage.rig.out.size()==5,"replacement enclosure only when clear")
	await click("reset")
	await click("confirm")
	expect(not desk.stage.rig.out and draft==prior,"reset discards physical session")
	await click("leave")

func run():
	output="res://build/four/parts/studio"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	ui=UI.new()
	root.add_child(ui)
	await frames(2)
	for i in 3:
		await task(i)
		if errors:return
	await routes()
	if errors:return
	expect(rotated>=18,"both supplies through multiple views")
	desk.free()
	ui.free()
	await frames(3)
	print("PASS physical studio ",count," checks ",captures," shots ",actions," same tick commands ",negatives," blocked commands ",rotated," supply angles.")
	quit(0)
