extends RefCounted
## A target belongs to one visible piece of hardware and one command edge.
## Resolve overlaps by local footprint, never by creation order or hidden
## geometry. Facing, occlusion and orientation are set by the platform.
const P=preload("res://specialists/platform.gd")
const K=P.Kit
const C=P.Rules
const Card=P.Back.Card
const F=preload("res://specialists/fabrication.gd")
var deck:P
var s:Dictionary
var hits:Array[Dictionary]=[]
var pixel:=1.

func visible(p:P)->Array[Dictionary]:
	deck=p
	s=p.s
	hits.clear()
	if p.busy() or s.proof==7:return hits
	pixel=P.SCREEN.y/deck.camera.size
	if p.pane!=-1:
		_reader()
	elif s.tray!=-1:
		_board()
	elif s.open:
		_exposed()
	else:
		if not s.isolated:_test()
		else:_rear()
		if not s.locks:
			# A captured flip locks all subsequent interaction until rest.
			var cap:=deck.base.switch.to_global(Vector3.UP*.438)
			_insert("plug",-1,cap,.882,"Switch on" if s.isolated else "Switch off","tap")
	return hits

func _insert(code:String,slot:int,pos:Vector3,r:float,verb:String,feel:String,half:=Vector2.ZERO):
	var center:=deck.frame(pos)
	var lim:=maxf(18.,r*pixel)
	var box:=half*pixel
	if box!=Vector2.ZERO:box=Vector2(maxf(18.,box.x),maxf(18.,box.y))
	hits.append({"key":code+str(slot),"code":code,"at":slot,"point":center,
		"world":pos,"radius":lim,"half":box,"verb":verb,"feel":feel})

func _test():
	var f:=deck.face
	if f.motion=="tap":
		for i in 3:_insert("run",i,f.in_world(f.gates[i]),f.radius,K.mark(s.id,i),"tap")
		return
	if f.motion=="turn":
		_insert("run",-1,f.in_world(f.pivot),f.radius+.154,"Turn to a mark","dial")
		return
	var caption:String={
		"slide":"Move the slider","gate":"Move the star","pump":"Compress bellows",
		"tilt":"Tilt the cradle","wing":"Open the wing","horizon":"Align the glint"
	}.get(f.motion,"Move to a mark")
	_insert("run",-1,f.in_world(f.knob()),f.radius,caption,f.motion)

func _rear():
	if s.locks==C.full_mask(s.id):
		_insert("case",-1,deck.bay.grip(),1.281,"Lift cover","pull",Vector2(1.224,1.089))
	for i in deck.bay.clips.size():
		var loose:=bool(s.locks&(1<<i))
		var location:Vector3=deck.bay.clips[i].to_global(Vector3.UP*.091)
		_insert("turn",i,location,.619,"Secure" if loose else "Release","clockwise" if loose else "counter")

func _exposed():
	_insert("case",-1,deck.bay.grip(),1.291,"Refit cover","push",Vector2(1.224,1.089))
	for i in 3:
		var module:=deck.bay.cards[i]
		var name:=K.module(s.id,i)
		var eye:=module.root.to_global(Vector3.DOWN*.238)
		var tab:=deck.bay.jumps[i].to_global(Vector3.UP*.229)
		_insert("view",i,eye,1.64,"Scan "+name,"tap",Vector2(1.757,1.852))
		_insert("lift",i,tab,.693,"Lift "+name,"slide out",Vector2(1.07,.511))

func _reader():
	var reader:=deck.scanner
	var thermal:=reader.grade==2
	var center:=reader.witness(reader.focus) if thermal else P.Reader.KNOB
	_insert("scan",deck.pane,reader.body.to_global(center),.456 if thermal else P.Reader.R,"Find the source" if thermal else "Tune the reader","thermal" if thermal else "dial")

func _board():
	var m:Card=deck.bay.cards[s.tray]
	var loose:bool=s.signed and (s.marked&(1<<s.tray))!=0 and not (s.fixed&(1<<s.tray))
	if loose:
		var goal:=C.Lab.target(s,s.tray)
		var n:int=s.work[s.tray]
		match m.mode:
			"drive":
				_insert("adjust",0,m.root.to_global(m.MIDDLE),1.034,"Turn the adjuster","rotor")
			"ribbon":
				for i in 3:
					var pin:=m.flex_spot(i,C.Lab.digit(n,i))
					_insert("adjust",i,m.root.to_global(pin),.341,"Align contact "+str(i+1),"guide")
			"clean":
				for i in 3:
					if not (n&(1<<i)):
						_insert("adjust",i,m.root.to_global(m.brush_spot(i,0.)),.288,"Polish strip "+str(i+1),"sweep",Vector2(1.273,.304))
			"bridge","weave":
				if n<goal:
					for i in goal:
						_insert("adjust",i,m.root.to_global(m.stud(i)),.336,"Touch point "+str(i+1),"wire")
			"orbit":
				for i in 3:
					var detent:=C.Lab.digit(n,i)
					var pos:=Vector3(0.,.483+i*.08,m.CENTER)+F.polar(detent*TAU/6.,m.ORBIT[i])
					_insert("adjust",i,m.root.to_global(pos),.176,"Turn "+["outer","middle","inner"][i]+" ring","ring")
			"chorus":
				for i in 3:
					_insert("adjust",i,m.lights[i].to_global(Vector3.UP*.26),.386,"Pulse "+str(i+1),"press")
		_insert("bond",s.tray,deck.base.seal.to_global(Vector3.UP*.32),.56,"Set calibration","tap",Vector2(.479,.702))
	_insert("seat",s.tray,deck.base.refit.to_global(Vector3.UP*.32),.56,"Refit module","tap",Vector2(.479,.702))

func find(key:String)->Dictionary:
	for action in hits:
		if action.key==key:return action
	return {}

static func ratio(hit:Dictionary,point:Vector2)->float:
	var v:Vector2=point-hit.point
	if hit.half==Vector2.ZERO:return v.length()/hit.radius
	var size:Vector2=hit.half
	return maxf(absf(v.x)/size.x,absf(v.y)/size.y)

func over(point:Vector2)->Dictionary:
	var score:=1.00001
	var found:={}
	for hit in hits:
		var scaled:=ratio(hit,point)
		if scaled<score:
			found=hit
			score=scaled
	return found

