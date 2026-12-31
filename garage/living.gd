## The crosshair chooses one physical target. Room station cones remain the
## fallback, including on a reduced-motion replay and at customers' counters.
extends Node3D
const Fit=preload("shopfit.gd")
const Home=preload("home.gd")
const Props=preload("home_props.gd")
const Activities=preload("activities.gd")

const Card=preload("res://garage/wall_card.gd")
var card:=Card.new()
var room
var fit
var props:=Props.new()
var activity:=Activities.new()
var targets:=[]
var control_tier:=-1
var club_stage:=0
var home:={}
var daily:=0
var moving:=true


func setup(garage,workroom):
	name="At home"
	room=garage
	fit=workroom
	add_child(card)
	add_child(props)
	props.setup(room,fit)
	add_child(activity)
	activity.setup(room,props)
	room._morning.finished.connect(func(): props.intro(false))
	_controls()


func _target(id:String,center:Vector3,size:Vector3,range_m:=2.43,anchor:Node3D=null):
	targets.append({"id":id,"bounds":AABB(center-size*.5,size),"range":range_m,"anchor":anchor})


func _controls():
	targets.clear()
	control_tier=fit.tier
	club_stage=fit.club_stage
	if club_stage:
		# The cabinet stays on the wall. Transform its boxes once on installation.
		for face:AABB in fit.club.faces:
			var area:AABB=fit.club.global_transform*face
			_target("club",area.get_center(),area.size,2.72)
	# Everyday fixtures. Use the object, including when looking up or down.
	_target("local:mail",Card.MAIL,Vector3(.29,.243,.411),2.72)
	if card.visible:_target("local:keepsake",Card.AT,Card.SIZE,2.72)
	_target("local:bean",Vector3(4.734,.813,.698),Vector3(.711,.508,.774))
	_target("local:ledger",Vector3(5.341,2.032,-1.761),Vector3(.243,1.594,1.896),2.67)
	_target("local:sofa",Vector3(5.37,2.112,.357),Vector3(.162,.611,.541),2.62)
	_target("local:ledger",Vector3(5.37,2.112,1.903),Vector3(.162,.611,.541),2.62)
	_target("switch:ceiling",Vector3(5.327,2.136,-3.504),Vector3(.265,.661,.591),2.77)
	_target("switch:sconce",Vector3(5.214,2.167,1.13),Vector3(.614,.533,.55))
	_target("switch:frame",Vector3(3.708,2.352,4.394),Vector3(1.291,1.445,.076),2.68)
	_target("switch:counter",Vector3(3.35,1.316,3.986),Vector3(.252,.303,.267))
	_target("switch:lamp",Vector3(0,.811,0),Vector3(.451,1.559,.456),2.51,room.lounge.pieces.lamp)
	_target("local:cart",Vector3(0,.508,0),Vector3(.682,1.027,.617),2.51,room.lounge.pieces.chest)
	_target("switch:rug",Vector3(-3.219,.011,0),Vector3(1.94,.022,3.65),2.31)
	_target("switch:rug",Vector3(3.021,.011,1.137),Vector3(2.14,.022,3.427),2.31)
	for z in [-2.079,2.341]:
		for x in [-.37,2.84]:
			_target("switch:ceiling",Vector3(x,2.993,z),Vector3(.487,.546,.489),3.36)
	for side in [-1.,1.]:
		_target("switch:ceiling",Vector3(-3.103,2.811,side*1.389),Vector3(.371,.41,.371),3.12)
		_target("switch:porch",Vector3(-5.31,2.295,side*3.753),Vector3(.342,.468,.345),3.03)
	# Lamps and drawings above the work top. Aim at the mat for the bench.
	_target("switch:light",Vector3(-.285,1.187,-3.929),Vector3(.365,.531,.326))
	_target("switch:light",Vector3(-.063,1.351,-3.825),Vector3(.222,.211,.219))
	_target("switch:bay",Vector3(-2.312,2.294,-3.764),Vector3(2.082,.102,.362),2.92)
	_target("local:clock",Vector3(3.07,2.552,-4.421),Vector3(.549,.548,.166),2.95)
	_target("local:drawings",Vector3(.619,1.65,-4.291),Vector3(1.174,.432,.119),2.71)
	_target("local:toolkit",Vector3(.637,2.063,-4.28),Vector3(2.821,.422,.216),2.78)
	_target("local:toolkit",Vector3(1.62,1.601,-4.296),Vector3(.837,.501,.212))
	_target("local:toolkit",Vector3(-.326,1.601,-4.296),Vector3(.603,.55,.211))
	if control_tier==0:
		_target("local:salvage",Vector3(-.682,1.067,-4.067),Vector3(.403,.307,.454))
		_target("switch:ceiling",Vector3(-.69,3.261,-4.311),Vector3(7.912,.558,.169),3.27)
	elif control_tier<3:
		_target("local:stock",Vector3(-.031,3.031,-4.071),Vector3(7.35,.426,.223),3.27)
	else:
		for sign_z in [-1.,1.]:
			_target("switch:ceiling",Vector3(-.031,3.088,sign_z*3.912),Vector3(7.35,.339,.296),3.27)
	_target("local:meter",Vector3(.146,1.073,-4.212),Vector3(.274,.314,.224))
	_target("local:lens",Vector3(.462,1.018,-4.257),Vector3(.214,.209,.186))
	_target("local:solder",Vector3(.706,1.018,-4.254),Vector3(.172,.192,.172))
	_target("local:supplies",Vector3(1.013,1.02,-4.291),Vector3(.281,.201,.167))
	_target("local:iron",Vector3(1.571,1.025,-3.833),Vector3(.246,.244,.331))
	_target("local:scope",Vector3(1.254,1.116,-4.051),Vector3(.317,.405,.316))
	_target("local:toolkit",Vector3(.637,.506,-3.403),Vector3(2.99,.707,.147))
	_target("local:stock",Vector3(3.055,.434,-3.571),Vector3(1.137,.702,.132))
	_target("local:library",Vector3(-1.656,1.031,-3.899),Vector3(.634,.356,.252))
	_target("local:library",Vector3(-3.201,.396,-3.882),Vector3(.712,.374,.267))
	_target("local:stock",Vector3(-2.257,1.97,-3.883),Vector3(2.017,.417,.353))
	# Paperwork, supplies, furniture.
	_target("local:register",Vector3(-4.858,1.249,1.537),Vector3(.389,.435,.501))
	_target("local:printer",Vector3(-4.86,1.164,.118),Vector3(.314,.264,.356))
	_target("local:pencil",Vector3(-5.033,1.162,-.171),Vector3(.202,.245,.196))
	_target("local:bell",Vector3(-4.672,1.119,-.316),Vector3(.206,.169,.209))
	_target("local:orders",Vector3(-4.942,.536,-2.325),Vector3(.727,1.06,.661))
	_target("local:stock",Vector3(-1.64,.514,3.819),Vector3(2.896,.723,.292))
	_target("local:stock",Vector3(-.819,1.202,4.055),Vector3(.337,.436,.369))
	_target("local:stock",Vector3(-2.61,1.105,4.062),Vector3(.649,.213,.312))
	_target("radio",Vector3(1.246,.329,3.891),Vector3(2.121,.453,.338))
	for x in [.537,1.967]:
		_target("radio",Vector3(x,.72,3.896),Vector3(.495,.362,.351))
	_target("radio",Vector3(1.265,1.225,4.021),Vector3(2.184,.867,.544),2.71)
	_target("radio",Vector3(1.258,2.708,4.317),Vector3(1.797,.584,.124),2.87)
	_target("coffee",Vector3(4.68,1.483,4.071),Vector3(.599,.639,.505),2.72)
	_target("upgrades",Vector3(-1.647,1.881,4.051),Vector3(2.905,1.72,.27),2.92)
	for id in Fit.PLANT_AT:
		var compact:bool=id in ["pothos","trailing","fern"]
		var size:=Vector3(.481,.838,.476) if compact else Vector3(.786,1.352,.853)
		var target:Vector3=Fit.PLANT_AT[id]
		if id=="fern": target+=Vector3(0,-.135,.193)
		_target("flower:"+id,target,size,2.87)
	for key in ["case_l","case_r","record_l","record_r"]:
		var part:Node3D=fit.panels[key].part
		var align:=-1. if key=="case_r" else 1.
		if key.begins_with("case_"):
			_target("switch:"+key,Vector3(.607*align,.46,.01),Vector3(1.212,.916,.069),2.57,part)
		else:
			_target("switch:"+key,Vector3(0,.162,.147),Vector3(.453,.337,.118),2.56,part)


