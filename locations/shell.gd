extends "res://locations/stock.gd"
## Timber, running bond, cast iron and sheet glass. X is across a joiner's
## elevation, +Z is the finished face. All civil dimensions are in metres.
const Plan=preload("res://locations/plan.gd")
const CLAY:="c5a59a"
const MORTAR:="cfa98e"
const CINDERS:="3c403c"
const CANVAS:="43574c"
const GLAZE:="9eafab"
const RIM:="876442"
const SUN:="ffe3a8"
const CORNICE:="6e604c"
const MINT:="72ead4"
const PLUMB:="3e4d47"
const STAVE:="e6c69a"
const IVORY:="f4dfb8"
const FIR:="c49e79"
const STAIR_N:=18
var plan:Plan

func build(room):
	plan=room.plan
	var label:String=Plan.NAMES[plan.index]
	install(room,label+" floors",_floor)
	install(room,label+" walls",_walls,Vector3.ZERO,0.,true)
	install(room,label+" trusses",_roof,Vector3.ZERO,0.,true)
	install(room,label+" windows",_frontage,Vector3(-5.49,0.,0.),PI*.5,true)
	install(room,label+" sidewalk",_apron,Vector3(-5.49,0.,0.),PI*.5)
	for upper in [false,true]:
		for side in SIDES:
			var at:=Vector3(-5.362 if upper else -5.301,.276,-side*.926)
			room.sashes.append(install(room,"Glazed service leaf",_leaf.bind(false),at,PI*.5))
		var hatch:=Vector3(-5.518 if upper else -5.466,.064,-2.389)
		room.hatches.append(install(room,"Courier hatch",_leaf.bind(true),hatch,PI*.5))
	if plan.works:
		install(room,"Tram loft",_loft,Vector3.ZERO,0.,true)
		install(room,"Inspection suite",_lab,Vector3.ZERO,0.,true)
	else:
		install(room,"Canvas",_awning,Vector3(-5.49,0.,0.),PI*.5,true)
		install(room,"Corner light",_return_glazing,Vector3(-4.523,0.,4.109),PI,true)

func _floor():
	var bounds:=plan.bounds
	var mid:=bounds.get_center()
	var w:=bounds.size.x
	var d:=bounds.size.y
	if not plan.works:
		box(mid.x,-.089,0.,w,.178,d,"e1c193",BOARDS)
		for i in 17:
			var x:float=bounds.position.x+i*.573
			box(x,.0006,0.,.002,.0008,d,"644a36",INK)
		for side in SIDES:
			box(mid.x,.001,side*(d*.5-.124),w-.218,.001,.033,GOLD,BRASS)
			box(mid.x+side*(w*.5-.124),.001,0.,.033,.001,d-.218,GOLD,BRASS)
		return
	box(mid.x,-.088,0.,w,.176,d,"c6c3b9",FLOOR)
	# Brass expansion keys and concrete pours re-use the depot grid.
	for i in range(1,11):
		var x:float=bounds.position.x+i*w/11.
		box(x,.0004,0.,.008,.0008,d,"524e44",INK)
		box(x+.006,.0004,0.,.002,.0008,d,"af9880",METAL)
	for i in range(1,8):
		var z:float=bounds.position.y+i*d/8.
		box(mid.x,.0005,z,w,.0008,.008,"5f5549",INK)
	# Old tram rails remain inlaid flush with the aggregate at reception.
	for z in [-.824,.824]:
		box(-.584,.00117,z,8.956,.001,.088,"46352a",INK)
		box(-.584,.00175,z-.011,8.952,.001,.048,"918573",METAL)
		box(-.584,.00189,z-.028,8.951,.001,.008,"ccb080",BRASS)
		for i in 19:box(-4.843+i*.473,.0015,z+.028,.036,.001,.007,"897664",METAL)
	for j in Plan.ROWS.size():
		var z:float=Plan.ROWS[j]
		for v in SIDES:
			box(Plan.LINE_X,.0014,z+.911*v,10.456,.001,.049,"dea948",INK)
			box(Plan.LINE_X+.5*10.409*v,.0014,z,.049,.001,1.774,"dea948",INK)
		for side in SIDES:
			for i in 8:
				push(Plan.LINE_X+side*(5.089-i*.241*i*.077),.0025,z+.801,0.)
				box(0.,0.,0.,.082,.001,.136,"b48641",INK)
				pop()
	box(10.539,.00146,-3.379,12.46,.001,.053,"cfa353",INK)
	for x in [4.516,11.014,15.774]:
		_stamp_line(x,-2.797,PI)
		_stamp_line(x,5.922,.0)

