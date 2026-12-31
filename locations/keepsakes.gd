extends "res://locations/joinery.gd"
## The biscuit jar belongs to Rosa's opening visit. The lab keeps a
## photograph of that first shop hung between the real doors and the bench.
const PICTURE=preload("res://assets/chapters/cards/corner.webp")
const WASH:="799d89"
const GLINT:="e6f7e8"
const CRUST:=["bf843f","d29a52","c18b55","e6b974"]
const COBALT:="1b4644"
const RED:="b7592d"

const SEAT:=Vector3(.0,.241,.0)
const TOP:=Vector3(.0,.211,.007)
var lid:MeshInstance3D
var biscuit:MeshInstance3D
var day:=-1
var packed:=false
var lifting:=false
var age:=0.

func build(room):
	if room.plan.works:
		var frame3:=group(room,"Pine and Third",Vector3(5.378,1.713,-7.251))
		install(frame3,"First address",_postcard)
		print_sheet(frame3,PICTURE,Vector3(.0,.033,.042),Vector2(1.048,.5895),true)
		practical(frame3,Vector3(0.,.527,.311),1.607,.592,"ffdfa1",1.19)
	else:
		var jar:=group(room,"Jar of dog biscuits",Vector3(-4.674,1.051,-1.722),PI*.5)
		install(jar,"Rosa's biscuits",_jar)
		lid=install(jar,"Jar lid",_lid,SEAT)
		biscuit=install(jar,"One for Bean",_bone.bind(CRUST[2]),TOP,.223)
		room.contacts.contact(-4.674,1.052,-1.722,.327,.334,.703,2.486)

func _jar():
	# Rolled canning glass and a jade enamel lid. A glazed biscuit tag
	# faces the player and the bones sit below the glass shoulder.
	post(.0,.0,.0,.098,.011,COBALT,PAINT,32)
	lathe(0.,0.,0.,[Vector2(.092,.006),Vector2(.105,.018),Vector2(.105,.203),
		Vector2(.101,.221),Vector2(.084,.238),Vector2(.084,.252)],WASH,CLEAR,32)
	ring(.0,.016,.0,.106,.009,.009,GLINT,CLEAR,32)
	for u in SIDES:
		push(.0,.0,.0,.721*u)
		box(.0,.118,.104,.006,.159,.002,GLINT,CLEAR,.001)
		pop()
	for row in 7:
		for j in 3:
			var t:float=2.09439*j+.531*row
			push(.053*sin(t),.018+row*.027,.053*cos(t),t,.011*sin(row+j),.161*cos(j*row))
			_bone(CRUST[(row+j)%4])
			pop()
		push(.0,.021+row*.027,.0,row*.94)
		_bone(CRUST[row%4])
		pop()
	# Cream luggage tag and a little paw print, tied below the lid.
	ring(.0,.235,.0,.091,.007,.007,RED,CLOTH,28)
	pipe(Vector3(.0,.238,.089),Vector3(-.006,.179,.113),.003,RED,CLOTH)
	push(.0,.146,.111,.0,.0,.077)
	box(0.,0.,0.,.113,.083,.008,EDGE,LEATHER,.004)
	box(.0,.0,.005,.108,.077,.006,LINEN,INK,.003)
	push(.0,.003,.008,0.,PI*.5)
	post(.0,.0,.0,.014,.002,COBALT,INK,15)
	for j in 4:
		var a:float=(j-1.5)*.681
		post(.023*sin(a),.0,-.024*cos(a),.006,.002,COBALT,INK,12)
	pop()
	stamp(.0,-.024,.011,"BEAN",.014,DEEP,.0,true)
	pop()

func _lid():
	post(.0,.0,.0,.093,.037,JADE,PAINT,28,.096)
	ring(.0,.006,.0,.097,.012,.009,BRONZE,BRASS,28)
	post(.0,.027,.0,.096,.023,DEEP,PAINT,28,.088)
	post(.0,.04,.0,.081,.017,JADE,PAINT,28,.061)
	post(.0,.056,.0,.016,.019,BRONZE,BRASS,18,.024)
	post(.0,.07,.0,.024,.012,GOLD,BRASS,18,.017)

func sync(data:Dictionary,motion:bool,arriving:bool):
	if not lid:return
	var today:=int(data.get("day",1))
	var taken:bool=int(data.get("career",{}).get("treat",{}).get("packed",0))==today
	if not motion or arriving or day!=today:
		packed=taken
		settle()
	elif taken!=packed:
		packed=taken
		if packed:
			lifting=true
			age=.0
		else:settle()
	day=today

func settle():
	if not lid:return
	lifting=false
	lid.position=SEAT
	lid.rotation=Vector3.ZERO
	biscuit.position=TOP
	biscuit.rotation=Vector3(.0,.223,.0)
	biscuit.visible=not packed

func advance(dt:float):
	if not lifting:return
	age=minf(1.,age+dt/1.074)
	if age>=1.:
		settle()
		return
	var turn:=smoothstep(.0,.229,age)-smoothstep(.799,1.,age)
	var lift:=smoothstep(.072,.293,age)-smoothstep(.741,.939,age)
	var slide:=smoothstep(.153,.371,age)-smoothstep(.65,.863,age)
	lid.position=SEAT+Vector3(.157*slide,.119*lift,.024*slide)
	lid.rotation=Vector3(.0,turn*1.239,-.429*slide)
	var rise:=smoothstep(.327,.554,age)
	var pull:=smoothstep(.491,.767,age)
	biscuit.position=TOP+Vector3(-.067*pull,.136*rise-.048*pull,.244*pull)
	biscuit.rotation=Vector3(-.464*rise,.223+.731*rise,.183*pull)
	biscuit.visible=age<.766

func _bone(tint:String):
	box(0.,.01,.0,.052,.019,.018,tint,INK,.004)
	for u in SIDES:
		for v in SIDES:post(u*.025,.0,v*.009,.012,.02,tint,INK,9,.011)
	for x in [-.013,.0,.013]:post(x,.019,.0,.002,.002,HIDE,INK,6)

func _postcard():
	for u in SIDES:
		pipe(Vector3(u*.452,.339,-.053),Vector3(.0,.706,-.064),.008,BRONZE,BRASS,8)
		box(u*.632,.0,.011,.071,.917,.098,PINE,OAK,.008)
		box(u*.596,.0,.057,.017,.807,.019,BRONZE,BRASS,.003)
		box(.0,u*.427,.011,1.224,.063,.098,PINE,OAK,.008)
		box(.0,u*.394,.057,1.191,.012,.019,BRONZE,BRASS,.003)
		beam(Vector3(.471*u,.338,.042),Vector3(.559*u,.242,.042),.033,.005,BONE,CLOTH)
		beam(Vector3(.461*u,-.274,.042),Vector3(.531*u,-.215,.042),.024,.007,BONE,CLOTH)
	box(0.,.0,-.028,1.249,.876,.127,DEEP,PAINT,.006)
	box(0.,.0,.022,1.196,.799,.035,"e2d4ac",INK,.003)
	box(0.,.033,.039,1.069,.607,.004,HIDE,INK)
	stamp(.0,-.331,.045,"Pine & Third    /    Opening day",.045,"47301d",.0,true)
	rivet(.0,.707,-.063,.021)
	box(.0,.528,.073,.786,.07,.191,BRONZE,BRASS,.013)
	box(.0,.495,.078,.727,.019,.159,"ffde94",LIGHT)
	for u in SIDES:box(u*.306,.522,-.014,.037,.034,.163,BRONZE,BRASS,.005)

