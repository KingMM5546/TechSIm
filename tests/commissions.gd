extends SceneTree
## Enumerate all 4^6 bills of materials. Test the actual commission rules for
## every compatible system, failed change, restored prototype and payment.
const C=preload("res://lab/commission.gd")
const P=C.Parts
var checks:=0
var errors:=0
func check(condition:bool,label:String):
	checks+=1
	if not condition:
		errors+=1
		if errors<=8:printerr("FAIL ",label)

func _initialize():
	var fits:=0
	var winners:=[[],[],[]]
	for n in 4096:
		var spec:=[]
		for i in 6:spec.append((n>>(2*i))&3)
		if not P.conflicts(spec):fits+=1
		for project in 3:
			var r:=C.fresh(project)
			for i in 6:C.choose(r,i,spec[i])
			check(C.valid(r,project),"valid selection")
			check(not C.missing(r).is_empty(),"no bypass")
			if P.conflicts(spec):
				check(not C.record(r,"noise"),"cannot run invalid assembly")
				continue
			for id in ["noise","heat","speed"]:
				check(C.record(r,id),"records "+id)
			check(C.valid(r,project) and C.full(r),"measurements survive")
			if C.missing(r):continue
			winners[project].append(spec)
			check(C.paint(r,4) and C.full(r),"paint keeps test")
			check(C.pin(r),"store comparison")
			check(C.choose(r,0,3-spec[0]) and not r.measured,"change invalidates")
			check(C.restore(r) and C.missing(r)=="" and r.draft.parts==spec,"exact restore")
			r.submitted=true
			check(C.valid(r,project) and not C.record(r,"noise") and not C.reset(r) and not C.choose(r,0,0) and not C.restore(r) and not C.paint(r,2),"submission frozen")
			var corrupt:Dictionary=r.duplicate(true)
			corrupt.measured.pop_back()
			check(not C.valid(corrupt,project),"no missing proof")
			corrupt=r.duplicate(true)
			corrupt.baseline.parts[5]=99
			check(not C.valid(corrupt,project),"bad baseline")
	print(fits," compatible bills of material")
	for i in 3:
		print(C.BRIEFS[i].owner," ",winners[i].size()," winning designs. ",winners[i].slice(0,2))
		check(winners[i].size()>1 and P.STARTERS[i] not in winners[i],"earned with choice")
	print(checks," checks / ",errors," failures.")
	quit(int(errors>0))