func _stamp_line(x:float,z:float,yaw:float):
	push(x,.002,z,yaw)
	for side in SIDES:
		push(side*.087,0.,-.034,side*.637)
		box(0.,0.,0.,.048,.001,.296,"b99453",INK)
		pop()
	pop()

func _walls():
	var a:=plan.bounds
	var w:=a.size.x
	var high:=6.816 if plan.works else 3.582
	var x:=a.get_center().x
	var side_z:=a.end.y
	for side in SIDES:
		var length:=w
		var cx:=x
		if not plan.works and side>0.:
			length-=1.878
			cx+=.939
		var z:=side*side_z
		if plan.works:
			box(cx,high*.5,z+.133*side,length,high,.266,CLAY,BRICK)
			box(cx,.45,z-.029*side,length,.9,.073,"74634f",STONE)
			for i in 6:
				var sx:float=-5.399+4.409*i
				var apron:=3.246 if side<0. and i in [1,2,3,4] else 0.
				box(sx,(high+apron)*.5,z-.096*side,.307,high-apron,.246,MORTAR,BRICK)
				box(sx,3.17+apron*.5,z-.202*side,.188,6.34-apron,.111,IRON,METAL,.009)
				if not apron:box(sx,.272,z-.173*side,.45,.544,.336,"827360",STONE,.009)
			box(cx,3.214,z-.189*side,length,.21,.178,CINDERS,METAL,.006)
			pipe(Vector3(cx-length*.496,2.927,z-.22*side),Vector3(cx+length*.496,2.927,z-.22*side),.031,BRONZE,BRASS,12)
		else:
			box(cx,high*.5,z+.092*side,length,high,.184,"e5cea9",WALL)
			_panels(cx,z,length,-side)
			for i in 4:
				var sx:float=-3.382+2.354*i
				var bottom:=2.542 if side<0 else 0.
				box(sx,(high+bottom)*.5,z-.071*side,.12,high-bottom,.167,"ddba8d",OAK,.005)
			box(cx,3.069,z-.081*side,length,.124,.154,DEEP,PAINT,.009)
			box(cx,3.124,z-.085*side,length,.021,.168,BRONZE,BRASS,.003)
		box(cx,.073,z-.108*side,length,.146,.105,IRON,METAL,.006)
	push(a.end.x,0.,0.,-PI*.5)
	if plan.works:
		box(0.,high*.5,-.13,a.size.y,high,.26,"c6987b",BRICK)
		for i in 5:
			var sx:float=(i-2)*2.812
			_sidelight(sx,4.293,.013,2.451,2.917,true)
	else:
		box(0.,high*.5,-.091,a.size.y,high,.182,"efd5ad",WALL)
		_panels(0.,0.,a.size.y,1.)
		box(0.,3.039,.056,a.size.y,.145,.127,BOTTLE,PAINT,.007)
	box(0.,.088,.074,a.size.y,.175,.159,IRON,PAINT,.006)
	pop()

