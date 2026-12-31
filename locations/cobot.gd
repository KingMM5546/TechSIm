extends "res://locations/stock.gd"
## Twin reach unit. The pedestal, optic housing and arm segments share
## meshes between every line. Only the rigid links change transform.
const HUMERUS:=.482
const ULNA:=.467
const BONE3:="f2e7cf"
const ANVIL:="222d2d"
const STEEL:="788483"
const PEARL:="dfdccd"
const COPPER:="c3783c"
const AMBER:="fab253"
const AQUA:="88fad7"
const PROBE:=.176
var rig:Node3D
var reader:=preload("res://locations/line_optic.gd").new()
var moving:Node3D
var parked:MeshInstance3D
var arms:=[]
var index:=0
var _charge:MeshInstance3D
var _target:=-1.
var power:=0.
var active:=false
var _dial:=0.
var last_phase:=-10.

func mount(parent:Node3D,at:Vector3,id:int,size:=1.):
	index=id
	rig=group(parent,"Twin %02d"%(id+1),at)
	rig.scale=Vector3.ONE*size
	reader.mount(rig)
	moving=group(rig,"Articulation")
	install(moving,"Ceramic turret",_body)
	_charge=install(moving,"Receiver",_eye)
	_charge.hide()
	for s in SIDES:
		var shoulder:=Vector3(.299*s,.893,-.139)
		var arm:={"side":s,"shoulder":shoulder}
		arm.link=install(moving,"Upper",_upper)
		arm.forearm=install(moving,"Forearm",_lower)
		arm.fingers=install(moving,"Driver" if s>0. else "Probe",_hand.bind(s>0.))
		arms.append(arm)
	pose(.0,0.)
	parked=install(rig,"Resting pose",_rest)
	moving.hide()

# Batch stationary links with the pedestal. All nine bays share this one
# exact rest mesh. A working pair swaps to six individually posed tools.
func _rest():
	_body()
	for arm in arms:
		frame=arm.link.transform
		_upper()
		frame=arm.forearm.transform
		_lower()
		frame=arm.fingers.transform
		_hand(arm.side>0.)
	frame=Transform3D.IDENTITY

func target(on:bool,immediate:bool):
	active=on
	_target=1. if active else .0
	_charge.visible=active
	reader.optic.visible=active
	if immediate or active:reader.point(_dial)
	if immediate and power!=_target:pose(_target,_dial)

func advance(dt:float):
	if not active and power==0.:return
	_dial=fmod(_dial+dt*2.67,TAU)
	pose(move_toward(power,_target,dt*1.72),_dial)
	if active:reader.point(_dial)

func pose(amount:float,phase:float):
	power=amount
	if parked and parked.visible!=(power==0.):
		parked.visible=power==0.
		moving.visible=power>0.
	last_phase=phase
	for arm in arms:
		var side:float=arm.side
		var v:=phase+.362*index+side*.483
		var resting:=Vector3(.407*side,.558,.081)
		var target3:=Vector3(side*.139+.035*sin(v),.399+.048*(1.+cos(v*2.)),.116+.049*cos(v))
		var wrist:=resting.lerp(target3,power)
		var shoulder:Vector3=arm.shoulder
		var delta:=wrist-shoulder
		var radius:=delta.length()
		var direction:=delta/radius
		var along:=(radius*radius+HUMERUS*HUMERUS-ULNA*ULNA)/(2.*radius)
		var pole:=Vector3.BACK.cross(direction).normalized()*side
		var elbow:=shoulder+along*direction+pole*sqrt(maxf(.0,HUMERUS*HUMERUS-along*along))
		arm.link.transform=Transform3D(_sleeve(elbow-shoulder),shoulder)
		arm.forearm.transform=Transform3D(_sleeve(wrist-elbow),elbow)
		arm.fingers.transform=Transform3D(Basis(UP,.198*side*power*sin(v*2.)),wrist)

# Keep the cable channel on the outside of each bending joint. A stable
# fore-aft reference avoids half-turns near the folded pose.
func _sleeve(span:Vector3)->Basis:
	var y:=span.normalized()
	var x:=y.cross(BACK).normalized()
	return Basis(x,y,x.cross(y).normalized())

