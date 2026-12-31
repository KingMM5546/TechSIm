extends "res://specialists/fabrication.gd"
## Rear service rear. A captive lock turns in the actual cover. A card can
## enter the separate cradle only after the release command changes its tray.
const Rules=preload("res://specialists/catalog.gd")
const Card=preload("res://specialists/module.gd")
const Rack=preload("res://specialists/rack.gd")
const Stand=preload("res://specialists/cradle.gd")
const Kit=Rules.Kit
const LEVEL:=1.334
const ROOF:=2.427
const HANDLE:=Vector3(0.,.55,.0)
const GRIP_Z:=2.283
const LOCK_H:=.53
const JUMP:=7.136
const PITCH:=3.954
var rear:Node3D
var panel:Node3D
var rack:Rack
var s:Dictionary
var cards:Array[Card]=[]
var clips:Array[Node3D]=[]
var spots:Array[Vector3]=[]
var jumps:Array[Node3D]=[]
var sockets:Array[Node3D]=[]
var tint:=""
var dark:=""
var next:=""
var build_number:=0
var interval:=0.
var open_amt:=0.

func anchor(p:int)->Vector3:
	if rack:return rack.cols[p]
	return Vector3((p-1)*PITCH,LEVEL,0.)

func grip()->Vector3:
	return panel.to_global(rack.handle() if rack else HANDLE)

func build(parent:Node3D,data:Dictionary,front:Node3D,accent:String,mono:Font,copy:Font):
	tiny=mono
	printed=copy
	s=data
	tint=accent
	pearl=Kit.tier(s.id)==4
	var tier:=Kit.tier(s.id)
	dark=["","2d3232","41483a","343d46","252a3b"][tier]
	next=["",AMBER,"bba761",STEEL,ICE][tier]
	build_number=Kit.draw(s.id,s.roll,2,8000)+1000
	rear=arm(parent,"Backplane")
	rear.rotation.x=PI
	panel=arm(rear,"Hatch")
	if tier>=2:
		rack=Rack.new()
		rack.build(self,build_number)
	else:
		_dock()
		_cover()
	for i in 3:
		var card:=Card.new()
		card.build(front,s,i,tiny,printed)
		cards.append(card)
	pose(1. if s.open else 0.,s.locks,0.,-1,0.)

func _dock():
	slab(.0,.0,13.975,6.459,"0b191b",1.043,.142,.464,SOFT)
	slab(.0,.0,13.867,6.354,dark,1.169,.126,.389,METAL)
	slab(.0,.0,12.712,5.795,"253131",1.284,.036,.293,LAMINATE)
	for side:int in [-1,1]:
		slab(.0,2.883*side,13.125,.53,dark,1.24,1.116,.123,METAL)
		slab(.0,2.883*side,12.832,.402,"171c1d",2.349,.077,.126,SOFT)
		slab(.0,2.901*side,12.387,.092,"997445",2.421,.036,.021,METAL)
		slab(6.473*side,.0,.874,6.064,dark,1.222,1.142,.176,METAL)
		slab(6.469*side,.0,.782,5.903,"252d2d",2.354,.097,.236,SOFT)
		for j in 9:
			through(6.463*side,-1.903+j*.473,2.441,.082,"776342")
		slab(1.974*side,.0,.252,5.141,"6a6d66",1.322,.223,.106,METAL)
		for k in 9:
			through(1.976*side,-2.207+k*.528,1.529,.076)
	for j in 3:
		var x:=anchor(j).x
		slab(x,.0,3.688,4.813,BLACK,1.30,.034,.169,SOFT)
		slab(x,.0,3.318,4.351,"244439",1.315,.015,.166,LAMINATE)
		slab(x,-2.387,2.344,.364,"151d1d",1.293,.929,.119,RESIN)
		contact_edge(x,-2.244,2.233,13,.161)
		for i in 12:
			var dx:=x-.834+i*.15
			line(dx,-2.21,dx,-1.74,.044,BRASS,1.34,.078,METAL)
			slab(dx,-.336,.06,2.992,"9a8745",1.329,.031,0.,METAL)
			through(dx,1.668,1.341,.055)
		for side:int in [-1,1]:
			slab(x+1.497*side,2.316,.516,.397,BLACK,1.298,.311,.09,RESIN)
			pin(x+1.497*side,2.309,1.598,.113,.174)
		mark(x,.04,1.379,Kit.CODES[j],.661,PALE)
	bake(rear,"ModuleRack")
	for j in 3:
		var x:=anchor(j).x
		slab(0.,.0,1.944,.479,"201d1b",0.,.129,.178,SOFT)
		slab(0.,.0,1.718,.414,tint,.111,.093,.124,RESIN)
		for n in 7:slab((n-3)*.179,0.,.051,.256,"3a3026",.201,.042,.016,INK)
		jumps.append(bake(rear,"Catch"+str(j),Vector3(x,2.131,GRIP_Z)))
		for q in 7:
			slab(.0,0.,.428,.131,DULL,.0,.049,.043,METAL)
			bake(rear,"Strap"+str(j)+"_"+str(q),Vector3(x+(q-3)*.501,2.462,-2.911))
		slab(0.,.0,2.991,.078,AMBER,.0,.062,.021,LAMP)
		sockets.append(bake(rear,"Flag"+str(j),Vector3(x,2.473,2.917)))

