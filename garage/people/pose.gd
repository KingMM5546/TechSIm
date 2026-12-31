## Runtime poses for the customer skeletons from production/people/skin.py.
## Rotations in this solver are absolute, in the actor's upright +Z facing space.
## Local rotations are emitted once to the skeleton after each chain is solved.
extends RefCounted

const Footwork = preload("stride.gd")
const Handoff = preload("handoff.gd")
const Grasp = preload("grasp.gd")
const RIGHT := "_R"
const LEFT := "_L"

var eye_line := 1.5
var grip_gap := 0.0
var motion: Handoff

var _rig: Skeleton3D
var _idx := {}
var _bind := {}
var _absolute := {}
var _name: String
var _base: float
var _broad := false
var _period: float
var _clock: float
var _nod := 0.0
var _greeting := 0.
var _phrase := 0.
var _character_motion := true
var _voice_left := 0.
var _voice_time := 0.
var _gaze := Vector2.ZERO
var _counter := 0.0
var _attention := 0.0
var _near := false
var _character: Vector3
var _brace := 0.0
var _pickup:=false
var _manner:=Vector3.ZERO
var _aside:=0.
var _shrug:=0.
var _emphasis:=0.
var _pause:=0.

# Speech tempo, signed head cant and weight of a conversational shrug.
# These use the real neighbor, even when two people share a base rig.
const MANNERS := {
	"Maya":Vector3(1.13,.78,.72), "Eli":Vector3(.94,-.67,.82),
	"Jo":Vector3(.92,.53,.59), "Sam":Vector3(.816,-.28,.45),
	"Nina":Vector3(1.07,-.97,.53), "Tess":Vector3(.898,.34,.67),
	"Noah":Vector3(1.083,.41,.57), "June":Vector3(.88,-.73,.43),
	"Diego":Vector3(1.19,.718,.92), "Mei":Vector3(.835,-.592,.82),
	"Lena":Vector3(1.117,.912,.99), "Arlo":Vector3(1.24,-.843,.89),
	"Eva":Vector3(.937,.63,.874), "Malik":Vector3(1.11,-.44,.55),
	"Ren":Vector3(1.05,.426,.73), "Kit":Vector3(1.179,-.71,.87),
	"Rosa":Vector3(.878,.68,.536)
}

# Personal resting height, bank and head inclination.
const POSTURE := {
	"Maya":Vector3(.006,.03,-.014), "Eli":Vector3(-.019,-.081,.044),
	"Jo":Vector3(.016,.075,-.053), "Sam":Vector3(-.023,-.024,.018),
	"Nina":Vector3(.004,-.056,-.044)
}

var _hands := {}


func _init(mesh: Node3D, who: String, seed_offset: float, handoff: Handoff) -> void:
	motion = handoff
	_name = who
	_character = POSTURE[who]
	_broad = who == "Sam"
	_clock = seed_offset
	_period = 3.43 + seed_offset * .141
	_rig = mesh.find_children("*","Skeleton3D",true,false)[0]
	for i in _rig.get_bone_count():
		var key := _rig.get_bone_name(i)
		_idx[key] = i
		_bind[key] = _rig.get_bone_global_rest(i).origin
	for suffix in [RIGHT,LEFT]:
		var h: Vector3 = _bind["Hand"+suffix]
		var f: Vector3 = _bind["Forearm"+suffix]
		var reach := h.distance_to(f)+f.distance_to(_bind["Arm"+suffix])
		_hands[suffix] = Grasp.new(who,-1. if suffix==RIGHT else 1.,
				h.distance_to(_bind["Knuckle"+suffix]),reach)
	eye_line = _bind.Lids.y+.003
	_base = (_bind.Arm_L.y+_bind.Arm_R.y)*.5


func _set_joint(key: String, at: Vector3, rotation: Basis) -> void:
	var i: int = _idx[key]
	var p := _rig.get_bone_parent(i)
	var parent := Transform3D.IDENTITY
	if p >= 0:
		parent = _absolute[p]
	var pose := Transform3D(rotation,at)
	_absolute[i] = pose
	_rig.set_bone_pose_rotation(i,(parent.basis.transposed()*rotation).orthonormalized().get_rotation_quaternion())
	if p < 0:
		_rig.set_bone_pose_position(i,at)


