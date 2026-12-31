extends "res://locations/joinery.gd"
## The same populated street runs past both windows. Keep the cyclist,
## planters, cast-iron seats and copper pipes outside all customer paths.
const PLANT=preload("res://assets/props/plant.glb")
const RUBBER:="241e1a"
const BASKET:="c88d56"
const NICKEL:="b5ad98"
const INK_GREEN:="135446"
const RUSSET:="925136"
const OCHRE:="bf713e"
const RIM:="dbb56e"
const STAND:="233831"

func build(room):
	var plan:Plan=room.plan
	var row:=group(room,"Threshold")
	preload("res://locations/streetside.gd").new().build(room)
	install(row,"Tall signs "+str(plan.index),_signs.bind(plan.works),Vector3(-5.49,0.,0.),PI*.5)
	prop(row,"props/plant",Vector3(-5.09,.002,2.173),.834,1.341)
	if plan.works:
		install(row,"Tram stop",_stop)
		prop(row,"props/plant",Vector3(3.54,.006,-6.639),1.321,1.079)
		prop(row,"props/plant",Vector3(-6.039,.087,-4.171),1.073,.389)
		for u in SIDES:
			install(row,"Awning fern",_cascade,Vector3(-5.996,.087,u*6.837),u*.982)
			room.contacts.contact(-5.996,.089,u*6.837,.58,.58,.593,1.784)
		install(row,"Gallery vines",_gallery)
	else:
		var cycle:=install(row,"Pine cycle",_bicycle,Vector3(-7.161,.087,3.852),-.884)
		for u in SIDES:
			var pt:Vector3=cycle.transform*Vector3(.561*u,.003,.0)
			room.contacts.contact(pt.x,pt.y,pt.z,.331,.326,.714,2.419)
		prop(row,"props/plant",Vector3(3.286,.002,-3.418),1.183,-1.379)
		install(row,"Planter bench",_stop_pine)
		for i in 3:
			var p:=Vector3(-5.816-.086*i,.088,4.521+.438*i)
			install(row,"Awning fern",_cascade,p,i*1.155)
			room.contacts.contact(p.x,.091,p.z,.517,.534,.576,1.817)
		install(row,"Window brace",_mount_bracket)
		# What the technician sees beyond the short return of the bay.
		install(row,"Side paving",_sidewalk)
	install(row,"Shelf greens",_cascade,Vector3(plan.shelf.x-1.066,2.472,plan.shelf.y+.114),-.973)
	install(row,"Shelf vines",_creeper,Vector3(plan.shelf.x-1.074,2.719,plan.shelf.y+.188),.303)

