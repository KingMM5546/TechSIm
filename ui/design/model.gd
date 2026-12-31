extends RefCounted
## The customer's actual parts are built by lab/tower.gd. A small, isolated
## product stage keeps garage lights and gameplay physics out of the preview.
const Acoustic=preload("res://ui/design/acoustic.gd")
const Tower=preload("res://lab/tower.gd")
const Parts=preload("res://lab/parts.gd")
const VIEW:=Rect2(304.,130.,548.,420.)
const Service=preload("res://ui/design/service.gd")
const YAWS:=[.78,1.04,1.238]
const MOVE_SECONDS:=.412
var rig:=Service.new()
var moving:=-1
var travel:=0.
var _faces:=[]
var _caps:={}
var _anchors:={}
var _projected:=false
const PITCH:=.24
var screen:=SubViewport.new()
var world:=Node3D.new()
var camera:=Camera3D.new()
var tower:=Tower.new()
var microphone:Node3D
var listening:=-1
var casing:StandardMaterial3D
var grain:=ShaderMaterial.new()
var _power:=false
var draft:Dictionary={}
var reduced:=false
var mode:=1
var yaw:=1.04
var pitch:=PITCH
var zoom:=1.
var _yaw_goal:=yaw
var _pitch_goal:=pitch
var _zoom_goal:=zoom
var _slide:=1.
var _bench:=0.
var _air:=0.
var _bounds:=[]
var _display:=true

func attach(parent:Control,quiet:bool):
	reduced=quiet
	grain.shader=preload("res://ui/design/veneers.gdshader")
	_display=DisplayServer.get_name()!="headless"
	screen.size=Vector2i(VIEW.size*1.5)
	screen.own_world_3d=true
	screen.transparent_bg=true
	screen.msaa_3d=Viewport.MSAA_2X
	screen.render_target_update_mode=SubViewport.UPDATE_ONCE
	screen.handle_input_locally=true
	screen.gui_disable_input=true
	parent.add_child(screen)
	screen.add_child(world)
	world.add_child(camera)
	camera.fov=25.
	camera.near=1.
	camera.far=330.
	camera.current=true
	var lighting:=Environment.new()
	lighting.background_mode=Environment.BG_COLOR
	lighting.background_color=Color(0.,0.,0.,0.)
	lighting.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color=Color("c9e1e0")
	lighting.ambient_light_energy=.54
	lighting.ambient_light_sky_contribution=0.
	lighting.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=lighting
	_light(Vector3(50,73,34),"fff0d5",.86,true)
	_light(Vector3(-48,29,44),"ffd5a8",.33)
	_light(Vector3(21,36,-63),"c1fff5",.54)
	_plinth()

func _light(origin:Vector3,tint:String,power:float,shade:=false):
	var light:=DirectionalLight3D.new()
	world.add_child(light)
	light.position=origin
	light.look_at(Vector3.ZERO)
	light.light_color=Color(tint)
	light.light_energy=power
	light.shadow_enabled=shade
	light.light_specular=.54
	if shade:
		light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance=210.
		light.shadow_bias=.075
		light.shadow_normal_bias=.84
		light.shadow_blur=.74

func _ring(radius:float,y:float,h:float,tone:String,metal:float)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius-.10
	mesh.bottom_radius=radius
	mesh.height=h
	mesh.radial_segments=128
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tone)
	mat.metallic=metal
	mat.roughness=.46
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=mat
	item.position=Vector3(0.,y,0.)
	world.add_child(item)
	return item

func _plinth():
	_ring(24.54,-1.41,.91,"102625",.29)
	_ring(24.64,-.97,.24,"d0a165",.38)
	var face:=_ring(24.68,-.405,.81,"3e534a",.12)
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://ui/design/turntable.gdshader")
	face.material_override=surface

func rebuild(design:Dictionary,brand:String):
	if design==draft:return
	if is_instance_valid(tower.body):tower.body.free()
	draft=design.duplicate(true)
	var build:Node3D=tower.assemble(draft,brand)
	world.add_child(build)
	for piece in build.get_node("Enclosure").get_children():
		if piece is MeshInstance3D:piece.material_override=grain
	casing=tower.panel.get_child(0).mesh.surface_get_material(0)
	_bounds.clear()
	_faces.clear()
	for branch in [tower.chip,tower.system_board,tower.memory,build.get_node("Enclosure"),tower.drive,tower.sink]:
		var bounds:=AABB()
		var slot:=_bounds.size()
		for child in branch.find_children("*","MeshInstance3D",true,false):
			if not child is MeshInstance3D:continue
			var pose:Transform3D=branch.global_transform.affine_inverse()*child.global_transform
			var box:AABB=pose*child.get_aabb()
			bounds=box if not bounds.has_volume() else bounds.merge(box)
			_faces.append([slot,child,child.get_aabb(),child.mesh.generate_triangle_mesh()])
		_bounds.append([branch,bounds])
	for node in [tower.panel,tower.harness,tower.intake,tower.mounts]:
		for child in node.get_children():
			if child is MeshInstance3D:
				_faces.append([3,child,child.get_aabb(),child.mesh.generate_triangle_mesh()])
	_apply()

