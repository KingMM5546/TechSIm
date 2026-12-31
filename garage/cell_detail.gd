extends "res://bench/neighborhood/kit.gd"
## Industrial fittings for the precision and twin stations. Every casting is
## modelled in the same centimetres as the bench stock, then mounted in metres.
## The fixture is a keyed nest. The customer's device stays in its reserved
## bay and the station never creates, moves or modifies inventory.
const Catalog=preload("res://shop/catalog.gd")
const Profile=preload("res://bench/seam_profile.gd")
const Enclosure=preload("res://bench/neighborhood/enclosures.gd")
const Arc=preload("res://bench/controller.gd")
const Hardware=preload("res://bench/hardware.gd")
const SIDES:=[-1.,1.]
const MODE:=[["POWER","RUN","HOLD"],["OPEN","SEAT","REPAIR"]]
const OLD:={"pad":"dbc49c","pc":"899b9c","console":"ddd0aa","tv":"83aca3"}
const BRONZE:="c68b46"
const PAINT:="214543"
const TRIM:="899793"
const IRON:="344346"
const PAD:="162325"
const CARBON:="182329"
const LOOM_STEPS:=10
const CLOSED_Z:=-.132
const FRAME_Y:=1.982
const PANEL_X:=1.023
const IVORY:="ded9bc"

var mounted:=false
var selected:=""
var tool:MeshInstance3D
var jaws:=[]
var telltales:={}
var loom:MultiMesh
var jaw_target:=28.16
var opening:=28.16
var _idle:=false

func _piece(parent:Node3D,id:String,build:Callable,at:=Vector3.ZERO,front:=false)->MeshInstance3D:
	var item:=part(parent,"station_"+id,build)
	item.position=at
	item.scale=Vector3.ONE*.01
	if front:item.rotation.x=PI*.5
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for tag in item.get_children():
		if tag is Label3D:tag.shaded=false
	return item

func _mount(fit):
	mounted=true
	var base:MeshInstance3D=fit.parts.Base
	for i in 2:
		var x:float=PANEL_X*SIDES[i]
		_piece(base,"pilot"+str(i),_panel.bind(i),Vector3(x,FRAME_Y,CLOSED_Z),true)
		for j in 3:
			var label:String=MODE[i][j]
			var amber:=label=="HOLD"
			var p:=Vector3(x-.129,FRAME_Y+.105*(1-j),CLOSED_Z+.029)
			telltales[label]=_piece(base,"yellow" if amber else "teal",_lit.bind(amber),p,true)
	var pallet:MeshInstance3D=fit.parts.Pallet
	# The original preview board and sled form one mesh. Keep the existing
	# carriage transform and its authored stroke. Change only this instance.
	pallet.layers=0
	pallet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_piece(pallet,"sled",_base)
	for side in SIDES:
		var guide:=_piece(pallet,"lock",_jaw)
		guide.rotation.y=PI if side<0. else 0.
		jaws.append(guide)
	_piece(fit.parts.Reader,"head",_scanner,Vector3(0.,0.,.297),true)
	_piece(fit.parts.Bridge,"crossfeed",_bridge)
	for arm in fit.booths:
		var side:float=arm.side
		_piece(arm.base,"motorL" if side<0. else "motorR",_motor_trim.bind(side))
		_piece(arm.Upper,"axis1",_link.bind(false),Vector3(0.,0.,.093),true)
		_piece(arm.Lower,"axis2",_link.bind(true),Vector3(0.,0.,.074),true)
		_piece(arm.Gripper,"toolL" if side<0. else "toolR",_gripper.bind(side),Vector3(0.,-.117,.061),true)
	_loom(base)

