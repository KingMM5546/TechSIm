extends "res://locations/joinery.gd"
## Lacquered shades, open filament drops and two strings of tungsten lamps at
## the mezzanine. Glare is depth-tested in the same view as the lit geometry.
const GLOW=preload("res://locations/filament.gdshader")
const COPPER:="b5713f"
const GILT:="fab563"
const FLAME:="ffe5a1"
const PEAR:="ffd88a"
static var glow:ShaderMaterial

func build(room):
	var plan:Plan=room.plan
	var id:String=Plan.NAMES[plan.index]
	var rig:=group(room,"Task lights")
	if not glow:
		glow=ShaderMaterial.new()
		glow.shader=GLOW
	install(rig,"Lamps at "+id,_wiring.bind(plan.works))
	for v in SIDES:_glare(rig,Vector3(-4.951,2.248,v*1.436),.613)
	practical(rig,Vector3(-3.834,2.48,-.17),4.113,1.02,"ffdc9f",1.43)
	practical(rig,Vector3(-4.053,2.087,3.07),2.249,.687,"ffc36e",1.207)
	practical(rig,Vector3(-4.379,2.237,-2.623),2.72,.744,"ffc679",1.3)
	if not plan.works:
		for u in SIDES:
			_glare(rig,Vector3(-6.037,2.164,3.456*u),.917)
			practical(rig,Vector3(-6.118,2.119,3.456*u),2.825,1.041,"ffb453",1.258)
		for x in [-2.269,.075,2.429]:
			_glare(rig,Vector3(x,2.737,.088),.749)
			practical(rig,Vector3(x,2.546,.088),3.685,.78,"ffc88b",1.33)
		_glare(rig,Vector3(-2.273,2.492,3.073),.511)
		practical(rig,Vector3(-1.777,2.334,3.166),2.61,1.136,"ffcc84",.944)
		practical(rig,Vector3(2.583,2.363,2.818),2.581,.817,"ffcd84",1.221)
		practical(rig,Vector3(2.742,1.891,-1.02),2.986,.792,"dbf3ec",1.133)
		practical(rig,Vector3(-3.274,1.992,-3.399),1.939,.432,"ffbd6b",1.101)
		return
	for x in [-2.819,1.678,6.109,10.528,14.842]:
		var z:=.263 if x<4. else -1.356
		_glare(rig,Vector3(x,3.632,z),.89)
		practical(rig,Vector3(x,3.466,z),5.327,1.473,"ffcc8b",1.197)
		if x>4.:
			_glare(rig,Vector3(x,3.568,2.607),.89)
			practical(rig,Vector3(x,2.747,2.684),4.562,.877,"ffe7bf",1.274)
			practical(rig,Vector3(x,2.575,-5.235),3.994,.779,"cdf3f1",1.21)
			practical(rig,Vector3(x,2.455,5.873),3.14,.728,"ffbb62",1.347)
		else:
			practical(rig,Vector3(x,2.723,-4.724),4.918,.877,"ffdb9d",1.031)
			practical(rig,Vector3(x,2.693,4.165),3.743,.914,"fdbd76",1.115)
	for i in 4:
		var x:float=3.37+3.872*i
		_glare(rig,Vector3(x,5.483,6.368),.976)
		practical(rig,Vector3(x,5.363,6.317),4.967,1.394,"ffa954",1.101)
	for i in 21:
		var pt:=_arc(i)
		_glare(rig,pt-Vector3.UP*.103,.355)
	for side in SIDES:
		practical(rig,Vector3(-5.942,2.597,side*3.499),2.93,.921,"ffae51",1.204)
		_glare(rig,Vector3(-6.186,2.586,side*3.451),.54)

func _glare(parent:Node3D,at:Vector3,d:float):
	var light:=MeshInstance3D.new()
	var plate:=QuadMesh.new()
	plate.size=Vector2.ONE*d
	plate.material=glow
	light.mesh=plate
	light.name="Amber spill"
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position=at
	light.extra_cull_margin=.22
	parent.add_child(light)

