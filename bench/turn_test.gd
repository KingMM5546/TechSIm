extends SceneTree
## Use real viewport input to exercise circling, equivalent slots, wrong pitch,
## short movement, reversal, motor, cancellation and screen-edge reachability.
const Bench=preload("res://bench/bench.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const Catalog=preload("res://shop/catalog.gd")
var failed:=0
var checks:=0
var b
var commits:=0
var tip:=""
var last_frame:=-1

func _initialize(): run.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if ok: return
	failed+=1
	if failed<20: print("FAIL ",label)

func button(point:Vector2,down:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=point
	e.pressed=down
	root.push_input(e,true)

func move(point:Vector2,prior:Vector2):
	var e:=InputEventMouseMotion.new()
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	e.position=point
	e.relative=point-prior
	root.push_input(e,true)

func click(id:String):
	var point:Vector2=b.target_at(id)
	check(point.is_finite(),"clickable "+id)
	if not point.is_finite(): return
	button(point,true)
	button(point,false)

func turn(id:String,sign_dir:float,amount:=1.,radius:=26.,tangent:=false,cancel:=false):
	var point:Vector2=b.target_at(id)
	check(point.is_finite(),"turn target "+id)
	if not point.is_finite(): return
	button(point,true)
	var prior:=point
	var count:=ceili(32.*amount)
	for i in count+1:
		var angle:=TAU*amount*i/count*sign_dir
		var p:=point+(Vector2.from_angle(angle)-(Vector2.RIGHT if tangent else Vector2.ZERO))*radius
		move(p,prior)
		prior=p
	if cancel: b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	button(prior,false)

func setup(r:Dictionary,tech:bool,motor:bool):
	b=Bench.new()
	root.add_child(b)
	b.start(r,Bench.new_layout(),tech,motor,{},true)
	b.switch("device",false)
	b.shortcut(KEY_1)
	b.changed.connect(func(): commits+=1; last_frame=Engine.get_process_frames())
	b.feedback.connect(func(t:String,_ok:bool): tip=t)
	commits=0

func profiles():
	check(Fasteners.PROFILES.keys().size()==Catalog.MODEL.keys().size(),"all models have screw profiles")
	for kind in Catalog.MODEL:
		var r:Dictionary=Bench.Fit.fresh(kind) if kind!="pad" else Bench.new_repair()
		r.turns=[0,0,0,0]
		r.stage="tighten"
		var pairs:=0
		var rejected:=0
		for hole in 4:
			for screw in 4:
				var before:=r.duplicate(true)
				var result:=Fasteners.turn(r,hole,screw,true,false)
				if Fasteners.matches(r,screw,hole):
					check(result[0],"accepted %s compatible"%kind)
					check(Fasteners.valid(r) and not Fasteners.loose(r,screw),"consumed chosen slot")
					check(Fasteners.owner(r,hole)==screw and r.turns.count(1)==1,"matching screw bound once")
					if hole!=screw: pairs+=1
				else:
					check(not result[0] and result[1]=="Incorrect screw." and r==before,"reject mismatch unchanged")
					rejected+=1
				r=before
		check(pairs>=2 and rejected>0,"mixed and interchangeable "+kind)
		for bad in [[1,1,2,3],[0,1,2,8],[0,1,2],[0,1,"2",3]]:
			r.assignment=bad
			check(not Fasteners.valid(r),"reject forged mapping")
		r.assignment=[0,1,2,3]
		check(Fasteners.valid(r),"identity map")

func manual(tech:bool):
	var r:=Bench.new_repair()
	r.stage="loosen"
	setup(r,tech,false)
	var pos:Vector2=b.target_at("screw0")
	button(pos,true)
	move(pos+Vector2.UP*54.,pos)
	button(pos+Vector2.UP*54.,false)
	click("screw0")
	check(r.turns[0]==2 and commits==0,"straight swipe and tap rejected")
	turn("screw0",1.)
	check(r.turns[0]==2 and commits==0,"wrong direction ignored")
	turn("screw0",-1.,1.,2.)
	check(r.turns[0]==2 and commits==0,"jitter ignored")
	turn("screw0",-1.,.29,26.,false,true)
	check(r.turns[0]==2 and commits==0 and not b.drag,"focus loss cancels")
	turn("screw0",-1.,.57)
	check(r.turns[0]==1 and commits==1,"one half turn")
	turn("screw0",-1.,1.5)
	check(r.turns[0]==0 and commits==2,"overturn bounded")
	turn("screw1",-1.,1.,31.,true)
	check(r.turns[1]==0,"offset circle accepted")
	turn("screw2",-1.)
	turn("screw3",-1.)
	check(r.turns==[0,0,0,0] and commits==8,"loosen all by hand")
	check(last_frame==Engine.get_process_frames(),"completed detent commits in same frame")
	r.stage="tighten"
	r.connected=true
	r.routed=true
	b.switch("device",false)
	b.draw_controller()
	click("slot2")
	turn("screw0",1.)
	check(r.turns==[0,0,0,0] and b.selected==2 and tip=="Incorrect screw.","wrong screw retains selection and reason")
	click("slot1")
	turn("screw0",1.)
	check(r.turns==[2,0,0,0] and Fasteners.owner(r,0)==1 and Fasteners.loose(r,0),"compatible screw in different hole")
	check(b.target_at("slot0").is_finite() and not b.target_at("slot1").is_finite(),"chosen tray recess emptied")
	check(Bench.valid_state(r,b.slots),"reassembled state validates")
	for i in [1,2,3]:
		if tech: click("slot"+str(Fasteners.owner(r,i)))
		turn("screw"+str(i),1.)
	check(r.stage=="test" and commits==16,"return all by clockwise circles")
	check(Bench.valid_state(r,b.slots),"mapping survives complete state")
	b.free()

func edge_and_motor():
	for motor in [false,true]:
		var r:=Bench.Fit.fresh("console")
		r.stage="loosen"
		setup(r,true,motor)
		b.zoom=1.61
		b.pose()
		check(b.target_at("screw0").y<50.,"screw projects to screen edge")
		if motor: click("screw0")
		else: turn("screw0",-1.,1.,43.)
		check(r.turns[0]==0 and b.tool=="driver","top screw completed")
		check(commits==(1 if motor else 2),"distinct motor action count")
		b.free()

func gesture_sweep():
	for mode in ["center","off","ellipse","offset","wrong","jitter","vertical"]:
		var fails:=0
		var total:=0
		var count:={}
		for n in [6,8,10,12,16,24,32,60,96]:
			for radius in [12.,19.,34.,56.]:
				for initial in [0.,1.,2.,-1.]:
					total+=1
					var d=Bench.DriverDial.new()
					d.sign_dir=-1.
					for i in n+1:
						var point:=Vector2.from_angle(initial-TAU*i/n)
						if mode in ["off","offset"]: point-=Vector2.from_angle(initial)
						if mode=="offset": point*=Vector2(.75,1.)
						if mode=="ellipse": point*=Vector2(1.,.61)
						if mode=="wrong": point=Vector2.from_angle(initial+TAU*i/n)
						if mode=="jitter": point=Vector2(2.*i/n,.05*float(i%2))
						if mode=="vertical": point=Vector2.UP*float(i)/n*1.5
						d.sample(point*radius)
						while d.ready(): d.committed+=1
					var expected:=0 if mode in ["wrong","jitter","vertical"] else 2
					check(d.committed==expected,mode+" sampled at "+str(n))
					if d.committed!=expected:
						fails+=1
						count[n]=count.get(n,0)+1
		print(mode," errors ",fails,"/",total," at ",count)

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	gesture_sweep()
	profiles()
	manual(false)
	manual(true)
	edge_and_motor()
	print("Turn checks ",checks,", failures ",failed)
	quit(1 if failed else 0)
