extends RefCounted
## Small-run molded parts. X/Z are the work surface and +Y is height.
## All dimensions are centimetres. A baked part is one mesh grouped by finish,
## even when it contains hundreds of contacts, vents and component leads.
enum { RESIN, METAL, SOFT, GLASS, LAMINATE, LAMP, INK }
const Stock=preload("res://bench/finishes.gd")
const FINISH := [
	[.06,.54,.25,.39, preload("res://assets/device/console_Warm enamel_Normal.jpg")],
	[.78,.32,.32,.45, preload("res://assets/device/console_Brushed steel_Normal.jpg")],
	[.03,.80,.37,.55, preload("res://assets/device/pc_inside_pc fabric_Normal.jpg")],
	[.20,.18,0.,1.,null],
	[.15,.58,.32,.062,preload("res://assets/device/console_inside_S2 main laminate_Normal.jpg")],
	[.04,.30,0.,1.,null],
	[.06,.57,0.,1.,null]
]
const CREAM := "eaddc2"
const STEEL := "b4b9bf"
const COPPER := "d68844"
const BRASS := "e2aa45"
const SILVER := "d6dbde"
const INK_DARK := "212831"
const RUBBER := "22252b"
const VOID := "10161a"
const WHITE := "fff4d5"
const MINT := "69d7c0"
const VERMILION := "ed6342"
const BLUE := "367ac0"
const GOLD := "ffbd44"
const SEA := "285860"

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func vert(p:Vector3,n:Vector3,tint:Color) -> void:
		points.append(p)
		normals.append(n)
		colors.append(tint)

	func tri(a:int,b:int,c:int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,col:Color) -> void:
		var i := points.size()
		vert(a,n,col)
		vert(b,n,col)
		vert(c,n,col)
		vert(d,n,col)
		tri(i,i+1,i+2)
		tri(i,i+2,i+3)

	func data() -> Array:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = points
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_COLOR] = colors
		out[Mesh.ARRAY_INDEX] = indices
		return out

static var _finishes:Dictionary = {}
static var _mesh_cache:Dictionary = {}
var low_detail := false
var _batches:Dictionary = {}
var _marks:Array = []
var _stack:Array = []
var frame := Transform3D.IDENTITY
var normal_frame := Basis.IDENTITY

static func _material(finish:int) -> StandardMaterial3D:
	if _finishes.has(finish):
		return _finishes[finish]
	var params:Array = FINISH[finish]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = params[0]
	m.roughness = params[1]
	if params[4]:
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * float(params[3])
		m.normal_enabled = true
		m.normal_scale = params[2]
		m.normal_texture = params[4]
	if finish == LAMP:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_finishes[finish] = m
	return m

func _bucket(finish:int) -> Batch:
	if low_detail and finish not in [METAL,GLASS]: finish = RESIN
	if not _batches.has(finish):
		_batches[finish] = Batch.new()
	return _batches[finish]

func _finish() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for finish:int in _batches:
		var batch:Batch = _batches[finish]
		if batch.points.is_empty(): continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, batch.data())
		var material:Material
		if low_detail or finish in [LAMP,INK]:
			material=_material(finish)
		else:
			material=Stock.surface(finish)
		mesh.surface_set_material(mesh.get_surface_count()-1,material)
	return mesh

func part(parent:Node3D,key:String,build:Callable,detail:=true) -> MeshInstance3D:
	if not _mesh_cache.has(key):
		_batches.clear()
		_marks = []
		build.call()
		assert(_stack.is_empty(),"Unbalanced transforms in " + key)
		_mesh_cache[key] = [_finish(),_marks]
	var result := MeshInstance3D.new()
	result.name = key
	result.mesh = _mesh_cache[key][0]
	parent.add_child(result)
	for mark:Array in _mesh_cache[key][1]:
		if not detail and mark[2] < .33: continue
		var tag := Label3D.new()
		tag.text = mark[1]
		tag.font_size = 44
		tag.pixel_size = mark[2] / 36.
		tag.modulate = mark[3]
		tag.outline_size = 0
		tag.shaded = true
		tag.double_sided = false
		tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		result.add_child(tag)
		tag.transform = mark[0]
	return result

func push(x:float,z:float,y:=0.,yaw:=0.,pitch:=0.,roll:=0.,size:=Vector3.ONE) -> void:
	_stack.append([frame,normal_frame])
	var pose := Basis.from_euler(Vector3(pitch,yaw,roll)) * Basis.from_scale(size)
	frame *= Transform3D(pose, Vector3(x,y,z))
	normal_frame = frame.basis.inverse().transposed()

func pop() -> void:
	var state:Array = _stack.pop_back()
	frame = state[0]
	normal_frame = state[1]

func mark(x:float,z:float,y:float,copy:String,height:float,color:String,yaw:=0.) -> void:
	if low_detail and height<.60: return
	var pose := Basis(Vector3.UP,yaw) * Basis(Vector3.RIGHT,-PI*.5)
	_marks.append([frame * Transform3D(pose,Vector3(x,y,z)),copy,height,Color(color)])

