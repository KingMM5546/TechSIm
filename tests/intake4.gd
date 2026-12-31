extends "res://tests/season3.gd"
## Check every measurement subset independently of the response instrument.
## The instrument suite verifies the observed numbers that go with these flags.

const IntakeView=preload("res://ui/evidence.gd")

# Run the same notebook, report and F3 guidance code with a read-only bench.
class PracticeBench extends RefCounted:
	var r:Dictionary={}
	var dock_open:=true
	func next_check():return "observe"
	func kind():return r.get("kind","pad")

func _guided_notes():
	var bench:=PracticeBench.new()
	var panel:=preload("res://ui/meters/console.gd").new()
	var voice:=preload("res://ui/coach.gd").new()
	panel.b=bench
	voice.g={"dock":{"instruments":panel},"practice":{"active":true}}
	scenario="blind practice starts from the device"
	for k in Catalog.MODEL:
		var hint:=""
		for v in 8:
			bench.r={"stage":"diagnose","kind":k,"casefile":D.fresh(v,false,true,2)}
			if v==0:hint=panel._guide_note()
			expect(hint!="" and panel._guide_note()==hint,"same first test for all "+k+" faults")
	scenario="arcade contact and card"
	for tech in [false,true]:
		for v in [1,6]:
			var c:=D.fresh(v,tech,tech,2)
			var r:={"stage":"diagnose","kind":"arcade","casefile":c,"tested":false}
			bench.r=r
			for probe in ["path","visual"]:D.observe(r,probe)
			panel.screen="report"
			panel.choice=7-v
			expect("2 causes" in panel._status() and "grade" in panel._status() and "tip" not in panel._status(),"warn of uncertain call even in practice")
			var rejection:=D.hypothesis(r,panel.choice)
			expect(not rejection[0] and c.mistakes==1 and c.rejected==[7-v],"charge only a deliberate call")
			panel.choice=-1
			panel.failures=rejection[1]
			expect("Load" in panel.failures and "ruled" not in panel.failures,"recommend a separating measurement")
			for place in ["report","list","report"]:
				panel.screen=place
				expect(voice._tests(bench,r,c,"arcade",false)=="shared_fault","F3 respects ambiguity on "+place)
				expect("Load" in panel._status(),"guidance survives closing the panel")
				expect(not panel.enabled("fault"+str(v)),"no active choice until a new test")
				panel.failures=""
			D.observe(r,"path")
			expect(voice._last_check(r)=="path" and not D.ready(r),"repeating cannot lift the lock")
			D.observe(r,"load")
			expect(D.ready(r) and panel.enabled("fault"+str(v)) and D.hypothesis(r,v)[0],"new measurement resolves both branches")
	scenario="three indistinguishable causes on a dark mouse"
	var file:=D.fresh(5,false,true,3)
	bench.r={"stage":"diagnose","kind":"mouse","casefile":file,"tested":false}
	for pair in [["response",2],["load",3]]:
		D.observe(bench.r,pair[0])
		expect(not D.hypothesis(bench.r,pair[1])[0],"early overlapping call")
		expect(D.evidence(bench.r).fits==[2,3,5],"three optical matches")
		expect(voice._tests(bench,bench.r,file,"mouse",false) in ["prove","spec_more"],"no claim about exactly two explanations")
	# With an open link alone rejected, measuring supply can corroborate
	# the rejection but gives identical results for the two surviving calls.
	for k in Catalog.MODEL:
		if k=="pad":continue
		for v in [2,5]:
			for inputs in [["response"],["load"],["response","load"]]:
				scenario="remaining explanations "+k+" "+str(v)+" "+str(inputs)
				file=D.fresh(v,false,false,2)
				bench.r={"stage":"diagnose","kind":k,"casefile":file,"tested":false}
				for id in inputs:D.observe(bench.r,id)
				expect(D.evidence(bench.r).fits==[2,3,5],"dark downstream channel")
				var reply:=D.hypothesis(bench.r,3)
				expect(not reply[0] and D.evidence(bench.r).remaining==[2,5],"two remaining faults")
				expect("Continuity" in reply[1] and "Continuity" in panel._status(),"prefer the test that distinguishes surviving calls")
				D.observe(bench.r,"path")
				expect(D.ready(bench.r) and D.evidence(bench.r).remaining==[v],"the suggestion separates both causes")
	scenario="all instruments used"
	for tech in [false,true]:
		file=D.fresh(0,tech,false,2)
		bench.r={"stage":"diagnose","kind":"pad","casefile":file,"tested":false}
		for id in ["path","response","supply","load","visual"]:D.observe(bench.r,id)
		for index in [3,2]:
			var retry:=D.hypothesis(bench.r,index)
			var reason:String="Continuity" if index==3 else "Supply"
			panel.failures=panel._revision_text()
			expect(not retry[0] and reason+" ruled that out." in retry[1],"cite the contradictory reading even at five")
			expect(panel.failures==retry[1] and "Choose another cause" in panel.failures,"the report allows correction right away")
			expect(voice._tests(bench,bench.r,file,"pad",false)=="report","do not request a sixth test")
			expect(D.ready(bench.r) and panel.enabled("fault0") and not panel.enabled("fault"+str(index)),"correction remains possible")
		expect(D.hypothesis(bench.r,0)[0],"corrected five-test call")
		panel.failures=""
	scenario="disproved call and new retest"
	file=D.fresh(0,false,true,1)
	bench.r={"stage":"diagnose","kind":"pad","casefile":file,"tested":false,"connected":false,"reopens":0}
	D.observe(bench.r,"supply")
	expect(not D.hypothesis(bench.r,2)[0] and "Supply" in panel._status(),"identify contrary voltage")
	panel.failures=panel._status()
	expect(voice._tests(bench,bench.r,file,"pad",false)=="wrong","actual contradiction")
	D.observe(bench.r,"path")
	expect(D.hypothesis(bench.r,0)[0],"second test")
	bench.r.stage="test"
	bench.r.connected=true
	panel.screen="list"
	panel.failures=""
	for probe in ["load","path","supply"]:
		D.observe(bench.r,probe)
		var cue:=voice._tests(bench,bench.r,file,"pad",false)
		expect(cue==("check_back" if probe=="supply" else "healthy"),"only compare a previous failed measurement")
	voice.g=null
	voice.free()