func _cover():
	var n:=Rules.lock_count(s.id)
	if n==2:spots=[Vector3(-6.34,LOCK_H,0.),Vector3(6.34,LOCK_H,0.)]
	elif n==3:spots=[Vector3(-6.34,LOCK_H,-1.969),Vector3(6.34,LOCK_H,-1.969),Vector3(0.,LOCK_H,2.458)]
	else:spots=[Vector3(-6.34,LOCK_H,-1.922),Vector3(6.34,LOCK_H,-1.922),Vector3(6.34,LOCK_H,1.922),Vector3(-6.34,LOCK_H,1.922)]
	slab(0,0,13.936,6.487,BLACK,0,.074,.429,SOFT)
	slab(0,0,13.859,6.385,dark,.068,.159,.394,METAL)
	slab(0,0,13.696,6.19,tint,.216,.072,.344,GLASS if pearl else METAL)
	slab(0,0,13.563,6.077,dark,.278,.055,.29,METAL)
	for point:Vector3 in spots:
		disk(point.x,point.z,.472,BLACK,.318,.083,SOFT,32)
		band(point.x,point.z,.458,.065,STEEL,.399,.059,METAL,32)
		arc(point.x,point.z,.347,.568,-PI*.5,0.,.046,next)
		radial(point.x,point.z,.341,.474,.591,-PI*.5,.081,next)
		radial(point.x,point.z,.341,.474,.591,0.,.081,next)
	if pearl:
		for side:int in [-1,1]:
			var x:=side*3.712
			for k in 7:
				band(x,0.,.477+k*.241,.105,CREAM,.339,.067,GLASS,44)
			for j in 6:
				var a:=ray((j+.5)*TAU/6.,1.481)
				disk(x+a.x,a.y,.088,ICE,.413,.051,LAMP,18)
			disk(x,.0,.389,BLACK,.332,.093,SOFT)
			pill(x,.0,.267,.267,ROSE,.406,.091,GLASS,24)
	else:
		var ident:=Kit.draw(s.id,997,33,13)
		for side:int in [-1,1]:
			var x:=side*3.778
			slab(x,0.,3.483,4.471,BLACK,.324,.051,.278,SOFT)
			slab(x,0.,3.331,4.267,"424b48" if side>0 else "787568",.369,.062,.227,METAL)
			if side>0:
				for k in 5:
					var z:float=-1.694+k*.872
					var w:float=1.53+.996*absf(cos((k+1)*ident*.348))
					grille(x,z,.424,w,3,.184,BLACK,"646a62")
			else:
				slab(x,0.,3.148,4.122,"232a2c",.424,.043,.19,SOFT)
				mark(x,-1.455,.471,Kit.CODES[(ident+1)%3]+"  "+str(ident+21)+" / "+str(build_number),.363,PALE)
				mark(x,-.804,.471,"SERVICE  PLATE",.219,STEEL)
				for j in 21:
					slab(x-1.201+j*.12,.034,.035+.049*absf(cos(j*ident*.63)),.658,DULL,.47,.018,0.,INK)
				mark(x,.836,.471,"P I N E   •   "+str(Kit.tier(s.id)),.264,STEEL)
				slab(x,1.39,2.413,.18,tint,.47,.031,.052,METAL)
	slab(0,0.,2.32,2.047,BLACK,.334,.087,.546,SOFT)
	slab(0,0.,1.984,1.726,tint,.407,.238,.432,GLASS if pearl else METAL)
	for j in 5:slab(.0,-.527+j*.263,1.388,.124,dark,.642,.038,.046,SOFT)
	if not pearl:
		mark(0.,-1.796,.341,"G R I P",.32,PALE)
		line(-.241,-2.063,.0,-2.327,.064,next,.342)
		line(.0,-2.327,.241,-2.063,.064,next,.342)
	bake(panel,"Cover")
	for j in n:
		disk(0.,0.,.377,BRASS if pearl else STEEL,-.146,.162,METAL,32)
		disk(0.,0.,.304,"816844" if pearl else "626860",.009,.053,METAL,28)
		slab(0.,0.,.119,.588,VOID,.059,.034,.053,SOFT)
		slab(0.,-.253,.117,.096,AQUA,.093,.021,.022,LAMP)
		clips.append(bake(panel,"Keeper"+str(j),spots[j]))

func pose(amount:float,mask:int,travel:float,detached:int,release:float):
	open_amt=amount
	if rack:rack.deploy(amount,ROOF)
	else:panel.position=Vector3(.0,ROOF+sin(amount*PI)*1.115,-JUMP*amount)
	for i in clips.size():
		var unlatched:bool=bool(mask&(1<<i))
		clips[i].rotation.y=PI*.5 if unlatched else .0
		clips[i].position.y=spots[i].y+(.112 if unlatched else .0)
	for i in 3:
		var carried:=release if detached==i else (1. if s.tray==i else 0.)
		var card:=cards[i]
		var initial:=rear.to_global(anchor(i)+Vector3.UP*.786)
		var destination:=Stand.DOCK
		var value:=smoothstep(.153,.831,carried)
		var at:=initial.lerp(destination,value)
		if carried>.0 and carried<1.:
			var out:=smoothstep(.0,.178,carried)*(1.-smoothstep(.761,1.,carried))
			at.y=lerpf(at.y,Stand.AXIS+4.15,out)
		card.root.global_position=at
		card.root.global_basis=(rear.global_basis*Basis(Vector3.BACK,PI)) if carried<=.0 else Basis.from_euler(Vector3(-.174*sin(carried*PI),.128*sin(carried*PI),PI*(1.-smoothstep(.254,.736,carried))))
		jumps[i].position.z=anchor(i).z+GRIP_Z+.161*minf(1.,carried*6.)
		sockets[i].visible=amount>.91 and bool(s.marked&(1<<i))

func keeper(i:int,fraction:float):
	clips[i].rotation.y=PI*.5*fraction
	clips[i].position.y=spots[i].y+.112*fraction

