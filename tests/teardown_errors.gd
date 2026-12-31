extends "res://tests/teardown.gd"
## Reversible mistakes, partial-fault readings and over-service charges.

func partial_link():
	setup("mouse",5,true)
	open()
	var b=game.bench
	var r:Dictionary=b.r
	context="partial two-component fault"
	key(KEY_V)
	_probe("td_wire","OL")
	await Helper.use(self,"td_wire","tweezers")
	var before:Dictionary=r.duplicate(true)
	click(target("td_wire"),target("td_main"))
	expect(before==r,"missed loom connection rolled back")
	await Helper.use(self,"td_wire","tweezers","td_socket")
	expect(Deep.fixed(r,"harness") and not Deep.fixed(r,"link"),"only loom repaired")
	_probe("td_wire","0.12 Ω")
	if errors: return
	key(KEY_V)
	click(target("cover"))
	expect(r.stage=="tighten","allowed partially repaired cover")
	key(KEY_1)
	for i in 4:
		click(target("slot"+str(i)))
		turn("screw"+str(i))
	key(KEY_G)
	expect(b.connect_tester() and b.verify("isolate"),"power back on")
	expect(b.observe("supply") and not r.casefile.after.supply,"supply has recovered")
	expect(b.observe("path") and r.casefile.after.path,"second fault still present")
	expect(not b.complete(),"no incomplete signoff")
	key(KEY_G)
	expect(b.hud().action==b.Lesson.key(b,KEY_U),"reopen hint replaces test instructions")
	key(KEY_U)
	expect(r.stage=="loosen" and Deep.fixed(r,"harness") and not r.casefile.after,"reopen keeps work")
	key(KEY_1)
	for i in 4: turn("screw"+str(i))
	key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	if errors: return
	await Helper.restore(self)
	finish()
	expect(Deep.cost(r)==175 and r.casefile.mistakes==1,"one failed retest, one link charge")

func unnecessary():
	setup("radio",2,true)
	open()
	var b=game.bench
	var r:Dictionary=b.r
	context="extra intervention"
	key(KEY_V)
	key(KEY_SPACE)
	var p:=target("td_main")
	click(p)
	expect(b.force_target=="td_main","warning before force")
	b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not b.force_target,"focus loss cancels force")
	click(p)
	b._process(5.1)
	expect(not b.force_target and not r.teardown.damage,"warning expires")
	await Helper.use(self,"td_wire","tweezers")
	await Helper.clear_front(self)
	await Helper._studs(self,"td_main")
	await Helper.use(self,"td_main","hand")
	if errors: return
	await Helper.use(self,"td_clean","")
	click(target("td_edge"))
	expect(not r.teardown.work and not Deep.cost(r),"stationary pen does nothing")
	await Helper.use(self,"td_edge","","",true)
	expect(Deep.cost(r)==80 and r.casefile.mistakes==1,"unnecessary cleaning recorded")
	await Helper.use(self,"td_clean","")
	await Helper.use(self,"td_edge","","",true)
	expect(Deep.cost(r)==80 and r.casefile.mistakes==1,"same work cannot bill twice")
	await Helper.use(self,"td_link","tweezers")
	await Helper.use(self,"td_link","tweezers")
	expect(Deep.cost(r)==80,"placing original back free")
	await Helper.use(self,"td_link","tweezers")
	await Helper.use(self,"td_new_link","tweezers")
	expect(Deep.cost(r)==255 and r.casefile.mistakes==2,"wrong spare recorded once")
	await Helper.use(self,"td_card","hand")
	await Helper.use(self,"td_card","hand")
	expect(r.teardown.damage=="td_card","keeper forced")
	_resume()
	await Helper.use(self,"td_card","tweezers")
	await Helper.use(self,"td_gate","pick")
	await Helper._studs(self,"td_card")
	await Helper.use(self,"td_card","hand")
	await Helper.use(self,"td_new_card","hand")
	await Helper.use(self,"td_gate","pick")
	await Helper._studs(self,"td_card")
	expect(Deep.cost(r)==855 and r.casefile.mistakes==4,"all unnecessary kit and damage costs")
	_probe("td_card","0.63 V")
	_probe("td_link","0.09 Ω")
	_probe("td_edge","0.20 Ω")
	if errors: return
	await Helper.use(self,"td_main","hand")
	await Helper._studs(self,"td_main")
	expect(not Deep.resolved(r),"wrong work not enough to qualify")
	await Helper.use(self,"td_wire","tweezers","td_socket")
	await Helper.refit_front(self)
	if errors: return
	finish()
	expect(Deep.cost(r)==855 and r.casefile.mistakes==4,"cost survived retest")

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	if "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	await partial_link()
	game.bench.free()
	await process_frame
	if not errors:
		await unnecessary()
		game.bench.free()
	print("Repair mistakes ",checks," checks / ",drives," changes / ",errors," failures")
	quit(1 if errors else 0)
