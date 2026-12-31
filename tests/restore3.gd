extends "res://tests/orientation3.gd"
# Independent full scene. Existing input helpers compress positioning. Only
# substitute the save backend, seeded with ordinary first-day tickets.
class Seeded:
	extends "res://shop/season.gd"
	func available()->bool:
		save_path="res://build/three/qa-review3/seeded-%d.save"%OS.get_process_id()
		if begin(true,Repair.layout(),95471,true)!="":return false
		if open()!="" or tick(45.)!="" or accept_all()!="":return false
		return save_game()==""
	func save_game()->String:
		if not save_path.begins_with("res://build/three/qa-review3/"):return "Fixture save path rejected"
		return super.save_game()
	func load_game()->String:
		if not save_path.begins_with("res://build/three/qa-review3/"):return "Fixture load path rejected"
		return super.load_game()

var pristine:=PackedByteArray()
var campaign:={}
var arrivals:=[]
var old_timer:=0.
func untouched(tag:String):
	var path:String=game.shop.save_path
	var bytes:=FileAccess.get_file_as_bytes(path)
	print(tag," memory=",campaign==game.d," bytes=",bytes==pristine," queue=",game.shop.events==arrivals," timer=",game.save_timer==old_timer," mode=",game.mode)
	expect(pristine==bytes and not FileAccess.file_exists(path+".bak"),tag+" career file unchanged")
	expect(not game.practice.active and campaign==game.shop.data and campaign==game.d and game.shop.events==arrivals and game.save_timer==old_timer,tag+" career memory/events/timer restored")
	expect(not game.started and game.save_exists and game.save_error=="",tag+" title flags normal")

func chance(title:String):
	print("HUD ",title," pane=",game.dock.instruments.now()," task=",game.ui.paper.info.get("task", "")," display=",game.ui.paper.info.get("number","")," meter=",game.ui.paper.info.get("cash",""))
	expect(game.save_error.is_empty(),title+" no save issue")

func to_report():
	for i in 5:
		if game.mode=="practice_result":break
		await key(KEY_ESCAPE)
	expect(game.mode=="practice_result","review reached")


func notes_probe(tag:String,after:bool):
	var r_before:Dictionary=game.bench.r.duplicate(true)
	await key(KEY_J)
	await button("Measurements")
	await card("notebook "+tag)
	var chart=game.notes.chart
	expect(is_instance_valid(chart),"chart loaded")
	if errors:return
	var a:Dictionary=chart.data.supply[0]
	var b:Dictionary=chart.data.supply[1]
	print("Notebook ",tag," supply=",chart.value_text(a)," -> ",chart.value_text(b)," focus=",chart.focus_id," visual=",chart.value_text(chart.data.visual[0])," -> ",chart.value_text(chart.data.visual[1])," response=",chart.value_text(chart.data.response[0])," -> ",chart.value_text(chart.data.response[1]))
	expect(a.value==0.0 and a.suspect and chart.data.visual[0].value==1.0,"intake unchanged")
	expect(chart.data.path==[{},{}],"no unmeasured continuity")
	expect(chart.data.response[0].is_empty() and chart.data.load[0].is_empty(),"no invented intake results")
	expect(chart.focus_id==(4 if after else 2),"most recent reading gets focus")
	if after:
		expect(b.value>=4.8 and b.value<=5.2 and not b.suspect,"healthy voltage after test")
		expect(chart.data.response[1].value==100.0 and chart.data.visual[1].value==0.0,"post measurements only")
	else:
		for pair in chart.data.values():expect(pair[1].is_empty(),"no stale retest")
	var origin:Vector2=chart.global_position
	var first_focus:int=chart.focus_id
	await click(origin+Vector2(119.,221.))
	expect(chart.focus_id==first_focus,"blank row ignores click")
	await click(origin+Vector2(128.,130.))
	expect(chart.focus_id==0 and game.notes.topic.text.begins_with("Supply") and "No feed" in game.notes.observations.text,"pointer selected supply")
	expect(game.notes.verified.visible==after,"retest description visibility")
	await key(KEY_DOWN)
	expect(chart.focus_id==2 and game.notes.topic.text.begins_with("Inspection"),"arrow skips blank row")
	await key(KEY_UP)
	expect(chart.focus_id==0,"up returns to supply")
	await button("Instrument guide")
	await button("Back")
	await frames(3)
	expect(is_instance_valid(game.notes.chart) and game.notes.chart.data.supply==[a,b],"guide return preserves evidence")
	await button("Return to bench")
	await frames(3)
	expect(game.mode=="bench" and game.bench.r==r_before,"notebook read-only")

