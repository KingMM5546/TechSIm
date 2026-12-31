extends "res://bench/neighborhood/kit.gd"
## Per-model service assemblies and input targets. All positions in this file
## use (x, z, height) via v(), measured from the board. Thin devices compress
## only the vertical component. Hit volumes remain usable at ordinary zoom.
const Deep=preload("res://bench/teardown.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")
const Kit = preload("res://bench/neighborhood/kit.gd")
const Gestures = preload("res://bench/neighborhood/gestures.gd")
const Boards = preload("res://bench/neighborhood/boards.gd")
var hw
var kind:String
var step:int
var active:String
var destination:String
var root:Node3D
var previous:Dictionary = {}
var now:Dictionary = {}
var motions:Array = []
var portions:Dictionary = {}
const LOOSE := {
	"mouse":{"wheel":1},
	"router":{"wire":2,"stud":2},
	"player":{"belt":2,"flywheel":2,"pulley":1},
	"camera":{"flex":2,"tab":2,"tape":2},
	"keyboard":{"felt":2,"wire":2},
	"speaker":{"pair":2,"plug":2,"strap":2},
	"reader":{"pad":2,"contacts":2,"smudge":2},
	"phone":{"port":2,"seal":2,"guard":2,"dust":2,"lint":2},
	"tablet":{"cable":2,"tab":2,"tape":2},
	"arcade":{"gate":2,"spring":2,"stick":2},
	"handheld":{"module":2,"ribbon":2,"tab":2},
	"synth":{"bus":3,"fold":3,"tape":3},
	"laptop":{"memory":3,"slot_b":4,"dust":3},
	"mini":{"filter":2,"clog":2,"pod":1,"wire":1,"plug":1},
	"gpu":{"sink":2}
}

func housing(key:String)->Node3D:
	if not portions: return root
	if key.begins_with("screw") or key.begins_with("captive"): return portions.fasteners
	for candidate:String in LOOSE.get(kind,{}):
		if key.begins_with(candidate):
			return portions["td_aux"+str(LOOSE[kind][candidate])]
	return root

func v(x:float,z:float,y:float) -> Vector3:
	return Vector3(x,y,z)

func show(service,state:Dictionary,pieces:Dictionary={}) -> void:
	portions=pieces
	hw = service
	kind = state.kind
	step = state.step
	if portions:
		root = portions.td_main
	else:
		root = hw.group(hw.pad,Vector3.UP*Shell.deck(kind))
		root.name = "Service"
		root.scale.y = Shell.lift(kind)
		var board := Boards.new()
		board.part(root,kind+"_board",board.draw.bind(kind))
	var old:Dictionary = hw.get_meta("previous_service",{})
	if not portions and old.get("kind","")==kind and old.get("step",-10) in [step-1,step]: previous = old.parts
	if not portions and hw.has_meta("preview"):
		var preview:Dictionary = hw.get_meta("preview")
		if preview.step==step-1:
			previous = previous.merged(preview.poses,true)
			hw.remove_meta("preview")
	active = Devices.STEPS[kind][step][0] if step<Devices.STEPS[kind].size() else ""
	destination = Devices.DRAG[kind].get(active,"")
	match kind:
		"radio": _radio()
		"mouse": _mouse()
		"router": _router()
		"player": _player()
		"camera": _camera()
		"keyboard": _keyboard()
		"speaker": _speaker()
		"reader": _reader()
		"phone": _phone()
		"tablet": _tablet()
		"arcade": _arcade()
		"handheld": _handheld()
		"synth": _synth()
		"laptop": _laptop()
		"mini": _mini()
		"gpu": _gpu()
	if portions: return
	hw.set_meta("previous_service",{"kind":kind,"step":step,"parts":now})
	hw.points["motions"] = motions

func _action(id:String,p:Vector3,w:float,d:float) -> void:
	if portions or (id!=active and id!=destination): return
	var local := root.transform*p
	hw.hit(hw.pad,id,local,Vector3(maxf(w,1.419),.868,maxf(d,1.398)))

# Motion is derived from authoritative before/after transforms. Reopening an
# already repaired assembly never resurrects removed debris or a spent film.
func _piece(key:String,p:Vector3,make:Callable,yaw:=0.,pitch:=0.,roll:=0.,variant:="") -> MeshInstance3D:
	var worker := Kit.new()
	var piece := worker.part(housing(key),kind+"_"+key+variant,make.bind(worker))
	piece.position = p
	piece.rotation = Vector3(pitch,yaw,roll)
	if portions: return piece
	now[key] = piece.transform
	Gestures.prepare(hw,key,piece,active)
	if key in previous and not piece.transform.is_equal_approx(previous[key]):
		motions.append([piece,previous[key]])
	return piece

func _pin(key:String,p:Vector3,col:=BRASS) -> void:
	_piece(key,p,func(k):
		k.disk(0.,0.,.453,INK_DARK,0.,.126,SOFT,20)
		k.disk(0.,0.,.322,col,.116,.212,METAL,18)
		k.disk(0.,0.,.143,STEEL,.31,.201,METAL,16))