func _point(parent: String, key: String) -> Vector3:
	var pose: Transform3D = _absolute[_idx[parent]]
	return pose * (_bind[key] - _bind[parent])


func _rotation(key: String) -> Basis:
	return _absolute[_idx[key]].basis


static func _align(a: Vector3, b: Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(),b.normalized()))


## Two-bone IK with a pole vector. Limit extension to avoid snapping at full reach.
static func _hinge(start: Vector3, end: Vector3, first: float, second: float, pole: Vector3) -> Vector3:
	var line := (end-start).normalized()
	var d := clampf(start.distance_to(end),absf(first-second)+.002,first+second-.0003)
	var along := (first*first-second*second+d*d)/(2*d)
	var out := sqrt(maxf(0, first*first-along*along))
	return start+line*along+pole.slide(line).normalized()*out


func characterize(who:String,collection:bool) -> void:
	_manner=MANNERS.get(who,MANNERS.get(_name,Vector3(1.,.5,.5)))
	_pickup=collection


func _gestures(dt:float,waiting:float,serving:bool,reach:float) -> void:
	if not _character_motion or _manner.x==0.:
		_shrug=0.
		_aside=0.
		_emphasis=0.
		_pause=0.
		return
	var strength:=waiting*(1.-smoothstep(.0,.2,reach))
	var time:float=(2.367-_phrase)*_manner.x
	var focus:=strength*smoothstep(.03,.32,time)*smoothstep(.01,.34,_phrase)
	var gesture:=smoothstep(.43,.91,time)*(1.-smoothstep(1.061,1.59,time))*focus
	var beat:=smoothstep(.141,.422,time)*(1.-smoothstep(.443,.751,time))*focus
	var lull:=fposmod(_clock+_manner.y*2.13,6.3+_manner.z*4.31)
	var ease:=1.-exp(-dt*9.3)
	# Pickup owners offer a second small nod at the claim slip. Someone
	# bringing a fault glances at the unit and lifts one shoulder instead.
	_shrug=lerpf(_shrug,gesture*_manner.z*(.461 if _pickup else 1.),ease)
	_emphasis=lerpf(_emphasis,beat+gesture*(.787 if _pickup else .258),ease)
	_pause=lerpf(_pause,gesture,ease)
	var turn:=smoothstep(.08,.519,lull)*(1.-smoothstep(.875,1.345,lull))
	turn*=strength*_manner.y*(.33 if serving else 1.)*(1.-focus)
	_aside=lerpf(_aside,turn,ease)


func greet() -> void:
	if not _character_motion: return
	_nod = 1.
	_greeting = 1.
	_phrase = 2.367


func speak(seconds: float) -> void:
	if not _character_motion: return
	_voice_left = clampf(seconds,0.,60.)
	_voice_time = 0.
	if _voice_left>.02: greet()


func reduced(enabled: bool) -> void:
	_character_motion = not enabled
	if enabled:
		_nod = 0.
		_greeting = 0.
		_phrase = 0.
		_voice_left = 0.
		_gestures(0.,0.,false,0.)


func hand_point() -> Vector3:
	if not _absolute.has(_idx.Knuckle_L): return Vector3(.33,1.,.29)
	var knuckle: Transform3D = _absolute[_idx.Knuckle_L]
	return knuckle.origin+knuckle.basis.x*.014


