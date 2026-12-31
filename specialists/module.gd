extends "res://specialists/fabrication.gd"
## One physical card. Its grip, calibration mechanism and state travel together
## from the installed socket to the service well. Never spawn a second copy.
const Kit=preload("res://specialists/instruments.gd")
const Lab=preload("res://specialists/calibration.gd")
const Ceramic=preload("res://specialists/ceramic_card.gd")
const CENTER:=-.063
const MIDDLE:=Vector3(0.,.543,CENTER)
const ORBIT:=[1.077,.692,.324]
const BRIDGE:=[Vector2(-.866,-.758),Vector2(0,-.924),Vector2(.866,-.758),Vector2(.622,.681),Vector2(-.622,.681)]
const PAD_SPAN:=.82
const BAND:=.739
const STROKE:=2.164
var root:Node3D
var job:Dictionary
var p:=0
var mode:=""
var color:=""
var traces:=""
var ink:=""
var gate:=""
var moving:Array[Node3D]=[]
var lights:Array[Node3D]=[]
var stamp:Node3D
var stable:Node3D

func build(parent:Node3D,s:Dictionary,position_index:int,mono:Font,copy:Font):
	tiny=mono
	printed=copy
	job=s
	p=position_index
	var t:=Kit.tier(s.id)
	pearl=t==4
	mode=Kit.repair(s.id,p)
	color=["",["275341","2a4647","654534"][p],["414835","343d35","394536"][p],["263942","21364a","293a4a"][p],["30334a","253443","372e47"][p]][t]
	traces=["","49825f","75764a","387486","a76c95"][t]
	ink=ICE if pearl else PALE
	gate=ROSE if pearl else FIX
	root=arm(parent,"Module"+Kit.CODES[p])
	if pearl:
		stable=Ceramic.new().build(root,s.id,p,tiny,printed)
	else:
		_circuit()
		_back()
	match mode:
		"drive":_trimmer()
		"ribbon":_guides()
		"clean":_windows()
		"bridge","weave":_studs()
		"orbit":_rings()
		"chorus":_resonator()
	sync()

func _circuit():
	var edge:=COPPER
	slab(0.,0.,3.588,4.47,"131e1d",0,.06,.181,RESIN)
	slab(0.,0.,3.57,4.454,edge,.048,.047,.173,METAL)
	slab(0.,0.,3.562,4.446,color,.073,.094,.174,LAMINATE)
	slab(0.,0.,3.536,4.414,color,.151,.049,.169,LAMINATE)
	contact_edge(0.,2.011,.201,11,.197)
	for side:int in [-1,1]:
		for j in 5:
			var px:float=side*(1.061+j*.093)
			var q:float=-1.743+j*.086
			line(px,q,px+side*.489,q+.473,.024,traces,.201)
			line(px+side*.489,q+.473,px+side*.489,.991-j*.066,.024,traces,.201)
			line(px+side*.489,.991-j*.066,side*(.917+.132*j),1.564,.024,traces,.201)
			line(side*(.917+.132*j),1.564,side*(.772+j*.099),1.83,.024,traces,.201)
			through(side*(1.57-.095*j),-1.479,.213,.037)
		for j in 8:
			var v:float=-1.062+j*.302
			through(side*1.611,v,.211,.047)
			if j%3==p:resistor(side*1.396,v,.217,.197,["bc8946","7c6950","2c2e2d"][p])
		through(side*1.491,-1.914,.211,.122)
		through(side*1.491,1.936,.211,.122)
		chip(side*1.341,1.495,.224,.424,.461,3,"182223")
	slab(.0,-1.779,2.382,.534,"16201f",.211,.031,.06,INK)
	mark(0.,-1.758,.255,Kit.CODES[p]+"   "+Kit.module(job.id,p).to_upper(),.218,ink)
	for j in 4:
		resistor(-.723+.463*j,1.548,.211,.284,"835f41")
	mark(-1.397,1.071,.237,"Q"+str(p+1),.13,ink)
	mark(1.395,1.07,.237,["IN","IO","Δ"][p],.13,ink)
	bake(root,"Card")
	disk(1.251,1.941,.093,AQUA,.228,.031,LAMP)
	stable=bake(root,"Confirmed")
	# Serrated tail and the compliant grip on the player-facing edge.
	slab(.0,2.134,1.529,.221,GUN,.235,.113,.091,METAL)
	for j in 8:
		slab(-.604+.174*j,2.155,.072,.153,BRASS,.339,.064,.031,METAL)
	bake(root,"Tail")