func _anchor(x:float,z:float,y:float,w:float,before:int,after:int) -> void:
	var old := step<before
	if not old and step<after:
		_piece("dashes",v(x,z,y-.046),func(k):
			for i in 6:
				for u in [-1.,1.]:
					k.slab((i-2.5)*w/6.,u*.544,w*.104,.078,CREAM,.0,.029))
		return
	_piece("tape",v(x,z,y),func(k): k.tape(0.,0.,w,.0,old),0.,0.,0.,"_old" if old else "_new")

func _captive(index:int,x:float,z:float,y:float,free_after:int,seated_after:int) -> void:
	if portions: return
	var loose := step>=free_after and step<seated_after
	var id := ("seat" if step>=free_after else "bolt")+str(index)
	var half:bool = hw.r.partial and id==active
	if Deep.engaged(hw.r) and not active:
		id=Deep.stud("td_aux2",index)
		loose=Deep.state(hw.r,id)==0
		half=absi(Deep.state(hw.r,id))==1
	var height := y+(.116 if half else (.223 if loose else .0))
	_piece("captive"+str(index),v(x,z,y-.08),func(k):
		k.band(0.,0.,.558,.127,INK_DARK,0.,.131,SOFT,24)
		k.disk(0.,0.,.26,"777f82",.026,.134,METAL,18))
	var screw := _piece("screw"+str(index),v(x,z,height),func(k):
		k.disk(.0,.0,.236,"737573",-.19,.296,METAL,16)
		k.disk(.0,.0,.403,STEEL,.083,.132,METAL,32)
		k.cross_recess(0.,0.,.211,.373),index*.57+(.83 if half else (.232 if loose else .0)))
	hw.models[id] = screw
	if Deep.is_stud(id):
		screw.visible=not loose
		if loose: hw.ring(root,v(x,z,height+.059),.48,"8bd6bb")
		hw.hit(hw.pad,id,root.transform*v(x,z,height+.19),Vector3(1.846,.866,1.846))
	else: _action(id,v(x,z,height+.19),1.85,1.85)

func _radio() -> void:
	var seated := step>=2
	var end := v(6.52,-2.524,.592) if seated else v(3.369,-2.242,.684)
	_pin("post",v(6.52,-2.524,.167))
	_piece("terminal",v(-1.621,-1.266,.179),func(k):
		k.disk(0.,0.,.379,"754e2c",.0,.168,METAL,22)
		k.disk(0.,0.,.233,SILVER,.137,.122,METAL,22))
	_piece("guide",v(1.576,-3.07,.183),func(k):
		k.slab(0.,0.,1.239,.933,BRASS,.0,.169,.186,METAL)
		k.slab(0.,0.,1.053,.411,"4a3527",.161,.061,.092,SOFT)
		for u in [-1.,1.]: k.slab(0.,.362*u,1.124,.202,BRASS,.138,.433,.096,METAL))
	_piece("wire",Vector3.ZERO,func(k):
		var via := v(1.549,-3.059,.544) if step else v(1.632,-1.995,.721)
		k.wire([v(-1.621,-1.266,.417),v(-.735,-2.733,.728),via,end+v(-.566,.0,.052)],.122,"d63725",RESIN,6,12),
		0.,0.,0.,str(mini(step,2)))
	_piece("eyelet",end,func(k):
		k.band(0.,0.,.487,.212,"f9bd36",0.,.172,METAL,28)
		k.slab(-.532,0.,.629,.293,"f1b953",0.,.162,.128,METAL))
	_piece("spring",v(7.621,-2.459,.769),func(k):
		k.slab(-.563,0.,1.767,.43,"c4d2d3",.0,.137,.17,METAL)
		k.disk(0.,0.,.232,"807868",.124,.086,METAL,18)
		k.slab(-1.171,.0,.396,.251,BRASS,.116,.064,.041,METAL),
		-.079 if step>=3 else -1.141)
	_action("route",v(1.576,-1.995,.672),2.395,1.814)
	_action("pin",end,1.619,1.57)
	_action("post",v(6.52,-2.524,.638),1.684,1.574)
	_action("spring",v(7.379,-3.123,.811),1.626,1.68)

func _mouse() -> void:
	var out := step in [2,3]
	_piece("encoder",v(-1.136,-2.032,.259),func(k):
		k.slab(0.,0.,.82,1.613,"f1be5b",.0,.509,.196)
		k.slab(.091,.0,.377,1.238,VOID,.501,.046,.146,SOFT)
		for u in [-1.,1.]: k.slab(.216,.576*u,.396,.223,STEEL,.523,.211,.083,METAL))
	_piece("clip",v(1.26,-2.216,.674),func(k):
		k.slab(0.,0.,.562,1.618,"eb7841",0.,.187,.215)
		k.disk(0.,-.547,.174,STEEL,.168,.097,METAL,16),
		.907 if step>0 and step<5 else .0)
	var center := v(1.417,.742,.899) if out else v(.125,-2.198,.833)
	_piece("wheel",center,func(k):
		k.push(0.,0.,0.,0.,0.,PI*.5)
		k.disk(0.,0.,.686,"31343a",-.63,1.238,SOFT,32)
		k.disk(0.,0.,.202,STEEL,-1.338,2.676,METAL,18)
		for i in 16:
			k.push(0.,0.,.0,TAU*i/16.)
			k.slab(.0,.665,.093,.092,"62767b",-.587,1.174,.012,SOFT)
			k.pop()
		k.pop())
	if step<3: _piece("fluff",v(-1.024,-2.117,.857),func(k): k.grit(.0,.0,1.29,1.215,.0))
	_action("fork",v(1.26,-2.216,.801),1.759,2.08)
	_action("wheel",center,2.32,2.193)
	_action("fluff",v(-1.024,-2.117,.854),1.87,2.11)
	_action("axle",center,2.141,2.02)
	_action("notch",v(-.348,-2.156,.727),1.912,1.778)
	_action("catch",v(1.626,-2.154,.849),1.92,2.211)

