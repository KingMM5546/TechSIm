extends "res://bench/neighborhood/board_layout.gd"
## Reverse-side access uses a common inspection scale. Everything that moves
## keeps its own origin in jig.gd. All fixed copper stays with this laminate.
## One family per signal type, then package name, oscillator and pin count.
const IDENTITY:={
	"pad":["input","HID",12,6], "console":["data","SYS",27,10],
	"pc":["data","IO",25,9], "tv":["video","T22",27,8],
	"radio":["audio","FM",24,4], "mouse":["input","OPT",12,5],
	"router":["data","LAN",25,8], "player":["audio","DRV",16,5],
	"camera":["video","ISP",24,7], "keyboard":["input","KEY",16,10],
	"speaker":["audio","DSP",24,6], "reader":["video","INK",12,5],
	"phone":["data","IF",26,7], "tablet":["video","LCD",24,10],
	"arcade":["input","JOY",16,7], "handheld":["input","PAD",24,9],
	"synth":["audio","DAC",16,8], "laptop":["data","EC",24,6],
	"mini":["data","SYS",25,5], "gpu":["video","VRM",27,9]
}
const CODE=preload("res://shop/catalog.gd")
const TERMINALS:=13
const SPACING:=.504
const TERMINAL_X:=2.312
const SLOT_X:=-4.551
const SLOT_Z:=-.646
const PITCH:=.328
const PAD_COUNT:=22
const PAD_Z:=1.799
const LIP:="baa879"

func build_board(base:Node3D,id:String) -> void:
	part(base,"InspectionB_"+id,_draw.bind(id))

func add_card(base:Node3D) -> void:
	part(base,"ServiceC1",_card)

# The map is printed on the fixed insert, clear of the refit key and of
# the moving board. Its orientation and landmarks match the A-side seats.
const MAP_INK:="bad6bc"
const MAP_DETAIL:="80a695"
const MAP_BRASS:="f5bd66"
const MAP_ORIGIN:=Vector2(.174,-7.232)
const MAP_UNIT:=.03125
const CALLOUT:=Vector2(2.39,-7.232)

func locator(base:Node3D,id:String) -> void:
	part(base,"ServiceMap_"+id,_map.bind(id))

func _map(id:String) -> void:
	push(MAP_ORIGIN.x,MAP_ORIGIN.y,0.,0.,0.,0.,Vector3(MAP_UNIT,1.,MAP_UNIT))
	var p:=_landmarks(id)
	# The gold window denotes the cropped region. Cut the leader through
	# the silhouette with a dark keyline so it also reads at small scale.
	var tail:=Vector2(51.-absf(p.y),p.y)
	var path:=[p,tail,Vector2(51.,0.),Vector2(58.,0.)]
	for i in range(1,path.size()):
		if path[i-1]==path[i]:continue
		_strip(path[i-1],path[i],3.3,.048,Color("142d29"))
		_strip(path[i-1],path[i],1.68,.055,Color(MAP_BRASS))
	_swatch(p.x,p.y,12.,9.,.061,"1a3129")
	_swatch(p.x,p.y,9.5,6.4,.068,MAP_BRASS)
	pop()
	_hoop(CALLOUT.x,CALLOUT.y,.86,.86,.43,.055,.055,MAP_BRASS,8)

# Plotter units keep the engraved outlines independent of the device mesh.
func _case(w:float,h:float,r:=3.) -> void:
	_hoop(0.,0.,w,h,r,2.,.032,MAP_INK,clampi(ceili(r*.4),2,6))

func _panel(x:float,z:float,w:float,h:float,r:=2.) -> void:
	_hoop(x,z,w,h,r,1.45,.038,MAP_DETAIL,2)

func _circle(x:float,z:float,r:float) -> void:
	_hoop(x,z,2.*r,2.*r,r,1.6,.038,MAP_DETAIL,clampi(ceili(r*.5),2,6))

