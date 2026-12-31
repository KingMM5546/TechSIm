extends "res://locations/joinery.gd"
## Each installation adds an actual instrument to the optics table. The
## display mirrors the contract's own label and verification bits. No fault
## is disclosed here and no measurement or repair state is ever modified.
const Contracts=preload("res://specialists/catalog.gd")
const CHAPTER:=[null,
	preload("res://assets/chapters/cards/freight.webp"),
	preload("res://assets/chapters/cards/range.webp"),
	preload("res://assets/chapters/cards/orbit.webp"),
	preload("res://assets/chapters/cards/arrival.webp")]
const TOOLS:=["SPECIALIST ORDERS","SPECTRAL READER","THERMAL CAMERA","DARK-FIELD MICROSCOPE","INTERFERENCE SCOPE"]
const CERAMIC:="e8e4ce"
const CHROME:="a4aeab"
const COLD:="31494a"
const CARBON:="252c2b"
const LENS:="376271"
const VIOLET:="c8b5fb"
const HIGH:="8cedd7"
const SKY:="8ecfea"
var cabinet:Node3D
var works:=false
var equipment:=[]
var optic_level:=0
var _cards:MeshInstance3D
var _status:Label3D
var _order:Label3D
var _sweep:MeshInstance3D
var _readback:Array[MeshInstance3D]=[]
var _illuminator:OmniLight3D
var _index:=-1
var _tick:=.0

func build(room):
	var p:Plan=room.plan
	works=p.works
	cabinet=group(room,"Specialist bench",Vector3(p.specialist.x,0.,p.specialist.y),.0 if works else -PI*.5)
	install(cabinet,"Specialist console "+str(p.index),_desk.bind(works))
	if works:
		install(room,"Deep storage",_gear_store,Vector3(13.068,0.,-6.943))
		install(room,"Refrigerated archive",_archive_unit,Vector3(16.375,0.,-5.285),-PI*.5)
		install(room,"Imaging cabinets",_benches)
	var at:=Vector3(.564,1.831,-.264)
	_cards=print_sheet(cabinet,CHAPTER[1],at,Vector2(.934,.525),true)
	_cards.name="Active department"
	_order=tag(cabinet,Vector3(.564,1.497,-.231),"SPECIALIST ORDERS",.049,HIGH)
	_status=tag(cabinet,Vector3(.564,1.392,-.231),"READY",.038,MILK)
	_sweep=install(cabinet,"Comparator cursor",_cursor,Vector3(.281,1.137,.127))
	for i in 3:
		_readback.append(install(cabinet,"Verified channel",_channel,Vector3(.324+.112*i,1.017,.145)))
	_illuminator=practical(cabinet,Vector3(-.441,1.448,.064),.837,.409,"79fadb",1.522)
	_illuminator.visible=false
	practical(cabinet,Vector3(.244,2.354,.112),2.28,.805,"dbf5fa",1.416)
	practical(cabinet,Vector3(-.363,1.454,.963),1.293,.493,"ffdd9b",1.074)

func sync(career:Dictionary):
	var installed:=clampi(int(career.get("optics",0)),0,4 if works else 2)
	if optic_level!=installed:
		optic_level=installed
		# Instruments are heavy enough to build only once purchased.
		var builds:=[_spectral,_thermal,_microscope,_interference]
		while equipment.size()<installed:
			var i:=equipment.size()
			equipment.append(install(cabinet,TOOLS[i+1],builds[i],Vector3(.0,.934,.0)))
		for i in equipment.size():equipment[i].visible=i<installed
		_illuminator.visible=installed>=3
	var active:Dictionary=career.get("active",{})
	var ticket:Dictionary=active.get("ticket",{})
	var state:Dictionary=active.get("state",{})
	var tier:=int(ticket.get("tier",0))
	var shown:=tier if tier>0 and tier<=installed else installed
	if shown!=_index:
		_index=shown
		_cards.visible=shown>0
		if shown>0:_cards.mesh.material.albedo_texture=CHAPTER[shown]
	var proof:int=int(state.get("proof",0))
	if not ticket:
		_order.text=TOOLS[installed]
		_status.text="READY  /  NO ACTIVE CASE" if installed else "INSTALL OPTICS"
	elif tier>installed:
		_order.text="AT TRAMWORKS"
		_status.text="VISIT THE LAB"
	else:
		_order.text=Contracts.label(str(ticket.get("id",""))).to_upper()
		if proof==Contracts.ALL:_status.text="VERIFIED"
		elif state.has("v"):_status.text=Contracts.progress(state).to_upper()
		else:_status.text="IN SERVICE"
	for i in 3:_readback[i].visible=_cards.visible and tier<=installed and (proof&(1<<i))!=0
	_sweep.visible=installed>0

