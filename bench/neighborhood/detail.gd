extends "res://bench/neighborhood/mold.gd"
## Mechanical details shared by stationary boards, lift-out parts and housings.
## Dimensions and stamped marks follow the part's local X/Z plane (centimetres).
## A folded rim returns on itself, leaving the centre free for a real socket.
func bezel(x:float,z:float,w:float,d:float,radius:float,t:float,y:float,h:float,col:String,finish:=METAL) -> void:
	if low_detail or minf(w,d)<.017 or h<=0. or t<=0.:return
	var r:=clampf(radius,.006,minf(w,d)*.499)
	var width:=minf(t,r*.95)
	var e:=minf(width*.38,h*.48)
	var rings:=[Vector3(r,0.,0.),Vector3(r,h-e,0.),Vector3(r-e,h,PI*.5),
		Vector3(r-width+e,h,PI*.5),Vector3(r-width,h-e,PI),Vector3(r-width,0.,PI)]
	_rim(_bucket(finish),Vector3(x,y,z),Vector2(w,d)*.5-Vector2.ONE*r,clampi(3+ceili(r*3.),3,9),rings,Color(col),false)

# Fine stock codes deliberately differ for the original devices. There is
# no scan target. These bars are ink on a pressure-sensitive decal.
func lot_bars(x:float,z:float,w:float,d:float,y:float,col:String,series:int) -> void:
	var b:=_bucket(INK)
	var n:=normal_frame.y.normalized()
	var c:=Color(col)
	var unit:=w/97.
	var tick:=0
	var index:=0
	while tick<96:
		var guard:=tick<3 or tick>=93
		var thick:=1 if guard else mini(1+(series*11+index*7+floori(index*index*.25))%4,93-tick)
		var u:=x-w*.5+float(tick)*unit
		var v:=u+unit*maxi(1,thick)
		var z0:=z-d*.5
		var z1:=z+d*(.5 if guard else .408)
		b.quad(frame*Vector3(u,y,z0),frame*Vector3(v,y,z0),frame*Vector3(v,y,z1),frame*Vector3(u,y,z1),n,c)
		tick+=thick+1+(1 if not guard and (index+series)%3==0 else 0)
		index+=1

# The driver engages a physical cruciform recess rather than a solid black
# plus symbol. Four rounded lobes surround a narrow sunken steel floor.
func cross_recess(x:float,z:float,y:float,r:float,metal:=STEEL) -> void:
	push(x,z,y)
	disk(0.,0.,r*.8,"252728",0.,r*.029,SOFT,24)
	band(0.,0.,r,r*.273,metal,-r*.067,r*.194,METAL,32)
	var b:=_bucket(METAL)
	var outer:=Color(metal)
	for i in 4:
		push(0.,0.,0.,i*PI*.5)
		var pts:=PackedVector3Array([Vector3(r*.127,0.,r*.127)])
		for j in 7:
			var ang:=lerpf(.163,PI*.5-.163,float(j)/6.)
			pts.append(r*.787*Vector3(cos(ang),0.,sin(ang)))
		var lift:=Vector3.UP*r*.126
		var base:=b.points.size()
		for p in pts:b.vert(frame*(p+lift),normal_frame.y.normalized(),outer)
		for j in range(1,pts.size()-1):b.tri(base,base+j,base+j+1)
		for edge in [1,7]:
			var normal:=normal_frame*(Vector3.FORWARD if edge==1 else Vector3.LEFT)
			var q:=pts[0] if edge==1 else pts[edge]
			var v:=pts[edge] if edge==1 else pts[0]
			var c:=outer.darkened(.31)
			b.quad(frame*q,frame*v,frame*(v+lift),frame*(q+lift),normal.normalized(),c)
		pop()
	pop()

func latch_ears(w:float,y:float,col:String) -> void:
	for u in [-1.,1.]:
		slab(u*(w*.5+.034),.045,.167,.67,"797975",y,.204,.061,METAL)
		slab(u*(w*.5-.014),-.011,.165,.736,col,y+.127,.199,.049)
		slab(u*(w*.5+.018),-.191,.117,.19,"c28f54",y+.315,.026,.037,METAL)