# Build the signed ticket as stored before the two zero-watt descriptions
# were aligned. Do not ask today's diagnosis rule to construct old evidence.
func _signed_pad(v:int,serial:int,mask:int)->Dictionary:
	var r:=Repair.fresh()
	r.teardown=P.fresh("pad")
	r.stage="loosen"
	r.casefile={"variant":v,"serial":serial,"engineering":true,"guided":false,"baseline":true,
		"before":{"response":true,"load":true},"after":{},"diagnosed":true,"mistakes":0,
		"strikes":[],"locked":0,"rejected":[],"retest":0,"automation":false}
	if mask==26:r.casefile.before.path=false
	return r

func _pad_intake(serial:int):
	var salt:=serial%5
	var dark:=""
	var idle:=""
	for v in [0,2,3,5]:
		scenario="pad power loss %d serial %d"%[v,serial]
		var r:=Repair.fresh()
		r.casefile=D.fresh(v,true,false,serial)
		r.teardown=P.fresh("pad")
		if v in [3,5]:r.joint_mount=true
		var response:=D.reading(r,"response")
		var draw:=D.reading(r,"load")
		var path_sample:=D.reading(r,"path")
		var feed:=D.reading(r,"supply")
		if v==0:
			dark=response.detail
			idle=draw.detail
		expect(response.suspect and response.unit=="%" and response.value==0. and D.response_label(response)=="No link","failed receiver wake")
		expect(draw.suspect and draw.unit=="W" and draw.value==0.,"zero power draw")
		expect(IntakeView.value_text(response)=="No link" and response.detail==dark and not dark.is_empty(),"identical visible response")
		expect(IntakeView.value_text(draw)=="0.00 W" and draw.detail==idle and not idle.is_empty(),"identical visible load")
		var broken:bool=v in [3,5]
		var ohms:=999. if broken else .16+salt*.04
		var volts:=0. if v==0 else (5.+(salt-2)*.02 if v==3 else .11+salt*.02)
		expect(path_sample.suspect==broken and path_sample.unit=="Ω" and is_equal_approx(path_sample.value,ohms),"isolated link resistance")
		expect(IntakeView.value_text(path_sample)==("OL" if broken else "%.2f Ω"%ohms),"visible continuity distinguishes open links")
		expect(feed.suspect==(v!=3) and feed.unit=="V" and is_equal_approx(feed.value,volts),"device-side voltage")
		expect(IntakeView.value_text(feed)=="%.2f V"%volts,"visible supply distinguishes each pair")
		expect(D.observe(r,"response")[0] and D.observe(r,"load")[0],"capture no link and zero watts")
		for mask in [24,26]:
			if mask==26:expect(D.observe(r,"path")[0],"capture continuity")
			expect(D.candidates(r)==(4 if mask==24 else 2),"indistinguishable readings mask "+str(mask))
			expect(not D.ready(r) and not D.hypothesis(r,v)[0],"require more evidence mask "+str(mask))
			expect(r.stage=="diagnose" and not r.casefile.diagnosed and not r.casefile.rejected and r.casefile.mistakes==0,"early call does not cost quality")
			if v in [0,2]:
				var signed:=_signed_pad(v,serial,mask)
				var legal:bool=v==0 or mask==26
				expect(Journal.repair_ok({"kind":"pad","repair":signed},Repair.layout())==legal,"historical signed ticket mask "+str(mask))
		expect(D.observe(r,"supply")[0] and D.ready(r) and D.candidates(r)==1,"supply resolves the pair")
		expect(D.hypothesis(r,v)[0] and D.valid(r),"accept the supported diagnosis")

