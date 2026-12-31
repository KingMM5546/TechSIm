extends "res://ui/practice_model.gd"
## A second camera can look around the metalwork without ever reparenting
## a repair node. Mesh resources are shared, transforms are local to the lens.
var dimmed:=false
var pan:=Vector2.ZERO
var pan_start:=Vector2.ZERO
var down:=Vector2.ZERO
var right:=false
var moved:=false
var aim:=Vector2.ZERO
var pieces:=0
var landing:=1.
var area:=Vector2(600,413)
var probe_pose:=Transform3D.IDENTITY
var probe_bounds:=AABB()
var fitted:=false
var stand_off:=104.
var pins:=PackedVector3Array()

func setup(game):
	super.setup(game)
	legend.text="Drag to rotate    /    Right-drag to pan    /    Scroll to zoom    /    Double-click to fit"
	label_name.text="INSPECTION   /   SERVICE MODEL"
	# The same photographed lighting arrangement works for the tiny link
	# and for a full board. Normalize both to the camera's working distance.
	camera.far=165.
	beam.directional_shadow_max_distance=128.
	beam.shadow_normal_bias=1.2

func read_model(id:String,source:Node3D,text:String,prompt:String,idx:int,total:int):
	if is_instance_valid(mount):mount.free()
	which=id
	mount=Node3D.new()
	stage.add_child(mount)
	mesh=Node3D.new()
	mount.add_child(mesh)
	var to_local_part:=source.global_transform.affine_inverse()
	var selection:Node3D=g.bench.model.models.get(id,source)
	pins=preload("res://bench/seat_contacts.gd").pins(g.bench.jig.fitted,id)
	fitted=selection!=source and source.is_ancestor_of(selection)
	probe_pose=to_local_part*selection.global_transform if fitted else Transform3D.IDENTITY
	probe_bounds=AABB()
	var box:=AABB()
	pieces=0
	var all=source.find_children("*","MeshInstance3D",true,false)
	if source is MeshInstance3D: all.push_front(source)
	for old in all:
		if not old.mesh or not old.visible:continue
		var parent:Node=old.get_parent()
		var hidden:=false
		while parent and parent!=source:
			if parent is Node3D and not parent.visible:
				hidden=true
				break
			parent=parent.get_parent()
		if hidden:continue
		var part:=MeshInstance3D.new()
		mesh.add_child(part)
		part.mesh=old.mesh
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		part.material_override=old.material_override
		for n in old.get_surface_override_material_count():
			var mat=old.get_surface_override_material(n)
			if mat:part.set_surface_override_material(n,mat)
		part.transform=to_local_part*old.global_transform
		var bounds:AABB=part.transform*old.get_aabb()
		box=bounds if pieces==0 else box.merge(bounds)
		if fitted and (old==selection or selection.is_ancestor_of(old)):
			probe_bounds=probe_bounds.merge(bounds) if probe_bounds.has_surface() else bounds
		pieces+=1
	for old in source.find_children("*","Label3D",true,false):
		if not old.visible:continue
		var legend3:Label3D=old.duplicate(0)
		mesh.add_child(legend3)
		legend3.transform=to_local_part*old.global_transform
	# Centre on the selected seat while keeping the surrounding device in
	# the lens. Probe anchors stay in the selected component's own frame.
	if not probe_bounds.has_surface():probe_bounds=box
	var surrounding:=box
	if fitted and id!="td_main":
		var margin:=maxf(.23,probe_bounds.size[probe_bounds.size.max_axis_index()]*.149)
		box=probe_bounds.grow(margin)
	var factor:=16./maxf(.001,box.size[box.size.max_axis_index()])
	# The close-up can be centred on a tiny slot at a far edge. Keep
	# both clipping planes outside the whole enclosure while turning it.
	var reach:=(surrounding.get_center().distance_to(box.get_center())+surrounding.size.length()*.5)*factor
	stand_off=maxf(104.,reach+4.)
	camera.far=maxf(165.,stand_off+reach+4.)
	camera.position.z=stand_off
	beam.directional_shadow_max_distance=maxf(128.,stand_off+19.)
	mesh.scale=Vector3.ONE*factor
	mesh.position=-box.get_center()*factor
	bounds3=AABB(-box.size*factor*.5,box.size*factor)
	extent=maxf(bounds3.size.x*.78,maxf(bounds3.size.y*1.1,bounds3.size.z*1.11))
	label_name.text="INSPECTION    /    "+Catalog.MODEL[g.bench.kind()].to_upper()
	product.text=text
	status.text=prompt
	tag.text="%02d    OF    %02d"%[idx+1,total]
	_reset()
	landing=1. if g.reduced else .0
	_pose()

func _reset():
	yaw=.226
	pitch=-.32
	# Two PC cards, the port rail and the TV panels stand perpendicular
	# to their sockets. Start broadside to show the component clearly.
	if fitted:
		pitch=-.125
		yaw=.091
	elif (g.bench.kind()=="pc" and which in ["td_aux1","td_aux2","td_aux7"]) or (g.bench.kind()=="tv" and which in ["td_aux1","td_aux2"]):
		pitch=-1.162
		yaw=.587
	roll=0.
	front=0.
	held=false
	right=false
	upside=false
	scale_factor=1.
	pan=Vector2.ZERO
	applied=Vector2(pitch,yaw)
	rest=0.
	if which=="td_edge":
		yaw=0.
		pitch=-.177
		applied=Vector2(pitch,yaw)
		scale_factor=1.91
		pan=Vector2(-208,-105)

func flip():
	upside=not upside
	pan=Vector2.ZERO
	if which=="td_edge":scale_factor=1.

func set_light(low:bool):
	dimmed=low
	camera.environment.ambient_light_energy=.30 if low else .58
	beam.light_energy=1.31 if low else .79
	beam.light_color=Color("ffdcab" if low else "ffeccb")

func _process(delta):
	if not is_instance_valid(mount):return
	landing=minf(1.,landing+delta*4.25)
	var damp:=1. if g.reduced else 1.-exp(-delta*17.)
	applied=applied.lerp(Vector2(pitch,yaw),damp)
	roll=lerpf(roll,PI if upside else 0.,damp)
	var l:=Vector3(-12.+aim.y*8.,54.+aim.x*100.,0.) if dimmed else Vector3(-33,38,0)
	beam.rotation_degrees=beam.rotation_degrees.lerp(l,damp)
	_pose()
	camera.size*=1.+.095*pow(1.-landing,2.)
	camera.position=Vector3(-pan.x*camera.size/area.y,pan.y*camera.size/area.y,stand_off)

func contacts_exposed()->bool:
	return (not fitted and which!="td_edge") or mount.global_basis.y.z>.094

func _gui_input(e):
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			held=e.pressed
			if e.double_click and e.pressed:_reset()
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed:
				down=e.position
				pan_start=pan
				moved=false
			elif right and not moved:flip()
			right=e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var zoom:=clampf(scale_factor*(1.126 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.126),.6,4.8)
			var focus:Vector2=e.position-Vector2(314,287)
			pan=(focus-(focus-pan)*zoom/scale_factor).clamp(-area*.61*zoom,area*.61*zoom)
			scale_factor=zoom
		accept_event()
	elif e is InputEventMouseMotion:
		aim=(e.position/size*2.-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)
		if right:
			moved=moved or e.position.distance_squared_to(down)>13.
			if moved:pan=(pan_start+e.position-down).clamp(-area*.61*scale_factor,area*.61*scale_factor)
		elif held:
			yaw+=e.relative.x*.008
			pitch=clampf(pitch+e.relative.y*.009,-2.95,1.48)
		accept_event()
