extends RefCounted
## One capture, no queued input. Preview changes only presentation. The
## matching release produces a command against the revision captured on press.
const Reach=preload("res://specialists/targets.gd")
const P=Reach.P
const K=P.Kit
const C=P.Rules
const Lab=C.Lab
const F=Reach.F
const Card=Reach.Card
const TURN_LIMIT:=PI*.5
const CLICK:=["tap","wire","press"]
const TURN:=["clockwise","counter"]
const PULL:=["pull","push","slide out"]
const LINEAR:=["slide","tilt","pump","wing"]
var deck:P
var s:Dictionary
var hit:Dictionary={}
var revision:=-1
var first:=Vector2.ZERO
var last:=Vector2.ZERO
var angle:=0.
var arc:=0.
var armed:=false
var elapsed:=0.
var keyboard:=false
var moved:=0.
var dial:=.0
var which:=-1
var state:=""
var amount:=0.
var ready:=false
var worked:=0
var from_edge:=0
var tail:=0.
var calibration:=0.
var original_reading:=""
var focus_at:=0.
var assist:=false
var pressed:=false
var zone:=-1
var stale:=false

func start(platform:P,target:Dictionary,point:Vector2,keys:=false,aided:=false):
	deck=platform
	s=deck.s
	hit=target.duplicate(false)
	keyboard=keys
	first=point
	last=point
	revision=s.rev
	assist=aided
	which=hit.at
	calibration=deck.focus
	original_reading=deck.glass
	if s.tray!=-1:worked=s.work[s.tray]
	if hit.feel in TURN:
		armed=point.distance_to(hit.point)>5.
		angle=F.angle(point-hit.point)
		arc=0.
	match hit.code:
		"run":
			if hit.feel=="tap":deck.face.hold(hit.at)
			else:dial=deck.face.dial
		"scan":
			dial=deck.focus
			deck.glass=""
			deck.scanner.pose(deck.pane,dial,"")
		"adjust":
			var card:Card=deck.bay.cards[s.tray]
			match hit.feel:
				"ring","guide":dial=Lab.digit(worked,hit.at)
				"rotor":dial=worked
				"press":card.sync(-1,hit.at)
				"sweep":
					var x:float=(point.x-hit.point.x)/(hit.half.x*.843)
					from_edge=int(signf(x)) if absf(x)>.656 else 0
					tail=x
	if hit.feel in CLICK:
		ready=true
		amount=1.
	pressed=true

func repeatable()->bool:
	return not hit.is_empty() and pressed and s.rev==revision and not deck.busy()

func cancel():
	pressed=false
	if not is_instance_valid(deck):return
	deck.focus=calibration
	deck.glass=original_reading
	deck.cancel()

func _line(point:Vector2,a:Vector2,b:Vector2)->float:
	var axis:=b-a
	return (point-a).dot(axis)/maxf(1.,axis.length_squared())

func _knob(point:Vector2,center:Vector2,stop:float,marks:int)->float:
	var delta:=point-center
	delta.y/=sin(deg_to_rad(deck.pitch))
	var absolute:=F.angle(delta)
	return clampf((absolute+stop)/(2.*stop),0.,1.)*marks

func _ring(point:Vector2,center:Vector2,digits:int)->float:
	var direction:=point-center
	direction.y/=sin(deg_to_rad(deck.pitch))
	return fposmod(F.angle(direction),TAU)*digits/TAU

func step(dt:float):
	elapsed+=dt
	if not repeatable():
		stale=true
		return
	if keyboard:return
	if assist and moved<5. and (hit.feel in TURN or hit.feel in PULL or hit.feel=="sweep"):
		amount=clampf(elapsed/.68,.0,1.)
		ready=amount>=1.
		_preview()