func _panels(x:float,z:float,w:float,side:float):
	box(x,.482,z+.025*side,w,.964,.057,BOTTLE,PAINT)
	var count:=ceili(w/.386)
	for i in count:
		box(x+w*((i+.5)/count-.5),.507,z+.049*side,w/count-.014,.791,.043,JADE,PAINT,.006)
	box(x,.948,z+.059*side,w,.085,.125,DEEP,PAINT,.008)
	box(x,.998,z+.053*side,w,.027,.124,BRONZE,BRASS,.005)

func _roof():
	var b:=plan.bounds
	var x:=b.get_center().x
	var d:=b.end.y
	if not plan.works:
		box(x,3.691,0.,b.size.x,.205,d*2.,"c6ac90",BOARDS)
		for i in 14:
			var z:float=(i-6.5)*.601
			box(x,3.531,z,b.size.x,.124,.067,"b28c60",OAK,.004)
		for i in 4:
			var where:float=-3.381+i*2.353
			box(where,3.369,0.,.199,.276,d*2.,"e6bb8c",OAK,.009)
			for side in SIDES:
				box(where,3.364,side*(d-.33),.229,.29,.1,IRON,METAL)
				beam(Vector3(where,2.837,side*(d-.031)),Vector3(where,3.282,side*(d-.544)),.097,.13,"e1af72",OAK,.006)
		return
	# Ridge, rooflights and paired triangulated ties in the former car shed.
	for side in SIDES:
		for strip in 2:
			var near_z:=.0 if strip==0 else 3.77
			var far_z:=2.09 if strip==0 else d+.087
			var z:=(near_z+far_z)*.5*side
			push(x,7.737-.207*absf(z),z,0.,side*.2042)
			box(0.,0.,0.,b.size.x+.33,.146,(far_z-near_z)*1.0211,"938974",BOARDS)
			pop()
		push(x,7.132,2.933*side,0.,side*.2042)
		for i in 29:box(-11.097+.793*i,-.101,0.,.043,.132,1.846,IRON,METAL)
		for u in SIDES:box(0.,-.07,u*.835,b.size.x,.184,.154,DEEP,METAL,.009)
		pop()
		for z in [1.225,4.995,6.825]:
			box(x,7.516-.207*z,side*z,b.size.x,.228,.143,"d1a071",OAK,.009)
	for i in 6:
		var sx:float=-5.397+4.407*i
		box(sx,5.777,0.,.211,.246,d*2.,"cba172",OAK,.008)
		box(sx,6.539,0.,.191,1.586,.174,"b17848",OAK,.005)
		for side in SIDES:
			beam(Vector3(sx,7.519,0.),Vector3(sx,6.003,d*side),.222,.286,"ddb487",OAK,.006)
			beam(Vector3(sx,5.821,side*4.983),Vector3(sx,7.18,side*.817),.114,.147,"e4ad76",OAK,.005)
			beam(Vector3(sx,5.287 if side>0. else 4.58,(d-.079)*side),Vector3(sx,5.754,5.818*side),.149,.21,IRON,METAL,.006)
			box(sx,5.786,4.826*side,.24,.28,.268,IRON,METAL,.003)
			box(sx,6.053,6.831*side,.264,.647,.358,DEEP,METAL,.004)
		box(sx,5.781,0.,.262,.259,.377,IRON,METAL,.008)
	box(x,7.497,0.,b.size.x,.264,.217,DEEP,METAL)
	for side in SIDES:
		var wall:float=b.end.x if side>0. else b.position.x
		for z in range(-7,8):
			var height:=1.019-.196*absf(z)
			if height>.01:box(wall,6.789+height*.5,z,.092,height,1.,CLAY,BRICK)

