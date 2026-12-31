extends RefCounted
## Shared cabinetmaker's stock. All texture coordinates are in local metres,
## including moving parts. A given cut uses one surface per finish, regardless
## of the number of handles, brackets or strips in the mesh.
const Mold=preload("res://bench/neighborhood/mold.gd")
const Lamp=preload("res://garage/finishes.gd")
const Glaze=preload("res://locations/reeded.gdshader")
const SURFACE:="res://assets/environment/surface/"
enum { PAINT, WOOD, OAK, METAL, BRASS, BLACK, INK, LIGHT, WALL, BRICK, FLOOR, BOARDS,
	CLOTH, LEATHER, POLISH, CLEAR, REED, SCREW, STONE }
# texture, metres per repeat, roughness, metallic, normal depth
const STOCK:=[
	["enamel",Vector3(.68,.68,.68),.486,.093,.142],
	["grain",Vector3(1.42,.85,.96),.555,.0,.376],
	["oak",Vector3(1.56,1.24,1.43),.47,.0,.353],
	["metal",Vector3(.72,.72,.72),.386,.483,.187],
	["metal",Vector3(.891,.891,.891),.34,.663,.17],
	["rubber",Vector3(.371,.371,.371),.828,.0,.274],
	["",Vector3.ONE,.641,.0,.0],
	["",Vector3.ONE,.312,.0,.0],
	["plaster",Vector3(1.75,1.75,1.75),.785,.0,.33],
	["brick",Vector3(1.113,1.511,1.113),.852,.0,.769],
	["floor",Vector3(2.62,2.62,2.62),.489,.073,.256],
	["boards",Vector3(1.684,1.773,1.773),.513,.038,.37],
	["cloth",Vector3(.52,.52,.52),.89,.0,.486],
	["leather",Vector3(.719,.719,.719),.649,.0,.458],
	["",Vector3.ONE,.123,.416,.0],
	["",Vector3.ONE,.15,.0,.0],
	["",Vector3.ONE,.19,.0,.0],
	["",Vector3.ONE,.297,.662,.0],
	["stone",Vector3(1.004,1.286,1.626),.708,.0,.47]
]
const JADE:="24564e"
const DEEP:="163332"
const BOTTLE:="163f3a"
const AGED:="406859"
const IRON:="26302f"
const COAL:="162321"
const DUSK:="1a2426"
const PAD:="19211e"
const BRONZE:="c88d47"
const GOLD:="dfa857"
const BONE:="ebdec0"
const MILK:="fff0ce"
const TEAL:="6edbc5"
const APRICOT:="ffa849"
const ORANGE:="d9662d"
const TWIG:="f9cb91"
const SIDES:Array[float]=[-1.,1.]
const BACK:=Vector3.BACK
const UP:=Vector3.UP
const N:=Vector3.FORWARD
const RIGHT:=Vector3.RIGHT
const AXES:=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
static var _materials:={}
static var _archive:={}
var _bins:={}
var _labels:=[]
var _stack:Array[Transform3D]=[]
var frame:=Transform3D.IDENTITY

static func coating(id:int)->Material:
	if _materials.has(id):return _materials[id]
	if id==CLEAR or id==REED:
		var glass:=ShaderMaterial.new()
		glass.shader=Glaze
		if id==REED:
			glass.set_shader_parameter("ribs",1.)
			glass.set_shader_parameter("fogging",.414)
		_materials[id]=glass
		return glass
	var item:Array=STOCK[id]
	var m:=StandardMaterial3D.new()
	m.resource_name=str("Joinery ",id)
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=item[2]
	m.metallic=item[3]
	m.metallic_specular=.322
	if item[0]!="":
		m.uv1_triplanar=true
		m.uv1_triplanar_sharpness=8.
		m.uv1_scale=Vector3.ONE/item[1]
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.albedo_texture=load(SURFACE+item[0]+"_base.jpg")
		m.normal_enabled=true
		m.normal_texture=load(SURFACE+item[0]+"_normal.jpg")
		m.normal_scale=item[4]
	if id==LIGHT:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog=true
	_materials[id]=m
	return m