func point(where:Vector2):
	if not repeatable() or keyboard:return
	moved+=last.distance_to(where)
	var movement:=where-last
	last=where
	var feel:String=hit.feel
	if feel in CLICK:
		ready=Reach.ratio(hit,where)<=1.143
		amount=1. if ready else .0
		return
	if assist and moved<5. and (feel in TURN or feel in PULL or feel=="sweep"):return
	if feel in TURN:
		if where.distance_to(hit.point)>5.:
			var now:=F.angle(where-hit.point)
			if armed and movement.length()>.01:
				var delta:=wrapf(now-angle,-PI,PI)
				if absf(delta)<PI*.82:
					var sign_turn:=1. if feel=="clockwise" else -1.
					arc=clampf(arc+delta*sign_turn,-.039,TURN_LIMIT)
			angle=now
			armed=true
		amount=clampf(arc/TURN_LIMIT,.0,1.)
		ready=amount>.834
		_preview()
		return
	if feel in PULL:
		var advance:float=(where.y-first.y)*(-1. if feel=="pull" else 1.)
		amount=clampf(advance/(34. if feel=="slide out" else 47.),.0,1.)
		ready=amount>=1.
		_preview()
		return
	if feel=="sweep":
		var x:float=(where.x-hit.point.x)/(hit.half.x*.843)
		var height:float=absf(where.y-hit.point.y)/hit.half.y
		if from_edge==0 and absf(x)>.656:from_edge=int(signf(x))
		if height>1.492:
			from_edge=0
			amount=.0
		elif from_edge:
			tail=x
			amount=clampf((.811-from_edge*x)/1.65,.0,1.)
		ready=amount>=.973
		return
	if hit.code=="run":
		var f:=deck.face
		if feel=="dial":
			dial=_knob(where,hit.point,f.grade,2)
		elif feel in LINEAR:
			var a:=deck.frame(f.in_world(f.gates[0]))
			var b:=deck.frame(f.in_world(f.gates[2]))
			dial=clampf(2.*_line(where,a,b),0.,2.)
		else:
			var held:=deck.map_on(f.in_world(f.pivot).y,where)
			var offset:=f.deck.to_local(held)
			var reach:=Vector2(offset.x,offset.z).limit_length(6.684)
			f.pointer_position=Vector3(reach.x,f.pivot.y,reach.y)
			f.tracking=true
			var min_distance:=INF
			for slot in 3:
				var test:=deck.frame(f.in_world(f.gates[slot])).distance_to(where)
				if test<min_distance:
					min_distance=test
					dial=slot
			ready=min_distance<maxf(21.,hit.radius)
			amount=clampf(1.-min_distance/212.,0.,1.)
			_preview()
			return
		ready=moved>5. and absf(dial-roundf(dial))<=.264
		amount=clampf(1.-absf(dial-roundf(dial))*2.,0.,1.)
	elif hit.code=="scan":
		var reader:=deck.scanner
		if feel=="thermal":
			var a:=deck.frame(reader.body.to_global(reader.witness(0.)))
			var b:=deck.frame(reader.body.to_global(reader.witness(8.)))
			dial=clampf(8.*_line(where,a,b),0.,8.)
		else:dial=_knob(where,hit.point,P.Reader.ANGLE,8)
		amount=clampf(1.-absf(dial-roundf(dial))*2.,0.,1.)
		ready=moved>5.
	elif hit.code=="adjust":
		var m:Card=deck.bay.cards[s.tray]
		if feel=="guide":
			var a:=deck.frame(m.root.to_global(m.flex_spot(hit.at,0.)))
			var b:=deck.frame(m.root.to_global(m.flex_spot(hit.at,5.)))
			dial=clampf(_line(where,a,b)*5.,.0,5.)
		else:
			var cen:=deck.frame(m.root.to_global(m.MIDDLE))
			dial=_ring(where,cen,12 if feel=="rotor" else 6)
		ready=moved>4.5
		amount=clampf(1.-absf(dial-roundf(dial))*2.,0.,1.)
	_preview()

