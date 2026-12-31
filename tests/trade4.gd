extends "res://tests/specialist_input.gd"
## Real main scene, full travel, on-disk shop and all physical case inputs.
## The calendar snapshots are produced by a paid playthrough in career4.
## We use the same projected targets as the isolated specialist driver.
const RootScene=preload("res://main.tscn")
const Journal=preload("res://shop/journal.gd")
const Firm=preload("res://campaign/firm.gd")
const Narration= preload("res://audio/player_lines.gd")
var routes:="res://build/four/routes/"
var g
var runs:=["tier-1","tier-2","tier-3","tier-4","beacon"]
var revenue:=0
var edits:=0
var started_cases:=0
var rework:=false
var guidance:=false
var guidance_requests:=0
var coverage:={}
var under_review:=false
var trace_misses:=false
var missed_paths:=0

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--fixture") or not OS.has_feature("editor"):
		quit(2)
		return
	for arg in args:
		if arg.begins_with("--routes-at="):routes=arg.trim_prefix("--routes-at=")+"/"
		if arg.begins_with("--stage="):runs=[arg.trim_prefix("--stage=")]
	rework=args.has("--rework")
	guidance=args.has("--guides")
	trace_misses=args.has("--missed-point")
	if args.has("--all-contracts"):
		runs=[]
		for id in K.DATA:runs.append("case-"+id)
	if rework:runs=["rework-tier-1","rework-beacon"]
	render=args.has("--capture")
	photo=args.has("--photos")
	speed=true
	deadline=Time.get_ticks_msec()+1200000
	active_script=true
	folder=ProjectSettings.globalize_path("res://build/four/trade"+str(DisplayServer.window_get_size().x))
	if rework:folder+="-rework"
	if guidance:folder+="-guides"
	if trace_misses:folder+="-trace"
	if render:DirAccess.make_dir_recursive_absolute(folder)
	call_deferred("_trade")

func click_label(label:String,subject:=""):
	if errors:return
	await frames(2)
	if not is_instance_valid(g.ui.modal):
		expect(false,"Missing menu for "+label+" "+g.mode)
		return
	var choices:=[]
	for b in g.ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or b.disabled:continue
		choices.append(b.text)
		if not b.text.strip_edges().begins_with(label):continue
		if subject and not b.accessibility_name.begins_with(subject):continue
		tap(b.get_global_rect().get_center())
		await frames(3)
		return
	expect(false,"Can't choose "+label+" "+str(choices))

func readable() -> String:
	var lines:=PackedStringArray()
	for label in g.ui.modal.find_children("*","Label",true,false):
		if label.is_visible_in_tree():lines.append(label.text)
	return "\n".join(lines).to_lower()

func open_station():
	await click_label("Resume repair")
	if errors:return
	expect(g.mode=="specialist" and is_instance_valid(g.specialist),"Owns live scene")
	if errors:return
	scene=g.specialist
	s=scene.s
	stage=scene.platform
	hud=scene.hud
	scene.changed.connect(_save)
	scene.leave.connect(_back)
	roll=s.roll
	await frames(3)
	expect(is_same(s,g.d.career.active.state) and scene.active and not g.garage.is_inside_tree(),"Single account and camera")
	all_visible()

func check_disk(received:=false):
	if errors:return
	var slot=g.Shop.new()
	slot.save_path=g.shop.save_path
	var failure:String=slot.load_game()
	expect(not failure and not g.save_error,"save confirmation "+failure+" "+g.save_error)
	if errors:return
	var p:Dictionary=slot.data.career
	expect(Journal.valid(slot.data) and slot.data.cents==g.d.cents,"Valid ledger")
	expect(p.heard==g.d.career.heard,"First time specialist narration remembered")
	if not received:expect(p.active.state==s and p.active.ticket==g.d.career.active.ticket,"All adjustments saved")
	else:expect(not p.active and p.slips==g.d.career.slips,"Receipt replaces case")

func _save():
	super()
	edits+=1
	expect(not g.save_error and Journal.valid(g.d),"Persisted state after action "+str(s.rev))

func guided(id:String):
	expect(g.cues.instruction==id and hud.talking==Narration.LINES[id][0] and id in g.d.career.heard,"One-time instruction "+id+" vs "+g.cues.instruction)
	if errors:return
	g.cues.stop_narration(true)
	keycode(KEY_F3)
	await frames(2)
	expect(g.cues.instruction==id and g.cues.narration.playing,"F3 replays the current instruction")