func show(mode_id:int):
	mode=2 if rig.out else clampi(mode_id,0,2)
	home()

func home():
	_yaw_goal=YAWS[mode]
	_pitch_goal=PITCH if mode<2 else .174
	_zoom_goal=1.
	if reduced:snap()

func snap():
	_slide=float(mode>0)
	_bench=float(mode==2)
	moving=-1
	pitch=_pitch_goal
	yaw=_yaw_goal
	zoom=_zoom_goal
	_apply()

func rotate(by:Vector2):
	yaw=wrapf(yaw-by.x*.011,-PI,PI)
	pitch=clampf(pitch+by.y*.008,.025,1.29)
	_yaw_goal=yaw
	_pitch_goal=pitch
	_apply()

func magnify(notches:float):
	_zoom_goal=clampf(_zoom_goal+notches*.125,.75,1.8)
	if reduced:snap()

func seated()->bool:
	return not rig.out and moving<0 and mode!=2 and _bench<.0001

func clear_parts():
	rig.out.clear()
	moving=-1
	show(1)
	_apply()

func transfer(i:int)->bool:
	if _power or mode!=2 or not rig.move(i):return false
	# A second deliberate action settles the previous travel. Commands
	# always own the state, including a change of direction mid-lift.
	if i!=moving:travel=0. if i in rig.out else 1.
	moving=-1 if reduced or travel==float(i in rig.out) else i
	if reduced:snap()
	else:_apply()
	return true

func step(dt:float,running:bool)->bool:
	if not is_instance_valid(tower.body):return false
	var redraw:=false
	var energize:bool=running and seated()
	if energize!=_power:
		_power=energize
		grain.set_shader_parameter("power",float(_power))
		_apply()
		redraw=true
	if not seated():_air=0.
	if not reduced:
		_air=move_toward(_air,7.2 if energize else 0.,dt*16.)
		if _air>0.:
			tower.spin(_air*dt)
			redraw=true
	var opened:=float(mode>0)
	var work:=float(mode==2)
	if moving>=0 or _slide!=opened or _bench!=work or _pitch_goal!=pitch or _yaw_goal!=yaw or _zoom_goal!=zoom:
		# A queued lift waits for the lid. On return the lid stays clear
		# until the last component has settled into its actual socket.
		_slide=move_toward(_slide,1. if moving>=0 else opened,dt*5.6)
		if moving>=0 and _slide>.999:
			var target:=float(moving in rig.out)
			travel=move_toward(travel,target,dt/MOVE_SECONDS)
			if travel==target:moving=-1
		if work>0. or moving<0:_bench=move_toward(_bench,work,dt*4.2)
		pitch=move_toward(pitch,_pitch_goal,dt*3.3)
		yaw=rotate_toward(yaw,_yaw_goal,dt*5.1)
		if absf(angle_difference(yaw,_yaw_goal))<.0001:yaw=_yaw_goal
		zoom=move_toward(zoom,_zoom_goal,dt*1.97)
		_apply()
		return true
	if redraw:screen.render_target_update_mode=SubViewport.UPDATE_ONCE
	return redraw

func well(slot:int)->Rect2:
	return Rect2(316.,149.+[0,1,2,4,5].find(slot)*77.,101.,70.)

func _tray(slot:int,box:AABB)->Transform3D:
	var pt:=well(slot).get_center()+Vector2(12.,0.)
	var depth:=36.
	var center:=camera.project_position((pt-VIEW.position)*Vector2(screen.size)/VIEW.size,depth)
	var world_per_pixel:=2.*depth*tan(deg_to_rad(camera.fov*.5))/VIEW.size.y
	var angle:=-1.116
	if slot==Service.CPU:angle=-1.411
	if slot==Service.RAM:angle=-.727
	var pose:=Basis(Vector3.BACK,-.08)*Basis(Vector3.RIGHT,.218)*Basis(Vector3.UP,angle)
	var side:=(Transform3D(pose,Vector3.ZERO)*box).size
	var factor:=world_per_pixel*minf(56./side.x,53./side.y)
	var rotation:=camera.global_basis*pose.scaled(Vector3.ONE*factor)
	return Transform3D(rotation,center-rotation*box.get_center())

