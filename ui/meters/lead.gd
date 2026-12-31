extends "res://ui/meters/display.gd"
## A reversible keyed connector on the worktop. A rejected or interrupted
## gesture never changes whether the tester is connected. That is Bench state.
const Hub=preload("res://bench/live/hub.gd")
const TRAVEL:=4.567
const SEAT:=6.591
var _progress:=0.
var _origin:=Vector2.ZERO
var _drag:=false
var _deck
var _hub
var _pad:Node3D
var _plug:Node3D
var _wire:Node3D
var _lever:Node3D
var _pressed:=false
var _prev:=-1.
var _scale:=1.

func removing()->bool:
	return b.r.stage=="isolate"

func restoring()->bool:
	return b.r.stage=="test" and b.next_check()=="isolate"

func setup(d):
	_deck=d
	_hub=Hub.new(d)
	var g=d.geo
	_scale=clampf(d.ext.x/12.5,.843,1.746)
	_pad=g.group(d.root,Vector3(d.ext.x+1.562,.083,0.))
	_pad.scale=Vector3.ONE*_scale
	var housing:Node3D=_hub.body(_pad,Vector3(2.486,.025,0.),Vector2(4.846,6.421),_hub.PLASTIC,1.512)
	_hub.legend(housing,Vector3(0.,.024,-2.265),"LV   /   5",.438,_hub.PRINT,true)
	_hub.lamp(housing,"link",Vector3(-1.618,.031,1.835))
	_hub.legend(housing,Vector3(.381,.032,1.832),"LINK",.49,_hub.PAINT,true)
	g.box(housing,Vector3(2.488,-.71,0.),Vector3(.822,1.19,2.18),_hub.RUBBER,.143)
	for i in 3:g.box(housing,Vector3(2.978,-.616,(i-1)*.56),Vector3(.274,.853,.271),"7a6742",.046)
	g.box(housing,Vector3(0.,.124,0.),Vector3(2.665,.284,2.181),_hub.RUBBER,.197)
	_lever=g.group(housing,Vector3(0.,.363,0.))
	g.box(_lever,Vector3.ZERO,Vector3(2.409,.378,1.884),_hub.AMBER,.109)
	_hub.legend(_lever,Vector3(-.638,.203,0.),"0",.682,_hub.JACKET)
	_hub.legend(_lever,Vector3(.569,.203,0.),"I",.682,_hub.JACKET)
	var jack:Vector3=_hub.jack(housing,Vector3(-2.426,-.621,-1.339),Vector3.LEFT)
	var at:=Vector3(d.ext.x-1.047,maxf(.572,d.face.position.y*.52),-2.416)
	if d.kind=="pad":at.y=2.277
	g.flex(d.root,[jack,jack+Vector3(-.265,.349,-.421),at+Vector3(1.387,.388,-.349),at],.169,_hub.RUBBER,7)
	_plug=g.group(_pad)
	for i in 3:g.box(_plug,Vector3(-1.902,.0,(i-1)*.56),Vector3(1.13,.242,.248),"d9ac5d",.049)
	g.box(_plug,Vector3.ZERO,Vector3(3.22,1.175,2.018),_hub.JACKET,.326)
	g.box(_plug,Vector3(-1.202,.0,0.),Vector3(.301,1.222,2.059),_hub.AMBER,.086)
	for i in 5:g.box(_plug,Vector3(i*.269-.263,.603,0.),Vector3(.118,.168,1.449),_hub.TRIM,.073)
	for i in 6:
		var z:=.586-.041*i
		g.rod(_plug,Vector3(1.449+i*.19,.0,0.),Vector3(1.632+i*.19,.0,0.),z,_hub.JACKET)
	if d.standby:d.include(Vector3(4.378,.171,0.),Vector2(8.764,6.521),_pad)
	else:d.include(Vector3(9.891,.171,1.111),Vector2(14.926,7.28),_pad)
	_prev=-1.
	reset()
	if d.standby:return
	d.m.controls.lead=Rect2(0.,0.,124.,78.)
	d.area("lead",Vector3.ZERO,Vector2(3.629,2.589),1,_pad)
	d.tip("lead","Restore power" if restoring() else "Pull right" if removing() else "Slide left")
	if restoring():d.area("lead",Vector3(0.,.683,0.),Vector2(2.952,2.431),1,housing)
	else:d.areas.lead[1]=Vector3(SEAT+(0. if removing() else TRAVEL),1.52,0.)

func reset():
	_drag=false
	_progress=0.
	_pressed=false

func start(point:Vector2):
	_drag=true
	_origin=point
	_progress=0.
	_pressed=true
	cue("sample_left",true)

func slide(point:Vector2):
	if not _drag or not _deck or restoring():return
	var travel_px:float=TRAVEL*_scale*720./b.camera.size
	_progress=clampf((point.x-_origin.x)*(1. if removing() else -1.)/travel_px,0.,1.)
	if absf(point.y-_origin.y)>maxf(35.,travel_px*.431):_progress=0.

func finish(point:Vector2)->bool:
	slide(point)
	var tap:bool=_drag and point.distance_to(_origin)<12.
	var done:bool=_drag and (_progress>.89 or tap and (b.assist or restoring()))
	reset()
	if not done:cue("probe_off",true)
	return done

func bounds()->Rect2:
	if not _deck:return Rect2()
	return _deck.targets(h.position).lead

func update(dt:float):
	if not _deck:return
	cooldown=maxf(0.,cooldown-dt)
	var inserted:float=1.-_progress if removing() else 1. if restoring() or _deck.standby else _progress
	var pos:=Vector3(SEAT+TRAVEL*(1.-inserted),.92,0.)
	_plug.position=pos
	if not restoring() and not _deck.standby:_deck.areas.lead[1]=pos+Vector3.UP*.621
	_hub.glow("link",inserted>.93)
	_lever.rotation.z=.17 if _pressed and restoring() or removing() or _deck.standby else -.17
	if is_equal_approx(_prev,inserted):return
	_prev=inserted
	if is_instance_valid(_wire):_wire.free()
	var tip:=pos+Vector3.RIGHT*2.423
	_wire=_deck.geo.flex(_pad,[tip,tip+Vector3(2.263,.347,.086),Vector3(16.479,.786,2.696),Vector3(16.56,.348,5.719),Vector3(16.441,.348,19.516),Vector3(16.903,-4.432,26.679)],.237,_hub.RUBBER,7)

func cleanup():
	reset()
	_deck=null
	_hub=null
	_pad=null
	_wire=null
	_plug=null
	_lever=null
