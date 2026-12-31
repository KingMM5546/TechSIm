extends "res://locations/joinery.gd"
## A repair company has a little history. Keep the retail samples behind
## glass, away from visits, incoming mail and the playable bench.
const RUG=preload("res://assets/environment/surface/burgundy_kilim_base.png")
const NORTH_RIDGE=preload("res://assets/environment/surface/blue_ridge_print_base.jpg")
const PLAN=preload("res://assets/environment/surface/service_plan_1_base.jpg")
const OLIVE:="586250"
const ARBOR:="527367"
const SEA:="51837b"
const RAIL:="a58e6d"
const LIGHTBULB:="fff1b3"
const ROSE:="a14321"
const PEACH:="efba73"
const SAGE:="bcc29e"
const CHALK:="d4d7bc"
const INK2:="2a302d"
const BROCHURE:=["4d6f5b","183d3f","91482d"]
var hour:MeshInstance3D
var minute:MeshInstance3D
var indicated:=-1

func _stand(room,id:String,yaw:=.0)->Node3D:
	var footprint:Rect2=room.plan.records[id]
	var p:=footprint.get_center()
	return group(room,id.capitalize(),Vector3(p.x,.0,p.y),yaw)

func build(room):
	var p:Plan=room.plan
	if p.works:
		var archive:=_stand(room,"rack",PI*.5)
		install(archive,"Reference stock",_library)
		practical(archive,Vector3(.0,1.98,.51),1.563,.693,"ffdf9e")
		var packing:=_stand(room,"crates")
		install(packing,"Transit hold",_dispatch)
		_lookout(room)
		# Clock keyed directly to the garage's shift clock.
		var clock:=group(room,"Concourse clock",Vector3(16.592,4.297,.0),-PI*.5)
		install(clock,"Regulator",_regulator)
		hour=install(clock,"Hour hand",_hand.bind(.35,.068),Vector3(.0,.0,.135))
		minute=install(clock,"Minute hand",_hand.bind(.546,.046),Vector3(.0,.0,.166))
		practical(clock,Vector3(.0,.287,1.004),2.234,.627,"ffdba5")
	else:
		var books:=_stand(room,"books")
		install(books,"Lamp and manuals",_manuals)
		practical(books,Vector3(-.314,2.049,.179),2.079,1.251,"ffc86d",1.052)
		var display:=_stand(room,"corner_case",PI)
		install(display,"First computer",_computer)
		practical(display,Vector3(.128,1.844,.012),1.876,.747,"ffedbc")
		var mount:=group(room,"Old print",Vector3(3.688,1.987,2.821),-PI*.5)
		install(mount,"Brass frame",_frame)
		print_sheet(mount,NORTH_RIDGE,Vector3(.0,.0,.032),Vector2(.716,.845))
		var mat:=group(room,"Wool runner",Vector3(-.658,.002,-.155),PI*.5)
		install(mat,"Looped binding",_binding)
		var face3:=print_sheet(mat,RUG,Vector3(0.,.008,.0),Vector2(1.982,2.972))
		face3.rotation.x=-PI*.5
		var knit:=face3.mesh.material as StandardMaterial3D
		knit.normal_enabled=true
		knit.normal_texture=preload("res://assets/environment/surface/burgundy_kilim_normal.jpg")
		knit.normal_scale=.217
		knit.albedo_color=Color("b79c81")

func clock(minutes:float):
	if not hour:return
	var t:=floori(minutes)
	if indicated==t:return
	indicated=t
	hour.rotation.z=-float(t%720)*TAU/720.
	minute.rotation.z=-float(t%60)*TAU/60.

func _binding():
	box(.0,.003,.0,1.988,.006,2.978,"542918",CLOTH,.002)
	for v in SIDES:
		for j in 81:
			box((j-40)*.024,.003,1.493*v,.016,.006,.058+.023*sin(j),"ceab76",CLOTH)

func _frame():
	box(.0,.0,-.028,.913,1.033,.088,HIDE,OAK,.006)
	box(.0,.0,.011,.902,1.021,.021,BRONZE,BRASS,.003)
	box(.0,.0,.019,.872,.991,.019,SAND,INK)
	for side in SIDES:
		box(.442*side,.0,.017,.018,1.014,.051,EDGE,OAK,.004)
		box(.0,.504*side,.017,.885,.012,.052,EDGE,OAK,.004)