func _router() -> void:
	for i in 2:
		var u := 1. if i else -1.
		var seated := step >= (3 if i else 1)
		var center := v(2.659*u,-2.631,.491)
		var start := v(5.447*u,-1.924,.632)
		var end := center if seated else start
		var suffix := str(i)
		_pin("post"+suffix,v(2.659*u,-2.631,.163))
		_piece("wire"+suffix,Vector3.ZERO,func(k):
			var up := 1.162 if step<2 and i else .693
			k.wire([v(7.862*u,-4.18,.373),v(8.214*u,-3.228,.612),
				v(6.346*u,-2.896,up),v(5.434*u,-3.071 if step>=2 or not i else -2.681,up),end],
				.127,CREAM if i else VOID,RESIN,6,10),
			0.,0.,0.,"_"+str(mini(step,3)))
		_piece("stud"+suffix,end,func(k):
			k.disk(0.,0.,.383,BRASS,0.,.174,METAL,24)
			k.disk(0.,0.,.225,SILVER,.159,.097,METAL,20)
			k.slab(.188*u,.0,.666,.355,BRASS,0.,.196,.091,METAL))
		_action("coax_b" if i else "coax_a",start,1.985,1.675)
		_action("stud_b" if i else "stud_a",center,1.882,1.611)
	_piece("groove",v(5.792,-3.0,.235),func(k):
		for u in [-1.,1.]: k.slab(.0,u*.329,1.461,.237,BRASS,.0,.479,.086,METAL))
	_piece("keeper",v(0.,-2.67,.551),func(k):
		k.slab(0.,0.,3.84,.91,"e89843",0.,.165,.178)
		k.slab(0.,0.,.854,.619,"f6cc8b",.143,.153,.108),
		.0,.0 if step>=4 else .708)
	_action("channel",v(5.841,-2.996,.61),2.438,1.88)
	_action("keeper",v(0.,-2.651,.995),3.892,1.872)

func _player() -> void:
	_pin("post",v(-.653,-1.78,.212))
	var fly := _piece("flywheel",v(-1.987,.968,.317),func(k):
		k.wheel(.0,.0,1.988,0.,"b3b5ad","d5a452",7))
	if step>=4: hw.points["spin"] = fly
	_piece("pulley",v(2.317,2.521,.674),func(k):
		k.disk(.0,.0,.601,BRASS,0.,.138,METAL)
		k.disk(.0,.0,.237,SILVER,.13,.164,METAL,18))
	_piece("belt",Vector3.ZERO,func(k):
		var track := []
		if step<2:
			var top := -1.793 if step==0 else -1.142
			track = [v(-.653,top,.721),
				v(-3.883,-.435,.673),v(-3.653,2.719,.677),v(-.284,3.043,.76),
				v(.653,.784,.729),v(-.653,top,.721)]
		else:
			var tx := 2.319 if step>=3 else 2.418
			var tz := 2.519 if step>=3 else -.648
			track = [v(-1.931,-.917,.639),v(-3.467,-.237,.633),v(-3.832,1.476,.63),
				v(-2.838,2.683,.632),v(-1.611,2.781,.631),v(tx-.164,tz+.497,.836),
				v(tx+.558,tz,.818),v(tx+.141,tz-.461,.818),v(-1.931,-.917,.639)]
		k.wire(track,.139,"33272a",SOFT,6,10),
		.0,.0,.0,str(mini(step,3)))
	_action("slack",v(-.653,-1.767,.684),2.078,1.682)
	_action("hub",v(-2.012,.961,.588),3.684,3.341)
	_action("belt",v(2.418,-.648,.832),1.738,1.732)
	_action("pulley",v(2.319,2.519,.817),1.712,1.813)
	_action("wind",v(-1.985,.969,.619),3.63,3.578)

func _camera() -> void:
	var seated := step>=3
	var end := v(4.14,-.099,.688) if seated else v(.912,.379,.704)
	_piece("socket",v(4.236,-.097,.258),func(k):
		k.push(0.,0.,0.,PI*.5)
		k.connector(0.,0.,2.461,.0,CREAM,seated)
		k.pop(),.0,.0,.0,str(seated))
	_piece("latch",v(4.687,-.097,.556),func(k):
		k.slab(-.264,.0,.596,2.629,"272a30",.0,.183,.069)
		k.slab(-.495,.0,.092,2.272,"939391",.142,.055,.027,METAL),
		.0,.0,-1.133 if step in [2,3] else .0)
	_piece("flex",Vector3.ZERO,func(k):
		k.ribbon([v(-2.629,-.181,.465),v(-1.37,-.211,.791),v(-.236,.0,.693),end],1.751),.0,.0,.0,str(seated))
	_piece("tab",end,func(k): k.slab(-.24,.0,.656,1.871,BLUE,.0,.107,.091),
		.0 if seated else -.294)
	_anchor(-.856,.0,.887,2.398,1,5)
	_action("peel",v(-.879,.0,.91),2.63,1.72)
	_action("unlock",v(4.513,-.116,.671),1.869,2.876)
	_action("sensor",end,1.847,2.186)
	_action("sensor_slot",v(4.222,-.097,.647),1.93,2.661)
	_action("clamp",v(4.513,-.116,.875),1.869,2.876)
	_action("tape",v(-.879,.0,.917),2.659,1.97)