func _frontage():
	var half:=plan.bounds.end.y
	var high:=6.84 if plan.works else 3.578
	var tint:=IRON if plan.works else JADE
	var trim:=CINDERS if plan.works else BRONZE
	var opening:=2.427
	# The two lanes share one uninterrupted opening. A separate delivery
	# hatch leaves room for Rosa or Kit without crossing a claimant.
	for side in SIDES:
		box(side*1.884,1.353,.0,.074,2.706,.163,tint,PAINT,.006)
		box(side*1.882,1.353,.083,.017,2.691,.012,trim,METAL)
		box(side*2.384,.428,.0,.962,.856,.124,DEEP,PAINT)
		box(side*2.384,.47,.078,.842,.563,.048,tint,PAINT,.009)
		box(side*2.384,.86,.0,1.023,.068,.227,"e5bf94",OAK,.008)
		# Visible pane on the bike side. The other sash opens for parcels.
		if side<0.:_pane(side*2.376,1.652,.0,.953,1.523,false)
		box(side*2.934,1.418,.011,.151,2.836,.192,tint,PAINT,.009)
		box(side*2.933,1.418,.114,.159,2.819,.024,trim,METAL,.006)
		box(side*2.934,1.418,.122,.143,2.826,.016,tint,PAINT)
		box(side*3.206,1.648,-.028,.447,3.296,.222,"ac8162" if plan.works else BOTTLE,BRICK if plan.works else PAINT)
		for h in [.109,.857,2.579]:
			box(side*3.205,h,.064,.49,.098,.165,trim,METAL,.005)
	# Retail glazing rides in two separate channels cut into the desk.
	# The cassette at the till remains clear of the incoming mat.
	for x in [-1.857,.0,1.857]:
		box(x,1.718,.129,.043,1.408,.208,tint,PAINT,.005)
		box(x,1.721,.234,.027,1.384,.011,trim,METAL,.003)
	box(0.,opening,.0,5.923,.089,.155,tint,PAINT,.004)
	box(0.,opening,.135,3.782,.104,.226,tint,PAINT,.007)
	box(0.,opening+.004,.247,3.779,.028,.009,trim,METAL)
	box(0.,2.518,.05,5.923,.037,.11,trim,BRASS)
	for i in 6:
		var u:float=(i-2.5)*.979
		_sidelight(u,2.821,.0,.979,.544,false)
	box(0.,3.121,-.01,6.912,.153,.257,tint,METAL,.009)
	box(0.,3.051,.105,6.758,.042,.041,trim,BRASS,.005)
	if not plan.works:
		box(0.,3.361,.0,2.*half,.461,.226,DEEP,PAINT)
		for side in SIDES:
			box(side*3.801,1.698,-.017,.764,3.396,.224,JADE,PAINT)
			for h in [.132,.913,2.518,3.132]:
				box(side*3.803,h,.043,.853,.133,.174,DEEP,PAINT,.008)
			box(side*4.084,1.746,-.013,.228,3.492,.26,BOTTLE,PAINT,.009)
		return
	for i in 5:_sidelight((i-2)*1.223,4.565,-.058,1.224,2.729,i!=2)
	for side in SIDES:
		box(side*3.391,high*.5,-.063,.547,high,.367,CLAY,BRICK)
		box(side*3.428,high*.5,.147,.119,high,.107,IRON,METAL,.005)
		box(side*3.438,.357,.0,.799,.714,.485,"837a69",STONE,.013)
		box(side*5.539,.598,-.078,3.792,1.196,.216,CLAY,BRICK)
		for i in 3:
			var a:float=side*(4.288+1.198*i)
			_sidelight(a,2.679,-.029,1.206,2.968,i!=0)
			_sidelight(a,5.023,-.029,1.206,1.789,true)
	box(0.,6.316,-.043,2.*half,.786,.281,CLAY,BRICK)
	box(0.,5.955,.066,2.*half,.123,.212,IRON,METAL,.006)

func _pane(x:float,y:float,z:float,w:float,h:float,rib:bool):
	var p:=Vector3(x,y,z)
	var a:=RIGHT*(w*.5)
	var b:=UP*(h*.5)
	face(p-a-b,p-a+b,p+a+b,p+a-b,BACK,GLAZE,REED if rib else CLEAR)

