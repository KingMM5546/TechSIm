extends Node3D
## A read-only display of funded Fix Club sessions. Dimensions are metres.
## Local +Z faces the aisle. Only installed sections take crosshair hits.
const AT:=Vector3(-4.13,2.205,4.401)
const OAK:="d5a989"
const INK:="132925"
const ENAMEL:="29645c"
const BRASS:="d59b51"
const HONEY:="ffcf77"
const BONE:="fff0ce"
const WELL:="152321"
const MINT:="8ce8c5"
const WING:=.605

var stage:int
var faces:Array[AABB]=[]
var plate:Label3D
var tally:Label3D
var marks:Array[MeshInstance3D]=[]
# One indexed surface per material, shared with the workshop. All pieces
# have a planar front and a shallow rim, so flat normals come directly from
# the face. There is no run-time mesh processing once the cabinet is up.
class Finish:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var tangents:=PackedFloat32Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var material:Material
	var span:float

	func _init(surface:Material,metres:float):
		material=surface
		span=metres

	func face(points:PackedVector3Array,col:Color,n:=Vector3.BACK):
		var start:=verts.size()
		var along:=(Vector3.RIGHT if absf(n.x)<.97 else Vector3.BACK).slide(n).normalized()
		var down:=-n.cross(along)
		for p in points:
			verts.append(p)
			norms.append(n)
			tangents.append(along.x)
			tangents.append(along.y)
			tangents.append(along.z)
			tangents.append(-1.)
			uv.append(Vector2(p.dot(along),p.dot(down))/span)
			colors.append(col)
		for i in range(2,points.size()):
			indices.append(start)
			indices.append(start+i-1)
			indices.append(start+i)

	func bake(mesh:ArrayMesh):
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=verts
		data[Mesh.ARRAY_NORMAL]=norms
		data[Mesh.ARRAY_TANGENT]=tangents
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(mesh.get_surface_count()-1,material)

var _oak:Finish
var _alloy:Finish
var _paint:Finish
var _hardware:Node

static func stage_for(record:Variant)->int:
	if not record is Dictionary or not record.get("stage") is int or record.stage not in [1,2,3,4]:
		return 0
	if not record.get("week") is int or not record.get("sessions") is int or not record.get("served") is Array:
		return 0
	return record.stage if record.week>record.sessions and record.stage==mini(record.sessions,4) and record.served.size()<=2 else 0

func install(fit,level:int):
	name="Fix Club"
	stage=level
	position=AT
	rotation.y=PI
	var counter:Mesh=fit.room._original.get_node("Intake and pickup").mesh
	for i in counter.get_surface_count():
		var original:=counter.surface_get_material(i)
		match original.resource_name:
			"oak": _oak=Finish.new(original,1.32)
			"brass": _alloy=Finish.new(original,.42)
			"enamel": _paint=Finish.new(original,.43)
	_hardware=load("res://assets/table/tools.glb").instantiate()
	_core(fit)
	if stage>=2: _precision(fit)
	if stage>=3: _meter(fit)
	if stage>=4: _carry(fit)
	_hardware.free()
	_hardware=null
	var joined:=ArrayMesh.new()
	for batch:Finish in [_paint,_alloy,_oak]: batch.bake(joined)
	var cabinet:=MeshInstance3D.new()
	cabinet.name="Lending cabinet"
	cabinet.mesh=joined
	cabinet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cabinet)
	_paint=null
	_alloy=null
	_oak=null

func show_session(record:Dictionary):
	var count:int=record.sessions
	var n:int=record.served.size()
	var copy:="Week %d   /   %d %s"%[record.week,count,"session" if count==1 else "sessions"]
	if copy!=plate.text:
		plate.text=copy
		plate.pixel_size=minf(.052,1.22/copy.length())/68.
	var progress:="Repairs   %d / 2"%n
	if progress!=tally.text:
		tally.text=progress
		for i in marks.size(): marks[i].visible=i<n

func _hit(fit,x:float,low:float,high:float,width:float)->AABB:
	var p:=Vector3(x,(low+high)*.5,.072)
	var size:=Vector3(width,high-low,.144)
	var region:=AABB(p-size*.5,size)
	faces.append(region)
	# Intercept loose belongings, never the walking capsule.
	fit._case(self,p,size)
	return region

