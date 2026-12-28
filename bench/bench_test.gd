extends SceneTree
# Input-level contract. Run with godot --headless --script res://bench/bench_test.gd
const B=preload("res://bench/bench.gd")
var b
var fail:=false
var passes:=0
var feedback_count:=0
var reject_count:=0
var commit_count:=0
var tech:=false

func _initialize():
	run.call_deferred()

func check(condition:bool,tag:String):
	if not condition:
		push_error("FAIL %s (%s)"%[tag,b.view])
		fail=true
	else: passes+=1

func receive(_reason:String,ok:bool):
	feedback_count+=1
	if not ok: reject_count+=1

func commit():
	commit_count+=1
	check(B.valid_state(b.r,b.slots),"valid at commit")

func target(id:String)->Vector2:
	for builder in [b.model,b.table,b.racks]:
		for part in builder.targets:
			if part[1]!=id: continue
			var pos:Vector2=b.camera.unproject_position(part[0].to_global(part[2].get_center()))
			if b.at(pos)==id: return pos
			if id=="board" and b.at(pos+Vector2(-144,0))==id: return pos+Vector2(-144,0)
			print("ray ",id," at ",pos," intercepted by ",b.at(pos))
	check(false,"target "+id)
	return Vector2(-1,-1)

func key(code:int):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func button(point:Vector2,down:bool):
	var e:=InputEventMouseButton.new()
	e.position=point
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	root.push_input(e,true)

func motion(point:Vector2):
	var e:=InputEventMouseMotion.new()
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	e.position=point
	root.push_input(e,true)

func click(id:String,delta:=Vector2.ZERO):
	var point=target(id)
	button(point,true)
	if delta!=Vector2.ZERO: motion(point+delta)
	button(point+delta,false)

func move_item(id:String,end:String):
	click(id,target(end)-target(id))

func route(powered:bool):
	b=B.new()
	root.add_child(b)
	b.changed.connect(commit)
	b.feedback.connect(receive)
	var r=B.new_repair()
	var slots=B.new_layout()
	b.start(r,slots,tech,powered)
	var invalid=slots.duplicate()
	invalid.pick=0
	check(not B.valid_state(r,invalid),"invalid duplicate tool home")
	key(KEY_Z)
	var feedback_before=feedback_count
	var tick=Engine.get_process_frames()
	click("power")
	check(r.stage=="loosen" and feedback_count==feedback_before+1 and Engine.get_process_frames()==tick,"power diagnostic and synchronous feedback")
	key(KEY_D)
	click("driver")
	check(b.tool=="driver" and not b.racks.models.has("driver"),"empty driver recess")
	click("pick")
	check(b.tool=="pick" and not b.racks.models.has("pick") and b.racks.models.has("driver"),"swap")
	key(KEY_A)
	move_item("pick","driver")
	check(slots.pick==1 and slots.driver==0,"occupied recess refused")
	move_item("driver","bay8")
	move_item("tweezers","bay4")
	move_item("insert","bay3")
	check(slots.driver==8 and slots.tweezers==4 and slots.insert==3,"layout moves")
	key(KEY_T)
	click("driver")
	check(b.tool=="driver","equip from mat")
	key(KEY_X)
	key(KEY_2)
	click("screw0")
	check(r.turns[0]==2,"wrong tool refused")
	key(KEY_1)
	var up=Vector2.UP*38 if tech else Vector2.ZERO
	if tech:
		click("screw0",Vector2.UP*23)
		check(r.turns[0]==2,"drag threshold")
	var before=commit_count
	for i in 4:
		for n in (1 if powered else 2): click("screw"+str(i),up)
	check(r.turns==[0,0,0,0] and commit_count-before==(4 if powered else 8),"driver turns")
	key(KEY_2)
	click("rear")
	check(r.stage=="inside","case open")
	key(KEY_SPACE)
	click("board")
	check(r.removed.is_empty(),"module order")
	for id in ["battery","motor_l","motor_r","board"]: click(id)
	check(r.removed.size()==4,"all modules removed")
	key(KEY_T)
	click("battery")
	check(r.removed.size()==4,"refit order")
	for id in ["board","motor_r","motor_l","battery"]: click(id)
	check(r.removed.is_empty(),"all modules refitted")
	key(KEY_X)
	key(KEY_C)
	key(KEY_3)
	var plug=target("plug")
	var socket=target("socket")
	if tech:
		button(plug,true)
		motion(socket)
		b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		button(socket,false)
		check(not r.connected and not b.drag and b.at(plug)=="plug","focus loss rollback")
		move_item("plug","socket")
	else: click("plug")
	check(r.connected,"battery seated")
	key(KEY_2)
	click("lead")
	check(r.routed,"cable clipped")
	key(KEY_ESCAPE)
	check(b.view=="device" and b.tool=="pick","scope exit restores view")
	key(KEY_T)
	key(KEY_SPACE)
	click("cover")
	key(KEY_1)
	key(KEY_T)
	click("slot1")
	key(KEY_X)
	click("screw0")
	check(r.turns[0]==0,"wrong screw refused")
	key(KEY_T)
	click("slot1")
	key(KEY_X)
	for i in 4:
		if tech:
			click("screw"+str(i))
			check(r.turns[i]==0,"cannot install a screw without selecting it")
			click("slot"+str(i))
		for n in (1 if powered else 2): click("screw"+str(i))
	key(KEY_Z)
	key(KEY_SPACE)
	for id in ["power","left","right","dpad","buttons","led"]: click(id)
	check(r.tested and r.checks.size()==5,"all fronts verified")
	key(KEY_X)
	key(KEY_U)
	check(not r.tested and not r.checks and r.reopens==1,"reopening invalidates")
	print("tech=",tech," powered=",powered," rejects=",reject_count," committed=",commit_count," timing=press/release to state and feedback signal within same process frame")
	b.free()

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	route(false)
	tech=true
	route(true)
	print("Passed ",passes," assertions.")
	quit(1 if fail else 0)