func _keyboard() -> void:
	var free := step>=1 and step<5
	var dock := v(-5.631,3.261,.722)
	var loose := v(-3.374,1.312,.93)
	_piece("saddles",Vector3.ZERO,func(k):
		k.slab(0.,3.026,14.761,2.619,INK_DARK,.193,.192,.449,SOFT)
		for side in [-1.,1.]:
			k.slab(5.631*side,3.261,1.981,1.996,"c9b994",.365,.411,.172)
			k.slab(5.631*side,3.261,1.423,.552,"605744",.773,.059,.159)
			k.disk(6.201*side,2.589,.216,STEEL,.761,.145,METAL,16)
		k.slab(0.,2.831,2.347,1.938,"4c6a65",.383,.424,.217)
		k.slab(0.,2.831,1.189,1.151,"f4b843",.811,.161,.192))
	var tip := dock if step>=2 else loose
	_piece("wire",Vector3.ZERO,func(k):
		k.wire([tip,v(-4.884,3.493,.875) if step>=2 else v(-3.959,3.214,.906),
			v(-3.731,4.531,.716),v(3.892,4.536,.726),v(5.647,4.399,.863),v(5.647,3.261,.863)],
			.133,SILVER,METAL,5,10),.0,.0,.0,str(step>=2))
	for i in 2:
		var side := 1. if i else -1.
		var up := step<3+i
		_piece("clip"+str(i),v(side*5.631,2.418,.899),func(k):
			k.slab(.0,.472,.593,1.551,"eda14d",.0,.209,.186)
			k.disk(.0,-.041,.153,VOID,.197,.092,SOFT,12),
			.686*side if up else .0,-.236 if up else .0)
	_piece("felt",v(0.,-1.789 if free else 3.331,1.119),func(k):
		k.slab(0.,0.,14.626,3.526,"51565a",0.,.254,.363,SOFT)
		k.slab(-6.727,.0,.702,2.988,"c19358",.249,.064,.143,SOFT)
		k.bezel(.0,.0,14.447,3.359,.29,.041,.245,.031,"393a38",SOFT)
		for side in [-1.,1.]:
			for i in 16:
				k.slab(-5.466+i*.733,1.519*side,.271,.034,"827f6d",.259,.013,.0,INK)
		k.slab(-.113,.016,5.016,1.12,"373f44",.252,.019,.119,SOFT)
		k.mark(-.143,.0,.284,"SPACE   /   6.25",.328,"ddd6bd"),
		.0,.107 if free else .0,.0)
	_action("felt",v(-1.01,3.233,1.285),13.01,3.662)
	_action("bar",loose,1.878,1.752)
	_action("saddle",dock,1.951,1.902)
	_action("left_clip",v(-5.958,2.826,1.01),2.274,2.027)
	_action("right_clip",v(5.958,2.826,1.01),2.274,2.027)
	_action("felt_back",v(.0,-1.789,1.231),12.698,2.665)

func _speaker() -> void:
	var connected := step>=2
	var end := v(-.619,-2.633,.628) if connected else v(-1.816,.471,.824)
	_piece("header",v(-.619,-2.633,.208),func(k):
		k.connector(0.,0.,1.495,.0,CREAM,connected),.0,.0,.0,str(connected))
	_piece("pair",Vector3.ZERO,func(k):
		for i in 2:
			var z := i*.197
			var mid := v(-2.427,-1.331+z,.781) if step>=3 else v(-3.29,-1.755+z,.992)
			k.wire([v(-5.117,-1.614+z,.681),mid,end+Vector3.RIGHT*z],.102,VERMILION if i==0 else VOID,RESIN,5,10),
		.0,.0,.0,str(mini(step,3)))
	_piece("plug",end,func(k):
		k.plug_pair(0.,0.,1.361,.918,.0,CREAM),.0 if connected else -.312)
	_piece("hook",v(-2.479,-1.396,.926),func(k):
		k.slab(0.,0.,.544,1.149,BRASS,.0,.145,.092,METAL)
		k.slab(0.,-.472,.403,.214,COPPER,-.619,.68,.067,METAL))
	var open := step in [1,2,3]
	_piece("strap",v(1.8,-2.228,1.029),func(k):
		k.slab(-1.75,.0,4.633,1.338,"535f67",.0,.244,.298,SOFT)
		k.slab(-3.52,.0,.903,1.392,"4b8bc6",.199,.227,.154)
		k.slab(-3.52,.0,.398,.797,"2a5d87",.409,.063,.108),
		.997 if open else .0)
	_action("buckle",v(-1.68,-2.219,1.301),2.01,1.991)
	_action("woofer",end,1.863,1.681)
	_action("header",v(-.619,-2.633,.674),1.971,1.712)
	_action("tuck",v(-2.757,-1.501,.794),1.98,1.77)
	_action("strap",v(.419,.687,1.18),2.87,2.43)