func cue_reference():
	var cues:={}
	for id in Firm.INSTRUCTIONS:
		expect(id in Narration.LINES and not cues.has(id),"unique specialist recording "+id)
		cues[id]=true
	for key in Narration.LINES:
		if key.begins_with("spec"):expect(key in cues,"reachable guide "+key)
	var controls:={}
	for name in K.DATA:
		var card:=C.fresh(name,63821,true)
		expect(Bench.N.instruction(card,-1,"")=="spec_"+name,"device-specific prompt "+name)
		for i in 3:
			card.tray=i
			card.signed=true
			card.marked=1<<i
			var tool:=K.repair(name,i)
			controls[tool]=true
			expect(Bench.N.instruction(card,-1,"")=="spec_"+tool,"calibration hint "+tool)
			expect(Bench.N.instruction(card,-1,"","bond")=="spec_set","SET hint")
			card.fixed=1<<i
			expect(Bench.N.instruction(card,-1,"")=="spec_seat","FIT hint")
			card.fixed=0
	expect(controls.size()==7 and cues.size()==44,"full recording index")

func request_hint(id:String):
	if errors or not guidance:return
	var state:=s.duplicate(true)
	var previous:=[g.coach,g.read_aloud,g.subtitles]
	var paused:bool=hud.help
	if not paused and s.proof!=7:
		if not hud.folded:keycode(KEY_J)
		await frames(2)
		expect(hud.folded,"fold before F3 "+id)
	g.coach=false
	g.subtitles=false
	g.read_aloud=false
	g.cues.stop_narration(true)
	keycode(KEY_F3)
	await frames(2)
	var line:String=Narration.LINES[id][0]
	expect(not g.cues.narration.playing and hud.talking==line and not hud.folded,"silent F3 "+id+" got "+scene.voice+" / "+hud.talking)
	expect(hud.help==paused and s==state,"F3 preserves the active case and controls pause")
	if errors:return
	g.read_aloud=true
	g.subtitles=true
	keycode(KEY_F3)
	await frames(2)
	expect(g.cues.narration.playing and g.cues.instruction==id and hud.talking==line,"spoken F3 "+id)
	expect(s==state and not hud.spills and scene.voice==id,"hint is current and fits")
	g.coach=previous[0]
	g.read_aloud=previous[1]
	g.subtitles=previous[2]
	coverage[id]=true
	guidance_requests+=1

func snap(tag:String,always:=true):
	if guidance and not errors:
		match tag:
			"01Arrival":await request_hint("spec1" if scene.voice=="spec1" else "spec_"+s.id)
			"02Measure":await request_hint("spec_off")
			"03Open":await request_hint("spec_modules")
			"05Reader":await request_hint("spec_read")
			"08Refit":await request_hint("spec"+str(K.tier(s.id))+"_check")
			"09Verified":await request_hint("spec_done")
			_:
				if tag.begins_with("07"):
					move(Vector2(51.,52.))
					await frames(2)
					await request_hint("spec_"+tag.trim_prefix("07"))
					if not coverage.has("spec_set"):
						move(point_on("bond"+str(s.tray)))
						await frames(2)
						expect(scene.hovered.get("code")=="bond","pointer over the real lock")
						await request_hint("spec_set")
				elif tag.begins_with("08"):await request_hint("spec_seat")
	await super(tag,always)

func help_pause():
	await wait_motion()
	keycode(KEY_F1)
	await frames(2)
	expect(hud.help and stage.frozen,"Controls open and motion paused")
	var before:Dictionary=g.d.duplicate(true)
	await frames(21)
	expect(g.d==before,"No income, pickups, machine work or elapsed shift while reading")
	if guidance:
		var line:String="spec1" if scene.voice=="spec1" else "spec_"+s.id
		await request_hint(line)
	await snap("01Controls")
	keycode(KEY_ESCAPE)
	await frames(3)
	expect(g.mode=="specialist" and not hud.help and not stage.frozen,"Esc closes controls only")
	expect(g.d.time>before.time,"Shift clock runs after the guide closes")

