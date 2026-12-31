extends "res://specialists/fabrication.gd"
## Reversible fixture with separate hold-down, isolation lever and test lead.
## Coordinates are cm. The spindle elevates as the face crosses vertical.
const K=preload("res://specialists/instruments.gd")
const AXIS:=5.38
const LEVER_X:=12.374
const LEVER_H:=5.92
const DOCK:=Vector3(0.,1.48,11.15)
var stand:Node3D
var holder:Node3D
var switch:MeshInstance3D
var glow:MeshInstance3D
var read:Label3D
var carriage:Node3D
var knees:Array[Node3D]=[]
var seal:Node3D
var refit:Node3D
var lid:Node3D
var width:=0.
var accent:=""
var chord:Node3D
var calibrated:=false

func build(parent:Node3D,id:String,span:float,mono:Font,copy:Font):
	tiny=mono
	printed=copy
	stand=arm(parent,"UniversalJig")
	var t:=K.tier(id)
	accent=["",FIX,"c59a55","7ebfc5",ICE][t]
	width=span
	# Hollow perimeter. A deep face can hang inside the frame on inversion.
	for side:int in [-1,1]:
		slab(side*11.161,0,3.687,15.678,BLACK,.007,.214,.906,SOFT)
		slab(side*11.16,0,3.538,15.458,"4a4e49",.187,.267,.885,METAL)
		slab(side*11.16,0,3.361,15.282,"202c2b",.436,.186,.781,RESIN)
		for edge:int in [-1,1]:
			slab(11.17*side,5.93*edge,2.985,3.27,"404844",.612,.071,.44,METAL)
			slab(11.17*side,5.93*edge,2.772,3.08,"253632",.676,.082,.381,SOFT)
			for i in 6:
				slab((10.236+i*.38)*side,6.922*edge,.087,.634,"928977",.759,.033,.026,METAL)
			pin(10.113*side,5.032*edge,.749,.148,-1.165*edge)
			pin(12.217*side,5.032*edge,.749,.148,.233*side)
			pin(12.217*side,7.091*edge,.749,.148,1.44*edge)
			slab(11.167*side,5.671*edge,1.247,.54,GUN,.761,.035,.128,METAL)
			slab(11.167*side,5.671*edge,1.021,.273,accent,.796,.018,.077,RESIN)
		slab(11.18*side,0.,2.356,6.784,BLACK,.563,.278,.735,SOFT)
		slab(11.18*side,0.,2.047,6.57,"616058",.783,.257,.652,METAL)
		slab(11.18*side,0.,1.721,6.166,GUN,.995,2.166,.45,METAL)
		for j in 8:
			slab(11.179*side,-2.84+j*.804,1.797,.221,BLACK,1.016,1.976,.098,SOFT)
		for edge:int in [-1,1]:
			disk(11.177*side,1.733*edge,.526,BLACK,3.155,.162,SOFT)
			disk(11.177*side,1.733*edge,.392,"9e9989",3.286,1.42,METAL)
			band(11.177*side,1.733*edge,.529,.087,accent,3.277,.085,METAL)
		slab(11.17*side,0.,1.245,2.035,STEEL,3.08,1.21,.307,METAL)
		# The end bridges sit outside the rotating face.
		slab(0.,7.264*side,19.273,.947,BLACK,.075,.341,.243,SOFT)
		slab(0.,7.264*side,19.19,.854,"504f47",.416,.188,.195,METAL)
		for i in 10:
			var px:float=-8.58+1.92*i
			slab(px,7.262*side,1.43,.424,"273531",.594,.047,.132,RESIN)
		pin(9.175,7.265*side,.614,.138,.814)
		pin(-9.175,7.265*side,.614,.138,.087)
	bake(stand,"Foundation")
	for side:int in [-1,1]:
		for edge:int in [-1,1]:
			disk(11.177*side,edge*1.733,.352,"a29c90",0,1.48,METAL)
		slab(11.167*side,0.,1.491,1.971,GUN,0.,1.312,.225,METAL)
		knees.append(bake(stand,"Ram"+str(side)))
	holder=arm(stand,"Lift")
	for side:int in [-1,1]:
		var axis:float=11.176*side
		slab(axis,0.,2.193,6.23,GUN,-.888,1.547,.487,METAL)
		slab(axis,0.,2.029,6.061,"202b2a",.634,.148,.422,SOFT)
		for end:int in [-1,1]:
			slab(axis,end*2.606,1.814,.59,"8f8b79",.745,.144,.139,METAL)
			pin(axis,end*2.606,.898,.14,.45,BRASS)
		push((11.17+width)*.5*side,0.,0.,0.,0.,-side*PI*.5)
		disk(0.,0.,.547,GUN,(width-11.18)*.5,11.15-width,METAL,36)
		band(0,0,.666,.143,accent,(width-11.14)*.5+.031,.21,METAL,36)
		band(0,0,.83,.298,BLACK,(width-11.145)*.5-.039,.176,SOFT,36)
		pop()
		slab((width+.105)*side,0,.242,2.204,BLACK,-.834,1.66,.114,SOFT)
		slab((width+.236)*side,0,.067,1.611,"817969",-.531,1.115,.039,METAL)
	# Reference bank, actual equipment markings, external insulation lever.
	slab(-11.19,0.,1.688,4.17,"394541",.76,.082,.246,METAL)
	slab(-11.19,-1.5,1.419,.865,BLACK,.84,.043,.142,RESIN)
	mark(-11.19,-1.498,.904,"0"+str(t),.426,PALE)
	for i in 8:
		slab(-11.194,-.475+i*.272,1.086,.108,BLACK,.841,.021,.042,SOFT)
	slab(11.73,0.,2.837,4.586,"263538",.671,.278,.293,METAL)
	slab(LEVER_X,0.,1.166,3.571,BLACK,.948,.139,.323,SOFT)
	slab(LEVER_X,0.,.394,3.195,"6c7773",1.068,.073,.143,METAL)
	mark(11.13,-1.268,.975,"OFF",.272,PALE)
	mark(11.13,1.276,.975,"ON",.312,PALE)
	for i in 6:
		slab(11.114,-.627+i*.246,.537,.058,accent,.969,.022,.02,METAL)
	bake(holder,"Bearings")
	slab(0.,0.,1.205,1.12,BLACK,-.106,.207,.261,SOFT)
	slab(0.,0.,1.089,1.01,FIX,.082,.34,.216,RESIN)
	for i in 3:
		slab(0.,-.189+i*.189,.654,.081,PALE,.409,.031,.029,RESIN)
	switch=bake(holder,"Isolator")
	slab(0.,0.,.731,.158,AQUA,0,.038,.061,LAMP)
	glow=bake(holder,"Lamp",Vector3(-11.187,.866,-.838))
	wire([Vector3(12.712,3.172,-2.197),Vector3(13.354,2.873,-2.085),
		Vector3(14.724,.645,-2.018),Vector3(16.48,.25,-1.373),Vector3(20.028,.29,-4.861),
		Vector3(18.091,.22,-9.08),Vector3(10.885,.186,-13.312),Vector3(4.624,.258,-16.321)],.166,BLACK,SOFT,7)
	wire([Vector3(-12.301,2.287,-.408),Vector3(-13.173,1.671,-.49),
		Vector3(-14.19,.214,-.846),Vector3(-16.478,.173,-2.179),
		Vector3(-16.237,.164,-7.632),Vector3(-13.088,.186,-16.917)],.097,"a9482e",SOFT,7)
	bake(stand,"Harness")
	_dock()
	pose(0.)

