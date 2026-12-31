extends "res://locations/joinery.gd"
## All regular work stays on the same service desks. The signatures in these
## cabinets align with DeviceStaging, Visitors and the common telephone.
const DESK_PROPS:={
	"mat":Vector3.ZERO, "lamp":Vector3(-36.8,-.28,-7.15),
	"supplies":Vector3(14.327,-.28,-19.726), "meter":Vector3(-19.,-.28,-18.9),
	"loupe":Vector3(-7.,-.28,-18.7), "solder":Vector3(2.6,-.28,-18.3),
	"iron":Vector3(35.8,-.28,-2.35)
}
var open_sign:Label3D
var track:Label3D
var upgrade_sign:Label3D
var press:MeshInstance3D
var spools:Array[MeshInstance3D]=[]
var music:=false
var phase:=.0

func build(room):
	var p:Plan=room.plan
	var desk:=group(room,"Customer service",Vector3(-4.945,0.,0.),PI*.5)
	install(desk,"Walnut counter",_counter)
	open_sign=tag(desk,Vector3(-1.579,1.324,.153),"OPEN",.076,TEAL)
	press=install(desk,"Receipt ribbon",_tape,Vector3(-.06,1.226,.173))
	install(room,"Incoming trolley",_cart,Vector3(-4.956,.0,-2.319),PI*.5)
	var rack3:=group(room,"Order shelf",Vector3(p.shelf.x,0.,p.shelf.y))
	install(rack3,"Ticketed storage",_order_shelf)
	practical(rack3,Vector3(.0,1.258,.468),1.684,.459,"ffdfa5",.85)
	var station:=group(room,"Service bench",Vector3(p.bench.x,0.,p.bench.y))
	install(station,"Enamel workbench",_work)
	var guide:=preload("res://assets/environment/surface/service_plan_1_base.jpg") if p.works else preload("res://assets/environment/surface/service_plan_0_base.jpg")
	print_sheet(station,guide,Vector3(.0,1.656,-.301),Vector2(.494,.405))
	print_sheet(station,preload("res://assets/environment/surface/tool_board_base.jpg"),Vector3(.0,1.691,-.368),Vector2(2.677,.955))
	var bench_at:=Vector3(0.,.9274,.128)
	for key in DESK_PROPS:
		var pose:Vector3=bench_at+DESK_PROPS[key]*.026
		prop(station,"table/"+key,pose,.026,.637 if key=="lamp" else 0.)
		if key!="mat":room.contacts.contact(p.bench.x+pose.x,.923,p.bench.y+pose.z,.304,.317,.664,2.67)
	var scope_at:=bench_at+Vector3(23.9,0.,-10.6)*.026
	prop(station,"props/scope",scope_at,1.04)
	room.contacts.contact(p.bench.x+scope_at.x,.931,p.bench.y+scope_at.z,.339,.324,.61,2.61)
	practical(station,Vector3(-.728,1.507,.156),1.566,1.162,"ffcb81",1.23)
	practical(station,Vector3(.717,2.28,.063),1.982,.711,"ffcc7c",1.01)
	var supplies:=group(room,"Yellow telephone",Vector3(p.phone.x,0.,p.phone.y))
	install(supplies,"Parts chest",_telephone)
	prop(supplies,"props/phone",Vector3(-.082,.833,.086),1.54,-.152)
	room.contacts.contact(p.phone.x-.082,.834,p.phone.y+.086,.597,.517,.71,2.69)
	var terminal:=group(room,"Local upgrades",Vector3(p.upgrades.x,0.,p.upgrades.y),PI if p.works else -PI*.5)
	install(terminal,"Upgrades terminal",_terminal)
	upgrade_sign=tag(terminal,Vector3(-.046,1.372,.118),"WORKSHOP",.047,TEAL)
	var stereo:=group(room,"After Hours",Vector3(p.radio.x,0.,p.radio.y),PI)
	install(stereo,"Bookend stereo",_stereo)
	track=tag(stereo,Vector3(.0,1.298,.179),"RADIO",.051,"ffd785")
	for u in SIDES:
		var spindle:=install(stereo,"Tape reel",_spool,Vector3(u*.204,1.626,.161))
		spools.append(spindle)
	practical(stereo,Vector3(-.364,2.167,.334),1.678,.562,"ffac5b",.97)