func advance(dt:float):
	if not _sweep.visible:return
	_tick=fmod(_tick+dt*.243,1.)
	_sweep.position.x=.261+.344*_tick

func _desk(depot:bool):
	var w:=3.348 if depot else 2.451
	var d:=1.09 if depot else .935
	base(w,d,.934,4 if depot else 3,3,COLD)
	box(.0,.943,.0,w-.18,.018,d-.138,"234d49",BLACK,.006)
	box(.0,1.656,-d*.5+.068,w-.04,1.465,.077,DEEP,METAL,.015)
	box(.0,1.686,-d*.5+.099,w-.137,1.339,.064,"95a59b" if depot else "b78655",PAINT if depot else OAK,.018)
	box(.0,2.39,-.188,w-.083,.118,.514,COLD,METAL,.011)
	box(.0,2.302,.031,w-.198,.057,.092,"defce4",LIGHT,.006)
	signboard(.0,2.489,.098,1.767,.247,"SPECIALIST",BOTTLE,MILK,.53)
	box(.564,1.741,-.349,1.089,.873,.139,CARBON,METAL,.024)
	box(.564,1.742,-.273,1.041,.826,.014,"0c201c",POLISH,.005)
	box(.564,1.465,-.252,1.016,.204,.031,DEEP,PAINT,.009)
	box(.564,1.443,-.233,.799,.003,.002,"398f7c",INK)
	stamp(.564,1.853,-.265,"S P E C T R A",.097,"e0c78c")
	for v in SIDES:
		box(.564+v*.515,1.741,-.265,.017,.701,.013,CHROME,METAL,.003)
		rivet(.564+.484*v,1.674,-.265,.007)
	# A three-channel readout has one independently lit witness per test.
	box(.428,1.103,-.013,.544,.302,.266,CERAMIC,PAINT,.013)
	box(.428,1.101,.119,.511,.269,.019,CARBON,METAL,.006)
	box(.428,1.145,.127,.403,.125,.013,"1c3b32",POLISH,.005)
	for i in 14:
		box(.263+i*.025,1.14,.136,.001,.102,.001,"537068",INK)
	for i in 4:box(.437,1.104+i*.027,.135,.373,.001,.001,"526a60",INK)
	for i in 31:
		var v:float=.021*sin(.32*i)*sin(.131*i)
		box(.261+.01147*i,1.134+v,.137,.012,.005,.002,HIGH,LIGHT)
	for i in 3:
		pilot(.324+i*.112,1.017,.125,.021,"385c56")
		stamp(.324+i*.112,.976,.144,str(i+1),.018,BONE)
	knob(.628,1.017,.126,.044,.318,CHROME)
	# Registration key and specimen clamps stay on the slab at every tier.
	box(-.396,.961,.039,.686,.024,.636,COLD,METAL,.008)
	box(-.396,.976,.069,.574,.013,.429,"202f2f",BLACK,.006)
	for u in SIDES:
		box(-.397+u*.267,.99,.067,.046,.036,.421,CHROME,METAL,.006)
		box(-.397+u*.269,1.011,.058,.019,.011,.348,CARBON,BLACK,.003)
		for v in SIDES:
			post(-.397+u*.267,1.023,v*.144+.063,.022,.031,GOLD,BRASS,10)
	for i in 27:box(-.611+i*.0165,.985,.243,.002,.0015,.022 if i%5 else .031,CERAMIC,INK)
	# Switches and a grounded monitor rail. The screens show actual data.
	for side in SIDES:
		box(side*(.5*w-.091),1.619,-.304,.069,1.37,.148,IRON,METAL,.007)
		for j in 3:box(side*(.5*w-.091),1.93+j*.088,-.226,.032,.018,.008,HIGH if j==0 else IRON,LIGHT)
	if not depot:
		for i in 5:
			var x:= -.951+.199*i
			box(x,1.932,-.336,.181,.22,.093,PAD,PAINT,.006)
			post(x,1.991,-.294,.018,.144,GOLD,BRASS,8)
			post(x,1.717,-.274,.028,.278,CHROME if i%2 else COLD,METAL,10)
	else:
		for i in 2:
			crate(1.347,.952+i*.214,.012,.394,.193,.453,ORANGE if i else COLD,true)
		for i in 8:box(-1.267+i*.061,2.062,-.366,.032,.367,.042,CHROME,METAL,.004)
	for i in 6:
		box(.198+.074*i,.971,.298,.062,.031,.088,CERAMIC if i!=5 else ORANGE,PAINT,.004)
		box(.198+.074*i,.988,.287,.018,.001,.012,CARBON,INK)

