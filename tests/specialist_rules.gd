extends SceneTree
## Deterministic service contract sweep. The scene smoke tests use real input.
const C=preload("res://specialists/catalog.gd")
const K=C.Kit
const L=C.Lab
const Notes=preload("res://specialists/notes.gd")
var starter_checks:=0
var open_paths:=0
var exact_ties:=0
var early_calls:=0
var legacy_records:=0
var rejected_checks:={}
var count:=0
var errors:=0
var accepted:=0
var resets:=0
var cases:=0
var seen:={}
var tools:={}
var paths:={}
var budget:=0
var wrong:=0

func expect(ok:bool,what:String):
	count+=1
	if ok:return
	errors+=1
	if errors<14:print("FAIL ",what)

func invalid(s:Dictionary,c:Dictionary):
	var snapshot:=var_to_bytes(s)
	var msg:=C.act(s,c)
	expect(msg!="" and var_to_bytes(s)==snapshot,"Reject atomically "+str(c))
	wrong+=1

func act(s:Dictionary,op:String,at:=-1,to:=-1,handle:=-1):
	var c:=C.request(s,op,at,to,handle)
	var before:int=s.rev
	var issue:=C.act(s,c)
	expect(issue=="" and C.valid(s),str([s.id,s.roll,c,issue]))
	if issue:return
	if s.rev==before:
		expect(op in ["run","scan","sign","adjust","select","bond"],"Idempotent check")
		return
	expect(s.rev==before+1,"Monotonic command token")
	accepted+=1
	if s.rev%8==1:
		invalid(s,c)
		var reload:Dictionary=bytes_to_var(var_to_bytes(s))
		expect(reload==s and C.valid(reload),"Full save reload")
		resets+=1

func fail(s:Dictionary,op:String,at:=-1,to:=-1,handle:=-1):
	invalid(s,C.request(s,op,at,to,handle))

func corrupt(s:Dictionary):
	for k in s:
		var t:=s.duplicate(true)
		t[k]=null
		expect(not C.valid(t),"Null rejected "+k)
		t.erase(k)
		expect(not C.valid(t),"Missing rejected "+k)
	for pair in [
		["v",0],["id","missing"],["id",StringName("loop")],["roll",-1],["roll",2000000001],
		["open",true],["rev",-1],["proof",4],["locks",1],["tray",0],["scans",99],
		["work",[1,2,3]],["work",[false,0,0]],["work",[0,0,null]],["work",[]],
		["fixed",1],["slips",1],["signed",true],["refused",128],["marked",8],
		["work",[0,0,0.]],["work",[{},0,0]],["roll",true],["v",1.],["id",null]
	]:
		var t:=s.duplicate(true)
		t[pair[0]]=pair[1]
		expect(not C.valid(t),"Impossible rejected "+str(pair))
	for c in [{},{"op":5},{"op":"run","at":0,"rev":0,"to":true},{"op":"run","at":0,"rev":0.,"to":2},
		{"op":"scan","at":-1,"to":0,"rev":0},{"op":"turn","at":3,"to":5.,"rev":0},
		{"op":"sign","rev":0,"junk":0},{"op":"fit","rev":0},{"op":"run","rev":0,"at":2147483647,"to":0}]:
		invalid(s,c)

func ready(s:Dictionary,p:int)->bool:
	return s.work[p]==L.target(s,p)

func restore(s:Dictionary,p:int,slip:bool):
	var tool:=K.repair(s.id,p)
	tools[tool]=true
	var target:=L.target(s,p)
	fail(s,"bond",p)
	act(s,"lift",p)
	fail(s,"lift",p)
	fail(s,"seat",(p+1)%3)
	fail(s,"adjust",p,12,0)
	fail(s,"adjust",p,1,12)
	if slip and tool!="clean":
		var n:=C.mistakes(s)
		act(s,"bond",p)
		expect(C.mistakes(s)==n+1,"Wrong calibration is recorded once")
		act(s,"bond",p)
		expect(C.mistakes(s)==n+1,"Repeated wrong calibration is counted once")
	match tool:
		"drive":
			act(s,"adjust",p,target,0)
		"clean":
			for i in 3:act(s,"adjust",p,1,i)
		"bridge","weave":
			var seq:=L.sequence(s,p)
			paths[tool+str(seq)]=true
			if slip:
				act(s,"adjust",p,seq[0],0)
				act(s,"adjust",p,seq[2],0)
				expect(s.work[p]==0,"Failed trace restarts")
			for i in seq:act(s,"adjust",p,i,0)
		"ribbon","orbit","chorus":
			for i in 3:
				act(s,"adjust",p,L.digit(target,i,L.radix(tool)),i)
	expect(ready(s,p),"Intervention reachable "+str([s.id,p,tool]))
	act(s,"bond",p)
	expect((s.fixed&(1<<p))!=0,"Bonded")
	fail(s,"bond",p)
	fail(s,"adjust",p,1,0)
	act(s,"seat",p)