# A flat, sharply cut box is cheaper for microscopic parts and screen printing.
func _box(b:Batch,pos:Vector3,size:Vector3,col:Color) -> void:
	var o := frame * (pos - size*.5)
	var x := frame.basis.x * size.x
	var y := frame.basis.y * size.y
	var z := frame.basis.z * size.z
	var nx := normal_frame.x.normalized()
	var ny := normal_frame.y.normalized()
	var nz := normal_frame.z.normalized()
	b.quad(o+y,o+y+x,o+y+x+z,o+y+z,ny,col)
	b.quad(o,o+z,o+z+x,o+x,-ny,col)
	b.quad(o+x,o+x+z,o+x+z+y,o+x+y,nx,col)
	b.quad(o,o+y,o+y+z,o+z,-nx,col)
	b.quad(o+z,o+z+y,o+z+y+x,o+z+x,nz,col)
	b.quad(o,o+x,o+x+y,o+y,-nz,col)

# Sweep a closed rim around a rectangle or a circle. A profile row stores
# radius, local height and normal angle. Duplicated end normals keep the
# turned lip sharp while the outer shoulders share a rounded highlight.
func _rim(b:Batch,pos:Vector3,span:Vector2,count:int,profile:Array,col:Color,caps:=true) -> void:
	var rect := span.length_squared() > .000001
	if low_detail:
		count = mini(count,3 if rect else (14 if profile[0].x>.63 else 8))
		if caps and profile.size()<=5:
			profile = [Vector3(profile[1].x,profile[0].y,0.),profile[-2],profile[-1]]
		elif not caps and profile.size()==6: profile = [profile[0],profile[2],profile[3],profile[-1]]
	var width := count*4 if rect else count
	var base := b.points.size()
	var first := base
	var centers := PackedVector3Array()
	var rays := PackedVector3Array()
	for i in width:
		var theta:float = TAU*i/width
		var center := pos
		if rect:
			var q := floori(float(i)/count)
			theta = PI*.5*(q + float(i%count)/(count-1))
			center += Vector3(span.x if q in [0,3] else -span.x, 0., span.y if q<2 else -span.y)
		centers.append(frame*center)
		rays.append(Vector3(cos(theta),0.,sin(theta)))
	for k in profile.size():
		var row:Vector3 = profile[k]
		var ny := sin(row.z)
		var nxz := cos(row.z)
		for i in width:
			var n := rays[i]
			b.vert(centers[i] + frame.basis*(n*row.x+Vector3.UP*row.y),
				(normal_frame*(n*nxz+Vector3.UP*ny)).normalized(),col)
			if k:
				var a := base+i
				var c := base+(i+1)%width
				b.tri(a-width,c-width,c)
				b.tri(a-width,c,a)
		base += width
	if not caps: return
	var last := base-width
	var up := normal_frame.y.normalized()
	b.vert(frame*(pos + Vector3.UP*profile[0].y),-up,col)
	b.vert(frame*(pos + Vector3.UP*profile[-1].y),up,col)
	for i in width:
		var j := (i+1)%width
		b.tri(base,first+j,first+i)
		b.tri(base+1,last+i,last+j)

func slab(x:float,z:float,w:float,d:float,col:String,y:=0.,h:=.1,r:=0.,finish:=RESIN,bevel:=-1.) -> void:
	var b := _bucket(finish)
	if low_detail:
		if minf(w,d)<.099: return
		if r<.26 or maxf(w,d)<1.37: r = 0.
	if r < .001:
		_box(b, Vector3(x,y+h*.5,z),Vector3(w,h,d),Color(col))
		return
	r = minf(r,minf(w,d)*.499)
	var edge := minf(r*.67,h*.27) if bevel<0. else minf(bevel,minf(r*.95,h*.48))
	var profile := [Vector3(r-edge,0.,-PI*.5), Vector3(r,edge,0.)]
	if h>edge*2.: profile.append(Vector3(r,h-edge,0.))
	if edge>.08: profile.append(Vector3(r-edge*.293,h-edge*.293,PI*.25))
	profile.append(Vector3(r-edge,h,PI*.5))
	_rim(b,Vector3(x,y,z),Vector2(w,d)*.5 - Vector2.ONE*r,
		clampi(3+ceili(r*3.),3,11),profile,Color(col))

func disk(x:float,z:float,r:float,col:String,y:=0.,h:=.1,finish:=RESIN,count:=24,upper:=-1.) -> void:
	if low_detail and r<.108: return
	if upper < 0.: upper = r
	var e := minf(.045,minf(r*.11,h*.22))
	var profile := [Vector3(r-e,0.,-PI*.5), Vector3(r,e,0.), Vector3(upper,h-e,0.), Vector3(upper-e,h,PI*.5)]
	_rim(_bucket(finish),Vector3(x,y,z),Vector2.ZERO,count,profile,Color(col))