func _cursor():
	box(0.,0.,.014,.003,.107,.002,"ffcf7c",LIGHT)

func _channel():
	push(.0,.0,.0,.0,PI*.5)
	post(0.,.0,.0,.016,.008,HIGH,LIGHT,12)
	pop()

func _spectral():
	box(.914,.177,.067,.364,.318,.432,CERAMIC,PAINT,.013)
	box(.914,.177,.279,.339,.284,.023,COLD,PAINT,.009)
	box(.914,.225,.296,.297,.139,.019,CARBON,POLISH,.008)
	for i in 21:
		var h:float=.038+.057*(.5+.5*sin(i*.477))
		box(.785+i*.013,.177+.5*h,.309,.008,h,.003,["fd6543","ffd163",HIGH][i/7],LIGHT)
	for i in 3:
		var x:=.812+i*.103
		knob(x,.099,.289,.031,.75*i,CHROME)
		pilot(x,.144,.289,.011,["fd6543","ffd163",HIGH][i])
	box(.915,.345,.038,.332,.061,.318,COLD,METAL,.009)
	for i in 9:box(.794+i*.031,.377,.031,.012,.008,.219,CARBON,BLACK)
	hose([Vector3(.871,.061,.131),Vector3(.724,.071,.351),Vector3(.56,.035,.361),
		Vector3(.443,.038,.398),Vector3(.098,.046,.362),Vector3(-.122,.045,.303)],.008,"9d6950",BLACK,5,9)
	stamp(.916,.042,.296,"S P E C T R A",.017,CERAMIC)

func _thermal():
	# Pivoted IR camera on an independent articulated mount.
	post(-.922,.022,-.007,.113,.061,CHROME,METAL,26)
	post(-.922,.08,-.007,.076,.068,CARBON,METAL,18)
	post(-.922,.139,-.007,.034,.377,CHROME,METAL,20)
	for h in [.201,.359,.472]:post(-.922,h,-.007,.044,.033,COLD,METAL,16)
	pipe(Vector3(-.922,.47,.0),Vector3(-.844,.616,.133),.031,COLD,METAL)
	push(-.867,.642,.132,-.491,.247)
	box(.0,.0,.0,.221,.174,.236,ORANGE,PAINT,.015)
	box(.0,.0,.108,.207,.161,.052,CARBON,METAL,.014)
	for j in 6:
		for i in 9:
			var temp:float=sin(i*.443+j*.273)*cos(j*.363)
			var tint:String=["385780","537a88","bd7544","ef8744","f2d47b"][clampi(int(temp*3.+2.),0,4)]
			box((i-4)*.017,(j-2.5)*.02,.138,.0168,.0195,.004,tint,LIGHT)
	push(.0,.0,-.114,.0,-PI*.5)
	post(.0,.0,.0,.061,.072,CARBON,METAL,18)
	ring(.0,.062,.0,.067,.014,.024,CHROME,METAL,24)
	post(.0,.079,.0,.048,.014,LENS,POLISH,24)
	pop()
	pop()
	hose([Vector3(-.96,.041,-.037),Vector3(-1.098,.071,-.135),Vector3(-1.081,.548,-.093),
		Vector3(-.974,.661,.037)],.012,COAL,BLACK,5)

