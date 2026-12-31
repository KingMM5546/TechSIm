extends SceneTree
## No shop files or state touched. Check the full fit matrix, revision
## economics, demand, rejection, bounded history, and state round-trips.
const P=preload("res://lab/products.gd")
const B=P.Parts
const M=P.Market
var errors:=0
var assertions:=0
var day:=8
var lab:=P.fresh()

func check(ok:bool,detail:String):
	assertions+=1
	if not ok:
		if errors<10: printerr("FAIL "+detail)
		errors+=1

func issue(action:String,fields:Dictionary={},ok:=true,cash:=100000,cell:=false) -> int:
	var cmd:=fields.merged({"action":action,"stamp":lab.stamp})
	var before:=lab.duplicate(true)
	var reason:=P.apply(lab,day,cash,cmd,cell)
	check(reason.is_empty()==ok,action+" "+reason)
	var after:=lab.duplicate(true)
	if not ok: check(after==before,"atomic "+action)
	else:
		check(P.valid(bytes_to_var(var_to_bytes(lab)),day),"roundtrip "+action)
		check(not P.apply(lab,day,cash,cmd,cell).is_empty() and lab==after,"replay "+action)
	return P.net(lab)-P.net(before)

func test_matrix():
	var possible:=0
	var stable:=0
	var meets:=[0,0,0]
	for number in 4096:
		var parts:=[]
		for i in 6: parts.append((number>>(2*i))&3)
		var draft:={"parts":parts,"brief":0,"finish":0}
		check(B.valid_design(draft),"IDs")
		if B.conflicts(parts): continue
		possible+=1
		var result:=B.measure(parts)
		if result.temp>=B.THERMAL_LIMIT: continue
		stable+=1
		for k in B.BRIEFS.size():
			if not B.misses(result,B.BRIEFS[k]): meets[k]+=1
	print("4096 configurations / fits=",possible," stable=",stable," meets=",meets)
	check(possible>stable and stable>0,"thermal rejection reachable")
	for k in B.BRIEFS.size():
		check(meets[k]>0,"buyer brief has a solution")
		check(B.conflicts(B.STARTERS[k]).is_empty(),"starter fit "+str(k))
		print("Starter ",k," test=",B.measure(B.STARTERS[k])," total=",B.cost(B.STARTERS[k]))

func test_shop():
	var draft:Dictionary=lab.draft.duplicate(true)
	var proposal:={"draft":draft,"brand":"Olive Studio"}
	check(P.valid(lab,day) and P.net(lab)==0,"fresh")
	draft.parts[0]=3
	issue("save",proposal)
	issue("test",proposal,false)
	draft.parts[0]=0
	var sample:=P.sample_cost(draft)
	issue("test",proposal,false,sample-1)
	check(issue("test",proposal,true,sample)==-sample,"sample exact cash")
	issue("test",proposal,false)
	var first:Dictionary=lab.lines[0].duplicate(true)
	check(first.test.noise>B.BRIEFS[0].noise,"starter misses target")
	var order:={"revision":1,"quantity":4,"offer":4}
	var price:=P.unit_cost(first,false)*4
	issue("batch",order,false,price-1)
	check(issue("batch",order)==-price,"hand batch")
	check(P.on_rack(lab)==4,"batch on rack")
	var revenue:=issue("ship",{"revision":1})
	var line:Dictionary=lab.lines[0]
	var slip:Dictionary=line.last
	print("First shipment ",slip," review ",M.buyer(line,line.offer)," revenue ",revenue)
	check(slip.returns>0 and M.returned(first,4,slip.sent)==slip.returns,"visible return")
	check(revenue==slip.sent*(M.price(4)-M.freight(4))-slip.returns*M.price(4),"refund reconciliation")
	issue("ship",{"revision":1},false)
	var left:=P.on_rack(lab)
	if left:
		check(issue("reclaim",{"revision":1})==P.recovery(first)*left,"salvage")
		issue("reclaim",{"revision":1},false)
	draft.parts[5]=1
	issue("test",proposal)
	var better:Dictionary=lab.lines[1]
	check(better.test.noise<first.test.noise and better.test.temp<first.test.temp,"larger fan")
	check(lab.lines[0].test==first.test,"old defect unchanged")
	check(M.rating(better,4)>M.rating(first,4) and M.buyer(better,4)!=M.buyer(first,4),"buyer noticed")
	day+=1
	order.revision=2
	order.quantity=8
	issue("batch",order,false)
	check(issue("batch",order,true,100000,true)==-8*P.unit_cost(better,true),"assembly cell")
	issue("batch",order,false,100000,true)
	check(P.snapshot(lab).stock==8,"world rack")
	var sale_price:=issue("ship",{"revision":2})
	check(sale_price>0 and not lab.lines[1].last.returns,"well-reviewed sale")
	issue("ship",{"revision":2},false)
	day+=1
	issue("offer",{"revision":2,"offer":5})
	issue("ship",{"revision":2})
	check(P.on_rack(lab)==0,"continue next day")
	draft.parts=[3,2,2,2,3,0]
	issue("test",proposal)
	check(not P.no_batch(lab.lines.back()).is_empty(),"thermal cutoff")
	order.revision=3
	order.quantity=1
	issue("batch",order,false)

func test_archive():
	var draft:Dictionary=lab.draft.duplicate(true)
	for i in range(5,65):
		day+=1
		draft.finish=(i+1)%5
		draft.parts=B.STARTERS[(i/5)%3].duplicate()
		draft.brief=(i/5)%3
		draft.parts[5]=1 if draft.brief<2 else 2
		var change:=issue("test",{"draft":draft,"brand":lab.brand})
		check(change==-P.sample_cost(draft),"retirement leaves cash intact")
		var selected:Dictionary=lab.lines.back()
		var rev:int=selected.revision
		var offer:=M.default_offer(draft.brief)
		issue("batch",{"revision":rev,"offer":offer,"quantity":2})
		issue("ship",{"revision":rev})
		if P.on_rack(lab)>0: issue("reclaim",{"revision":rev})
	check(lab.lines.size()==P.HISTORY and P.valid(lab,day),"bounded history")
	print("After 63 designs ",var_to_bytes(lab).size()," bytes, ledger ",P.totals(lab))

func test_invalid():
	for key in lab:
		var bad:=lab.duplicate(true)
		bad[key]=null
		check(not P.valid(bad,day),"invalid field "+key)
	for key in lab.lines[0]:
		var bad:=lab.duplicate(true)
		bad.lines[0][key]=null
		check(not P.valid(bad,day),"invalid line "+key)
	var bad:=lab.duplicate(true)
	bad.lines[0].test.noise+=1
	check(not P.valid(bad,day),"forged result")
	for cmd in [{},{"action":45},{"action":"test","draft":false},{"action":"batch","revision":"1"},{"action":"ship","revision":-1},{"action":"ship","revision":null}]:
		cmd.stamp=lab.stamp
		check(not P.apply(lab,day,10000,cmd).is_empty(),"invalid action")
	check(not P.valid_brand("\n"),"brand controls")

func _initialize():
	test_matrix()
	test_shop()
	test_archive()
	test_invalid()
	print("PASS" if not errors else "FAIL", " lab / ",assertions, " checks / ",errors," failures")
	quit(0 if not errors else 1)