func unlock(s:Dictionary):
	act(s,"plug",-1,1)
	fail(s,"run",0,K.input(s.id,0))
	for p in C.lock_count(s.id):
		fail(s,"case",-1,1)
		act(s,"turn",p,1)
		fail(s,"turn",p,1)
	act(s,"case",-1,1)
	fail(s,"turn",0,0)

func relock(s:Dictionary):
	act(s,"case",-1,0)
	for p in C.lock_count(s.id):
		fail(s,"plug",-1,0)
		act(s,"turn",p,0)
	act(s,"plug",-1,0)

func ticket(id:String,roll:int,tech:bool,slip:bool):
	var s:=C.fresh(id,roll,tech)
	expect(C.valid(s) and s==C.fresh(id,roll,tech),"New contract "+id)
	expect(C.label(id)!="" and C.forecast(id,roll)!="" and C.description(id,roll)!="","Copy")
	if not C.valid(s):return
	var causes:=K.faults(id,roll)
	seen[id+"-"+str(causes)]=true
	if roll==1:corrupt(s)
	fail(s,"scan",0,K.pole(id,roll,0))
	fail(s,"turn",0,1)
	fail(s,"run",0,900)
	fail(s,"lift",0)
	expect(not C.solved(s),"Not solved at start")
	# Opening is allowed even before evidence. No sign-off or reveal.
	unlock(s)
	act(s,"select",-1,causes)
	fail(s,"sign")
	act(s,"lift",1)
	fail(s,"case",-1,0)
	fail(s,"scan",0,K.pole(id,roll,0))
	fail(s,"adjust",1,1,0)
	act(s,"seat",1)
	relock(s)
	for i in 3:
		act(s,"run",i,K.input(id,i))
		var response:=K.response(id,roll,i,causes)
		expect((response<K.standard(id,i))==bool(K.path(id,i)&causes),"Output matches affected dependency")
		for part in 3:
			var after:=K.response(id,roll,i,causes&~(1<<part))
			expect((after>response)==bool(K.path(id,i)&causes&(1<<part)),"Only a repaired stage on this path improves its reading")
	expect(C.failed(s)>0,"Reproduced")
	unlock(s)
	fail(s,"sign")
	for i in 3:
		fail(s,"scan",i,K.pole(id,roll,i)+1)
		act(s,"scan",i,K.pole(id,roll,i))
		var magnitude:=absi(K.reading(id,roll,i,causes)-K.standard_scan(id,roll,i))
		expect((magnitude>K.BANDS[K.tier(id)])==bool(causes&(1<<i)),"Scan in tolerance")
	expect(C.candidates(s)==1 and C.next_evidence(s)=="","Unique evidence")
	if slip:
		var other:=2 if causes==1 else 1
		act(s,"select",-1,other)
		act(s,"sign")
		expect(not s.signed and C.mistakes(s)==1,"Incorrect hypothesis remains open")
		act(s,"sign")
		expect(C.mistakes(s)==1,"Rejected repeated hypothesis counted once")
		act(s,"select",-1,causes)
	act(s,"sign")
	expect(s.signed and s.fixed==0,"Diagnosis does not repair")
	fail(s,"sign")
	for p in 3:
		if causes&(1<<p):restore(s,p,slip)
		else:
			act(s,"lift",p)
			fail(s,"adjust",p,1,0)
			fail(s,"bond",p)
			act(s,"seat",p)
	expect(s.fixed==causes and not C.solved(s),"Retest required")
	relock(s)
	act(s,"run",1,K.input(id,1))
	act(s,"run",1,K.input(id,1))
	expect(s.proof==2 and not C.solved(s),"One trial never verifies the whole device")
	act(s,"plug",-1,1)
	expect(s.proof==0,"Disconnect revokes incomplete proof")
	act(s,"plug",-1,0)
	for i in 3:
		act(s,"run",i,K.input(id,i))
		expect(K.response(id,roll,i,causes&~s.fixed)==K.standard(id,i),"Original response corrected")
	expect(C.solved(s) and C.progress(s)=="Verified" and bool(C.mistakes(s))==slip,"Completed contract")
	fail(s,"plug",-1,1)
	fail(s,"run",1,K.input(id,1))
	var t:=s.duplicate(true)
	t.fixed=0
	expect(not C.valid(t) and not C.solved(t),"Cannot bypass repair")
	t=s.duplicate(true)
	t.rev=1
	expect(not C.valid(t) and not C.solved(t),"Cannot forge a complete job at the first edit")
	t=s.duplicate(true)
	t.rev=C._minimum_edits(s)-1
	expect(not C.valid(t),"Reject insufficient edit history")
	t=s.duplicate(true)
	var p:int=s.work.find_custom(func(x):return x>0)
	if p!=-1:
		t.work[p]=0
		expect(not C.valid(t) and not C.solved(t),"Every bonded setting persisted")
		invalid(t,C.request(t,"plug",-1,1))
	cases+=1
	budget=maxi(budget,var_to_bytes(s).size())