func _trimmer():
	disk(.0,CENTER,1.182,GUN,.207,.134,METAL,52)
	disk(.0,CENTER,1.058,BLACK,.31,.042,SOFT,48)
	ruler(.0,CENTER,.352,.926,0.,TAU,60,5,PALE,.119,.024)
	var t:=Lab.target(job,p)*TAU/12.
	for n in 12:
		var q:=ray(n*TAU/12.,1.112)
		disk(q.x,q.y+CENTER,.03,PALE,.342,.014,INK,10)
	radial(0.,CENTER,.363,.926,1.207,t,.072,AQUA,LAMP)
	var at:=ray(t,1.238)
	disk(at.x,at.y+CENTER,.057,AQUA,.367,.033,LAMP,16)
	bake(root,"FineScale")
	knurl(0.,0.,0.,.901,.312,"9f7033","bd8744",METAL,32)
	disk(.0,.0,.532,GUN,.315,.057,RESIN,28)
	slab(0.,0.,.161,.744,VOID,.359,.039,.041,INK)
	slab(0.,-.679,.094,.394,WHITE,.35,.044,.021,LAMP)
	moving.append(bake(root,"Trim",Vector3(0.,.359,CENTER)))

static func flex_spot(i:int,v:float)->Vector3:
	return Vector3((i-1)*PAD_SPAN,.57,-.984+v*.368)

func _guides():
	var target:=Lab.target(job,p)
	for i in 3:
		var x:=flex_spot(i,0.).x
		slab(x,-.059,.613,2.345,BLACK,.209,.083,.105,SOFT)
		slab(x,-.059,.483,2.201,"b77233",.283,.062,.087,RESIN)
		for j in 5:
			slab(x+(j-2)*.083,-.058,.041,2.123,"ede09d",.339,.018,.01,METAL)
		for j in 6:
			var z:=flex_spot(i,float(j)).z
			disk(x+.338,z,.034,DULL,.311,.029,METAL,12)
		var y:=flex_spot(i,Lab.digit(target,i)).z
		slab(x-.326,y,.142,.072,AQUA,.34,.041,.023,LAMP)
		slab(x+.326,y,.142,.072,AQUA,.34,.041,.023,LAMP)
	bake(root,"FlexGuides")
	for i in 3:
		slab(.0,.0,.571,.36,"c8bd9d",-.194,.194,.068,RESIN)
		slab(0.,0.,.486,.254,GUN,-.012,.086,.048,METAL)
		slab(0.,0.,.561,.042,WHITE,.067,.014,.016,LAMP)
		moving.append(bake(root,"Clamp"+str(i)))

static func brush_spot(i:int,side:float)->Vector3:
	return Vector3(side*STROKE*.5,.385,CENTER+(i-1)*BAND)

func _windows():
	for i in 3:
		var z:=brush_spot(i,0.).z
		slab(0.,z,2.477,.673,GUN,.211,.066,.164,METAL)
		slab(0.,z,2.397,.591,"986637",.267,.061,.126,METAL)
		for j in 12:
			slab(-1.034+j*.188,z,.158,.507,"e9b15a",.316,.049,.042,METAL)
	bake(root,"Lands")
	for i in 3:
		for j in 24:
			var x:float=-1.038+2.078*((j*11+i*7)%24)/23.
			var z:float=brush_spot(i,0.).z+.097*sin(j*2.361+i)
			disk(x,z,.127+.033*cos(i*3+j*.619),"375b45" if j%3 else "73a685",.364,.039,SOFT,12)
			disk(x+.041,z+.026,.054,"9ea580" if j%4 else "693818",.393,.018,SOFT,10)
		moving.append(bake(root,"Oxide"+str(i)))

func stud(i:int)->Vector3:
	var pos:Vector2=BRIDGE[i] if mode=="bridge" else ray(i*TAU/7.,1.002)
	return Vector3(pos.x,.513,pos.y+CENTER)

