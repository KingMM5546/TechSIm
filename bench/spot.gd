extends RefCounted
## Open-case measurements are optional, separate from powered qualification.
## Keep the first and latest sample at each physical test point. No meter
## contact changes a part, consumes a charge or completes a required test.
const Parts=preload("res://bench/teardown.gd")
const PIN={"td_wire":"J1  /  Loom","td_edge":"P1  /  Fingers","td_link":"L1  /  Link","td_card":"C1  /  Interface",
	"motor_r":"Right motor","motor_l":"Left motor","td_new_card":"Spare C1","td_new_link":"Spare L1"}
const SAMPLES={
	"td_wire":["OL","0.12"],"td_edge":["3.80","4.10","4.40","4.70","5.00","0.16","0.20","0.24","0.28","0.32"],
	"td_link":["OL","0.09"],"td_card":["0.08","0.63"],"td_new_card":["0.63"],"td_new_link":["0.09"]}
const SEATS=["OL","2.64","0.14"]

static func name_id(id:String)->String:
	return "td_wire" if id=="td_socket" else id

static func title(r:Dictionary,id:String)->String:
	if PIN.has(id):return PIN[id]
	return Parts.part_label(r,id)

static func unit(id:String)->String:
	return "V" if id in ["td_card","td_new_card"] else "Ω"

static func normal(id:String)->String:
	return "0.5–0.8 V" if unit(id)=="V" else "0–0.5 Ω"

static func code(id:String,n:String)->String:
	if n=="OL":return "OPEN"
	if unit(id)=="V":return "LOW" if n.to_float()<.5 else "IN RANGE"
	return "HIGH" if n.to_float()>.5 else "IN RANGE"

static func value(id:String,n:String)->String:
	return n if n=="OL" else n+" "+unit(id)

static func legal(r:Dictionary,id:String,s:Variant)->bool:
	if not s is String:return false
	if id in SAMPLES:return s in SAMPLES[id]
	if id in Parts.modules(r) or (Parts.name_of(r)=="pad" and id in ["motor_l","motor_r"]):return s in SEATS
	return false

static func valid(r:Dictionary)->bool:
	var points:Variant=r.casefile.get("spots",{})
	if not points is Dictionary or points.size()>14:return false
	if points and not r.casefile.diagnosed:return false
	for id in points:
		if not id is String or not points[id] is Array or points[id].size()!=2:return false
		for n in points[id]:
			if not legal(r,id,n):return false
	return true

static func note(r:Dictionary,raw:String)->bool:
	if not Parts.engaged(r):return false
	var id:=name_id(raw)
	var sample:=Parts.probe(r,raw)
	if not sample or not legal(r,id,sample[0]):return false
	if not r.casefile.has("spots"):r.casefile.spots={}
	var points:Dictionary=r.casefile.spots
	if id not in points:points[id]=[sample[0],sample[0]]
	elif points[id][1]==sample[0]:return false
	else:points[id][1]=sample[0]
	return true
