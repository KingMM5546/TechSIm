extends RefCounted
## The ordinary device meshes on a temporary fixture, seen by the workbench
## camera. Only the reversible presentation and the pointing transform live
## here. No test, repair or ticket state is accepted or changed in this file.
const Geometry=preload("res://bench/geometry.gd")
const Hardware=preload("res://bench/hardware.gd")
const Parts=preload("res://bench/live/parts.gd")
const FRAME:=Rect2(45.,84.,905.,548.)
const ORIGIN:=Vector2(640.,360.)
const MENU:=Rect2(44.,86.,675.,525.)
const EVIDENCE:=Rect2(30.,103.,440.,487.)
const CAM_DISTANCE:=90.
const ZOOM_MAX:=3.7
# Beveled profiles are immutable ArrayMesh resources built by Geometry.box.
# Reuse those profiles across instruments, keeping every scene node, lamp,
# material, input target and display local to this mount.
const MAX_PROFILES:=320
static var _profiles:Dictionary={}
var b
var m
var kind:=""
var geo=Geometry.new()
var root:Node3D
var pad:Node3D
var face:Node3D
var front:MeshInstance3D
var ext:=Vector2.ZERO
var pitch:=73.
var framing:=FRAME
var standby:=false
var _parked_pose:=Transform3D.IDENTITY
var _show_pose:=Transform3D.IDENTITY
var _case:Dictionary={}
var areas:Dictionary={}
var tips:Dictionary={}
var driver
var pointer:=Vector2(-500.,-500.)
var panning:=false
var zoom:=1.
var _camera:Camera3D
var _source:Node3D
var _source_visible:=false
var _framing:Array=[]
var _box:=AABB()
var _fit:=1.
var _pan:=Vector2.ZERO
var _hold:=Vector2.ZERO
var _focus:=Vector3.ZERO
var _targets:Dictionary={}
var _planes:Dictionary={}
var _priority:PackedStringArray=[]
var _cursor:=Vector2.ZERO
var _rotation:=Basis.IDENTITY
var _prepared:=false
var _parked:Array=[]
var _test_mat:Node3D
var footprint:=AABB()

func begin(work,meter,adapter,preview:=false):
	geo.meshes.merge(_profiles)
	standby=preview
	framing=MENU if standby else FRAME
	b=work
	m=meter
	kind=b.kind()
	_case=b.r.casefile
	driver=adapter
	_camera=b.camera
	_source=b.device
	_source_visible=_source.visible
	_cursor=b.cursor
	root=geo.group(b)
	root.name="LinkedDevice" if standby else "LiveTest"
	if standby:
		pad=b.model.pad
		_parked_pose=pad.transform
		for child in _source.get_children():
			if child is Node3D and child!=pad:_park(child)
	else:
		pad=b.model.pad.duplicate(0) as Node3D
		root.add_child(pad)
		_source.visible=false
	b.cursor=Vector2(-200.,-200.)
	b.hover=""
	b.pointer.queue_redraw()
	ext=Vector2(8.28,5.22) if kind=="pad" else Hardware.EXTENT[kind]
	_park_equipment()
	_mount()
	_show_pose=pad.transform
	driver.setup(self)
	for key in geo.meshes:
		if _profiles.size()>=MAX_PROFILES:break
		if key not in _profiles and geo.meshes[key] is ArrayMesh:_profiles[key]=geo.meshes[key]
	_refresh_order()
	_frame()
	reset_camera()
	update(0.)
	_prepared=true

func fit_menu(report:bool):
	if not standby:return
	var next:=EVIDENCE if report else MENU
	if next==framing:return
	framing=next
	_frame()
	reset_camera()