func _studs():
	var sequence:=Lab.sequence(job,p)
	var r:=.271 if pearl else .306
	for i in sequence.size():
		var pt:=stud(i)
		if i>0:
			var a:=stud(sequence[i-1])
			var b:=stud(sequence[i])
			line(a.x,a.z,b.x,b.z,.079,BLACK,.209)
			line(a.x,a.z,b.x,b.z,.037,traces,.223)
		disk(pt.x,pt.z,r+.053,BLACK,.241,.083,SOFT)
		disk(pt.x,pt.z,r,CREAM if pearl else BRASS,.313,.091,GLASS if pearl else METAL)
		disk(pt.x,pt.z,r-.042,DEEP,.389,.111,RESIN)
		mark(pt.x,pt.z+.011,.512,str(i+1),.258,ink)
	if pearl:
		crown(0.,CENTER,.259,.493,ICE,"403b4a")
	bake(root,"Interconnect")
	for i in sequence.size():
		var pt:=stud(sequence[i])
		if i:
			var last_pt:=stud(sequence[i-1])
			line(last_pt.x,last_pt.z,pt.x,pt.z,.062,ICE if pearl else SILVER,.267,.064,LAMP if pearl else METAL)
		band(pt.x,pt.z,r+.02,.071,ICE if pearl else AQUA,.442,.076,LAMP)
		moving.append(bake(root,"Joint"+str(i)))
		band(pt.x,pt.z,r+.089,.047,AMBER,.413,.048,LAMP)
		lights.append(bake(root,"Cue"+str(i)))

func _rings():
	var target:=Lab.target(job,p)
	disk(0.,CENTER,1.267,BLACK,.201,.113,SOFT,48)
	for j in 6:
		radial(0.,CENTER,.318,.083,1.272,j*TAU/6.,.035,AMBER,LAMP)
	bake(root,"Gimbal")
	for i in 3:
		var r:float=ORBIT[i]
		var h:float=.371+i*.08
		var t:=Lab.digit(target,i)*TAU/6.
		band(0.,0.,r+.137,.258,["decfae","94bbb6","d4a9b3"][i],0.,.12,GLASS,52)
		band(0.,0.,r+.129,.026,BRASS,.109,.032,METAL,48)
		for j in 6:
			var pt:=ray(TAU*j/6.,r)
			disk(pt.x,pt.y,.065,DEEP,.114,.027,INK,14)
		radial(0.,0.,.142,r-.129,r+.139,0.,.095,AQUA,LAMP)
		moving.append(bake(root,"Tide"+str(i),Vector3(0.,h,CENTER)))
		var pos:=ray(t,r+.147)
		disk(pos.x,pos.y,.056,AMBER,h+.155,.052,LAMP,16)
		var v:=ray(t,r-.133)
		disk(v.x,v.y,.05,AMBER,h+.155,.052,LAMP,16)
		bake(root,"Witness"+str(i),Vector3(0.,0.,CENTER))
	pill(0.,CENTER,.142,.142,ICE,.489,.211,GLASS,24)
	bake(root,"Eye")

func _resonator():
	var target:=Lab.target(job,p)
	for i in 3:
		var x:float=(i-1)*.836
		slab(x,-.445,.719,1.483,BLACK,.22,.074,.227,SOFT)
		slab(x,-.445,.629,1.352,INDIGO,.281,.083,.186,GLASS)
		for j in 4:
			var z:=.042-j*.322
			slab(x,z,.487,.182,DEEP,.352,.033,.066,INK)
		var mark_z:=.042-Lab.digit(target,i,4)*.322
		slab(x,mark_z,.703,.051,AMBER,.419,.067,.025,LAMP)
		disk(x,.771,.374,BLACK,.203,.156,SOFT)
	bake(root,"Phase")
	for i in 3:
		var x:float=(i-1)*.836
		slab(0.,0.,.443,.126,ICE,0,.137,.05,LAMP)
		moving.append(bake(root,"Note"+str(i),Vector3(x,.421,.042)))
		pill(.0,0.,.322,.322,PALE,0.,.276,GLASS)
		for j in i+1:
			var dx:float=(j-i*.5)*.117
			disk(dx,.0,.033,INDIGO,.263-.356*dx*dx,.021,INK,12)
		lights.append(bake(root,"Pad"+str(i),Vector3(x,.393,.771)))

