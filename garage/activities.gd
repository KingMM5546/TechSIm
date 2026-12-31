## Short, cancellable hand motions. The home state changes once at the start.
## A menu, scene change or reduced motion converges on the same final pose.
extends Node3D
const Pieces=preload("pieces.gd")
const Fit=preload("shopfit.gd")
const LENGTH:={"water":1.94,"sip":1.73,"brew":2.43,"pet":2.28,"treat":2.36}
var room
var fit
var props
var action:=""
var elapsed:=0.
var item:=""
var plant:=""
var finish:=Transform3D.IDENTITY
var grip:MeshInstance3D
var palm:MeshInstance3D
var biscuit:MeshInstance3D
var sleeve:MeshInstance3D
var wand:MeshInstance3D
var pole:MeshInstance3D
var nozzle:MeshInstance3D
var extend:=false
var drop_mesh:MultiMesh
var water:=MultiMeshInstance3D.new()
var stream:=MeshInstance3D.new()
var moving:=true
var _fired:=false

signal beat(key:String)


func setup(garage,things):
	name="Break time"
	room=garage
	fit=room.fit
	props=things
	grip=Pieces.attach(self,"Hand")
	palm=Pieces.attach(self,"PetHand",Vector3.ZERO,Fit.KIT)
	sleeve=Pieces.attach(self,"Sleeve")
	wand=Pieces.attach(self,"Sprayer",Vector3.ZERO,Fit.KIT)
	pole=Pieces.attach(self,"Extension",Vector3.ZERO,Fit.KIT)
	nozzle=Pieces.attach(self,"Sprinkler",Vector3.ZERO,Fit.KIT)
	_setup_pour()
	var shop:=preload("res://locations/keepsakes.gd").new()
	biscuit=shop.install(self,"Bean's biscuit",shop._bone.bind(shop.CRUST[1]))
	_hide()


func _setup_pour():
	var bead:=SphereMesh.new()
	bead.radius=.0065
	bead.height=.023
	bead.radial_segments=7
	bead.rings=3
	var chrome:=StandardMaterial3D.new()
	chrome.albedo_color=Color("a5dcf1")
	chrome.metallic=.38
	chrome.roughness=.105
	chrome.emission_enabled=true
	chrome.emission=Color("347b88")
	bead.material=chrome
	drop_mesh=MultiMesh.new()
	drop_mesh.transform_format=MultiMesh.TRANSFORM_3D
	drop_mesh.mesh=bead
	drop_mesh.instance_count=52
	water.multimesh=drop_mesh
	add_child(water)
	var pour:=CylinderMesh.new()
	pour.top_radius=.0074
	pour.bottom_radius=.0048
	pour.height=1.
	pour.radial_segments=11
	var amber:=StandardMaterial3D.new()
	amber.albedo_color=Color("763916")
	amber.roughness=.121
	pour.material=amber
	stream.mesh=pour
	add_child(stream)


func _hide():
	for prop in [water,grip,palm,sleeve,stream,wand,pole,nozzle,biscuit]: prop.visible=false


func _withdraw(id:String):
	item=id
	props.hidden[id]=true
	var piece:Dictionary=props.things[id]
	var body:RigidBody3D=piece.body
	props.dropping.erase(id)
	finish=props.home.places.get(id,piece.spawn)
	if action=="brew":
		finish=Transform3D(Basis(Vector3.UP,PI-.124),Fit.CUP_AT).translated_local(piece.center)
		props.home.places.mug=finish
	props.freeze(id,finish)
	body.collision_layer=0
	body.show()


func start(key:String,id:=""):
	if action: stop()
	action=key
	plant=id
	elapsed=0.
	_fired=false
	match key:
		"water":
			var target:Vector3=fit.flowers[plant].global_position
			var distance:float=room.camera.global_position.distance_to(target)
			extend=target.y>1.675 or distance>1.976 or props.is_stacked("can")
			if not extend: _withdraw("can")
		"sip","brew": _withdraw("mug")
	if not moving:
		stop()
		return
	_advance(0.)


func stop():
	if not action: return
	if item:
		var body:=props.things[item].body as RigidBody3D
		props.freeze(item,finish)
		body.collision_layer=props.LAYER
		body.show()
		props.hidden.erase(item)
		props._before[item]=finish
	if plant: fit.flowers[plant].scale=Vector3.ONE
	props.brew.rotation.x=0.
	preload("res://garage/first_pour.gd").move(props.brew,0.,0.)
	props.refresh_coffee()
	_hide()
	action=""
	plant=""
	item=""


func _process(delta:float):
	if action and moving and room._active: _advance(delta)


func _advance(dt:float):
	elapsed+=dt
	if elapsed>=LENGTH[action]:
		stop()
		return
	match action:
		"pet": _pet(elapsed)
		"treat": _give(elapsed)
		"water": _water(elapsed)
		"sip": _sip(elapsed)
		"brew": _brew(elapsed)


