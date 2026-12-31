extends RefCounted
## Only a completed physical instrument commits a reading. A choice is a
## hypothesis. Closing the lid on a bad card is legal but cannot pass a retest.
const Book=preload("res://bench/casebook.gd")
const Catalog=preload("res://shop/catalog.gd")
const PROBES=Book.PROBES
const Spot=preload("res://bench/spot.gd")
const Parts=preload("res://bench/teardown.gd")
const CONTROL=["left","right","dpad","buttons","led"]
const IDS:={"supply":"Supply","path":"Continuity","visual":"Inspection","response":"Response","load":"Load"}
const WATTS={"pad":2,"mouse":1,"radio":2,"keyboard":3,"console":8,"pc":9,"player":4,"router":5,"arcade":2,"camera":3,"tv":8,"speaker":6,"handheld":3,"phone":5,"tablet":4,"laptop":7,"reader":2,"synth":4,"mini":6,"gpu":9}

static func fresh(variant:int,tech:bool,coach:bool,serial:int=1)->Dictionary:
	var file:={"variant":variant,"engineering":tech,"guided":coach,"serial":serial,
		"before":{},"after":{},"diagnosed":false,"mistakes":0,"strikes":[],
		"locked":0,"rejected":[],"retest":0,"automation":false}
	# Accept the original contract on already-open Build 3 jobs. New
	# Engineering cases include a functional or electrical baseline.
	if tech:file["baseline"]=true
	return file

static func has(r:Dictionary)->bool:
	return r.get("casefile") is Dictionary

static func engineering(r:Dictionary)->bool:
	return has(r) and r.casefile.engineering

static func guided(r:Dictionary)->bool:
	return has(r) and r.casefile.guided

static func kind(r:Dictionary)->String:
	return r.get("kind","pad")

static func watts(r:Dictionary)->float:
	return float(WATTS[kind(r)])

static func options(r:Dictionary)->Array:
	return Book.options(kind(r))

static func mistake(r:Dictionary,cause:String):
	if not has(r): return
	var c:Dictionary=r.casefile
	c.mistakes=mini(999,c.mistakes+1)
	c.strikes.append(cause.left(72))
	if c.strikes.size()>6: c.strikes.pop_front()

static func case_fixed(r:Dictionary)->bool:
	if not has(r) or r.casefile.variant==0: return r.connected
	return Parts.resolved(r)

static func _left(r:Dictionary,id:String)->int:
	var v:int=r.casefile.variant
	if r.stage!="test": return v
	# Power measurements reflect the current pack lead, even on a ticket
	# originally brought in with a different fault. Continuity is isolated.
	if kind(r)=="pad" and not r.connected:
		if id!="path":return 0
		if v>0 and Parts.required(r).all(func(a):return Parts.fixed(r,a)):return -1
	if case_fixed(r): return -1
	if v<5 or v==7: return v
	var a:String=Book.ISSUES[v][0]
	var b:String=Book.ISSUES[v][1]
	if Parts.fixed(r,a): return Book.WORK.find(b)
	if Parts.fixed(r,b): return Book.WORK.find(a)
	return v

static func visible_defect(r:Dictionary)->int:
	var v:=_left(r,"visual")
	# The connector obscures L1 in both of these assemblies.
	return 2 if v==5 else v

static func _meter(bad:bool,value:float,unit:String,ref:String,detail:String)->Dictionary:
	return {"suspect":bad,"detail":detail,"value":value,"unit":unit,"reference":ref}

# Response quality is an internal stimulus parameter. A technician can
# observe a failed return, never a percentage encoding the fault type.
static func response_label(sample:Dictionary)->String:
	if not sample.suspect:return "In range"
	return "No link" if is_zero_approx(float(sample.value)) else "Off spec"

static func reading(r:Dictionary,id:String)->Dictionary:
	return _sample(r,id,false)