func sync(data:Dictionary):
	var closed:bool=data.get("closed",false)
	open_sign.text="CLOSED" if closed else "OPEN"
	open_sign.modulate=Color("ffb86c" if closed else TEAL)
	var title:String=data.get("station_name","")
	music=data.get("playing",true)
	track.text=title.left(25) if music else "RADIO OFF"
	track.pixel_size=(.046 if track.text.length()<19 else .035)/68.
	upgrade_sign.text=data.get("machine_label","") if data.get("automation",false) else "WORKSHOP"
	press.visible=not closed

func advance(dt:float):
	if not music:return
	phase=fmod(phase+dt*1.819,TAU*4.)
	spools[0].rotation.z=phase
	spools[1].rotation.z=phase*.75

func _counter():
	# The two leather mats finish exactly at the 1.0655 m handoff plane.
	box(0.,.092,0.,3.617,.157,.814,"442e22",OAK,.018)
	box(0.,.525,0.,3.594,.953,.839,BOTTLE,PAINT,.013)
	for side in SIDES:
		for i in 10:box((i-4.5)*.333,.505,side*.416,.327,.817,.021,JADE,PAINT,.003)
		for k in [-1.,0.,1.]:
			box(1.764*k,.521,.419*side,.094,.988,.077,WALNUT,OAK,.008)
			box(1.765*k,.913,.438*side,.109,.129,.061,BRONZE,BRASS,.006)
			box(1.765*k,.091,.421*side,.121,.156,.092,BRONZE,BRASS,.006)
		for y in [.126,.853]:box(0.,y,.431*side,3.523,.069,.069,"b77f53",OAK,.005)
		push(0.,0.,0.,PI if side<0 else 0.)
		signboard(-.864*side,.507,.444,1.424,.42,"PICKUP","f3d699","1d3b32",.564)
		signboard(.874*side,.507,.444,1.425,.42,"DROP-OFF","f3d699","84331e",.482)
		pop()
	top(3.724,.947,1.051,"ffc694")
	box(.0,1.053,-.387,3.676,.004,.132,BRONZE,BRASS,.001)
	for z in [-.417,-.356]:box(.0,1.055,z,3.661,.002,.044,IRON,METAL)
	for x:float in [-.795,1.046]:
		box(x,1.056,-.022,1.127,.010,.581,"553c2d",LEATHER,.004)
		box(x,1.062,-.022,1.105,.007,.56,"21433d",LEATHER,.003)
		for i in 2:
			box(x,1.0656,.242-i*.529,1.068,.0008,.003,"bb8d58",INK)
	for side in SIDES:
		for v in SIDES:
			box(side*1.831,.999,v*.439,.062,.114,.075,BRONZE,BRASS,.005)
			if v>0.:rivet(side*1.83,1.013,.478,.012)
	# Brass bell, receipt printer, paper stock and counter register.
	push(.274,1.051,.284)
	lathe(0.,0.,0.,[Vector2(.088,0.),Vector2(.09,.012),Vector2(.081,.023),Vector2(.062,.024)],IRON,METAL,32)
	lathe(0.,0.,0.,[Vector2(.076,.026),Vector2(.077,.033),Vector2(.071,.046),Vector2(.063,.069),Vector2(.041,.087),Vector2(.012,.094)],GOLD,BRASS,32)
	post(0.,.089,0.,.008,.021,IRON,METAL,12)
	post(0.,.107,0.,.018,.011,BRONZE,BRASS,14)
	pop()
	box(-.06,1.098,.106,.321,.092,.281,BOTTLE,PAINT,.013)
	box(-.06,1.164,.083,.31,.126,.237,BONE,PAINT,.023)
	box(-.06,1.222,.165,.213,.012,.034,PAD,BLACK,.003)
	pilot(.034,1.105,.244,.009,TEAL)
	box(-1.579,1.134,-.038,.487,.162,.429,DUSK,PAINT,.016)
	box(-1.579,1.166,-.038,.474,.132,.419,JADE,PAINT,.009)
	crt(-1.579,1.326,.108,.433,.202,IRON)
	for i in 9:
		box(-1.743+i*.041,1.232,.205,.031,.028,.062,BONE if i<7 else ORANGE,PAINT,.002)
	# Invoice spike with a small stack of paper.
	post(-1.502,1.054,.339,.069,.023,IRON,METAL,18)
	post(-1.502,1.071,.339,.006,.144,GOLD,BRASS,12)
	for i in 6:
		push(-1.502,1.079+i*.003,.341,.121*i)
		box(0.,0.,0.,.128,.003,.096,"fce4b0" if i%2 else BONE,INK)
		pop()