func _sidelight(x:float,y:float,z:float,w:float,h:float,rib:bool):
	var trim:=IRON if plan.works else JADE
	_pane(x,y,z,w-.047,h-.05,rib)
	for side in SIDES:
		box(x+side*(w*.5-.016),y,z,.033,h,.088,trim,METAL,.003)
		box(x,y+side*(h*.5-.021),z,w-.037,.043,.093,trim,METAL,.003)
		if not plan.works:
			box(x+side*(w*.5-.041),y,z+.022,.017,h-.074,.021,RIM,BRASS,.002)
			for v in SIDES:
				beam(Vector3(x+side*(w*.5-.132),y+v*(h*.5-.023),z),Vector3(x+side*(w*.5-.018),y+v*(h*.5-.129),z),.058,.068,trim,PAINT,.004)

func _return_glazing():
	box(0.,.459,.0,1.938,.918,.192,JADE,PAINT)
	box(0.,.936,.059,2.,.092,.24,BRONZE,BRASS,.009)
	box(0.,3.317,-.013,1.946,.55,.222,BOTTLE,PAINT)
	for x in [-.473,.473]:
		_sidelight(x,1.723,.012,.949,1.527,false)
		_sidelight(x,2.784,.012,.949,.591,false)

func _leaf(hatch:bool):
	var w:=.932 if hatch else 1.814
	var h:=.774 if hatch else .714
	_pane(0.,h*.5,.0,w-.05,h-.048,false)
	for side in SIDES:
		box((w*.5-.016)*side,h*.5,.0,.032,h,.032,BOTTLE,PAINT,.003)
		box(.0,h*.5+side*(h*.5-.018),.0,w,.036,.034,JADE,PAINT,.003)
		box(.0,h*.5+side*(h*.5-.011),.018,w-.027,.007,.004,BRONZE,BRASS)
		for v in SIDES:rivet((w*.5-.046)*v,h*.5+side*(h*.5-.016),.017,.005)

func _apron():
	var w:=plan.bounds.size.y
	box(0.,-.028,-.936,w+.252,.06,2.338,"bbad95",STONE)
	for i in 10:
		box((i-4.5)*w/10.,.002,-.944,.008,.001,2.244,"6e6358",INK)
	for side in SIDES:
		var x:float=7.369*side if plan.works else (4.39 if side>0. else -5.564)
		push(x,.087,-3.127)
		post(.0,.0,.0,.116,.088,IRON,METAL,16)
		post(.0,.064,.0,.077,.665,BOTTLE,METAL,16,.068)
		post(.0,.647,.0,.087,.033,BRONZE,BRASS,16)
		post(.0,.69,.0,.089,.097,IRON,METAL,16,.034)
		pop()

func _awning():
	push(0.,3.187,-.053,0.,-.309)
	for i in 33:
		var x:float=(i-16)*.244
		var color:=DEEP if i%2==0 else CANVAS
		box(x,0.,-.761,.245,.035,1.512,color,CLOTH)
		push(x,.0,-1.519,0.,.309)
		box(0.,-.114,0.,.245,.228,.033,color,CLOTH,.004)
		box(0.,-.203,.017,.241,.009,.005,"ddbe85",CLOTH)
		pop()
	pipe(Vector3(-4.053,-.036,-1.486),Vector3(4.053,-.036,-1.486),.031,BRONZE,BRASS,14)
	pop()
	for x in [-3.741,-1.786,1.786,3.741]:
		beam(Vector3(x,3.118,-.039),Vector3(x,2.643,-1.543),.038,.041,IRON,METAL,.003)
		beam(Vector3(x,2.213,-.055),Vector3(x,2.683,-1.359),.024,.026,IRON,METAL,.003)