func sync(preview:=-1,lit_index:=-1):
	var value:int=preview if preview>=0 else job.work[p]
	if not (Kit.faults(job.id,job.roll)&(1<<p)):value=Lab.target(job,p)
	stable.visible=bool(job.fixed&(1<<p))
	for i in moving.size():
		var n:Node3D=moving[i]
		match mode:
			"drive":n.rotation.y=-value*TAU/12.
			"clean":n.visible=not (value&(1<<i))
			"ribbon":n.position=flex_spot(i,Lab.digit(value,i))
			"bridge","weave":
				n.visible=i<value
				lights[i].visible=lit_index==i
			"orbit":n.rotation.y=-Lab.digit(value,i)*TAU/6.
			"chorus":
				n.position.z=.042-Lab.digit(value,i,4)*.322
				lights[i].position.y=.324 if lit_index==i else .393


func _back():
	# The service controls are on the underside. The installed face exposes
	# the reading field and assembly solder, with no off-board preview.
	push(0.,0.,0.,0.,0.,PI)
	slab(0.,0.,3.556,4.422,color,-.029,.076,.159,LAMINATE)
	for side:int in [-1,1]:
		for j in 6:
			var x:float=(.812+j*.133)*side
			var z:float=-1.676+.147*j
			line(x,z,x,1.342-j*.097,.054,traces,.047)
			line(x,1.342-j*.097,x-.462*side,1.871,.054,traces,.047)
			line(x-.462*side,1.871,x-.462*side,2.052,.054,traces,.047)
			through(x,z,.057,.048)
		through(1.537*side,-1.98,.066,.122)
		through(1.537*side,1.931,.066,.122)
		for j in 7:
			if j%3==1:
				vias(1.28*side-.099,-.919+j*.318,.074,3,.124)
			else:
				resistor(side*1.418,-.919+j*.318,.067,.266,"c3a063")
		slab(side*1.147,1.323,.26,.47,SILVER,.069,.091,.07,METAL)
		slab(side*1.147,1.323,.216,.271,BLACK,.151,.065,.047,RESIN)
	for i in 13:
		var w:float=(i-6)*.156
		line(w,-1.236,w,.876,.044,traces,.057)
	slab(0.,-1.709,2.631,.597,BLACK,.061,.029,.092,INK)
	mark(0.,-1.686,.096,Kit.CODES[p]+"   "+Kit.module(job.id,p).to_upper(),.261,ink)
	contact_edge(0.,-2.057,.071,13,.161)
	contact_edge(0.,2.012,.074,13,.161)
	for i in 5:resistor(-.736+i*.368,1.344,.051,.228)
	match mode:
		"drive":
			disk(.0,-.078,.908,GUN,.085,.091,METAL,40)
			for i in 5:
				band(.0,-.078,.865-i*.126,.081,"c47742",.16,.076,METAL,40)
			disk(.0,-.078,.261,"363d42",.177,.073,METAL,20)
		"ribbon":
			slab(.0,-.078,1.951,1.88,BLACK,.073,.071,.128,RESIN)
			for i in 11:
				slab(-.811+i*.162,-.068,.099,1.593,BRASS,.137,.078,.044,METAL)
			for side:int in [-1,1]:
				slab(.0,-.078+side*.716,1.911,.273,"dac7a6",.173,.084,.083,RESIN)
			slab(.0,-.079,2.012,.374,GUN,.161,.114,.058,METAL)
		"clean":
			slab(.0,-.078,1.983,1.67,"808982",.073,.083,.244,METAL)
			slab(.0,-.078,1.821,1.481,"222c2f",.151,.055,.19,SOFT)
			for i in 6:
				for j in 5:
					disk(-.678+i*.271,-.613+j*.269,.088,"c5b376",.203,.039,METAL,12)
		"bridge":
			chip(.0,-.079,.064,1.531,1.561,10)
			for side:int in [-1,1]:
				for i in 8:slab(-.627+i*.179,-.079+.85*side,.096,.228,STEEL,.066,.065,.018,METAL)
			mark(.0,-.099,.211,"SK • "+str(21+p),.246,STEEL)
	pop()
	bake(root,"SensorFace")

