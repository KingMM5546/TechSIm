extends RefCounted
## Local fits for the original opening meshes, in room metres. Work on the
## arrays read from each instance, never on the source GLB or shared kit.

# Carry the original smooth normals and UV tangents through the same small
# deformation as the silhouette. The drape follows the cushion, then rolls
# around the inside, top and outside of the armrest without changing its hem.
static func _reflow(arrays:Array,warp:Callable) -> void:
	var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tangents:=PackedFloat32Array()
	if arrays[Mesh.ARRAY_TANGENT]!=null:tangents=arrays[Mesh.ARRAY_TANGENT]
	var h:=.00025
	for i in pts.size():
		var v:=pts[i]
		var q:Vector3=warp.call(v)
		if v.is_equal_approx(q):continue
		var deriv:=Basis((warp.call(v+Vector3.RIGHT*h)-q)/h,
			(warp.call(v+Vector3.UP*h)-q)/h,(warp.call(v+Vector3.BACK*h)-q)/h)
		pts[i]=q
		normals[i]=(deriv.inverse().transposed()*normals[i]).normalized()
		if tangents.size()==pts.size()*4:
			var j:=4*i
			var dir:=(deriv*Vector3(tangents[j],tangents[j+1],tangents[j+2])).normalized()
			tangents[j]=dir.x
			tangents[j+1]=dir.y
			tangents[j+2]=dir.z
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	if not tangents.is_empty():arrays[Mesh.ARRAY_TANGENT]=tangents

static func _drape(v:Vector3) -> Vector3:
	var inside:=smoothstep(-.168,-.063,v.z)
	var outside:=1.-smoothstep(-.355,-.209,v.z)
	var roll:=smoothstep(.57,.737,v.y)*(1.-smoothstep(.857,.99,v.y))
	return v+Vector3(-.031*smoothstep(4.81,5.021,v.x),
		.024*(1.-smoothstep(.597,.704,v.y))*inside+.013*smoothstep(.759,.982,v.y),
		(.032*inside-.023*outside)*roll)

static func throw_fit(arrays:Array) -> void:
	_reflow(arrays,_drape)

# Starter plaster. Match the seven existing centres in Before's matte pass.
# Paths are measured in millimetres along the wall and up. Only this tier
# gets the wear, so the first renovation removes it with the existing panel.
const PATCHES:=[
	[Vector3(-2.842,2.114,4.457),[-65,290,-36,172,6,100,-17,34,10,-24,-4,-92,34,-133,32,-266]],
	[Vector3(-.350,1.625,4.457),[-240,-85,-155,-64,-98,-11,-29,-14,36,28,130,20,163,68,270,89]],
	[Vector3(4.687,2.756,4.457),[-226,71,-170,45,-46,47,-18,9,39,-8,64,-36,122,-32,184,-81]],
	[Vector3(-3.832,1.282,4.457),[-269,104,-148,74,-109,12,-31,18,9,-33,134,-26,149,-66,279,-121]],
	[Vector3(5.438,2.589,-3.025),[-97,-191,-74,-90,-28,-46,-35,7,-5,39,62,66,77,138,141,185]],
	[Vector3(5.438,1.904,-.249),[-219,-71,-150,-14,-55,-21,3,21,68,8,102,55,176,65,207,102]],
	[Vector3(5.438,2.112,3.621),[-115,339,-56,245,-64,170,-5,106,2,33,68,-43,54,-154,131,-296]]]
# Source patch = three 38-sided paint fans and twenty-two fragments.
const PATCH_VERTICES:=3*39+22*24
const PATCH_INDICES:=(3*38+4*44+18*12)*3