func drills():
	await button("Practice")
	await card("practice menu")
	await button("Wireless controller")
	await button("Choose a fault")
	await card("known menu")
	await button("Battery lead")
	await card("known setup")
	await button("Begin practice")
	await frames(4)
	expect(game.practice.active and not game.practice.blind and game.mode=="bench" and not game.bench.powered,"manual known")
	chance("practice start")
	await key(KEY_J)
	await card("J notes")
	await button("Measurements")
	await card("empty notebook")
	expect(not is_instance_valid(game.notes.chart),"no chart before observations")
	await button("Return to bench")
	await key(KEY_B)
	await card("B tools")
	await button("Use electric")
	expect(game.mode=="bench" and game.bench.powered and game.d.powered,"temporary driver")
	expect(pristine==FileAccess.get_file_as_bytes(game.shop.save_path) and not campaign.powered,"driver never reached file")
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.test(self,"supply")
	await Meter.press(self,"visual")
	await Meter.measure(self,"visual")
	chance("record ready")
	await Meter.press(self,"record")
	await notes_probe("pre-diagnosis",false)
	await Meter.press(self,"report")
	await Meter.press(self,"fault0")
	chance("diagnosis")
	await Meter.press(self,"submit")
	await frames(4)
	if game.mode=="lesson":
		await card("practice lesson")
		await button("Back to the repair")
	var b=game.bench
	expect(b.r.stage=="loosen","drill diagnosed")
	await key(KEY_1)
	await key(KEY_X)
	for i in 4:await turn("screw"+str(i))
	await key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	await process_frame
	# In uncoached work the microscope follows the player’s pointer.
	motion(target("plug"))
	await frames(2)
	print("Entering scope above ",b.hover)
	await key(KEY_C)
	await key(KEY_3)
	print("Scope position ",b.parts_lens," plug=",b.target_at("plug")," socket=",b.target_at("socket"))
	if not b.target_at("plug").is_finite() or not b.target_at("socket").is_finite():await key(KEY_ESCAPE)
	await click(target("plug"),target("socket"))
	await key(KEY_2)
	if b.view=="scope" and not b.target_at("lead").is_finite():await key(KEY_ESCAPE)
	await click(target("lead"))
	if b.view=="scope":await key(KEY_ESCAPE)
	expect(b.r.connected and b.r.routed,"lead fixed")
	await key(KEY_T)
	await key(KEY_SPACE)
	await click(target("cover"))
	await key(KEY_X)
	await key(KEY_1)
	for i in 4:
		await click(target("slot"+str(i)))
		await turn("screw"+str(i))
	expect(b.r.stage=="test","case closed")
	await key(KEY_G)
	await Meter.press(self,"connect")
	for id in ["supply","visual","response","load"]:await Meter.test(self,id)
	expect(b.r.tested,"drill complete")
	chance("completed")
	await Meter.press(self,"done")
	if game.mode=="bench":chance("completed dock closed")
	await notes_probe("verified",true)
	await key(KEY_U)
	expect(b.r.stage=="loosen","U reopened")
	await notes_probe("reopened",false)
	await key(KEY_1)
	await turn("screw0")
	await key(KEY_U)
	expect(b.r.stage=="tighten","reverse partial opening")
	await click(target("slot0"))
	await turn("screw0")
	expect(b.r.stage=="test","resealed")
	await key(KEY_G)
	await Meter.press(self,"connect")
	for id in ["supply","visual","response","load"]:await Meter.test(self,id)
	expect(b.r.tested,"second qualification")
	await Meter.press(self,"done")
	await to_report()
	await card("practice report")
	expect(game.practice.summary==1,"one result")
	await button("Back to title")
	await frames(5)
	untouched("verified exit")

func blind():
	await button("Practice")
	await button("Wireless mouse")
	await button("Blind case")
	await card("blind setup")
	var original:int=game.practice.fault
	await button("Begin practice")
	await frames(3)
	expect(game.practice.active and game.practice.blind and game.mode=="bench" and game.bench.kind()=="mouse","blind mouse")
	await key(KEY_J)
	await card("blind notes")
	await key(KEY_ESCAPE)
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.test(self,"supply")
	await to_report()
	await card("unfinished")
	await button("Keep working")
	expect(game.bench.r.casefile.before.size()==1,"partial retained")
	await to_report()
	await button("Restart case")
	await button("Begin practice")
	expect(game.bench.r.casefile.before.is_empty() and game.practice.fault==original,"restart same blind case")
	await to_report()
	await button("Leave practice")
	await button("Back to title")
	await frames(3)
	untouched("blind retry and discard")

func career():
	await button("Continue")
	expect(game.mode=="walk" and game.d.jobs.size()==5 and not game.d.powered and game.d.skill.seen.is_empty(),"resume independent career")
	await enter("05")
	expect(game.mode=="bench" and not game.d.skill.seen.has("start") and not game.bench.has_tester(),"no tutorial consumed by missing tester")
	await exit_bench()
	await enter("01")
	expect(game.mode=="lesson" and game.d.skill.seen.has("start"),"first valid tutorial")
	await button("Skip guided testing")
	await key(KEY_G)
	await Meter.press(self,"connect")
	await Meter.test(self,"supply")
	await Meter.press(self,"report")
	await Meter.press(self,"fault0")
	chance("insufficient evidence")
	expect(not game.dock.available("submit"),"unguided needs cross check")
	await Meter.press(self,"list")
	await Meter.test(self,"visual")
	await Meter.press(self,"report")
	await Meter.press(self,"fault0")
	chance("enough evidence")
	await Meter.press(self,"submit")
	await frames(3)
	if game.mode=="lesson":
		await card("unguided first encounter")
		await button("Back to the repair")
	expect(game.bench.r.stage=="loosen" and Journal.valid(game.d) and game.save_error.is_empty(),"career persists")
	await exit_bench()

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/three/qa-review3"))
	game=Scene.instantiate()
	game.shop=Seeded.new()
	root.add_child(game)
	await frames(7)
	expect(game.fixture and game.shop.save_path.begins_with("res://build/three/qa-review3/"),"private save only")
	expect(game.save_exists and game.d.jobs.size()==5,"saved career")
	await card("continue")
	pristine=FileAccess.get_file_as_bytes(game.shop.save_path)
	campaign=game.d.duplicate(true)
	arrivals=game.shop.events.duplicate(true)
	old_timer=game.save_timer
	await drills()
	if not errors:await blind()
	if not errors:await career()
	print("Practice first-play checks=",count," failed=",errors," frame=",Engine.get_process_frames()," private file=",game.shop.save_path)
	game.cues.shutdown()
	await frames(2)
	root.remove_child(game)
	game.free()
	await frames(2)
	quit(int(errors>0))
