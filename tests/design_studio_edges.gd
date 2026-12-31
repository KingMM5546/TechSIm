extends "res://tests/design_studio.gd"
## Select parts both from the physical model and with the keyboard. Exercise
## the entire catalog without a personal save or hidden writes to the draft.
func real_targets():
	await show(Commission.fresh(0),true)
	context="Physical part placement"
	await click("service")
	expect(desk.stage.sites().size()==5 and not desk.targets().has("site0"),"only exposed callouts")
	for i in [1,2,3,4,5]:
		var center:Vector2=desk.stage.anchor(i)
		expect(desk.stage.hit(center)==i,"pick anchor "+str(i))
		await click("site"+str(i))
		expect(desk.slot==i and desk.stage.mode==2,"callout "+str(i))
		if i in desk.stage.rig.out:await click("well"+str(i))
	await click("site5")
	expect(desk.stage.rig.out==[5] and desk.targets().has("site0"),"CPU accessible")
	expect(changed==0,"inspection doesn't edit")
	await click("tests")
	await click("site2")
	expect(desk.probe==2 and desk.calibration()!="","wrong part")
	await click("site0")
	expect(desk.probe==0 and desk.calibration()=="","CPU probe")
	await click("well5")
	await click("run")
	await click("parts")
	expect(desk.tab=="tests" and desk.running,"parts locked in active test")
	await key(KEY_ESCAPE)
	expect(not desk.running and not draft.measured,"escape stops only active run")
	await click("review")
	expect(desk.modal=="fit","review")
	await shot("17_compatible")
	await key(KEY_ESCAPE)
	expect(not desk.modal and not closed,"escape closes only active dialog")
	await click("parts")
	for key0 in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:
		await key(key0)
		expect(desk.slot==key0-KEY_1,"number shortcuts")
	for i in 6:
		await Driver.uncover(self,desk,i)
		for j in 4:
			await click("pick"+str(j))
			expect(draft.draft.parts[i]==j,"catalog "+str(i)+"/"+str(j))
			expect(desk.conflicts==Parts.conflicts(draft.draft.parts),"fit state")
			expect(desk.stage.draft==draft.draft,"model current")
		await shot("20_parts"+str(i))
	for i in 5:
		await click("paint"+str(i))
		expect(desk.stage.draft.finish==i,"finish "+str(i))
	await click("reset")
	await key(KEY_ESCAPE)
	expect(draft.draft.parts==[3,3,3,3,3,3],"decline reset")
	await click("reset")
	await click("confirm")
	expect(draft==Commission.fresh(0),"reset")
	await Driver.select(self,desk,0,3)
	await Driver.select(self,desk,1,1)
	await Driver.select(self,desk,2,3)
	await Driver.select(self,desk,5,3)
	expect(desk.conflicts.size()>=5,"complex mismatch")
	await Driver.refit(self,desk)
	await click("fit")
	await shot("18_many_issues")
	await click("cancel")
	await click("tests")
	await shot("19_interlock")
	await click("run")
	expect(not desk.running and desk.modal=="fit","test interlock")
	await key(KEY_ESCAPE)
	await click("reset")
	await click("confirm")

func refresh_cursor():
	# A background viewport can issue a zero-delta mouse refresh anywhere.
	var ev:=InputEventMouseMotion.new()
	ev.position=Vector2(280.,365.)
	ev.global_position=ev.position
	ev.relative=Vector2.ZERO
	root.push_input(ev,true)

func uninterrupted():
	context="Pointer refresh and focus"
	await click("tests")
	await click("speed")
	var at:Vector2=desk.DIAL
	var end:=at+Vector2(70.,0.)
	motion(at)
	mouse(at,true)
	motion(end,MOUSE_BUTTON_MASK_LEFT)
	refresh_cursor()
	mouse(end,false)
	expect(desk.minutes==15,"synthetic motion cannot change the duration")
	await click("run")
	for i in 4:
		refresh_cursor()
		desk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await frames(3)
	expect(desk.running,"loss of focus did not interrupt the machine")
	await Driver.until_done(self,desk)
	expect(draft.measured==["speed"],"one complete reading")
	await click("run")
	await frames(4)
	await key(KEY_ESCAPE)
	expect(not desk.running and draft.measured==["speed"],"stopped rerun preserves prior measurement")
	await click("reset")
	await click("confirm")

func keys_only():
	context="Keyboard-only reference controls"
	await click("tests")
	await click("noise")
	var mic_at:=Driver.point(self,desk,"micbody")
	await Route.path(self,[mic_at,mic_at+Vector2(-34.8,0.)])
	expect(desk.mic==10,"drag the physical mic")
	await shot("21_distance")
	mic_at=Driver.point(self,desk,"micbody")
	await Route.path(self,[mic_at,mic_at+Vector2(34.8,0.)])
	expect(desk.mic==4,"drag the mic back")
	for i in 39:
		await key(KEY_TAB)
		if desk.focus=="mic":break
	expect(desk.focus=="mic","mic keyboard focus")
	for i in 6:await key(KEY_RIGHT)
	expect(desk.mic==10,"mic calibration")
	for i in 4:
		await key(KEY_TAB)
		if desk.focus=="run":break
	await key(KEY_ENTER)
	expect(desk.running,"keyboard test")
	await Driver.until_done(self,desk)
	expect("noise" in draft.measured,"keyboard test recorded")
	await click("speed")
	await click("less")
	expect(desk.minutes==14,"repeat runs retain the bench setting")
	for i in 39:
		await key(KEY_TAB)
		if desk.focus=="dial":break
	await key(KEY_UP)
	expect(desk.minutes==15,"dial calibration")
	await Driver.test(self,desk,"speed")
	await Driver.test(self,desk,"heat")
	expect(Commission.full(draft),"starter measured")
	var baseline:Dictionary=draft.draft.duplicate(true)
	await Driver.select(self,desk,5,1)
	expect(draft.baseline==baseline,"automatic first pin")
	await Driver.solve(self,desk)
	await click("compare")
	await click("pin")
	await click("cancel")
	expect(draft.baseline==baseline,"decline repin")
	await click("pin")
	await click("confirm")
	expect(draft.baseline==draft.draft,"replace pin")
	await click("parts")
	await click("paint4")
	expect(Commission.full(draft) and not Commission.missing(draft),"paint preserves measurements")
	await click("submit")
	await key(KEY_ESCAPE)
	expect(not closed and not submitted,"no accidental delivery")
	await click("leave")
	expect(closed,"close without submitting")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if "--compact" in OS.get_cmdline_user_args():output+="small_"
	ui=UI.new()
	root.add_child(ui)
	await frames(2)
	await real_targets()
	if errors:return
	await uninterrupted()
	if errors:return
	await keys_only()
	if errors:return
	desk.free()
	ui.free()
	await frames()
	print("PASS studio edge ",count," errors ",errors," captures ",captures)
	quit(0)

