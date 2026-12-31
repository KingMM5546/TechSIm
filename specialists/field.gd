extends "res://specialists/front.gd"
## Decommissioned weather equipment. The physical references are independent
## of the weakened sensor returns. Only the observations can move the record.
const ARMY:="465144"
const SHADE:="252f29"
const BEZEL:="938062"
const CANVAS:="b2a881"
const PLATE:="4e5949"
const RED:="d86439"
const LEVEL_SCALE:=PI/49.
const Z_ZERO:=.46
const STYLUS:=Vector3(2.84,1.076,.116)
var marks:Array[Node3D]=[]
var plotted:=0.
var prior:=0.
var row:=0.

func _fabricate():
	match id:
		"gust":_wind()
		"level":_inclinometer()
		"pen":_barometer()

func _bumper(w:float,d:float):
	for side:int in [-1,1]:
		for edge:int in [-1,1]:
			var x:float=side*(w*.5-.976)
			var z:float=edge*(d*.5-1.243)
			slab(x,z,.968,1.654,BLACK,.023,.129,.297,SOFT)
			slab(x,z,.824,1.487,SHADE,.134,.141,.242,RESIN)
			pin(x,z-.377*edge,.273,.182,.86*edge,BEZEL)
			for i in 3:
				slab(x,z+edge*(.089+i*.188),.593,.119,"6b6956",.267,.057,.047,METAL)

func _wind():
	box(20.,13.01,1.274,SHADE,ARMY,PLATE,BEZEL)
	_bumper(20.,13.01)
	slab(-3.34,.0,10.482,10.447,SHADE,.002,.397,.962,METAL)
	slab(-3.34,.0,10.113,10.12,"837c63",.39,.122,.862,METAL)
	disk(-3.341,.0,4.891,BLACK,.495,.161,SOFT,64)
	disk(-3.341,.0,4.687,"333d34",.645,.064,METAL,64)
	for i in 30:
		var slot:=ray(i*TAU/30.,4.322)
		push(slot.x-3.341,slot.y,.699,-i*TAU/30.)
		slab(0.,0.,.289,.491,"192622",.0,.071,.141,SOFT)
		pop()
	for n in 4:
		band(-3.341,.0,1.211+n*.831,.041,"686754",.721,.042,METAL,56)
	disk(-3.341,.0,1.398,BEZEL,.711,.087,METAL,44)
	disk(-3.341,.0,1.186,SHADE,.786,.143,METAL,44)
	disk(-3.341,.0,.756,BLACK,.917,.198,SOFT)
	disk(-3.341,.0,.463,"b3af96",1.108,.701,METAL)
	for i in 4:
		var pl:=ray(TAU*(i+.5)/4.,6.565)
		pin(-3.34+pl.x,pl.y,.524,.183,i*.316,BRASS)
	slab(2.239,.0,.206,10.291,BEZEL,.003,.094,.059,METAL)
	mark(5.258,-4.923,.027,"G U S T   /   12",.427,PALE)
	mark(5.3,2.624,.026,"AIR  GATE",.311,PALE)
	display(Vector3(5.291,.013,1.645),3.91,1.045,AMBER)
	bake(deck,"WindTunnel")
	analog(Vector3(5.211,.037,-1.787),2.557,"RPM",160,BEZEL,"dfd6b8")
	disk(0.,0.,.813,GUN,.0,.276,METAL)
	for i in 3:
		var a:=TAU*i/3.
		push(.0,.0,.0,-a)
		slab(0.,-1.651,.216,2.859,STEEL,.092,.15,.083,METAL)
		slab(0.,-1.716,.109,2.363,"71715d",.249,.021,.019,INK)
		disk(0.,-2.934,.357,GUN,.033,.227,METAL)
		# Three cup openings face the same direction round the spindle.
		push(.0,-3.059,.222,.0,.0,-PI*.5)
		disk(.0,.0,.397,BEZEL,-.588,.521,METAL,36,.861)
		disk(.0,.0,.859,BEZEL,-.093,.547,METAL,36,1.127)
		disk(.0,.0,1.075,BLACK,.436,.047,SOFT,36)
		band(.0,.0,1.136,.116,STEEL,.406,.166,METAL,36)
		disk(.0,.0,.906,"3e463d",.475,.047,METAL,36)
		band(.0,.0,.327,.228,"beb593",-.622,.128,METAL,28)
		pop()
		pop()
	disk(.0,.0,.691,"353e35",.226,.331,RESIN)
	disk(.0,.0,.516,RED,.548,.148,RESIN)
	pin(.0,.0,.703,.223,.561,BRASS)
	keep("Anemometer",Vector3(-3.341,1.803,.0))
	track(Vector3(3.492,.023,3.895),Vector3(7.046,.023,3.895),1.122,RED)