# Only historical admission checks use the earlier bench descriptions.
static func _sample(r:Dictionary,id:String,archived:bool)->Dictionary:
	var v:=_left(r,id)
	var k:=kind(r)
	var salt:int=r.casefile.serial%5
	var normal:=5.0+float(salt-2)*.02
	var thermal:bool=Catalog.TESTER[k]=="thermal"
	var local:Array=Book.Modules.DATA[k]
	match id:
		"supply":
			var ref:="4.8–5.2 V"
			if v in [2,5]: return _meter(true,.11+salt*.02,"V",ref,"Source good. Almost nothing reaches the far socket.")
			if v==0 and k=="pad": return _meter(true,0.,"V",ref,"No feed from the pack. External socket still reads 5 V.")
			return _meter(false,normal,"V",ref,"Both ends of the main feed are steady at idle.")
		"path":
			var ref:="0.0–0.5 Ω"
			if v in [3,5]: return _meter(true,999.,"Ω",ref,"The isolated path reads open end to end.")
			if v in [1,6]: return _meter(true,3.8+salt*.3,"Ω",ref,"Resistance across the isolated path is high.")
			return _meter(false,.16+salt*.04,"Ω",ref,"The isolated card path and edge conduct end to end.")
		"visual":
			var ref:="0 markers"
			var detail:="Visible faces clean. Harness marks line up."
			# Some faults are confined to the mating surface under the socket.
			# The same camera result must be possible on a healthy edge and on
			# a hot card. Only a measurement can resolve that ambiguity.
			if v in [1,6] and salt in [0,4]:
				return _meter(false,0.,"marks",ref,detail)
			match v:
				0: detail=Book.LOCAL[k][1]
				7: detail=local[Book.Modules.VISUAL]
				1,6: detail="Dull streaks on the gold fingers. Harness sits square."
				# A proud plug hides the thin link behind it. An isolated
				# continuity measurement distinguishes the two fault paths.
				2,5: detail="The harness mark stops short. The connector obscures L1."
				3: detail="A hairline crosses the narrow strip at L1."
			var bad:=v in [0,1,2,3,5,6,7]
			return _meter(bad,float(int(bad)),"marks",ref,detail)
		"load":
			var w:=watts(r)
			if thermal:
				var temp:=55.+salt*2.
				var msg:="Stable heat curve under the reference load."
				match v:
					0:
						if k!="laptop":
							temp=91.+salt
							msg="Heat builds at the sink. The feed stays steady."
					7:
						if Book.Modules.heat_problem(k):
							temp=86.+salt
							msg="The thermal curve rises when fan speed drops."
					1: temp=78.+salt; msg="Temperature climbs steadily during the load test."
					2,3,5: temp=22.; msg="No heat rise. The fixture never reaches load."
					4,6: temp=96.+salt; msg="The temperature shoots past the upper limit."
				return _meter(temp>70. or temp<40.,temp,"°C","40–70 °C",msg)
			var ref:="%.2f–%.2f W"%[w*.95,w*1.05]
			var power:=w
			var detail:="Demand holds steady throughout the sweep."
			match v:
				0:
					if k=="pad": power=0.; detail="The controller draws no power under load."
					elif k=="player": power=w*.61; detail="The motor spins almost freely. No belt load."
					elif k=="speaker": power=w*.57; detail="High tones draw current. Bass draws almost none."
				1: power=w*.69; detail="Output falls below target as demand rises."
				2,3,5:
					power=0.
					detail="The controller draws no power under load." if k=="pad" and not archived else "The downstream circuit takes no load."
				4,6: power=w*1.28; detail="Draw rises above the target. Fixture limit reached."
			return _meter(absf(power-w)>.05*w,power,"W",ref,detail)
		"response":
			var ref:="In range"
			if v<0: return _meter(false,100.,"%",ref,"All channels follow the reference. No lost events.")
			if v==7: return _meter(true,72.+salt*2.,"%",ref,local[Book.Modules.READ])
			if v==0: return _meter(true,0. if k=="pad" else 54.,"%",ref,Book.LOCAL[k][2])
			if v in [1,6]: return _meter(true,38.+salt*4.,"%",ref,"Bursts of lost events when demand changes.")
			if v in [2,3,5]:
				# A controller that never powers on cannot describe the cause.
				# Keep the old comparison on imported, already accepted jobs.
				if k=="pad" and (not archived or r.casefile.get("baseline",false)):
					return _meter(true,0.,"%",ref,Book.LOCAL[k][2])
				return _meter(true,0.,"%",ref,"No response from the downstream channel.")
			return _meter(true,32.,"%",ref,"Signal errors recur through the test.")
	return _meter(false,0.,"","","No probe selected.")