func _reader() -> void:
	var open := step in [1,2]
	var at := v(2.36,1.089,.927) if open else v(5.098,.091,.661)
	_piece("contacts",v(5.083,.081,.212),func(k):
		k.slab(.0,.0,2.28,5.628,"25473f",.0,.147,.274)
		for u in [-1.,1.]:
			k.disk(.0,u*1.263,.791,BRASS,.131,.102,METAL,28)
			for i in 4: k.slab(-.524+i*.349,u*1.263,.071,1.12,"705633",.233,.036,0.,INK))
	_pin("peg",v(4.697,-2.387,.29))
	if step<2: _piece("smudge",v(5.093,1.344,.506),func(k): k.grit(.0,.0,1.647,1.432,.0))
	_piece("pad",at,func(k):
		k.slab(.0,.0,2.13,5.261,"94b4ae",.0,.21,.63,SOFT)
		k.band(-.368,-2.347,.453,.197,"c4d8cf",.124,.152,SOFT,18)
		for u in [-1.,1.]:
			k.disk(.0,u*1.263,.772,"689a97",.187,.279,SOFT,20,.571)
			k.disk(.0,u*1.263,.553,"d9e0d1",.456,.112,SOFT,20),
		-.119 if open else .0,-.049 if step<4 else .0)
	_action("mat",v(5.091,.391,.836),2.134,4.556)
	_action("contact",v(5.093,1.344,.583),1.836,1.835)
	_action("pad_edge",at+v(-.261,-2.212,.127),1.782,1.951)
	_action("peg",v(4.697,-2.387,.642),1.691,1.826)
	_action("press",v(5.091,.396,.934),2.213,4.568)

func _phone() -> void:
	_piece("port",v(0.,5.237,.301),func(k):
		k.slab(.0,.0,3.794,1.787,STEEL,.0,.274,.261,METAL)
		k.bezel(0.,0.,3.658,1.62,.247,.058,.248,.048,"666c69")
		for side in [-1.,1.]:
			k.slab(1.675*side,.0,.154,.412,"5b5c55",.268,.027,.033,METAL)
		k.port(.0,.0,.266,2.923,1.065,"34505b"))
	_piece("seal",v(.0,5.246,.607),func(k):
		k.slab(.0,-.898,3.884,.162,"e6883b",.0,.192,.077,SOFT)
		for u in [-1.,1.]: k.slab(1.856*u,.0,.177,1.874,"e6883b",.0,.184,.084,SOFT),
		-.26 if step<4 else .0)
	if step<2: _piece("lint",v(.034,5.294,.732),func(k): k.grit(.0,.0,2.614,1.235,.0))
	if step<3: _piece("dust",v(.0,5.248,.701),func(k):
		for i in 7: k.disk(-.948+i*.307,sin(i*5.38)*.389,.084,"b2a38e",.0,.052,SOFT,8))
	_piece("guard",v(.0,3.841,.959),func(k):
		k.slab(.0,1.458,4.497,2.667,"b8bfc1",.0,.148,.297,METAL)
		k.bezel(0.,1.46,4.342,2.51,.268,.047,.137,.032,"7f8381")
		k.bezel(0.,1.51,2.615,.691,.196,.058,.146,.046,"777975")
		k.slab(.0,1.511,2.478,.559,INK_DARK,.113,.093,.158,SOFT)
		for i in 12:
			k.slab(-.91+i*.166,1.472,.062,.137,"b89155",.202,.018,0.,METAL)
		for u in [-1.,1.]:
			k.slab(u*1.576,2.066,.231,.094,"777e80",.144,.013,0.,INK)
			k.slab(u*1.576,1.858,.231,.094,"777e80",.144,.013,0.,INK)
		k.mark(.0,.78,.166,"USB",.321,"41484b")
		for u in [-1.,1.]: k.disk(u*1.714,.68,.192,"727f87",.148,.073,METAL,16),
		.0,-PI+.137 if step in [1,2,3,4] else .0)
	_action("shield",v(.0,5.237,.989),4.186,2.59)
	_action("clump",v(.0,5.296,.898),2.817,1.708)
	_action("socket_wipe",v(.0,5.194,.79),2.947,1.703)
	_action("seal",v(1.984,5.015,.768),1.911,1.961)
	_action("guard",v(.0,2.358,1.114),4.478,2.564)