func _preview():
	if hit.feel in TURN:
		var rotated:=amount if hit.feel=="counter" else 1.-amount
		deck.bay.keeper(hit.at,rotated)
	elif hit.feel in ["pull","push"]:
		var value:=amount*.129 if hit.feel=="pull" else 1.-amount*.129
		deck.bay.pose(value,s.locks,.0,-1,.0)
	elif hit.feel=="slide out":
		deck.bay.pose(1.,s.locks,.0,hit.at,.094*amount)
	elif hit.code=="run":
		deck.face.hold(dial)
		which=clampi(roundi(dial),0,2)
	elif hit.code=="scan":
		deck.focus=dial
		deck.scanner.pose(deck.pane,dial,"")
	elif hit.code=="adjust" and hit.feel in ["ring","rotor","guide"]:
		var preview:=s.duplicate(true)
		var value:=int(roundi(dial))%(12 if hit.feel=="rotor" else 6)
		Lab.move(preview,s.tray,hit.at,value)
		deck.bay.cards[s.tray].sync(preview.work[s.tray])

func key_step(n:int):
	if not keyboard or not repeatable():return
	if hit.feel in TURN or hit.feel in PULL or hit.feel=="sweep":
		var correct:=n>0 if hit.feel not in ["counter","pull"] else n<0
		if hit.feel=="sweep":correct=true
		amount=clampf(amount+(.25 if correct else -.25),.0,1.)
		ready=amount>=1.
	elif hit.feel not in CLICK:
		var steps:=3 if hit.code=="run" else (9 if hit.code=="scan" else (12 if hit.feel=="rotor" else 6))
		var index:=floori(dial) if n<0 else ceili(dial)
		if is_equal_approx(roundf(dial),dial):index+=n
		dial=posmod(index,steps)
		amount=1.
		ready=true
	_preview()

static func key_hint(item:Dictionary,progress:=.0,done:=false)->String:
	var label:String=item.verb
	if done:return label+"    ·    Enter to confirm"
	if item.feel in TURN or item.feel in PULL or item.feel=="sweep":
		var key:="Up" if item.feel in ["counter","pull"] else "Down"
		if item.feel=="sweep":key="Right"
		return "%s    ·    Press %s    %d / 4    ·    Enter to confirm"%[label,key,roundi(progress*4.)]
	return label+"    ·    Arrow keys to adjust    ·    Enter to confirm"

func message()->String:
	if stale:return "The instrument changed. Start a fresh gesture."
	if keyboard and hit.feel not in CLICK:return key_hint(hit,amount,ready)
	if assist and not keyboard and moved<5. and (hit.feel in TURN or hit.feel in PULL or hit.feel=="sweep"):
		return "Hold still to assist the movement. Release when the ring closes."
	if hit.feel in TURN:return "Quarter turn "+("clockwise" if hit.feel=="clockwise" else "counterclockwise")+"."
	if hit.feel=="sweep":return "Sweep from one end of the strip to the other."
	if hit.feel=="pull":return "Pull the grip up to lift the cover."
	if hit.feel=="push":return "Pull the grip down to return the cover."
	if hit.feel=="slide out":return "Pull the catch towards the service well."
	if hit.code=="scan":return "Move the reader until the two marks meet."
	if hit.feel=="press" or hit.feel=="tap":return "Press and release on the same control."
	if hit.feel=="wire":return "Press and release on the same point."
	if hit.feel in ["gate","horizon"]:return "Bring the light to one of the three marks."
	if hit.code=="run":return "Drag the control to a marked position."
	return "Drag to adjust the part."

func result()->Dictionary:
	if not repeatable() or not ready:return {}
	var i:int=hit.at
	var n:=roundi(dial)
	match hit.code:
		"plug":return C.request(s,"plug",-1,int(not s.isolated))
		"run":return C.request(s,"run",which,K.input(s.id,which))
		"turn":return C.request(s,"turn",i,int(hit.feel=="counter"))
		"case":return C.request(s,"case",-1,int(not s.open))
		"scan":return C.request(s,"scan",i,n)
		"view":return {"op":"view","at":i}
		"adjust":
			match hit.feel:
				"rotor":return C.request(s,"adjust",s.tray,n%12,0)
				"ring","guide":return C.request(s,"adjust",s.tray,n%6,i)
				"wire":return C.request(s,"adjust",s.tray,i,0)
				"press":return C.request(s,"adjust",s.tray,(Lab.digit(worked,i,4)+1)%4,i)
				"sweep":return C.request(s,"adjust",s.tray,1,i)
	return C.request(s,hit.code,i)