func early_access():
	# Explore before taking any live readings. A hint should help the
	# player return to the stand, never volunteer a fault or lock the lid.
	await action("plug-1")
	for i in C.lock_count(s.id):await action("turn"+str(i))
	await action("case-1")
	expect(s.open and not s.survey,"exploratory opening")
	await request_hint("spec_lower")
	if errors:return
	await action("case-1")
	for i in C.lock_count(s.id):await action("turn"+str(i))
	await action("plug-1")
	expect(not s.open and not s.isolated and not s.survey,"back to live measurement")

# Break the path while the guide is speaking. The changed fee must be
# visible before SET, persist through a repeat miss and match the receipt.
func break_path(i:int):
	var first:=hud.fee_label(s)
	var path:=L.sequence(s,i)
	var before:=hud.charge_count(s)
	await action("lift"+str(i))
	if errors:return
	await action("adjust"+str(path[0]))
	move(Vector2(51.,52.))
	keycode(KEY_F3)
	await frames(2)
	expect(s.work[i]==1 and hud.talking and g.cues.narration.playing,"Start the trace with a spoken instruction")
	keycode(KEY_J)
	await frames(2)
	expect(hud.folded,"Make the mistake with the log closed")
	await action("adjust"+str(path[2]))
	if errors:return
	var now:=hud.fee_label(s)
	expect(s.work[i]==0 and hud.charge_count(s)==before+1 and first!=now,"One charge for a broken path")
	expect(hud.warning and hud.result.contains(first+" → "+now) and hud.result.contains("Correction recorded"),"Adjustment fee on the first miss "+hud.result)
	expect(not hud.talking and not hud.folded,"The charge and path are immediately visible")
	# The mixer fades at 440 dB per second. The text must stay readable
	# during that transition as well as after the sound cuts out.
	expect(g.cues.voice_fade or not g.cues.narration.playing,"The guide yields to the correction")
	await frames(6)
	expect(not g.cues.narration.playing and hud.result.contains(first+" → "+now),"No voice after the short fade")
	if errors:return
	check_disk()
	await snap("07MissedPoint")
	await action("adjust"+str(path[2]))
	expect(hud.charge_count(s)==before+1 and hud.result.contains("Fee unchanged at "+now),"Repeated miss on the same card is free")
	await action("bond"+str(i))
	expect(hud.charge_count(s)==before+1 and hud.result.contains("Fee unchanged at "+now),"An incomplete SET on that card is also free")
	expect(not hud.spills,"The projection fits on the service bench")
	await action("seat"+str(i))
	print("Missed point on ",s.id," / ",K.repair(s.id,i),"  ",first," → ",now)
	missed_paths+=1

func revisit(faults:int,prior:int):
	# Repeat an earlier wrong choice after repacking. The first error
	# should still be on the receipt, without charging it a second time.
	var refused:int=hud.prior_corrections.get("refused",0)
	var mask:=0
	for n in range(1,8):
		if refused&(1<<n):
			mask=n
			break
	expect(mask>0 and mask!=faults,"replayed prior diagnosis")
	if errors:return
	for i in 3:
		if mask&(1<<i):await panel("mark"+str(i))
	await panel("sign")
	expect(not s.signed and C.mistakes(s)==1 and Firm.Orders.corrections(g.d.career,g.d.career.active.ticket)==prior,"one correction, one charge")
	expect(hud.result.contains("Fee unchanged") and hud.result.contains(hud.fee_label(s)),"Repacked mark never presents a second charge")
	await request_hint("spec_review")
	if errors:return
	for i in 3:
		if mask&(1<<i):await panel("mark"+str(i))
	expect(not s.marked,"clear mistaken choice")

