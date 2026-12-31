extends RefCounted
## Stable tray identities are independent of screw fit. "SF" is short / fine.
## All dimensions are fictional. Every cover has at least one equivalent pair.
const Teardown=preload("res://bench/teardown.gd")
const PROFILES={
	"pad":["SF","SF","MC","MC"],
	"console":["MC","MC","LF","LF"],
	"pc":["MF","LC","LC","MF"],
	"tv":["SC","SC","MF","MF"],
	"radio":["MF","MC","MC","MF"],
	"mouse":["SF","SF","SC","MC"],
	"router":["LC","MC","LC","MF"],
	"player":["SC","MF","SC","MF"],
	"camera":["MF","MF","SF","MC"],
	"keyboard":["SC","MC","MF","SC"],
	"speaker":["LC","LC","MF","MC"],
	"reader":["SF","SC","MF","SF"],
	"phone":["SC","SF","SF","MC"],
	"tablet":["MF","SF","MC","MF"],
	"arcade":["MC","LF","LF","SC"],
	"handheld":["MC","MC","SF","LF"],
	"synth":["LC","MF","MF","SC"],
	"laptop":["LF","MF","LF","SC"],
	"mini":["MF","MC","SC","MC"],
	"gpu":["SF","LF","MC","LF"]
}
const SMALL_BIT=["pad","mouse","camera","player","reader","phone","tablet","handheld"]
const HOMES=[0,1,2,3]
const LENGTH={"S":"Short","M":"Medium","L":"Long"}
const THREAD={"F":"fine","C":"coarse"}

static func bit(r:Dictionary)->String:
	return "PH00" if r.get("kind","pad") in SMALL_BIT else "PH1"

static func code(r:Dictionary,i:int)->String:
	return PROFILES[r.get("kind","pad")][i] if i>=0 and i<4 else ""

static func describe(r:Dictionary,i:int)->String:
	var kind:=code(r,i)
	return "%s · %s thread"%[LENGTH[kind[0]],THREAD[kind[1]]] if kind else ""

static func matches(r:Dictionary,screw:int,hole:int)->bool:
	return screw in HOMES and hole in HOMES and code(r,screw)==code(r,hole)

static func valid(r:Dictionary)->bool:
	if r.get("kind","pad") not in PROFILES: return false
	var ids:Variant=r.get("assignment",HOMES)
	if not ids is Array or ids.size()!=4: return false
	for hole in 4:
		if not ids[hole] is int or ids.count(hole)!=1 or not matches(r,ids[hole],hole): return false
	return true

static func owner(r:Dictionary,hole:int)->int:
	return r.get("assignment",HOMES)[hole]

static func loose(r:Dictionary,id:int)->bool:
	if id not in HOMES: return false
	var source:int=r.get("assignment",HOMES).find(id)
	return source>=0 and r.turns[source]==0

static func first_match(r:Dictionary,id:int)->int:
	for hole in 4:
		if not r.turns[hole] and matches(r,id,hole): return hole
	return -1

static func reject(r:Dictionary,hole:int,chosen:int,manual:bool)->String:
	if hole not in HOMES or r.stage not in ["loosen","tighten"]: return "Reopen the case before loosening it."
	if r.stage=="loosen":
		return "This screw is in the tray." if not r.turns[hole] else ""
	if r.turns[hole]==2: return "This screw is tight."
	if r.turns[hole]==1:
		if chosen!=-1 and owner(r,hole)!=chosen: return "Finish this screw before adding another."
		return ""
	if chosen<0: return "Select a screw in the tray first." if manual else ""
	if not loose(r,chosen) or not matches(r,chosen,hole): return "Incorrect screw."
	return ""

static func turn(r:Dictionary,hole:int,chosen:int,tech:bool,motor:bool)->Array:
	var reason:=reject(r,hole,chosen,tech)
	if reason: return [false,reason]
	var loosening:bool=r.stage=="loosen"
	if not loosening and r.turns[hole]==0 and chosen>=0 and owner(r,hole)!=chosen:
		# Exchange compatible identities as one change. The chosen recess goes
		# empty even if the player starts in a different compatible socket.
		var assignment:Array=r.get("assignment",HOMES).duplicate()
		var source:int=assignment.find(chosen)
		assignment[source]=assignment[hole]
		assignment[hole]=chosen
		r.assignment=assignment
	var amount:=(2 if motor else 1)*(-1 if loosening else 1)
	r.turns[hole]=clampi(r.turns[hole]+amount,0,2)
	if r.turns.count(2)==4: r.stage="test"
	var text:String=["In tray","Half turn","Seated"][r.turns[hole]]
	return [true,"%s   /   %s"%[describe(r,hole),text]]

static func target(b)->String:
	var r:Dictionary=b.r
	if r.stage=="loosen":
		for i in 4:
			if r.turns[i]>0: return "screw"+str(i)
		return "rear"
	if r.stage!="tighten": return ""
	if b.selected>=0:
		var next:=first_match(r,b.selected)
		if next>=0: return "screw"+str(next)
	if 1 in r.turns: return "screw"+str(r.turns.find(1))
	for hole in 4:
		if r.turns[hole]==0: return "slot"+str(owner(r,hole)) if b.tech else "screw"+str(hole)
	return ""

static func is_thread(id:String)->bool:
	if Teardown.is_stud(id): return true
	return id.length()>=5 and (id.begins_with("screw") or id.begins_with("seat") or id.begins_with("bolt")) and id.right(1) in ["0","1","2","3"]

static func loosens(r:Dictionary,id:String)->bool:
	if Teardown.is_stud(id): return Teardown.engaged(r) and Teardown.loose(r,id)
	return id.begins_with("bolt") or (id.begins_with("screw") and r.stage=="loosen")