func _tablet() -> void:
	var seated := step>=3
	var end := v(5.467,-7.794,.649) if seated else v(5.988,-4.571,.908)
	_piece("header",v(5.467,-7.794,.231),func(k):
		k.connector(.0,.0,2.411,.0,BLUE,seated),.0,.0,.0,str(seated))
	_piece("rib",v(5.97,-2.045,.178),func(k):
		k.slab(.0,.0,3.615,.389,STEEL,.0,.653,.113,METAL)
		k.slab(-1.271,.0,.517,.495,BRASS,.622,.162,.067,METAL))
	_piece("cable",Vector3.ZERO,func(k):
		var curve := v(5.316,-1.051,.941) if step>=2 else v(5.717,-1.033,.569)
		var turn := v(6.151,-2.251,.976) if step>=2 else v(7.416,-2.496,.864)
		var track := v(6.491,2.714,.649) if step>=4 else v(4.916,2.701,.987)
		k.ribbon([v(6.517,9.746,.542),v(6.349,6.574,.649),track,curve,turn,end],1.497),
		.0,.0,.0,str(step))
	_piece("tab",end,func(k):
		k.slab(0.,.117,1.743,.733,"2f5e92",.0,.102,.068)
		k.engraved_tab(0.,.117,1.694,.687,.089,.073,"326b9c")
		k.slab(.0,-.247,1.53,.142,BRASS,.0,.079,.042,METAL),
		.0 if seated else -.441)
	_anchor(5.832,-3.466,1.032,3.078,1,5)
	_action("strip",v(5.832,-3.466,1.094),3.148,1.838)
	_action("loop",v(6.51,-1.67,.691),2.97,2.491)
	_action("digitizer",end,2.297,1.879)
	_action("digitizer_jack",v(5.477,-7.794,.597),2.704,1.683)
	_action("track",v(5.926,2.713,.883),3.099,4.212)
	_action("tape",v(5.832,-3.466,1.012),3.247,1.844)

func _arcade() -> void:
	_piece("stick",v(0.,1.612,.192),func(k):
		k.slab(.0,.0,7.806,6.512,"2c393f",.0,.108,.452,SOFT)
		for i in 4:
			k.push(.0,.0,.092,i*PI*.5)
			k.slab(.0,2.445,1.725,.928,CREAM,.0,.278,.172)
			k.slab(.0,1.973,.714,.329,"db6243",.0,.321,.076)
			k.pop()
		k.disk(.0,.0,1.572,RUBBER,.063,.226,SOFT,36)
		k.disk(.0,.0,1.296,"444650",.246,.196,RESIN,32)
		k.disk(.0,.0,.721,STEEL,.437,.364,METAL,28)
		k.disk(.0,.0,.354,"717779",.781,.146,METAL,20))
	var free := step in [3,4]
	var end := v(1.203,.429,.812) if step>=4 else v(-1.419,2.114,.741)
	_pin("post",v(1.203,.429,.293))
	_piece("spring",Vector3.ZERO,func(k):
		var points := [v(.0,.151,.629)]
		for i in 22:
			var theta := i*TAU/12.
			points.append(v(.881*sin(theta),1.612-.881*cos(theta),.647+i*.014))
		points.append(end)
		k.wire(points,.088,BRASS,METAL,2,10),.0,.0,.0,str(step>=4))
	var gate_z := -3.055 if free else 1.617
	_piece("gate",v(.0,gate_z,.934),func(k):
		k.band(.0,.0,2.591,.863,"cf4645",.0,.288,RESIN,32)
		for u in [-1.,1.]:
			k.slab(2.947*u,.0,2.252,1.889,"ca4642",.0,.264,.389)
			k.disk(3.291*u,.0,.482,"432b34",.225,.092,SOFT,20)
		k.slab(0.,-2.161,1.231,.389,"ffd179",.244,.09,.122),
		.0,.0)
	for i in 2: _captive(i,3.291*(i*2.-1.),gate_z,1.026,i+1,7-i)
	_action("gate",v(.0,3.679,1.119),4.761,2.056)
	_action("return_leg",v(-1.419,2.114,.766),1.781,1.781)
	_action("hook",v(1.203,.429,.812),1.631,1.593)
	_action("center",v(.0,-5.111,1.242),4.538,2.026)

func _handheld() -> void:
	var out := step in [3,4]
	var unplugged := step>=2 and step<6
	var x := 7.219 if out else 8.727
	var z := -1.967 if out else 1.213
	var end := v(4.736,-.608,.808) if unplugged else v(4.208,2.273,.662)
	for i in 2: _pin("peg"+str(i),v(7.311+i*2.831,2.61,.328))
	_piece("plate",v(8.727,1.213,.137),func(k):
		k.slab(.0,.0,4.667,4.285,"b9b9b5",.0,.118,.427,METAL)
		k.disk(.0,.0,1.384,VOID,.093,.123,SOFT,26))
	_piece("module",v(x,z,.401),func(k):
		k.slab(.0,.0,3.919,3.691,"353a41",.0,.244,.46,SOFT)
		k.disk(.0,.0,1.421,INK_DARK,.241,.242,RESIN,28)
		k.disk(.0,.0,1.005,STEEL,.451,.167,METAL,24)
		k.disk(.0,.0,.49,"889195",.608,.144,METAL,18)
		for u in [-1.,1.]:
			k.disk(u*1.416,1.397,.31,"877c61",.249,.052,METAL,16)
			k.disk(u*1.416,1.397,.205,VOID,.297,.035,INK,14),
		.079 if out else .0,.0,.102 if step<3 else .0)
	if step<4: _piece("crumb",v(8.47,1.141,.427),func(k): k.grit(.0,.0,1.968,1.277,.0))
	_piece("socket",v(4.208,2.273,.207),func(k):
		k.connector(.0,.0,2.13,.0,"dccdb1",not unplugged),.0,.0,.0,str(unplugged))
	_piece("latch",v(4.208,2.716,.571),func(k):
		k.slab(.0,-.206,2.119,.502,"343c47",.0,.219,.111),
		.0,1.202 if step>0 and step<7 else .0)
	_piece("ribbon",Vector3.ZERO,func(k):
		k.ribbon([v(x-1.337,z-.539,.743),v(x-2.137,z-.629,.891),v(5.114,.116,.741),end],.985),
		.0,.0,.0,str(out)+str(unplugged))
	_piece("tab",end,func(k):
		k.slab(.0,.0,1.193,.774,BLUE,.0,.169,.083),-.429 if unplugged else .0)
	_action("tab",v(4.208,2.698,.611),2.427,1.736)
	_action("flex_out",v(4.208,2.066,.876),1.753,1.589)
	_action("module",v(x,z,.976),3.615,3.571)
	_action("crumb",v(8.47,1.141,.649),2.582,2.195)
	_action("locate",v(x,z,.976),3.58,3.445)
	_action("flex_in",end,1.856,1.582)
	_action("stick_jack",v(4.208,2.273,.618),2.436,1.762)
	_action("lock",v(4.208,2.696,.847),2.34,1.742)

