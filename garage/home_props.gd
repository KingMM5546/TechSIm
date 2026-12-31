## Movable belongings. Persist only bounded, settled rigid transforms.
## Layer 1 structural, 8 loose, 16 walkers only. A dropped book can't strand a player.
extends Node3D
const Home=preload("home.gd")
const Decor=preload("decor.gd")
const Contacts=preload("contacts.gd")
const Fit=preload("shopfit.gd")
const Pieces=preload("pieces.gd")
const Reach:=2.39
const LAYER:=8
const ORIGIN:=Vector3(4.571,.952,2.467)
var things:={}
var held:=""
var room
var fit
var home:Dictionary
var dropping:={}
var moving:=true
var legal:=true
var hand_depth:=.53
var grip_yaw:=0.
var grip_start:=Transform3D.IDENTITY
var _before:={}
var _day:=0
var _tier:=-1
var _check_supports:=false
var sleeve_art:MeshInstance3D
var genre:=""
var brew:MeshInstance3D
var steam:MeshInstance3D
var turntable:MeshInstance3D
var turning:=false
var hidden:={}
var menu:=false
var contact:MultiMesh
var needs_contact:=true

signal committed(cue:String,notice:String)


func setup(garage,workroom):
	name="Belongings"
	room=garage
	fit=workroom
	home=Home.fresh()
	var tray:=room._morning._cup as MeshInstance3D
	tray.hide()
	var mug:=_make("mug","Mug",ORIGIN,PI*.797,.38)
	brew=Pieces.attach(mug,"Brew",Vector3(0,.076,0))
	preload("res://garage/first_pour.gd").fit(brew)
	steam=room._ambience.motes(true,19,true)
	mug.add_child(steam)
	turntable=_make("vinyl","Vinyl",Vector3(1.606,2.088,4.216),PI,.19)
	_make("can","Can",Vector3(-2.971,1.019,3.847),PI+.717,.83)
	_make("saucer","Saucer",Vector3(4.107,1.17,3.898),PI+.223,.29)
	_make("cup","Cup",Vector3(3.842,1.17,3.865),PI+.347,.22)
	for i in 3:
		var tin:=_make("tin"+str(i),"Beans"+str(i),Vector3(4.153-.228*i,1.17,4.205),PI+i*.123,.42)
		fit._caption(tin,Vector3(0,.121,.076),["HOUSE","DARK","DECAF"][i],"322619",.015,true)
	_make("compact","Compact",Vector3(4.671,.651,4.089),PI+.106,3.61)
	_make("pocket","Pocket",Vector3(3.314,.654,4.018),PI-.121,.85)
	_make("circuit","Circuit",Vector3(4.287,.19,3.945),PI+.048,.64)
	_make("fan","CabinetFan",Vector3(3.157,.195,4.062),PI-.096,1.94)
	var sleeve:=_make("album","Album",Vector3(1.001,1.947,4.197),PI-.061,.27)
	sleeve_art=fit.picture(sleeve,Vector3(0,.207,.064),Vector2.ONE*.347)
	_make("tape","TapeCase",Vector3(.554,1.947,4.213),PI+.036,1.11)
	_make("guide","Guide",Vector3(-.338,1.022,3.846),PI-.097,.41)
	_make("parcel","Parcel",Vector3(2.897,.656,4.071),PI-.068,1.08)
	# Compact collision stand-ins on solid furniture. Segregate props from the
	# walking body and prefer authored shapes over invisible broad occluders.
	fit._case(self,Vector3(4.571,.938,2.467),Vector3(.27,.026,.277))
	fit._case(self,Vector3(-.31,1.159,-3.971),Vector3(.347,.479,.301))
	fit._case(self,Vector3(.859,1.047,-4.167),Vector3(2.23,.279,.513))
	fit._case(self,Vector3(1.316,1.243,-3.988),Vector3(.45,.632,.398))
	fit._case(self,Vector3(3.027,.994,-3.887),Vector3(.581,.327,.457))
	fit._case(self,Vector3(-4.838,1.211,.04),Vector3(.417,.337,.63))
	fit._case(self,Vector3(-4.935,1.226,1.535),Vector3(.477,.376,.507))
	fit._case(self,Vector3(-4.909,1.135,-.383),Vector3(.398,.151,.311))
	fit._case(self,Vector3(-1.64,1.92,4.221),Vector3(3.011,1.664,.352))
	fit._case(self,Vector3(-1.593,1.305,3.991),Vector3(.686,.553,.251))
	fit._case(self,Vector3(-2.681,1.134,4.204),Vector3(.549,.232,.309))
	fit._case(self,Vector3(-.684,1.199,4.221),Vector3(.682,.366,.251))
	_patch_setup()
	refresh_coffee()