# A single flat ribbon follows each rounded outline. Tiny printed marks
# need no side walls or bevels, even under the magnifier.
func _hoop(x:float,z:float,w:float,d:float,r:float,t:float,y:float,ink:String,steps:int) -> void:
	var batch:=_bucket(INK)
	var normal:=normal_frame.y.normalized()
	var tint:=Color(ink)
	var edge:=Vector3(w*.5-r,0.,d*.5-r)
	var center:=Vector3(x,y,z)
	var a:=frame*(center+Vector3(w*.5,0.,-edge.z))
	var b:=frame*(center+Vector3(w*.5-t,0.,-edge.z))
	for corner in 4:
		var origin:=center+Vector3(edge.x if corner in [0,3] else -edge.x,0.,edge.z if corner<2 else -edge.z)
		for i in range(steps+1):
			var angle:=(corner+float(i)/steps)*PI*.5
			var direction:=Vector3(cos(angle),0.,sin(angle))
			var outside:=frame*(origin+direction*r)
			var inside:=frame*(origin+direction*(r-t))
			if not outside.is_equal_approx(a):batch.quad(a,outside,inside,b,normal,tint)
			a=outside
			b=inside

func _etch(points:Array,col:=MAP_DETAIL,width:=1.6,side:=1.) -> void:
	for i in range(2,points.size(),2):
		_strip(Vector2(side*points[i-2],points[i-1]),Vector2(side*points[i],points[i+1]),width,.039,Color(col))