func _dock():
	# One removable module at a time. The empty carriage waits in front.
	var u:=DOCK.y-.32
	slab(0.,0.,8.736,5.694,"1e2a2b",0,.384,.689,SOFT)
	slab(0.,0.,8.566,5.522,"787668",.344,.302,.567,METAL)
	slab(0.,0.,8.389,5.294,"35413e",.615,.243,.46,RESIN)
	slab(0.,0.,4.446,5.024,"1a2526",.836,.196,.273,SOFT)
	slab(0.,0.,3.765,4.524,"222a2a",1.014,u-1.014,.217,SOFT)
	for side:int in [-1,1]:
		slab(side*2.286,0.,.519,3.486,"1e2525",.856,.4,.132,SOFT)
		slab(side*2.241,0.,.366,3.082,"a88b5b",1.245,.161,.093,METAL)
		slab(side*1.969,0.,.281,2.509,GUN,1.146,.258,.065,METAL)
		slab(side*1.851,0.,.129,2.256,BLACK,1.293,.347,.031,SOFT)
		for edge:int in [-1,1]:
			pin(side*2.254,edge*1.241,1.407,.116,.76)
			pin(side*3.781,edge*2.135,.862,.139,1.477,BRASS)
			pin(side*2.746,edge*2.135,.862,.139,.246)
		slab(side*3.296,0.,1.249,3.51,"253032",.844,.209,.331,SOFT)
		for j in 3:slab(side*3.29,-1.082+j*.274,.839,.122,"4c5852",1.039,.147,.061,METAL)
		slab(side*3.29,.627,.967,1.413,BLACK,1.044,.132,.244,SOFT)
	contact_edge(0.,2.159,u,10,.231)
	carriage=bake(stand,"PartsWell",Vector3(0.,0.,DOCK.z))
	slab(0.,0.,.807,1.221,"267262",.0,.226,.204,RESIN)
	slab(0.,0.,.743,1.14,"427f6e",.216,.077,.173,METAL)
	mark(.0,.286,.316,"SET",.223,PALE)
	line(-.213,-.229,-.063,-.084,.061,AQUA,.321,.033,LAMP)
	line(-.063,-.084,.207,-.351,.061,AQUA,.321,.033,LAMP)
	seal=bake(carriage,"Check",Vector3(-3.29,1.156,.627))
	slab(0.,0.,.807,1.221,"a35329",.0,.226,.204,RESIN)
	slab(0.,0.,.743,1.14,"b97538",.216,.077,.173,METAL)
	mark(.0,.286,.316,"FIT",.233,PALE)
	line(-.213,-.151,.0,-.337,.065,PALE,.321,.033,LAMP)
	line(.0,-.337,.213,-.151,.065,PALE,.321,.033,LAMP)
	refit=bake(carriage,"Refit",Vector3(3.29,1.156,.627))

func pose(blend:float):
	var lift:float=sin(blend*PI)*5.819
	for piston:Node3D in knees:
		piston.position.y=3.211
		piston.scale.y=(1.589+lift)/1.48
	holder.position.y=AXIS+lift
	switch.position=Vector3(LEVER_X,1.221,lerpf(1.174,-1.174,blend))
	glow.visible=blend<.17