func _place(i:int):
	var node:Node3D=_bounds[i][0]
	var box:AABB=_bounds[i][1]
	var t:=travel if moving==i else float(i in rig.out)
	if t==0.:
		node.transform=Transform3D.IDENTITY
		return
	# Give the rear sockets clearance before anything passes the upright.
	# First travel along the actual service axis at full scale. Only once
	# clear of the opening does the part move into its fixed display well.
	var forward:=maxf(0.,-15.323-box.position.z)
	var offset:=Vector3.BACK*forward*smoothstep(0.,.147,t)
	var start:=.147 if forward>0. else 0.
	offset.x=(11.39-box.position.x)*smoothstep(start,.553,t)
	node.transform=Transform3D(Basis.IDENTITY,offset)
	if t<=.553:return
	var target:=_tray(i,box)
	var u:=smoothstep(.553,1.,t)
	var pivot:=box.get_center()
	var at:Vector3=(pivot+offset).lerp(target*pivot,u)
	var pose:=node.transform.interpolate_with(target,u)
	pose.origin=at-pose.basis*pivot
	node.transform=pose

func _apply():
	if not is_instance_valid(tower.body):return
	_projected=false
	_anchors.clear()
	_caps.clear()
	var tray:=smoothstep(0.,1.,_bench)
	var slide:=smoothstep(0.,1.,_slide)
	tower.panel.visible=_power or slide<.999
	tower.panel.position=Vector3.ZERO if _power else Vector3(8.,2.,10.)*slide
	if tower.panel.visible:
		casing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if slide>.002 else BaseMaterial3D.TRANSPARENCY_DISABLED
		casing.albedo_color=Color(1.,1.,1.,1.-slide*(.85 if _power else 1.))
	var ray:=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var at:=Vector3(0.,14.7,0.)-Vector3(cos(yaw),0.,-sin(yaw))*(7.*tray/zoom)
	var scope:=126.+tray*5.+sin(pitch*2.)*3.2
	camera.position=at+ray*scope/zoom
	camera.look_at(at)
	for i in Service.BAYS:_place(i)
	tower.harness.visible=Service.PSU not in rig.out and moving!=Service.PSU
	_place_mic()
	screen.render_target_update_mode=SubViewport.UPDATE_ONCE

func listen(distance:int)->bool:
	if distance==listening:return false
	listening=distance
	if not microphone and listening>=0:
		microphone=Acoustic.mount(tower)
		world.add_child(microphone)
	if microphone:microphone.visible=listening>=0
	_place_mic()
	screen.render_target_update_mode=SubViewport.UPDATE_ONCE
	return true

func _place_mic():
	if not microphone or listening<0:return
	var cursor:=Acoustic.at(listening)*Vector2(screen.size)/VIEW.size
	microphone.position=camera.project_position(cursor,84.)
	microphone.basis=camera.global_basis*Basis(Vector3.UP,.38)*Basis(Vector3.RIGHT,.22)

func texture()->Texture2D:
	return screen.get_texture() if _display else null

func project(point:Vector3)->Vector2:
	return VIEW.position+camera.unproject_position(point)*VIEW.size/Vector2(screen.size)

func _project_part(slot:int,p:Vector3)->Vector2:
	var branch:Node3D=_bounds[slot][0]
	return project(branch.transform*p)

func watts()->Vector2:
	var length:=14.9 if Parts.SUPPLIES[draft.parts[4]].psu=="ATX" else 11.4
	return _project_part(4,Vector3(8.16,6.25,-16.68+length*.5+.81))