func _inclinometer():
	round_case(8.267,"66705b","292e2c","ad956c")
	disk(.0,Z_ZERO,6.972,BLACK,.023,.091,SOFT,76)
	disk(.0,Z_ZERO,6.787,"d0c6a6",.11,.061,INK,76)
	band(.0,Z_ZERO,6.78,.114,BEZEL,.161,.143,METAL,72)
	ruler(.0,Z_ZERO,.176,5.581,-25.*LEVEL_SCALE,25.*LEVEL_SCALE,50,5,SHADE,.665,.061)
	for j in 11:
		var q:=ray((5.*j-25.)*LEVEL_SCALE,5.106)
		mark(q.x,q.y+Z_ZERO,.192,str(j*5),.439,"2b342c")
	arc(.0,Z_ZERO,.177,5.519,-25.*LEVEL_SCALE,25.*LEVEL_SCALE,.052,"6e745e")
	for i in 3:
		var t:float=(K.input(id,i)-25)*LEVEL_SCALE
		var pos:=ray(t,6.394)
		disk(pos.x,pos.y+Z_ZERO,.204,RED,.186,.062,RESIN,20)
		disk(pos.x,pos.y+Z_ZERO,.083,PALE,.242,.029,LAMP,16)
	for i in 5:
		arc(.0,Z_ZERO,.177,3.811-i*.516,-1.485,1.485,.021,"a0936e")
	mark(.0,-6.967,.027,"R I D G E    •    FS 7",.366,CREAM)
	mark(.0,2.045,.185,"TILT    /    DEGREES",.367,GUN)
	for side:int in [-1,1]:
		slab(side*3.487,3.221,1.981,1.126,BEZEL,.163,.178,.263,METAL)
		pin(side*3.487,3.223,.334,.294,side*.45,"7f7154")
		pin(side*4.519,4.628,.171,.226,.228)
	display(Vector3(0.,.189,3.716),3.773,1.486,AQUA)
	slab(0.,5.566,6.398,1.133,GUN,.169,.293,.463,METAL)
	slab(0.,5.566,5.886,.733,"abb874",.426,.145,.349,GLASS)
	for side:int in [-1,1]:
		slab(.578*side,5.566,.054,.778,BLACK,.576,.026,0.,INK)
		slab(.764*side,5.566,.044,.778,BLACK,.576,.026,0.,INK)
		slab(2.872*side,5.566,.44,.915,"77826a",.292,.291,.194,METAL)
		for k in 5:slab(side*(1.127+k*.298),5.553,.037,.313,"5a6b4a",.56,.047,.018,INK)
	bake(deck,"SlopeScale")
	pill(0.,.0,.429,.317,"faf3cd",.0,.095,GLASS)
	band(.0,.0,.317,.034,"7c8c5b",.047,.03,METAL,24)
	keep("Bubble",Vector3(.0,.599,5.566))
	# The orange arm is the commanded inclination. The dark needle is the
	# actual return. Both remain visible when they disagree.
	slab(.0,-2.864,.236,5.684,"a65933",.0,.137,.112,METAL)
	slab(.0,-5.774,.786,.391,RED,.117,.184,.129,RESIN)
	disk(.0,.0,.847,BEZEL,.0,.286,METAL)
	keep("SetArm",Vector3(.0,.323,Z_ZERO))
	slab(0.,-2.138,.136,5.888,"283136",0.,.137,.056,METAL)
	disk(.0,.0,.738,"242f2c",.086,.256,RESIN)
	slab(.0,-4.851,.279,.542,"19373c",.131,.081,.068,METAL)
	keep("ReadArm",Vector3(.0,.673,Z_ZERO))
	knurl(.0,.0,.0,.594,.289,GUN,RED)
	radial(.0,.0,.322,.176,.576,.0,.081,PALE,LAMP)
	keep("Wheel",Vector3(.0,1.044,Z_ZERO))
	register_wheel(Vector3(.0,.458,Z_ZERO),6.083,LEVEL_SCALE*15.)