func _body():
	# Rear service spine and pivot sleeve, kept behind the transfer rails.
	lathe(0.,.0,-.454,[Vector2(.162,.0),Vector2(.179,.014),Vector2(.179,.058),
		Vector2(.164,.071),Vector2(.156,.253)],ANVIL,METAL,24)
	for i in 12:
		var a:=TAU*i/12.
		post(.161*sin(a),.061,-.454+.161*cos(a),.011,.014,STEEL,SCREW,6)
	ring(0.,.131,-.454,.168,.014,.048,BONE3,PAINT,24)
	ring(0.,.198,-.454,.169,.011,.013,AQUA,LIGHT,24)
	post(0.,.23,-.454,.132,.323,STEEL,METAL,24,.124)
	for i in 8:ring(0.,.293+i*.026,-.454,.139,.021,.014,ANVIL,BLACK,18)
	beam(Vector3(.0,.428,-.454),Vector3(.0,.811,-.207),.229,.202,ANVIL,METAL,.027)
	for side in SIDES:
		pipe(Vector3(.104*side,.396,-.376),Vector3(.107*side,.714,-.177),.033,STEEL,METAL,12)
		hose([Vector3(.079*side,.173,-.533),Vector3(.164*side,.388,-.547),
			Vector3(.192*side,.585,-.444),Vector3(.133*side,.773,-.272)],.019,PAD,BLACK,4)
	# Inclined ivory optical head, dark underside and a ringed sensor.
	lathe(.0,.0,-.149,[Vector2(.093,.598),Vector2(.121,.618),Vector2(.164,.741),
		Vector2(.183,.762),Vector2(.19,.917),Vector2(.152,.962)],BONE3,PAINT,20)
	post(.0,.591,-.149,.089,.029,COPPER,BRASS,20)
	post(.0,.547,-.149,.082,.046,IRON,METAL,20)
	post(.0,.535,-.149,.067,.021,AQUA,LIGHT,20)
	box(.0,.903,-.152,.511,.168,.206,ANVIL,METAL,.031)
	box(.0,.923,-.107,.411,.122,.186,PEARL,PAINT,.027)
	for j in 7:box((j-3)*.029,.987,-.094,.014,.009,.097,COAL,BLACK,.002)
	push(.0,.767,.033,.0,PI*.5-.126)
	post(.0,.0,.0,.103,.042,CARBON3,METAL,24,.091)
	post(.0,.037,.0,.09,.021,STEEL,METAL,24,.083)
	ring(.0,.047,.0,.079,.014,.029,ANVIL,BLACK,24)
	post(.0,.068,.0,.061,.013,"325f64",POLISH,22)
	ring(.0,.082,.0,.048,.007,.006,AQUA,LIGHT,22)
	post(.0,.084,.0,.029,.006,"193435",POLISH,18)
	post(-.013,.092,-.012,.007,.001,"d4ffdc",LIGHT,10)
	pop()
	for s in SIDES:
		var x:=s*.299
		# Sealed shoulder bearing with two machined races.
		push(x,.893,-.139,.0,PI*.5)
		post(.0,-.107,.0,.122,.195,ANVIL,METAL,22)
		ring(.0,.079,.0,.116,.019,.017,STEEL,METAL,22)
		post(.0,.096,.0,.101,.029,COAL,BLACK,22,.085)
		ring(.0,.121,.0,.071,.011,.009,STEEL,METAL,22)
		post(.0,.128,.0,.042,.018,ANVIL,METAL,18,.032)
		pop()
		hose([Vector3(x*.61,.918,-.181),Vector3(x*.703,1.014,-.245),
			Vector3(x,1.02,-.193),Vector3(x,.975,-.174)],.014,BLACK_CORD,BLACK,4,6)
		for i in 3:box(x+.021*s*(i-1),.894,.006,.009,.046,.006,AQUA,LIGHT,.002)

const CARBON3:="213134"
const BLACK_CORD:="302c27"

