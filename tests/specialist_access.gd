extends "res://tests/specialist_input.gd"
## Independent keyboard-only route through every motion. Optional --failures
## tests a recoverable wrong selection, false calibrations and torn-down
## gestures without ever changing instrument state by direct assignment.
var bad_inputs:=0
var failures:=false
var restarts:=0
var retries:=0
var keyboard_steps:=0
var rechecked:=false

func _initialize():
	failures=OS.get_cmdline_user_args().has("--failures")
	super()

func _header_labels():
	for shortcut in [KEY_J,KEY_H]:
		var tag:="log" if shortcut==KEY_J else "hint"
		for code in [KEY_SPACE,KEY_W,KEY_RIGHT]:
			game.bindings.clear()
			expect(Bench.Bindings.assign(game.bindings,shortcut,code)=="","Assign longer label")
			hud.queue_redraw()
			await frames(3)
			var title:=scene.key(shortcut)+("  Log" if tag=="log" else "  Guide")
			var width:=hud.type_size(title,game.ui.medium,16)
			var box:Rect2=hud.areas[tag]
			expect(box.size.x>=width+14. and hud.spills.is_empty(),"Legible shortcut "+title)
			var end_x:=hud.blocks[0].end.x
			for id in ["keys","hint","log","exit"]:
				var child:Rect2=hud.areas[id]
				expect(child.position.x>=end_x+5. and child.end.x<=1254. and hud.hit(child.get_center())==id,"No header overlap on "+title)
				end_x=child.end.x
			if errors:return
			if code==KEY_SPACE and model_count==0:await snap("01Space"+tag,false)
			keycode(code)
			expect(hud.folded if tag=="log" else hud.guide,"Remapped key toggles "+title)
			await frames(2)
			tap(box.get_center())
			await frames(2)
			expect(not hud.folded and not hud.guide,"Hit area restores "+title)
			if errors:return
	game.bindings.clear()
	hud.queue_redraw()
	await frames(2)

func _focused_bindings():
	var rev:int=s.rev
	for shortcut in [KEY_H,KEY_J,KEY_M]:
		for code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_SPACE]:
			game.bindings.clear()
			expect(Bench.Bindings.assign(game.bindings,shortcut,code)=="","Reassign focus key")
			for choice in ["keys","plug-1"]:
				focus_control(choice)
				if errors:return
				var mute:=game.mute_keys
				var help:=scene.focus_hint()
				expect("Enter" in help and "Arrow" not in help,"Buttons use Enter")
				if choice=="plug-1":
					expect("Switch off" in help,"Power action identified")
					if code==KEY_LEFT and shortcut==KEY_H:await snap("01Switch",false)
				keycode(code)
				expect(s.rev==rev and not scene.capture,"User binding never activates a switch")
				if shortcut==KEY_M:expect(game.mute_keys==mute+1,"Mute reaches mixer")
				else:expect(hud.guide if shortcut==KEY_H else hud.folded,"Use shortcut with "+choice+" focused")
				keycode(code)
				expect(not hud.guide and not hud.folded and game.mute_keys==mute+int(shortcut==KEY_M)*2,"Restore toggles")
				if errors:return
	game.bindings.clear()
	move(Vector2(602.,400.))
	hud.queue_redraw()
	await frames(2)

func _edge_cases():
	await super()
	if errors:return
	if model_count==0:
		await _header_labels()
		if not errors:await _focused_bindings()
	if errors:return
	for mapping in [[KEY_H,KEY_Z],[KEY_J,KEY_Y],[KEY_R,KEY_P]]:
		expect(Bench.Bindings.assign(game.bindings,mapping[0],mapping[1])=="","Rebind control")
	expect(Bench.Bindings.valid(game.bindings),"Valid remaps")
	keycode(KEY_H)
	expect(not hud.guide,"Unassigned letter ignored")
	keycode(KEY_Z)
	expect(hud.guide,"Custom target shortcut")
	keycode(KEY_Y)
	expect(hud.folded,"Custom log shortcut")
	keycode(KEY_Z)
	keycode(KEY_Y)
	mouse(Vector2(591.,417.),true,MOUSE_BUTTON_WHEEL_UP)
	keycode(KEY_R)
	expect(stage.zoom>1.,"Original reset ignored")
	keycode(KEY_P)
	expect(stage.zoom==1.,"Custom reset")
	game.bindings.clear()
	var e:int=s.rev
	keycode(KEY_TAB,true)
	expect(scene.focus!="","Reverse focus wraps")
	keycode(KEY_TAB)
	expect(scene.reach.find(scene.focus)!={},"Keyboard focus lands on instrument")
	keycode(KEY_TAB,true)
	expect(hud.areas.has(scene.focus),"Reverse focus returns to interface")
	keycode(KEY_F1)
	await frames(2)
	context=s.id+"  modal"
	expect(hud.help,"Help opened")
	var before:=s.duplicate(true)
	for object in scene.reach.hits:
		tap(object.point)
		if not hud.help:break
	expect(s==before and s.rev==e,"Help intercepts control clicks")
	if hud.help:keycode(KEY_F1)
	await frames(2)
	expect(not hud.help,"Returned from help")