func _guard(a:Vector3,b:Vector3,steps:int):
	for h in [.098,.364,.723,1.047]:
		var rise:Vector3=UP*h
		pipe(a+rise,b+rise,.027 if h>1. else .013,GOLD if h>1. else BRONZE,BRASS,12)
	for i in steps+1:
		var p:=a.lerp(b,float(i)/steps)
		var end:=i==0 or i==steps
		var heavy:=end or i%4==0
		var r:=.031 if end else (.022 if heavy else .012)
		post(p.x,p.y-.029,p.z,r,1.096,BOTTLE,METAL,8)
		if heavy:
			post(p.x,p.y,p.z,r+.017,.085,BRONZE,BRASS,10)
			post(p.x,p.y+.936,p.z,r+.007,.074,GOLD,BRASS,10)

func _loft():
	var h:=Plan.DECK
	var start:=Plan.STEP_END
	var z:=Plan.DECK_START
	var rear:=plan.bounds.end
	var mid:=(rear.x+start)*.5
	var length:=rear.x-start
	var depth:=rear.y-z
	var rail:=Plan.STEP_Z-Plan.WIDTH*.5
	box(mid,h-.131,z+depth*.5,length,.168,depth,"b6916c",BOARDS)
	box(mid,h-.022,z+depth*.5,length,.044,depth,"ddba8e",BOARDS)
	box(mid,h-.146,z,length,.271,.166,DEEP,METAL,.005)
	box(mid,h-.063,z-.083,length,.089,.043,BRONZE,BRASS,.004)
	box(mid,h-.281,z-.016,length,.038,.207,GOLD,BRASS,.005)
	for i in range(21):
		var x:float=start+(i+.5)*length/21.
		box(x,h-.253,z+depth*.5,.123,.168,depth,"c19065",OAK,.005)
		for y in [h-.116,h-.203]:rivet(x,y,z-.094,.019)
	_guard(Vector3(start,h,z),Vector3(rear.x-.026,h,z),60)
	_guard(Vector3(start,h,z),Vector3(start,h,rail),5)
	_guard(Vector3(Plan.STEP_X,.0,rail),Vector3(start,h,rail),22)
	var rise:=h/STAIR_N
	var run:=Plan.STEP_RUN/STAIR_N
	for i in STAIR_N:
		var y:float=rise*i
		var x:float=Plan.STEP_X+i*run
		box(x+.5*run,y+rise-.024,Plan.STEP_Z,run+.016,.048,Plan.WIDTH,"ffdcab",OAK,.006)
		box(x+.018,y+.5*rise,Plan.STEP_Z,.042,rise,Plan.WIDTH,BOTTLE,PAINT,.004)
		box(x,y+rise-.017,Plan.STEP_Z,.039,.034,Plan.WIDTH,GOLD,BRASS,.004)
		for v in SIDES:box(x+.059,y+rise+.001,Plan.STEP_Z+v*.492,.046,.002,.151,"715135",METAL)
	for side in SIDES:
		var xz:float=Plan.STEP_Z+side*Plan.WIDTH*.5
		var a:=Vector3(Plan.STEP_X,-.088,xz)
		var b:=Vector3(start,h-.088,xz)
		beam(a,b,.228,.08,"8e6344",OAK,.005)
		pipe(a+UP*1.087,b+UP*1.087,.024,BRONZE,BRASS,12)
	# Pressed panels enclose the store beneath the stair.
	for i in 24:
		var plate_h:float=(i+1)/24.*h
		box(Plan.STEP_X+(i+.5)*Plan.STEP_RUN/24.,plate_h*.5,rail,.252,plate_h,.107,JADE,PAINT,.005)
	# Structural posts run down *between* the serviced robot pairs.
	for x in Plan.COLUMNS:
		post(x,.0,Plan.PILLARS,.118,2.97,BOTTLE,METAL,14)
		post(x,.0,Plan.PILLARS,.183,.236,IRON,METAL,14)
		post(x,.226,Plan.PILLARS,.197,.048,BRONZE,BRASS,14)
		post(x,2.622,Plan.PILLARS,.182,.133,BRONZE,BRASS,14)
		post(x,2.751,Plan.PILLARS,.186,.167,BOTTLE,METAL,14,.289)
	# A glazed back office fills the clerestory behind the rail.
	for i in 7:
		var x:=2.87+2.071*i
		box(x,4.739,7.214,2.029,2.691,.116,"665b45",OAK)
		box(x,4.758,7.127,1.92,2.564,.091,"d99850",PAINT)
		_sidelight(x,4.789,7.071,1.897,2.505,true)
	for row in 2:
		var w:=4.821 if row==0 else 3.912
		var x:=7.271 if row==0 else 13.967
		box(x,h+.182,6.998,w,.334,.637,DEEP,PAINT,.012)
		box(x,h+.616,6.998,w-.044,.842,.592,JADE,PAINT,.009)
		box(x,h+1.053,6.998,w,.063,.666,"ffd5a2",OAK,.009)
		for i in 5:
			var cx:=x+w*((i+.5)/5.-.5)
			box(cx,h+.586,6.691,w/5.-.043,.841,.044,BOTTLE,PAINT,.008)
			box(cx,h+.584,6.674,w/5.-.108,.761,.014,JADE,PAINT,.005)
			box(cx,h+.876,6.633,.229,.026,.076,BRONZE,BRASS,.004)