func _surface(id:int)->Mold.Batch:
	if not _bins.has(id):_bins[id]=Mold.Batch.new()
	return _bins[id]

func _seal()->ArrayMesh:
	var shape:=ArrayMesh.new()
	for id in _bins:
		var bucket:Mold.Batch=_bins[id]
		if bucket.points.is_empty():continue
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,bucket.data())
		shape.surface_set_material(shape.get_surface_count()-1,coating(id))
	return shape

static func tag(parent:Node3D,at:Vector3,title:String,height:float,tint:=MILK,yaw:=0.,printed:=false,tilt:=.0)->Label3D:
	var sign:=Label3D.new()
	sign.name="Letterpress"
	sign.font_size=68
	sign.pixel_size=height/68.
	sign.modulate=Color(tint)
	sign.double_sided=false
	sign.outline_size=0
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.shaded=printed
	sign.text=title
	sign.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sign.position=at
	sign.rotation=Vector3(tilt,yaw,0.)
	parent.add_child(sign)
	return sign

func stamp(x:float,y:float,z:float,copy:String,height:float,tint:=MILK,yaw:=0.,printed:=false,tilt:=.0):
	var pose:=Transform3D(Basis.from_euler(Vector3(tilt,yaw,0.)),Vector3(x,y,z))
	_labels.append([frame*pose,copy,height,tint,printed])

func install(parent:Node3D,id:String,build:Callable,at:=Vector3.ZERO,yaw:=0.,shadows:=false)->MeshInstance3D:
	if not _archive.has(id):
		_bins.clear()
		_labels=[]
		build.call()
		assert(_stack.is_empty() and frame==Transform3D.IDENTITY,id)
		_archive[id]=[_seal(),_labels]
		_bins.clear()
	var result:=MeshInstance3D.new()
	result.name=id
	result.mesh=_archive[id][0]
	result.position=at
	result.rotation.y=yaw
	if not shadows:result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	for letter:Array in _archive[id][1]:
		var print3:=tag(result,Vector3.ZERO,letter[1],letter[2],letter[3],0.,letter[4])
		print3.transform=letter[0]
	return result

static func group(parent:Node3D,title:String,at:=Vector3.ZERO,yaw:=0.)->Node3D:
	var result:=Node3D.new()
	result.name=title
	result.position=at
	result.rotation.y=yaw
	parent.add_child(result)
	return result

static func print_sheet(parent:Node3D,art:Texture2D,at:Vector3,size:Vector2,lit:=false)->MeshInstance3D:
	var sheet:=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=size
	var material:=StandardMaterial3D.new()
	material.albedo_texture=art
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness=.78
	if lit:material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material=material
	sheet.mesh=plane
	sheet.name="Printed sheet"
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position=at
	parent.add_child(sheet)
	return sheet

static func prop(parent:Node3D,path:String,at:Vector3,size:=1.,yaw:=0.)->Node3D:
	var scene:=load("res://assets/"+path+".glb") as PackedScene
	var result:=scene.instantiate() as Node3D
	parent.add_child(result)
	result.position=at
	result.scale=Vector3.ONE*size
	result.rotation.y=yaw
	Lamp.apply(result)
	return result

static func practical(parent:Node3D,where:Vector3,radius:float,energy:float,tint:="ffc477",softness:=1.32)->OmniLight3D:
	var lamp:=Lamp.light(parent,where,tint,radius,energy)
	lamp.omni_attenuation=softness
	lamp.light_specular=.442
	return lamp

func push(x:float,y:float,z:float,yaw:=0.,pitch:=0.,roll:=0.):
	_stack.append(frame)
	frame*=Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),Vector3(x,y,z))

func align(at:Vector3,along:Vector3):
	_stack.append(frame)
	frame*=Transform3D(Basis(Quaternion(UP,along.normalized())),at)

