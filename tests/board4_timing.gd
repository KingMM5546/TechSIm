extends "res://tests/board4_matrix.gd"
## Repeat an idle tool change or turn one captive screw in Parts. Node identity
## is a deterministic cost guard. Elapsed CPU time is a local observation only.
var measured:={"tool":[],"turn":[],"manual":[]}
var replacements:=0
var visits:=0
var series:=""

func timing(label:String,p:Vector2,k:int,stud:String,manual:=false):
	var b=game.bench
	var identity:int=b.device.get_instance_id()
	var fastener:int=b.model.models[stud].get_instance_id()
	var count_before:=edge_frames.size()
	var engine_frame:=Engine.get_process_frames()
	var t:=Time.get_ticks_usec()
	if k:key(k)
	elif manual:
		var angle:float=-1. if Deep.loose(b.r,stud) else 1.
		raw(p,true)
		for j in 18:move(p+Vector2.from_angle(angle*PI*1.06*float(j)/17.)*28.)
		raw(cursor,false)
	else:click(p)
	var elapsed:=Time.get_ticks_usec()-t
	measured[label].append(elapsed)
	if identity!=b.device.get_instance_id() or fastener!=b.model.models[stud].get_instance_id():replacements+=1
	if k:expect(edge_frames.size()==count_before,"tool change only")
	else:expect(edge_frames.size()==count_before+1 and edge_frames[-1]==engine_frame,"one retainer change")
	print("COST ",series," ",label," ",elapsed," us frame=",engine_frame," id=",stud," state=",Deep.state(b.r,stud)," replaced=",identity!=b.device.get_instance_id())

func mount(k:String,model:bool):
	setup(k,6,model)
	var b=game.bench
	b.changed.connect(func():edge_frames.append(Engine.get_process_frames()))
	open()
	if errors:return
	key(KEY_SPACE)
	key(KEY_V)
	expect(b.parts,"tray ready")
	var stud:=Deep.stud("td_main",0)
	var copy:Dictionary=b.r.duplicate(true)
	var old:=Deep.cost(b.r)
	for i in 4:
		for code in [KEY_1,KEY_4,KEY_3,KEY_SPACE]:
			timing("tool",Vector2.ZERO,code,stud)
			if errors:return
	if capture:await shot(k+"_fitted")
	var before:=edge_frames.size()
	click(target(stud))
	expect(copy==b.r and edge_frames.size()==before,"wrong tool remains idle")
	key(KEY_1)
	if errors:return
	var states:=[0,2] if model else [-1,0,1,2]
	for i in 16:
		var p:=target(stud)
		timing("turn" if model else "manual",p,0,stud,not model)
		expect(Deep.state(b.r,stud)==states[i%states.size()],"retainer tick "+str(i))
		expect(Deep.cost(b.r)==old and b.at(p)==stud,"same priced holder")
		var obj:Node3D=b.model.models[stud]
		if states[i%states.size()]==0:
			expect(obj.position.is_equal_approx(Vector3(0,.827,.204)) and obj.rotation.x<-.99,"parked")
		else:
			expect(absf(obj.position.y-(.416 if states[i%states.size()]==2 else .778))<.001,"proper lift")
		if errors:return
		if not before_run:
			var status:String=b.jig.count_label.text
			expect(status.contains("PARTIAL")==(absi(states[i%states.size()])==1),"partial drives are distinct")
			expect(status.contains("1 OUT")==(states[i%states.size()]==0),"count only freed screws")
		if capture and i<states.size():
			await tick(9)
			await shot(k+"_"+str(i))
		elif i%4==3:await tick()
	var changes:=edge_frames.size()
	raw(cursor,false)
	expect(b.r==copy and edge_frames.size()==changes,"round trip under repeated release")
	await tick(10)
	expect(Deep.state(b.r,stud)==2 and b.model.models[stud].position.is_equal_approx(Vector3.UP*.416),"seated after tween")
	key(KEY_SPACE)
	key(KEY_V)
	expect(not b.parts and Bench.valid_state(b.r,b.slots),"tray exits intact")
	visits+=1

func run():
	var a:=OS.get_cmdline_user_args()
	if "--fixture" not in a:quit(2);return
	if "--batch" in a:
		await gesture_suite()
		if not errors:await mat_suite()
		if errors:quit(1);return
	tech=true
	before_run="--baseline" in a
	series="before" if before_run else "candidate"
	capture="--capture" in a
	folder_name=OUTPUT+"timing_"+series+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder_name))
	for k in ["pad","pc","radio"]:
		await mount(k,k!="radio")
		await dispose()
		if errors:break
	for id in measured:
		var list:Array=measured[id]
		if not list:continue
		list.sort()
		print("SUMMARY ",series," ",id," n=",list.size()," median_us=",list[floori(list.size()*.5)]," p95_us=",list[floori((list.size()-1)*.95)])
	if not before_run:expect(replacements==0,"avoid whole mat rebuilds on tool or retainer")
	print("BOARD COST ",series," visits=",visits," checks=",checks," mat replacements=",replacements," failures=",errors)
	quit(1 if errors else 0)
