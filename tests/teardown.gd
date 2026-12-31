extends SceneTree
## Isolated actual viewport routes. No player save, time or working shift.
const Bench=preload("res://bench/bench.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const Deep=preload("res://bench/teardown.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Helper=preload("res://tests/teardown_helper.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const Sounds=preload("res://audio/cues.gd")
var errors:=0
var checks:=0
var context:=""
var game:Dictionary={}
var tech:=true
var capture:=false
var cursor:=Vector2.ZERO
var last:=""
var count:=0
var drives:=0
var mode:=""
var prefix:="teardown"
var case_id:=""

func _initialize(): run.call_deferred()

func expect(ok:bool,why:String):
	checks+=1
	if ok: return
	errors+=1
	if errors<=25: print("FAIL ",case_id," / ",context," / ",why," / last ",last," data ",game.bench.r.teardown)

func frames(n:=1):
	if capture:
		for i in n: await process_frame

func raw(p:Vector2,down:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.global_position=p
	e.pressed=down
	root.push_input(e,true)
	cursor=p

func move(p:Vector2):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	e.relative=p-cursor
	root.push_input(e,true)
	cursor=p

func click(start:Vector2,end:=Vector2.INF):
	raw(start,true)
	if end.is_finite(): move(end)
	raw(cursor,false)

func key(c:int):
	var e:=InputEventKey.new()
	e.physical_keycode=c
	e.keycode=c
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func target(id:String)->Vector2:
	var p:Vector2=game.bench.target_at(id)
	expect(p.is_finite(),"has target "+id)
	return p

func turn(id:String):
	var b=game.bench
	var point:=target(id)
	if not point.is_finite(): return
	if b.powered: click(point)
	else:
		var dir:float=-1. if Fasteners.loosens(b.r,id) else 1.
		raw(point,true)
		for i in 33: move(point+Vector2.from_angle(dir*TAU*i/32.)*24.)
		raw(cursor,false)

func setup(kind:String,v:int,motor:bool):
	case_id=kind+"#"+str(v)
	var b=Bench.new()
	game.bench=b
	root.add_child(b)
	var r:=Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
	r.teardown=Deep.fresh(kind)
	r.casefile=Diagnosis.fresh(v,tech,false)
	b.start(r,Bench.new_layout(),tech,motor,Catalog.CAP.duplicate(),not "--motion" in OS.get_cmdline_user_args())
	b.changed.connect(func():
		drives+=1
		expect(Bench.valid_state(b.r,b.slots),"valid save")
		expect(Diagnosis.valid(b.r),"valid case")
	)
	b.feedback.connect(func(why:String,_ok:bool): last=why)
	b.sound.connect(func(cue:String):
		expect(cue in Sounds.LEVELS or cue in Sounds.Actions.BENCH or cue in Sounds.Extension.TOOLS or cue in Sounds.Contact.LEVELS,"known cue "+cue)
	)
	b.equipment[b.tester_key()]=true

func open():
	var b=game.bench
	var r:Dictionary=b.r
	context="diagnosis"
	key(KEY_G)
	expect(b.connect_tester(),"connect")
	expect(not b.verify("power") and not b.hypothesis(r.casefile.variant),"no early diagnosis")
	for id in ["path","response","load","supply","visual"]: expect(b.observe(id),"observe "+id)
	expect(b.hypothesis(r.casefile.variant),"accept hypothesis")
	if b.wide: expect(b.verify("isolate"),"isolation")
	expect(r.stage=="loosen","ready for tools")
	key(KEY_1)
	for i in 4: turn("screw"+str(i))
	key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	expect(r.stage=="inside","open")
	expect(b.lesson.showing(b)==(not b.tech),"Cozy placement, independent Engineering")

func finish(passed:=true):
	var b=game.bench
	var r:Dictionary=b.r
	context="return and retest"
	if b.parts: key(KEY_V)
	if b.tool!="hand": key(KEY_SPACE)
	if not b.wide: key(KEY_T)
	click(target("cover"))
	expect(r.stage=="tighten","cover installed")
	if errors: return
	key(KEY_1)
	for i in 4:
		if b.tech: click(target("slot"+str(i)))
		turn("screw"+str(i))
	expect(r.stage=="test","fastened")
	key(KEY_G)
	expect(b.connect_tester(),"reconnect")
	if b.wide: expect(b.verify("isolate"),"restore feed")
	for id in Diagnosis.requirements(r):
		expect(b.observe(id),"retest "+id)
	expect(b.complete()==passed,"final outcome")
	if not passed:
		key(KEY_G)
		expect(b.hud().action==b.Lesson.key(b,KEY_U),"failed retest points to reopen")
		key(KEY_U)
		expect(r.stage=="loosen" and not r.casefile.after and not r.tested,"reopen after failed test")
		if b.tool!="driver": key(KEY_1)
		for i in 4: turn("screw"+str(i))
		key(KEY_2)
		expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")

func _probe(id:String,expected:String):
	var b=game.bench
	var before:Dictionary=b.r.duplicate(true)
	if b.tool!="meter": key(KEY_4)
	click(target(id))
	expect(b.reading==expected,"probe "+id+" expected "+expected+" got "+b.reading)
	expect(b.r==before,"probe read-only")
	key(KEY_SPACE)

func _resume():
	var b=game.bench
	var copy:Dictionary=bytes_to_var(var_to_bytes(b.r))
	expect(copy==b.r and Bench.valid_state(copy,b.slots) and Diagnosis.valid(copy),"mid-assembly round trip")
	var spare=Bench.new()
	root.add_child(spare)
	spare.start(copy,b.slots,b.tech,b.powered,b.stock,true)
	expect(spare.parts and spare.table.wide_mat.visible,"resume on clear parts mat")
	for item in Deep.visible_ids(copy):
		expect(spare.target_at(item).is_finite(),"resumed target "+item)
	spare.free()
	b.camera.make_current()

func capture_teardown(id:String):
	var b=game.bench
	var r:Dictionary=b.r
	await snap(id)
	if id=="reverse":
		var fault:=Deep.required(r)
		_probe("td_edge","4.10 Ω" if "contacts" in fault else "0.20 Ω")
		_probe("td_link","OL" if "link" in fault else "0.09 Ω")
		_probe("td_card","0.08 V" if "card" in fault else "0.63 V")
		_probe("td_new_card","0.63 V")
		_probe("td_new_link","0.09 Ω")
		if r.casefile.variant==6:
			_resume()
			var clone:Dictionary=r.duplicate(true)
			clone.teardown.out.erase("td_wire")
			expect(not Deep.valid(clone),"lifted with harness rejected")
			clone=r.duplicate(true)
			clone.teardown.damage="td_wire"
			clone.teardown.bends+=1
			expect(not Deep.valid(clone),"impossible repair rejected")
	if id=="vacant" and r.casefile.variant==6:
		_probe("td_edge","0.20 Ω")
		_resume()
		expect(not Deep.resolved(r),"partial work not verified")
		var clone:Dictionary=r.duplicate(true)
		clone.teardown.unlock=false
		expect(not Deep.valid(clone),"card out and locked rejected")

func local_repair():
	var b=game.bench
	var r:Dictionary=b.r
	key(KEY_SPACE)
	var assembly:="inside" if b.wide else "board"
	click(target(assembly))
	expect(b.parts,"open parts with bare hand on the board")
	if errors: return
	_probe("td_wire","0.12 Ω")
	await Helper.use(self,"td_wire","tweezers")
	_probe("td_wire","OL")
	key(KEY_V)
	expect(b.parts and not Deep.closed(r),"unsecured harness blocks closing")
	await Helper.use(self,"td_wire","tweezers","td_socket")
	_probe("td_wire","0.12 Ω")
	expect(not Deep.resolved(r),"unrelated service is not the repair")
	key(KEY_V)
	if errors: return
	if b.wide:
		for task in Fit.STEPS[b.kind()]:
			var id:String=task[0]
			var tool:String=task[1]
			if tool in Catalog.ITEMS: b.equip(tool)
			var n:int=r.step
			await Helper.use(self,id,"" if tool in Catalog.ITEMS else tool,Fit.drag_target(b.kind(),id),tool=="swab")
			expect(r.step==n+1,"original service step "+id)
			if errors: return
	else:
		await Helper.use(self,"plug","tweezers","socket")
		await Helper.use(self,"lead","pick")
	expect(Deep.resolved(r),"local fault repaired")

func snap(id:String):
	if not capture: return
	var b=game.bench
	var ui=preload("res://ui/interface.gd").new()
	root.add_child(ui)
	ui.show_hud(true)
	var info:Dictionary=b.hud()
	info.merge({"number":"#04","name":"Eli’s "+Catalog.DEVICE[b.kind()],"device":Catalog.MODEL[b.kind()]+"   /   Inspection","when":"Day 3","line":"1 pickup","cash":"$61.50"})
	ui.paper.state(true,info)
	await frames(3 if b.reduced else 13)
	await RenderingServer.frame_post_draw
	var name_id:String="res://build/three/"+prefix+"_"+b.kind()+"_"+id+".png"
	expect(root.get_texture().get_image().save_png(name_id)==OK,"captured "+id)
	ui.free()

func parts():
	var b=game.bench
	var r:Dictionary=b.r
	context="assembly screws"
	var direct:={"tv":"stud_aux1_0","console":"stud_aux1_0","pc":"stud_aux3_0","gpu":"stud_aux2_0","arcade":"stud_aux2_0"}
	var kind:String=b.kind()
	if capture:
		if b.tool!="hand": key(KEY_SPACE)
		move(Vector2(26.,325.))
		await snap("assembly")
	if kind in direct:
		var screw:String=direct[kind]
		await Helper.use(self,screw,"driver")
		expect(Deep.state(r,screw)==0,"free a retainer directly on the model")
		if errors: return
		key(KEY_SPACE)
		click(target("cover"))
		expect(r.stage=="inside","can't close with missing internal screw")
		if errors: return
	context="map"
	if b.has_parts_tab(): click(b.Jig.TAB.get_center())
	else:
		expect("parts" in b.Lesson.zone_overlap(b),"occluded tab moved clear")
		key(KEY_V)
	if kind in direct:
		var screw:String=direct[kind]
		expect(Deep.state(r,screw)==0,"stud position preserved from assembly")
		await Helper.use(self,screw,"driver")
		expect(Deep.state(r,screw)==2,"stud returned on jig")
		if errors: return
	expect(b.parts,"in parts view")
	expect(b.table.wide_mat.visible,"large flat mat")
	expect(not b.Lesson.goal(b),"no automatic solution")
	var peg:=Deep.stud("td_main",Deep.count(r,"td_main")-1)
	while Deep.covered_stud(r,peg):peg=Deep.stud("td_main",int(peg.right(1))-1)
	b.zoom=1.65
	b.pose()
	var at_peg:=target(peg)
	var tab:Vector2=b.Jig.TAB.get_center()
	b.Viewpoint.pan(b,at_peg-tab,Vector3.ZERO)
	expect("parts" in b.Lesson.zone_overlap(b) and not b.has_parts_tab(),"tab yields to real retainer")
	expect(b.pick_at(tab)==peg,"retainer clickable under tab")
	key(KEY_R)
	expect(b.has_parts_tab(),"return tab on reset")
	for id in Deep.visible_ids(r): target(id)
	expect(b.model.models.has("td_main"),"mesh")
	if b.tool!="hand": key(KEY_SPACE)
	if capture:
		move(Vector2(22.,340.))
		await snap("inside")
	if errors: return
	context="force"
	var at:=target("td_main")
	click(at)
	expect(not r.teardown.damage and b.force_target=="td_main","warning")
	click(at)
	expect(r.teardown.damage=="td_main" and r.casefile.mistakes==1,"damage recorded")
	key(KEY_3)
	click(at)
	expect(not r.teardown.damage and Deep.cost(r)==50,"mechanical recovery")
	context="pull optional parts"
	for id in Deep.removal_order(r):
		await Helper._studs(self,id)
		await Helper.use(self,id,"hand")
		expect(Deep.is_out(r,id),"removed "+id)
		if errors: return
	await snap("empty")
	for id in Deep.refit_order(r):
		await Helper.use(self,id,"hand")
		await Helper._studs(self,id)
		expect(not Deep.is_out(r,id) and not Deep.pending(r,id,2),"returned "+id)
		if errors: return
	expect(Deep.closed(r),"assembly restored")
	for patch in [{"out":["invalid"]},{"work":["card","card"]},{"studs":{"stud_main_0":-2}},
			{"studs":{"stud_main_999":0}},{"studs":{"stud_main_0":"1"}},{"work":[{}]},{"damage":"td_edge","bends":1}]:
		var wrong:Dictionary=r.duplicate(true)
		wrong.teardown.merge(patch,true)
		expect(not Deep.valid(wrong),"reject malformed "+str(patch))
	key(KEY_V)
	expect(b.table.wide_mat.visible==b.wide,"original mat restored")
	key(KEY_H)
	expect(b.lesson.showing(b),"explicit H guide")
	key(KEY_H)

func run():
	var argv:=OS.get_cmdline_user_args()
	if "--compact" in argv: prefix="teardown_small"
	else: root.size=Vector2i(1280,720)
	await process_frame
	if "--fixture" not in argv:
		quit(2)
		return
	capture="--capture" in argv
	var ids:Array=Catalog.MODEL.keys()
	if "--one" in argv: ids=[argv[argv.find("--one")+1]]
	if "--review" in argv: ids=["pc","pad","radio","laptop","tv"]
	for kind in ids:
		var list:Array=[6] if "--all" not in argv else [0,1,2,3,4,5,6,7]
		if "--local" in argv: list=[0]
		if "--module" in argv: list=[7]
		for v in list:
			tech=v!=1
			setup(kind,v,v in [1,3,4,5])
			open()
			if not errors and v==6: await parts()
			if not errors and v in [0,5]: finish(false)
			if not errors:
				if v==0: await local_repair()
				else:
					await Helper.restore(self)
					expect(game.bench.stock==Catalog.CAP,"no local supplies spent")
			if not errors: finish()
			if not errors: expect(Deep.cost(game.bench.r)==Deep.kit_cost(v)+(50 if v==6 else 0),"spend")
			game.bench.free()
			if errors: break
			count+=1
			await process_frame
		if errors: break
		print(kind," passed ",count," routes")
	print("Teardown ",count," routes / ",checks," checks / ",drives," changes / ",errors," failures")
	quit(1 if errors else 0)