func pop():
	frame=_stack.pop_back()

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,tint:String,id:int):
	var bucket:=_surface(id)
	var normal:Vector3=frame.basis*n
	if (b-a).cross(c-a).dot(n)>0.:
		bucket.quad(frame*a,frame*d,frame*c,frame*b,normal,Color(tint))
	else:
		bucket.quad(frame*a,frame*b,frame*c,frame*d,normal,Color(tint))

func _rect(bucket:Mold.Batch,p:Vector3,u:Vector3,v:Vector3,n:Vector3,col:Color):
	if u.cross(v).dot(n)>0.:
		bucket.quad(p-u-v,p-u+v,p+u+v,p+u-v,n,col)
	else:
		bucket.quad(p-u-v,p+u-v,p+u+v,p-u+v,n,col)

# A continuous forty-four-triangle milled profile. Hard planar faces keep
# tooling crisp. Narrow facets catch the local highlights on every edge.
func box(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,id:=PAINT,edge:=.0):
	var bucket:=_surface(id)
	var c:=Color(tint)
	var p:=frame*Vector3(x,y,z)
	var a:=Vector3(w,h,d)*.5
	var e:=minf(edge,.891*minf(a.x,minf(a.y,a.z)))
	var b:=a-Vector3.ONE*e
	var basis:=frame.basis
	for i in 3:
		var j:=(i+1)%3
		var k:=(i+2)%3
		var u:=basis[j]*b[j]
		var v:=basis[k]*b[k]
		var front:=basis[i]
		_rect(bucket,p+front*a[i],u,v,front,c)
		_rect(bucket,p-front*a[i],u,v,-front,c)
		if e<=0.:continue
		for su in SIDES:
			for sv in SIDES:
				var un:=basis[j]*su
				var vn:=basis[k]*sv
				var mid:=p+un*(a[j]-.5*e)+vn*(a[k]-.5*e)
				_rect(bucket,mid,(un-vn)*(.5*e),front*b[i],(un+vn)*.70710678,c)
	if e<=0.:return
	for sx in SIDES:
		for sy in SIDES:
			for sz in SIDES:
				var s:=Vector3(sx,sy,sz)
				var k:=p+basis*(s*b)
				var n:Vector3=(basis*s)*.57735027
				var j:=bucket.points.size()
				bucket.vert(k+basis.x*(sx*e),n,c)
				bucket.vert(k+basis.y*(sy*e),n,c)
				bucket.vert(k+basis.z*(sz*e),n,c)
				if sx*sy*sz>0.:bucket.tri(j,j+2,j+1)
				else:bucket.tri(j,j+1,j+2)

func beam(a:Vector3,b:Vector3,w:float,d:float,tint:String,id:=METAL,edge:=.0):
	align((a+b)*.5,b-a)
	box(0.,0.,0.,w,a.distance_to(b),d,tint,id,edge)
	pop()

# Radius and axial height pairs turn a closed profile about +Y. Profile
# order travels from the base up the outside. Each returned lip has its
# own normals, including the inside of glass shades and optical collars.
func lathe(x:float,y:float,z:float,profile:Array,tint:String,id:=METAL,count:=24,caps:=true):
	var bucket:=_surface(id)
	var tone:=Color(tint)
	var center:=frame*Vector3(x,y,z)
	var up:=frame.basis.y
	var rays:=PackedVector3Array()
	for i in count:
		var angle:=TAU*i/count
		rays.append(frame.basis.x*cos(angle)+frame.basis.z*sin(angle))
	for j in range(1,profile.size()):
		var a:Vector2=profile[j-1]
		var b:Vector2=profile[j]
		var tangent:=(b-a).normalized()
		var offset:=bucket.points.size()
		for i in count:
			var normal:=rays[i]*tangent.y-up*tangent.x
			bucket.vert(center+rays[i]*a.x+up*a.y,normal,tone)
			bucket.vert(center+rays[i]*b.x+up*b.y,normal,tone)
			var from:=offset+i*2
			var next:=offset+((i+1)%count)*2
			bucket.tri(from,next,next+1)
			bucket.tri(from,next+1,from+1)
	if not caps:return
	for side in SIDES:
		var tip:Vector2=profile.front() if side<0. else profile.back()
		var j:=bucket.points.size()
		var normal:=up*side
		var at:=center+up*tip.y
		bucket.vert(at,normal,tone)
		for i in count:
			bucket.vert(at+rays[i]*tip.x,normal,tone)
			if side>0.:bucket.tri(j,j+1+i,j+1+(i+1)%count)
			else:bucket.tri(j,j+1+(i+1)%count,j+1+i)

