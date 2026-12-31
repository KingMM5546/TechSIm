extends RefCounted
## Three real 3D sections on a diagnostic viewer. Material differences only
## represent observations the current case permits. A hidden defect cannot
## leak into the image, even if the source profile knows the failure.
const Modules=preload("res://bench/modules.gd")
const Components=preload("res://bench/components.gd")
const Hardware=preload("res://bench/hardware.gd")
const Controller=preload("res://bench/controller.gd")
const Jig=preload("res://bench/jig.gd")
const ServiceParts=preload("res://bench/neighborhood/interventions.gd")
const Devices=preload("res://shop/new_devices.gd")
# Service steps exposing each part with and without the fault. These
# small cutaways are rendered from the same meshes as the open housing.
const SAMPLE:={"router":[0,3],"speaker":[1,3],"reader":[1,2],"handheld":[3,4],"radio":[0,3],"phone":[1,3]}
const INTERVAL:=12.
const BOARD="225849"
const BASE="152c31"
const GOLD="deb161"
const STEEL="adb4b3"
const SILK="d3ddaf"
const GUIDE="eed693"
const RED="ce482c"
const FIBER="ad8860"
const PLUG="efe6c9"
var h
var g
var kind:=""
var issue:=-1

func build(root:Node3D,d,hub,defect:int):
	h=hub
	g=d.geo
	kind=d.kind
	issue=defect
	for i in 3:
		var module:Node3D=g.group(root,Vector3.RIGHT*(i*INTERVAL))
		var panel:Node3D=g.group(module)
		_board(panel,i)
		match i:
			0:_edge(panel,d.b.r.casefile)
			1:_feed(panel,d.b.r)
			2:_local(panel,d)

func cleanup():
	h=null
	g=null

func _text(surface:Node3D,x:float,z:float,value:String,y:=.041,px:=.469,col:=SILK):
	h.legend(surface,Vector3(x,y,z),value,px,col,true)

func _board(p:Node3D,index:int):
	preload("res://bench/live/plate.gd").new().carrier(p,index)
	if index>0:_text(p,3.867,-2.686,"HARNESS" if index==1 else "MODULE",.028,.277)

func _edge(p:Node3D,casefile:Dictionary):
	# Same plating, pitch, mask, serial and residue as the real service face.
	var p1:=preload("res://bench/return_side.gd").new()
	var seat:Node3D=g.group(p,Vector3(0.,.0,.236))
	seat.name="P1 crop"
	seat.scale=Vector3(1.251,1.,1.059)
	p1.edge_crop(seat)
	Jig.contact_strip(seat,Vector3.UP*(Jig.FINGERS_AT.y-.24),issue in [1,6],casefile)
	_text(p,0.,2.712,"P1     /     "+str(p1.TERMINALS),.041,.411)

func _feed(p:Node3D,r:Dictionary):
	var lifted:=issue==2
	_text(p,-3.76,-2.62,"J1")
	_text(p,-3.88,1.247,"L1")
	var j:=Jig.new()
	j.hw=g
	# The angle under a proud shell deliberately conceals the type of
	# mount. Showing the station finish here would give away a second fault.
	var mount:=not lifted and preload("res://bench/teardown.gd").soldered(r)
	j._link(p,Vector3(-.112,.249,1.425),issue==3,mount)
	# Look across the same three-contact plug as on side A. A proud
	# connector masks the link in both ambiguous cases until removed.
	var deck:Node3D=g.group(p,Vector3(0.,0.,-1.406))
	deck.name="J1 crop"
	deck.rotation.y=PI*.5
	deck.scale=Vector3(1.237,1.128,3.986)
	var mouth:Node3D=g.group(deck,Vector3(0.,.328,0.))
	j.stock.socket(mouth)
	var shell:Node3D=g.group(deck,Vector3(-1.978 if lifted else -.767,.756 if lifted else .561,0.))
	j.stock.plug(shell,lifted)
	for i in j.stock.WIRE_COLORS.size():
		var center:=(i-1)*.303
		g.box(shell,Vector3(-.793,.306,center),Vector3(.13,.092,.131),j.stock.WIRE_COLORS[i],.041)
	for side in [-1.,1.]:
		g.box(p,Vector3(side*3.411,.099,-1.131),Vector3(1.151,.121,.14),GUIDE)
		g.box(p,Vector3(side*3.774,.111,-1.57),Vector3(.096,.118,1.013),GUIDE)