# Match the visible observations, not the response generator's internal
# stimulus strength. A rejected call leaves its measurements unchanged.
static func _mark(sample:Dictionary)->Array:
	return [response_label(sample) if sample.unit=="%" else sample.value,sample.detail]

static func _intake(r:Dictionary)->Dictionary:
	var c:Dictionary=r.casefile
	return {"stage":"diagnose","kind":kind(r),"casefile":{"serial":c.serial,"variant":c.variant,"baseline":c.get("baseline",false)}}

static func evidence(r:Dictionary,archived:=false)->Dictionary:
	var c:Dictionary=r.casefile
	var fixture:=_intake(r)
	var readings:={}
	for id in c.before:
		readings[id]=_mark(_sample(fixture,id,archived))
	var result:={"fits":[],"remaining":[],"conflict":{}}
	for i in Book.ISSUES.size():
		fixture.casefile.variant=i
		for id in readings:
			if _mark(_sample(fixture,id,archived))!=readings[id]:
				result.conflict[i]=id
				break
		if not result.conflict.has(i):
			result.fits.append(i)
			if i not in c.get("rejected",[]):result.remaining.append(i)
	return result

static func candidates(r:Dictionary)->int:
	if not has(r):return 0
	var c:Dictionary=r.casefile
	# Honor already signed tickets and Build 3 jobs still on their original
	# Engineering contract. For guidance always use today's visible readings.
	var archived:bool=c.get("diagnosed",false) or (c.get("engineering",false) and not c.get("baseline",false))
	return evidence(r,archived).fits.size()

# A guided suggestion must be identical for two jobs with identical notes.
# Choose an unrecorded measurement by the size of its worst remaining group.
static func _split(r:Dictionary,possible:Array)->String:
	var fixture:=_intake(r)
	var best:=possible.size()
	var probe:=""
	for id in PROBES:
		if id in r.casefile.before:continue
		var groups:={}
		var largest:=0
		for i in possible:
			fixture.casefile.variant=i
			var key:=_mark(reading(fixture,id))
			groups[key]=groups.get(key,0)+1
			largest=maxi(largest,groups[key])
		if largest<best:
			best=largest
			probe=id
	return probe

static func revision(r:Dictionary)->String:
	var c:Dictionary=r.casefile
	var complete:bool=c.before.size()==PROBES.size()
	if not c.rejected:
		return "All five tests recorded. Choose another cause." if complete else "Take a different measurement to revise your call."
	var facts:=evidence(r)
	var last:int=c.rejected.back()
	if last in facts.conflict:
		var action:="Choose another cause." if complete else "Try a new test."
		return "%s ruled that out. %s"%[IDS[facts.conflict[last]],action]
	if complete:return "All five tests recorded. Choose another cause."
	if c.guided or not c.engineering:
		# Spend the next measurement on the still-selectable causes first.
		# When only one remains, verify it against the last rejected call.
		var active:Array=facts.remaining
		var next:=_split(r,active if active.size()>1 else active+[last])
		if next:return "That fit the readings too. Try %s next."%IDS[next]
	return "That fit the readings too. Try a new test."

