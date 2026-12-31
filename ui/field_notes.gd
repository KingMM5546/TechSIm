extends RefCounted
## Short first-encounter lessons. They pause the shop clock and only describe
## a cause once the player has proved it. The notebook can reopen any page.
const SampleLog=preload("res://ui/meters/sample_log.gd")
const Spot=preload("res://bench/spot.gd")
const Study=preload("res://ui/study.gd")
const Book=preload("res://bench/casebook.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Catalog=preload("res://shop/catalog.gd")
const Route=preload("res://shop/route.gd")
const Growth=preload("res://shop/workshop.gd")
const HOW=[
	"Compare the local signal with the rest of the device. Open the case and check that assembly before removing the board.",
	"Lift the board and inspect the gold edge. A contact pen clears the film. Refit everything and compare the path again.",
	"Inspect J1 on the main board. The two halves need to meet evenly. Detach and reseat the loom before closing.",
	"Compare continuity across L1 with the rest of the isolated path. The underside of the board takes a replacement link.",
	"Find the C1 interface card on the underside. Release the keeper and its screw, then fit the spare card.",
	"Two distinct symptoms point to J1 and L1. Reseat the loom and change the open link. Verify both readings afterward.",
	"A large contact drop can hide an overloaded card. Clean the contact fingers and replace C1. Repeat both measurements.",
	"Compare the module seats with meter 4. Lift the suspect assembly, fit it squarely and check the reading again."
]
const HINTS=[
	["Supply","Voltage is a difference between two points. Compare the feed at both ends of the fixture. A normal source does not guarantee power reaches a device."],
	["Continuity","The simulator checks an isolated path. Low resistance means the path conducts. A high reading suggests a restriction. OL indicates the meter cannot see a conducting path in its range."],
	["Inspection","Look for witness marks that no longer line up, uneven contact patterns, residue or a fine break across a trace. A clean surface cannot prove a circuit is healthy."],
	["Response","Compare an input with the resulting output. A stuck key can report a press correctly and then miss its release. Sweep both directions and test the neutral position too."],
	["Load","Power equals voltage times current. A simulated 5 V fixture drawing 0.4 A uses 2 W. Compare idle with load. A marginal contact can work at idle and drop out when demand rises."]
]
var g
var ui
var waiting:=false
const COLLECT_TESTER:="Press Esc, then collect the tester at drop-off."
const GET_TESTER:="Press Esc, then borrow a tester at Kit’s yellow phone."
const Evidence=preload("res://ui/evidence.gd")
var chart
var topic:Label
var observations:Label
var verified:Label
var interpret:Label

func attach(game):
	g=game
	ui=g.ui

func _card(copy:String,tag:String="BENCH NOTE"):
	var box=ui.card(ui.body,ui.DEEP,16)
	ui.text_block(box,tag,14,ui.HONEY,ui.mono)
	ui.text_block(box,copy,17,ui.CREAM,ui.normal)

func tests_opened():
	# The drawer has the current pickup instructions. Retire only the
	# short arrival prompt. All other messages keep their own lifetime.
	if ui.note.visible and ui.result.text in [COLLECT_TESTER,GET_TESTER]:
		ui.note.hide()

func entered():
	if not is_instance_valid(g.bench) or g.mode!="bench" or not g.coach: return
	var r:Dictionary=g.bench.r
	if not Diagnosis.has(r): return
	if not g.d.skill.seen.has("start") and r.stage=="diagnose":
		if not g.bench.has_tester():
			ui.toast(COLLECT_TESTER if g.bench.tester_ordered else GET_TESTER,false)
			return
		g.d.skill.seen["start"]=true
		g.overlay("lesson","notes")
		var j:Dictionary=g.shop.job(g.d.carried)
		ui.page("First visit    /    "+Catalog.MODEL[j.kind],"Start with the symptom",1,502)
		ui.quote(j.name,Dispatch.complaint(j,Route.complaint(j.kind)))
		var guided:bool=r.casefile.guided or not r.casefile.engineering
		var prompt:="Record an abnormal reading, then review the evidence. Another test can help rule out other causes." if guided else "Record an abnormal reading. Compare at least two different tests to narrow it down to one cause."
		ui.line("Use the "+g.bench.tester_name().to_lower()+" on the device. "+prompt,18,ui.INK)
		ui.rule()
		ui.pair("Open or close Tests at the bench",g.key(KEY_G))
		ui.pair("Repeat the current hint","F3")
		ui.pair("Target guide at the bench",g.key(KEY_H))
		ui.action("Open Tests",_first.bind(true))
		ui.slim("Skip guided testing",_first.bind(false))
		g.persist()
		return
	check()

func open_first_tests()->bool:
	if g.mode!="lesson" or not is_instance_valid(g.bench) or g.bench.r.stage!="diagnose":return false
	_first(true)
	return true

func _first(show:bool):
	if not show:
		g.d.skill.skipped=true
		g.bench.r.casefile.guided=false
		g.bench.coach=false
		g.persist()
	g.return_to_bench()
	if show and not g.bench.dock_open: g.bench.toggle_dock()

func changed():
	if not waiting:
		waiting=true
		check.call_deferred()

func check():
	waiting=false
	if not g.coach or not is_instance_valid(g.bench) or g.mode!="bench": return
	var b=g.bench
	if not Diagnosis.has(b.r) or not b.r.casefile.diagnosed: return
	if b.drag or b.testing or b.r.stage not in ["inside","loosen","isolate","tighten"]: return
	var k:String=b.kind()
	var v:int=b.r.casefile.variant
	var key:=Book.lesson_key(k,v)
	if g.d.skill.seen.has(key): return
	g.d.skill.seen[key]=true
	g.persist()
	g.overlay("lesson","notes")
	_detail(k,v,true)

func _detail(k:String,v:int,first:bool,return_to:=Callable()):
	var headline:=Book.title(k,v)
	var advice:String=HOW[v].replace("meter 4","meter "+g.key(KEY_4))
	if k=="pad" and v==0:
		advice="Use tweezers to slide the white plug into its socket. Lay the wire in its channel before closing the case."
	ui.page(("First finding" if first else "Field notes")+"    /    "+(Catalog.MODEL[k] if v in [0,7] else "Circuit"),headline,1 if first else -1,536)
	# Only a confirmed lesson uses the known mounting style. The sample
	# image and fault controls never read guesses or evidence from the job.
	var clip_in:=first and v in [3,5] and not preload("res://bench/teardown.gd").soldered(g.bench.r)
	Study.new().setup(g,first,k,v,"",clip_in)
	ui.line(Book.lesson(k,v),18,ui.INK,ui.normal)
	if first:
		var r:Dictionary=g.bench.r
		for key in r.casefile.before:
			if r.casefile.before[key]:
				_card(Diagnosis.reading(r,key).detail,"YOUR EVIDENCE    /    "+Diagnosis.IDS[key].to_upper())
				break
	else: _card(advice,"SERVICE IDEA")
	if first and (not g.d.tech or g.bench.r.casefile.guided):
		ui.line(advice,16,ui.GREEN,ui.heavy)
	if first and g.bench.r.get("joint_mount",false):
		ui.line("This link is soldered. On the back of the board, select L1 with tweezers to use the rework station. Each pad remembers its wear.",16,ui.GREEN,ui.heavy)
	ui.rule()
	if not first:
		ui.line("With the cover off, "+g.key(KEY_V)+" opens Parts. Release retainers before lifting an assembly.",16)
		ui.line(g.key(KEY_J)+"    Measurements and notes        "+g.key(KEY_H)+"    Target guide",16,ui.SUB)
	else:
		ui.line("F3   Replay hint      ·      At the bench    "+g.key(KEY_J)+"   Ticket     "+g.key(KEY_H)+"   Guide",16,ui.SUB)
	if first:
		ui.action("Back to the repair",g.navigate(g.return_to_bench,"resume"))
		ui.line("Practice only. Your campaign stays separate." if g.practice.active else "Saved in Field notes. You’ll see each lesson once.",15,ui.SUB,ui.normal)
	else:
		g.back=return_to
		ui.action("Back",g.navigate(return_to))

func manual_path()->String:
	var folder:String=ProjectSettings.globalize_path("res://build/four/manual4") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("Field Manual")
	return folder.path_join("TechSim Field Manual.html")

func manual_button(row:Container):
	if FileAccess.file_exists(manual_path()):
		var b=ui.small_button(row,"Open field manual",open_manual)
		b.tooltip_text="Open the illustrated guide in your browser. The file works offline."

func open_manual():
	# Only an explicit click can open the fixed, local HTML companion.
	var local:=manual_path().simplify_path()
	if not FileAccess.file_exists(local):
		ui.toast("Keep the Field Manual folder next to TechSim.exe.",false)
	elif not g.fixture:
		g.cues.play("notes")
		if OS.shell_open(local)!=OK:ui.toast("Open TechSim Field Manual.html in the Field Manual folder.",false)

func index(page:=0,entry:=0):
	preload("res://ui/field_library.gd").new().setup(g,page,entry)

func _count()->int:
	var known:Dictionary=g.d.skill.completed.duplicate()
	for k in g.d.skill.seen:
		if k!="start": known[k]=true
	return known.size()

func basics(page:int,return_to:Callable):
	ui.page("Practice notes    /    %02d of 05"%(page+1),HINTS[page][0],-1,537)
	Study.new().setup(g,false,"pad",0,Study.PROBES[page])
	g.back=return_to
	ui.line(HINTS[page][1],18,ui.INK)
	var examples:=["Source 5 V, receiver 0 V. Check the route between them before changing a card.",
		"A high reading at the edge with an intact link suggests an imperfect contact. An open link reads OL.",
		"Compare nearby connections. A shifted witness mark can reveal a plug that stopped short.",
		"A single key that fails and an entire dead row call for different hypotheses.",
		"At the same voltage, a 4 W load draws twice the current of a 2 W load. Compare with this ticket’s reference."]
	_card(examples[page],"WORKED EXAMPLE")
	ui.line("Compare a fault with a healthy sample on the diagram. The highlighted block marks the problem area.",16,ui.GREEN,ui.heavy)
	ui.line("These values belong to simulated fixtures in TechSim. Real devices need their own service information.",15)
	var row=ui.row()
	ui.small_button(row,"Previous",basics.bind(page-1,return_to),false,page>0)
	ui.small_button(row,"Next",basics.bind(page+1,return_to),false,page<4)
	ui.action("Back",g.navigate(return_to))

func report():
	var r:Dictionary=g.bench.r
	var c:Dictionary=r.casefile
	g.back=g.counter.work_order
	ui.page(("Practice" if g.practice.active else "Ticket")+"    /    Observations","Bench notebook",1,541)
	if not c.before and not c.after:
		ui.line("Use Tests to record your first measurement.")
	else:
		topic=ui.line("",19,ui.GREEN,ui.heavy)
		observations=ui.line("",17,ui.INK)
		verified=ui.line("",17,ui.INK)
		var bar=ui.card(ui.body,ui.DEEP,12)
		interpret=ui.text_block(bar,"",16,ui.CREAM,ui.normal)
		chart=Evidence.new()
		chart.setup(g,r,describe)
		if c.diagnosed:ui.slim(Book.title(g.bench.kind(),c.variant)+"    /    Lesson",_detail.bind(g.bench.kind(),c.variant,false,report))
	if c.strikes:
		ui.rule()
		ui.line("Rework    /    "+str(c.mistakes),16,ui.RUST,ui.heavy)
		for strike in c.strikes.slice(-2): ui.line("•   "+strike,15)
	if c.get("spots",{}):ui.slim("Probe log    /    "+str(c.spots.size())+" test points",trace_log)
	ui.slim("Instrument guide",basics.bind(0,report))
	ui.action("Return to bench",g.navigate(g.return_to_bench))


func describe(id:String,samples:Array):
	if not is_instance_valid(topic):return
	var a:Dictionary=samples[0]
	var b:Dictionary=samples[1]
	topic.text=Diagnosis.IDS[id]+"    /    "+("Intake and retest" if a and b else ("Intake" if a else "Retest"))
	observations.text="Intake    •    "+a.detail if a else "No intake reading was recorded."
	verified.text="Retest    •    "+b.detail if b else "No retest recorded for this assembly."
	if a.has("trial"):observations.text+="\n"+a.trial
	if b.has("trial"):verified.text+="\n"+b.trial
	verified.visible=not b.is_empty() or g.bench.r.stage=="test"
	if id=="response":interpret.text=SampleLog.COMPARE[g.bench.kind()]
	else:interpret.text=HINTS[Study.PROBES.find(id)][1]

func trace_log(page:=0):
	var r:Dictionary=g.bench.r
	var log0:Dictionary=r.casefile.get("spots",{})
	var count:int=log0.size()
	if not count: report();return
	var start:=page*4
	var total:=ceili(float(count)/4.)
	g.back=report
	ui.page(("Practice" if g.practice.active else "Ticket")+"    /    %d of %d"%[page+1,total],"Probe log",1,570)
	ui.line("First and latest readings at each point. Probe the same part after a repair to compare. OL also appears on an empty seat.",16)
	for i in range(start,mini(start+4,count)):
		var id:String=log0.keys()[i]
		var pair:Array=log0[id]
		var state:=Spot.code(id,pair[1])
		var bar=ui.card(ui.body,ui.DEEP,12)
		ui.text_block(bar,Spot.title(r,id)+"    /    "+Spot.normal(id),16,ui.CREAM,ui.heavy)
		ui.text_block(bar,Spot.value(id,pair[0])+"    →    "+Spot.value(id,pair[1])+"     •     "+state,16,ui.MINT if state=="IN RANGE" else ui.HONEY,ui.mono)
	if total>1:
		var row=ui.row()
		ui.small_button(row,"Previous",trace_log.bind(page-1),false,page>0)
		ui.small_button(row,"Next",trace_log.bind(page+1),false,page+1<total)
	ui.slim("Back to measurements",g.navigate(report))
	ui.action("Return to bench",g.navigate(g.return_to_bench))
