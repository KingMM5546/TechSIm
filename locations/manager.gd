extends RefCounted
## Address changes keep the same player, hands, queues, daylight, customers,
## couriers and devices. The garage remains assembled at its original address.
const Address=preload("res://locations/address.gd")
const Passage=preload("res://locations/passage.gd")
var portal:=preload("res://locations/portal.gd").new()
var rooms:={}
var current:Address
var frontage:Node3D
var _home:=PackedVector3Array()
var _street:=Vector3.ZERO
var _snap:=.1
var _parked:={}
var _plan:={}
var _garden:=[]
var _trees:=[]

func home(room,street:Node3D):
	frontage=street
	_street=room._street.position
	_snap=room.body.floor_snap_length
	# Houses have projecting garden fences. Their ends would pass through
	# the wider shopfront. Keep their layers for the return trip home.
	for item in frontage.get_children():
		if item is MeshInstance3D and str(item.name).begins_with("Garden"):
			_garden.append([item,item.layers])
		if item.name in ["Oak 0","Oak 1"]:
			_trees.append([item,item.position,1. if item.name=="Oak 0" else -1.])
	for item in room._street.block._parts:
		var box:AABB=item.global_transform*item.get_aabb()
		if box.end.x> -5.44 and absf(box.get_center().z)<7.408 and box.size.y<3.06:
			_garden.append([item,item.layers])
	Passage.new().hang(room,0)
	for bay in room._bays:
		for part in [bay.part,bay.label,bay.lens]:_home.append(part.position)
	_plan={"bounds":Rect2(-5.5,-4.5,11.,9.),"stations":room.STATIONS,"fixtures":[]}

func choose(room,site:int,data:Dictionary):
	if site==room.site or site not in [0,1,2] or not room.is_inside_tree():return
	if site and room._morning.active:return
	room.living.interrupt()
	var before:CharacterBody3D=room.body
	_parked[room.site]=[before.position,before.rotation.y,room.camera.rotation.x]
	if current:current.hide()
	var move:=Vector3.ZERO
	var bay_offset:=Vector3.ZERO
	current=null
	room.site=site
	if site!=0:
		if not rooms.has(site):
			var place:=Address.new()
			room.add_child(place)
			place.build(site)
			rooms[site]=place
		current=rooms[site]
		current.show()
		move=current.position
		bay_offset=move+Vector3(current.plan.shelf.x+2.45,.0,current.plan.shelf.y+4.058)
		current.sync(data,room._motion_enabled,true)
	for row in _garden:row[0].layers=0 if site else row[1]
	for row in _trees:
		row[0].position=row[1]+(Vector3(-.919,0.,3.927*row[2]) if site else Vector3.ZERO)
	frontage.position=move
	# Each shop has different window openings. The corner shop has
	# a second aperture along the return of the bay.
	var block=room._street.block
	block.set_process(site==0)
	portal.reset()
	if site:
		for item in block._parts:item.visible=true
	room._ambience.position=move
	room._street.position=_street+move
	room._street._shutter.visible=site==0
	room._clients.position=_street+move
	room._staging.position=move
	for i in room._bays.size():
		var bay:Dictionary=room._bays[i]
		bay.part.position=_home[i*3]+bay_offset
		var fascia:=Vector3(0.,-.018,.039) if site else Vector3.ZERO
		bay.label.position=_home[i*3+1]+bay_offset+fascia
		bay.lens.position=_home[i*3+2]+bay_offset+fascia
	before.floor_snap_length=.23 if site==2 else _snap
	before.velocity=Vector3.ZERO
	if _parked.has(site):
		var pose:Array=_parked[site]
		before.position=pose[0]
		before.rotation.y=pose[1]
		room.camera.rotation.x=pose[2]
	else:
		var spawn:=Vector3(-3.206,.002,1.476) if site==1 else Vector3(-2.735,.002,-1.929)
		var focus:=Vector3(1.178,1.46,-3.712) if site==1 else Vector3(9.771,1.32,.367)
		before.position=spawn+move
		before.rotation.y=atan2(spawn.x-focus.x,spawn.z-focus.z)
		room.camera.rotation.x=-.047
	before.reset_physics_interpolation()
	room.living.activate(room._active and not site)
	room._street.block._eye=Vector3.INF
	portal.update(room)

func floor_data()->Dictionary:
	return current.plan.map if current else _plan