static func plaster(panel:MeshInstance3D) -> void:
	var source:=panel.mesh
	var pass_id:=-1
	for i in source.get_surface_count():
		if source.surface_get_material(i).resource_name=="matte":pass_id=i
	if pass_id<0:return
	var a:=source.surface_get_arrays(pass_id)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	# Leave an updated kit intact if its motifs or topology ever change.
	var first:=-1
	for i in v.size():
		if v[i].distance_squared_to(PATCHES[0][0])<.00000001:
			first=i
			break
	if first<0 or first+PATCH_VERTICES*PATCHES.size()>v.size():return
	var start:=indices.find(first)-2
	var end:=start+PATCH_INDICES*PATCHES.size()
	if start<0 or end>indices.size():return
	for k in PATCHES.size():
		var p:=first+k*PATCH_VERTICES
		if indices[start+k*PATCH_INDICES+2]!=p or v[p].distance_squared_to(PATCHES[k][0])>.00000001:return
	indices=indices.slice(0,start)+indices.slice(end)
	a[Mesh.ARRAY_INDEX]=indices
	var local:=ArrayMesh.new()
	for i in source.get_surface_count():
		local.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a if i==pass_id else source.surface_get_arrays(i))
		local.surface_set_material(i,source.surface_get_material(i))
	var brush:=SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=71951
	for k in PATCHES.size():
		var origin:Vector3=PATCHES[k][0]
		var horizontal:=Vector3.BACK if k>=4 else Vector3.RIGHT
		brush.set_normal(Vector3.LEFT if k>=4 else Vector3.FORWARD)
		var path:=PackedVector2Array()
		var coords:Array=PATCHES[k][1]
		for i in range(0,coords.size(),2):path.append(Vector2(coords[i],coords[i+1]))
		_split(brush,rng,origin,horizontal,path,1.)
		for j:int in [2,4,5]:
			var dir:=(path[j+1]-path[j-1]).normalized().rotated((1. if j==4 else -1.)*rng.randf_range(.63,1.17))
			dir*=rng.randf_range(44.,74.)
			var tip:=path[j]+dir
			_split(brush,rng,origin,horizontal,PackedVector2Array([path[j],tip,tip+dir.rotated(.38)*1.3]),.43)
	var lime:=StandardMaterial3D.new()
	lime.resource_name="Worn plaster"
	lime.vertex_color_use_as_albedo=true
	lime.vertex_color_is_srgb=true
	lime.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	lime.cull_mode=BaseMaterial3D.CULL_DISABLED
	lime.roughness=1.
	lime.metallic_specular=.08
	brush.set_material(lime)
	brush.index()
	brush.commit(local)
	panel.mesh=local

# Feather the warm exposed edge into the paint and the recessed side into
# shadow. Breaks and little flakes follow the stress lines at changing widths.
static func _split(brush:SurfaceTool,rng:RandomNumberGenerator,at:Vector3,h:Vector3,
		path:PackedVector2Array,weight:float) -> void:
	var steps:=PackedVector2Array([path[0]])
	for i in range(1,path.size()):
		var dir:=path[i]-path[i-1]
		var count:=ceili(dir.length()/18.)
		for j in range(1,count):
			steps.append(path[i-1]+dir*(float(j)/count)+dir.orthogonal().normalized()*rng.randf_range(-6.,6.))
		steps.append(path[i])
	var previous:=PackedVector3Array()
	var shades:=PackedColorArray()
	for i in steps.size():
		var t:=float(i)/(steps.size()-1)
		var side:=(steps[mini(i+1,steps.size()-1)]-steps[maxi(0,i-1)]).normalized().orthogonal()
		var axis:=h*side.x+Vector3.UP*side.y
		var center:=at+.001*(h*steps[i].x+Vector3.UP*steps[i].y)
		var fade:=smoothstep(0.,.18,minf(t,1.-t))
		var w:=.001*weight*rng.randf_range(.65,1.6)*(.2+.8*fade)
		var flake:=rng.randf_range(3.,10.) if absf(t-.54)<.12 or rng.randf()<.10 else 1.
		var line:=PackedVector3Array()
		var colors:=PackedColorArray()
		for offset in [-6.-flake,-1.-flake*.65,-.75,.86,1.1+flake*.45,3.+flake]:
			line.append(center+axis*w*float(offset))
		var edge:=fade*(.45 if h==Vector3.BACK else .73)*rng.randf_range(.7,1.)
		for tint in [Color(Color("865d40"),0.),Color(Color("af8057"),edge),Color(Color("553f2d"),fade*.88),
				Color(Color("332a21"),fade),Color(Color("e1bc8a"),edge),Color(Color("d3b47f"),0.)]:
			colors.append(tint)
		if i>0:
			for j in 5:
				for idx in [j,j+6,j+1,j+6,j+7,j+1]:
					brush.set_color(colors[idx-6] if idx>=6 else shades[idx])
					brush.add_vertex(line[idx-6] if idx>=6 else previous[idx])
		previous=line
		shades=colors