func _signs(large:bool):
	# Lettering faces the pavement, clear of the stock and live controls.
	if large:
		push(0.,3.166,-.253,PI)
		signboard(0.,.0,0.,4.701,.471,"TRAMWORKS",BOTTLE,MILK,.627)
		pop()
	else:
		push(0.,2.61,-1.536,PI)
		signboard(0.,.0,0.,3.182,.268,"PINE  &  THIRD",DEEP,MILK,.648)
		pop()
	var where:float= -3.385 if large else -3.098
	var face_depth:=.22 if large else .091
	box(where,1.514,face_depth,.341,.564,.093,"e4bc86",OAK,.007)
	signboard(where,1.773,face_depth+.046,.597,.161,"OPEN / CLOSE",DEEP,MILK,.477)
	var stop_x:float= -4.908 if large else -3.104
	if large:
		box(stop_x,1.662,.123,.815,.858,.088,BOTTLE,PAINT,.005)
		for v in SIDES:pipe(Vector3(stop_x+v*.239,2.104,.132),Vector3(stop_x+v*.239,4.116,.132),.009,GOLD,BRASS,8)
	for u in SIDES:
		var x:=u*(3.534 if large else 4.021)
		post(x,.051,-.311,.049,5.962 if large else 3.52,"5d6354",METAL,16)
		for j in 3:
			post(x,.374+j*1.22,-.311,.065,.056,BRONZE,BRASS,12)
			box(x,.403+j*1.22,-.196,.045,.044,.211,"626653",METAL)
		pipe(Vector3(x,.259,-.311),Vector3(x,.058,-.536),.061,"71634d",METAL,12)
	if large:
		# Dark corrugated canopy and open steel outriggers.
		for i in 3:
			var x:float=3.43*(i-1)
			beam(Vector3(x,5.166,-.208),Vector3(x,5.856,-1.728),.108,.125,IRON,METAL,.008)
			box(x,5.866,-1.19,.135,.154,2.074,IRON,METAL,.007)
		box(.0,6.043,-1.107,7.77,.106,2.246,"41534b",METAL,.009)
		box(.0,5.989,-2.231,7.819,.195,.117,BRONZE,BRASS,.009)
		for i in 34:
			box((i-16.5)*.226,5.961,-1.21,.064,.074,2.094,IRON,METAL)
	else:
		# Faded second-storey joinery over the canvas.
		box(.0,4.923,.061,8.429,2.911,.428,"975a43",OAK)
		box(-3.978,4.931,4.196,.456,3.141,8.276,"a47251",OAK)
		for i in 4:
			var x:float=(i-1.5)*1.93
			box(x,4.872,-.21,1.374,1.883,.163,DEEP,PAINT,.017)
			box(x,4.899,-.319,1.256,1.752,.056,"5a6253" if i!=2 else "c5824a",POLISH)
			box(x,4.828,-.371,1.298,.072,.104,DEEP,PAINT)
			box(x,4.898,-.373,.056,1.799,.109,DEEP,PAINT)
			box(x,3.958,-.278,1.511,.117,.371,BOTTLE,PAINT,.007)
		for y in [3.521,3.679,6.362]:
			box(0.,y,-.316,8.683,.135,.313,JADE,PAINT,.008)
			box(-4.238,y,4.056,.23,.135,8.714,JADE,PAINT,.008)

func _mount_bracket():
	# The card clips to the bay mullion with a pair of brass picture wires.
	for u in SIDES:
		var x:= -4.036+u*.213
		pipe(Vector3(x,1.937,4.066),Vector3(x,3.039,4.066),.005,BRONZE,BRASS,8)
	box(-4.036,1.661,4.094,.752,.807,.038,BOTTLE,PAINT,.009)

func _sidewalk():
	box(-2.648,-.118,6.846,8.719,.235,5.498,"b5afa0",STONE)
	for i in 8:
		box(-2.913,.0,4.529+i*.648,8.126,.003,.01,"736854",INK)
	for j in 4:
		post(-2.617+1.13*j,.071,7.218,.063,1.226,IRON,METAL,14)
		post(-2.617+1.13*j,1.22,7.218,.085,.114,GOLD,BRASS,16,.058)
	for i in 3:pipe(Vector3(-2.633,.384+i*.363,7.218),Vector3(.772,.384+i*.363,7.218),.028,DEEP,METAL,12)

func _stop():
	for side in SIDES:
		push(-6.227,.087,side*5.51,-PI*.5)
		_seat(1.756)
		pop()
	for i in 2:
		var x:float=-7.88-i*1.435
		box(x,.001,.0,.088,.004,14.752,"493a2d",METAL)
		box(x,.003,.0,.053,.004,14.758,"afa893",METAL)

func _stop_pine():
	push(-6.101,.087,-3.809,-PI*.5)
	_seat(1.191)
	pop()
	push(-5.999,.087,4.123,.0)
	crate(.0,.0,.0,.736,.396,.428,"915a35")
	box(0.,.411,.0,.724,.044,.414,"fad59b",OAK,.004)
	pop()

func _seat(w:float):
	for u in SIDES:
		var x:=u*(w*.5-.113)
		post(x,0.,-.14,.037,.903,IRON,METAL,12)
		post(x,0.,.171,.037,.468,IRON,METAL,12)
		box(x,.381,.019,.067,.087,.453,IRON,METAL,.005)
		hose([Vector3(x,.721,-.14),Vector3(x,.674,.147),Vector3(x,.622,.196),Vector3(x,.486,.171)],.024,BRONZE,BRASS,5,10)
	for i in 5:box(0.,.437,-.143+i*.088,w,.048,.073,"e4bb8f",OAK,.009)
	for i in 4:box(0.,.578+i*.084,-.151,w,.072,.044,"e4bb8f",OAK,.007)