# Exercise every minimum Cozy observation from the visible path table. A
# weak path and an unrelated healthy sensor cannot distinguish two causes.
func cozy_observation(id:String,roll:int):
	var actual:=K.faults(id,roll)
	for front in 3:
		var path:=K.path(id,front)
		if not (path&actual):continue
		var view:=C.fresh(id,roll,false)
		act(view,"run",front,K.input(id,front))
		unlock(view)
		for scanned:int in ([7] if id=="beacon" else [1,2,4]):
			starter_checks+=1
			var s:=view.duplicate(true)
			for slot in 3:
				if scanned&(1<<slot):act(s,"scan",slot,K.pole(id,roll,slot))
			var allowed:=[]
			var equal_output:=0
			for proposal:int in K.pool(id):
				if path&proposal and (scanned&actual)==(scanned&proposal):
					allowed.append(proposal)
					if K.response(id,roll,front,proposal)==K.response(id,roll,front,actual):
						equal_output+=1
			var label:="%s output %s scans %s options %s"%[id,front,scanned,allowed]
			expect(actual in allowed and allowed.size()==C.candidates(s),"Path and reader evidence "+label)
			if allowed.size()==1:
				early_calls+=1
				expect(C.next_evidence(s)=="","Single justified Cozy observation still enough "+label)
				act(s,"select",-1,actual)
				act(s,"sign")
				expect(s.signed and not C.mistakes(s),"Complete Cozy call "+label)
				continue
			open_paths+=1
			exact_ties+=int(equal_output>1)
			var guide:=C.next_evidence(s)
			expect(guide.begins_with("%d fault sets fit."%allowed.size()) and guide.contains("Scan "),"Overlapping paths need a scan "+label)
			var suggested:=-1
			for slot in 3:
				if guide.contains("Scan "+str(K.CODES[slot])+" "):suggested=slot
			if suggested==-1:
				expect(false,"Name a distinguishing module "+label)
			else:
				var hits:=0
				for proposal:int in allowed:hits+=int(bool(proposal&(1<<suggested)))
				expect(not (scanned&(1<<suggested)) and hits>0 and hits<allowed.size(),"Scan narrows the field "+label)
			for proposal:int in allowed:
				var attempt:=s.duplicate(true)
				act(attempt,"select",-1,proposal)
				var before:=var_to_bytes(attempt)
				var outcome:=C.act(attempt,C.request(attempt,"sign"))
				expect(outcome!="" and outcome==guide and before==var_to_bytes(attempt),"No guesses scored "+label)
				expect(Notes.instruction(attempt,-1,"")=="spec_modules" and Notes.next_step(attempt,-1,"",true)==guide,"Guide asks for evidence "+label)
				expect(C.mistakes(attempt)==0 and not attempt.signed,"Clean premium stays available "+label)
				# Emulate a v1 record accepted by earlier Cozy builds. A player
				# may already have signed, or have a correction in progress.
				var previous:=s.duplicate(true)
				previous.marked=proposal
				previous.rev+=2
				if proposal==actual:previous.signed=true
				else:previous.refused=1<<proposal
				var reloaded:Dictionary=bytes_to_var(var_to_bytes(previous))
				expect(C.valid(reloaded) and C.mistakes(reloaded)==int(proposal!=actual),"Earlier record loads "+label)
				if not previous.signed:
					expect(Notes.instruction(reloaded,-1,"")=="spec_modules","Reopened record offers a scan "+label)
				legacy_records+=1
			if suggested>=0:
				act(s,"scan",suggested,K.pole(id,roll,suggested))
				expect(C.candidates(s)<allowed.size(),"Proposed comparison actually helped "+label)
			for slot in 3:
				if not (s.scans&(1<<slot)):act(s,"scan",slot,K.pole(id,roll,slot))
			act(s,"select",-1,actual)
			act(s,"sign")
			expect(s.signed and C.mistakes(s)==0,"Inspection still earns clean call "+label)