func _landmarks(id:String) -> Vector2:
	match id:
		"pad":
			for side in [-1.,1.]:
				_etch([0,-14,21,-14,26,-11,31,4,31,15,29,18,24,18,15,7,0,7],MAP_INK,2.,side)
				_etch([11,-15,13,-18,21,-18,22,-15],MAP_INK,2.,side)
				_etch([0,-10,16,-10,20,-6,20,1,17,3,9,3,6,0,0,0],MAP_DETAIL,1.6,side)
				_circle(side*23,9,3.7)
			return Vector2(-6,-5)
		"console":
			_case(48.,37.,7.)
			_circle(-10,1,10)
			_circle(-10,1,3)
			_panel(11,0,13,14)
			for x in range(-12,19,6):_swatch(x,-14.,3.7,3.,.034,MAP_DETAIL)
			return Vector2(11,0)
		"pc":
			_case(33.,38.)
			_panel(-3,-3,20,23)
			_etch([9,-16,9,10])
			_etch([-13,13,2,13])
			for z in [-9,-4,1,6]:_swatch(12.,z,2.,2.6,.034,MAP_DETAIL)
			return Vector2(-3,-4)
		"tv":
			_case(60.,36.)
			_panel(13,-7,24,13)
			_etch([-23,9,-23,-12,-17,-12,-17,6,-9,6,-9,-12,-4,-12,-4,11])
			_etch([6,1,6,11,23,11])
			return Vector2(14,-7)
		"radio":
			_case(61.,35.)
			_circle(-15,0,10)
			_circle(15,0,5)
			_etch([3,-9,7,-12,24,-12])
			_panel(14,10,20,5)
			return Vector2(2,0)
		"mouse":
			push(0.,0.,0.,0.,0.,0.,Vector3(.68,1.,1.))
			_hoop(0.,0.,38.,38.,19.,2.4,.032,MAP_INK,8)
			pop()
			_panel(0,-10,6,9)
			for x in [-6.,6.]:_swatch(x,-6.,2.2,6.,.034,MAP_DETAIL)
			return Vector2(0,5)
		"router":
			_case(56.,36.,4.)
			for side in [-1.,1.]:
				_panel(side*18,-10,11,5)
				_panel(side*15,6,8,9)
			_panel(0,1,17,13)
			return Vector2(0,1)
		"player":
			_case(29.,38.)
			for x in [-6.,6.]:_circle(x,-9,4.5)
			_circle(-6,7,5.)
			_etch([-2,12,9,12])
			return Vector2(5,3)
		"camera":
			_case(59.,36.,4.)
			_panel(-9,1,17,15)
			_etch([9,-9,9,10])
			for x in [14,19,24]:_swatch(x,-9,2.7,3.,.034,MAP_DETAIL)
			return Vector2(-9,1)
		"keyboard":
			_case(83.,33.,4.)
			for j in 3:
				for i in 13:_swatch(-34.+i*5.5+j,-10.+j*5.,3.1,2.4,.034,MAP_DETAIL)
			_panel(2,8,28,6)
			return Vector2(-26,8)
		"speaker":
			_case(77.,34.,17.)
			for x in [-20.,20.]:
				_circle(x,0,11)
				_circle(x,0,4)
			_etch([-5,-9,5,-9])
			return Vector2(0,5)
		"reader":
			_case(27.,38.)
			_panel(0,0,17,15)
			for z in [-12.,11.]:_swatch(0,z,11.,2.,.034,MAP_DETAIL)
			return Vector2(0,0)
		"phone":
			_case(22.,38.,4.)
			_etch([-5,-5,-5,8,5,8,5,-5])
			_circle(-5,-12,2.5)
			return Vector2(2,-7)
		"tablet":
			_case(30.,38.)
			for x in [-8.,-2.,4.]:_etch([x,-3,x,12])
			_etch([10,8,10,14])
			return Vector2(-5,-10)
		"arcade":
			_case(26.,38.,4.)
			_circle(0,5,6)
			_etch([-6,14,6,14])
			return Vector2(0,-8)
		"handheld":
			_case(79.,33.,8.)
			_circle(-27,0,6.)
			_circle(27,0,6.)
			_panel(0,0,27,18)
			return Vector2(0,0)
		"synth":
			_case(76.,36.)
			for i in 12:_circle(-30.+i*5.5,10 if i%2 else 6,2.2)
			_panel(0,-6,25,7)
			return Vector2(22,-6)
		"laptop":
			_case(54.,37.)
			for x in [-17.,17.]:_circle(x,-5,6.)
			_panel(0,-7,16,9)
			_etch([-14,6,14,6])
			_etch([-14,11,14,11])
			return Vector2(0,-7)
		"mini":
			_case(42.,36.,5.)
			_circle(-9,-3,7.)
			_panel(8,-3,14,14)
			_etch([-15,9,15,9])
			return Vector2(8,-3)
		"gpu":
			_case(73.,32.)
			_etch([-25,16,-25,19,-19,19,-19,16,-15,16,-15,19,15,19,15,16],MAP_INK,2.)
			_etch([-39,-18,-39,18],MAP_INK,2.)
			_panel(-16,0,13,13)
			_panel(7,0,17,17)
			for z in [-8,0,8]:_swatch(25.,z,6.,4.,.034,MAP_DETAIL)
			return Vector2(7,0)
	assert(false,"Missing service locator for "+id)
	return Vector2.ZERO