func _arm(wrist:Vector3):
	var elbow:Vector3=room.camera.global_transform*Vector3(.377,-.418,.151)
	var toward:=elbow-wrist
	var cloth:=Basis(Quaternion(Vector3.UP,toward.normalized()))
	cloth.y*=maxf(.737,toward.length()/.646)
	sleeve.global_transform=Transform3D(cloth,wrist)
	sleeve.show()


func _touch(pose:Transform3D):
	grip.global_transform=pose
	grip.show()
	_arm(pose*Vector3(.168,.041,.086))


func _beat(id:String):
	if _fired: return
	_fired=true
	beat.emit(id)


func _pose(pose:Transform3D):
	var piece:Dictionary=props.things[item]
	piece.body.global_transform=pose.translated_local(piece.center)


func _sip(t:float):
	var cam:Transform3D=room.camera.global_transform
	var lift:=smoothstep(.0,.43,t)*(1.-smoothstep(1.26,1.71,t))
	var drink:=smoothstep(.322,.779,t)*(1.-smoothstep(.948,1.411,t))
	var tilt:=.316*smoothstep(.645,.899,t)*(1.-smoothstep(1.03,1.273,t))
	var pos:=Vector3(.15,-.412,-.342).lerp(Vector3(.134,-.178,-.394),lift)
	pos=pos.lerp(Vector3(.012,-.142,-.187),drink)
	var orient:=cam.basis*Basis(Vector3.RIGHT,tilt+.32)
	var mug:=Transform3D(orient,cam*pos)
	_pose(mug)
	_touch(mug)
	props.refresh_coffee(props.home.coffee+1)
	props.brew.position.y-=.018*smoothstep(.721,1.05,t)
	props.brew.rotation.x=-tilt
	preload("res://garage/first_pour.gd").move(props.brew,t,drink)
	props.steam.visible=drink<.5 and props.home.coffee>0
	if t>.66: _beat("sip")


func _brew(t:float):
	# The drip tray is at y=1.303 under the brass spout. A narrow column
	# shrinks with the rising level. The final half second is a single drip.
	_pose(finish.translated_local(-props.things.mug.center))
	var fill:=smoothstep(.291,1.932,t)
	var top:=Fit.CUP_AT.y+.154
	var y:=.013+.078*fill
	props.brew.visible=t>.264
	props.brew.position.y=y
	preload("res://garage/first_pour.gd").move(props.brew,t,1.-smoothstep(1.797,2.386,t))
	props.steam.visible=fill>.411
	var length:=maxf(.015,top-Fit.CUP_AT.y-y)
	var reach:=smoothstep(.12,.274,t)
	var tail:=smoothstep(1.873,2.031,t)
	stream.visible=t>.105 and tail<1.
	stream.position=Vector3(Fit.CUP_AT.x,top-.5*(reach+tail)*length,Fit.CUP_AT.z)
	var width:=1.+.041*sin(t*38.4)
	stream.scale=Vector3(width,maxf(.001,length*(reach-tail)),width)
	if t>.183: _beat("espresso")


func _spray(cam:Transform3D,to:Vector3,soil:Vector3,reach:float) -> Vector3:
	# A telescoping brass wand keeps the hand near the body on high shelves.
	# Only the shaft extends, and the head rotates toward the soil.
	var grip_at:=cam*Vector3(.188,lerpf(-.487,-.217,reach),-.47)
	var rotation:=cam.basis*Basis.from_euler(Vector3(-.263,.41,-.182))
	var hand:=Transform3D(rotation,grip_at)
	_touch(hand.translated_local(Vector3(-.101,.004,-.005)))
	wand.global_transform=hand
	wand.show()
	var stem:=hand*Vector3(0,.197,0)
	var tip:Vector3=stem.lerp(to,lerpf(.135,1.,reach))
	var outward:=tip-stem
	var turn:=Basis(Quaternion(Vector3.UP,outward.normalized()))
	turn.y*=outward.length()
	pole.global_transform=Transform3D(turn,stem)
	pole.show()
	var outlet:=Basis(Quaternion(Vector3.UP,(soil-tip).normalized()))
	nozzle.global_transform=Transform3D(outlet,tip)
	nozzle.show()
	return tip+outlet.y*.11