func _notification(what:int):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_instance_valid(props): interrupt()


func before_intro():
	interrupt()
	props.intro(true)


func scratch():
	if not busy() and not room._morning.active and not props.held:
		activity.start("pet")


func interrupt():
	if not is_instance_valid(props): return
	props.cancel()
	activity.stop()


func busy() -> bool:
	return not activity.action.is_empty()


func activate(enabled:bool):
	if not enabled: interrupt()
	props.menu=not enabled
	props.turning=enabled and moving and fit.playing
	props.refresh_coffee()


func set_motion(enabled:bool):
	moving=enabled
	props.moving=enabled
	activity.moving=enabled
	if not enabled: activity.stop()
	props.turning=enabled and room._active and fit.playing
	props.refresh_coffee()


func sync(data:Dictionary):
	var s:Dictionary=data.get("home",{})
	var day:int=data.get("day",1)
	if not is_same(home,s) or day!=daily: interrupt()
	daily=day
	home=s
	var displayed:=card.visible
	card.update_card(data.get("postcard",{}))
	if control_tier!=fit.tier or displayed!=card.visible or club_stage!=fit.club_stage: _controls()
	# The floor plant travels with its pad when an older home is rearranged.
	var pos:Vector3=room.lounge.pieces.plant.position+Vector3.UP*.529
	fit.flowers.leaf.position=pos
	for rec in targets:
		if rec.id=="flower:leaf": rec.bounds.position=pos-rec.bounds.size*.5
	props.sync(data)
	props.turning=moving and room._active and fit.playing