func _tape():
	box(0.,.036,.0,.187,.079,.003,"fff2d9",INK)
	for i in 6:box(-.026,.011+i*.009,.003,.101 if i%2 else .084,.003,.0005,"766454",INK)
	box(.061,.047,.003,.023,.035,.0005,IRON,INK)

func _cart():
	for u in SIDES:
		for v in SIDES:
			post(.306*u,.05,.304*v,.027,.824,BOTTLE,METAL,12)
			post(.306*u,.747,.304*v,.032,.091,BRONZE,BRASS,12)
			push(.306*u,.062,.304*v,.0,PI*.5)
			post(0.,-.031,0.,.059,.062,PAD,BLACK,16)
			post(0.,.029,0.,.026,.007,BRONZE,BRASS,12)
			pop()
	for y in [.194,.527,.888]:
		box(.0,y,.0,.72,.042,.738,PINE,OAK,.007)
		box(.0,y+.024,.0,.696,.006,.719,"374944",LEATHER)
		box(.0,y-.019,.363,.694,.045,.014,BRONZE,BRASS,.004)
	for i in 2:
		crate(-.156,.219+i*.331,.0,.269,.211,.512,LAUREL if i==1 else ORANGE,true)
		crate(.155,.219+i*.331,.0,.287,.19,.472,DEEP)
	signboard(0.,.784,.379,.656,.16,"IN TRAY",BOTTLE,MILK,.52)

func _order_shelf():
	box(.0,1.263,-.327,2.577,2.506,.081,DEEP,PAINT,.007)
	for x:float in [-1.262,-.38,.38,1.262]:
		box(x,1.264,.0,.068,2.462,.689,BOTTLE,PAINT,.007)
		box(x,1.216,.346,.047,2.33,.016,IRON,METAL,.004)
		for h in [.218,.733,1.268,1.851,2.311]:rivet(x,h,.362,.012)
	for y:float in [.151,.692,.827,1.356,1.921,2.376]:
		box(0.,y-.038,.0,2.583,.076,.673,PINE,OAK,.006)
		box(.0,y-.057,.337,2.548,.015,.012,BRONZE,BRASS,.003)
	for i in 5:
		var x:float=(i%3-1)*.758
		var y:=1.356 if i<3 else .827
		box(x,y-.047,.337,.701,.104,.022,BRONZE,BRASS,.004)
		box(x,y-.044,.349,.594,.088,.008,"ffdfa4",INK)
		box(x,y-.022,.0,.652,.043,.565,"343932",LEATHER,.003)
		push(x+.32,y-.019,.313,0.,PI*.5)
		ring(0.,0.,.0,.026,.009,.009,GOLD,BRASS,18)
		pop()
	for x:float in [-.806,0.,.806]:
		box(x,1.853,.289,.722,.023,.037,"ffc86f",LIGHT)
		box(x,1.277,.293,.72,.021,.035,"ffc86f",LIGHT)
		crate(x,.154,.007,.644,.422,.521,ORANGE if x==0. else LAUREL,x==0.)
		crate(x,1.928,-.001,.717,.351,.534,BOTTLE)
	volumes(.838,.831,.077,8,.073,.374)
	box(0.,2.426,.0,2.604,.092,.779,"fac380",OAK,.007)
	signboard(0.,2.337,.371,2.282,.305,"DEVICE SHELF",DEEP,MILK,.507)