func _microscope():
	# Heavy stand, cross slide, focus carriage and trinocular objective.
	post(-.427,.047,-.216,.139,.074,CHROME,METAL,28)
	post(-.427,.114,-.216,.083,.888,CARBON,METAL,24)
	post(-.427,.171,-.216,.068,.874,CHROME,METAL,24)
	for j in 22:
		box(-.428,.219+.027*j,-.13,.057,.006,.009,CHROME,METAL)
	for i in 4:post(-.427,.211+i*.207,-.216,.094,.043,COLD,METAL,24)
	box(-.41,.623,-.064,.27,.262,.386,CERAMIC,PAINT,.037)
	for u in SIDES:
		push(-.409,.617,-.083,.0,.0,-PI*.5*u)
		post(.0,.126,.0,.105,.053,CARBON,METAL,24)
		post(.0,.178,.0,.092,.026,CHROME,METAL,28)
		post(.0,.203,.0,.062,.033,IRON,BLACK,24)
		post(.0,.232,.0,.027,.011,BRONZE,BRASS,18)
		for j in 20:
			var a:=TAU*j/20.
			box(.091*cos(a),.176,.091*sin(a),.008,.066,.008,"716f61",METAL)
		pop()
	lathe(-.397,.0,.12,[Vector2(.111,.483),Vector2(.159,.514),Vector2(.182,.607),Vector2(.16,.761),
		Vector2(.142,.788)],CERAMIC,PAINT,32)
	for h in [.515,.707]:ring(-.397,h,.12,.173,.012,.037,CHROME,METAL,28)
	post(-.397,.462,.12,.14,.064,IRON,METAL,28)
	post(-.397,.448,.12,.122,.021,BRONZE,BRASS,28)
	# Four objective barrels on a real rotating turret pitch circle.
	for i in 4:
		var a:=PI*.5*i
		var long:=.168 if i==0 else .112
		var x:= -.397+.072*sin(a)
		var z:=.12-.072*cos(a)
		post(x,.448-long,z,.034,long,CHROME,METAL,16,.039)
		post(x,.465-long,z,.036,.019,[HIGH,"bd4b32","9362bf",GOLD][i],PAINT,16)
		post(x,.43-long,z,.028,.018,CARBON,METAL,16)
	ring(-.397,.235,.101,.158,.021,.039,COLD,METAL,32)
	ring(-.397,.223,.101,.155,.019,.017,HIGH,LIGHT,32)
	box(-.397,.091,.092,.414,.047,.349,CARBON,METAL,.011)
	post(-.397,.105,.092,.162,.031,IRON,METAL,32)
	ring(-.397,.134,.092,.151,.018,.009,CHROME,METAL,32)
	post(-.397,.132,.092,.128,.012,LENS,POLISH,32)
	for side in SIDES:
		pipe(Vector3(-.397+side*.194,.066,.043),Vector3(-.397+side*.154,.262,.061),.011,CHROME,METAL,12)
		push(-.397+side*.071,.704,.174,.0,.756,-side*.049)
		post(.0,.0,.0,.075,.187,CERAMIC,PAINT,24,.067)
		post(.0,.14,.0,.061,.143,CARBON,METAL,20)
		for t in [.191,.222]:post(.0,t,.0,.064,.012,CHROME,METAL,24)
		lathe(0.,.0,.0,[Vector2(.057,.265),Vector2(.071,.291),Vector2(.073,.328),Vector2(.059,.344)],PAD,BLACK,24)
		ring(.0,.333,.0,.056,.008,.014,CHROME,METAL,24)
		post(.0,.346,.0,.044,.007,LENS,POLISH,24)
		post(.0,.349,.0,.029,.006,"1c3345",POLISH,24)
		post(-.016,.356,-.014,.009,.002,SKY,LIGHT,12)
		pop()
	hose([Vector3(-.328,.759,.131),Vector3(-.199,.844,-.018),Vector3(-.174,.674,-.262),
		Vector3(-.171,.199,-.324),Vector3(-.016,.028,-.173)],.013,IRON,BLACK,6,9)