func _journey(checkpoint:String):
	context="Restore "+checkpoint
	under_review=guidance and rework
	var f:=FileAccess.open(routes+checkpoint+".bin",FileAccess.READ)
	expect(f!=null,"Run tests/career4.gd first")
	if errors:return
	var account:Dictionary=f.get_var()
	f.close()
	expect(Journal.valid(account) and not account.career.active.is_empty(),"Real active contract")
	if errors:return
	g.shop.data=account
	g.shop.events.clear()
	g.d=account
	g.garage.show()
	g.walk()
	g.persist()
	await frames(5)
	var contract:Dictionary=g.d.career.active.ticket.duplicate()
	var tier:int=contract.tier
	var id:String=contract.id
	var opening:int=g.d.cents
	var completed:int=g.d.career.personal
	var volume:int=g.d.career.income-g.d.career.expenses
	var next:String="spec"+str(tier)
	var expected:int=2 if rework else 0
	keycode(KEY_F4)
	await click_label("Contracts")
	await click_label("Resume")
	if errors:return
	if rework:
		expect(Firm.Orders.corrections(account.career,contract)==expected,"fee history restored")
		var displays:Array=g.ui.modal.find_children("*","Label",true,false)
		expect(displays.any(func(n):return n.text=="With 2 corrections"),"case file shows the actual price")
		s=account.career.active.state
		await snap("00Prior")
	var final_case:=id==Firm.Orders.LAST
	if final_case:
		expect("no return address" in readable() and "deep sky lab" in readable() and "customer pays" not in readable(),"Unmarked case names grant source")
		if errors:return
	if tier==1 or (final_case and rework):
		# Re-open through receiving, including the one-off unmarked parcel.
		await click_label("Repack beacon" if final_case else "Return unfinished")
		await click_label("Repack and reset" if final_case else "Return without payment")
		expect(not account.career.active and contract==Firm.Orders.offer(account,id),"No exploit from returning the case")
		await click_label("Open unmarked parcel" if final_case else "Review case","" if final_case else C.label(id))
		await click_label("Unpack beacon" if final_case else "Receive instrument")
		await frames(4)
		if errors:return
		expect(g.mode=="specialist" and is_instance_valid(g.specialist),"Intake to live scene")
		if errors:return
		expect(g.d.career.active.ticket==contract,"Exact case accepted")
		scene=g.specialist
		s=scene.s
		stage=scene.platform
		hud=scene.hud
		roll=s.roll
		scene.changed.connect(_save)
		scene.leave.connect(_back)
		if tier==1:await guided(next)
	else:await open_station()
	if errors:return
	started_cases+=1
	check_disk()
	await snap("01Arrival")
	if final_case or tier==1:await help_pause()
	if under_review:await early_access()
	await trial(0)
	expect(s.survey>0,"First comparison")
	check_disk()
	var before:Dictionary=s.duplicate(true)
	keycode(KEY_ESCAPE)
	await frames(8)
	expect(g.mode=="career" and not g.specialist and g.garage.is_inside_tree(),"Case file after Esc")
	expect(not g.cues.narration.playing and before==g.d.career.active.state,"Silent pause, no changes")
	if errors:return
	await open_station()
	if errors:return
	expect(not hud.talking and not g.cues.narration.playing,"No repeated instructions on resume")
	if guidance:await request_hint("spec_off" if C.failed(s) and K.count(s.survey)>=C.min_trials(s) else "spec_more")
	check_disk()
	for i in [1,2]:await trial(i)
	await snap("02Measure")
	if errors:return
	await action("plug-1")
	if guidance:await request_hint("spec_release")
	for i in C.lock_count(id):await action("turn"+str(i))
	if guidance:await request_hint("spec_uncover")
	await action("case-1")
	if errors:return
	expect(s.isolated and s.open and s.tray==-1,"Open by hand")
	await snap("03Open")
	for i in 3:
		if i==0 and (tier>1 or guidance):
			await action("view0")
			if errors:return
			if tier>1:await guided(next)
			if guidance:await request_hint(next if tier>1 else "spec_reader")
			await snap("04Voice")
			await panel("retract")
			await wait_motion()
		await scan(i)
	if errors:return
	check_disk()
	if guidance:await request_hint("spec_compare")
	var faults:=K.faults(id,roll)
	if under_review:await revisit(faults,expected)
	for i in 3:
		if faults&(1<<i):await panel("mark"+str(i))
	await panel("sign")
	expect(s.signed and not s.fixed,"Confirmed diagnosis")
	var projection:=hud.fee_label(s)
	expect(hud.result.contains(projection),"Show current fee after diagnosis")
	if guidance:await request_hint("spec_lift")
	var trace_count:=0
	for i in 3:
		if not (faults&(1<<i)):continue
		if trace_misses and K.repair(id,i) in ["bridge","weave"]:
			await break_path(i)
			if errors:return
			trace_count+=1
			expected+=1
			projection=hud.fee_label(s)
		await repair(i)
	if errors:return
	await guided(next+"_check")
	await snap("08Refit")
	await action("case-1")
	if guidance:await request_hint("spec_secure")
	for i in C.lock_count(id):await action("turn"+str(i))
	if guidance:await request_hint("spec_on")
	await action("plug-1")
	if guidance:await request_hint("spec_"+s.id)
	for i in 3:await trial(i)
	if errors:return
	expect(C.solved(s) and C.mistakes(s)==int(under_review)+trace_count,"Verified by live controls")
	expect(Firm.Orders.corrections(g.d.career,contract)==expected,"new and old corrections")
	expect(hud.prior_corrections.is_empty()==(not rework),"prior costs available on verified proof")
	expect(hud.fee_label(s)==projection and hud.charge_count(s)==expected,"Bench includes each earlier correction once")
	check_disk()
	await snap("09Verified")
	await panel("finish")
	await frames(6)
	expect(g.mode=="career" and not g.d.career.active,"Settled job")
	if errors:return
	var paid:int=Firm.Orders.payment(contract.quote,expected,account.tech)
	expect(projection==Firm.Orders.Route.cash(paid,true),"Fee at the bench matches settlement")
	expect(account.career.slips.front().slips==expected and not account.career.get("rework",{}).has(id),"history cleared at once")
	var earnings:int=g.d.career.income-g.d.career.expenses-volume
	expect(account.career.personal==completed+1 and account.cents==opening+paid+earnings,"Exactly one lab fee alongside any production cash")
	expect(account.career.slips.front().earned==paid and Firm.Orders.settle(account)!="","Cannot send twice")
	revenue+=paid
	var receipt:=readable()
	if final_case:
		expect("signal verified" in receipt and "13 / 13" in receipt and "taking it home" in receipt and not "returned" in receipt,"Beacon stays with the player after the grant")
	else:
		expect("verified and returned" in receipt and " / 3" in receipt and "back with the instrument" in receipt,"Ordinary repairs still returned to senders")
	await snap("10Receipt")
	check_disk(true)
	if errors:return
	if id=="beacon":
		await click_label("Listen")
		expect(g.mode=="memory" and g.cues.instruction=="scene_signal","The signal is narrated")
		await snap("11Answer")
		await click_label("Continue")
		await click_label("Close")
	else:await click_label("Back to shop")
	expect(g.mode=="walk" and g.garage.site==account.career.site,"Retains location")
	print("Delivered ",id," for ",paid," cents. Production ",earnings,". State changes ",s.rev,". Location ",g.garage.site,".")
	await frames(4)