func _reeded_partition(w:float):
	var n:=ceili(w/1.18)
	for i in n:
		var x:=w*((i+.5)/n-.5)
		box(x,.29,0.,w/n-.017,.58,.072,BOTTLE,PAINT,.004)
		_sidelight(x,1.477,0.,w/n,1.789,false)
		_sidelight(x,2.751,0.,w/n,.769,true)
		box(x,.606,.049,w/n,.026,.027,BRONZE,BRASS,.002)
		box(x,1.334,.043,w/n,.06,.023,BOTTLE,METAL,.003)
	for u in SIDES:box(w*.5*u,1.593,0.,.083,3.186,.108,IRON,METAL,.005)

func _lab():
	for id in ["glass_a","glass_b","return_a","return_b"]:
		var area:Rect2=plan.records[id]
		var p:=area.get_center()
		push(p.x,0.,p.y,PI*.5 if area.size.y>area.size.x else 0.)
		_reeded_partition(maxf(area.size.x,area.size.y))
		pop()
	box(10.487,3.17,-3.702,12.558,.147,.17,IRON,METAL,.009)
	box(4.312,3.17,-5.512,.163,.147,3.634,IRON,METAL,.009)
	box(10.487,3.277,-5.512,12.56,.116,3.708,"e4dac0",WALL)
	for i in 9:
		var x:float=4.722+i*1.449
		box(x,3.177,-5.498,.134,.119,3.677,DEEP,METAL)
		box(x,3.117,-5.498,.072,.023,3.496,"f5edcf",LIGHT)
		box(x,3.323,-5.498,.224,.175,3.698,"a69678",METAL,.009)
	for u in SIDES:
		var x:=8.123+1.161*u
		box(x,1.492,-3.717,.134,2.984,.197,BOTTLE,METAL,.009)
		box(x,1.519,-3.616,.043,2.79,.016,MINT,LIGHT)
		box(x,.179,-3.716,.192,.356,.211,"888979",METAL,.007)
	box(8.123,2.876,-3.718,2.38,.478,.196,IRON,PAINT,.006)
	signboard(8.123,2.868,-3.592,2.214,.366,"SPECIALIST   LAB",DEEP,MILK,.43)
	push(4.271,2.829,-5.393,-PI*.5)
	signboard(0.,0.,0.,1.752,.31,"OPTICS",DEEP,MILK)
	pop()
	box(10.48,.0018,-5.51,12.464,.0027,3.586,"b9bcb6",STONE)
	for i in 18:
		box(4.623+i*.682,.0035,-5.497,.005,.0012,3.573,"626e67",INK)
