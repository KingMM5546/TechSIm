extends RefCounted
# Dimensions in cm, with the mat at y=0. Hosted on the bench scene camera.
const LAYER=1
const OAK="995634"
const GREEN="214a43"
const MAT="22443e"
const BRASS="d09545"
const SILVER="adb4b3"
const BLACK="23272b"
const WHITE="ddceb7"
const GOLD="ffc44c"
const BOARD="106049"
const RED="cf3830"
const MINT="72f4c9"

var targets:Array=[]
var materials:Dictionary={}
var meshes:Dictionary={}
var models:Dictionary={}

func group(parent:Node, p:=Vector3.ZERO) -> Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=p
	return node

func mat(color:String) -> StandardMaterial3D:
	if materials.has(color): return materials[color]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=.66 if color in [SILVER,BRASS,"909392","d0d3d4"] else .06
	m.roughness=.35 if color in [SILVER,BRASS,GOLD] else .64
	if color in [MINT,"ffe9a1"]:
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=1.25
	materials[color]=m
	return m

func show_mesh(parent:Node,p:Vector3,mesh:Mesh,color:String) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=mat(color)
	item.layers=LAYER
	parent.add_child(item)
	item.position=p
	return item

func box(parent:Node,p:Vector3,size:Vector3,color:String,bevel:=0.0) -> MeshInstance3D:
	var key:=str(size,"/",bevel)
	if not meshes.has(key):
		if bevel<=.001:
			var mesh:=BoxMesh.new()
			mesh.size=size
			meshes[key]=mesh
		else:
			var path:=PackedVector2Array()
			var r:=minf(bevel,minf(size.x,size.z)*.49)
			for i in 4:
				var dir:=Vector2.from_angle((i+.5)*PI/2).sign()
				for j in 6:
					path.append(dir*(Vector2(size.x,size.z)*.5-Vector2.ONE*r)+Vector2.from_angle((i+j*.2)*PI/2)*r)
			meshes[key]=extrude(path,size.y,minf(size.y*.28,r*.35))
	return show_mesh(parent,p,meshes[key],color)

# Layered profiles preserve the original grip silhouette across both shell halves.
func extrude(path:PackedVector2Array,height:float,r:float) -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles:=Geometry2D.triangulate_polygon(path)
	var layers:Array=[]
	for pair in [[-height*.5,r],[-height*.5+r,0],[height*.5-r,0],[height*.5,r]]:
		var points:=PackedVector3Array()
		for i in path.size():
			var tangent=(path[(i+1)%path.size()]-path[i-1]).normalized()
			var xy=path[i]+Vector2(-tangent.y,tangent.x)*pair[1]
			points.append(Vector3(xy.x,pair[0],xy.y))
		layers.append(points)
	for i in range(0,triangles.size(),3):
		for j in [0,1,2]: surface.add_vertex(layers[3][triangles[i+j]])
		for j in [2,1,0]: surface.add_vertex(layers[0][triangles[i+j]])
	for k in 3:
		for i in path.size():
			var j=(i+1)%path.size()
			for v in [layers[k][i],layers[k][j],layers[k+1][j],layers[k][i],layers[k+1][j],layers[k+1][i]]:
				surface.add_vertex(v)
	surface.generate_normals()
	return surface.commit()

func disk(parent:Node,p:Vector3,r:float,h:float,color:String,top:=-1.0) -> MeshInstance3D:
	var key:=str(r,"/",h,"/",top)
	if not meshes.has(key):
		var mesh:=CylinderMesh.new()
		mesh.radial_segments=28
		mesh.top_radius=r if top<0 else top
		mesh.bottom_radius=r
		mesh.height=h
		meshes[key]=mesh
	return show_mesh(parent,p,meshes[key],color)

func rod(parent:Node,a:Vector3,b:Vector3,r:float,color:String) -> MeshInstance3D:
	var part:=disk(parent,(a+b)*.5,r,a.distance_to(b),color)
	part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return part