func _interference():
	# A folded optical path and two independently clamped mirrors. A lit
	# reference ring remains visible around the stationary sample nest.
	for i in 2:
		var x:float= -.397+(1.341 if i else -1.)*.17
		post(x,.046,.007,.053,.036,CHROME,METAL,16)
		post(x,.078,.007,.018,.259,CHROME,METAL,14)
		push(x,.334,.004,-.663 if i==0 else .637)
		box(.0,.0,.0,.119,.154,.031,CHROME,METAL,.006)
		box(.0,.0,.019,.09,.121,.01,LENS,POLISH,.005)
		box(.0,.0,.026,.017,.103,.004,VIOLET,LIGHT)
		post(.0,.073,.0,.016,.034,BRONZE,BRASS,12)
		pop()
	ring(-.397,.143,.091,.124,.013,.008,VIOLET,LIGHT,36)
	ring(-.397,.142,.091,.091,.006,.012,HIGH,LIGHT,36)
	post(-.397,.139,.091,.041,.012,CARBON,POLISH,32)
	push(-1.344,.028,.031)
	box(0.,.254,0.,.361,.508,.424,COLD,METAL,.018)
	box(0.,.284,.216,.326,.401,.041,CARBON,PAINT,.007)
	dial(.0,.362,.24,.098,.311,CHROME)
	for v in SIDES:knob(.091*v,.174,.237,.042,.411*v,CHROME)
	box(0.,.511,.0,.312,.027,.373,CHROME,METAL,.009)
	for h in [.541,.611,.684]:ring(0.,h,.0,.129,.026,.037,CHROME,METAL,32)
	post(.0,.519,.0,.093,.241,LENS,POLISH,28)
	for h in [.581,.649,.73]:ring(.0,h,.0,.11,.012,.016,VIOLET,LIGHT,32)
	pop()

func _gear_store():
	for i in 3:
		push((i-1)*1.937,.0,.0)
		rack(1.909,.789,5,i,.534)
		pop()

func _archive_unit():
	base(2.429,.758,.911,3,3,COLD)
	for i in 3:
		var x:float=(i-1)*.783
		box(x,1.773,0.,.767,1.741,.701,COLD,METAL,.013)
		box(x,1.774,.335,.672,1.595,.062,CERAMIC,PAINT,.018)
		box(x,1.79,.369,.571,1.444,.009,"213931",POLISH)
		for j in 5:
			box(x,1.228+j*.279,.377,.582,.012,.013,CHROME,METAL)
			box(x-.11,1.261+j*.279,.379,.243,.007,.012,HIGH,LIGHT)
		label_strip(x,2.521,.381,.436,"C %02d"%(i+1),COLD)

func _benches():
	# A line-side stockroom leaves the central aisles fully open.
	for i in 5:
		push(16.346,0.,-1.441+i*1.766,-PI*.5)
		rack(1.723,.779,5,i+1,.522)
		pop()
	for i in 7:
		push(3.759+i*1.969,.0,6.989,PI)
		rack(1.927,.733,5,i+3,.496)
		pop()