func anchor(slot:int,folded:=false)->Vector2:
	if _bounds.size()!=6 or slot not in range(6):return Vector2.ZERO
	if not folded and slot in _anchors:return _anchors[slot]
	var box:AABB=_bounds[slot][1]
	var pos:=box.get_center()
	var choices:=[]
	match slot:
		0:pos=Vector3(-7.05,22.68,-6.48)
		1:
			pos=Vector3(-8.71,30.78,-13.85)
			choices=[Vector3(-8.65,30.74,-1.66),Vector3(-8.65,16.18,-9.79),Vector3(-8.65,15.76,-13.74)]
		2:
			pos=Vector3(-4.35,23.28,1.17 if Parts.MEMORY[draft.parts[2]].gb>8 else .08)
			choices=[pos+Vector3.UP*4.8,pos+Vector3.DOWN*5.08]
		3:
			pos=Vector3(6.81,28.92,18.)
			choices=[Vector3(10.43,33.25,12.7),Vector3(-4.3,33.93,-15.),Vector3(10.21,2.09,5.47)]
		4:
			# Stay on the upper casing lip, above the cream wattage plate.
			pos=Vector3(7.94,9.36,box.get_center().z+.81)
			choices=[pos+Vector3.BACK*2.36,pos-Vector3.BACK*2.36]
		5:pos=Vector3(box.end.x,22.68,-6.48)
	if folded:return project(pos)
	var point:=_project_part(slot,pos)
	if slot in rig.out:point=_project_part(slot,box.get_center())
	elif choices and hit(point)!=slot:
		for other in choices:
			var sample:=_project_part(slot,other)
			if hit(sample)==slot:
				point=sample
				break
	_anchors[slot]=point
	return point

func hit(point:Vector2)->int:
	if not VIEW.has_point(point) or _bounds.size()!=6:return -1
	var local:Vector2=(point-VIEW.position)*Vector2(screen.size)/VIEW.size
	var origin:=camera.project_ray_origin(local)
	var ray:=camera.project_ray_normal(local)
	var target:=-1
	var dist:=INF
	# Resolve the nearest visible surface. The spaces around the cooler
	# and between the DIMMs must not swallow the board behind them.
	for surface in _faces:
		var i:int=surface[0]
		var piece:MeshInstance3D=surface[1]
		if not piece.is_visible_in_tree():continue
		var inverse:=piece.global_transform.affine_inverse()
		var at:=inverse*origin
		var direction:=inverse.basis*ray
		var box:AABB=surface[2]
		if box.intersects_ray(at,direction)==null:continue
		var tri:TriangleMesh=surface[3]
		var point3:=tri.intersect_ray(at,direction)
		if not point3:continue
		var depth:=origin.distance_to(piece.global_transform*point3.position)
		if depth>=dist:continue
		dist=depth
		target=i
	if mode==0:return 3 if target>=0 else -1
	if target==Service.CPU and not rig.exposed(target):return -1
	return target

func probe_hidden(slot:int)->bool:
	if slot<0:return false
	return slot==Service.CPU and (_power or moving==Service.COOLER or not rig.exposed(slot)) or hit(anchor(slot))!=slot

func sites()->Dictionary:
	# Mark only exposed parts. Captured parts have a separate full-size
	# well control on the service strip, without a second copy in the case.
	if mode!=2 or _bench<.997 or _slide<.999 or _bounds.size()!=6 or not camera.is_inside_tree():return {}
	if _projected:return _caps
	_projected=true
	var offsets:=[Vector2(42.,-26.),Vector2(-43.,-25.),Vector2(-47.,18.),Vector2(39.,-29.),Vector2(24.,-42.),Vector2(43.,23.)]
	var safe:=Rect2(438.,164.,386.,351.)
	for i in [4,5,0,2,1,3]:
		if i in rig.out or not rig.exposed(i) or i==moving:continue
		var point:=anchor(i)
		if not safe.grow(19.).has_point(point) or hit(point)!=i:continue
		var normal:=watts().direction_to(point) if i==4 else Vector2.ZERO
		var dir:Vector2=offsets[i] if i!=4 else normal.rotated(-.63)*46.
		for step_id in 20:
			var d:Vector2=dir.rotated((1. if step_id%2 else -1.)*.47*ceili(step_id*.5))
			var cap:Vector2=(point+d*(1. if step_id<13 else 1.47)).clamp(safe.position,safe.end)
			if cap.distance_to(point)<27.:continue
			if i==4 and normal.dot(point.direction_to(cap))<.55:continue
			var rect:=Rect2(cap-Vector2(16.,16.),Vector2(32.,32.))
			var free_place:=true
			for name_id in _caps:
				var other:Rect2=_caps[name_id]
				var center:=other.get_center()
				var src:=anchor(int(name_id.right(1)))
				if other.grow(6.).intersects(rect) or Geometry2D.segment_intersects_segment(point,cap,src,center)!=null:
					free_place=false
					break
				if Geometry2D.get_closest_point_to_segment(center,point,cap).distance_to(center)<18. or Geometry2D.get_closest_point_to_segment(cap,src,center).distance_to(cap)<18.:
					free_place=false
					break
			for key in range(6):
				if key not in rig.out and rig.exposed(key) and rect.grow(7.).has_point(anchor(key)):
					free_place=false
					break
			if free_place:
				_caps["site"+str(i)]=rect
				break
	return _caps