func _work():
	base(2.856,1.044,.92,3,3,JADE)
	box(0.,1.624,-.421,2.834,1.439,.087,"eac49a",OAK,.005)
	for u in SIDES:
		box(1.386*u,1.897,-.302,.054,1.946,.252,DEEP,METAL,.005)
		box(.717*u,2.531,-.318,1.416,.522,.366,JADE,PAINT,.012)
		for j in 2:
			var x:float=u*(.366+j*.694)
			box(x,2.531,-.116,.674,.486,.036,BOTTLE,PAINT,.006)
			handle(x,2.366,-.099,.271)
	for i in 3:
		var y:float=1.42+.309*i
		box(0.,y,-.366,2.684,.045,.044,IRON,METAL,.004)
	box(0.,2.214,-.266,2.764,.079,.247,"ebbd7c",OAK,.005)
	box(0.,2.175,-.186,2.63,.021,.061,"ffdf98",LIGHT)
	for i in 28:
		var x:float=(i-13.5)*.0914
		var h:float=.061+sin(3.501*i)*.024
		var shaft:float=.147 if i in [0,1,2,3,25,26,27] else .256
		var y:float=1.808+.013*(i%3)
		if i in [4,5,11,12,13,14,15,16,23,24]:continue
		var handle_tint:String=[BOTTLE,"774a27",DEEP,RUSK,IRON][i%5]
		post(x,y-shaft-h,-.309,.0073,h+shaft,"b4b6ab",SCREW,8)
		post(x,y-shaft-h-.035,-.309,.0104,.046,STEEL3,SCREW,6,.0097)
		var tip:=y-shaft-h-.035
		if i%2:post(x,tip-.024,-.309,.0029,.026,IRON,SCREW,6,.009)
		else:box(x,tip-.009,-.309,.018,.023,.004,STEEL3,SCREW,.001)
		lathe(x,y,-.309,[Vector2(.022,.0),Vector2(.033,.022),Vector2(.026,.066),Vector2(.036,.097),Vector2(.035,.214),Vector2(.028,.226)],handle_tint,PAINT,12)
		post(x,y+.18,-.309,.036,.018,GOLD,BRASS,12)
		post(x,y-.017,-.309,.018,.024,BRONZE,BRASS,10)
		box(x,y-.028,-.306,.067,.015,.067,"a89679",METAL,.002)
	for u in SIDES:
		push(u*.823,1.848,-.292,.0,.0,u*.051)
		for dir in SIDES:
			beam(Vector3(.029*dir,.099,.0),Vector3(-.029*dir,-.142,.0),.025,.029,"a18c73",METAL,.002)
			beam(Vector3(-.028*dir,-.101,.0),Vector3(-.057*dir,-.224,.0),.032,.038,ORANGE if u>0. else LAUREL,PAINT,.005)
		box(0.,.048,-.047,.117,.019,.057,BRONZE,BRASS,.003)
		rivet(.0,-.036,.014,.017)
		pop()
	# Brass pins retain the same two assembly diagrams used at home.
	box(0.,1.656,-.319,.529,.434,.015,"a77e50",OAK,.003)
	for v in SIDES:rivet(.228*v,1.838,-.301,.014)
	signboard(0.,2.087,-.146,1.596,.251,"WORKBENCH",DEEP,MILK,.506)

const STEEL3:="b7b5a9"