func animate(dt: float, walk: Footwork, gaze: Vector3, service: bool) -> void:
	if _character_motion or walk.active(): _clock += dt
	grip_gap = 0
	var breathe := sin(_clock*TAU/_period)
	var stride := walk.stride
	var sway := walk.shift
	var wait := 1-walk.walking
	var reach := motion.bend
	var burden := motion.weight*(1.-motion.open)
	var still := sin(_clock*.97)*.5 + sin(_clock*.52)*.5
	_counter = smoothstep(-.869,-.123,walk.center.origin.z)
	var distance := Vector2(gaze.x,gaze.z).length()
	if service and not _near and distance < 2.82 and reach < .03:
		_near = true
		greet()
	elif distance > 3.83:
		_near = false
	_nod = maxf(0,_nod-dt*1.14)
	_greeting = maxf(0,_greeting-dt*.646)
	_phrase = maxf(0,_phrase-dt)
	_gestures(dt,wait,service,reach)
	var greeting := smoothstep(.012,.351,_greeting)*(1.-smoothstep(.772,1.,_greeting))
	var talking := smoothstep(.012,.273,_phrase)*(1.-smoothstep(2.191,2.38,_phrase))
	var syllable := absf(sin(_phrase*12.473)+.31*sin(_phrase*23.127))*talking
	if _voice_left>0.:
		_voice_time += dt
		_voice_left = maxf(0.,_voice_left-dt)
		var phrase := smoothstep(0.,.119,_voice_left)*smoothstep(0.,.114,_voice_time)
		var t:=_voice_time*maxf(.8,_manner.x)
		var beats := absf(sin(t*13.127)+.37*sin(t*21.65)+.184*sin(t*32.831))
		if _voice_left<=.0: _phrase=0.
		talking = phrase*(.828+.171*sin(_voice_time*4.618))
		syllable = beats*talking
		_gaze.x += .0022*talking*sin(_voice_time*3.987)
	if _greeting>0. and service and motion.slip>.95:
		motion.wave = maxf(motion.wave,greeting)
	_attention = smoothstep(.62,.95,sin(_clock*.79))*wait*(1-.75*_counter)*(1.-reach)
	var nod := sin(_nod*PI)*sin((_nod-.33)*TAU)
	var targets: Array[Transform3D] = []
	for i in 2:
		targets.append(walk.center.inverse()*walk.feet[i])
	var torso := Vector3(.022*sway+wait*(.009+.029*still)*(1.-reach),-.004,-.006+.033*reach)
	torso.z += .017*greeting
	torso.x += .014*_aside+.009*_shrug*_manner.y
	torso.y += .01*sin(_phrase*5.6)*talking
	var pelvis := Basis.from_euler(Vector3(.014,-stride*.092,-.037*sway+wait*.023*still))
	var hip: Vector3 = _bind.Pelvis + torso
	# Shorten the vertical projection of each leg while striding. No foot slides
	# are needed to cover a forward heel strike or different leg lengths.
	for i in 2:
		var suffix := LEFT if i else RIGHT
		var a: Vector3 = _bind["Thigh"+suffix]
		var b: Vector3 = _bind["Shin"+suffix]
		var c: Vector3 = _bind["Foot"+suffix]
		var ankle := targets[i].origin+Vector3.UP*c.y
		var length := a.distance_to(b)+b.distance_to(c)-.0025
		var socket: Vector3 = pelvis*(a-_bind.Pelvis)
		var lateral := (hip+socket-ankle)*Vector3(1,0,1)
		hip.y = minf(hip.y,ankle.y-socket.y+sqrt(maxf(0,length*length-lateral.length_squared())))
	hip.y -= wait*(.003+.002*still)+reach*.017+.009*burden
	_set_joint("Pelvis",hip,pelvis)
	for i in 2:
		_leg(LEFT if i else RIGHT,1. if i else -1.,targets[i])
	var lean := .036+.016*breathe+.508*reach+.034*walk.walking-.023*burden*(1.-reach)
	lean += .054*greeting+.021*talking*sin(_phrase*6.87)
	if _broad:
		# Keep the tower close to Sam's chest while the wrists support its rear
		# corners. Lean in farther only once the mat has taken its weight.
		_brace = reach*(1.-smoothstep(.807,1.291,motion.time))
		lean -= .106*reach+.223*_brace
	var yaw := stride*.104+.069*still*wait+(_character.z+.23*_gaze.x)*_counter
	yaw += .088*greeting+.047*talking*sin(_phrase*4.13)
	yaw += .088*_aside+.034*_manner.y*_pause
	yaw *= 1.-reach*.86
	_set_joint("Spine",_point("Pelvis","Spine"),Basis.from_euler(Vector3(lean*.56,yaw*.18,-.011*still)))
	var chest := Basis.from_euler(Vector3(lean,yaw,.022*sway-.022*still))
	_set_joint("Chest",_point("Spine","Chest"),chest)
	var neck := _point("Chest","Neck")
	var look := gaze - Vector3(0,eye_line,0)
	var look_target := Vector2.ZERO
	if look.z > .2:
		look_target = Vector2(atan2(look.x,look.z),-atan2(look.y,Vector2(look.x,look.z).length()))
		look_target = look_target.clamp(Vector2(-.57,-.28),Vector2(.57,.24))
	var peek := smoothstep(.58,.91,sin(_clock*.78))*smoothstep(.41,.84,sin(_clock*1.7))
	look_target *= _counter*(1-.84*reach) if service else 0.
	look_target.x += wait*(.052*sin(_clock*.92)+(.14*still)*(1-_counter))-.19*reach*motion.slip
	look_target.y += .029*breathe+.117*peek+.579*reach+.069*wait*(1-_counter)+.388*_attention
	look_target.x += .517*_aside+.093*_manner.y*_pause
	look_target.y += .216*_pause+.099*absf(_aside)
	_gaze = _gaze.lerp(look_target,1-exp(-dt*6.1))
	var head := Vector3(_gaze.y+nod*.179+.018*syllable,_gaze.x,.047*still+.036*sin(_clock*.51)+_character.z)
	head.z += .061*greeting-.049*talking*sin(_phrase*5.76)
	head.z += _manner.y*(.159*_shrug+.072*_emphasis)+.046*_aside
	head.x += .103*_emphasis-.056*_shrug
	_set_joint("Neck",neck,chest.slerp(Basis.from_euler(head),.49))
	_set_joint("Head",_point("Neck","Head"),Basis.from_euler(head))
	# Slightly offset blink cadences with a shorter second blink on alternating customers.
	var blink := fmod(_clock,_period+1.12)
	var close := 1-smoothstep(.012,.099,absf(blink-.24))
	if _name in ["Eli","Jo"]:
		close = maxf(close,.89*(1-smoothstep(.012,.072,absf(blink-.51))))
	_rig.set_bone_pose_scale(_idx.Lids,Vector3(1,1-.88*close,1))
	_rig.set_bone_pose_position(_idx.Smile,_bind.Smile-_bind.Head+Vector3.UP*(.001*still+.0042*_nod+.0021*syllable))
	var smile:=.056*_emphasis+(.046 if _pickup else -.027)*_pause
	_rig.set_bone_pose_scale(_idx.Smile,Vector3(1.+.052*greeting+.051*syllable+smile,1.+.312*syllable+.066*_emphasis,1.))
	_props(chest,breathe,still,walk)
	_arm(RIGHT,-1.,chest,breathe,stride)
	_arm(LEFT,1.,chest,breathe,stride)