func _trade():
	# The isolated parent UI constructs three controls before _ready attaches them.
	root.add_child(game.ui)
	game.ui.free()
	game.cues.free()
	g=RootScene.instantiate()
	root.add_child(g)
	await frames(6)
	expect(g.fixture and g.shop.save_path=="user://build2_test.save","Private profile")
	g.reduced=OS.get_cmdline_user_args().has("--reduced")
	g.apply_preferences()
	game.assist=g.assist
	if guidance:cue_reference()
	for item in runs:
		if errors:break
		await _journey(item)
	if trace_misses:expect(missed_paths>0,"Test a repair with a path")
	expect(started_cases==runs.size() and exits==started_cases*2 and edits==saved,"Case count, exit and save signal count")
	if guidance:
		print("F3 ",guidance_requests," paired audio and silent requests, ",coverage.size()," distinct recordings ",coverage.keys())
		if under_review:expect(coverage.has("spec_lower") and coverage.has("spec_review"),"early access and wrong call guidance")
		if runs==["extra-clean"]:expect(coverage.has("spec_clean"),"real clean calibration")
		if not errors:expect(coverage.has("spec_set"),"secure calibration guidance")
		if runs.size()==5:expect(guidance_requests>=80 and coverage.size()>=24,"all five hand repairs fully voiced")
		if runs.size()==13:
			expect(guidance_requests>=208 and coverage.size()>=36,"all thirteen instruments requested in two modes")
			for id in K.DATA:expect("spec_"+id in coverage,"retest control for "+id)
	if g.mode=="specialist":g.clear_specialist()
	g.cues.shutdown()
	var ending:=Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<ending:
		OS.delay_msec(10)
		await process_frame
	g.free()
	game.free()
	await frames(4)
	print("Trade ",runs,"  ",checks," checks  ",edits," real writes  ",actions," gestures  ",revenue," cents paid  ",images," captures")
	if errors:print("FAILED ",errors," checks")
	else:print("PASS real shop, bench, save and specialist pay")
	quit(int(errors>0))
