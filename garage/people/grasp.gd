## Knuckle placements measured on the actual skins. Each row gives the point
## in millimetres, finger axis, thumb side of palm, then three angles in radians
## (finger bend, thumb flexion, opposition). An open palm has zero bend.
extends RefCounted

const Handoff = preload("handoff.gd")
const PINCH := {
	"Maya":[Vector3(-109.5,-78,20),Vector3(.477,.028,.879),Vector3(-.231,.968,.094),Vector3(.784,.09,-.728)],
	"Eli":[Vector3(-114,-82,10),Vector3(.132,.304,.944),Vector3(-.176,.944,-.279),Vector3(.838,-.224,-.57)],
	"Jo":[Vector3(-107,-54,9.2),Vector3(.156,-.004,.988),Vector3(-.135,.991,.026),Vector3(.926,.162,-.478)],
	"Sam":[Vector3(-88,-80,31),Vector3(.43,.144,.891),Vector3(-.42,.906,.056),Vector3(.895,1.244,-.471)],
	"Nina":[Vector3(-93,-82,38),Vector3(.339,.211,.917),Vector3(-.456,.889,-.036),Vector3(1.045,.428,-.127)]
}
const CARRY := {
	"Maya":[
		[Vector3(-98.3,9.6,42.9),Vector3(.082,.123,.989),Vector3(.216,.967,-.138),Vector3(.909,.374,.09)],
		[Vector3(98.75,8.47,36.7),Vector3(-.178,.121,.977),Vector3(-.213,.964,-.158),Vector3(1.107,.477,-.049)]],
	"Eli":[
		[Vector3(-109,12.5,34.9),Vector3(.267,.172,.948),Vector3(.131,.968,-.212),Vector3(.729,.554,-.043)],
		[Vector3(108.75,12.26,34.25),Vector3(-.22,.114,.969),Vector3(-.101,.985,-.139),Vector3(.749,.398,-.154)]],
	"Nina":[
		[Vector3(-300,75,42),Vector3(.175,-.004,.985),Vector3(.111,.994,-.015),Vector3(.991,.811,-.276)],
		[Vector3(294,77,43),Vector3(-.2,.136,.97),Vector3(.055,.99,-.128),Vector3(.957,.717,-.165)]],
}
const LOWER := {
	"Maya":[
		[Vector3(-96.6,58.9,34.7),Vector3(.074,.333,.94),Vector3(.429,.841,-.331),Vector3(.615,.634,-.515)],
		[Vector3(87.2,52.8,26.7),Vector3(-.071,.208,.976),Vector3(-.353,.909,-.219),Vector3(.644,.831,-.556)]],
	"Eli":[
		[Vector3(-105.3,56.9,27.1),Vector3(-.007,.136,.991),Vector3(.267,.955,-.13),Vector3(.926,.537,-.57)],
		[Vector3(100.2,56.8,21.3),Vector3(.007,.108,.994),Vector3(-.284,.953,-.101),Vector3(.752,.11,-.668)]]
}

# Turning the palms out under a heavy case. Each pair is a position in mm
# and a finger pose. Sample from full support to the last contact at the side.
const SUPPORT := {
	"Jo":[
		[Vector3(-119,-27,-12),Vector3(.082,.603,-.048),Vector3(-153,-14,-16),Vector3(.041,.627,-.368),
			Vector3(-175,12,-21),Vector3(.040,.611,-.278),Vector3(-173,30,-25),Vector3(.096,.274,-.110),
			Vector3(-175,55,-29),Vector3(.159,.407,-.377)],
		[Vector3(113,-25,-12),Vector3(.109,.591,-.024),Vector3(146,-15,-16),Vector3(.034,.633,-.270),
			Vector3(171,10,-21),Vector3(.022,.617,-.304),Vector3(170,31,-25),Vector3(.05,.351,-.174),
			Vector3(174,50,-29),Vector3(.171,.243,-.233)]],
	"Sam":[
		[Vector3(-92,-49,-12),Vector3(.137,.533,-.362),Vector3(-129,-16,-47),Vector3(-.041,.495,-.325),
			Vector3(-156,21,-81),Vector3(.089,.417,-.149),Vector3(-168,55,-126),Vector3(.258,.238,.145),
			Vector3(-149,89,-148),Vector3(.155,.136,0)],
		[Vector3(94,-48,-12),Vector3(.086,.491,-.348),Vector3(131,-14,-47),Vector3(-.083,.466,-.420),
			Vector3(152,21,-81),Vector3(.093,.401,-.150),Vector3(173,55,-116),Vector3(.274,.327,.155),
			Vector3(151,89,-141),Vector3(.117,.080,0)]]
}