func _warm_lamp(x:float,y:float,z:float,h:float):
	push(x,y,z)
	lathe(.0,.0,.0,[Vector2(.141,.0),Vector2(.147,.021),Vector2(.136,.046),Vector2(.071,.053),
		Vector2(.049,.089)],BOTTLE,PAINT,20)
	ring(.0,.031,.0,.143,.027,.018,BRONZE,BRASS,20)
	post(.0,.054,.0,.021,h-.168,BRONZE,BRASS,16)
	for i in 4:post(.0,.085+.021*i,.0,.044-i*.003,.016,OLIVE,METAL,16)
	post(0.,h-.177,.0,.058,.08,LIGHTBULB,LIGHT,20,.033)
	post(0.,h-.219,.0,.207,.208,"ffcb7a",LIGHT,20,.142)
	for i in 20:
		var t:=TAU*.05*i
		pipe(Vector3(.207*sin(t),h-.219,.207*cos(t)),Vector3(.142*sin(t),h-.009,.142*cos(t)),.005,PEACH,CLOTH,6)
	ring(.0,h-.228,.0,.211,.013,.019,BRONZE,BRASS,20)
	ring(.0,h-.022,.0,.148,.014,.02,BRONZE,BRASS,20)
	post(.0,h-.048,.0,.016,.082,GOLD,BRASS,12)
	pop()

func _manuals():
	base(1.334,.659,.718,2,2,JADE)
	for u in SIDES:
		box(u*.631,1.183,-.035,.044,1.012,.471,DEEP,PAINT,.005)
		box(u*.629,1.174,.207,.03,.965,.011,BRONZE,BRASS)
	box(.0,1.203,-.284,1.233,.942,.057,AGED,PAINT,.004)
	for i in 2:
		var y:float=.718+i*.448
		box(.0,y+.427,-.022,1.307,.048,.574,PINE,OAK,.004)
		box(.0,y+.413,.253,1.312,.017,.045,GOLD,BRASS,.003)
		if i==0:
			crate(-.256,y,.017,.581,.277,.435,ORANGE,true)
			volumes(.336,y,-.035,7,.07,.368)
		else:
			volumes(-.233,y,-.036,11,.064,.4)
			bin(.367,y,-.057,.385,.297,.406,JADE,14)
	box(.0,1.669,.0,1.339,.098,.651,PINE,OAK,.009)
	_warm_lamp(-.32,1.718,-.026,.637)
	push(.267,1.718,.013,-.073)
	_paperback(.0,.0,.0,.417,.051,.286,DEEP)
	_paperback(-.026,.051,.004,.379,.062,.281,ROSE)
	pop()

func _paperback(x:float,y:float,z:float,w:float,h:float,d:float,tint:String):
	box(x,y+h*.507,z,w-.016,h-.013,d-.012,LINEN,INK,.003)
	for i in 2:
		box(x,y+.005+(h-.01)*i,z,w,.01,d,tint,CLOTH,.002)
	box(x,y+h*.5,z+.5*d-.004,w,h,.015,tint,CLOTH,.004)
	box(x-w*.029,y+h*.51,z+.5*d+.004,w*.516,.009,.002,SAND,INK)
	for u in SIDES:
		box(x+u*w*.415,y+h*.5,z+.5*d+.004,.011,h-.008,.002,GOLD,BRASS)