func _section(fit,x:float,low:float,high:float,width:float):
	var region:=_hit(fit,x,low,high,width)
	var p:=region.get_center()
	var size:=region.size
	_panel(x,p.y,.008,width-.07,size.y-.105,.098,"4b2a20",.014)
	_panel(x,p.y,.058,width,size.y,.056,"4b2a20",.028)
	_panel(x,p.y,.067,width-.015,size.y-.015,.012,OAK,.022)
	_panel(x,p.y,.073,width-.044,size.y-.044,.009,BRASS,.015)
	_panel(x,p.y,.078,width-.057,size.y-.057,.008,INK,.012)
	for side in [-1.,1.]:
		for y in [low+.044,high-.044]:
			_pin(x+side*(width*.5-.044),y,.084)

func _core(fit):
	_section(fit,0.,-.48,.503,.76)
	_panel(0.,.387,.083,.623,.143,.008,ENAMEL,.017)
	for side:float in [-1.,1.]:
		_disc(side*.286,.387,.086,.009,HONEY)
	_panel(0.,.296,.102,.728,.019,.047,BRASS)
	_panel(0.,.285,.102,.668,.006,.019,HONEY)
	fit._caption(self,Vector3(0.,.39,.087),"FIX  CLUB",BONE,.102)
	_board(0.,.058,.646,.413,11,6)
	# Dark pockets under the tool clips give the open rack a recessed edge.
	_panel(-.124,.14,.085,.026,.209,.002,"452719",.011)
	_panel(-.124,-.016,.085,.08,.23,.002,"4a2819",.033)
	_disc(.126,-.039,.085,.069,"4a2819",22)
	_paint.face(PackedVector3Array([Vector3(.057,-.039,.085),Vector3(.126,.201,.085),Vector3(.195,-.039,.085)]),Color("4a2819"))
	_tool("Driver",-.124,.237,.111,.034)
	_tool("Pick",.126,.194,.111,.042)
	for x in [-.124,.126]:
		_clip(x,.049)
	_panel(0.,-.176,.131,.727,.028,.057,OAK,.005)
	_panel(0.,-.169,.134,.719,.004,.006,BRASS)
	_panel(0.,-.314,.094,.647,.219,.019,WELL,.014)
	_panel(0.,-.264,.1,.636,.093,.01,"44351e",.009)
	plate=fit._caption(self,Vector3(0.,-.262,.106),"",HONEY,.043)
	tally=fit._caption(self,Vector3(-.096,-.364,.102),"",BONE,.055)
	var lens:=SphereMesh.new()
	lens.radial_segments=18
	lens.rings=5
	lens.radius=.023
	lens.height=.046
	var mint:=StandardMaterial3D.new()
	mint.albedo_color=Color(MINT)
	mint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.material=mint
	for i in 2:
		var x:=.159+i*.085
		_disc(x,-.364,.101,.034,BRASS)
		_disc(x,-.364,.103,.029,"374d42")
		var led:=MeshInstance3D.new()
		led.mesh=lens
		led.position=Vector3(x,-.364,.104)
		led.scale.z=.27
		led.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(led)
		marks.append(led)

func _hinges(side:float):
	var x:=.385*side
	for y:float in [.292,-.072]:
		_panel(x,y,.083,.087,.049,.035,BRASS,.004)
		_panel(x,y,.094,.017,.062,.015,HONEY,.004)
		for offset:float in [-.028,.028]:_disc(x+offset,y,.085,.005,"634732",8)

func _precision(fit):
	var x:=-WING
	_hinges(-1.)
	_section(fit,x,-.17,.469,.43)
	_panel(x,.366,.086,.322,.098,.01,ENAMEL,.009)
	fit._caption(self,Vector3(x,.366,.09),"PRECISION",BONE,.048)
	_board(x,.08,.337,.391,6,7)
	_panel(x-.076,.075,.085,.075,.364,.002,"4a2819",.031)
	_tool("Tweezers",x-.076,.248,.105,.032)
	_clip(x-.076,.024)
	_panel(x+.071,.079,.106,.139,.324,.024,WELL,.012)
	for i in 6:
		var y:=.197-i*.047
		_panel(x+.071,y,.112,.121,.031,.012,"343b39",.004)
		_panel(x+.076,y,.12,.09,.017,.01,"b5babc")
		_panel(x+.037,y,.121,.026,.017,.012,HONEY if i%2 else BRASS)
		_panel(x+.116,y,.123,.015,.009,.008,"828a87")
		_panel(x+.076,y,.121,.084,.003,.002,"e2e3d5")
		_panel(x+.061,y,.122,.005,.018,.003,"656656")
	_panel(x,-.137,.126,.374,.018,.056,BRASS)