# Porcelain handle and grip use the same local origin. Keep the finger
# contacts, wrist pivot and thumb tip in place. Use a shared shading normal
# around the heel of the palm where the original rounded forms meet.
const THUMB:=288+325+325+276
const RING:=18
const NAIL:=THUMB+31*RING
const FINGERS:=NAIL+120
const FORMS:=[
	[Vector3(139,48,40),Vector3(37,48,49)],
	[Vector3(122,61,11),Vector3(32,45,44)],
	[Vector3(131,33,14),Vector3(31,29,41)],
	[Vector3(155,46,68),Vector3(33,38,37)],
	[Vector3(172,39,94),Vector3(33,36,37)],
	[Vector3(134,82,38),Vector3(22,22,22)],
	[Vector3(118,91,34),Vector3(19,19,19)],
	[Vector3(106,97,28),Vector3(16,16,16)]]

static func grip(hand:MeshInstance3D) -> void:
	var source:=hand.mesh
	if source.get_surface_count()!=1 or source.surface_get_material(0).resource_name!="skin":return
	var a:=source.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var faces:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	if p.size()!=FINGERS+4*(468+91) or faces.size()!=22212:return
	var begin:=faces.find(NAIL+1)
	var end:=faces.find(FINGERS+13)
	if begin<0 or end-begin!=504 or p[THUMB].distance_to(Vector3(.161,.077,.04))>.001:return
	for i in NAIL:
		var v:=p[i]*1000.
		var mix:=smoothstep(93.,123.,v.x)*(1.-smoothstep(82.,106.,v.z))
		if mix>0.:
			var normal:=Vector3.ZERO
			for form in FORMS:
				var size:Vector3=form[1]
				var offset:Vector3=(v-form[0])/size
				var distance:=(offset.length()-1.)*size.y
				normal+=(offset/size).normalized()*exp(-distance/7.)
			n[i]=n[i].lerp(normal.normalized(),mix).normalized()
			var exposed:=smoothstep(96.,126.,v.x+v.z*.52)
			c[i]=c[i].lerp(Color("aa6642").lerp(Color("c98253"),exposed),mix*.94)
		if i<THUMB:continue
		var row:=floorf(float(i-THUMB)/RING)
		var tip:=smoothstep(18.,26.,row)
		var soft:=smoothstep(6.,14.,row)*smoothstep(94.,108.,v.y)
		c[i]=c[i].lerp(Color("cb8058"),soft*.71)
		p[i]+=n[i]*(.00165*tip*(1.-smoothstep(26.,30.,row)))
	# Replace the buried nail oval with a curved plate fitted to the thumb.
	var plate:=PackedInt32Array()
	for row in 12:
		var y:=2.*row/11.-1.
		for col in 10:
			var x:=2.*col/9.-1.
			var u:=20.78+2.68*y*(1.-.24*x*x*x*x)
			var v:=14.48+1.44*x*(1.-.24*y*y*y*y)
			var i:=NAIL+10*row+col
			var body:=(1.-x*x)*(1.-y*y)
			n[i]=_surface(n,u,v).normalized()
			p[i]=_surface(p,u,v)+n[i]*(.00012+.00089*body)
			c[i]=Color("bf744d").lerp(Color("e3a780"),smoothstep(0.,.29,body))
			if row==10:c[i]=Color("ecc39f")
			if row<11 and col<9:plate.append_array([i+10,i+11,i+1,i+1,i,i+10])
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_INDEX]=faces.slice(0,begin)+plate+faces.slice(end)
	var fitted:=ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	fitted.surface_set_material(0,source.surface_get_material(0))
	hand.mesh=fitted

static func _surface(data:PackedVector3Array,u:float,v:float) -> Vector3:
	var i:=THUMB+floori(u)*RING+floori(v)
	var t:=v-floorf(v)
	return data[i].lerp(data[i+1],t).lerp(data[i+RING].lerp(data[i+RING+1],t),u-floorf(u))