func _computer():
	# A demo of the store's first desktop. Cream polycarbonate, amber
	# phosphor and deep keys make it recognisably different from jobs.
	base(1.354,.696,.937,2,2,BOTTLE)
	box(0.,1.461,-.261,1.315,1.041,.084,"ba8c65",OAK,.007)
	for u in SIDES:
		box(.629*u,1.413,-.006,.051,.961,.524,JADE,PAINT,.004)
		box(u*.628,1.42,.266,.024,.959,.021,BRONZE,BRASS,.004)
		box(u*.545,1.426,-.209,.031,.957,.032,EDGE,OAK)
	box(.0,1.929,-.006,1.35,.112,.589,BOTTLE,PAINT,.007)
	box(.0,1.974,.0,1.358,.023,.594,GOLD,BRASS,.003)
	box(.0,1.867,.147,1.077,.017,.071,LIGHTBULB,LIGHT)
	box(0.,.953,.006,1.215,.029,.547,"405541",LEATHER,.005)
	# Face keys are sealed under the display glass.
	face(Vector3(-.605,.946,.271),Vector3(.605,.946,.271),Vector3(.605,1.871,.271),Vector3(-.605,1.871,.271),BACK,"9bb6a6",CLEAR)
	label_strip(0.,1.937,.294,.993,"FIRST BUILD   /   1989",DEEP)
	push(-.198,.968,-.016)
	box(.0,.056,-.027,.646,.11,.344,SAND,PAINT,.021)
	box(.0,.058,.14,.629,.087,.033,BONE,PAINT,.011)
	box(.0,.063,.159,.379,.028,.01,DUSK,BLACK,.003)
	box(.016,.062,.164,.292,.015,.006,RAIL,METAL,.003)
	pilot(.239,.069,.157,.012,TEAL)
	post(.0,.108,-.022,.159,.049,"bca984",PAINT,20)
	box(.0,.426,-.037,.621,.546,.349,SAND,PAINT,.055)
	box(.0,.432,.107,.631,.518,.129,BONE,PAINT,.034)
	box(.0,.462,.174,.568,.378,.038,"af9676",PAINT,.014)
	box(.0,.462,.191,.531,.362,.029,INK2,BLACK,.013)
	box(.0,.462,.204,.502,.33,.011,"1b2826",POLISH,.005)
	# Minimal amber diagram of a monitor and key row.
	for u in SIDES:
		box(.064*u,.533,.214,.005,.091,.003,"ffb658",LIGHT)
		box(.0,.533+.044*u,.214,.136,.005,.003,"ffb658",LIGHT)
	box(.0,.474,.214,.047,.025,.005,"ffb658",LIGHT)
	box(.0,.456,.214,.131,.006,.004,"ffb658",LIGHT)
	for k in 11:box((k-5)*.018,.441,.214,.014,.008,.003,"ffb658",LIGHT)
	for i in 8:box(-.174+.021*i,.221,.173,.008,.034,.006,INK2,INK)
	knob(.215,.226,.173,.022,-.78,OLIVE)
	pilot(.147,.226,.173,.01,PEACH)
	pop()
	push(.357,.969,.008)
	box(.0,.312,-.024,.304,.624,.372,SAND,PAINT,.016)
	box(.0,.312,.156,.309,.629,.062,BONE,PAINT,.014)
	box(.0,.237,.19,.239,.089,.012,OLIVE,PAINT,.005)
	pilot(-.079,.235,.199,.019,TEAL)
	knob(.062,.237,.196,.029,.36,BOTTLE)
	for i in 2:
		box(.0,.563-.089*i,.193,.259,.071,.012,"c8af8a",PAINT,.004)
		box(.0,.569-.089*i,.2,.209,.023,.008,IRON,INK)
	for i in 6:box(.0,.05+.019*i,.19,.218,.009,.014,OLIVE,INK)
	pop()
	for i in 2:crate(-.306+i*.601,1.986,-.011,.528,.281,.456,ORANGE if i else JADE,true)

func _library():
	rack(2.179,.771,4,3,.508)
	for i in 3:crate((i-1)*.628,2.202,.0,.587,.297,.456,ORANGE if i==1 else LAUREL,i!=1)
	label_strip(.0,2.226,.373,1.05,"SERVICE MANUALS")

func _dispatch():
	base(1.777,.926,.753,2,2,JADE)
	crate(-.384,.753,.0,.875,.396,.722,ORANGE,true)
	crate(-.366,1.152,-.058,.842,.326,.575,DEEP)
	crate(.445,.753,.005,.634,.391,.622,BOTTLE)
	crate(.448,1.145,-.033,.617,.261,.442,"b7884a",true)
	for u in SIDES:
		var x:=u*.788
		post(x,.757,-.412,.016,1.49,BRONZE,BRASS)
		box(x,2.127,-.394,.11,.196,.09,IRON,METAL,.013)
	for i in 4:pipe(Vector3(-.788,1.181+.258*i,-.413),Vector3(.788,1.181+.258*i,-.413),.013,STEEL4,METAL)
	box(.0,2.214,-.397,1.729,.106,.137,BOTTLE,PAINT,.009)
	box(.0,2.166,-.349,1.587,.044,.069,LIGHTBULB,LIGHT)

const STEEL4:="7c908b"

func _regulator():
	push(.0,.0,-.126,.0,PI*.5)
	post(.0,-.161,.0,.756,.321,DEEP,PAINT,56)
	post(.0,.154,.0,.737,.061,BRONZE,BRASS,56,.702)
	post(.0,.213,.0,.701,.026,DEEP,METAL,56)
	post(.0,.238,.0,.665,.009,"f5deae",INK,56)
	ring(.0,.246,.0,.644,.015,.007,EDGE,BRASS,56)
	for i in 60:
		push(.0,.248,.0,i*TAU/60.)
		var major:=i%5==0
		box(.0,.002,-.565 if major else -.599,.035 if major else .012,.007,.117 if major else .041,INK2,INK)
		pop()
	post(.0,.253,.0,.066,.059,BRONZE,BRASS,16,.046)
	post(.0,.312,.0,.038,.019,ROSE,PAINT,16)
	pop()
	stamp(.0,.214,.129,"TRAMWORKS",.069,INK2,.0,true)
	stamp(.0,-.253,.129,"ELECTRIC",.038,OLIVE,.0,true)
	for u in SIDES:
		for j in 3:
			var l:=1.393 if j==1 else 1.118
			box(u*(.921+l*.5),.0+.185*(j-1),-.061,l,.097,.178,JADE,PAINT,.011)
			box(u*(.921+l*.5),.0+.185*(j-1),.019,l-.044,.032,.046,GOLD,BRASS,.006)