func _barometer():
	box(20.47,13.572,1.09,"5b614a","3b4639","475043","957a51")
	_bumper(20.47,13.572)
	slab(-3.495,-.181,10.923,10.584,"232f2a",.0,.28,.453,SOFT)
	slab(-3.495,-.178,10.517,10.293,"958158",.275,.139,.37,METAL)
	slab(-3.495,-.179,10.291,9.941,"343e35",.409,.13,.304,METAL)
	slab(-3.495,-.179,9.631,9.623,"d6cbac",.534,.093,.072,INK)
	for i in 31:
		var z:float=-4.39+i*.279
		var col:="987f66" if i%5==0 else "b6aa8d"
		line(-8.17,z,1.241,z,.029 if i%5==0 else .018,col,.637)
	for i in 34:
		var x:float=-8.059+i*.274
		line(x,-4.548,x,4.06,.018,"b3a589",.65)
	for j in 4:
		var z:float=3.486-j*2.047
		mark(-7.075,z,.704,str(j*12),.338,"624d3f")
	for side:int in [-1,1]:
		push(-3.498+side*4.857,-.174,.734,.0,PI*.5)
		disk(0,0,.374,"9e8964",-4.78,9.54,METAL,24)
		for end:int in [-1,1]:
			disk(0,0,.517,GUN,end*4.338-.261,.527,METAL,32)
		pop()
	slab(5.351,.0,6.228,10.864,"29352d",.009,.231,.459,METAL)
	mark(5.473,-4.751,.258,"S L E E T    /   6",.457,PALE)
	display(Vector3(4.331,.251,-3.495),3.531,1.049,AMBER)
	disk(STYLUS.x,STYLUS.z,.831,BEZEL,.221,.871,METAL)
	slab(5.02,2.784,2.932,.328,"9e8158",.317,.132,.095,METAL)
	mark(5.376,4.232,.256,"BELLOWS",.396,PALE)
	for i in 4:
		grille(4.631,-1.808+i*.294,.246,1.633,1)
	bake(deck,"PressureChart")
	track(Vector3(7.246,.265,-2.511),Vector3(7.246,.265,2.348),1.178,RED)
	push(0.,0.,0.,0.,-PI*.5)
	for i in 7:
		var y:=.17+i*.334
		disk(0.,0.,.916,BEZEL,y,.194,METAL,32,.768)
		disk(0.,0.,.795,"cbaa62",y+.189,.167,METAL,32,.916)
		band(0.,0.,.97,.117,BRASS,y-.039,.101,METAL,32)
	pop()
	slab(0.,-2.521,2.339,.392,"9c845d",-.618,1.234,.166,METAL)
	keep("Bellows",Vector3(4.959,1.37,2.597))
	slab(0.,0.,.263,6.381,"f7bb63",.0,.043,.029,METAL)
	bake(deck,"MotionRod",Vector3(4.966,.295,-.116))
	slab(-3.813,.0,7.845,.291,"9f7641",.0,.138,.135,METAL)
	slab(-3.547,.0,5.792,.088,"d99936",.129,.042,.038,METAL)
	disk(0.,0.,.627,"7a674b",.011,.419,METAL)
	pin(.0,.0,.436,.276,.481)
	slab(-7.537,.0,.866,.418,BLACK,-.041,.229,.168,SOFT)
	disk(-7.692,.0,.174,"be3c26",-.388,.57,METAL)
	keep("Pen",STYLUS)
	for i in 21:
		slab(0.,.0,.124,.036,"b13e31",.0,.032,.013,INK)
		marks.append(keep("Trace"+str(i)))

func _response(dt:float):
	match id:
		"gust":
			if not reduced:spin=fposmod(spin+dt*TAU*watched/60.,TAU)
			rig.Anemometer.rotation.y=-spin
		"level":
			rig.SetArm.rotation.y=-bearing(dial)
			rig.ReadArm.rotation.y=-(watched-25.)*LEVEL_SCALE
			rig.Bubble.position.x=clampf((10.+dial*15.-watched)*.126,-2.245,2.245)
		"pen":
			rig.Bellows.scale.z=1.534-.479*dial
			var z:=3.486-watched*.17058-STYLUS.z
			rig.Pen.rotation.y=asin(clampf(z/7.692,-1.,1.))
			var x:float=STYLUS.x-7.692*cos(rig.Pen.rotation.y)
			var xx:=3.486-watched*.17058
			for i in marks.size():
				var u:float=i/20.
				marks[i].position=Vector3(x-1.945+1.947*u,.682,xx+(1.-u)*.166*sin(i*.46))
				marks[i].rotation.y=atan2((1.-u)*.166*sin(i*.46)-(.95-u)*.166*sin((i+1)*.46),.098)
				marks[i].visible=selected!=-1