func _meter(fit):
	var x:=WING
	_hinges(1.)
	_section(fit,x,-.17,.469,.43)
	_panel(x,.366,.086,.322,.098,.01,ENAMEL,.009)
	fit._caption(self,Vector3(x,.366,.09),"ELECTRICAL",BONE,.046)
	_board(x,.08,.337,.391,6,7)
	_panel(x,.121,.085,.218,.305,.004,"4a2819",.027)
	_panel(x,.127,.112,.192,.289,.031,"d7922e",.024)
	_panel(x,.138,.117,.163,.242,.009,WELL,.013)
	_panel(x,.208,.121,.131,.055,.006,"c9dfa4",.004)
	fit._caption(self,Vector3(x,.207,.123),"0.00",INK,.044)
	for i in 11:
		var offset:=Vector2.from_angle(PI*.79-i*.185*PI)*.071
		_disc(x+offset.x,.099+offset.y,.119,.004,"b9c3b6",8)
	_disc(x,.099,.12,.06,"76827a",24)
	_disc(x,.099,.123,.052,"303732",24)
	_panel(x,.1,.13,.02,.077,.01,"adb5a7",.004)
	_disc(x,.126,.132,.005,"ff662c")
	_disc(x,.17,.119,.004,"f0af55")
	for side in [-1.,1.]:
		var color:="ba3024" if side>0. else "121b19"
		var edge:float=x+side*.127
		var jack:float=x+side*.047
		_panel(edge,.17,.106,.009,.113,.008,"d4d3cc")
		_panel(edge,.065,.114,.028,.156,.024,color,.01)
		_disc(jack,.011,.125,.02,"311e1a")
		_disc(jack,.011,.128,.013,color)
		_panel(edge,.103,.117,.041,.009,.011,"3b302c")
		var wire:=PackedVector2Array([Vector2(jack,.016)])
		for step in 13:
			var a:=PI*step/12.
			wire.append(Vector2(x+side*(.087-.04*cos(a)),-.047-.056*sin(a)))
		wire.append(Vector2(edge,-.004))
		_stroke(wire,.128,.012,color)
	_panel(x,-.137,.126,.374,.018,.056,BRASS)

func _carry(fit):
	# Hinged loan cases and a crown join the three original boxes.
	_hit(fit,0.,.494,.556,1.687)
	_hit(fit,0.,-.517,-.47,1.693)
	_hit(fit,0.,.556,.644,.164)
	_panel(0.,.525,.119,1.687,.063,.117,OAK,.012)
	_panel(0.,.534,.122,1.643,.006,.007,HONEY)
	_panel(0.,.498,.12,1.662,.012,.012,BRASS)
	_panel(0.,-.494,.135,1.693,.047,.131,OAK,.009)
	_panel(0.,-.486,.138,1.677,.009,.006,BRASS)
	for x in [-WING,WING]:
		_section(fit,x,-.47,-.18,.43)
		_panel(x,-.239,.099,.121,.065,.019,BRASS,.012)
		_panel(x,-.239,.105,.094,.036,.012,WELL,.006)
		var shell:="ab4826" if x<0. else ENAMEL
		_panel(x,-.347,.131,.337,.171,.052,shell,.018)
		_panel(x,-.32,.133,.337,.01,.014,INK)
		for side:float in [-1.,1.]:
			_panel(x+.103*side,-.328,.137,.041,.059,.014,INK,.005)
			_panel(x+.103*side,-.328,.14,.033,.051,.015,HONEY,.006)
			_panel(x+.103*side,-.32,.142,.033,.005,.005,BRASS)
			_disc(x+.103*side,-.34,.142,.004,"594523",8)
			for i in 3:_panel(x+(.118-i*.019)*side,-.386,.133,.006,.047,.008,INK,.003)
		_wrench(x,shell)
	_disc(0.,.55,.125,.094,BRASS,36)
	_disc(0.,.55,.129,.081,INK,36)
	_disc(0.,.55,.131,.073,"b37429",36)
	var center:=Vector3(0.,.55,.133)
	var last:=center+Vector3.UP*.061
	for i in range(1,11):
		var p:=Vector2.from_angle(PI*.5-i*TAU/10.)*(.029 if i%2 else .061)
		var next:=center+Vector3(p.x,p.y,0.)
		_paint.face(PackedVector3Array([center,last,next]),Color(BONE))
		last=next