# Use only things that the player actually measured. A powered device
# needs a failed response. A dead path may be confirmed without a keyboard
# press, and a resistive contact can be reproduced under the fixture load.
# Judge the *intake* even when validating a repaired, working assembly.
static func proof_needed(r:Dictionary)->String:
	var c:Dictionary=r.casefile
	if not c.get("baseline",false) or not c.engineering or c.guided:return ""
	var notes:Dictionary=c.before
	if notes.get("response",false):
		# A dark indicator and a visual inspection alone cannot establish
		# whether the circuit is actually receiving power.
		if not (notes.has("supply") or notes.has("path") or notes.has("load")):
			var device:={"kind":kind(r),"casefile":c,"stage":"diagnose"}
			if response_label(reading(device,"response"))=="No link":
				return "Back up the missing link with an electrical reading."
		return ""
	# A measured dead feed and an exposed, unseated plug are direct
	# evidence too. An obstructed link still needs a discriminating test.
	if notes.get("supply",false) and notes.get("visual",false):return ""
	if notes.has("path"):
		if notes.get("supply",false):return ""
		if notes.path:
			var intake:={"kind":kind(r),"casefile":c,"stage":"diagnose"}
			if reading(intake,"path").value>=999.:
				return "" if notes.has("supply") else "Trace the feed on that open circuit."
			if notes.get("load",false):return ""
			return "Check how that resistance behaves under load."
	if notes.get("supply",false):return "Check whether the return path is intact."
	if notes.get("load",false):return "Show what fails on the device or its circuit."
	return "Reproduce the complaint on the device."

static func ready(r:Dictionary)->bool:
	var c:Dictionary=r.casefile
	if c.before.size()<c.locked: return false
	if not true in c.before.values(): return false
	if c.guided or not c.engineering: return true
	return c.before.size()>=2 and not proof_needed(r) and candidates(r)==1

static func requirements(r:Dictionary)->Array:
	var out:=["response"]
	var c:Dictionary=r.casefile
	if c.engineering: out.append("load")
	for key in ["supply","path","visual","load"]:
		if c.before.get(key,false) and not out.has(key): out.append(key)
	if out.size()==1: out.append("supply")
	return out

static func permit(r:Dictionary,action:String)->String:
	if not has(r): return ""
	if not r.casefile.diagnosed: return "Record your diagnosis in Tests before changing a part."
	if not action in Book.WORK: return "Unknown repair."
	return ""

static func invalidate(r:Dictionary):
	if not has(r): return
	r.casefile.after.clear()
	if r.casefile.has("trials"):
		r.casefile.trials.erase("after")
		if not r.casefile.trials:r.casefile.erase("trials")
	r.checks=[]
	r.tested=false
	r.erase("samples")

static func _capture(c:Dictionary,phase:String,summary:String):
	# Optional measured detail only. It is never used as proof of a pass.
	if not summary:
		if c.has("trials"):
			c.trials.erase(phase)
			if not c.trials:c.erase("trials")
		return
	if not c.has("trials"):c.trials={}
	c.trials[phase]=summary.left(72)

# Result 0 accepts the measurement. A third field flags an unsuccessful
# retest even though the measured failure belongs in the record.
static func observe(r:Dictionary,id:String,summary:="")->Array:
	if not has(r) or not id in PROBES or r.stage not in ["diagnose","test"]:
		return [false,"Connect a closed device first."]
	var c:Dictionary=r.casefile
	if r.tested: return [false,"Already verified."]
	var signal_reading:=reading(r,id)
	var finding:bool=signal_reading.suspect
	if r.stage=="diagnose":
		if id=="response":_capture(c,"before",summary)
		# Keep the most recent instrument last for the notebook and guide.
		# Repeats never satisfy a request for a different measurement.
		c.before.erase(id)
		c.before[id]=finding
		return [true,signal_reading.detail]
	if not c.diagnosed or (kind(r)!="pad" and not r.applied):
		return [false,"Restore the bench feed first."]
	if id=="response":_capture(c,"after",summary)
	c.after.erase(id)
	c.after[id]=finding
	if finding:
		if c.retest<=r.reopens:
			mistake(r,"Retest failed")
			c.retest=mini(1000000,r.reopens+1)
		return [true,"Still outside tolerance. Isolate and reopen.",true]
	for check in requirements(r):
		if c.after.get(check,true): return [true,signal_reading.detail]
	if not case_fixed(r): return [true,"The fault remains. Isolate and reopen.",true]
	r.tested=true
	r.checks=CONTROL.duplicate() if kind(r)=="pad" else ["load","signal"]
	return [true,"Verified. Return it to the device shelf."]