func _patch_setup():
	# One draw submission for all sixteen soft support shadows. Local probes
	# are only needed after a placement or when hiding a prop for a hand pose.
	var batch:=MultiMeshInstance3D.new()
	add_child(batch)
	batch.name="Settled shadows"
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var patch:=Contacts.new()
	patch.contact(0.,0.,0.,1.,1.,.684,1.416)
	patch.seal()
	contact=MultiMesh.new()
	contact.transform_format=MultiMesh.TRANSFORM_3D
	contact.mesh=patch.mesh
	contact.instance_count=things.size()
	batch.multimesh=contact
	patch.free()


func _ground():
	if not contact: return
	needs_contact=false
	var space:=get_world_3d().direct_space_state
	var count:=0
	for id in things:
		if held==id or hidden.has(id) or dropping.has(id): continue
		var item:Dictionary=things[id]
		var node:RigidBody3D=item.body
		if not node.visible: continue
		var span:Vector3=item.size
		var origin:=node.global_position
		var bottom:Vector3=origin-Vector3.UP*(.093+span.length()*.61)
		var probe:=PhysicsRayQueryParameters3D.create(origin,bottom,9,[node.get_rid()])
		var support:=space.intersect_ray(probe)
		if support.is_empty() or support.normal.y<.86: continue
		var p:Vector3=support.position
		p.y+=.0015
		if p.y<.003:
			if absf(p.x+3.219)<.971 and absf(p.z)<1.824 or absf(p.x-3.021)<1.069 and absf(p.z-1.137)<1.711:
				p.y=.012
			if fit.tier==3 and absf(absf(p.z)-3.014)<.361 and absf(p.x-.132)<1.73: p.y=.02
		var yaw:=node.rotation.y
		var size:=Vector3(span.x*1.44,1.,span.z*1.41)
		if absf(node.basis.y.y)<.839:
			var bounds:AABB=node.transform*item.aabb
			size=Vector3(bounds.size.x*1.364,1.,bounds.size.z*1.367)
			yaw=0.
		contact.set_instance_transform(count,Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),p))
		count+=1
	contact.visible_instance_count=count


func _make(id:String,piece:String,at:Vector3,yaw:float,kg:float) -> MeshInstance3D:
	var body:=RigidBody3D.new()
	add_child(body)
	body.name="Carry_"+id
	body.mass=kg
	body.freeze=true
	body.freeze_mode=RigidBody3D.FREEZE_MODE_STATIC
	body.collision_layer=LAYER
	body.collision_mask=1|LAYER
	body.gravity_scale=1.
	body.angular_damp=2.7
	body.linear_damp=.36
	body.continuous_cd=true
	body.physics_material_override=PhysicsMaterial.new()
	body.physics_material_override.friction=.74
	body.physics_material_override.bounce=.131
	var item:=Pieces.attach(body,piece,Vector3.ZERO,Pieces.PORCH if id=="mug" else Fit.KIT)
	var box:=item.get_aabb()
	if id=="mug" or id=="cup":
		var diameter:=.107 if id=="mug" else .135
		box.position.x=-diameter*.5
		box.size.x=diameter
	if id=="can":
		box.position=Vector3(-.121,0.,-.121)
		box.size=Vector3(.242,.319,.242)
	var center:=box.get_center()
	var size:=box.size.max(Vector3(.025,.021,.025))
	var hit:=CollisionShape3D.new()
	if id in ["mug","cup","saucer","can","tin0","tin1","tin2","vinyl"]:
		hit.shape=CylinderShape3D.new()
		hit.shape.radius=maxf(size.x,size.z)*.5
		hit.shape.height=size.y
	else:
		hit.shape=BoxShape3D.new()
		hit.shape.size=size
	body.add_child(hit)
	item.position=-center
	body.set_meta("prop",id)
	body.transform=Transform3D(Basis(Vector3.UP,yaw),at).translated_local(center)
	things[id]={"body":body,"model":item,"collider":hit,"spawn":body.transform,
		"center":center,"size":size,"aabb":AABB(-size*.5,size)}
	return item


func refresh_coffee(amount:=-1):
	var servings:int=home.coffee if amount<0 else amount
	brew.visible=servings>0
	brew.position.y=.037+.018*servings
	steam.visible=servings>0 and moving and not menu


