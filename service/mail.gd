extends RefCounted
## Mail-in units use an independent tag and tray. Only Shop may transfer
## money. A completed test can be reopened until dispatch from the shelf.
const Gear=preload("res://shop/equipment.gd")

static func fresh()->Dictionary:
	return {"held":0,"next":1,"income":0,"jobs":[],"last":{},"archive":{},"trained":false,"served":[]}

static func job(d:Dictionary,id:int)->Dictionary:
	for j in d.mail.jobs:
		if j.id==id: return j
	return {}

static func valid(d:Dictionary)->bool:
	return d.get("mail")==fresh()
