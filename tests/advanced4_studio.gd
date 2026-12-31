extends "res://tests/design_studio_edges.gd"
## One viewport process covers all three builds, partials, failures, and
## keyboard operation. The same source drives the original isolation tests.
func run():
	output="res://build/four/advanced/studio"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	ui=UI.new()
	root.add_child(ui)
	await frames(2)
	await leads()
	if errors:return
	await first_project()
	for i in [1,2]:
		if errors:return
		await second_project(i)
	if errors:return
	await real_targets()
	if errors:return
	await uninterrupted()
	if errors:return
	await keys_only()
	if errors:return
	if is_instance_valid(desk):desk.free()
	ui.free()
	await frames(3)
	print("PASS advanced studio ",count," checks ",captures," captures")
	quit(0)


func leads():
	context="Instrument lead on 3D parts"
	await show(Commission.fresh(0),true)
	await click("tests")
	await click("service")
	var socket:=Driver.point(self,desk,"lead")
	if errors:return
	var memory:=Driver.point(self,desk,"site2")
	motion(socket)
	mouse(socket,true)
	motion(memory,MOUSE_BUTTON_MASK_LEFT)
	await shot("22_hold")
	mouse(memory,false)
	expect(desk.probe==2 and not desk.calibration().is_empty(),"lead binds to actual memory")
	await click("run")
	expect(not desk.running and draft.measured.is_empty(),"wrong attachment blocks run")
	await shot("23_wrong")
	await click("handle")
	var processor:Vector2=desk.stage.anchor(0)
	for cancel in ["escape","focus","other","outside"]:
		motion(socket)
		mouse(socket,true)
		motion(processor,MOUSE_BUTTON_MASK_LEFT)
		match cancel:
			"escape":await key(KEY_ESCAPE)
			"focus":desk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"other":
				mouse(processor,true,MOUSE_BUTTON_RIGHT)
				mouse(processor,false,MOUSE_BUTTON_RIGHT)
			"outside":
				motion(Vector2(600,686),MOUSE_BUTTON_MASK_LEFT)
				mouse(Vector2(600,686),false)
		mouse(processor,false)
		expect(desk.probe==2 and not desk.held and not closed,"cancel lead safely by "+cancel)
		if errors:return
	for i in [3,4,1,2,0]:
		var part:Vector2=desk.stage.anchor(i)
		motion(socket)
		mouse(socket,true)
		motion(part,MOUSE_BUTTON_MASK_LEFT)
		if i==0:await shot("24_attach")
		mouse(part,false)
		expect(desk.probe==i,"bind physical model part "+str(i))
	expect(changed==0,"placement alone does not edit parts or enter measurements")
	await shot("25_seated")
	# The new CPU callout may have displaced a neighbouring cap.
	memory=Driver.point(self,desk,"site2")
	var tip:=Driver.point(self,desk,"lead_tip")
	expect(desk.at(tip)=="lead_tip","physical CPU tip owns its drag target")
	if errors:return
	motion(tip)
	mouse(tip,true)
	motion(memory,MOUSE_BUTTON_MASK_LEFT)
	mouse(memory,false)
	expect(desk.probe==2 and desk.stage.yaw==desk.stage.YAWS[2],"tip to memory without turning, probe=%d yaw=%.3f"%[desk.probe,desk.stage.yaw])
	tip=Driver.point(self,desk,"lead_tip")
	motion(tip)
	mouse(tip,true)
	motion(socket,MOUSE_BUTTON_MASK_LEFT)
	mouse(socket,false)
	expect(desk.probe==-1 and not desk.targets().has("lead_tip"),"dropping the tip on its socket disconnects")
	await click("site0")
	expect(not desk.targets().has("submit"),"no redundant test navigation on an unread test")
	await click("well5")
	await click("run")
	expect(desk.running and not desk.targets().has("lead"),"lead locks while sampling")
	await frames(58)
	expect(draft.measured==["heat"] and changed==1,"one reading persisted")
	expect(desk.targets().has("submit"),"next test appears after a reading")
	await click("lead")
	expect(desk.probe==-1 and draft.measured==["heat"],"release preserves completed readings")
	await click("lead")
	expect(desk.stage.mode==2 and not desk.stage.rig.out,"tap lead to open service without separating parts")