func _park_equipment():
	# The lamp head, organizer and iron protrude over a wide object when
	# viewed from above. Clear the mat for this test only. Keep task lighting.
	var table=b.table
	for item in table.wide_mat.get_parent().get_children():
		if item is Node3D and item.scene_file_path in ["res://assets/table/loupe.glb","res://assets/table/solder.glb","res://assets/table/supplies.glb","res://assets/table/iron.glb"]:
			_park(item)
	_park(table.scope_body)
	_park(table.meter_body)
	_park(b.storage)
	for piece in table.lamp_rig.find_children("*","MeshInstance3D",true,false):_park(piece)
	_park(table.work_mat)
	_park(table.wide_mat)
	# The test rig uses the same rubber mat extended across the oak. This
	# covers the trays and baked contact shadows of equipment we stowed.
	_test_mat=table.wide_mat.duplicate(0) as Node3D
	root.add_child(_test_mat)
	_test_mat.visible=true
	_test_mat.scale=Vector3(1.439,1.,1.439)

func _park(node:Node3D):
	if is_instance_valid(node) and node.visible:
		_parked.append(node)
		node.visible=false

func _mount():
	# The original pad already holds the correct fastening and casing state.
	# The fixture copy can rock, open or rotate without touching that state.
	pad.transform=Transform3D.IDENTITY
	front=pad.get_node_or_null(kind+"_face")
	if kind in ["pad","tv"]:
		pad.rotation.z=PI
	elif front and kind!="camera":
		pad.rotation.x=PI
	var empty:=true
	for mesh in pad.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or not mesh.is_visible_in_tree():continue
		var bounds:AABB=(root.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		_box=bounds if empty else _box.merge(bounds)
		empty=false
	pad.position.y=.075-_box.position.y
	_box.position.y=.075
	face=geo.group(root)
	face.name="TestSurface"
	if kind=="camera":
		front=pad.get_node("camera_lid")
		face.transform=pad.transform*front.transform
	elif front:
		face.transform=pad.transform*front.transform
	elif kind=="pad":
		face.position=pad.position
	elif kind=="tv":
		face.position=pad.position
	else:
		face.position.y=_box.end.y
	# The camera layer light and world stay intact. Use the regular bench
	# illumination, including its cast shadows, for every new fixture piece.

func top()->float:
	return _box.end.y

func original(key:String)->Node3D:
	if key not in b.model.models:return null
	var item:Node3D=b.model.models[key]
	if not b.model.pad.is_ancestor_of(item):return null
	# Anonymous children receive fresh names on duplicate(). Sibling indices
	# survive cloning and also distinguish the pair of identical stick caps.
	var path:=[]
	while item!=b.model.pad:
		path.push_front(item.get_index())
		item=item.get_parent()
	var clone:=pad
	for index in path:clone=clone.get_child(index)
	return clone

func clear():
	_prepared=false
	if driver and driver.has_method("cleanup"):driver.cleanup()
	driver=null
	if standby and is_instance_valid(pad):pad.transform=_parked_pose
	if is_instance_valid(root):
		root.visible=false
		root.queue_free()
	root=null
	front=null
	face=null
	pad=null
	for item in _parked:
		if is_instance_valid(item):item.visible=true
	_parked.clear()
	_test_mat=null
	if is_instance_valid(_source):_source.visible=_source_visible
	_source=null
	if is_instance_valid(b) and b.is_inside_tree() and is_instance_valid(_camera) and b.r and is_instance_valid(b.device):
		b.cursor=_cursor
		b.pose()
	_camera=null
	_case={}
	b=null
	m=null
	areas.clear()
	_targets.clear()
	_planes.clear()
	_framing.clear()
	panning=false

func valid(work,meter)->bool:
	return _prepared and work==b and m==meter and is_instance_valid(root) and is_instance_valid(_source) and _source==b.device and kind==b.kind() and b.dock_open and is_same(_case,b.r.get("casefile"))

func area(id:String,center:Vector3,size:Vector2,priority:=0,parent:Node3D=null):
	assert(id in m.controls,"Logical contact missing: "+id)
	assert(size.x>0. and size.y>0.)
	areas[id]=[parent if parent else face,center,size,priority]
	if _prepared:_refresh_order()

func include(center:Vector3,size:Vector2,parent:Node3D=null):
	_framing.append([parent if parent else face,center,size,0])

func tip(id:String,label:String):
	tips[id]=label

func group_face(selector:Callable)->Dictionary:
	return Parts.split(front,face,selector,kind)

func screen(id:String,center:Vector3,size:Vector2,pixels:Vector2i,parent:Node3D=null)->SubViewport:
	var viewport:=SubViewport.new()
	viewport.name=id+"Pixels"
	viewport.size=pixels
	viewport.disable_3d=true
	viewport.gui_disable_input=true
	viewport.transparent_bg=false
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	root.add_child(viewport)
	var mesh:=PlaneMesh.new()
	mesh.size=size
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture=viewport.get_texture()
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var glass:=MeshInstance3D.new()
	glass.name=id
	glass.mesh=mesh
	glass.position=center
	glass.material_override=material
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mount:=parent if parent else face
	mount.add_child(glass)
	return viewport

func _refresh_order():
	var ids:=areas.keys()
	ids.sort_custom(func(a,c):return areas[a][3]>areas[c][3])
	_priority=PackedStringArray(ids)

func _frame():
	_rotation=Basis(Vector3.RIGHT,deg_to_rad(-pitch))
	var inv:=_rotation.inverse()
	var bounds:AABB=Transform3D(inv,Vector3.ZERO)*_box
	footprint=_box
	for item in _framing+areas.values():
		var surface:Node3D=item[0]
		var half:Vector2=item[2]*.5
		var relative:=root.global_transform.affine_inverse()*surface.global_transform
		var span:=Vector3(half.x,0.,half.y)
		var local:=AABB(item[1]-span,span*2.)
		bounds=bounds.merge(Transform3D(inv,Vector3.ZERO)*relative*local)
		footprint=footprint.merge(relative*local)
	_fit=maxf(6.,720.*maxf(bounds.size.x/framing.size.x,bounds.size.y/framing.size.y)*1.044)
	_focus=_rotation*bounds.get_center()
	# Center the physical assembly, including outboard leads, on the usable mat.
	# Project the actual footprint onto the flat mat. Optical centre differs
	# from physical centre for hinged lids and tall devices such as the PC.
	# Include the equipment rails, or the lip of a notebook can hang off.
	var mat_base:=Vector3(0.,0.,-5.968)
	var mat_rect:=Rect2(-30.5*_test_mat.scale.x,mat_base.z-14.*_test_mat.scale.z,61.*_test_mat.scale.x,27.*_test_mat.scale.z)
	var inset:=mat_rect.grow(-1.427)
	var x1:=inset.position.x-footprint.position.x
	var x2:=inset.end.x-footprint.end.x
	var z1:=inset.position.y-footprint.position.z
	var z2:=inset.end.y-footprint.end.z
	root.position.x=clampf(-_focus.x,x1,x2) if x1<=x2 else (x1+x2)*.5
	var anchor:=clampf(-_focus.z-1.5,-4.5,3.)
	root.position.z=clampf(anchor,z1,z2) if z1<=z2 else (z1+z2)*.5
	_test_mat.position=mat_base-root.position

func _pose():
	var scale:=_fit/zoom/720.
	var center:=_pan+(ORIGIN-framing.get_center())*scale
	_camera.size=_fit/zoom
	_camera.basis=_rotation
	_camera.position=root.position+_focus+_rotation*Vector3(center.x,-center.y,CAM_DISTANCE)
	_reproject()

func reset_camera():
	_pan=Vector2.ZERO
	panning=false
	zoom=1.
	_pose()

func zoom_at(where:Vector2,step:int):
	var prior:=zoom
	zoom=clampf(zoom*(1.16 if step<0 else 1./1.16),1.,ZOOM_MAX)
	if is_equal_approx(prior,zoom):return
	_pan+=(where-framing.get_center())*(_fit/720.)*(1./prior-1./zoom)
	_limit()
	_pose()

func _limit():
	var limits:=framing.size*(_fit/720.)*.51
	_pan=_pan.clamp(-limits,limits)

func drag(where:Vector2,down:bool):
	panning=down
	_hold=where

func move_camera(where:Vector2):
	if not panning:return
	_pan-=((where-_hold)*(_camera.size/720.))
	_hold=where
	_limit()
	_pose()

func update(dt:float):
	if not driver or not is_instance_valid(root):return
	if standby:pad.global_transform=root.global_transform*_show_pose
	driver.update(dt)
	# The regular dock can still be sliding when a first sample is selected.
	if not _camera.basis.is_equal_approx(_rotation) or absf(_camera.size-_fit/zoom)>.001:
		_pose()
	else:_reproject()

func _reproject():
	# Build one affine 2D transform per surface, including the tilted laptop.
	# Orthographic projection is exact here, so no physics colliders and no
	# duplicate 2D model are needed to turn a cursor into a contact location.
	var world:Transform3D=b.global_transform.affine_inverse()
	var zoom_px:=720./_camera.size
	var camera_space:=_camera.transform.affine_inverse()*world
	var prior:Node3D
	var x:=Vector2.ZERO
	var z:=Vector2.ZERO
	var top:=Vector2.ZERO
	var up:=Vector2.ZERO
	for id in _priority:
		var a:Array=areas[id]
		var node:Node3D=a[0]
		if node!=prior:
			var t:Transform3D=camera_space*node.global_transform
			x=Vector2(t.basis.x.x,-t.basis.x.y)*zoom_px
			z=Vector2(t.basis.z.x,-t.basis.z.y)*zoom_px
			up=Vector2(t.basis.y.x,-t.basis.y.y)*zoom_px
			top=ORIGIN+Vector2(t.origin.x,-t.origin.y)*zoom_px
			prior=node
		var v:Vector3=a[1]
		var center:=top+x*v.x+z*v.z+up*v.y
		var u:Vector2=x*a[2].x
		var w:Vector2=z*a[2].y
		_planes[id]=Transform2D(u,w,center).affine_inverse()
		var size:=u.abs()+w.abs()
		_targets[id]=Rect2(center-size*.5,size)

func targets(origin:Vector2)->Dictionary:
	var out:={}
	for id in _priority:
		var box:Rect2=_targets[id]
		out[id]=Rect2(box.position-origin,box.size)
	return out

func at(cursor:Vector2)->String:
	for id in _priority:
		if not (_targets[id] as Rect2).has_point(cursor):continue
		var p:Vector2=_planes[id]*cursor
		if absf(p.x)<=.5 and absf(p.y)<=.5:return id
	return ""

func project(id:String,point:Vector2)->Vector2:
	if not id in _planes:return Vector2(-1000.,-1000.)
	var uv:Vector2=_planes[id]*point
	var logical:Rect2=m.controls[id]
	return logical.get_center()+logical.size*uv

func surface_point(surface:Node3D,y:float)->Vector3:
	var back:=surface.global_transform.affine_inverse()
	var origin:Vector3=back*_camera.project_ray_origin(pointer)
	var dir:Vector3=back.basis*_camera.project_ray_normal(pointer)
	if absf(dir.y)<.0001:return Vector3.ZERO
	return origin+dir*((y-origin.y)/dir.y)

func local_point(id:String,cursor:Vector2)->Vector2:
	# Probe destinations, alternating key glisses and inspection zones can
	# move between contacts. Other gestures stay on their captured surface.
	if m.mode in ["supply","path","visual"] or kind=="synth" and m.mode=="response":
		return project(at(cursor),cursor)
	return project(id,cursor)
