extends RefCounted
## Prices use integer cents. The five original IDs are kept for legacy saves.
## Build 2 assigns a separate serial and bay on intake. Always read ticket.kind.
const New = preload("res://shop/new_devices.gd")
const NEIGHBORS := ["Maya", "Eli", "Jo", "Sam", "Nina", "Tess", "Noah", "June", "Diego", "Mei", "Lena", "Arlo", "Eva", "Malik", "Ren"]
const TESTER_NAME := {
	"inputs":"Input dock", "thermal":"Thermal probe", "display":"Display tester",
	"signal":"Signal meter", "audio":"Audio analyzer"
}
static var TESTER := {"pad":"inputs", "console":"thermal", "pc":"thermal", "tv":"display"}.merged(New.TESTER)

const PEOPLE := ["Maya","Eli","Jo","Sam","Nina"]
const KINDS := ["pad","pad","console","pc","tv"]
static var DEVICE := {"pad":"Wireless controller","console":"Game console","pc":"Desktop PC","tv":"Portable TV"}.merged(New.NAMES)
static var MODEL := {"pad":"ARC R1","console":"ARC S2","pc":"Grove C1","tv":"Lumen T22"}.merged(New.MODEL)
static var QUOTES := {"pad":3500,"console":5400,"pc":6800,"tv":8200}.merged(New.QUOTES)
static var FAULT := {"pad":"No power","console":"Thermal shutdown","pc":"High CPU temperature","tv":"Picture drops out"}.merged(New.FAULT)
const LINES := {
	"Maya":"I dropped this yesterday. It won’t even turn on. Can you take a look?",
	"Eli":"The light went dark after a fall. Could you check the thumbsticks too?",
	"Jo":"The fan gets so loud I can hear it over the game. Then the whole console shuts off.",
	"Sam":"It boots up fine, but after a few minutes the temperature warning comes on. It’s my editing rig.",
	"Nina":"I can hear the show, but the picture breaks up into stripes. Then it goes dark."
}
const ITEMS := ["swab","paste","ribbon","tape"]
const TITLE := {"swab":"Cleaning swab","paste":"Thermal paste","ribbon":"T22 display flex","tape":"Insulating tape"}
const USE := {"swab":"Dust, switches and old paste","paste":"One measured dose","ribbon":"Replacement for the T22 TV","tape":"Anchors a cable or flex"}
const COST := {"swab":150,"paste":425,"ribbon":800,"tape":125}
const INITIAL := {"swab":2,"paste":1,"ribbon":0,"tape":1}
const CAP := {"swab":6,"paste":3,"ribbon":2,"tape":4}
static var KIT := {"pad":[],"console":["swab"],"pc":["swab","paste"],"tv":["ribbon","tape"]}.merged(New.KIT)

static func kind(id:int)->String:
	return KINDS[id-1] if id>0 and id<=KINDS.size() else ""

static func blank()->Dictionary:
	return {"swab":0,"paste":0,"ribbon":0,"tape":0}

static func kit_text(device:String)->String:
	var items:PackedStringArray=[]
	for key in KIT[device]:
		items.append(TITLE[key])
	return "   +   ".join(items) if items else "No supplies required"

static func price(key:String)->int:
	return COST.get(key,0)