func _eye():
	push(.0,.767,.033,.0,PI*.5-.126)
	post(.0,.092,.0,.031,.004,"aefde4",LIGHT,18)
	pop()
	for side in SIDES:
		box(.209*side,.896,-.024,.053,.024,.012,AQUA,LIGHT,.003)

func _upper():
	post(.0,.0,.0,.073,HUMERUS,ANVIL,METAL,16)
	lathe(.0,.0,.0,[Vector2(.074,.087),Vector2(.081,.104),Vector2(.083,.151),Vector2(.066,.309),
		Vector2(.06,.327)],CARBON3,METAL,14)
	for i in 5:
		post(0.,.136+i*.028,.0,.089-i*.003,.014,COPPER,BRASS,16)
	for i in 4:post(0.,.292+i*.021,.0,.077,.014,ANVIL,BLACK,16)
	box(.0,.196,.068,.112,.197,.044,ANVIL,METAL,.016)
	box(.0,.196,.089,.07,.128,.011,STEEL,METAL,.005)
	box(.0,.196,.096,.019,.104,.006,AQUA,LIGHT)
	# The harness ends inside the bearing clearances at each end.
	hose([Vector3(.0,.018,-.053),Vector3(.044,.129,-.109),Vector3(.064,.26,-.124),
		Vector3(.03,.398,-.115),Vector3(.0,.465,-.062)],.012,BLACK_CORD,BLACK,4,7)
	_hub(HUMERUS,.091)

func _hub(y:float,r:float):
	push(.0,y,.0,.0,PI*.5)
	post(.0,-r,.0,r,2.*r,ANVIL,METAL,18)
	post(.0,r*.931,.0,r*.876,.021,STEEL,METAL,20,r*.781)
	post(.0,r+.011,.0,r*.709,.029,CARBON3,METAL,18,r*.638)
	ring(.0,r+.038,.0,r*.513,.007,.006,BRONZE,BRASS,16)
	post(.0,r+.039,.0,r*.332,.009,STEEL,METAL,8)
	pop()

func _lower():
	post(.0,.0,.0,.057,ULNA,CARBON3,METAL,14)
	lathe(.0,.0,.0,[Vector2(.069,.078),Vector2(.093,.107),Vector2(.102,.147),Vector2(.099,.211),
		Vector2(.074,.341),Vector2(.061,.363)],BONE3,PAINT,18)
	for i in 3:post(.0,.352+i*.021,.0,.068,.011,STEEL if i==1 else ANVIL,METAL,14)
	box(.0,.209,.096,.047,.105,.009,ANVIL,METAL,.004)
	for i in 4:box(.0,.181+i*.017,.102,.027,.007,.004,"667477",METAL)
	for v in SIDES:
		pipe(Vector3(.095*v,.135,.0),Vector3(.064*v,.365,.0),.008,PEARL,PAINT,6)
	hose([Vector3(.0,.031,-.053),Vector3(.047,.136,-.124),Vector3(.043,.286,-.111),
		Vector3(.021,.376,-.093),Vector3(.0,ULNA,-.038)],.01,BLACK_CORD,BLACK,4,6)
	_hub(ULNA,.059)

func _hand(driver:bool):
	post(.0,-.081,.0,.053,.072,ANVIL,METAL,14)
	post(.0,-.074,.0,.056,.01,AMBER,BRASS,14)
	if driver:
		post(.0,-.116,.0,.044,.04,STEEL,METAL,12,.049)
		post(.0,-.137,.0,.028,.023,ANVIL,METAL,12,.036)
		post(.0,-PROBE,.0,.006,PROBE-.132,AMBER,BRASS,8,.01)
	else:
		post(.0,-.121,.0,.039,.043,PEARL,PAINT,16,.044)
		post(.0,-.133,.0,.041,.018,ANVIL,METAL,16)
		ring(.0,-.14,.0,.046,.009,.011,AQUA,LIGHT,20)
		for s in SIDES:
			beam(Vector3(s*.038,-.096,.0),Vector3(s*.051,-.149,.0),.013,.021,STEEL,METAL,.002)
			beam(Vector3(s*.051,-.149,.0),Vector3(s*.031,-.174,.0),.009,.013,ANVIL,METAL,.001)
