extends "res://tests/practice3.gd"
## Optional scope in a real connected fixture. No direct diagnosis changes.
const Trace=preload("res://bench/sweep.gd")
var panel

func instrument(key_name:String):
	if errors:return
	expect(panel.entry.has(key_name),"scope "+key_name)
	if not errors:await click(panel.entry[key_name].get_center())

func ready_for_capture():
	motion(Vector2(333,46))
	await frames(5)
	expect(panel.metric_errors.is_empty(),"scope lettering "+str(panel.metric_errors))

func examples():
	if errors:return
	panel=game.ui.modal
	var acq=panel.electrical
	await ready_for_capture()
	if errors:return
	expect(acq.jack==[5,1] and acq.base==4 and panel.entry.has("hold"),"initial targets")
	await snap("02_connected")
	await instrument("ghost")
	await key(KEY_RIGHT)
	expect(acq.ghost and panel.page==1,"nominal reference")
	await instrument("pick1")
	await instrument("jack2")
	expect(acq.active==1 and acq.jack==[5,2],"adjacent channel")
	await ready_for_capture()
	await snap("03_reference")
	await click(panel.ORIGIN[0],panel.jack_point(4))
	expect(acq.jack==[4,2] and acq.active==0,"patch cord moves")
	await instrument("ac")
	await instrument("trigger")
	await instrument("trigger")
	expect(acq.ac and acq.slope==0 and not acq.locked,"AC free run")
	await click(panel.CENTERS[0],panel.CENTERS[0]+Vector2.DOWN*39.)
	expect(acq.gain==2 and acq.scale_v()==.1,"drag volts")
	var pos:Vector2=panel.CENTERS[1]
	mouse(pos,true,MOUSE_BUTTON_WHEEL_DOWN)
	mouse(pos,false,MOUSE_BUTTON_WHEEL_DOWN)
	await frames()
	expect(acq.base==3,"wheel time")
	await click(panel.CENTERS[2],panel.CENTERS[2]+Vector2.UP*16.)
	expect(is_equal_approx(acq.trigger,.04),"set threshold")
	await instrument("jack0")
	await key(KEY_B)
	await key(KEY_2)
	expect(acq.jack==[0,1],"shortcuts")
	await instrument("hold")
	var stop:float=acq.phase
	await frames(10)
	expect(acq.paused and acq.phase==stop,"frozen")
	await instrument("ruler")
	var grid:Rect2=panel.GRID
	await click(grid.position+grid.size*Vector2(.56,.5),grid.position+grid.size*Vector2(.8,.5))
	expect(absf(acq.times()-6.3)<.04,"cursor spacing")
	await ready_for_capture()
	await snap("04_noise")
	await instrument("reset")
	await instrument("ruler")
	await instrument("ghost")
	await key(KEY_SPACE)
	expect(acq.jack==[5,1] and acq.paused and acq.ghost and acq.rulers and not acq.ac,"reset then freeze")
	# Align marker 2 to the following rising edge for a one-frame interval.
	await click(grid.position+grid.size*Vector2(.57,.5),grid.position+grid.size*Vector2(.4825,.5))
	expect(absf(acq.times()-acq.period)<.011,"frame at 160 Hz")
	for i in panel.PAGES:
		await instrument("next")
		expect(panel.page==(i+1)%panel.PAGES,"all field guide pages")
		if panel.page==4:
			await ready_for_capture()
			await snap("05_pulses")
	await instrument("prev")
	expect(panel.page==panel.PAGES-1,"wrap previous")
	motion(panel.jack_point(1))
	mouse(active_cursor,true)
	motion(Vector2(1073,457),MOUSE_BUTTON_MASK_LEFT)
	panel.lost_focus()
	mouse(panel.jack_point(4),false)
	expect(acq.jack==[5,1] and panel.dragging_lead==-1,"release on focus loss")
	await ready_for_capture()
	await key(KEY_ESCAPE)
	expect(game.mode=="bench" and game.bench.dock_open and game.bench.tester_connected,"return to same fixture")

func run():
	tech=true
	folder="res://build/three/waves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"fixture")
	before=game.d.duplicate(true)
	files=signatures()
	await button("Practice")
	await button(Catalog.DEVICE.pc)
	await button("Choose a fault")
	await button("Double   /   "+Diagnosis.Book.title("pc",6))
	await button("Begin practice")
	if errors:return
	var b=game.bench
	expect(game.practice.active and game.mode=="bench" and b.kind()=="pc" and b.r.casefile.variant==6,"desktop double fault")
	await key(KEY_G)
	game.open_wavebench()
	expect(game.mode=="bench" and not game.dock.targets().has("waveform"),"scope requires connection")
	await Meter.press(self,"connect")
	await snap("01_tests")
	var old:Dictionary=b.r.duplicate(true)
	await Meter.press(self,"waveform")
	expect(game.mode=="wavebench","tester opens scope")
	await examples()
	if errors:return
	expect(old==b.r,"analysis does not record or guess")
	await Meter.test(self,"supply")
	await Meter.test(self,"path")
	await Meter.test(self,"load")
	expect(Diagnosis.ready(b.r),"evidence via official instruments")
	await Meter.diagnose(self,6)
	await frames(3)
	if game.mode=="lesson":await button("Back to the repair")
	await Meter.press(self,"isolate")
	if game.mode=="lesson":await button("Back to the repair")
	await inside("06_pc")
	if errors:return
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.press(self,"isolate")
	var refit:Dictionary=b.r.duplicate(true)
	await Meter.press(self,"waveform")
	expect(game.mode=="wavebench","retest scope")
	if errors:return
	panel=game.ui.modal
	await instrument("ghost")
	await instrument("hold")
	await ready_for_capture()
	var acq=panel.electrical
	expect(acq.locked,"strong enough return to acquire")
	for i in 161:
		for ch in 2:expect(is_equal_approx(acq.value(ch,i/160.),acq.value(ch,i/160.,true)),"repaired matches reference")
	await snap("07_repaired")
	await instrument("exit")
	if errors:return
	expect(game.mode=="bench" and refit==b.r and not b.complete(),"no automatic verification")
	for id in Diagnosis.requirements(b.r):await Meter.test(self,id)
	expect(b.complete(),"repaired and signed off")
	await Meter.press(self,"done")
	for i in 6:
		if game.mode!="bench":break
		await key(KEY_ESCAPE)
	expect(game.mode=="practice_result","isolated lab result")
	check_data()
	await finish()