func intro(enable:bool):
	var mug:RigidBody3D=things.mug.body
	if enable:
		cancel()
		dropping.erase("mug")
		freeze("mug",things.mug.spawn)
		mug.hide()
		mug.collision_layer=0
	else:
		room._morning._cup.hide()
		mug.show()
		mug.collision_layer=LAYER
		freeze("mug",home.places.get("mug",things.mug.spawn))
		refresh_coffee()


func sync(data:Dictionary):
	if not data.has("home"): return
	var state:Dictionary=data.home
	var new_run:=not is_same(home,state)
	var music:=str(data.get("sleeve","lofi"))
	if music not in ["lofi","hiphop","country"]: music="lofi"
	if genre!=music:
		fit.picture_load(sleeve_art,music)
		genre=music
	var day:int=data.get("day",1)
	if held and (new_run or day!=_day): cancel()
	if new_run or day!=_day or fit.tier!=_tier:
		_tier=fit.tier
		_check_supports=true
		needs_contact=true
	home=state
	_day=day
	if new_run:
		needs_contact=true
		dropping.clear()
		_before.clear()
	for id in things:
		if id==held or id in dropping or id in hidden: continue
		var pose:Transform3D=home.places.get(id,things[id].spawn)
		if new_run or _before.get(id)!=pose:
			freeze(id,pose)
			_before[id]=pose
	refresh_coffee()


func freeze(id:String,pose:Transform3D):
	needs_contact=true
	var node:RigidBody3D=things[id].body
	node.freeze=true
	node.linear_velocity=Vector3.ZERO
	node.angular_velocity=Vector3.ZERO
	node.transform=pose
	node.sleeping=true


func reset():
	cancel()
	for id in things:
		var item:Dictionary=things[id]
		item.body.show()
		item.body.collision_layer=LAYER
		freeze(id,item.spawn)
		_before[id]=item.spawn
	home.places.clear()
	dropping.clear()
	hidden.clear()
	refresh_coffee()


func passage(key:String) -> String:
	# Inspect the complete sweep, including overlapping doors on their tracks.
	# A player can put something on an open drawer without letting it float
	# after the drawer is shut.
	var bounds:AABB
	if key.begins_with("case_"):
		bounds=AABB(Vector3(2.592,.173,3.53),Vector3(2.436,.925,.127))
	elif key.begins_with("record_"):
		var x:=1.269 if key=="record_l" else .797
		bounds=AABB(Vector3(x,.553,3.279),Vector3(.45,.366,.416))
	else: return ""
	for id in things:
		var obj:Dictionary=things[id]
		var box:AABB=obj.body.transform*obj.aabb
		if box.intersects(bounds): return "Move the "+str(Home.THINGS[id]).to_lower()+" out of the way first."
	return ""


func is_stacked(id:String) -> bool:
	var own:Dictionary=things[id]
	var box:AABB=own.body.transform*own.aabb
	for key in things:
		if key==id or key in hidden or key in dropping: continue
		var item:Dictionary=things[key]
		var other:AABB=item.body.transform*item.aabb
		if absf(other.position.y-box.end.y)<.006 and other.intersects(box.grow(.007)): return true
	return false


func vacant(id:String,pose:Transform3D) -> String:
	if is_stacked(id): return "Move the item on top first."
	if not _clear(id,pose): return "Clear the spot before putting this back."
	return ""


func brew_guard() -> String:
	var pos:=Transform3D(Basis(Vector3.UP,PI-.124),Fit.CUP_AT)
	return vacant("mug",pos.translated_local(things.mug.center))


func restore(id:String) -> String:
	if id not in things or held: return "Put down the item first."
	var item:Dictionary=things[id]
	var reason:=vacant(id,item.spawn)
	if reason: return reason
	freeze(id,item.spawn)
	_before[id]=item.spawn
	home.places.erase(id)
	dropping.erase(id)
	return ""


func accessible(id:String) -> bool:
	var pos:Vector3=things[id].body.position
	if pos.z<3.647 or pos.y>1.138 or pos.x<2.505 or pos.x>5.121: return true
	var bay:="case_l" if pos.x>3.81 else "case_r"
	return Home.enabled(home,bay) and fit.panels[bay].u>.87