func _synth() -> void:
	var seated := step>=4
	var end := v(.0,-3.546,.634) if seated else v(.593,-.783,.834)
	_piece("slot",v(.0,-3.634,.216),func(k):
		k.connector(0.,0.,8.021,.0,CREAM,seated),.0,.0,.0,str(seated))
	for i in 2:
		var free := step>=i+2 and step<5
		var u := i*2.-1.
		_piece("latch"+str(i),v(u*4.451,-3.621,.421),func(k):
			k.slab(.0,.0,.727,1.471,"d66141",.0,.329,.162)
			k.slab(.0,.411,.523,.316,CREAM,.299,.112,.053),
			.0,-.754 if free else .0)
	_piece("clamp",v(.0,-4.231,.591),func(k):
		k.slab(.0,.321,7.934,.773,"45474a",.0,.207,.091)
		k.slab(.0,.492,6.261,.158,STEEL,.184,.083,.057,METAL),
		.0,-.798 if step in [3,4] else .0)
	_piece("bus",end,func(k):
		k.slab(0.,1.362,6.95,3.519,"d6c19b",.0,.138,.092)
		for i in 25:
			k.slab(-3.132+i*.261,1.339,.103,3.319,"b17544",.138,.021,0.,METAL)
		k.slab(0.,.183,7.189,.571,"386c91",.162,.122,.072),
		.0 if seated else -.113,.0,.0 if seated else .069)
	_piece("fold",Vector3.ZERO,func(k):
		k.ribbon([v(.0,2.827,.342),v(-.071,1.192,.667),v(.0,.0,.677)],
			6.319,"ddb47d"))
	_anchor(.0,.133,.984,7.59,1,6)
	_action("anchor",v(.0,.133,1.12),7.714,1.689)
	_action("pin_a",v(-4.451,-3.621,.627),1.912,1.973)
	_action("pin_b",v(4.451,-3.621,.627),1.912,1.973)
	_action("bus",end,6.921,1.729)
	_action("keybed",v(.0,-3.634,.595),7.927,1.814)
	_action("bar_down",v(.0,-4.138,.936),7.847,1.778)
	_action("tape",v(.0,.133,1.102),7.714,1.651)

func _laptop() -> void:
	var out := step in [3,4]
	var raised := step in [2,5]
	var z := -2.368 if out else -6.231
	_piece("slot",v(.0,-6.252,.271),func(k):
		k.connector(0.,0.,8.636,.0,"dad4bb",not out),.0,.0,.0,str(out))
	_piece("slot_b",v(.0,-2.163,.233),func(k):
		k.connector(0.,0.,8.739,.0,"dad4bb",true)
		k.slab(.0,1.684,8.356,2.811,"296946",.093,.183,.194,LAMINATE)
		for i in 37:
			if i not in [11,12]:k.slab(-3.952+i*.2194,.388,.131,.432,BRASS,.265,.068,0.,METAL)
		for i in 4:
			k.slab(-3.091+i*2.078,1.762,1.648,1.838,INK_DARK,.261,.193,.073,SOFT)
			for j in 6:
				k.slab(-3.746+i*2.078+j*.263,.881,.107,.223,SILVER,.274,.088,0.,METAL)
		k.module_ink(8.356,1.762,.454))
	_piece("memory",v(.0,z,.839 if out else .551),func(k):
		k.slab(0.,1.536,8.453,3.146,"32684b",.0,.196,.182,LAMINATE)
		for i in 4:
			k.slab(-3.091+i*2.078,1.917,1.68,1.748,"303338",.191,.203,.081,SOFT)
			for j in 6:
				k.slab(-3.746+i*2.078+j*.263,.972,.114,.247,SILVER,.182,.117,0.,METAL)
		k.module_ink(8.453,1.917,.394)
		for i in 37:
			if i in [11,12]: continue
			k.slab(-3.952+i*.2194,.154,.14,.596,BRASS,.162,.127,0.,METAL),
		.0,-.168 if raised else .0)
	if step<4: _piece("dust",v(-1.256,z+.229,1.132 if out else .781),func(k):
		k.grit(.0,.0,3.847,.521,.0))
	for i in 2:
		var free := step>=i+1 and step<6
		var side := i*2.-1.
		_piece("clip"+str(i),v(side*(4.916 if free else 4.362),-4.569,.517),func(k):
			k.slab(0.,0.,.482,3.664,"bfc2c5",.0,.193,.119,METAL)
			k.slab(-side*.146,.755,.779,.483,"e86e46",.129,.327,.158),
			-.186*side if free else .0)
	_action("clip_l",v(-4.336,-3.833,.845),1.869,2.625)
	_action("clip_r",v(4.336,-3.833,.845),1.869,2.625)
	_action("slide",v(.0,-4.249,.969),7.718,2.377)
	_action("contacts",v(-.433,-2.131,1.176),7.902,1.614)
	_action("bank",v(.0,-1.588,1.203),8.009,2.716)
	_action("bank_slot",v(.0,-6.252,.641),8.387,1.574)
	_action("flat",v(.0,-3.724,1.061),7.982,1.923)