static func hypothesis(r:Dictionary,index:int)->Array:
	if not has(r) or r.stage!="diagnose" or index<0 or index>=Book.ISSUES.size(): return [false,"Choose a possible fault."]
	var c:Dictionary=r.casefile
	if c.diagnosed: return [false,"Already logged."]
	if not ready(r):
		if c.locked>c.before.size(): return [false,"Measure a different circuit before revising your call."]
		if not true in c.before.values(): return [false,"Reproduce a fault before submitting."]
		if c.before.size()>=2 and proof_needed(r):return [false,proof_needed(r)]
		if c.before.size()>=2: return [false,"More than one cause fits. Test a different part of the circuit."]
		return [false,"Cross-check with a different measurement."]
	if index in c.rejected: return [false,"That cause was already ruled out."]
	if index!=c.variant:
		c.rejected.append(index)
		c.locked=mini(5,c.before.size()+1)
		mistake(r,"Wrong diagnosis")
		return [false,revision(r)]
	c.diagnosed=true
	r.stage="loosen" if kind(r)=="pad" else "isolate"
	return [true,"Diagnosis recorded. Feed isolated." if kind(r)=="pad" else "Diagnosis recorded. Disconnect the bench feed."]


const MAX_MEMO:=144
static func valid_ideas(draft:Variant)->bool:
	if not draft is Dictionary or draft.size()!=2:return false
	if not draft.get("tags") is Array or draft.tags.size()!=Book.ISSUES.size():return false
	for k in draft.tags:
		if not k is int or k not in [0,1,2]:return false
	if not draft.get("memo") is String or draft.memo.length()>MAX_MEMO:return false
	for i in draft.memo.length():
		if draft.memo.unicode_at(i)<32:return false
	return true

static func valid(r:Dictionary)->bool:
	if not has(r): return not r.has("casefile") and not r.has("teardown")
	var c:Dictionary=r.casefile
	if not c.has_all(fresh(0,false,false).keys()): return false
	if c.has("ideas") and not valid_ideas(c.ideas):return false
	if "baseline" in c and (not c.baseline is bool or not c.baseline or not c.get("engineering",false)):return false
	if not r.get("tested") is bool or not r.get("checks") is Array: return false
	for k in ["variant","serial","mistakes","locked","retest"]:
		if not c[k] is int or c[k]<0: return false
	for k in ["automation","engineering","guided","diagnosed"]:
		if not c[k] is bool: return false
	if c.variant>=Book.ISSUES.size() or c.serial<1 or c.mistakes>999 or c.locked>5 or c.retest>1000000: return false
	if not c.rejected is Array or not c.strikes is Array or c.strikes.size()>6 or c.rejected.size()>c.mistakes: return false
	for strike in c.strikes:
		if not strike is String or strike.length()>72: return false
	for reject in c.rejected:
		if not reject is int or reject<0 or reject>=Book.ISSUES.size() or reject==c.variant or c.rejected.count(reject)>1: return false
	for field in ["before","after"]:
		if not c[field] is Dictionary: return false
		for k in c[field]:
			if k not in PROBES or not c[field][k] is bool: return false
	if c.has("trials"):
		if not c.trials is Dictionary or c.trials.is_empty():return false
		for phase in c.trials:
			if phase not in ["before","after"] or not c[phase].has("response"):return false
			var text:Variant=c.trials[phase]
			if not text is String or text.is_empty() or text.length()>72:return false
			for i in text.length():
				if text.unicode_at(i)<32:return false
	if c.diagnosed!=(r.get("stage")!="diagnose"): return false
	if not Parts.valid(r) or not Spot.valid(r): return false
	if r.stage!="test" and c.after: return false
	if c.diagnosed and not ready(r): return false
	if r.tested:
		if not case_fixed(r) or c.after.values().has(true): return false
		for probe in requirements(r):
			if not c.after.has(probe): return false
		if r.checks.size()!=(5 if kind(r)=="pad" else 2): return false
	elif r.checks: return false
	return true

