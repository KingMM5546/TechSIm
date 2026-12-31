extends "res://tests/teardown.gd"
## Keyboard and guide routes must be playable with cursor-only actions disabled.

const Coach=preload("res://ui/coach.gd")
var return_cues:={}

func check_return(speaker,b,kind:String,task:String):
	var r:Dictionary=b.r
	var expected:=""
	if Deep.alternate(r):
		if r.casefile.variant==6 and Deep.fixed(r,"contacts") and not Deep.fixed(r,"card"):
			expected="card"
		elif r.casefile.variant==5 and Deep.fixed(r,"link") and not Deep.fixed(r,"harness") and Deep.is_out(r,"td_wire"):
			expected="together"
		else:
			for work in Deep.required(r):
				if not Deep.fixed(r,work):return
			if not Deep.closed(r):expected="together"
	if not expected and kind=="pad":
		if not r.connected:expected="plug"
		elif not r.routed:expected="lead"
	if task=="cover":expected="cover" if b.tool=="hand" else "tool_cover"
	if not expected or b.tool=="meter":return
	var line:String=speaker.context()
	expect(line==expected,"voice "+line+" should say "+expected+" at "+task)
	return_cues[expected]=int(return_cues.get(expected,0))+1

func walkthrough(kind:String,v:int,explore:=false):
	tech=true
	setup(kind,v,false)
	open()
	if errors: return
	var b=game.bench
	b.assist=true
	var speaker:=Coach.new()
	speaker.g={"active_window":true,"exiting":false,"mode":"bench","bench":b,"assist":true,"practice":{"active":true}}
	b.add_child(speaker)
	var r:Dictionary=b.r
	if explore:
		# A curious player may loosen a main fastener during an unrelated
		# seat repair. Refit must not loop on a blocked motor.
		context="controller exploration"
		b.bindings={KEY_H:KEY_N}
		var initial:=r.duplicate(true)
		key(KEY_N)
		key(KEY_ENTER)
		expect(not b.lesson.showing(b) and last.contains("Press N") and r==initial,"explain how to recover the rebound guide without changing a part")
		key(KEY_N)
		expect(b.lesson.showing(b) and r==initial,"rebound guide restored")
		b.bindings={}
		key(KEY_V)
		key(KEY_3)
		click(target("plug"))
		key(KEY_SPACE)
		click(target("motor_r"))
		key(KEY_1)
		click(target("stud_main_0"))
		expect(not r.connected and "motor_r" in r.removed and Deep.state(r,"stud_main_0")==-1,"loose board stud beside a removed motor")
		if errors:return
	context="on-demand guidance"
	# The PC alone has 35 internal retainers, each turned twice in
	# both directions. Budget those operations separately and fail
	# immediately on a repeated state, even if the keys still respond.
	var seen:={}
	var retainers:=0
	for part in Deep.modules(r)+["td_main","td_card"]:
		retainers+=Deep.count(r,part)
	for i in 135+4*retainers:
		var task:String=b.Lesson.goal(b)
		var desired:String=b.Lesson.needed(b)
		check_return(speaker,b,kind,task)
		if errors:return
		if task=="cover":
			print("Ready ",case_id," after ",i," assisted actions")
			break
		var text:Dictionary=b.hud()
		var marker:=var_to_bytes([r,b.tool,b.parts,b.view,b.drawer,b.selected,task,text.action])
		if seen.has(marker):
			expect(false,"repeat at steps %d and %d while following %s"%[seen[marker],i,task])
			return
		seen[marker]=i
		expect(text.task!="","descriptive task")
		expect(task!="","target available")
		if errors: return
		if text.action=="C":
			key(KEY_C)
			continue
		if text.action=="T":
			key(KEY_T)
			continue
		if text.action=="X":
			key(KEY_X)
			continue
		if text.action=="R":
			key(KEY_R)
			continue
		if task=="parts":
			key(KEY_V)
			continue
		if desired!=b.tool:
			if desired in Catalog.ITEMS: b.equip(desired)
			elif b.Lesson.TOOL_KEYS.has(desired): key(b.Lesson.TOOL_KEYS[desired])
			else: expect(false,"unreachable tool "+desired)
			continue
		var prev:Dictionary=r.duplicate(true)
		var before:String=b.tool
		key(KEY_ENTER)
		expect(prev!=r or before!=b.tool,"enter reached "+task+" / "+text.task)
		if Deep.is_stud(task) and absi(Deep.state(r,task))==1:
			expect(last.contains("Enter") and not last.contains("circl"),"assist should explain the second half turn")
		if errors: return
	expect(b.Lesson.goal(b)=="cover" and Deep.resolved(r),"guided closure")
	if errors: return
	b.assist=false
	if b.view=="scope": key(KEY_C)
	key(KEY_X)
	finish()

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	var argv:=OS.get_cmdline_user_args()
	if "--fixture" not in argv:
		quit(2)
		return
	if "--all" in argv or "--detour" in argv:
		walkthrough("pad",7,true)
		game.bench.free()
		await process_frame
		if errors or "--detour" in argv:
			if not errors:print("PASS exploratory seat and board fastener")
			quit(1 if errors else 0)
			return
		print("PASS exploratory seat and board fastener")
	var ids:Array=Catalog.MODEL.keys() if "--all" in argv else ["pad","pc","mouse","gpu"]
	for kind in ids:
		for v in (range(8) if "--all" in argv else [0,5,6]):
			walkthrough(kind,v)
			game.bench.free()
			if errors: break
			count+=1
			await process_frame
		if errors: break
	if "--all" in argv and not errors and count!=160:
		errors+=1
		print("FAIL expected 160 local cases")
	print("Reassembly voice ",return_cues)
	print("Keyboard assistance ",count," routes / ",checks," checks / ",drives," changes / ",errors," failures")
	quit(1 if errors else 0)