func _wiring(works:bool):
	for v in SIDES:
		_drop(-4.951,2.248,v*1.436,5.757 if works else 3.511,false)
		if works:
			var z:=v*3.451
			hose([Vector3(-5.652,2.756,z),Vector3(-5.788,2.807,z),Vector3(-6.121,2.896,z),
				Vector3(-6.193,2.836,z),Vector3(-6.186,2.667,z)],.021,IRON,METAL,5,12)
			_drop(-6.186,2.586,z,2.848,false)
	if not works:
		for x in [-2.269,.075,2.429]:_drop(x,2.737,.088,3.514,false)
		_drop(-2.273,2.492,3.073,3.482,true)
		return
	for x in [-2.819,1.678,6.109,10.528,14.842]:
		_drop(x,3.632,.263 if x<4. else -1.356,6.064,true)
		if x>4.:_drop(x,3.568,2.607,6.064,true)
	for i in 4:_drop(3.37+3.872*i,5.483,6.368,6.159,true)
	for i in 21:
		var pt:=_arc(i)
		if i:pipe(_arc(i-1),pt,.009,IRON,BLACK,6)
		post(pt.x,pt.y-.073,pt.z,.027,.083,"523622",BRASS,8)
		lathe(pt.x,pt.y-.108,pt.z,[Vector2(.017,-.037),Vector2(.04,-.022),Vector2(.041,.007),Vector2(.021,.041)],FLAME,LIGHT,10)
	for j in 6:
		var t:=_arc(j*4)
		pipe(t,Vector3(t.x,5.983,t.z),.007,COAL,BLACK,6)

func _arc(i:int)->Vector3:
	var x:=1.727+.746*i
	var depth:=sin((i%4)*PI*.25)
	return Vector3(x,5.456-depth*.333,4.591-.037*depth)

func _drop(x:float,y:float,z:float,ymax:float,wide:bool):
	push(x,y,z)
	post(0.,.142,0.,.011,ymax-y-.143,IRON,BLACK,8)
	post(0.,ymax-y-.049,0.,.074,.053,IRON,METAL,14)
	post(0.,.061,0.,.047,.164,BRONZE,BRASS,16,.031)
	for i in 4:post(0.,.074+i*.013,0.,.051,.009,"9b6136",BRASS,16)
	if wide:
		lathe(0.,0.,0.,[Vector2(.264,-.037),Vector2(.282,-.033),Vector2(.283,-.016),Vector2(.174,.075),
			Vector2(.117,.147),Vector2(.071,.158)],BOTTLE,METAL,32,false)
		lathe(0.,0.,0.,[Vector2(.063,.137),Vector2(.166,.067),Vector2(.268,-.034)],"ffca76",LIGHT,28,false)
		ring(0.,-.046,0.,.289,.023,.022,BRONZE,BRASS,36)
	else:
		lathe(0.,0.,0.,[Vector2(.151,.043),Vector2(.153,.058),Vector2(.091,.091),Vector2(.062,.157)],COPPER,BRASS,24,false)
		ring(0.,.037,0.,.153,.013,.019,GILT,BRASS,26)
		# The fluted cage exposes the bulb but protects it from knocks.
		for i in 6:
			var a:=TAU*i/6.
			hose([Vector3(.084*cos(a),.059,.084*sin(a)),Vector3(.087*cos(a),-.046,.087*sin(a)),Vector3(.057*cos(a),-.133,.057*sin(a))],.0034,BRONZE,BRASS,3,5)
		ring(.0,-.139,.0,.061,.008,.014,BRONZE,BRASS,18)
	lathe(0.,0.,0.,[Vector2(.023,-.086),Vector2(.048,-.062),Vector2(.052,-.026),Vector2(.033,.034),Vector2(.027,.083)],FLAME,LIGHT,18)
	pop()