func post(x:float,y:float,z:float,r:float,h:float,tint:String,id:=METAL,count:=16,upper:=-1.):
	lathe(x,y,z,[Vector2(r,0.),Vector2(upper if upper>0. else r,h)],tint,id,count)

func pipe(a:Vector3,b:Vector3,radius:float,tint:String,id:=METAL,count:=10):
	align(a,b-a)
	post(0.,0.,0.,radius,a.distance_to(b),tint,id,count)
	pop()

func ring(x:float,y:float,z:float,r:float,w:float,h:float,tint:String,id:=METAL,count:=24):
	lathe(x,y,z,[Vector2(r,0.),Vector2(r,h),Vector2(r-w,h),Vector2(r-w,0.),Vector2(r,0.)],tint,id,count,false)

func rivet(x:float,y:float,z:float,r:=.011,tint:=BRONZE):
	push(x,y,z,0.,PI*.5)
	post(0.,0.,0.,r,r*.619,tint,BRASS,8,r*.723)
	box(0.,r*.614,0.,r*.883,.001,r*.189,IRON,INK)
	pop()

func hose(states:Array,r:float,tint:String,id:=BLACK,steps:=4,n:=8):
	var batch:=_surface(id)
	var samples:=PackedVector3Array()
	for i in states.size()-1:
		var p:Vector3=states[i]
		for j in steps:
			samples.append(p.cubic_interpolate(states[i+1],states[maxi(0,i-1)],states[mini(i+2,states.size()-1)],float(j)/steps))
	samples.append(states.back())
	var ref:=UP
	for i in samples.size():
		var along:=(samples[mini(i+1,samples.size()-1)]-samples[maxi(0,i-1)]).normalized()
		if absf(along.dot(ref))>.993:ref=RIGHT if absf(along.dot(RIGHT))<.96 else BACK
		ref=ref.slide(along).normalized()
		var axis:=ref.cross(along)
		var at:=batch.points.size()
		for j in n:
			var u:=TAU*j/n
			var dir:=ref*cos(u)+axis*sin(u)
			batch.vert(frame*(samples[i]+dir*r),frame.basis*dir,Color(tint))
			if i:
				var a:=at+j
				var b:=at+(j+1)%n
				batch.tri(a-n,b-n,b)
				batch.tri(a-n,b,a)

func signboard(x:float,y:float,z:float,width:float,h:float,title:String,paper:=BOTTLE,ink:=MILK,scale:=.506):
	box(x,y,z,width,h,.033,DEEP,PAINT,.009)
	box(x,y,z+.014,width-.014,h-.014,.019,BRONZE,BRASS,.005)
	box(x,y,z+.021,width-.028,h-.028,.009,paper,PAINT,.004)
	for u in SIDES:rivet(x+u*(width*.5-.041),y,z+.024,.0091)
	var height:=minf(h*scale,(width-.139)*1.444/maxf(2.,title.length()))
	stamp(x,y+.004,z+.029,title,height,ink)

func handle(x:float,y:float,z:float,length:float):
	for u in SIDES:
		pipe(Vector3(x+u*(length*.5-.025),y,z),Vector3(x+u*(length*.5-.025),y,z+.037),.0084,BRONZE,BRASS,8)
	pipe(Vector3(x-length*.5,y,z+.036),Vector3(x+length*.5,y,z+.036),.0108,GOLD,BRASS,12)