func _bicycle():
	# Full-sized three-speed, kickstand, rolled steel guards and cane basket.
	var left:=Vector3(-.561,.338,0.)
	var right:=Vector3(.561,.338,0.)
	for pt in [left,right]:
		push(pt.x,pt.y,.0,.0,PI*.5)
		ring(0.,-.022,.0,.338,.038,.044,RUBBER,BLACK,48)
		ring(0.,-.017,.0,.309,.018,.035,"e6d2a7",PAINT,48)
		ring(0.,-.011,.0,.301,.021,.026,NICKEL,METAL,48)
		post(0.,-.062,.0,.031,.124,NICKEL,METAL,16)
		for i in 28:
			var t:=TAU*i/28.
			var v:float=.026 if i%2 else -.026
			pipe(Vector3(.017*sin(t),v,.017*cos(t)),Vector3(.291*sin(t+.137),.0,.291*cos(t+.137)),.0025,NICKEL,METAL,5)
		pop()
		var mud:=[]
		for j in 18:
			var angle:float=-.37+j*.218
			mud.append(pt+Vector3(.361*cos(angle),.361*sin(angle),.0))
		hose(mud,.016,INK_GREEN,METAL,1,7)
		for side in SIDES:
			pipe(pt+BACK*.037*side,mud[3 if pt==left else 14]+BACK*.037*side,.005,NICKEL,METAL,6)
	var crank:=Vector3(-.098,.286,.0)
	var tube:=Vector3(-.221,.799,.0)
	var bar:=Vector3(.446,.756,.0)
	var crown:=Vector3(.391,.895,.0)
	for u in SIDES:
		var side:=BACK*.047*u
		pipe(left+side,crank+side,.012,INK_GREEN,METAL)
		pipe(left+side,tube,.014,INK_GREEN,METAL)
		hose([right+side,Vector3(.516,.376,side.z),Vector3(.498,.591,side.z),bar+side*.136],.018,LAUREL,METAL,4,10)
		pipe(left+side,Vector3(-.584,.737,u*.102),.007,NICKEL,METAL,8)
		pipe(Vector3(-.765,.742,u*.102),Vector3(-.219,.762,u*.079),.009,NICKEL,METAL)
	for i in 5:pipe(Vector3(-.722+i*.085,.737,-.103),Vector3(-.722+i*.085,.737,.103),.005,NICKEL,METAL,6)
	pipe(crank,tube,.021,INK_GREEN,METAL)
	pipe(bar,crown,.024,LAUREL,METAL)
	pipe(tube,Vector3(-.236,.934,0.),.014,NICKEL,METAL)
	hose([tube,tube+Vector3(.089,-.108,0.),Vector3(.082,.618,.0),crown],.021,INK_GREEN,METAL,6)
	hose([crank,crank+Vector3(.148,.054,0.),bar],.027,LAUREL,METAL,7)
	hose([crown,Vector3(.365,1.064,.0),Vector3(.411,1.098,.0)],.013,NICKEL,METAL,5)
	for u in SIDES:
		hose([Vector3(.411,1.098,.0),Vector3(.414,1.092,u*.18),Vector3(.242,1.131,u*.267)],.014,NICKEL,METAL)
		pipe(Vector3(.287,1.129,u*.247),Vector3(.178,1.139,u*.297),.023,"705036",LEATHER)
	hose([Vector3(.252,1.117,.234),Vector3(.354,1.04,.183),Vector3(.444,.749,.156),Vector3(.51,.549,.083)],.005,IRON,BLACK,4)
	box(-.24,.928,.0,.191,.061,.167,HIDE,LEATHER,.027)
	box(-.153,.923,.0,.164,.049,.099,HIDE,LEATHER,.021)
	push(crank.x,crank.y,.057,.0,PI*.5)
	ring(.0,.0,.0,.094,.021,.013,"b8a382",METAL,28)
	post(.0,-.124,.0,.03,.158,NICKEL,METAL,14)
	for i in 6:
		var a:=TAU*i/6.
		pipe(Vector3.ZERO,Vector3(.081*cos(a),.006,.081*sin(a)),.006,NICKEL,METAL,6)
	pop()
	for v in SIDES:
		pipe(crank+BACK*.078*v,crank+Vector3(.061*v,.131*v,.084*v),.008,NICKEL,METAL)
		box(crank.x+.061*v,crank.y+.131*v,.134*v,.083,.022,.106,IRON,METAL,.007)
		pipe(crank+Vector3(0.,v*.088,.077),left+Vector3(0.,v*.033,.077),.006,HIDE,METAL,6)
	pipe(crank,Vector3(-.283,.0,.207),.013,NICKEL,METAL)
	for i in 12:
		var height:=.768+i*.021
		var width:=.217+i*.005
		for v in SIDES:
			box(.606,height,v*width*.633,width,.019,.016,BASKET,OAK,.004)
			box(.606+width*.5*v,height,.0,.016,.019,width*1.289,BASKET,OAK,.004)
	for j in 7:
		for v in SIDES:
			pipe(Vector3(.606+(j-3)*.031,.763,.144*v),Vector3(.606+(j-3)*.04,1.009,.179*v),.004,"855437",METAL,5)
	box(.606,.759,.0,.252,.018,.293,WALNUT,OAK,.004)
	box(.596,.895,.0,.157,.226,.239,ORANGE,PAINT,.007)