var aim: Basis
var wrist: Vector3
var angles: Vector3
var pole: Vector3

var _name: String
var _side: float
var _palm: float
var _span: float


func _init(who: String, side: float, palm: float, reach: float) -> void:
	_name = who
	_side = side
	_palm = palm
	_span = reach


static func frame(direction: Vector3, up: Vector3) -> Basis:
	var x := direction.normalized()
	var z := x.cross(up).normalized()
	return Basis(x,z.cross(x),z)


func _set_item(motion: Handoff) -> void:
	var s := _side
	var prop := motion.held
	var index := 0 if s<0 else 1
	var drop := 1.-motion.support
	var grip: Vector3
	if motion.packet:
		grip = Vector3(s*.189,-.029,-.031)
		aim = frame(Vector3(-s*.143,.084,.96),Vector3(.98*s,.074,.023))
		angles = Vector3(.109,.533,.023)
		pole.x *= 1.134
	elif not Handoff.WEIGHT.has(motion.kind):
		# Customer-independent grip follows this device's real width and depth.
		var size := Handoff.Props.dimensions(motion.kind)
		var span := size.x*.5
		var wide := smoothstep(.079,.278,size.x)
		var small := 1.-wide
		var palm_offset := .017 if absf(_palm)<.093 else .023
		var opening := motion.open
		var grasp_depth := clampf(size.z*.181,.012,.042)
		grip = Vector3(s*(span+palm_offset),size.y*.158,-.119*size.z)
		var edge := Vector3(s*(span+palm_offset+opening*.044),.037,-grasp_depth)
		grip = grip.lerp(edge,drop)
		var cradle := frame(Vector3(-s*.082,.062,.963),Vector3(-s*.33,.893,-.061))
		var lift := frame(Vector3(-.062*s,.147,.988),Vector3(-.113*s,.925,-.043))
		aim = cradle.slerp(lift,drop)
		angles = Vector3(.729-.285*opening,.312,-.713+.114*small)
		pole.x *= .894
	elif motion.kind in ["gamepad","tv"]:
		var fit := "Nina" if motion.kind=="tv" else ("Eli" if _name in ["Eli","Sam"] else "Maya")
		var carry: Array = CARRY[fit][index]
		grip = carry[0]*.001
		aim = frame(carry[1],carry[2])
		angles = carry[3]
		if motion.kind=="tv":
			grip.x += s*.043*motion.open
			grip.z += .018*motion.open
			angles.x -= .51*motion.open
		else:
			# Let fingers come out from beneath the controller before it touches down.
			var desk: Array = LOWER[fit][index]
			grip = grip.lerp(desk[0]*.001,drop)
			grip.z += .009*sin(PI*drop)
			grip.x += s*(.002 if _name=="Maya" else .004)*sin(PI*drop)
			grip.x += s*.034*motion.open
			aim = aim.slerp(frame(desk[1],desk[2]),drop)
			angles = angles.lerp(desk[3],drop)
	else:
		var fit := "Jo" if motion.kind=="console" else "Sam"
		var track: Array = SUPPORT[fit][index]
		var stage := mini(floori(4*drop),3)
		var i := stage*2
		var amount := drop*4-stage
		grip = track[i].lerp(track[i+2],amount)*.001
		angles = track[i+1].lerp(track[i+3],amount)
		var edge := sin(PI*amount)
		grip.y -= .003*(1.-drop)*edge
		grip.x += s*((.001 if _name=="Jo" else .003)*edge+.024*motion.open)
		var raised := frame(Vector3(-s*.135,.047,.99),Vector3(.98*s,.068,.02))
		var pinch := frame(Vector3(.04*s,-.069,.99),Vector3(-.065*s,.99,.045))
		aim = raised.slerp(pinch,drop)
		pole.x *= 1.19
	aim = prop.basis*aim
	wrist = prop*grip-aim.x*_palm


func _claim(motion: Handoff) -> void:
	var slip := motion.slip
	# Right thumb behind the lower-left edge, fingertips clear of the number.
	var fit: Array = PINCH[_name]
	var pinch := motion.stub.basis*frame(fit[1],fit[2])
	var edge: Vector3 = motion.stub*(fit[0]*.001)
	wrist = wrist.lerp(edge-pinch.x*_palm,slip)
	aim = aim.slerp(pinch,slip)
	var fingers: Vector3 = fit[3]
	fingers.x = lerpf(.35,fingers.x,motion.paper_grip)
	angles = angles.lerp(fingers,slip)


