## Floor pads keep the three through-aisles, customer lanes and exit clear.
## The current and previous layouts are saved together. A failed move never
## consumes undo. No collision transforms or scene references belong in saves.
extends RefCounted

const DEFAULT := {"arcade":"couch","plant":"leaf","lamp":"window","chest":"radio"}
const PADS := {
	"couch":Vector2(4.77,3.061), "leaf":Vector2(4.78,-.87), "window":Vector2(-3.79,3.93),
	"radio":Vector2(-2.52,2.95), "lounge":Vector2(1.981,2.962), "vinyl":Vector2(-.57,3.02)
}
const YAW := {"couch":-PI*.5,"leaf":-PI*.5,"window":PI,"radio":PI,"lounge":PI,"vinyl":PI}
const ITEMS := {"arcade":"Orbit cabinet","plant":"Rubber plant","lamp":"Reading lamp","chest":"Rolling cabinet"}
const NAMES := {
	"couch":"Couch • right", "leaf":"Couch • left", "window":"West corner",
	"radio":"By the project desk", "lounge":"By the stereo", "vinyl":"By the record shelf"
}
const SIZE := {
	"arcade":Vector3(.66,1.16,.65), "plant":Vector3(.68,1.28,.68),
	"lamp":Vector3(.45,1.55,.45), "chest":Vector3(.65,1.0,.58)
}

static func fresh() -> Dictionary:
	return {"places":DEFAULT.duplicate(),"prior":{}}


static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=2 or not _layout(value.get("places")):
		return false
	return value.get("prior") is Dictionary and (value.prior.is_empty() or _layout(value.prior))


static func _layout(candidate: Variant) -> bool:
	if not candidate is Dictionary or candidate.size()!=DEFAULT.size() or not candidate.has_all(DEFAULT.keys()):
		return false
	var used := []
	for place in candidate.values():
		if not place is String or place not in PADS or place in used: return false
		used.append(place)
	return true


static func _blocked(layout: Dictionary, next: Dictionary, player: Vector2) -> String:
	if not player.is_finite(): return "Step into the central aisle first."
	for item in next:
		if layout[item]==next[item]: continue
		var point: Vector2=PADS[next[item]]
		# A standing capsule must clear the widest furniture and remain able
		# to leave the open side. Don't materialize a prop around the player.
		if point.distance_to(player)<.94:
			return "Move clear of "+NAMES[next[item]].to_lower()+" first."
	return ""


static func move_item(save: Dictionary, item: String, slot: String, player: Vector2) -> String:
	if not valid(save) or item not in ITEMS or slot not in PADS:
		return "Choose a marked spot away from the aisle."
	if save.places[item]==slot: return "That piece is already there."
	if slot in save.places.values(): return "That spot is occupied. Choose a free pad."
	var next: Dictionary=save.places.duplicate()
	next[item]=slot
	var reason:=_blocked(save.places,next,player)
	if reason: return reason
	save.prior=save.places
	save.places=next
	return ""


static func undo(save: Dictionary, player: Vector2) -> String:
	if not valid(save) or not save.prior: return "There is no move to undo."
	var reason:=_blocked(save.places,save.prior,player)
	if reason: return reason
	save.places=save.prior
	save.prior={}
	return ""
