extends "res://tests/instruments.gd"
## Uses the public Studio control with the shipping fonts and viewport. These
## independent records are never attached to a career or personal saves.
const Studio=preload("res://ui/design_studio.gd")
const Commission=preload("res://lab/commission.gd")
const Parts=preload("res://lab/parts.gd")
const Driver=preload("res://tests/design_studio_route.gd")
const Sounds=preload("res://audio/extension.gd")
var desk
var draft:Dictionary
var changed:=0
var submitted:=false
var closed:=false
var output:="res://build/three/design/"
class Log:
	var sounds:=[]
	func play(id:String):sounds.append(id)

func show(d:Dictionary,reduce:=false):
	if is_instance_valid(desk):desk.free()
	draft=d
	changed=0
	submitted=false
	closed=false
	game={"mode":"studio","ui":ui,"cues":Log.new(),"reduced":reduce,"assist":false}
	desk=Studio.new()
	ui.add_child(desk)
	desk.setup(game,draft,d.draft.brief)
	desk.changed.connect(commit)
	desk.close_requested.connect(close)
	desk.submit_requested.connect(submit)
	await frames(4)

func commit():
	changed+=1
	expect(Commission.valid(draft,draft.draft.brief),"valid on changed")
func close():
	closed=true
	if desk.get_parent():desk.get_parent().remove_child(desk)
func submit():
	expect(not submitted and not Commission.missing(draft),"eligible submission")
	submitted=true
	draft.submitted=true
	close()

func shot(name0:String,steady:=true):
	if not capture or errors:return
	if steady:await frames(16)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(output+name0+".png")==OK,"image")
	captures+=1

func click(id:String):await Driver.press(self,desk,id)

func first_project():
	context="June commission"
	await show(Commission.fresh(0))
	await shot("01_welcome")
	var center:=Driver.point(self,desk,"model")
	var yaw:float=desk.stage.yaw
	await Route.path(self,[center,center+Vector2(-91.,28.)])
	expect(abs(desk.stage.yaw-yaw)>.5 and changed==0,"rotate stays local")
	await click("larger")
	await frames(3)
	expect(desk.stage.zoom>1.,"zoom in")
	await click("closed")
	await click("paint2")
	await shot("02_paint")
	await click("service")
	await shot("03_service")
	await click("tests")
	await click("run")
	expect(not desk.running and not draft.measured,"unconfigured test blocked")
	await click("sensor1")
	await click("run")
	expect(not desk.running and desk.warning,"wrong probe")
	await click("sensor0")
	expect(desk.probe==1,"cooler blocks CPU access until lifted")
	await click("handle")
	await frames(16)
	await click("sensor0")
	expect(desk.probe==0 and desk.stage.rig.out==[5],"CPU exposed with probe attached")
	await click("run")
	expect(not desk.running and not draft.measured,"cannot test without cooler")
	await click("well5")
	var start_button:=Driver.point(self,desk,"run")
	mouse(start_button,true)
	desk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	mouse(start_button,false)
	expect(not desk.running and not draft.measured,"focus loss cancels an unfinished press")
	await click("run")
	await frames(10)
	desk.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(desk.running and not draft.measured,"a started workload runs hands-free")
	await click("run")
	expect(not desk.running and not draft.measured,"manual stop")
	await click("service")
	await frames(15)
	await click("run")
	expect(desk.running and not desk.stage.seated() and desk.progress==0.,"power waits for assembly")
	await frames(3)
	await shot("04_reseat",false)
	await frames(17)
	expect(desk.stage.seated() and desk.stage._power and desk.stage.tower.panel.visible,"powered assembled cutaway")
	expect(desk.stage.tower.panel.position==Vector3.ZERO,"side panel seated")
	await frames(18)
	await shot("04_live_heat",false)
	await click("service")
	expect(desk.stage.mode==1 and desk.running,"cannot move components under load")
	await Driver.until_done(self,desk)
	expect(desk.known("heat"),"heat measured")
	await shot("05_heat_result")
	await click("noise")
	await click("run")
	expect(not desk.running,"fixed acoustic distance")
	await Driver.prepare(self,desk,"noise")
	await click("run")
	await frames(31)
	await shot("06_live_noise",false)
	await Driver.until_done(self,desk)
	expect(desk.known("noise"),"acoustic test")
	await shot("06_noise")
	await click("speed")
	await click("run")
	expect(not desk.running,"duration required")
	await Driver.test(self,desk,"speed")
	expect(Commission.full(draft) and not desk.passed("noise"),"starter misses acoustic target")
	await shot("07_speed")
	await click("submit")
	expect(not desk.modal and not submitted,"cannot submit missed target")
	await click("compare")
	await shot("08_compare")
	await click("pin")
	expect(draft.baseline==draft.draft,"baseline pinned")
	var start:Dictionary=draft.baseline.duplicate(true)
	await Driver.select(self,desk,1,3)
	expect(desk.conflicts and not draft.measured,"conflicts and invalidation")
	await click("review")
	await shot("09_conflicts")
	await click("conflict0")
	expect(desk.tab=="parts" and not desk.modal,"inspect mismatch")
	await click("compare")
	await click("restore")
	await click("confirm")
	expect(draft.draft==start and Commission.full(draft),"restore baseline")
	await Driver.select(self,desk,5,1)
	await shot("10_cooling")
	await Driver.solve(self,desk)
	if errors:return
	await click("compare")
	await shot("11_compared")
	await click("preview")
	expect(desk.stage.draft==draft.baseline,"visualize prior")
	await click("restore")
	await click("confirm")
	expect(draft.draft==start and Commission.full(draft),"two-way swap")
	await click("restore")
	await click("confirm")
	expect(not Commission.missing(draft),"restored solution")
	await click("submit")
	await shot("12_submit")
	await click("cancel")
	expect(not submitted,"submit cancellation")
	await Driver.submit(self,desk)
	expect(submitted and closed,"submit closes")
	await show(draft,true)
	expect(desk.mic==10 and desk.minutes==15 and desk.probe==0,"archive retains test conditions")
	var snapshot:=draft.duplicate(true)
	await shot("13_archive")
	await click("parts")
	await click("pick0")
	await click("closed")
	await click("tests")
	await click("speed")
	await shot("14_archive_plot")
	expect(not desk.targets().has("run") and not desk.targets().has("paint0"),"readonly actions")
	expect(draft==snapshot and changed==0,"archive immutable")
	await click("leave")
	expect(closed,"close archive")

func second_project(i:int):
	context="Additional commission "+str(i)
	await show(Commission.fresh(i),true)
	await click("reset")
	await click("confirm")
	await shot("15_owner"+str(i))
	await Driver.solve(self,desk)
	if errors:return
	await click("compare")
	await click("pin")
	await click("closed")
	await shot("16_solved"+str(i))
	for id in Commission.TESTS:
		expect(is_equal_approx(desk.curve(id,1.),desk.value(Parts.measure(draft.draft.parts),id)),"exact endpoint "+id)
	await Driver.submit(self,desk)
	expect(submitted and closed,"submitted "+str(i))
	for id in game.cues.sounds:
		expect(id in Sounds.UI or id in Sounds.TOOLS or id=="back","existing cue "+id)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if "--compact" in OS.get_cmdline_user_args():output+="small_"
	ui=UI.new()
	root.add_child(ui)
	await frames(2)
	await first_project()
	if errors:return
	for i in [1,2]:
		await second_project(i)
		if errors:return
	if is_instance_valid(desk):desk.free()
	ui.free()
	await frames()
	print("PASS studio ",count," errors ",errors," captures ",captures)
	quit(0)