func _wrench(x:float,shell:String):
	var ring:=Vector2(x-.043,-.392)
	var jaw:=Vector2(x+.038,-.35)
	var axis:=ring.direction_to(jaw)
	_stroke(PackedVector2Array([ring,jaw]),.134,.018,BONE)
	_disc(ring.x,ring.y,.135,.019,BONE)
	_disc(ring.x,ring.y,.136,.009,shell,6)
	_disc(jaw.x,jaw.y,.135,.026,BONE)
	_stroke(PackedVector2Array([jaw-axis*.006,jaw+axis*.034]),.136,.026,shell)

func _board(x:float,y:float,w:float,h:float,cols:int,rows:int):
	_panel(x,y,.081,w,h,.01,"a88252",.009)
	_panel(x,y,.083,w-.012,h-.012,.007,"cbad8c",.006)
	for col in cols:
		for row in rows:
			_disc(x+w*((col+.5)/cols-.5),y+h*((row+.5)/rows-.5),.084,.006,"322119",7)

func _clip(x:float,y:float):
	for side in [-1.,1.]:
		_panel(x+.043*side,y,.125,.013,.024,.043,BRASS)
	_panel(x,y,.132,.095,.021,.014,HONEY,.005)

func _tool(id:String,x:float,y:float,z:float,factor:float):
	# Share only immutable imported geometry. No inventory or bench nodes.
	var tool:=MeshInstance3D.new()
	tool.name=id
	tool.mesh=(_hardware.find_child(id,true,false) as MeshInstance3D).mesh
	tool.rotation.x=PI*.5
	tool.scale=Vector3.ONE*factor
	tool.position=Vector3(x,y,z)
	tool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tool)

func _pin(x:float,y:float,z:float):
	_disc(x,y,z,.011,BRASS)
	_panel(x,y,z+.001,.013,.003,.001,"674523")

func _panel(x:float,y:float,z:float,w:float,h:float,d:float,hex:String,r:=0.):
	var batch:Finish=_paint
	if hex in [OAK,"4b2a20","a88252","cbad8c"]:batch=_oak
	elif hex in [BRASS,HONEY]:batch=_alloy
	var face:=PackedVector3Array()
	var rim:=PackedVector3Array()
	r=minf(r,minf(w,h)*.49)
	var bevel:=minf(.003,d*.38) if r>=.009 else 0.
	for i in 4:
		var axis:=Vector2.from_angle(PI*.75-i*PI*.5).sign()
		var corner:=Vector2(x,y)+axis*(Vector2(w,h)*.5-Vector2.ONE*r)
		for j in (4 if r else 1):
			var outward:=Vector2.from_angle(PI-i*PI*.5-j*PI/6.)
			var p:=corner+outward*r
			rim.append(Vector3(p.x,p.y,z-bevel))
			p-=outward*bevel
			face.append(Vector3(p.x,p.y,z))
	var depth:=Vector3.FORWARD*(d-bevel)
	var color:=Color(hex)
	batch.face(face,color)
	for i in rim.size():
		var a:=rim[i-1]
		var b:=rim[i]
		if bevel:
			var slope:=(b-a).cross(a-face[i-1]).normalized()
			batch.face(PackedVector3Array([face[i-1],a,b,face[i]]),color.lightened(.08),slope)
		batch.face(PackedVector3Array([a,a+depth,b+depth,b]),color.darkened(.21),(b-a).cross(depth).normalized())

func _disc(x:float,y:float,z:float,r:float,hex:String,sides:=16):
	var face:=PackedVector3Array()
	for i in sides:
		var v:=Vector2.from_angle(-TAU*i/sides)*r
		face.append(Vector3(x+v.x,y+v.y,z))
	var batch:=_alloy if hex in [BRASS,HONEY] else _paint
	batch.face(face,Color(hex))

func _stroke(points:PackedVector2Array,z:float,w:float,hex:String):
	for i in range(1,points.size()):
		var a:=points[i-1]
		var b:=points[i]
		var perp:=-(b-a).orthogonal().normalized()*w*.5
		var ends:=PackedVector3Array()
		for p:Vector2 in [a-perp,a+perp,b+perp,b-perp]: ends.append(Vector3(p.x,p.y,z))
		_paint.face(ends,Color(hex))
		_disc(b.x,b.y,z+.0001,w*.5,hex,8)
