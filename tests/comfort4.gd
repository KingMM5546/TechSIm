extends "res://tests/teardown.gd"
## Use the paired controller issued by the campaign. Cozy practice explicitly
## marks its ticket guided and cannot catch a missing default target here.
const Season=preload("res://shop/season.gd")
const Notes=preload("res://ui/field_notes.gd")

# Exercise the actual Skip guided testing callback without writing a save.
class Visit:
	var d:Dictionary
	var bench:Bench
	func persist(): pass
	func return_to_bench(): pass

func first_visit(shop:Season):
	var visit:=Visit.new()
	visit.d=shop.data
	visit.bench=Bench.new()
	var b:=visit.bench
	game.bench=b
	root.add_child(b)
	context="Maya's tutorial"
	var j:=shop.job(1)
	b.start(j.repair,visit.d.layout,visit.d.tech,visit.d.powered,visit.d.stock,true)
	expect(j.name=="Maya" and Diagnosis.guided(b.r) and b.lesson.showing(b),"first repair guided")
	var notes:=Notes.new()
	notes.g=visit
	notes._first(false)
	expect(visit.d.skill.skipped and not Diagnosis.guided(b.r) and not b.lesson.showing(b),"respect skip")
	key(KEY_H)
	expect(b.lesson.showing(b),"can request help after skipping")
	key(KEY_H)
	expect(not b.lesson.showing(b),"can dismiss again")
	b.free()

func cozy_mouse():
	tech=false
	setup("mouse",0,true)
	open()
	var b=game.bench
	context="Cozy mouse"
	expect(b.Lesson.goal(b)==Fit.current(b.r)[0],"device-specific placement")
	key(KEY_H)
	expect(not b.lesson.showing(b) and not b.Lesson.goal(b),"hide automatic Cozy target")
	b.assist=true
	expect(not b.lesson.showing(b) and not b.Lesson.goal(b),"input assistance respects H off")
	key(KEY_H)
	expect(b.lesson.showing(b) and b.Lesson.goal(b)==Fit.current(b.r)[0],"restore guide on demand")
	b.free()

func follow_guide(b):
	# Follow only the displayed key or marker, using ordinary mouse controls.
	for i in 70:
		if b.r.stage=="test" or errors: break
		var id:String=b.Lesson.goal(b)
		var hint:Dictionary=b.hud()
		context=id+" / "+hint.task
		expect(b.lesson.showing(b) and id!="" and hint.task!="","next action")
		if hint.action:
			key(OS.find_keycode_from_string(hint.action))
		elif Fasteners.is_thread(id):
			turn(id)
		else:
			var point:=target(id)
			if errors: return
			click(point)
	expect(b.r.stage=="test" and Deep.resolved(b.r),"contacts cleaned and controller reassembled")
	if errors: return
	key(KEY_G)
	expect(b.connect_tester(),"reconnect")
	for id in Diagnosis.requirements(b.r): expect(b.observe(id),"retest "+id)
	expect(b.complete() and not b.r.casefile.mistakes,"verified without damage")

func paired_controller(engineering:bool):
	var shop:=Season.new()
	var b:=Bench.new()
	game.bench=b
	root.add_child(b)
	case_id="Engineering" if engineering else "Cozy"
	context="Eli's second device"
	expect(not shop.begin(engineering,Bench.new_layout(),72831,true),"new workshop")
	var d:=shop.data
	expect(not shop.open(),"open")
	for i in 2:
		expect(not shop.wait_for_next(),"customer arrived")
		expect(not shop.accept(i==1),"accept visit")
	expect(not shop.take(3),"take controller")
	var j:=shop.job(d.carried)
	b.equipment=shop.equipment(d.carried)
	b.start(j.repair,d.layout,d.tech,d.powered,d.stock,true)
	expect(j.name=="Eli" and j.kind=="pad" and j.repair.casefile.variant==1,"contact fault")
	expect(not Diagnosis.guided(b.r) and not b.assist,"ordinary ticket without input assistance")
	key(KEY_G)
	expect(b.connect_tester(),"tester")
	for id in ["path","load"]: expect(b.observe(id),"observe "+id)
	expect(b.hypothesis(1),"diagnosed")
	key(KEY_1)
	for i in 4: turn("screw"+str(i))
	key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(b),"open housing")
	expect(Deep.engaged(b.r),"repair circuit")
	print(case_id," guide=",b.lesson.showing(b)," target=",b.Lesson.goal(b)," instruction=",b.hud().task)
	expect(b.lesson.showing(b)==(not engineering),"automatic marker only in Cozy")
	expect(b.Lesson.goal(b)==("" if engineering else "plug"),"first repair target")
	if not engineering:
		expect(b.hud().action=="3" and b.r.connected,"ask for tweezers to disconnect the seated plug")
		if not errors:
			follow_guide(b)
			expect(not shop.commit_repair(),"campaign accepts the result")
	else:
		key(KEY_H)
		expect(b.lesson.showing(b) and b.Lesson.goal(b)=="plug","explicit help in Engineering")
		key(KEY_H)
		expect(not b.lesson.showing(b) and b.Lesson.goal(b)=="","hide solution again")
	expect(not Diagnosis.guided(b.r) and not b.assist,"help leaves diagnosis and gestures alone")
	b.free()
	first_visit(shop)

func run():
	if "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	root.size=Vector2i(1280,720)
	await process_frame
	paired_controller(false)
	paired_controller(true)
	cozy_mouse()
	print("Campaign guidance ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)