func _draw(id:String) -> void:
	var color:String=MASK.get(id,{"pad":"25503f","pc":"174940","tv":"305847","console":"1e4939"}.get(id))
	var variant:Array=IDENTITY[id]
	var number:int=CODE.MODEL.keys().find(id)+11
	var base:=Color(color)
	_groove=base.darkened(.218)
	_foil=base.lerp(Color("95c2b9" if variant[0] in ["video","data"] else "bdc17a"),.312)
	_pad_shadow=base.darkened(.374).to_html(false)
	_etched_return=_foil.to_html(false)
	slab(0.,0.,21.092,12.852,"907044",0.,.171,.501,LAMINATE)
	slab(0.,0.,21.086,12.841,color,.156,.084,.498,LAMINATE)
	push(0.,0.,.24)
	# Mounts and a copper guard parallel to the board outline.
	bezel(0.,0.,20.764,12.552,.516,.067,.001,.012,_etched_return,LAMINATE)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var x:float=sx*9.767
			var z:float=sz*5.693
			band(x,z,.467,.038,SCREEN,.011,.011,INK)
			band(x,z,.386,.174,"c5954c",.014,.039,METAL,28)
			disk(x,z,.219,"11191a",.021,.023,INK,20)
			band(x,z,.235,.028,"dcb86d",.044,.017,METAL,22)
		_fence(10.101*sx,0.,30,true,.334)
	_routing(id,variant,number)
	_header(id,variant,number)
	_socket()
	_contact_row()
	# L1 package sits astride these two large tinned lands.
	_corners(5.26,-2.557,5.613,2.433,.292)
	for x in [3.017,7.526]:
		_swatch(x,-2.557,.811,2.274,.017,"b79550",METAL)
		for dz in [-1.,1.]:_via(x,-2.557+dz*1.041,.069)
	# The designators stand clear of the copper when viewed at an angle.
	_swatch(5.254,.54,1.121,.743,.032,color,LAMINATE)
	_swatch(-7.996,-3.837,1.247,.743,.032,color,LAMINATE)
	_swatch(-4.518,3.041,1.076,.668,.027,color,LAMINATE)
	pop()

func _routing(id:String,spec:Array,num:int) -> void:
	# Matching lands diverge from each C1 pin in mirror pairs. Traces on the
	# inner row dive through plated vias into the inaccessible internal layer.
	for sign_z in [-1.,1.]:
		for i in PAD_COUNT:
			var x:float=SLOT_X+(i-10.5)*PITCH
			var end_z:float=SLOT_Z+(2.978+.147*((num+i)%2))*sign_z
			_trace(Vector2(x,SLOT_Z+sign_z*2.416),Vector2(x,end_z),.052)
			_via(x,end_z,.066)
	# Separate high-current feed and signal breakout. The P1 bundle travels
	# away from the return trace on the right side of L1.
	_bus(7.65,-2.55,9.187,3.665,3,2,.184,.094)
	_bus(2.983,-2.557,.966,-4.15,2,2,.251,.092)
	_bus(.628,-3.118,.628,.723,4,3,.18,.057)
	_bus(8.35,.16,8.871,-3.524,2,3)
	_bus(-.619,2.432,1.067,4.338,3,3,.141)
	_bus(-4.1,5.741,-8.928,5.741,4,3,.125)
	_bus(-9.367,-4.03,-9.367,3.27,3,3,.164)
	_bus(-9.152,-4.865,-2.426,-4.323,3,3,.155)
	_bus(-2.513,2.86,-1.128,4.662,3,1,.147)
	_bus(2.353,5.659,8.637,5.659,4,3,.131)
	_bus(-.927,-5.547,1.076,-4.623,2,3,.182)
	# A device-specific interface group lives beside the keeper, outside
	# the common C1, K1, L1 and P1 work zones.
	_chip(-1.194,4.522,1.892,1.598,spec[1])
	_smd(.447,4.61,4,true,.744,num)
	_stamp(-1.162,5.844,"U"+str(num),.163)
	_peripherals(id,num)
	_smd(-9.447,3.96,4,true,.78,num)
	_smd(.003,-1.03,6,true,.836,num)
	_smd(9.477,-2.981,7,true,.837,num+1)
	_smd(9.488,2.663,6,true,.862,num+2)