func _free(motion: Handoff, shoulder: Vector3, breath: float, stride: float, clock: float, counter: float) -> void:
	var swing := -.46*stride+.11
	var hang := frame(Vector3(.05,-cos(swing),sin(swing)),Vector3(-.19,.16,1))
	var extension := Vector3(.119,-cos(swing),sin(swing)).normalized()*_span*.965
	extension.x += .031 if _name=="Sam" else .015
	# Free arm stays above the rail until the body turns, then starts a swing.
	var rest := frame(Vector3(-.51,-.078,.86),Vector3(-.77,.62,.034))
	hang = hang.slerp(rest,counter)
	var at_rail := Vector3(.302,1.153+.006*breath,.348)-shoulder
	extension = extension.lerp(at_rail,counter)
	var wave := motion.wave
	if wave>0:
		var tilt := .13+.17*sin(clock*12.)
		var lifted := frame(Vector3(tilt,.945,.18),Vector3(-.98,.09,.22))
		extension = extension.lerp(Vector3(.136,.048,.211),wave)
		extension.z += .041*sin(wave*PI)
		hang = hang.slerp(lifted,wave)
	var slip := motion.slip
	wrist = wrist.lerp(shoulder+extension,slip)
	aim = aim.slerp(hang,slip)
	pole = pole.lerp(Vector3(.86,-.79*counter,-1),slip)
	pole = pole.lerp(Vector3(.48,-1,-.59),wave)
	angles = angles.lerp(Vector3(.357-.262*wave,.168,0),slip)


func _relax(motion: Handoff, shoulder: Vector3, breath: float, stride: float, clock: float, counter: float) -> void:
	var s := _side
	var arc := -.47*stride*s+.096+.029*breath
	var posture := Vector3(.103*s,-cos(arc),sin(arc)).normalized()*(_span*.967)
	var rested := Vector3(.286*s,1.104+.011*breath,.314)-shoulder
	posture.x += s*(.051 if _name=="Sam" else .026)
	var direction := frame(Vector3(.031*s,-cos(arc),sin(arc)),Vector3(-.21*s,.18,.98))
	var wave := motion.wave if s>0 else 0.
	if motion.leash and s>0:
		var tension := .012*sin(clock*2.83)
		posture = Vector3(.121, -.367+tension,.253)
		direction = frame(Vector3(-.18,-.17,.96),Vector3(-.28,.97,.114))
	else:
		posture = posture.lerp(rested,counter)
		direction = direction.slerp(frame(Vector3(-.44*s,-.071,.896),Vector3(-.61*s,.733,.037)),counter)
	if wave>0:
		var sweep := .202*sin(clock*12.7)
		var pose := frame(Vector3(.101+sweep,.956,.199),Vector3(-.943,.066,.186))
		posture = posture.lerp(Vector3(.139+.019*sin(clock*12.7),.061,.223),wave)
		posture.z += .037*sin(wave*PI)
		direction = direction.slerp(pose,wave)
	var u := motion.unladen
	wrist = wrist.lerp(shoulder+posture,u)
	aim = aim.slerp(direction,u)
	pole = pole.lerp(Vector3(s*.712,-.74*counter,-1.),u)
	angles = angles.lerp(Vector3(.83 if motion.leash and s>0 else .337-.24*wave,.213,.016),u)


func solve(motion: Handoff, shoulder: Vector3, breath: float, stride: float, clock: float, counter: float) -> void:
	pole = Vector3(_side*.63,-.85,-.92)
	if motion.unladen>=1.:
		wrist = shoulder
		aim = Basis.IDENTITY
		angles = Vector3.ZERO
		_relax(motion,shoulder,breath,stride,clock,counter)
		return
	if motion.slip<1:
		_set_item(motion)
	if motion.load_transfer>0:
		var pivot := Vector3(_side*(.296 if _name=="Sam" else .237),1.198,.212)
		wrist = wrist.lerp(pivot,motion.load_transfer)
		aim = aim.slerp(frame(Vector3(-.26*_side,0,1),Vector3(0,1,0)),motion.load_transfer)
		angles = angles.lerp(Vector3(.28,.28,0),motion.load_transfer)
	if motion.slip>0:
		if _side<0:
			_claim(motion)
		else:
			_free(motion,shoulder,breath,stride,clock,counter)
	if motion.unladen>0.:
		_relax(motion,shoulder,breath,stride,clock,counter)