func _telephone():
	base(1.218,.912,.832,1,3,"d4a372",true)
	box(0.,1.459,-.386,1.172,1.219,.068,BOTTLE,PAINT,.009)
	signboard(0.,1.822,-.341,1.119,.234,"SUPPLY","80432d",MILK,.524)
	# A miniature peg strip with the two ring binders and leads.
	box(0.,1.53,-.339,1.083,.066,.091,PINE,OAK,.004)
	for i in 5:
		var x:=.183*(i-2)
		push(x,1.514,-.256,0.,PI*.5)
		post(0.,-.062,.0,.013,.072,BRONZE,BRASS,12)
		ring(.0,.0,.058,.053,.005,.005,GOLD,BRASS,20)
		pop()
		box(x,1.386,-.254,.047,.071,.009,ORANGE if i%2 else LINEN,PAINT,.003)
		box(x,1.336,-.254,.017,.106,.007,GOLD if i<3 else STEEL3,METAL,.002)
		box(x+.008,1.291,-.254,.021,.018,.007,GOLD if i<3 else STEEL3,METAL)
	box(0.,2.137,-.159,1.183,.071,.523,"fac991",OAK,.009)
	box(0.,2.083,.027,1.067,.041,.064,"ffd996",LIGHT)
	crate(0.,2.176,-.151,.867,.297,.378,ORANGE,true)

func _terminal():
	base(1.779,.772,.897,2,3,LAUREL)
	box(.0,1.448,-.227,1.478,1.081,.162,DEEP,PAINT,.032)
	crt(-.046,1.46,.081,.881,.614,IRON)
	for i in 21:
		var h:float=.03+.101*(.52+.456*sin(i*.534))
		box((i-10)*.029-.046,1.502+.5*h,.119,.019,h,.004,TEAL if i<16 else GOLD,LIGHT)
	for side in SIDES:
		var x:float=side*.576
		dial(x,1.626,-.119,.098,.67*side)
		for i in 3:
			pilot(x-.054,1.442-.084*i,-.132,.018,TEAL if i==0 else GOLD)
			knob(x+.043,1.442-.084*i,-.133,.027,i*.431)
	push(-.072,.942,.214,.0,-.134)
	box(0.,0.,0.,.805,.063,.274,BONE,PAINT,.009)
	for j in 4:
		for i in 15:
			box((i-7)*.049,.032,(j-1.5)*.054,.044,.023,.043,"f4ebcb" if i<13 else BOTTLE,PAINT,.003)
	pop()
	crate(.595,.899,.124,.287,.219,.357,ORANGE,true)
	signboard(0.,2.054,-.072,1.471,.238,"UPGRADES",DEEP,MILK,.521)

func _stereo():
	base(2.243,.788,.889,3,2,"d7a26e",true)
	for side in SIDES:
		var x:float=side*.783
		box(x,1.391,-.054,.523,1.,.487,"deb88c",OAK,.015)
		box(x,1.391,.197,.47,.908,.062,DEEP,CLOTH,.018)
		for i in 2:
			var y:=1.19+i*.442
			var r:=.196 if i==0 else .113
			push(x,y,.219,.0,PI*.5)
			post(.0,.0,.0,r,.032,IRON,METAL,28)
			ring(.0,.025,.0,r,.013,.016,GOLD,BRASS,28)
			post(.0,.033,.0,r*.809,.028,PAD,BLACK,28,r*.588)
			post(.0,.057,.0,r*.372,.032,"81613b",METAL,24,r*.31)
			pop()
	box(.0,1.388,-.104,.967,.981,.463,BONE,PAINT,.024)
	crt(0.,1.299,.135,.847,.174,IRON)
	box(.0,1.626,.131,.878,.421,.056,BOTTLE,PAINT,.009)
	for i in 5:
		knob((i-2)*.137,1.082,.134,.042,(i-2)*.707)
		pilot((i-2)*.137,.983,.132,.013,TEAL if i==1 else APRICOT)
	signboard(0.,2.083,-.063,1.281,.237,"RADIO",BOTTLE,MILK,.528)

func _spool():
	push(.0,.0,.0,.0,PI*.5)
	post(.0,.0,.0,.169,.02,"533119",BLACK,24)
	post(.0,.018,.0,.138,.018,"ad8a68",METAL,24)
	ring(.0,.028,.0,.139,.009,.009,GOLD,BRASS,28)
	for i in 3:
		var a:=TAU*i/3.
		post(.075*sin(a),.036,.075*cos(a),.041,.002,DEEP,INK,14)
	post(.0,.031,.0,.028,.026,DUSK,METAL,14)
	post(.0,.056,.0,.013,.006,BRONZE,BRASS,8)
	pop()