func _gallery():
	for i in 4:
		var x:float=3.953+3.453*i
		push(x,Plan.DECK,4.868,.0)
		_cascade()
		pop()
		push(x,Plan.DECK+.198,4.691,PI)
		_creeper()
		pop()

func _cascade():
	lathe(.0,.0,.0,[Vector2(.109,.0),Vector2(.137,.021),Vector2(.16,.189),Vector2(.179,.198),
		Vector2(.178,.237),Vector2(.154,.244)],RUSSET,PAINT,20)
	ring(.0,.209,.0,.179,.014,.013,OCHRE,PAINT,24)
	post(.0,.239,.0,.149,.007,"38271b",BLACK,16)
	for i in 18:
		push(.0,.244,.0,i*2.397)
		var h:float=.166+.115*cos(i*.788)
		var tip:=Vector3(.196+.055*sin(i*1.67),h*.288,-.024)
		var a:=Vector3(.086,h,.0)
		hose([Vector3.ZERO,a,tip],.0047,"869145",PAINT,3,5)
		_leaf(a,tip,.066,"6b9146" if i%3 else "90ad53",i*.21)
		pop()

func _creeper():
	for lane in 4:
		var x:float=lane*.061-.09
		var size:float=.384+.226*(1.05+sin(2.346*lane))
		var last:=Vector3(x,.0,.0)
		for i in 14:
			var t:=float(i+1)/14.
			var point:=Vector3(x+.061*sin(t*6.+lane),size*(.161-t*t),.353*sin(t*1.72))
			pipe(last,point,.0039,LAUREL,PAINT,5)
			last=point
			var spread:=.109 if i%2 else -.109
			var tip:=point+Vector3(spread,-.13,.039)
			_leaf(point,tip,.067,"879848" if (i+lane)%3==0 else "54813f",lane*.503+i*.11)

func _leaf(a:Vector3,b:Vector3,r:float,tint:String,phi:float):
	var spine:=b-a
	var stem:=spine.normalized()
	var right:=stem.cross(BACK).normalized().rotated(stem,.51*sin(phi))
	var high:=right.cross(stem)
	var m:=a+spine*.445
	var tip:=b+high*.014
	for u in SIDES:
		var inner:=a+spine*.146+right*(u*r*.561)
		var edge:=m+right*u*r
		var fold:=m+high*.041
		var c:=(edge-fold).cross(tip-fold).normalized()
		for v in SIDES:
			face(a,inner,edge,fold,c*v,tint,PAINT)
			face(edge,b,tip,fold,c*v,tint,PAINT)