func _local(p:Node3D,d):
	var base:Node3D=g.group(p,Vector3(-2.431,.116,.289))
	g.box(base,Vector3(0.,-.038,0.),Vector3(4.97,.206,4.673),BASE,.213)
	_text(p,-3.653,-2.654,"LOCAL",.037,.356)
	match kind:
		"router","speaker","reader","handheld","radio","phone":_exposed(base,d)
		"pad":_lead(base)
		"tv","camera","tablet","synth":_ribbon(base)
		"laptop":_memory(base)
		"gpu","pc":_contact(base)
		"console","mini":_cooler(base)
		"player":_belt(base)
		"mouse":_encoder(base)
		"keyboard","arcade":_spring(base)
	_module(p,d)

func _exposed(parent:Node3D,d):
	var sample:Node3D=g.group(parent)
	sample.name="ServiceDetail"
	var hw:=Hardware.new(kind)
	var state:Dictionary=d.b.r.duplicate(true)
	state.step=SAMPLE[kind][0 if issue==0 else 1]
	var parts:={"td_main":sample,"fasteners":sample}
	for i in ServiceParts.LOOSE.get(kind,{}).values():parts["td_aux"+str(i)]=sample
	ServiceParts.new().show(hw,state,parts)
	Components.arrange(sample,Vector3(0.,.146,.0),Vector3(4.696,1.69,4.21))

func _module(parent:Node3D,d):
	# The right well shows the ticket's approved module, with the original
	# materials and mounting orientation from the sectional parts mat.
	var stage:=Node3D.new()
	parent.add_child(stage)
	var hw=Controller.new() if kind=="pad" else Hardware.new(kind)
	var state:Dictionary=d.b.r.duplicate(true)
	# The right mount shows the removable assembly. A healthy mount
	# must not reintroduce dirt or a loose plug from its first work step.
	if kind in Devices.IDS:state.step=Devices.STEPS[kind].size()
	var id:String=Modules.DATA[kind][Modules.PART]
	var components:=Components.populate(hw,state,stage,id)
	var housing:Node3D=g.group(parent,Vector3(2.596,.162,.131))
	g.box(housing,Vector3.ZERO,Vector3(4.29,.235,4.323),BASE,.158)
	for i in 9:
		g.box(housing,Vector3((i-4)*.421,.163,1.596),Vector3(.251,.082,1.02),GOLD,.043)
	var carrier:Node3D=g.group(housing)
	if issue==7:
		carrier.position=Vector3(0.,.536,-.581)
		carrier.rotation.z=.186
		carrier.rotation.y=-.123
	g.box(carrier,Vector3(0.,.249,.049),Vector3(4.014,.117,3.574),"285948",.075)
	for i in 9:g.box(carrier,Vector3((i-4)*.421,.323,1.572),Vector3(.165,.04,.53),GOLD,.021)
	var module:Node3D=components[id]
	module.reparent(carrier,false)
	var orientation:=Basis.IDENTITY
	if kind=="pc":orientation=Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,PI*.5)
	Components.arrange(module,Vector3(0.,.324,.027),Vector3(3.946,1.629,3.401),orientation)
	stage.free()
	g.box(housing,Vector3(0.,.235,2.028),Vector3(4.123,.248,.29),PLUG,.056)
	for side in [-1.,1.]:
		g.box(housing,Vector3(2.171*side,.124,1.649),Vector3(.244,.131,.132),GUIDE)
		g.box(carrier,Vector3(1.914*side,.242,1.649),Vector3(.179,.123,.132),GUIDE)

func _lead(p:Node3D):
	g.box(p,Vector3(0.,.312,-1.291),Vector3(3.348,.489,.927),PLUG,.13)
	var shift:=.839 if issue==0 else .0
	for side in [-1.,1.]:
		g.box(p,Vector3(.584*side,.342,-.573),Vector3(.277,.146,.986),GOLD)
		g.flex(p,[Vector3(.587*side,.47,.259+shift),Vector3(.767*side,.393,1.475),Vector3(1.329*side,.441,2.188)],.142,RED if side<0. else "42474a")
	g.box(p,Vector3(0.,.423,-.344+shift),Vector3(3.03,.558,1.077),PLUG,.119)
	g.box(p,Vector3(0.,.748,-.36+shift),Vector3(1.496,.222,.644),STEEL,.055)

func _ribbon(p:Node3D):
	var strip:Node3D=g.group(p)
	if issue==0 and kind!="tv":
		strip.position=Vector3(.317,.036,.797)
		strip.rotation.y=.208
	for side in [-1.,1.]:
		g.box(p,Vector3(0.,.31,side*1.708),Vector3(4.164,.477,.724),PLUG,.118)
		g.box(p,Vector3(0.,.543,side*1.83),Vector3(3.91,.248,.429),"4c575c",.058)
	for k in 2:
		var side:=1. if k==0 else -1.
		var fold:Node3D=g.group(strip,Vector3(0.,.479,side*.755))
		if issue==0 and kind=="tv":
			fold.position.y+=.316
			fold.rotation.x=side*.336
		g.box(fold,Vector3.ZERO,Vector3(3.42,.085,1.642),"b96529")
		for i in 17:g.box(fold,Vector3((i-8)*.191,.052,.0),Vector3(.069,.022,1.617),GOLD)
	if issue==0 and kind=="tv":g.box(strip,Vector3(0.,1.13,0.),Vector3(3.538,.102,.132),"f5ce8e")

