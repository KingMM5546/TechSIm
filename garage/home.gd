## Durable home state. A room projects this state, only settled props go on disk.
## Positions are metres in the shop frame. No nodes, RIDs or input states persist.
extends RefCounted

const Decor=preload("decor.gd")
const TIER := ["Scavenged", "Restored", "Precision", "Future"]
const PLANTS := {
	"pothos":"Coffee pothos", "trailing":"Radio pothos", "fern":"Shelf fern",
	"leaf":"Bean’s rubber plant", "phone":"Phone palm",
	"porch":"Doorstep palm", "window":"Window palm"
}
const SWITCH := {
	"lamp":"Floor lamp", "sconce":"Reading lamp", "counter":"Coffee lamp",
	"light":"Bench light", "bay":"Shelf lights", "ceiling":"Workshop lights",
	"porch":"Porch lights", "frame":"Mountain print",
	"record_l":"Tape drawer", "record_r":"Tape drawer", "case_l":"Display door",
	"case_r":"Display door", "rug":"Kilims"
}
const ON := ["lamp","sconce","counter","light","bay","ceiling","porch","rug"]
const THINGS := {
	"mug":"Coffee mug","can":"Watering can","cup":"Green cup","saucer":"Cup & saucer",
	"tin0":"House blend","tin1":"Dark roast","tin2":"Decaf",
	"guide":"Shop handbook","parcel":"Parts crate","album":"Record sleeve",
	"compact":"1984 computer","pocket":"Pocket console","circuit":"Vintage board",
	"fan":"Cooling unit", "tape":"Tape case","vinyl":"Record"
}


static func fresh() -> Dictionary:
	return {"tier":0,"decor":Decor.fresh(),"coffee":1,"brews":0,"sips":0,"watered":{},"switches":{},"places":{},"blend":0}


static func valid(s:Variant) -> bool:
	if not s is Dictionary: return false
	if s.has("decor"):
		if not Decor.valid(s.decor) or s.decor.places.arcade!="couch": return false
		if s.decor.prior and s.decor.prior.arcade!="couch": return false
	for key in ["tier","coffee","brews","sips","blend"]:
		if not s.get(key) is int or s[key]<0: return false
	for key in ["watered","switches","places"]:
		if not s.get(key) is Dictionary: return false
	if s.tier>3 or s.coffee>3 or s.blend>2: return false
	for key in s.watered:
		if key not in PLANTS or not s.watered[key] is int or s.watered[key]<1: return false
	for key in s.switches:
		if key not in SWITCH or not s.switches[key] is bool: return false
	if enabled(s,"case_l") and enabled(s,"case_r"): return false
	for key in s.places:
		if key not in THINGS or not legal_pose(s.places[key]): return false
	return true


static func legal_pose(x:Variant) -> bool:
	if not x is Transform3D or not x.is_finite(): return false
	var p:Vector3=x.origin
	return absf(p.x)<5.48 and absf(p.z)<4.49 and p.y>-.05 and p.y<3.62 and \
			x.basis.is_equal_approx(x.basis.orthonormalized()) and is_equal_approx(x.basis.determinant(),1.)


static func morning(s: Dictionary) -> void:
	s.coffee=1
	s.places.erase("mug")


static func enabled(s:Dictionary,id:String) -> bool:
	return s.switches.get(id, id in ON)


static func toggle(s:Dictionary,id:String) -> String:
	if id not in SWITCH: return "Choose a switch."
	s.switches[id]=not enabled(s,id)
	if id=="case_l" and s.switches[id]: s.switches.case_r=false
	if id=="case_r" and s.switches[id]: s.switches.case_l=false
	return ""


static func water(s:Dictionary,id:String,day:int) -> String:
	if id not in PLANTS or day<1: return "Choose a plant."
	if day<=s.watered.get(id,0): return "Still moist. Try tomorrow."
	s.watered[id]=day
	return ""


static func brew(s:Dictionary) -> String:
	if s.coffee!=0: return "Finish your cup first."
	s.coffee=3
	s.brews+=1
	return ""


static func sip(s:Dictionary) -> String:
	if s.coffee<=0: return "Your cup is empty. Brew another at the coffee bar."
	s.coffee-=1
	s.sips+=1
	return ""