func show_job(fit,data:Dictionary):
	if fit.tier<2:return
	if not mounted:_mount(fit)
	var label:String=data.get("machine_label","")
	var mode:=label.get_slice(" ",0)
	var serial:=label.get_slice("#",1).to_int() if "#" in label else -1
	var kind:=""
	for ticket in data.get("jobs",[]):
		if ticket.get("serial",-2)==serial:
			if ticket.get("kind","") in Catalog.MODEL:kind=ticket.kind
			break
	for name3 in telltales:
		var lit:bool=name3=="POWER" or name3==mode or (name3=="RUN" and fit.active) or (name3=="HOLD" and mode=="PAUSED")
		telltales[name3].visible=lit
	if selected==kind:return
	if tool:
		tool.free()
		tool=null
	selected=kind
	jaw_target=28.16
	if selected!="":
		var outline:=Profile.new(selected)
		var dims:=outline.extent
		var angle:=0.
		if dims.y>dims.x:
			dims=Vector2(dims.y,dims.x)
			angle=PI*.5
		var k:=minf(23.32/dims.x,13.36/dims.y)
		jaw_target=1.978+dims.x*k
		tool=_piece(fit.parts.Pallet,"adapter_"+kind,_adapter.bind(outline,k,angle,jaw_target))
	# Open instantly on an exchange if required. Only the inward stroke
	# is eased, so a newly fitted large nest never crosses the carriage.
	opening=maxf(opening,jaw_target)

func advance(fit,dt:float):
	if not mounted:return
	opening=move_toward(opening,jaw_target,dt*25.) if fit.moving else jaw_target
	for i in jaws.size():jaws[i].position.x=opening*.01*SIDES[i]
	loom.visible_instance_count=loom.instance_count if fit.tier==3 else 0
	if fit.tier!=3:
		_idle=false
		return
	if _idle and fit.power==0.:return
	_idle=fit.power==0.
	for i in 2:_cable(fit.booths[i],i)

func _panel(side:int):
	# Pressed fascia sits in the existing recess and masks the old test grid.
	slab(0.,0.,43.14,43.871,IRON,-.27,2.49,2.415,METAL)
	bezel(0.,0.,42.821,43.5,2.266,.559,1.978,.628,TRIM)
	slab(0.,0.,41.515,42.154,PAINT,2.137,.261,1.612)
	for i in 3:
		var z:=10.5*(i-1)
		slab(0.,z,36.447,9.149,PAD,2.376,.176,1.801,SOFT)
		bezel(0.,z,36.433,9.121,1.764,.204,2.442,.176,"516560")
		disk(-12.9,z,3.095,"12191a",2.521,.19,SOFT,28)
		band(-12.9,z,2.928,.487,"a7956c",2.669,.173,METAL,32)
		disk(-12.9,z,2.365,"31433e",2.692,.178,GLASS,28)
		mark(3.311,z,2.699,MODE[side][i],4.216,IVORY)
	for u in SIDES:
		for v in SIDES:_rivet(u*18.452,v*18.29,2.41,.923)
		slab(0.,18.14*u,17.173,.397,"7b8c7a",2.398,.137,.188,METAL)

func _lit(amber:bool):
	disk(0.,0.,2.342,"de8738" if amber else "409a88",-.102,.122,LAMP,24)
	disk(0.,0.,1.986,"ffc367" if amber else "86ffe1",.019,.119,LAMP,24,1.883)
	disk(-.688,-.683,.49,"f9e9b6",.131,.032,LAMP,14)

func _rivet(x:float,z:float,y:float,r:float):
	disk(x,z,r,"707976",y,.135,METAL,16)
	disk(x,z,r*.537,CARBON,y+.129,.046,SOFT,6)

func _base():
	# The nominal 659 x 387 mm carriage sits between the two travel rails.
	slab(0.,0.,65.82,38.57,PAD,-.088,.924,1.203,SOFT)
	slab(0.,0.,65.561,38.448,IRON,.554,1.791,1.177,METAL)
	bezel(0.,0.,65.347,38.201,1.117,.41,2.216,.297,TRIM)
	slab(0.,0.,63.81,36.654,"526461",2.208,.401,.783,METAL)
	for side in SIDES:
		slab(0.,side*9.67,62.882,2.797,PAD,2.603,.208,.599,SOFT)
		slab(0.,side*9.67,61.925,.704,TRIM,2.753,.238,.286,METAL)
		for i in 31:
			var x:float=1.928*(i-15)
			slab(x,side*16.89,.177,1.433 if i%5==0 else .782,IVORY,2.621,.089,0.,INK)
		for u in SIDES:_rivet(u*30.917,side*16.863,2.614,.668)
	for j in range(-1,2):
		for i in range(-5,6):
			disk(5.072*i,j*5.121,.557,PAD,2.603,.096,SOFT,12)
			disk(5.072*i,j*5.121,.248,"7d887c",2.689,.106,METAL,10)
	bezel(0.,0.,12.805,6.787,.224,.213,2.711,.122,"8d9c86")
	slab(0.,0.,12.331,6.325,"273637",2.619,.244,.296,SOFT)
	band(0.,0.,1.681,.196,"aaaf99",2.812,.119,METAL,28)
	for u in SIDES:
		line(u*.791,0.,u*4.572,0.,.121,"bebdaa",2.872,.073)
		line(0.,u*.791,0.,u*2.358,.121,"bebdaa",2.874,.073)