func _leg(suffix: String, side: float, target: Transform3D) -> void:
	var thigh := "Thigh"+suffix
	var shin := "Shin"+suffix
	var foot := "Foot"+suffix
	var toe := "Toe"+suffix
	var a := _point("Pelvis",thigh)
	var b: Vector3 = _bind[shin]-_bind[thigh]
	var c: Vector3 = _bind[foot]-_bind[shin]
	var ankle: Vector3 = target.origin+Vector3.UP*_bind[foot].y
	var pole := Vector3(.123*side,0,1)
	var knee := _hinge(a,ankle,b.length(),c.length(),pole)
	_set_joint(thigh,a,_align(b,knee-a))
	_set_joint(shin,knee,_align(c,ankle-knee))
	var angle := -.086*side
	_set_joint(foot,ankle,target.basis*Basis(Vector3.UP,angle))
	var roll := maxf(0,-target.basis.z.y)
	_set_joint(toe,_point(foot,toe),_rotation(foot)*Basis(Vector3.RIGHT,-roll*.65))


func _props(chest: Basis, breath: float, still: float, walk: Footwork) -> void:
	var root_shift: Vector3 = _absolute[_idx.Pelvis].origin-_bind.Pelvis
	var drift := Vector3(root_shift.x*.72+still*.012,root_shift.y+.005*breath,.007*still)
	var level := lerpf(_base-.225,maxf(_base-.137,1.166),_counter)
	level += _character.x+.042*_attention
	var pitch := .45+.038*breath+.106*_counter+.066*still-.34*_attention
	var yaw := chest.get_euler().y
	var roll := walk.shift*.04+.042*still+_character.y*(1.-_counter*.65)
	motion.position_props(level,level+.111,_counter,drift,Vector3(pitch,yaw,roll))