func hit(eye:Vector3,direction:Vector3) -> Dictionary:
	# Analytic proximity tests match the colliders even at low render rates.
	var result:={"id":"","distance":INF}
	for id in things:
		var record:Dictionary=things[id]
		var body:=record.body as RigidBody3D
		if not body.visible or id==held or id in hidden or not accessible(id): continue
		if eye.distance_squared_to(body.position)>7.3: continue
		var inv:=body.transform.affine_inverse()
		var box:AABB=record.aabb
		var pad:=.028 if id not in ["compact","can","circuit","fan"] else .014
		var pt:Variant=box.grow(pad).intersects_ray(inv*eye,inv.basis*direction)
		if pt==null: continue
		var d:=eye.distance_to(body.transform*Vector3(pt))
		if d<Reach and d<result.distance:
			result.id=id
			result.distance=d
	return result


func take(id:String) -> String:
	if held: return "Put the other item down first."
	if id not in things or id in hidden or not accessible(id): return "Open the display door first."
	if room._last.get("carried",0): return "Leave the customer's device on the shelf first."
	if room._morning.active: return "Stand up first."
	if is_stacked(id): return "Move the item on top first."
	var item:Dictionary=things[id]
	var node:RigidBody3D=item.body
	if node.position.distance_to(room.camera.global_position)>2.7: return "Step a little closer."
	if not node.visible: return "Already in use."
	dropping.erase(id)
	held=id
	grip_start=node.transform
	grip_yaw=wrapf(node.rotation.y-room.body.rotation.y,-PI,PI)
	hand_depth=clampf(item.size.length()*.91+.28,.421,1.006)
	freeze(id,grip_start)
	node.collision_layer=0
	_update_hold()
	return ""


func twist(direction:int):
	grip_yaw=wrapf(grip_yaw+.18*signi(direction),-PI,PI)
	_update_hold()


func _in_cup_spot(id:String,pose:Transform3D) -> bool:
	# The opening animation sets down a fresh mug on this coaster every day.
	if id=="mug": return false
	var space:AABB=things.mug.spawn*things.mug.aabb
	var box:AABB=pose*things[id].aabb
	return space.intersects(box)


func _clear(id:String,pose:Transform3D) -> bool:
	if not Home.legal_pose(pose) or _in_cup_spot(id,pose): return false
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=things[id].collider.shape
	query.transform=pose
	query.margin=.001
	query.collision_mask=LAYER|1
	query.exclude=[things[id].body.get_rid()]
	var space:=get_world_3d().direct_space_state
	return space.intersect_shape(query,1).is_empty()


func _update_hold():
	if not held: return
	var item:Dictionary=things[held]
	var body:RigidBody3D=item.body
	var basis:=Basis(Vector3.UP,room.body.rotation.y+grip_yaw)
	var camera:Camera3D=room.camera
	var aim:Vector3=camera.global_transform.basis*Vector3(.124,-.086,-1.)
	# Move forward until the first support, keeping the hand on this side.
	# Use the player's selected direction even when looking all the way down.
	var depth:=hand_depth
	if camera.rotation.x<-.294:
		depth=lerpf(depth,minf(2.13,1.575/maxf(.13,-aim.y)),smoothstep(.294,1.054,-camera.rotation.x))
	var pos:=camera.global_position+aim*depth
	var destination:=Transform3D(basis,pos)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=item.collider.shape
	query.transform=Transform3D(basis,camera.global_position)
	query.motion=pos-camera.global_position
	query.margin=.006
	query.collision_mask=LAYER|1
	query.exclude=[item.body.get_rid()]
	var travel:PackedFloat32Array=get_world_3d().direct_space_state.cast_motion(query)
	if travel.size()==2 and travel[0]<1.:
		depth*=maxf(.09,travel[0]-.013)
		destination.origin=camera.global_position+aim*depth
	legal=depth>item.size.length()*.361+.062 and _clear(held,destination)
	body.transform=destination if legal else Transform3D(basis,camera.global_position+aim*hand_depth)
	body.visible=legal


func cancel():
	if not held: return
	var id:=held
	var node:RigidBody3D=things[id].body
	held=""
	node.visible=true
	node.collision_layer=LAYER
	freeze(id,grip_start)
	if not _before.get(id,grip_start).is_equal_approx(grip_start): _fall(id)


func _fall(id:String):
	var body:RigidBody3D=things[id].body
	body.freeze=false
	body.sleeping=false
	body.linear_velocity=Vector3.DOWN*.098
	dropping[id]=0.