func _mini() -> void:
	var aside := step in [3,4]
	var connected := step==0 or step==6
	var pod_x := 3.24 if aside else -3.645
	var jack := v(4.638,4.449,.657)
	var end := jack if connected else v(1.077,3.624,.724)
	_piece("filter",v(-3.645,-.786,.221),func(k):
		k.slab(.0,.0,6.767,6.894,VOID,.0,.123,.611,SOFT)
		for i in 18:
			k.slab(-2.981+i*.352,.0,.116,6.031,"787768",.122,.073,0.,METAL)
			k.slab(.0,-2.981+i*.352,6.03,.113,"8e8a79",.186,.071,0.,METAL))
	if step<4: _piece("clog",v(-3.685,-.924,.512),func(k):
		k.grit(.0,.0,6.169,5.778,.0)
		k.grit(-.37,1.689,3.485,1.763,.049))
	_piece("pod",v(pod_x,-.786,.883 if aside else .731),func(k):
		k.slab(.0,.0,6.672,6.63,"303841",.0,.129,.84,SOFT)
		k.fan(.0,.0,3.187,.122,"d0a167",11))
	_piece("rail",v(.0,2.622,.72),func(k):
		k.slab(.0,.0,13.891,.432,COPPER,.0,.181,.158,METAL)
		k.slab(-2.452,.0,1.465,.861,"e4ac55",.114,.209,.139),
		.0,-.48 if step in [2,3,4] else .0)
	_piece("wire",Vector3.ZERO,func(k):
		for i in 2:
			k.wire([v(pod_x,2.098,1.021),v(pod_x*.55,3.07+i*.189,.906),end+Vector3.RIGHT*.174*i],
				.094,VERMILION if not i else VOID),.0,.0,.0,str(aside)+str(connected))
	_piece("header",v(4.638,4.449,.213),func(k):
		k.connector(.0,.0,1.837,.0,CREAM,connected),.0,.0,.0,str(connected))
	_piece("plug",end,func(k):
		k.slab(.0,.0,1.537,.93,CREAM,.0,.266,.146)
		k.slab(.0,.0,.972,.442,"b8a687",.24,.109,.063),
		.0 if connected else -.171)
	_action("unplug",end,2.093,1.757)
	_action("rail",v(-2.452,2.622,.875),2.879,1.731)
	_action("pod",v(pod_x,-.786,1.02),5.978,6.106)
	_action("grille",v(-3.645,-.911,.566),6.086,5.984)
	_action("fan_home",v(pod_x,-.786,1.141),6.098,6.117)
	_action("fan_plug",end,1.87,1.627)
	_action("fan_header",jack,2.198,1.789)

func _gpu() -> void:
	var left := step in [5,6,7]
	var x := -6.206 if left else 2.535
	_piece("chip",v(2.535,.0,.196),func(k):
		k.slab(.0,.0,6.861,6.664,"235c46",.0,.171,.188,LAMINATE)
		k.slab(.0,.0,4.466,4.239,"a8b0b5",.163,.192,.129,METAL)
		k.slab(.0,.0,3.906,3.663,"667885",.341,.063,.061,GLASS)
		for i in 11:
			for u in [-1.,1.]:
				k.slab(-2.566+i*.514,2.659*u,.291,.573,SILVER,.199,.167,.041,METAL)
				k.slab(-2.566+i*.514,2.659*u,.309,.289,"b49a63",.335,.076,.049))
	if step<6: _piece("dry",v(2.535,.0,.62),func(k): k.dry_compound())
	elif step>=7: _piece("fresh",v(2.535,.0,.643),func(k):
		k.pill(.0,.0,.625,.526,"d8d6cf",.063,.163,SOFT))
	_piece("sink",v(x,.0,.734),func(k):
		k.slab(0.,0.,8.146,8.036,"994b2f",.0,.194,.614,METAL)
		k.slab(.0,.0,7.911,7.807,COPPER,.159,.144,.469,METAL)
		k.slab(.0,.0,5.602,5.409,"d19a68",.263,.161,.279,METAL)
		for i in 12: k.slab(-2.316+i*.419,.0,.183,4.846,"a25431",.412,.134,.074,METAL))
	for i in 4:
		var side := 1. if i%2 else -1.
		var row := -1. if i<2 else 1.
		_captive(i,x+side*3.195,3.196*row,.991,[1,3,4,2][i],[9,11,12,10][i])
	_action("chamber",v(x,.0,1.156),5.784,5.778)
	_action("old",v(2.535,.0,.647),4.116,3.948)
	_action("die",v(2.535,.0,.624),4.119,4.007)
	_action("sink",v(x,.0,1.191),5.978,5.998)