func _memory(p:Node3D):
	g.box(p,Vector3(0.,.269,0.),Vector3(4.62,.286,2.634),BOARD,.167)
	for i in 4:
		g.box(p,Vector3((i-1.5)*.973,.522,.0),Vector3(.76,.295,1.431),"171a1e",.065)
	for i in 14:g.box(p,Vector3((i-6.5)*.26,.438,1.083),Vector3(.163,.043,.349),GOLD)
	for side in [-1.,1.]:
		var pin:=Vector3(2.088*side,.523,0.)
		if issue==0 and side>0.:pin.z+=1.079
		g.box(p,pin,Vector3(.461,.438,1.462),STEEL,.06).rotation.y=-pin.z*.65

func _contact(p:Node3D):
	g.box(p,Vector3(0.,.264,0.),Vector3(4.49,.254,4.161),BOARD,.217)
	g.box(p,Vector3(0.,.464,0.),Vector3(3.771,.331,3.59),STEEL,.143)
	g.box(p,Vector3(0.,.688,0.),Vector3(3.086,.168,2.988),"5c6365",.126)
	for i in 10:
		var width:=1.34+.286*sin(i*1.76) if issue==0 else 2.914
		g.box(p,Vector3(-1.464+width*.5,.801,(i-4.5)*.294),Vector3(width,.068,.32),"dddee0",.048)

func _cooler(p:Node3D):
	if kind=="console":
		for i in 13:
			g.box(p,Vector3((i-6)*.326,.434,.0),Vector3(.141,.723,3.681),STEEL,.061)
	else:
		for i in 9:
			var blade:Node3D=g.group(p,Vector3.UP*.372)
			blade.rotation.y=i*TAU/9.
			g.box(blade,Vector3(1.186,.0,.0),Vector3(1.622,.297,.548),"677374",.137).rotation.y=.337
		g.disk(p,Vector3.UP*.435,.669,.482,GOLD)
	if issue==0:_lint(p,.098,.402,1.885)

func _lint(p:Node3D,x:float,z:float,r:float):
	for i in 37:
		var point:=Vector3(x+cos(i*1.617)*r*.837,.922+.047*cos(i),z+sin(i*.433)*r*.428)
		g.disk(p,point,r*.201,.12,FIBER if i%3 else "775c48",r*.111)

func _belt(p:Node3D):
	for side in [-1.,1.]:
		g.disk(p,Vector3(1.263*side,.429,0.),.878,.491,STEEL)
		g.disk(p,Vector3(1.263*side,.743,0.),.476,.199,GOLD)
		g.disk(p,Vector3(1.263*side,.867,0.),.188,.127,BASE)
	for i in [-1.,1.]:
		var z:float=i*.771
		g.flex(p,[Vector3(-1.96,.792,0.),Vector3(-1.348,.792,z),Vector3(.096,.742,z),
			Vector3(1.327,.756,z+1.016 if issue==0 else z),Vector3(1.997,.757,1.146 if issue==0 else 0.)],.09,"101316",8)

func _encoder(p:Node3D):
	g.disk(p,Vector3.UP*.36,1.954,.414,"929990")
	for i in 18:
		var cut:Node3D=g.group(p,Vector3.UP*.641)
		cut.rotation.y=TAU*i/18.
		g.box(cut,Vector3(1.426,0.,0.),Vector3(.648,.068,.266),BASE,.07)
	g.disk(p,Vector3.UP*.663,.861,.275,STEEL)
	g.disk(p,Vector3.UP*.814,.397,.074,BASE)
	if issue==0:_lint(p,.7,.837,1.138)

func _spring(p:Node3D):
	for side in [-1.,1.]:
		g.box(p,Vector3(1.57*side,.369,-.329),Vector3(1.086,.549,2.284),PLUG,.163)
		g.box(p,Vector3(1.57*side,.601,-.321),Vector3(.596,.198,1.753),BASE,.119)
	var lifted:=.811 if issue==0 else .0
	g.flex(p,[Vector3(-1.564+lifted,.776+lifted*.35,-1.256),Vector3(-1.564+lifted,.698+lifted*.35,.885),
		Vector3(-1.191,.684,1.173),Vector3(1.195,.684,1.173),Vector3(1.577,.691,.885),Vector3(1.577,.776,-1.264)],.144,STEEL,8)
	if kind=="arcade":
		for i in 5:g.ring(p,Vector3(0.,.298+.157*i,-.378),.813,GOLD)