# Rebuild the reason for each possible wrong mark using only the displayed
# bands, recorded paths and required number of suspects. No answer key.
func check_explanations(id:String,roll:int):
	for tech in [false,true]:
		for survey in range(1,8):
			var trial:=C.fresh(id,roll,tech)
			if K.count(survey)<C.min_trials(trial):continue
			var weak:=0
			for i in 3:
				if not (survey&(1<<i)):continue
				act(trial,"run",i,K.input(id,i))
				if Notes.trial_value(trial,i)<K.standard(id,i):weak|=1<<i
			if not weak:continue
			unlock(trial)
			for scans in range(1,8):
				if K.count(scans)<C.min_scans(trial):continue
				var s:=trial.duplicate(true)
				var outside:=0
				for i in 3:
					if not (scans&(1<<i)):continue
					act(s,"scan",i,K.pole(id,roll,i))
					var gap:=absi(Notes.scan_value(s,i,false)-K.standard_scan(id,roll,i))
					if gap>K.BANDS[K.tier(id)]:outside|=1<<i
				var reason:=C.next_evidence(s)
				var fitting:=[]
				for mark:int in K.pool(id):
					if (mark&scans)==outside and (K.failing(id,mark)&survey)==weak:fitting.append(mark)
				expect(not fitting.is_empty() and (reason=="")==bool(fitting.size()==1),"Signature depends on visible readings")
				if reason:continue
				for mark in range(1,8):
					if mark==fitting[0]:continue
					var copy:=s.duplicate(true)
					act(copy,"select",-1,mark)
					act(copy,"sign")
					var advice:=Notes.next_step(copy,-1,"",false)
					var clue:=""
					if not mark in K.pool(id):
						clue="three modules" if id=="beacon" else ["","one suspect","one or two suspect","two suspect","two suspect"][K.tier(id)]
					elif (mark&scans)&~outside:clue="within tolerance"
					elif (mark&scans)!=outside:clue="outside tolerance"
					elif weak&~K.failing(id,mark):clue="weak output"
					else:clue="tested normally"
					expect(Notes.posted(copy) and not copy.signed and C.mistakes(copy)==1,"Genuine contradiction, one charge")
					expect(advice.contains(clue) and advice==Notes.next_step(copy,-1,"",true),"Ground the correction in readings "+advice+" vs "+clue)
					expect(Notes.instruction(copy,-1,"")=="spec_review","Spoken hint covers only a recorded contradiction")
					rejected_checks[clue]=rejected_checks.get(clue,0)+1

func _initialize():
	if not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	var began:=Time.get_ticks_msec()
	expect(not C.valid({}) and C.fresh("",1,false).is_empty() and C.fresh("loop",0,false).is_empty(),"Missing state and invalid seed")
	expect(C.models(0)==[] and C.models(9)==[],"Unknown tier")
	for tier in range(1,5):
		var list:=C.models(tier)
		expect(list.size()==3,"Three regular models per tier")
		if tier==4:list.append("beacon")
		for id in list:
			expect(C.tier(id)==tier,"Correct tier")
			var seeds:=[1,2000000000]
			for n in 200:
				if seeds.map(func(r):return K.faults(id,r)).has(K.faults(id,n+2)):continue
				seeds.append(n+2)
			expect(seeds.size()>=K.pool(id).size(),"Seed coverage "+id)
			var observed:={}
			for seed_value in seeds:
				var outcome:=K.faults(id,seed_value)
				if not observed.has(outcome):
					cozy_observation(id,seed_value)
					check_explanations(id,seed_value)
					if id=="whorl" and outcome==6:
						var whorl:=C.fresh(id,seed_value,false)
						expect(K.failing(id,outcome)==7 and Notes.conclusion(whorl).begins_with("Two modules"),"Whorl B + C can affect all three signals")
					observed[outcome]=true
				for tech in [false,true]:
					ticket(id,seed_value,tech,tech)
			for mask in K.pool(id):expect(seen.has(id+"-"+str(mask)),"Every fault "+id)
	expect(tools.size()==7,"All intervention families")
	expect(starter_checks==300 and open_paths==189 and early_calls==111 and exact_ties>=147,"All minimum observations")
	print("Feedback ",JSON.stringify(rejected_checks))
	print("Cozy evidence ",starter_checks," unique ",early_calls," ambiguous ",open_paths," same output ",exact_ties," earlier saves ",legacy_records)
	print("SPECIALIST ",JSON.stringify({"runtime":Engine.get_version_info().string,"checks":count,"cases":cases,"legal_commands":accepted,"negative_commands":wrong,"reloaded":resets,"case_types":seen.size(),"tools":tools.keys(),"routes":paths.size(),"max_bytes":budget,"ms":Time.get_ticks_msec()-began,"errors":errors}))
	if not errors:print("PASS specialist state, service and evidence")
	quit(1 if errors else 0)

