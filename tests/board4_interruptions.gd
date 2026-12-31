extends "res://tests/board4.gd"
## Godot locks child mutation during notification propagation. Exercise the
## actual recursive path, including a release before deferred work can run.
const LOSS:=MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT

func interrupt(b,from_parent:=false):
	expect(not b.drag.is_empty(),"held action before the switch")
	var old:Dictionary=b.r.duplicate(true)
	var instance:int=b.device.get_instance_id()
	if from_parent:b.cancel(true)
	b.propagate_notification(LOSS)
	expect(not b.drag and not b.mouse_hold.captured,"gesture ownership dropped immediately")
	expect(is_instance_valid(b.device) and b.device.is_inside_tree() and b.device.get_instance_id()==instance,"no node replacement while propagating")
	raw(cursor,false)
	expect(b.r==old,"late release ignored")
	b.propagate_notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)

func cable(b,source:String,destination:String,change_view:=false):
	var pos:=target(source)
	var end:=target(destination)
	var instance:int=b.device.get_instance_id()
	var initial:Vector3=b.model.models[source].global_position
	var old:Dictionary=b.r.duplicate(true)
	raw(pos,true)
	pointer(end,MOUSE_BUTTON_MASK_LEFT)
	expect(b.drag.get("moved",false) and b.drag.get("precision",false),"held "+source)
	expect(initial.distance_to(b.model.models[source].global_position)>.2,"visibly displaced "+source)
	interrupt(b,change_view)
	var next:=0
	if change_view:
		key(KEY_X)
		next=b.device.get_instance_id()
	await tick(3)
	expect(b.device.get_instance_id()!=instance and b.device.is_inside_tree(),"clean cable mesh")
	if change_view:expect(next==b.device.get_instance_id(),"no stale second replacement across a view change")
	expect(b.r==old and b.model.models[source].global_position.is_equal_approx(initial),"physical and recorded plug restored")
	print("FOCUS ",source," parent=",change_view," previous=",instance," current=",b.device.get_instance_id()," settled=",not b.drag)

func pick_then_plug():
	tech=true
	setup("pad",0,true)
	var b=game.bench
	var r:Dictionary=b.r
	context="power check"
	key(KEY_G)
	expect(b.connect_tester(),"connect")
	for id in ["path","response","load","supply","visual"]:expect(b.observe(id),"record "+id)
	expect(b.hypothesis(0),"battery lead")
	if errors:return
	key(KEY_1)
	var screw:=target("screw0")
	raw(screw,true)
	interrupt(b)
	expect(r.turns[0]==2,"motor released without a drive")
	for i in 4:turn("screw"+str(i))
	key(KEY_2)
	context="opening pass"
	var curve:PackedVector2Array=b.seam_path()
	pointer(curve[0])
	raw(curve[0],true)
	for i in range(1,32):pointer(curve[i],MOUSE_BUTTON_MASK_LEFT)
	await tick(2)
	var span:float=b.seam_progress()
	var instance:int=b.device.get_instance_id()
	expect(span>.05 and span<.5,"partly released rim")
	interrupt(b)
	await tick(3)
	expect(b.device.get_instance_id()==instance and b.seam_progress()==span,"partial seam and original case remain")
	print("FOCUS rim span=",span," same shell=",b.device.get_instance_id()==instance)
	if errors:return
	expect(preload("res://tests/seam4_input.gd").trace(b),"recovered from interrupted pass")
	expect(r.stage=="inside" and not r.connected,"inside controller")
	if errors:return
	context="loose plug"
	key(KEY_SPACE)
	pointer(target("plug"))
	key(KEY_C)
	key(KEY_3)
	await cable(b,"plug","socket")
	if errors:return
	click(target("plug"),target("socket"))
	expect(r.connected,"seated after refocus")
	key(KEY_ESCAPE)
	key(KEY_V)
	expect(b.parts,"parts exposed")
	context="J1"
	await Helper.use(self,"td_wire","tweezers")
	await cable(b,"td_wire","td_socket")
	await cable(b,"td_wire","td_socket",true)
	await Helper.use(self,"td_wire","tweezers","td_socket")
	expect(Deep.closed(r) and Deep.valid(r),"wire restored")

func clean():
	await brush_start()
	if errors:return
	context="contact preview"
	var b=game.bench
	var instance:int=b.device.get_instance_id()
	var start:=copper(.02,0.)
	raw(start,true)
	pointer(start+Vector2(54.,0.),MOUSE_BUTTON_MASK_LEFT)
	expect(b.drag.has("wipe"),"visible pen")
	interrupt(b)
	await tick(3)
	var band:Vector2=b.jig.film.get_shader_parameter("wipe_band")
	expect(band.x>band.y and b.device.get_instance_id()==instance,"preview discarded in place")
	expect(not b.r.teardown.work and Deep.cost(b.r)==0,"no charges")
	await Helper.use(self,"td_edge","","",true)
	expect(Deep.cost(b.r)==80 and "contacts" in b.r.teardown.work,"one charge on actual stroke")
	print("FOCUS P1 recovery=",Deep.cost(b.r))

func run():
	if "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	await tick()
	await pick_then_plug()
	await dispose()
	if not errors:
		await clean()
		await dispose()
	print("BOARD FOCUS checks=",checks," failures=",errors)
	quit(1 if errors else 0)