func focus_control(id:String):
	if errors:return
	for i in 22:
		if scene.focus==id:return
		keycode(KEY_TAB)
		keyboard_steps+=1
	expect(scene.focus==id,"Tab focus reaches "+id+"  actual "+scene.focus)

func step_control(key:String,target:=-1,steps:=0):
	if errors:return
	context=s.id+"   keyboard "+key
	focus_control(key)
	if errors:return
	var obj:=scene.reach.find(key)
	if not obj.is_empty() and obj.feel not in Bench.Stroke.CLICK:
		expect(scene.owns_arrow(KEY_RIGHT) and "Enter" in scene.focus_hint(),"Adjustable control owns arrows")
		var mute:=game.mute_keys
		expect(Bench.Bindings.assign(game.bindings,KEY_M,KEY_RIGHT)=="","Mute on a dial key")
		keycode(KEY_ENTER)
		expect(scene.capture!=null and scene.capture.keyboard,"Key capture")
		if errors:return
		if steps:
			var arrow:=KEY_UP if obj.feel in ["pull","counter"] else KEY_DOWN
			for j in steps:
				keycode(arrow)
				keyboard_steps+=1
				if j==0 and steps>1:
					var n:int=s.rev
					keycode(KEY_ENTER)
					expect(scene.capture and is_equal_approx(scene.capture.amount,.25) and n==s.rev,"Early confirmation keeps the first step")
					if errors:return
				if not scene.capture.ready:
					expect(("Up" if arrow==KEY_UP else "Down") in scene.capture.message() or obj.feel=="sweep","Directional keyboard hints")
		else:
			for k in 14:
				keycode(KEY_RIGHT)
				keyboard_steps+=1
				if is_equal_approx(scene.capture.dial,float(target)):break
			expect(is_equal_approx(scene.capture.dial,float(target)),"Arrow adjustment reaches "+str(target))
		expect(scene.capture and scene.capture.ready,"Keyboard ready")
		if errors:return
		expect("Enter" in scene.capture.message() and game.mute_keys==mute,"Confirm without unintentional mute")
		game.bindings.clear()
	keycode(KEY_ENTER)
	actions+=1
	await wait_motion()

func action(key:String):
	if errors:return
	var item:=seek(key)
	if errors:return
	var step:=4 if item.feel in Bench.Stroke.TURN or item.feel in Bench.Stroke.PULL or item.feel=="sweep" else 0
	await step_control(key,-1,step)
	if not errors and failures and key=="case-1" and s.open and not s.signed:
		await reload_case("open hatch")

func trial(i:int):
	if errors:return
	var f:=stage.face
	if failures and i==0 and not s.signed:
		var e:int=s.rev
		var choice:="run"+str(i if f.motion=="tap" else -1)
		focus_control(choice)
		if f.motion!="tap":
			keycode(KEY_ENTER)
			keycode(KEY_RIGHT)
			keycode(KEY_TAB)
			expect(not scene.capture and s.rev==e,"Tab abandons pending adjustment")
			bad_inputs+=1
	await step_control("run"+str(i if f.motion=="tap" else -1),i)
	if errors:return
	var causes:=K.faults(s.id,s.roll)&~int(s.fixed)
	expect(stage.face.selected==i and stage.face.observed==K.response(s.id,s.roll,i,causes),"Keyboard changed actual output")
	expect(hud.output(i)==stage.face.observed,"Keyboard log agrees with instrument")
	if s.signed and s.fixed!=s.marked:
		expect(not s.proof and stage.intermediate&(1<<i)!=0,"Intermediate observation is not final proof")
	else:expect(((s.proof if s.signed else s.survey)&(1<<i))!=0,"Durable keyboard observation")
	if failures and i==1 and not s.signed:await reload_case("two live readings")

func scan(i:int):
	if errors:return
	await action("view"+str(i))
	if errors:return
	var q:=K.pole(s.id,s.roll,i)
	if failures and i==0:
		var backup:=s.duplicate(true)
		await step_control("scan"+str(i),(q+3)%9)
		expect(s==backup and stage.glass=="" and hud.warning,"Misaligned reading rejected")
		bad_inputs+=1
	if errors:return
	await step_control("scan"+str(i),q)
	expect(bool(s.scans&(1<<i)),"Key reader")
	if i==1:await snap("05Reader")
	await panel("retract")
	if i==2 and failures:
		var other:=1 if K.faults(s.id,roll)!=1 else 2
		await panel("mark"+str(other-1))
		await panel("sign")
		expect(not s.signed and C.mistakes(s)==1,"Wrong hypothesis recorded")
		await panel("sign")
		expect(C.mistakes(s)==1,"Repeated bad hypothesis tracked once")
		await panel("mark"+str(other-1))
		bad_inputs+=2
		retries+=1
		await reload_case("rejected hypothesis")

func panel(key:String):
	await step_control(key)