func band(x:float,z:float,r:float,thickness:float,col:String,y:=0.,h:=.05,finish:=METAL,count:=32) -> void:
	var bevel := minf(thickness*.22, h*.22)
	var profile := [Vector3(r,0.,0.), Vector3(r,h-bevel,0.), Vector3(r-bevel,h,PI*.5),
		Vector3(r-thickness+bevel,h,PI*.5),Vector3(r-thickness,h-bevel,PI),Vector3(r-thickness,0.,PI)]
	_rim(_bucket(finish),Vector3(x,y,z),Vector2.ZERO,count,profile,Color(col),false)

func pill(x:float,z:float,rx:float,rz:float,col:String,y:float,ry:float,finish:=RESIN,count:=24) -> void:
	push(x,z,y,0.,0.,0.,Vector3(rx,ry,rz))
	var profile := []
	for i in 9:
		var a := PI*(i/8.-.5)
		profile.append(Vector3(cos(a),sin(a),a))
	_rim(_bucket(finish),Vector3.ZERO,Vector2.ZERO,count,profile,Color(col),false)
	pop()

func line(x:float,z:float,end_x:float,end_z:float,w:float,col:String,y:float,h:=.014,finish:=INK) -> void:
	push((x+end_x)*.5,(z+end_z)*.5,y,atan2(z-end_z,end_x-x))
	slab(0.,0.,Vector2(end_x-x,end_z-z).length()+w*.35,w,col,0.,h,0.,finish)
	pop()

func wire(controls:Array,r:float,col:String,finish:=RESIN,steps:=4,sides:=8) -> void:
	var b := _bucket(finish)
	var points := PackedVector3Array()
	if low_detail:
		steps = 1
		sides = 4
	for i in controls.size()-1:
		var at:Vector3 = controls[i]
		for j in steps:
			points.append(at.cubic_interpolate(controls[i+1],controls[maxi(0,i-1)],
				controls[mini(controls.size()-1,i+2)],float(j)/steps))
	points.append(controls.back())
	var ref := Vector3.UP
	for i in points.size():
		var axis := (points[mini(i+1,points.size()-1)] - points[maxi(0,i-1)]).normalized()
		if absf(axis.dot(ref))>.997: ref = Vector3.RIGHT
		ref = ref.slide(axis).normalized()
		var side := ref.cross(axis)
		var row := b.points.size()
		for j in sides:
			var theta := TAU*j/sides
			var n := ref*cos(theta) + side*sin(theta)
			b.vert(frame*(points[i]+r*n), (normal_frame*n).normalized(),Color(col))
			if i:
				var a := row+j
				var c := row+(j+1)%sides
				b.tri(a-sides,c-sides,c)
				b.tri(a-sides,c,a)

# Flat flexible ribbon with two fine conductors following the edge.
func ribbon(controls:Array,width:float,col:="d88331",steps:=4) -> void:
	var points := PackedVector3Array()
	for i in controls.size()-1:
		var at:Vector3 = controls[i]
		for j in steps:
			points.append(at.cubic_interpolate(controls[i+1],controls[maxi(0,i-1)],
				controls[mini(controls.size()-1,i+2)],float(j)/steps))
	points.append(controls.back())
	var b := _bucket(RESIN)
	var stripes := _bucket(METAL)
	for i in points.size()-1:
		var a := points[i]
		var c := points[i+1]
		var start := (c-points[maxi(i-1,0)]).normalized()
		var end := (points[mini(i+2,points.size()-1)]-a).normalized()
		var first := Vector3.UP.cross(start).normalized()*width
		var last := Vector3.UP.cross(end).normalized()*width
		var up := (c-a).cross(first).normalized()
		var n := (normal_frame*up).normalized()
		b.quad(frame*(a-first*.5),frame*(a+first*.5),frame*(c+last*.5),frame*(c-last*.5),n,Color(col))
		b.quad(frame*(a+first*.5),frame*(a-first*.5),frame*(c-last*.5),frame*(c+last*.5),-n,Color(col))
		# Etched conductors run the length of the flex. The two cut edges
		# have real thickness and remain visible while the tab is lifted.
		var lift:=Vector3.UP*.011
		for side in [-.5,.5]:
			var s0:Vector3=a+first*side
			var s1:Vector3=c+last*side
			var edge:Vector3=(normal_frame*(first*side)).normalized()
			if side<0.: b.quad(frame*s0,frame*s1,frame*(s1-lift*2.),frame*(s0-lift*2.),edge,Color("ab5729"))
			else: b.quad(frame*s1,frame*s0,frame*(s0-lift*2.),frame*(s1-lift*2.),edge,Color("ab5729"))
		var traces:=clampi(roundi(width*7.327),7,25)
		var pitch:=.859/traces
		for lane in traces:
			var f:=pitch*(lane-(traces-1)*.5)
			var r:=pitch*(.28 if lane%5 else .32)
			stripes.quad(frame*(a+first*(f-r)+lift),frame*(a+first*(f+r)+lift),
				frame*(c+last*(f+r)+lift),frame*(c+last*(f-r)+lift),n,Color("ffc96d" if lane%5 else "f9ba55"))