func release() -> String:
	if not held: return ""
	_update_hold()
	if not legal:
		cancel()
		return "Too little space. Returned to its last spot."
	var id:=held
	var body:RigidBody3D=things[id].body
	held=""
	body.collision_layer=LAYER
	_fall(id)
	return ""


func can_move(from:Dictionary,next:Dictionary) -> String:
	for id in next:
		if from[id]==next[id]: continue
		for slot in [from[id],next[id]]:
			var at:Vector2=Decor.PADS[slot]
			var size:Vector3=Decor.SIZE[id]
			var footprint:=AABB(Vector3(at.x-size.x*.5,0.,at.y-size.z*.5),size+Vector3.UP*.064)
			for loose in things:
				var piece:Dictionary=things[loose]
				var bounds:AABB=piece.body.transform*piece.aabb
				if bounds.intersects(footprint):
					return "Move the "+str(Home.THINGS[loose]).to_lower()+" clear first."
	return ""


func _resting_pose(id:String,obj:RigidBody3D) -> Transform3D:
	# The solver may sleep within its penetration allowance. Resolve the last
	# millimetres along gravity before freezing the object on a support.
	var pose:=obj.transform.orthonormalized()
	var axis:=pose.basis.y
	if axis.y>.9975:
		pose.basis=Basis(Quaternion(axis,Vector3.UP))*pose.basis
	var probe:=PhysicsShapeQueryParameters3D.new()
	probe.shape=things[id].collider.shape
	probe.transform=pose.translated(Vector3.UP*.047)
	probe.motion=Vector3.DOWN*.091
	probe.margin=.0001
	probe.collision_mask=LAYER|1
	probe.exclude=[obj.get_rid()]
	var space:=get_world_3d().direct_space_state
	var travel:=space.cast_motion(probe)
	if travel.size()==2 and travel[0]<1.:
		pose.origin=probe.transform.origin+probe.motion*travel[0]
	return pose


func _recheck():
	# A repair may retire a prop supporting another. A new morning can move
	# the mug out from below a stack. Re-test the saved pieces against the
	# current room only on load or after one of these changes.
	if room._morning.active or hidden or held: return
	_check_supports=false
	var space:=get_world_3d().direct_space_state
	for id in home.places:
		if id in dropping: continue
		var item:Dictionary=things[id]
		var body:RigidBody3D=item.body
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=item.collider.shape
		query.transform=body.transform.translated(Vector3.DOWN*.012)
		query.collision_mask=1|LAYER
		query.exclude=[body.get_rid()]
		var supported:=false
		for hit in space.intersect_shape(query,8):
			if hit.collider.get_meta("prop","") not in dropping:
				supported=true
				break
		if supported: continue
		_fall(id)
		_check_supports=true
		needs_contact=true


func _physics_process(delta:float):
	if not room or not room.is_inside_tree(): return
	if _check_supports: _recheck()
	if needs_contact: _ground()
	if held: _update_hold()
	if turning and not home.places.has("vinyl") and held!="vinyl" and not dropping.has("vinyl"):
		turntable.rotate_y(delta*2.87)
	for id in dropping.keys():
		var obj:RigidBody3D=things[id].body
		dropping[id]+=delta
		var t:float=dropping[id]
		if t<.15: continue
		if not Home.legal_pose(obj.transform) or t>4.5:
			freeze(id,_before.get(id,things[id].spawn))
			dropping.erase(id)
			committed.emit("laydown","Back within reach.")
			continue
		# Small cylinders can rock at their tiny contact patch. Compare rim
		# speed in m/s so even a small mug settles reliably across frame rates.
		var reach:float=things[id].size.length()*.5
		var at_rest:=obj.linear_velocity.length_squared()<.0025 and obj.angular_velocity.length()*reach<.046
		if not obj.sleeping and (not at_rest or t<.47): continue
		var pose:=_resting_pose(id,obj)
		if not Home.legal_pose(pose): continue
		if _in_cup_spot(id,pose):
			freeze(id,_before.get(id,things[id].spawn))
			dropping.erase(id)
			committed.emit("laydown","Keep the coaster clear for tomorrow’s coffee.")
			continue
		var message:=""
		if id=="mug" and home.coffee>0 and pose.basis.y.dot(Vector3.UP)<.688:
			home.coffee=0
			refresh_coffee()
			message="Spilled your coffee. Brew a fresh one at the machine."
		freeze(id,pose)
		home.places[id]=pose
		_before[id]=pose
		dropping.erase(id)
		committed.emit("laydown",message)