func _water(t:float):
	var cam:Transform3D=room.camera.global_transform
	var target:Vector3=fit.flowers[plant].global_position
	var right:Vector3=room.body.global_basis.x
	var inward:Vector3=room.body.global_basis.z
	var reach:=smoothstep(.0,.54,t)*(1.-smoothstep(1.419,1.909,t))
	var tilt:=smoothstep(.266,.652,t)*(1.-smoothstep(1.287,1.646,t))
	var high:=target+right*.478+inward*.391+Vector3.UP*.639
	high=high.clamp(Vector3(-5.281,.639,-4.269),Vector3(5.281,3.112,4.236))
	var from:=cam*Vector3(.238,-.612,-.421)
	var at:=from.lerp(high,reach)+Vector3.UP*.106*sin(reach*PI)
	var orient:Basis=room.body.global_basis*Basis(Vector3.BACK,1.417*tilt)
	var can:=Transform3D(orient,at)
	var spout:=can*Vector3(-.334,.331,0.)
	var soil:=target+inward*.127+Vector3.DOWN*.023
	if extend:
		var head:=target+right*.139+inward*.259+Vector3.UP*.527
		spout=_spray(cam,head,soil,reach)
	else:
		_pose(can)
		_touch(can.translated_local(Vector3(.062,.083,-.001)))
	var visible:=0
	for i in drop_mesh.instance_count:
		var cycle:=fposmod(t*3.493+i*.193,1.)
		var start:=t-cycle*.286
		if start<.519 or start>1.283: continue
		var spray:=right*sin(i*2.441)+inward*cos(i*2.441)
		var flow:=spout.lerp(soil,cycle)+spray*(.021+cycle*.035)
		flow.y+=.093*cycle*(1.-cycle)
		var velocity:Vector3=(soil-spout)+Vector3.UP*(.093-.186*cycle)
		drop_mesh.set_instance_transform(visible,Transform3D(Basis(Quaternion(Vector3.UP,velocity.normalized())),flow))
		visible+=1
	drop_mesh.visible_instance_count=visible
	water.visible=visible>0
	var sprout:Node3D=fit.flowers[plant]
	sprout.scale=Vector3.ONE*(.05+.95*smoothstep(.839,1.78,t))
	if t>.465: _beat("watering")


func _pet(t:float):
	var cam:Transform3D=room.camera.global_transform
	var dog:Node3D=room._dog
	# Follow the actual neck and ear as Bean leans into the player's hand.
	var snack=room.lounge._snack
	var pivot:Vector3=snack.PIVOT
	var turn:Quaternion=snack._skeleton.get_bone_pose_rotation(1)
	var crown:=dog.to_global(pivot+turn*(Vector3(.088,.2,.228)-pivot))
	if cam.origin.distance_squared_to(crown)>3.2 or -cam.basis.z.dot((crown-cam.origin).normalized())<.824:
		_hide()
		return
	var stroke:=smoothstep(.018,.569,t)*(1.-smoothstep(1.659,2.223,t))
	var wiggle:=cos(t*12.3)*stroke
	var axis:Basis=room.body.global_basis
	# Offset the wrist laterally so the cuff doesn't hide the fingertips.
	var orientation:=axis*Basis.from_euler(Vector3(-.039,.925,.087*wiggle))
	var top:=crown+axis*Vector3(.022*wiggle,.011,.026*sin(t*12.3))-orientation*Vector3(0,-.017,-.098)
	var rest:=cam*Vector3(.292,-.444,-.274)
	var at:=rest.lerp(top,stroke)+Vector3.UP*.144*sin(PI*stroke)
	palm.global_transform=Transform3D(orientation,at)
	palm.show()
	_arm(at)


func _give(t:float):
	# The treat travels with the palm toward the animated muzzle. Keep
	# the arm outside the view when Bean is behind the player.
	var cam:Transform3D=room.camera.global_transform
	var dog:Node3D=room._dog
	var neck=room.lounge._snack
	var turn:Quaternion=neck._skeleton.get_bone_pose_rotation(1)
	var pivot:Vector3=neck.PIVOT
	var mouth:=dog.to_global(pivot+turn*(Vector3(.076,.069,.306)-pivot))
	if cam.origin.distance_squared_to(mouth)>3.4 or -cam.basis.z.dot((mouth-cam.origin).normalized())<.81:
		_hide()
		return
	var stroke:=smoothstep(.02,1.03,t)*(1.-smoothstep(1.42,2.32,t))
	var axis:Basis=room.body.global_basis
	var orientation:=axis*Basis.from_euler(Vector3(.0,.723,-2.85))
	var end:=mouth-orientation*Vector3(.004,-.039,-.136)
	var wrist:Vector3=(cam*Vector3(.287,-.469,-.283)).lerp(end,stroke)
	wrist.y+=.058*sin(stroke*PI)
	palm.global_transform=Transform3D(orientation,wrist)
	palm.show()
	_arm(wrist)
	biscuit.visible=t<1.33
	if biscuit.visible:
		var blend:=smoothstep(1.082,1.33,t)
		var position_in_hand:=palm.global_transform*Vector3(.005,-.039,-.097)
		biscuit.global_transform=Transform3D(orientation*Basis.from_euler(Vector3(0.,.16,PI)),position_in_hand.lerp(mouth,blend))
