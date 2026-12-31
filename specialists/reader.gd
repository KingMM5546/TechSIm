extends "res://specialists/fabrication.gd"
## Bolts onto the open rails. Each department has its own optical readout.
## The screen overlay is a lens over this assembly, never an isolated part.
const K=preload("res://specialists/instruments.gd")
const RADIUS:=2.262
const CENTER:=Vector3(0.,.379,0.)
const KNOB:=Vector3(3.682,1.017,.197)
const TRACK:=Vector3(3.685,.877,.383)
const R:=.839
const ANGLE:=2.128
const REST:=Vector3(0.,2.683,0.)
var body:Node3D
var centers:Array[Vector3]=[]
var adjustment:Node3D
var label:Label3D
var grade:=0
var hue:=""
var monochrome:=""
var focus:=0.
var sample_id:=-1
var visible:=false

func build(parent:Node3D,kind:String,mono:Font,copy:Font):
	tiny=mono
	printed=copy
	grade=K.tier(kind)
	pearl=grade==4
	body=arm(parent,"OpticalBench")
	body.visible=false
	hue=["",AMBER,"ec915b","99d5ea",ICE][grade]
	monochrome=["","6c5142","4a5242","445460","394067"][grade]
	for side:int in [-1,1]:
		for face:int in [-1,1]:
			var x:float=1.557*side
			var z:float=2.909*face
			slab(x,z,1.214,.552,BLACK,-.17,.184,.21,SOFT)
			slab(x,z-.274*face,1.118,1.313,GUN,.0,.183,.246,METAL)
			pin(x,z,.183,.105,.748,BRASS)
	slab(3.823,.0,3.033,4.582,BLACK,-.112,.226,.34,SOFT)
	slab(3.729,.0,2.903,4.062,BLACK,-.062,.28,.429,SOFT)
	slab(3.706,.0,2.768,3.819,monochrome,.188,.173,.333,METAL)
	slab(3.566,-1.467,2.124,.623,DEEP,.353,.087,.144,RESIN)
	label=text3(body,Vector3(3.56,.451,-1.461),K.QUANTITIES[grade].to_upper(),.256,hue,true)
	band(0.,0.,RADIUS+.421,.409,BLACK,.0,.113,SOFT,66)
	band(0.,0.,RADIUS+.411,.389,monochrome,.095,.413,GLASS if pearl else METAL,66)
	band(0.,0.,RADIUS+.223,.084,STEEL,.494,.089,METAL,66)
	band(0.,0.,RADIUS+.081,.071,hue,.438,.069,LAMP,66)
	for n in 48:
		var a:=TAU*n/48.
		radial(.0,.0,.508,RADIUS+.237,RADIUS+(.38 if n%3==0 else .327),a,.019,PALE)
	for j in 4:
		var a:=ray(TAU*(j+.5)/4.,RADIUS+.32)
		pin(a.x,a.y,.528,.059,.71)
	if grade==2:
		slab(TRACK.x,TRACK.z,.461,2.513,BLACK,.355,.107,.139,SOFT)
		slab(TRACK.x,TRACK.z,.173,2.388,STEEL,.444,.136,.074,METAL)
		for j in 9:
			var pt:=witness(j)
			slab(TRACK.x-.527,pt.z,.253,.047,PALE,.384,.03,.016,INK)
			slab(TRACK.x+.527,pt.z,.253,.047,PALE,.384,.03,.016,INK)
		bake(body,"ThermalStand")
		slab(0.,0.,.817,.326,GUN,-.286,.205,.06,METAL)
		slab(0.,0.,.73,.298,FIX,-.098,.142,.062,RESIN)
		slab(0.,0.,.725,.045,WHITE,.043,.027,.017,LAMP)
		adjustment=bake(body,"Zone")
	else:
		disk(KNOB.x,KNOB.z,R+.041,BLACK,.347,.14,SOFT,44)
		ruler(KNOB.x,KNOB.z,.372,R+.142,-ANGLE,ANGLE,32,4,PALE,.174,.024)
		arc(KNOB.x,KNOB.z,.381,R+.119,-ANGLE,ANGLE,.028,hue)
		mark(KNOB.x,1.472,.398,["","BAND","","FOCUS","PHASE"][grade],.205,PALE)
		bake(body,"Optic")
		knurl(0.,0.,-.534,R,.454,"2c343a",monochrome,METAL,40)
		radial(0.,0.,-.038,.223,R*.89,.0,.074,hue,LAMP)
		for j in 8:
			var pt:=ray(TAU*j/8.,.224)
			disk(pt.x,pt.y,.041,DULL,-.063,.034,METAL,12)
		adjustment=bake(body,"Index",KNOB)

func witness(v:float)->Vector3:
	if grade==2:return TRACK+Vector3(0.,0.,(v-4)*.275)
	return KNOB+polar((v-4)*ANGLE*.25,R*.768)

func pose(p:int,dial:float,copy:String):
	visible=p>=0
	body.visible=visible
	sample_id=p
	if not visible:return
	approach(1.)
	focus=dial
	if grade==2:adjustment.position=witness(dial)
	else:adjustment.rotation.y=-(dial-4)*ANGLE*.25
	label.text=K.QUANTITIES[grade].to_upper() if not copy else copy


func approach(fraction:float):
	if not visible:return
	# The selected optic arrives from the clear side of the bench. Settle
	# straight down onto the rail. The sight is usable only at rest.
	var off:=1.-clampf(fraction,.0,1.)
	body.position=REST+centers[sample_id]*Vector3(1.,0.,1.)+Vector3(off*off*11.84,off*3.116,off*.816)
	body.rotation=Vector3(.0,off*-.133,off*.239)