# Local interface between the K1 clearance line and the lower guard.
# Keep the clock, switch, V+ route and contact breakout on the other
# three sides identical to the reference plates.
func _peripherals(id:String,num:int) -> void:
	match id:
		"pad":
			_chip(-7.497,4.056,2.298,1.133,"M6")
			_smd(-5.958,4.36,4,true,.697,num)
			_driver(-4.893,4.39,true,"ML")
			_driver(-3.52,4.39,true,"MR")
			_bus(-6.434,3.951,-2.203,4.252,3,0,.139)
			_fence(-7.745,5.161,7,false,.269)
		"console":
			_driver(-8.312,4.273,false,"D1")
			_driver(-6.943,4.273,false,"D2")
			_smd(-4.466,4.273,7,false,.962,num)
			_bus(-8.162,4.273,-2.256,4.515,4,0,.14)
			_bus(-8.128,5.113,-3.221,5.059,3,3)
		"pc":
			# Wide copper to the three buck phases and their output bank.
			for i in 3:
				var x:=-8.322+1.422*i
				_choke(x,4.024,"1R0",1.018)
				_bus(x,4.463,x,5.312,2,2,.228,.119)
			_cap(-4.265,4.53,.439)
			_cap(-3.207,4.53,.439)
			_bus(-4.661,4.531,-2.157,4.531,2,0,.218,.118)
		"tv":
			_chip(-7.719,4.194,1.518,1.326,"CK")
			_chip(-5.568,4.314,1.512,1.308,"DC")
			_smd(-3.289,4.469,4,true,.694,num)
			_bus(-4.813,4.266,-2.188,4.918,4,0,.143)
			_bus(-8.845,5.28,-4.557,5.307,2,3)
		"radio":
			_driver(-8.482,4.049,false,"A4")
			for i in 3:
				_cap(-7.31+i*.922,4.176,.369)
				_bus(-7.31+i*.922,4.27,-7.31+i*.922,5.344,2,2,.151)
			_smd(-4.073,4.538,5,false,.796,num)
			_bus(-3.861,4.582,-2.154,4.515,2,1,.175,.078)
		"mouse":
			# Optical timing and the wheel encoder share the low-power rail.
			_driver(-8.209,4.225,true,"A1")
			_crystal(-6.7,4.154,true,"12")
			_smd(-5.73,4.437,5,true,.697,num)
			_smd(-4.123,4.575,5,false,.883,num+2)
			_bus(-6.73,4.119,-2.113,4.691,3)
			_test_row(-7.722,5.227,7,false,"")
		"router":
			for x in [-7.417,-4.155]:
				_can(x,4.381,2.671,1.485,"RF1" if x< -6. else "RF2")
				_bus(x,3.676,x,2.692,1,2,.159,.146)
			_fence(-5.773,4.377,8,true,.235)
		"player":
			_cap(-8.402,4.107,.472)
			_chip(-6.488,4.162,1.967,1.054,"MTR")
			_choke(-4.553,4.443,"4R7")
			_smd(-3.137,4.415,5,true,.701,num)
			_bus(-8.317,4.082,-2.036,4.65,2,0,.226,.104)
		"camera":
			_can(-7.091,4.183,3.433,1.853,"AFE")
			_crystal(-4.393,4.291,false,"24")
			_smd(-3.062,4.437,5,true,.727,num)
			_bus(-5.484,4.776,-2.172,4.836,4)
		"keyboard":
			# Staggered switch matrix with parallel pull-up networks.
			for i in 2:
				_smd(-7.217+.181*i,3.733+.844*i,10,false,.787,1+i)
				_bus(-5.373,3.743+.817*i,-2.156,4.185+.817*i,3)
			_driver(-4.385,4.398,false,"D1")
			_driver(-3.154,4.398,false,"D2")
			_test_row(-7.114,5.193,10,false,"")
		"speaker","synth":
			# Separate left and right outputs. The synth has an extra RC
			# network on each channel, the speaker has output chokes.
			for i in 2:
				var x:=-8.581+i*3.184
				_cap(x,4.303,.363)
				_driver(x+1.003,4.303,true,"L" if not i else "R")
				if id=="speaker":_choke(x+2.18,4.303,"3R3",.813)
				else:
					_smd(x+2.191,4.518,3,false,.702,num)
					_smd(x+2.191,3.879,3,false,.702,num+1)
				_bus(x,4.32,x+2.145,4.32,2,0,.194,.083)
				_bus(x+1.003,4.836,x+1.003,5.31,2,2,.188)
		"reader":
			_choke(-8.044,4.157,"100",1.22)
			_driver(-6.517,4.157,false,"HV")
			for i in 2:_smd(-4.347,4.113+.706*i,8,false,.787,num)
			_bus(-7.517,4.189,-2.113,4.528,2,0,.229,.094)
		"phone":
			_smd(-8.429,4.175,6,true,.694,num)
			_can(-6.72,4.228,2.473,1.772,"RF")
			_chip(-3.929,4.457,1.811,.966,"PM")
			_bus(-5.568,4.41,-2.147,4.513,3)
		"tablet":
			_chip(-7.563,4.079,2.263,1.077,"ADC")
			_smd(-5.971,4.139,5,true,.669,num)
			_test_row(-4.085,4.032,10,false,"")
			_test_row(-4.085,4.789,10,false,"")
			_bus(-6.464,3.972,-2.125,4.425,6)
		"arcade":
			for i in 4:
				var x:=-8.223+1.513*i
				_driver(x,4.135,false,"D"+str(i+1))
				_smd(x,5.066,3,false,.672,num)
				_bus(x,4.151,x,5.101,2)
		"handheld":
			_chip(-7.912,4.154,1.47,1.281,"AD")
			_chip(-3.862,4.379,1.483,1.19,"AD")
			_smd(-5.956,4.089,4,false,.746,num)
			_smd(-5.956,4.833,4,false,.746,num+4)
			_bus(-7.13,4.087,-2.113,4.575,4)
		"laptop":
			_choke(-8.239,4.14,"2R2")
			_choke(-6.813,4.14,"2R2")
			_chip(-4.847,4.381,1.704,1.038,"PD")
			_smd(-3.138,4.367,5,true,.72,num)
			_bus(-8.12,4.152,-2.072,4.512,3,0,.172,.079)
			_test_row(-7.494,5.181,8,false,"")
		"mini":
			_smd(-8.594,4.23,6,true,.774,num)
			_chip(-7.081,4.22,1.651,1.586,"USB")
			_smd(-5.639,4.248,6,true,.774,num+3)
			_driver(-4.462,4.297,false,"D1")
			_cap(-3.174,4.34,.396)
			_bus(-6.302,4.312,-2.103,4.686,4)
		"gpu":
			for i in 4:
				var x:=-8.323+i*1.596
				_choke(x,4.059,"R22",.978)
				_smd(x,5.039,4,false,.699,num)
				_bus(x,4.435,x,5.111,2,0,.211,.108)

