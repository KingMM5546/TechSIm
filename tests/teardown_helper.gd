extends RefCounted
## Input-only extension for a scene with the Build 2 playthrough helpers.
const Deep=preload("res://bench/teardown.gd")
const Lesson=preload("res://bench/lesson.gd")

static func use(scene,id:String,tool:String,end:="",swipe:=false):
	var b=scene.game.bench
	if scene.errors: return
	scene.context="handling "+id+" with "+tool
	if tool and b.tool!=tool:
		await scene.key(Lesson.TOOL_KEYS[tool])
		scene.expect(b.tool==tool,"equipped "+tool)
	if scene.errors: return
	if Lesson.Fasteners.is_thread(id):
		await scene.turn(id)
	elif swipe and b.tool=="swab" and b.tech and not b.assist:
		scene.expect(preload("res://tests/swab4_input.gd").trace(b),"Swab stroke over "+id)
	else:
		var start:Vector2=scene.target(id)
		var to:Vector2=scene.target(end) if end else start+Vector2(44.,0.) if swipe and id=="td_edge" else Vector2.INF
		if not scene.errors: await scene.click(start,to)
	if not scene.errors: scene.expect(Deep.valid(b.r),"valid part state "+id)

static func _studs(scene,part:String):
	var b=scene.game.bench
	for id in Deep.studs(b.r,part):
		await use(scene,id,"driver")
		if scene.errors: return

static func clear_front(scene,through:=""):
	var r:Dictionary=scene.game.bench.r
	for part in Deep.removal_order(r,through):
		if part==through or Deep.is_out(r,part):continue
		await _studs(scene,part)
		await use(scene,part,"hand")
		if scene.errors:return
		scene.expect(Deep.is_out(r,part),"lifted "+part)
		if scene.has_method("inspect_layer"):await scene.inspect_layer(part)

static func refit_front(scene):
	var r:Dictionary=scene.game.bench.r
	for part in Deep.refit_order(r):
		if not Deep.is_out(r,part):continue
		await use(scene,part,"hand")
		await _studs(scene,part)
		if scene.errors:return
		scene.expect(not Deep.is_out(r,part) and not Deep.pending(r,part,2),"refitted "+part)

static func restore(scene):
	var b=scene.game.bench
	var r:Dictionary=b.r
	if not Deep.alternate(r): return
	scene.expect(r.stage=="inside","case opened")
	if not b.parts: await scene.key(KEY_V)
	if scene.errors: return
	scene.expect(b.parts,"parts view")
	if scene.has_method("inspect_front"):await scene.inspect_front()
	var wanted:=Deep.required(r)
	if wanted==["module"]:
		var piece:=Deep.ModuleCase.get_part(b.kind())
		if not b.wide:await use(scene,"plug","tweezers")
		else:await clear_front(scene,piece)
		await use(scene,piece,"meter")
		if scene.has_method("trace_check"):await scene.trace_check(piece,true)
		if b.wide:await _studs(scene,piece)
		await use(scene,piece,"hand")
		if scene.has_method("capture_teardown"):await scene.capture_teardown("module")
		await use(scene,piece,"hand")
		if b.wide:await _studs(scene,piece)
		await use(scene,piece,"meter")
		if scene.has_method("trace_check"):await scene.trace_check(piece,false)
		await refit_front(scene)
		await scene.key(KEY_V)
		if not b.wide:
			await use(scene,"plug","tweezers","socket" if b.tech else "")
			await use(scene,"lead","pick")
		if b.tool!="hand":await scene.key(KEY_SPACE)
		scene.expect(Deep.resolved(r),"module seated")
		return
	var lift:bool=wanted!=["harness"]
	if lift and not b.wide:
		await use(scene,"plug","tweezers")
		for id in ["battery","motor_l","motor_r"]: await use(scene,id,"hand")
	await use(scene,"td_wire","tweezers")
	if lift:
		await clear_front(scene)
		if scene.has_method("inspect_removed"):await scene.inspect_removed()
		await _studs(scene,"td_main")
		await use(scene,"td_main","hand")
		if scene.errors: return
		scene.expect(Deep.lifted(r),"reverse side exposed")
		if scene.has_method("capture_teardown"): await scene.capture_teardown("reverse")
		if "contacts" in wanted:
			await use(scene,"td_clean","")
			await use(scene,"td_edge","", "",true)
		if "link" in wanted:
			if Deep.soldered(r) and scene.has_method("rework"):await scene.rework()
			else:
				await use(scene,"td_link","tweezers")
				await use(scene,"td_new_link","tweezers")
		if "card" in wanted:
			await use(scene,"td_gate","pick")
			await _studs(scene,"td_card")
			await use(scene,"td_card","hand")
			if scene.has_method("capture_teardown"): await scene.capture_teardown("vacant")
			await use(scene,"td_new_card","hand")
			await use(scene,"td_gate","pick")
			await _studs(scene,"td_card")
		if scene.errors: return
		await use(scene,"td_main","hand")
		await _studs(scene,"td_main")
	await use(scene,"td_wire","tweezers","td_socket")
	if lift:await refit_front(scene)
	if lift and not b.wide:
		for id in ["motor_r","motor_l","battery"]: await use(scene,id,"hand")
	if scene.errors: return
	await scene.key(KEY_V)
	scene.expect(not b.parts,"parts back in place")
	if lift and not b.wide:
		await use(scene,"plug","tweezers","socket" if b.tech else "")
		await use(scene,"lead","pick")
	scene.expect(Deep.resolved(r),"all required interventions")
	if b.tool!="hand": await scene.key(KEY_SPACE)