func _jaw():
	slab(2.033,0.,3.942,29.252,PAD,2.674,.721,.459,SOFT)
	slab(2.039,0.,3.847,27.574,"af7a43",3.128,1.378,.623,METAL)
	slab(.412,0.,.825,25.753,"282e30",3.218,2.513,.218,SOFT)
	for i in 15:
		slab(.416,1.577*(i-7),.659,.334,"54554f",5.703,.146,0.,SOFT)
	for u in SIDES:
		var z:float=u*9.67
		disk(2.29,z,1.379,IRON,4.421,.569,METAL,24)
		disk(2.29,z,1.14,"eca84b",4.897,.897,RESIN,24,1.024)
		disk(2.29,z,.595,PAD,5.772,.07,SOFT,6)
		line(2.296,z+.678*u,2.296,z+1.112*u,.173,CREAM,5.779,.098)
	for i in 3:slab(2.34,(i-1)*1.296,1.956,.564,"75462c",4.498,.198,.161)

func _adapter(outline:Profile,k:float,angle:float,span:float):
	var kind:=outline.kind
	var paint:String=OLD[kind] if kind in OLD else Enclosure.CASE[kind][1]
	slab(0.,0.,2.*span,30.832,"273a3b",2.972,1.479,1.463,SOFT)
	bezel(0.,0.,2.*span-.243,30.593,1.377,.281,4.338,.273,TRIM)
	# A removable urethane insert cut to the same rim as the repair pick.
	# The four guide bushings share the actual screw coordinates.
	var loop:=PackedVector2Array()
	for i in range(0,outline.rim.size(),4):
		loop.append(outline.rim[i].rotated(angle)*k)
	var faces:=Geometry2D.triangulate_polygon(loop)
	var top:=_bucket(RESIN)
	var offset:=top.points.size()
	var tint:=Color(paint).darkened(.19)
	var edge:=[]
	for p in loop:
		var v:=Vector3(p.x,5.116,p.y)
		top.vert(v,Vector3.UP,tint)
		edge.append(v)
	for i in range(0,faces.size(),3):
		top.tri(offset+faces[i],offset+faces[i+1],offset+faces[i+2])
	for j in loop.size():
		var a:Vector3=edge[j]
		var b:Vector3=edge[(j+1)%loop.size()]
		var n:=Vector3.UP.cross(b-a).normalized()
		top.quad(a-Vector3.UP*.711,b-Vector3.UP*.711,b,a,n,tint.darkened(.266))
	edge.append(edge[0])
	wire(edge,.194,"c8b692",METAL,1,6)
	var seats:=[]
	if kind=="pad":seats=Arc.HOLES
	else:
		var studs:Vector3=Hardware.SCREWS[kind]
		for x in [-studs.x,studs.x]:
			for z in [studs.y,studs.z]:seats.append(Vector2(x,z))
	for at:Vector2 in seats:
		var pos:=at.rotated(angle)*k
		disk(pos.x,pos.y,.818,"162529",5.08,.271,SOFT,16)
		band(pos.x,pos.y,.673,.251,"e3b575",5.186,.495,METAL,20)
		disk(pos.x,pos.y,.335,VOID,5.214,.197,SOFT,16)
	# Small keepers line up with the actual pick catches. Skip a keeper
	# where the screw guide already occupies that piece of the rim.
	for tooth in outline.clips:
		var index:=roundi(float(tooth)/Profile.UNIT)%Profile.SAMPLES
		var point:Vector2=outline.rim[index].rotated(angle)*k
		var occupied:=false
		for at:Vector2 in seats:
			if point.distance_to(at.rotated(angle)*k)<2.144:occupied=true
		if occupied:continue
		var edge_dir:=outline.rim[(index+1)%Profile.SAMPLES]-outline.rim[(index-1+Profile.SAMPLES)%Profile.SAMPLES]
		push(point.x,point.y,5.069,-edge_dir.rotated(angle).angle())
		slab(0.,-.333,2.074,1.272,PAD,-.648,.821,.242,SOFT)
		slab(0.,-.052,1.637,1.39,TRIM,.132,.457,.184,METAL)
		slab(0.,.559,1.474,.383,"d5a051",.499,.239,.155,METAL)
		pop()
	var model:String=Catalog.MODEL[kind]
	var width:=minf(20.612,span*.967)
	# Tilt the interchangeable gauge name toward the standing technician.
	push(0.,-.873,5.097,.0,.154)
	slab(0.,0.,width,5.246,CARBON,-.457,.932,.586,SOFT)
	bezel(0.,0.,width-.118,5.151,.535,.094,.445,.119,"978460")
	mark(0.,0.,.572,model,minf(3.066,width*1.279/model.length()),CREAM)
	pop()
	for side in SIDES:
		slab((span-1.024)*side,0.,.334,19.815,"aa996b",4.446,.105,.132,METAL)