# Grounded cans have a folded edge, solder feet and an orientation mark.
func _can(x:float,z:float,w:float,d:float,code:String) -> void:
	_corners(x,z,w+.188,d+.184)
	slab(x,z,w,d,"666b67",.015,.176,.098,METAL)
	slab(x,z,w+.026,d+.024,"838d86",.179,.118,.112,METAL)
	bezel(x,z,w-.181,d-.183,.117,.048,.292,.016,"717976",METAL)
	_stamp(x,z,code,.222,.307,"343b39")
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			slab(x+w*s*.292,z+d*t*.491,.304,.157,"9a9c89",.012,.11,.046,METAL)
	_swatch(x-w*.343,z-d*.231,.183,.066,.309,"555f5c")

func _header(id:String,spec:Array,index:int) -> void:
	var qty:int=spec[3]
	mark(-5.647,-5.531,.042,CODE.MODEL[id].to_upper()+"   /   B-"+str(index),.427,"dddfbf")
	_test_row(-.097,-5.721,qty,false,"")
	_crystal(2.617,-5.225,false,str(spec[2]))
	_smd(4.304,-5.255,3,false,.762,index)
	_driver(5.616,-5.215,false,"Q1")
	_smd(7.766,-5.226,6,false,.835,index+3)
	_bus(6.065,-4.444,8.251,-4.128,2,3)
	_fence(4.918,-5.956,17,false,.328)
	_stamp(7.314,-.669,"PWR",.157)
	_test_row(2.896,-.613,4,false,"")
	_test_row(-9.364,.29,9,true,"")