func reload_case(detail:String):
	if errors:return
	var canonical:=var_to_bytes(s)
	var e:=saved
	var previous:=exits
	# A real Escape -> scene disposal -> byte snapshot -> setup.
	keycode(KEY_ESCAPE)
	expect(exits==previous+1 and not scene.active,"Esc exits "+detail)
	keycode(KEY_ESCAPE)
	expect(exits==previous+1,"Closed scene cannot leave twice")
	game.remove_child(scene)
	scene.free()
	await frames(2)
	s=bytes_to_var(canonical)
	scene=Bench.new()
	game.scene=scene
	game.add_child(scene)
	scene.changed.connect(_save)
	scene.leave.connect(_back)
	scene.setup(game,s)
	stage=scene.platform
	hud=scene.hud
	await frames(3)
	expect(scene.active and C.valid(s) and saved==e and canonical==var_to_bytes(s),"Reload preserved "+detail)
	expect(is_equal_approx(stage.pivot.position.y,P.Cradle.AXIS),"Spindle aligned on resume")
	var up:=Vector3.DOWN if s.isolated else Vector3.UP
	expect(stage.pivot.basis.y.is_equal_approx(up),"Orientation on resume")
	if s.tray!=-1:
		expect(stage.bay.cards[s.tray].root.global_position.is_equal_approx(P.Cradle.DOCK),"Lifted card persists")
		expect(stage.bay.cards[s.tray].root.global_basis.y.is_equal_approx(Vector3.UP),"Lifted side visible")
	expect(is_equal_approx(stage.bay.open_amt,1. if s.open else 0.),"Hatch pose")
	all_visible()
	restarts+=1

func repair(i:int):
	if errors:return
	await action("lift"+str(i))
	if failures:await reload_case("loose module")
	if errors:return
	var m:Card=stage.bay.cards[i]
	var kind:=m.mode
	var goal:=L.target(s,i)
	context=s.id+"  keyboard "+kind
	await snap("07"+kind)
	if failures:
		if kind=="clean":await action("adjust0")
		await action("bond"+str(i))
		expect(not bool(s.fixed&(1<<i)) and bool(s.slips&(1<<i)),"Failed calibration counted")
		var old:=s.duplicate(true)
		await action("bond"+str(i))
		expect(s==old,"Repeating a bad setting incurs one correction")
		bad_inputs+=2
		retries+=1
	match kind:
		"drive":await step_control("adjust0",goal)
		"clean":
			for pin in 3:
				if not s.work[i]&(1<<pin):await action("adjust"+str(pin))
		"bridge","weave":
			for order in L.sequence(s,i):await action("adjust"+str(order))
		"ribbon","orbit":
			for j in 3:
				var value:=L.digit(goal,j)
				if L.digit(s.work[i],j)!=value:await step_control("adjust"+str(j),value)
		"chorus":
			for j in 3:
				for k in posmod(L.digit(goal,j,4)-L.digit(s.work[i],j,4),4):
					await action("adjust"+str(j))
	if errors:return
	expect(s.work[i]==goal,"Keyboard repair set "+kind)
	if failures:await reload_case("adjustment before bonding")
	await action("bond"+str(i))
	expect(bool(s.fixed&(1<<i)),"Calibration succeeded")
	await action("seat"+str(i))
	expect(s.tray==-1,"Module refitted")
	if failures and not rechecked and not errors:
		await compare_repair(i)
		rechecked=true

func compare_repair(i:int):
	var original:=s.duplicate(true)
	await action("view"+str(i))
	if errors:return
	expect(stage.glass=="","A stored observation does not reveal the corrected reading")
	await step_control("scan"+str(i),K.pole(s.id,s.roll,i))
	var actual:=K.reading(s.id,s.roll,i,s.marked&~s.fixed)
	expect(stage.glass.begins_with(str(actual)+" ") and original==s,"Retuned sensor reports the physical repair without overwriting history")
	await panel("retract")
	if errors or s.fixed==s.marked:return
	await action("case-1")
	for n in C.lock_count(s.id):await action("turn"+str(n))
	await action("plug-1")
	expect(stage.intermediate==0,"Interim check starts with no false samples")
	var affected:=0
	for n in 3:
		expect(hud.output(n)==-1,"Unrun intermediate setting is blank")
		await trial(n)
		if errors:return
		var old:=K.response(s.id,s.roll,n,s.marked)
		expect(hud.output(n,true)==old,"Arrival reading retained")
		if old!=stage.face.observed:affected+=1
	expect(affected>0 and s.proof==0,"Partial repair changes at least one measurement and no final credit")
	await snap("08Interim")
	await reload_case("partial repair")
	expect(stage.intermediate==0 and stage.face.selected==-1,"No automatic test on resume")
	await action("plug-1")
	for n in C.lock_count(s.id):await action("turn"+str(n))
	await action("case-1")
	expect(s.open and s.signed and s.fixed==original.fixed,"Return to repair with original work intact")

func expected_corrections()->int:
	return retries

func expected_returns()->int:
	return restarts+1

func _case(id:String):
	bad_inputs=0
	restarts=0
	retries=0
	keyboard_steps=0
	rechecked=false
	await super(id)
	print("Keyboard ",id,"  arrows and tab ",keyboard_steps,"  negatives ",bad_inputs,"  restarts ",restarts,"  corrections ",retries)