func spring_contact(x:float,z:float,y:float,span:float,col:String) -> void:
	push(x,z,y)
	slab(0.,0.,span,.432,"b7874e",.0,.046,.009,METAL)
	slab(0.,.127,.76*span,.134,col,.026,.045,.017,METAL)
	slab(0.,-.14,.76*span,.158,col,.021,.063,.017,METAL)
	pop()

func crown_connector(w:float,occupied:bool,col:String) -> void:
	var n:=clampi(roundi(w/.169),3,48)
	var pitch:=(w-.188)/float(n)
	for i in n:
		var x:=(i-(n-1)*.5)*pitch
		slab(x,-.415,pitch*.59,.143,"96948d",.006,.075,0.,METAL)
		slab(x,-.401,pitch*.43,.138,SILVER,.073,.045,0.,METAL)
		if not occupied:spring_contact(x,.063,.134,pitch*.55,"eed196")
	slab(0.,0.,w+.146,.777,col,0.,.141,.056)
	slab(0.,.038,w-.061,.526,"211d18",.111,.044,.047,SOFT)
	slab(0.,-.28,w-.051,.193,col,.121,.158,.045)
	slab(0.,-.261,w-.181,.043,"a2987d",.279,.014,.018,SOFT)
	slab(0.,.333,w+.036,.119,col,.112,.126,.036)
	latch_ears(w,.003,col)
	if occupied:
		slab(0.,.117,w-.12,.611,"245b87",.192,.181,.045)
		slab(0.,.336,w-.188,.047,"6eadca",.372,.023,.016,INK)
		for u in [-1.,1.]:
			slab(u*(w*.5-.16),.095,.047,.334,"a6d7dd",.373,.023,0.,INK)
	else:
		for side in [-1.,1.]:
			slab(side*(w*.5-.136),.191,.085,.21,"b99a5e",.201,.033,0.,METAL)

func engraved_tab(x:float,z:float,w:float,d:float,y:float,r:float,col:String) -> void:
	slab(x,z,w,d,col,y,.037,r,RESIN)
	bezel(x,z,w+.008,d+.008,r,.052,y+.021,.032,"214f6a",RESIN)
	for u in [-1.,1.]:
		slab(x+(w*.5-.153)*u,z,.056,d*.67,"96deea",y+.038,.012,.006,INK)

# The two dry-cell bays have spring contacts at opposite ends. The carrier
# is intentionally shallow on the Y-axis in this dollhouse section model.
func dry_pair(w:float,d:float) -> void:
	slab(0.,0.,w,d,"202327",0.,.14,.18,SOFT)
	bezel(0.,0.,w,d,.16,.085,.075,.264,"393d3f",RESIN)
	for row in 2:
		var gap:=d*.215
		var end:=w*.373
		push(0.,(row-.5)*d*.468,.094,PI*row)
		# Printed sleeves on cylindrical cells, held by the elastomer cradle.
		push(0.,0.,.115,0.,0.,PI*.5,Vector3(.147,1.,gap*.926))
		disk(0.,0.,1.,"405557",-end,end*2.,RESIN,28)
		disk(0.,0.,1.005,"d99841",-end,.61,METAL,28)
		for j in 3:disk(0.,0.,1.009,"d1bf86",-end+.637+j*.071,.034,INK,26)
		disk(0.,0.,.94,SILVER,end-.03,.142,METAL,24)
		disk(0.,0.,.92,SILVER,-end-.102,.111,METAL,26)
		disk(0.,0.,.46,BRASS,-end-.219,.125,METAL,20)
		pop()
		for i in 5:
			slab(-end-.102-(i+1)*.079,0.,.042,gap*(.817+i*.151),STEEL,.047,.179,.017,METAL)
		slab(end+.25,0.,.121,gap*1.2,"e1b961",.047,.155,.051,METAL)
		var ink:="f4e1be"
		# A single readable line follows the crown rather than clipping through it.
		mark(.0,0.,.275,"AA     •     1.5 V",minf(gap*.428,.221),ink)
		for u in [-1.,1.]:slab((end-.296)*u,0.,.166,.031,ink,.263,.014,0.,INK)
		slab(end-.296,0.,.033,.164,ink,.263,.014,0.,INK)
		pop()