func _socket() -> void:
	# C1 uses 22 contacts on each side. The pins fold upward over the
	# exposed pads rather than terminating in the middle of the substrate.
	push(SLOT_X,SLOT_Z)
	slab(0.,0.,8.602,5.266,"0c1c1b",.031,.172,.201,SOFT)
	slab(0.,0.,8.398,5.086,"5a5747",.182,.102,.166,METAL)
	slab(0.,0.,8.13,4.641,"202626",.282,.119,.13,RESIN)
	bezel(0.,0.,8.399,4.804,.131,.164,.212,.318,"202523",RESIN)
	for s in [-1.,1.]:
		slab(4.059*s,0.,.169,3.796,"383935",.488,.267,.047,RESIN)
		for i in PAD_COUNT:
			var x:float=(i-10.5)*PITCH
			slab(x,2.464*s,.155,.478,"bd914e",.036,.112,0.,METAL)
			slab(x,2.232*s,.162,.142,"bd965d",.125,.589,0.,METAL)
			slab(x,2.057*s,.153,.456,"d7ae65",.696,.051,.024,METAL)
		for dz in [-1.,1.]:
			slab(3.969*s,2.037*dz,.228,.42,"57574c",.492,.274,.046,RESIN)
	pop()

func _contact_row() -> void:
	# Capacitive pad overlay in contact_face.gdshader uses the very same
	# count, pitch and length. Keep the plated caps just behind that film.
	slab(5.331,3.382,7.171,4.291,"1d332c",.058,.05,.193,LAMINATE)
	bezel(5.331,3.382,7.282,4.384,.178,.043,.083,.047,SCREEN,INK)
	for i in TERMINALS:
		var x:=TERMINAL_X+i*SPACING
		slab(x,3.465,.338,2.761,"d6a554",.115,.059,.103,METAL)
		disk(x,1.868,.128,"ae8c5a",.091,.044,METAL,16)
		disk(x,1.868,.068,"26362c",.131,.011,INK,12)
		var direction:=1. if i>=7 else -1.
		var dx:=direction*.676
		_swatch(x,1.516,.081,.692,.109,_etched_return,LAMINATE)
		# Branch away from the P1 reference on the centre line.
		var q:=Vector2(x,1.229)
		var tip:=Vector2(x+dx,.56)
		_trace(q,tip,.081)
		_via(tip.x,tip.y,.085)

func edge_crop(base:Node3D) -> void:
	part(base,"InspectionP1",_edge_crop)

func _edge_crop():
	push(-5.336,-3.465)
	_contact_row()
	pop()

func _card() -> void:
	slab(.0,.0,7.763,4.263,"bd914c",.0,.172,.221,LAMINATE)
	slab(.0,.0,7.761,4.262,"285b4e",.148,.099,.217,LAMINATE)
	push(.0,.0,.247)
	for i in PAD_COUNT:
		for side in [-1.,1.]:
			var x:float=(i-10.5)*PITCH
			slab(x,PAD_Z*side,.183,.571,"deaa58",.013,.039,.057,METAL)
			_trace(Vector2(x,1.088*side),Vector2(x,1.716*side),.057)
			_via(x,1.337*side,.047,.012)
	_chip(-.772,.0,2.521,2.187,"C1")
	_chip(1.911,.027,1.332,1.585,"U4")
	_smd(-2.948,.0,5,true,.893)
	_smd(3.257,.0,4,true,.962)
	_bus(.595,-.428,1.192,-.428,3,0,.117)
	_bus(.595,.384,1.192,.384,3,0,.117)
	_stamp(-2.42,0.,"1",.213)
	pop()