func _hand(length:float,width:float):
	box(.0,(length-.119)*.5,.0,width,.119+length,.013,DEEP,METAL,.004)
	box(.0,length*.628,.009,width*.387,length*.543,.007,BRONZE,BRASS,.002)

func _lookout(room):
	# The writing surfaces sit in front of glazed office screens. Their
	# joinery ends 1.0845 metres above the timber deck.
	var y:=Plan.DECK+1.0845
	var keeper:=group(room,"Dispatcher's desk",Vector3(7.271,y,6.85),PI)
	install(keeper,"Stock ledger",_ledger)
	practical(keeper,Vector3(1.938,.434,.221),1.972,.861,"ffc570")
	var drawing:=group(room,"Draftsman's desk",Vector3(13.967,y,6.85),PI)
	install(drawing,"Drafting tools",_archive_tools)
	print_sheet(drawing,PLAN,Vector3(-.486,.656,-.073),Vector2(1.186,.967))
	practical(drawing,Vector3(.486,.529,.324),2.562,.979,"ffba63")

func _ledger():
	_warm_lamp(2.019,.0,.0,.752)
	volumes(-1.771,.0,-.034,12,.078,.438)
	crate(-1.013,.0,-.013,.527,.24,.316,DEEP)
	crate(-1.028,.24,-.012,.416,.181,.307,JADE)
	_paperback(-.491,.0,-.009,.414,.059,.28,ROSE)
	push(-.493,.059,.019,.117)
	_paperback(.0,.0,.0,.365,.042,.267,JADE)
	_paperback(.004,.042,.001,.361,.052,.267,BOTTLE)
	pop()
	# The ruled pages face readers at the rail.
	push(.143,.0,.0,-.123)
	for u in SIDES:
		push(.129*u,.01,.0,.0,.0,-u*.063)
		box(.0,.0,.0,.262,.019,.343,DEEP,CLOTH,.004)
		box(.0,.025,.0,.247,.04,.334,LINEN,INK,.004)
		for j in 14:
			box(.0,.046,(j-6.5)*.021,.213,.001,.002,RAIL,INK)
		for j in 5:
			box((j-2)*.048,.046,.0,.001,.001,.284,RAIL,INK)
		for j in 12:
			var len:float=.031+.012*cos(j*.837)
			box(-.095,.047,(j-6)*.021+.009,len,.001,.004,BOTTLE,INK)
			box(.092,.047,(j-6)*.021+.009,len,.001,.004,ROSE if j%5==0 else IRON,INK)
		pop()
	pop()
	post(.576,.0,-.034,.072,.166,BRONZE,BRASS,24)
	post(.576,.164,-.034,.066,.004,DEEP,BLACK,24)
	for j in 6:
		var t:float=TAU*j/6.
		pipe(Vector3(.574,.014,-.035),Vector3(.576+.105*sin(t),.236+.048*cos(t),-.035+.082*cos(t)),.009,ORANGE if j%2 else JADE,PAINT,8)
	for i in 3:
		var y:float=i*.123
		box(1.159,y+.027,-.007,.653,.052,.324,"b68a55",OAK,.005)
		for u in SIDES:
			box(1.159+.314*u,y+.069,-.007,.022,.114,.324,RAIL,BRASS,.003)
		box(1.159,y+.067,-.149,.614,.118,.046,BOTTLE,PAINT,.005)
		box(1.159,y+.076,.011,.561,.053,.276,LINEN,INK)

func _archive_tools():
	volumes(-1.604,.0,-.01,6,.069,.401)
	for u in SIDES:
		box(-.486+.622*u,.654,-.113,.038,1.028,.071,PINE,OAK,.005)
		box(-.486,.654+.499*u,-.116,1.251,.04,.073,EDGE,OAK,.006)
		box(-.486+.277*u,.127,-.114,.073,.259,.094,BRONZE,BRASS,.006)
	box(-.486,.653,-.121,1.22,1.011,.068,HIDE,OAK,.005)
	for i in 3:
		var h:=.047 if i<2 else .124
		var end:=Vector3(.0,h,.078*(i-1))
		pipe(end-.991*RIGHT,end+.118*RIGHT,.046,LINEN,INK,16)
		pipe(end-.548*RIGHT,end-.516*RIGHT,.048,JADE,PAINT,16)
	_warm_lamp(.52,.0,.0,.675)
	for i in 2:crate(1.248,.251*i,-.014,.758,.251,.328,ORANGE if i==1 else BOTTLE,i==1)