func cell_stamp(w:float,d:float,capacity:String) -> void:
	var lot:=int(roundf(w*75+d*10.))
	var long_cell:=d>w*1.6
	var row:=w>15.
	var u:=minf(w,d*1.9)
	var h:=u*.047
	var ink:="dbdad0"
	var print_color:="a6acac"
	var x:=-w*(.237 if row else .135)
	var z:=-d*(.092 if not long_cell else .146)
	var area:=minf(w*.52,10.7)
	slab(x,z,area,d*.531,"252b30",.369,.022,.099,SOFT)
	slab(x,z-.026*d,area*.838,.016,print_color,.391,.009,0.,INK)
	mark(x,z-d*.125,.405,capacity,h*1.28,ink)
	mark(x,z+d*.068,.405,"LI-ION   /   CELL  B",h*(.60 if row else .481),print_color)
	mark(x,z+d*.156,.405,"PACK    %04d     +  −"%lot,h*(.56 if row else .456),print_color)
	var bx:=w*(.326 if row else .289)
	var bz:=-.015*d
	var bw:=w*(.159 if row else .212)
	var bd:=minf(d*.167,bw*.633)
	lot_bars(bx,bz,bw,bd,.39,"babeb4",lot)
	mark(bx,bz+bd*.628,.404,"P %06d"%(lot*317+4),bw*.09,ink)
	# Three raised fold seams are visible on the laptop pouch.
	if row:
		for i in 3:
			var sx:=w*.038+i*w*.067
			slab(sx,0.,.118,d*.879,"24282b",.369,.017,.035,SOFT)
			slab(sx+.043,0.,.019,d*.87,"656866",.387,.006,0.,INK)
	if long_cell:
		for u1 in [-1.,1.]:
			var location1:float=d*.408*u1
			slab(0.,location1,w*.782,.176,"292e30",.373,.022,.047,SOFT)
			for i in 9:
				slab((-4+i)*w*.076,location1,.036,.11,"535657",.393,.006,0.,INK)
		mark(-w*.13,.135*d,.394,"KEEP   FLAT",h*.652,print_color)
		for i in 3:slab(w*.191,.132*d+.086*(i-1),w*.18,.034,"aa9d6c",.383,.01,0.,INK)
	# Stamped index arrow opposite the welded tab.
	if w>=5.:
		var px:=-w*.329
		var pz:=d*.323
		for sign_x in [-1.,1.]:line(px,pz-.111,px+.137*sign_x,pz+.093,.029,print_color,.386,.01)
		slab(px,pz+.093,.273,.032,print_color,.386,.01,0.,INK)
		for i in 4:slab(px+.299+i*.16,pz-.022,.069,.151,"b3814d",.386,.008,0.,METAL)

func pack(w:float,d:float,capacity:String) -> void:
	if capacity.contains("AA"):
		dry_pair(w,d)
		return
	slab(0.,0.,w,d,"939698",0.,.225,.197,METAL)
	slab(0.,0.,w-.092,d-.071,"191d1f",.139,.183,.156,SOFT)
	slab(0.,0.,w-.159,d-.149,"363a3f",.261,.119,.129,SOFT,.066)
	bezel(0.,0.,w-.215,d-.208,.114,.049,.337,.047,"494f52",RESIN)
	for i in 2:
		var side:=1. if i else -1.
		slab(side*(w*.5-.043),0.,.065,d*(.72 if not i else .51),"c18949" if not i else "676d6c",.216,.122,.021,METAL)
		for j in 13:
			slab((j-6)*w*.059,side*(d*.5-.152),.047,.053,"6c7475",.37,.016,0.,METAL)
	cell_stamp(w,d,capacity)