func _recapture():
	scenario="latest reading and distinct test count"
	var r:=Repair.fresh()
	r.casefile=D.fresh(0,true,false,12)
	r.teardown=P.fresh("pad")
	for id in ["supply","path","supply"]:
		expect(D.observe(r,id)[0],"intake "+id)
	expect(r.casefile.before.keys()==["path","supply"] and r.casefile.before.size()==2,"intake moves repeated test to the end")
	expect(D.hypothesis(r,0)[0],"identified battery lead")
	r.stage="test"
	r.connected=true
	r.routed=true
	for id in ["response","supply","response"]:
		expect(D.observe(r,id)[0],"retest "+id)
	expect(r.casefile.after.keys()==["supply","response"] and r.casefile.after.size()==2,"retest moves repeated test to the end")
	expect(not r.tested and D.observe(r,"load")[0] and r.tested and D.valid(r),"repeated test does not replace required load")

func run():
	_guided_notes()
	for serial in range(1,6):_pad_intake(serial)
	_recapture()
	var distribution:={}
	var wins:={}
	var cases:=0
	var old_only:=0
	var attempts:=0
	var reproduced:=0
	for kind in Catalog.MODEL:
		for v in 8:
			for serial in range(1,6):
				scenario="%s failure %d serial %d"%[kind,v,serial]
				var r:=Repair.fresh() if kind=="pad" else Service.fresh(kind)
				r.casefile=D.fresh(v,true,false,serial)
				r.teardown=P.fresh(kind)
				if v in [3,5]:r.joint_mount=true
				expect(D.valid(r),"valid empty ticket")
				var negative:=r.duplicate(true)
				for bad in [false,1,"",null]:
					negative.casefile.baseline=bad
					expect(not D.valid(negative),"baseline must be true when present")
				negative.casefile=D.fresh(v,false,false,serial)
				expect(D.valid(negative),"Cozy does not require the extra baseline")
				negative.casefile.baseline=true
				expect(not D.valid(negative),"no Engineering marker on a Cozy job")
				negative.casefile=D.fresh(v,true,true,serial)
				expect(D.observe(negative,"response")[0] and D.ready(negative),"lesson accepts its prescribed demonstration")
				cases+=1
				var best:=99
				for mask in range(1,32):
					var t:=r.duplicate(true)
					for i in D.PROBES.size():
						if mask&(1<<i):expect(D.observe(t,D.PROBES[i])[0],"reading "+D.PROBES[i])
					var readings:Dictionary=t.casefile.before
					var possible:=D.candidates(t)
					var evidence:bool="response" in readings
					if (kind=="pad" and v==0) or v in [2,3,5]:
						evidence=evidence and ("supply" in readings or "path" in readings or "load" in readings)
					if readings.has("supply") and ((kind=="pad" and v==0) or v in [2,5]):
						evidence=evidence or readings.has("path") or readings.get("visual",false)
					if "path" in readings:
						evidence=evidence or (v==3 and "supply" in readings) or (v in [1,6] and "load" in readings)
					var previous:bool=possible==1 and readings.size()>=2 and true in readings.values()
					var works:=D.ready(t)
					expect(possible>=1 and works==(previous and evidence),"proof based on observed evidence "+str(mask))
					if works:
						best=mini(best,readings.size())
						if readings.size()<=3:wins[mask]=wins.get(mask,0)+1
						if v==7 or (v==0 and kind!="pad"):
							expect(readings.has("response"),"must reproduce a powered device fault")
							reproduced+=1
					t.casefile.erase("baseline")
					if kind=="pad" and v in [0,2,3,5]:
						previous=D.candidates(t)==1 and readings.size()>=2 and true in readings.values()
					expect(D.ready(t)==previous,"honor readings on open older jobs")
					if previous and not works:
						old_only+=1
						expect(D.hypothesis(t,v)[0] and D.valid(t),"accepted legacy diagnosis still loads")
					attempts+=1
				distribution[best]=distribution.get(best,0)+1
				expect(best in [2,3],"at least one compact route")
	expect(cases==800 and attempts==24800 and old_only>0 and reproduced>0,"all outcomes")
	expect(not wins.is_empty() and wins.values().max()<cases,"no automatic three-test routine")
	print("Intake: ",cases," cases / ",attempts," combinations, minimum readings ",distribution,", grandfathered ",old_only,", widest trio ",wins.values().max())
	print("Intake ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