func _scanner():
	bezel(0.,0.,28.816,24.981,1.749,.489,-.392,.776,"cd9852")
	for u in SIDES:
		for v in SIDES:_rivet(u*12.433,v*10.32,.011,.626)
	slab(0.,6.037,20.11,6.479,"82391e",-.074,.391,.752)
	for i in 9:slab((i-4)*1.914,6.037,.749,3.562,"2d2a25",.307,.281,.346,SOFT)
	# Protective front lip and two rings on the optical head.
	push(0.,11.917,-18.1,0.,-PI*.5)
	band(0.,0.,9.041,.619,"485252",-10.362,4.175,METAL,32)
	band(0.,0.,9.287,.767,BRONZE,-9.547,.677,METAL,32)
	band(0.,0.,9.002,.423,"233133",-5.758,1.411,SOFT,32)
	pop()

func _bridge():
	for side in SIDES:
		var x:float=side*120.99
		push(x,27.426,0.,0.,PI*.5)
		bezel(0.,0.,22.823,15.713,1.689,.415,-.141,.785,"a96732")
		for u in SIDES:_rivet(u*9.537,-.139,.485,.71)
		pop()

func _motor_trim(side:float):
	# Wide protective cup. Its rolled edge contains both sides of the
	# shoulder bearing over the full tilt, including a folded arm.
	disk(0.,0.,18.924,"ded4b6",15.998,8.928,RESIN,56,18.848)
	band(0.,0.,18.928,.334,"989a88",23.564,.324,METAL,56)
	# Two diameters of rubber strain relief with a brass compression nut.
	push(16.37*side,5.875,17.834,0.,0.,-PI*.5*side)
	disk(0.,0.,2.311,"a98455",0.,3.495,METAL,6)
	disk(0.,0.,1.95,PAD,3.211,2.73,SOFT,16,1.581)
	for i in 3:band(0.,0.,1.998-i*.11,.261,IRON,3.634+i*.686,.286,METAL,20)
	pop()
	# Bearing flange, captive fasteners, indexed lower turntable.
	band(0.,0.,21.637,1.178,TRIM,3.982,.83,METAL,48)
	band(0.,0.,18.921,.667,IRON,5.182,6.936,METAL,48)
	band(0.,0.,19.19,.772,"a37649",10.451,.789,METAL,48)
	for i in 12:
		var a:=TAU*i/12.
		_rivet(sin(a)*19.754,cos(a)*19.754,4.197,.539)
	for i in 23:
		push(0.,0.,0.,(i-11)*.1071)
		slab(0.,19.076,.221,.254,"acb6a8",7.581,2.241 if i%4==3 else 1.367,0.,INK)
		pop()