# Twist and sweep vary along each blade. Thickness and tip clearance keep the
# profile readable edge-on, including the live graphics and cooling tests.
func turbine(r:float,blades:int) -> void:
	var b:=_bucket(RESIN)
	var finish:=Color("3b4148")
	var lip:=Color("697078")
	var foot:=Color("232a33")
	for i in blades:
		var base:=TAU*i/blades
		var top:=PackedVector3Array()
		for j in 9:
			var t:=j/8.
			var sweep:=base+.732*t-.132*t*t
			var span:=TAU*(.406+.363*sin(1.944*t))/blades
			for k in 4:
				var q:=float(k)/3.
				var theta:=sweep+q*span
				var radius:=r*(.292+.619*t)-pow(t,6.)*.069*r*absf(q-.459)
				var lift:=.203+.093*t+.098*sin(PI*q)+(.5-q)*(.106+.136*t)
				top.append(Vector3(cos(theta)*radius,lift,sin(theta)*radius))
		for j in 8:
			for k in 3:
				var a:=j*4+k
				var p:=top[a]
				var q:=top[a+4]
				var s:=top[a+1]
				var t:=top[a+5]
				var n:=(normal_frame*((s-p).cross(q-p)+(t-q).cross(t-s))).normalized()
				var tone:=finish.lerp(foot,.11+.19*k)
				b.quad(frame*p,frame*q,frame*t,frame*s,n,tone)
				var rise:=Vector3.UP*.045
				b.quad(frame*(q-rise),frame*(p-rise),frame*(s-rise),frame*(t-rise),-n,foot)
				if k==0:
					var edge:=((q-p).cross(Vector3.UP)).normalized()
					b.quad(frame*p,frame*(p-rise),frame*(q-rise),frame*q,-(normal_frame*edge).normalized(),lip)
				if k==2:
					var edge:=(t-s).cross(Vector3.UP).normalized()
					b.quad(frame*t,frame*(t-rise),frame*(s-rise),frame*s,(normal_frame*edge).normalized(),foot)
				if j==7:
					var edge:=(q-t).cross(Vector3.UP).normalized()
					b.quad(frame*q,frame*(q-rise),frame*(t-rise),frame*t,(normal_frame*edge).normalized(),lip)

func plug_pair(x:float,z:float,w:float,d:float,y:float,col:String,rotation:=0.) -> void:
	push(x,z,y,rotation)
	# Insulated relief ring, wire sheath, two crimps at the rear shoulder.
	slab(0.,0.,w,d,col,.0,.252,.091)
	bezel(.0,.0,w,d,.092,.047,.231,.042,"dcd8c3",RESIN)
	for sign_x in [-1.,1.]:
		var px:float=w*.191*sign_x
		slab(px,-d*.179,w*.257,d*.282,"534732",.24,.029,.057,SOFT)
		slab(px,-d*.183,w*.187,d*.207,"a7926a",.268,.022,.047,METAL)
		slab(px,.319*d,w*.314,.187,col,.239,.079,.034)
	slab(.0,d*.047,w*.537,d*.235,"9c957c",.241,.069,.047,METAL)
	slab(.0,d*.059,w*.462,d*.222,col,.303,.058,.037)
	pop()

func module_ink(width:float,z:float,y:float) -> void:
	# Stenciled package identifiers, index dimples, bypass capacitors and
	# the etched fan-out close to the contacts. These stay on the moving bank.
	for i in 4:
		var x:=-3.091+i*2.078
		disk(x-.599,z-.652,.068,"a4a18d",y-.001,.014,INK,12)
		for j in 3:
			var u:=x-.571+j*.172
			slab(u,z+.655,.108,.092,"5e5e55",y,.012,0.,INK)
		mark(x,z-.187,y+.023,"M  8B%02d"%(37+i),.154,"bfbdac")
		mark(x,z+.129,y+.023,"86  21",.084,"90917e")
		if i!=3:
			for j in 4:
				var u:=x+1.032
				var v:=z-.629+j*.384
				slab(u,v,.139,.228,STEEL,y-.194,.064,.02,METAL)
				slab(u,v,.135,.144,"bc986a",y-.135,.057,.013,RESIN)
		for j in 5:
			var u:=x+(j-2)*.282
			slab(u,z+.944,.113,.063,"b68542",y-.205,.02,0.,METAL)
			line(u,z-.842,u-(j-2)*.029,z-1.194,.023,"718e63",y-.21,.013,INK)
	for side in [-1.,1.]:
		slab(side*(width*.5-.171),z-.483,.093,.509,"c99d61",y-.195,.018,0.,METAL)