func aim() -> String:
	if not home or room._morning.active: return ""
	if props.held: return "held:"+props.held
	if busy(): return "activity:"+activity.action
	var cam:Transform3D=room.camera.global_transform
	var eye:=cam.origin
	var ray:=-cam.basis.z
	var best:=props.hit(eye,ray)
	var id:String="thing:"+best.id if best.id else ""
	var limit:float=best.distance
	for target in targets:
		if target.id=="local:keepsake" and not card.visible:continue
		if target.id=="local:orders" and (room.station_enabled("delivery") or room.station_enabled("rent")):
			continue
		if target.id=="local:drawings" and room._last.get("carried",0): continue
		# The lower shelf can be seen through trailing leaves, and loose
		# belongings on or in a cabinet come before broad station rectangles.
		if best.id and target.id in ["upgrades","radio","coffee","flower:pothos","local:stock"]: continue
		var origin:=eye
		var direction:=ray
		if target.anchor:
			var inv:Transform3D=target.anchor.global_transform.affine_inverse()
			origin=inv*origin
			direction=inv.basis*direction
		var bounds:AABB=target.bounds
		var point:Variant=bounds.intersects_ray(origin,direction)
		if point==null: continue
		var hit:=origin.distance_to(point)
		if hit>=limit or hit>target.range: continue
		id=target.id
		limit=hit
	return id