func _link(small:bool):
	# This cover sits proud of each forearm with a window for its existing
	# light strip. Coaxial retainers stay centred as the elbow pivots.
	var r:=8.717 if small else 10.908
	var offset:=3.014 if small else 3.484
	bezel(0.,-32.6,9.856 if small else 12.263,42.567,1.157,.473,-.493,.826,"8f988b")
	for u in SIDES:
		for v in SIDES:_rivet((3.672 if small else 4.628)*u,-32.6+v*18.431,.096,.487)
	disk(0.,0.,r,"ae6d31",offset-.849,1.179,METAL,32)
	band(0.,0.,r,.569,"e1bf78",offset+.176,.416,METAL,32)
	disk(0.,0.,r*.821,CARBON,offset+.287,.733,SOFT,32)
	band(0.,0.,r*.608,.359,TRIM,offset+.954,.378,METAL,28)
	disk(0.,0.,r*.483,"98a39d",offset+.936,.833,METAL,28,r*.406)
	disk(0.,0.,r*.218,IRON,offset+1.741,.169,SOFT,6)
	for i in 6:
		var a:=TAU*i/6.
		_rivet(r*.716*sin(a),r*.716*cos(a),offset+.984,r*.052)

func _gripper(side:float):
	slab(0.,0.,12.611,4.713,CARBON,-.204,.657,.883)
	for u in SIDES:_rivet(u*5.122,0.,.428,.424)
	mark(0.,0.,.529,"A   01" if side<0. else "B   02",2.313,CREAM)
	push(0.,-.141,-6.1,0.,-PI*.5)
	band(0.,0.,8.392,.706,"4e6461",10.186,1.297,METAL,28)
	band(0.,0.,8.476,.439,"bc8549",10.754,.599,METAL,28)
	pop()

func _loom(root:Node3D):
	var nodes:=MultiMeshInstance3D.new()
	nodes.name="Moving harness"
	root.add_child(nodes)
	nodes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loom=MultiMesh.new()
	loom.transform_format=MultiMesh.TRANSFORM_3D
	loom.use_colors=true
	var sleeve:=CylinderMesh.new()
	sleeve.top_radius=1.
	sleeve.bottom_radius=1.
	sleeve.height=1.
	sleeve.radial_segments=8
	sleeve.rings=0
	var mat:=StandardMaterial3D.new()
	mat.roughness=.619
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	sleeve.material=mat
	loom.mesh=sleeve
	loom.instance_count=2*2*3*LOOM_STEPS
	for i in loom.instance_count:
		loom.set_instance_color(i,Color("312f2b" if i%2==0 else "ce8b46"))
	nodes.multimesh=loom

func _cable(arm:Dictionary,index:int):
	# The elbow and tool centre follow the production IK, not an independent
	# animation clock. Route service loops on the outside of each main link.
	var origin:Vector3=arm.base.position
	var s:float=arm.side
	var a:=origin+Vector3(s*.222,.17834,.05875)
	var e:Vector3=origin+arm.Lower.position
	var b:=e+Vector3(s*.081,0.,.113)
	var c:=e+Vector3(-s*.073,.154,.106)
	# Fixed cable gland on the wrist collar. The fingers turn below it.
	var d:Vector3=origin+arm.Gripper.position+Vector3(s*.042,.029,.042)
	var cursor:=index*3*2*LOOM_STEPS
	# Return the supply line towards the wall before it rises past the can.
	_span(cursor,a,a+Vector3(s*.167,.198,-.085),b+Vector3(s*.02,-.216,.046),b)
	_span(cursor+2*LOOM_STEPS,b,b+Vector3(.0,.123,.007),c+Vector3(.111*s,.024,.008),c)
	_span(cursor+4*LOOM_STEPS,c,c+Vector3(-s*.201,-.067,.022),d+Vector3(-.021*s,.206,.102),d)

func _span(start:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	var p:=a
	for i in LOOM_STEPS:
		var q:=a.bezier_interpolate(b,c,d,(i+1.)/LOOM_STEPS)
		var delta:=q-p
		var look:=Basis(Quaternion(Vector3.UP,delta.normalized()))
		for j in 2:
			var r:=.0117 if j==0 else .006
			var size:=Vector3(r,delta.length()+.004,r)
			var at:=(q+p)*.5+Vector3.BACK*(.017*j)
			loom.set_instance_transform(start+i*2+j,Transform3D(look*Basis.from_scale(size),at))
		p=q