func label(parent:Node,p:Vector3,s:String,size:float,color:=WHITE,tilt:=-90.0) -> Label3D:
	var tag:=Label3D.new()
	tag.layers=LAYER
	tag.text=s
	tag.modulate=Color(color)
	tag.pixel_size=size/30.
	tag.font_size=36
	tag.outline_size=0
	tag.rotation_degrees.x=tilt
	tag.position=p
	parent.add_child(tag)
	return tag

func hit(parent:Node3D,id:String,p:Vector3,size:Vector3) -> void:
	targets.append([parent,id,AABB(p-size*.5,size)])

# Nearest surface across local proxies, including the housing as an occluder.
func ray(origin:Vector3,dir:Vector3,drag_plug:=false) -> Array:
	var best:=INF
	var id:=""
	for t in targets:
		if drag_plug and t[1] in ["plug","lead","fan_in","td_wire"]: continue
		var inv:Transform3D=t[0].global_transform.affine_inverse()
		var pt=t[2].intersects_ray(inv*origin,inv.basis*dir)
		if pt==null: continue
		# A fitted lead or tall heatsink can span several other parts.
		# Mounted assemblies opt into a precise hit inside the broad phase.
		if t.size()>3:
			var surface:Dictionary=t[3].intersect_ray(inv*origin,inv.basis*dir)
			if surface.is_empty():continue
			pt=surface.position
		var d:=origin.distance_squared_to(t[0].global_transform*pt)
		if d<best:
			id=t[1]
			best=d
	return [id,best]

func ring(parent:Node,p:Vector3,r:float,color:=GOLD):
	var mesh:=TorusMesh.new()
	mesh.outer_radius=r
	mesh.inner_radius=r*.91
	mesh.rings=40
	mesh.ring_segments=8
	return show_mesh(parent,p,mesh,color)

# Imported GLBs are libraries. Only their shared immutable meshes live beyond a view.
var library:Dictionary = {}

func register_parts(packed:PackedScene):
	var root := packed.instantiate()
	for piece in root.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh = piece.mesh
		for i in mesh.get_surface_count():
			var material = mesh.surface_get_material(i)
			if material is StandardMaterial3D:
				material.vertex_color_use_as_albedo = bool(mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR)
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				# Retain the original enamel maps. Their single UV tile spans
				# an entire enclosure, so match the grain to a hand-sized part.
				if material.resource_name in ["Warm enamel","Black case"] and not material.albedo_texture:
					material.uv1_scale=Vector3(5.6,5.6,1.)
					material.normal_scale=.34
					material.roughness=.545 if material.resource_name=="Warm enamel" else .593
		library[str(piece.name)] = mesh
	root.free()

func part(parent:Node3D,key:String,p:=Vector3.ZERO)->MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = key
	node.mesh = library[key]
	node.position = p
	parent.add_child(node)
	return node

# Swept silicone cable. Rotation-minimizing frame keeps the highlight continuous.
func flex(parent:Node3D,through:Array,radius:float,color:String,steps:=5)->MeshInstance3D:
	var points:=PackedVector3Array()
	for i in through.size()-1:
		for j in steps:
			points.append(through[i].cubic_interpolate(through[i+1],through[maxi(0,i-1)],through[mini(through.size()-1,i+2)],float(j)/steps))
	points.append(through.back())
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side:=Vector3.UP
	for i in points.size():
		var axis:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		if absf(axis.dot(side))>.997: side=Vector3.RIGHT
		side=side.slide(axis).normalized()
		var fore:=axis.cross(side)
		for j in 12:
			var theta:=TAU*j/12.
			var dir:=side*cos(theta)+fore*sin(theta)
			surface.set_normal(dir)
			surface.add_vertex(points[i]+dir*radius)
			if i:
				var a=i*12+j
				var b=i*12+(j+1)%12
				for k in [a-12,a,b-12,a,b,b-12]:
					surface.add_index(k)
	var cable:=show_mesh(parent,Vector3.ZERO,surface.commit(),color)
	cable.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	return cable