func _arm(suffix: String, side: float, chest: Basis, breath: float, stride: float) -> void:
	var collar := "Clavicle"+suffix
	var arm := "Arm"+suffix
	var elbow := "Elbow"+suffix
	var fore := "Forearm"+suffix
	var roll := "Roll"+suffix
	var hand := "Hand"+suffix
	var knuckle := "Knuckle"+suffix
	var finger := "Finger"+suffix
	var thumb := "Thumb"+suffix

	# Slight shoulder descent brings the T-pose down into a relaxed carrying pose.
	var shrug := -.106+.029*breath+.098*motion.bend
	shrug += .146*_shrug*(.711+.289*side*_manner.y)
	var protract := .12+.112*motion.weight+.238*motion.bend-.303*_brace
	var collar_basis := chest*Basis.from_euler(Vector3(0,-side*protract,side*shrug))
	_set_joint(collar,_point("Chest",collar),collar_basis)
	var shoulder := _point(collar,arm)
	var upper: Vector3 = _bind[fore]-_bind[arm]
	var lower: Vector3 = _bind[hand]-_bind[fore]
	var palm: Vector3 = _bind[knuckle]-_bind[hand]
	var up := Vector3.BACK if _name in ["Jo","Nina"] else Vector3.UP
	var bind := Grasp.frame(palm,up)
	var grip: Grasp = _hands[suffix]
	grip.solve(motion,shoulder,breath,stride,_clock,_counter)
	var wrist := grip.wrist
	var pole := grip.pole
	grip_gap = maxf(grip_gap,shoulder.distance_to(wrist)-upper.length()-lower.length())
	var bend := _hinge(shoulder,wrist,upper.length(),lower.length(),pole)
	# As the body leans in, flare the elbow just enough to avoid the oak rail.
	var rim := 1.171 if _broad or _name=="Eli" else 1.122
	var near := smoothstep(.081,.194,bend.z)*_counter
	if near > 0 and bend.y < rim:
		var room := _hinge(shoulder,wrist,upper.length(),lower.length(),Vector3(side,.14,-.12))
		var lift := clampf((rim-bend.y)/maxf(.001,room.y-bend.y),0,1)*near
		var around := (wrist-shoulder).normalized()
		var q := (bend-shoulder).slide(around).signed_angle_to((room-shoulder).slide(around),around)
		bend = shoulder+(bend-shoulder).rotated(around,q*sqrt(lift))
	var upper_basis := _align(upper,bend-shoulder)
	var palm_basis := grip.aim*bind.transposed()
	var follow := _align(upper_basis*lower,wrist-bend)*upper_basis
	var roll_basis := _align(palm_basis*lower,wrist-bend)*palm_basis
	var fore_basis := follow.slerp(roll_basis,.28)
	_set_joint(arm,shoulder,upper_basis)
	_set_joint(elbow,bend,upper_basis.slerp(fore_basis,.5))
	_set_joint(fore,bend,fore_basis)
	_set_joint(roll,_point(fore,roll),roll_basis)
	_set_joint(hand,_point(roll,hand),palm_basis)
	var curl := grip.angles.x
	_set_joint(knuckle,_point(hand,knuckle),palm_basis*Basis(up,-side*curl))
	_set_joint(finger,_point(knuckle,finger),_rotation(knuckle)*Basis(up,-side*curl*.93))
	var tap := 0.0
	if motion.kind=="gamepad":
		tap = sin(_clock*12.+side*1.43)*.085*_attention*(1.-motion.slip)
	var oppose := Basis(palm.normalized(),-side*grip.angles.z)
	_set_joint(thumb,_point(hand,thumb),palm_basis*oppose*Basis(up,-side*(grip.angles.y+tap)))
