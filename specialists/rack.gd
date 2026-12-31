extends "res://specialists/fabrication.gd"
## Field, orbital and contact instruments use different service structures.
## All geometry is authored in rear-facing service coordinates. Slot centres
## drive the harness, docks, active contacts, reader mount and camera together.
const K=preload("res://specialists/instruments.gd")
const C=preload("res://specialists/catalog.gd")
const SEAT_Y:=1.334
var id:=""
var panel:Node3D
var rear:Node3D
var latch:Node3D
var ground:Node3D
var grade:=0
var dark:=""
var trim:=""
var bevel:=""
var bezel:=""
var gold:=""
var stock:=METAL
var circular:=false
var radius:=6.732
var cols:Array[Vector3]=[]
var catches:Array[Node3D]=[]
var flags:Array[Node3D]=[]
var clips:Array[Node3D]=[]
var spots:Array[Vector3]=[]
var serial:=0

static func centers(kind:String)->Array[Vector3]:
	var layout:Array[Vector3]=[]
	# The order corresponds to the actual front-side assemblies. Looking
	# from below reverses the depth axis, never the printed contact labels.
	match kind:
		"gust":layout=[Vector3(-2.15,0.,-2.626),Vector3(.0,.0,2.61),Vector3(2.15,.0,-2.626)]
		"pen":layout=[Vector3(2.15,0.,-2.626),Vector3(.0,.0,2.61),Vector3(-2.15,.0,-2.626)]
		"level":layout=[Vector3(.0,.0,2.634),Vector3(-2.12,.0,-2.577),Vector3(2.12,.0,-2.577)]
		"iris":layout=[Vector3(.0,.0,-2.911),Vector3(2.162,.0,2.198),Vector3(-2.162,.0,2.198)]
		"halo":layout=[Vector3(-2.142,.0,2.352),Vector3(.0,.0,-2.875),Vector3(2.142,.0,2.352)]
		"sun":layout=[Vector3(2.136,.0,2.317),Vector3(-2.136,.0,2.317),Vector3(.0,.0,-2.878)]
		"whorl":layout=[Vector3(.0,.0,-2.735),Vector3(-2.697,.0,2.552),Vector3(2.697,.0,2.552)]
		"reef":layout=[Vector3(-2.697,.0,-2.552),Vector3(2.697,.0,-2.552),Vector3(.0,.0,2.735)]
		"atlas":layout=[Vector3(-2.619,.0,2.566),Vector3(2.619,.0,2.566),Vector3(.0,.0,-2.751)]
		"beacon":layout=[Vector3(-2.546,.0,-2.606),Vector3(.0,.0,2.781),Vector3(2.546,.0,-2.606)]
	for item in layout.size():layout[item].y=SEAT_Y
	return layout

func build(housing,seed_value:int):
	id=housing.s.id
	grade=K.tier(id)
	tiny=housing.tiny
	printed=housing.printed
	pearl=grade==4
	stock=GLASS if pearl else METAL
	serial=seed_value
	circular=id not in ["gust","pen"]
	radius=6.772 if not pearl else 7.328
	rear=housing.rear
	panel=housing.panel
	dark=["","","2c3632","202b36","232738"][grade]
	trim=["","","675f46","736143","624b68"][grade]
	bezel=["","","7f765d","e6c36e","e7d5b2"][grade]
	bevel=["","","b69a64","cb8d40","ba8b87"][grade]
	gold=["","","d1b479","e0b35b","97d9dc"][grade]
	cols=centers(id)
	_lower()
	_slots()
	if grade==2:_field()
	elif grade==3:_orbit()
	else:_contact()
	_lid()
	_locks()
	housing.spots=spots
	housing.clips=clips
	housing.sockets=flags
	housing.jumps=catches

func _lower():
	if circular:
		disk(0.,0.,radius+.319,dark,1.027,.181,METAL,72)
		disk(0.,0.,radius+.24,trim,1.193,.071,METAL,72)
		disk(0.,0.,radius+.19,dark,1.253,.057,LAMINATE,72)
		band(0.,0.,radius+.242,.382,bevel,1.247,.902,stock,72)
		band(0.,0.,radius+.209,.329,dark,2.113,.288,SOFT,72)
		band(0.,0.,radius+.148,.174,bezel,2.392,.043,stock,72)
		for i in 32:
			var pt:=ray((i+.5)*TAU/32.,radius)
			disk(pt.x,pt.y,.057,BLACK,2.399,.041,SOFT,12)
	else:
		slab(0.,0.,16.609,11.706,BLACK,1.029,.204,.686,SOFT)
		slab(0.,0.,16.34,11.54,trim,1.212,.079,.573,METAL)
		slab(0.,0.,16.149,11.388,dark,1.283,.036,.491,LAMINATE)
		for sx:int in [-1,1]:
			slab(sx*7.903,0.,.586,11.419,trim,1.275,.98,.264,METAL)
			slab(sx*7.903,0.,.481,11.306,BLACK,2.239,.197,.222,SOFT)
			slab(0.,sx*5.506,15.621,.478,"70664f",1.274,.998,.186,METAL)
			slab(0.,sx*5.506,15.609,.391,BLACK,2.239,.197,.189,SOFT)
			slab(0.,sx*5.506,15.292,.114,bevel,2.413,.023,.047,METAL)
	bake(rear,"ServiceFrame")

func _slots():
	for i in 3:
		var pos:=cols[i]
		push(pos.x,pos.z,1.305)
		slab(0.,0.,3.872,4.73,BLACK,.0,.03,.21,SOFT)
		for side:int in [-1,1]:
			slab(side*1.884,.0,.147,4.388,trim,.0,.389,.071,METAL)
			for row:int in [-1,1]:
				slab(side*1.886,row*1.747,.235,.684,bevel,.34,.439,.11,METAL)
				pin(side*1.885,row*1.778,.791,.071,side*.56,bezel)
			slab(side*1.416,2.284,.668,.275,BLACK,.018,.557,.08,SOFT)
			pin(1.416*side,2.269,.559,.114,.67,bevel)
		slab(.0,.0,3.357,4.135,"223330",.017,.026,.18,LAMINATE)
		for j in 13:
			var dx:float=(j-6)*.164
			line(dx,-1.847,dx,1.716,.033,trim,.041)
		contact_edge(.0,1.958,.046,13,.161)
		# Spring contacts mate at the actual top-side tail, never behind a
		# blank piece of loose artwork. The strain relief covers the loom.
		slab(.0,-2.325,2.686,.376,BLACK,.016,.916,.109,RESIN)
		contact_edge(.0,-2.235,.939,13,.161)
		mark(.0,.04,.073,K.CODES[i],.557,PALE)
		pop()
		bake(rear,"Socket"+str(i))
		if pearl:
			slab(.0,.0,1.833,.472,DEEP,.0,.114,.21,SOFT)
			slab(.0,.0,1.752,.421,PALE,.1,.107,.19,GLASS)
			for j in i+1:disk(.0+(j-i*.5)*.219,.0,.066,GUN,.206,.028,INK,12)
		else:
			slab(.0,.0,1.927,.457,"261d1b",.0,.129,.196,SOFT)
			slab(.0,.0,1.797,.417,FIX if grade==2 else "bc8438",.106,.101,.161,RESIN)
			for j in 7:slab((j-3)*.179,0.,.054,.256,"3a3026",.201,.038,.017,INK)
		catches.append(bake(rear,"Catch"+str(i),pos+Vector3(0.,.786,2.274)))
		slab(.0,.0,2.673,.086,AMBER,0,.065,.037,LAMP)
		flags.append(bake(rear,"Flag"+str(i),pos+Vector3(0.,.924,-2.28)))


func _field():
	# Pressure couplings occupy the lower shoulders. The two pickups on the
	# upper side tie into their own flexible lead, with no cross-card traces.
	for side:int in [-1,1]:
		var x:float=4.915*side
		var z:float=1.632
		disk(x,z,1.191,BLACK,1.314,.133,SOFT,36)
		disk(x,z,1.129,"767467",1.428,.221,METAL,40)
		disk(x,z,1.043,"433f2f",1.643,.178,METAL,36)
		if id=="level":
			for j in 5:
				band(x,z,.959-.161*j,.121,bevel,1.794,.091+.053*j,METAL,32)
			pin(x,z,1.948,.188,.716,DULL)
		elif id=="gust":
			band(x,z,.961,.145,bezel,1.816,.126,METAL)
			disk(x,z,.741,"242c27",1.793,.194,SOFT,32)
			disk(x,z,.541,DULL,1.982,.164,METAL,32)
			for i in 6:
				var pt:=ray(i*TAU/6.,.646)
				disk(x+pt.x,z+pt.y,.097,BRASS,1.893,.16,METAL,16)
			pin(x,z,2.147,.214,1.2,BRASS)
		else:
			knurl(x,z,1.811,.864,.352,trim,"ada281",METAL,28)
			pin(x,z,2.182,.298,1.43,"af8057")
		for j in 2:
			var r:float=(1.003+j*.39)*side
			wire([Vector3(x+side*(.036+j*.209),1.776,z+.2),
				Vector3(x-r*.602,1.583,z+1.071),Vector3(side*(3.23-j*.281),1.621,z+1.796-j*.224),
				Vector3(side*1.977,1.609,2.934+j*.287)],.078,"ae6136" if j else BLACK,SOFT,6)
		slab(2.206*side,3.091,.511,.731,"1d2727",1.477,.361,.109,RESIN)
		contact_edge(2.212*side,3.123,1.833,3,.127)
		var port_x:float=4.752*side
		slab(port_x,-2.132,.976,3.225,"263c33",1.318,.118,.087,LAMINATE)
		for j in 6:
			var v:float=-3.366+j*.443
			resistor(port_x,v,1.437,.416,["393d39","825834","977450"][(j+1)%3])
			through(port_x+.367*side,v,1.454,.061,BRASS)
		for i in 2:
			var rx:float=4.184*side
			wire([Vector3(rx,1.572,-2.764+i*.3),Vector3(port_x,1.602,-2.472+i*.32),
				Vector3(5.764*side,1.554,-1.708+i*.453),Vector3(x+side*.181*i,1.77,z-.994)],.061,"8c4032" if i else BLACK,SOFT,5)
			slab(rx,-2.764+i*.3,.393,.263,bezel,1.421,.306,.066,METAL)
		if not circular:
			var x2:float=6.912*side
			slab(x2,-.011,.91,8.872,"1e2623",1.322,.097,.207,SOFT)
			for j in 8:
				var z2:float=-3.776+j*1.09
				slab(x2,z2,.817,.953,"647261",1.397,.09,.098,LAMINATE)
				disk(x2,z2,.337,BLACK,1.484,.199,SOFT)
				disk(x2,z2,.263,STEEL,1.678,.086,METAL)
				radial(x2,z2,1.761,-.193,.193,j*.418,.071,BLACK)
			slab(5.663*side,4.281,2.79,1.629,dark,1.316,.221,.281,LAMINATE)
			chip(5.637*side,4.227,1.541,.828,1.232,7)
			vias(5.627*side-.914,4.921,1.554,9)
	# A bridge across the steel rear panel is the mechanical datum.
	slab(.0,.099,3.509,.19,"969174",1.324,.156,.039,METAL)
	bake(rear,"PressureLines")

func _orbit():
	for side:int in [-1,1]:
		var x:float=side*4.614
		var z:float=-1.464
		slab(x,z,1.769,3.249,"222b31",1.318,.27,.244,METAL)
		slab(x,z,1.577,3.081,"907651",1.572,.117,.211,METAL)
		slab(x,z,1.307,2.941,"213f4a",1.682,.111,.156,LAMINATE)
		if id=="sun":
			for i in 7:
				slab(x,z-1.23+i*.407,.936,.361,"30436a",1.793,.106,.049,GLASS)
				slab(x,z-1.23+i*.407,.42,.053,BRASS,1.882,.033,.014,METAL)
		elif id=="halo":
			for i in 3:
				var z1:float=z-.946+i*.953
				disk(x,z1,.433,"c7c3b1",1.779,.19,METAL)
				disk(x,z1,.331,INDIGO,1.956,.134,GLASS)
				pin(x,z1,2.076,.113,i*.441,BRASS)
		else:
			chip(x,z,1.799,.74,1.388,8)
			for j in 2:
				contact_edge(x,z+(-1. if j==0 else 1.)*1.081,1.794,6)
		for j in 8:
			radial(x,z,1.789,-.331,.331,j*.02,.027,STEEL)
		# Bent gold flex jumps between the detector and the instrument rail.
		ribbon([Vector3(x,1.905,z-1.362),Vector3(x-.511*side,1.968,-3.594),
			Vector3(3.18*side,1.554,-3.871),Vector3(2.368*side,1.976,-4.512),
			Vector3(side*1.892,1.761,-4.784)],.521,"c08c41",7)
		slab(side*2.076,-4.801,.388,.723,"d1c598",1.428,.374,.078,RESIN)
		for j in 2:
			var z2:float=-1.582+j*.816
			slab(2.518*side,z2,1.038,.407,"bc8d4e",1.364,.161,.104,METAL)
			resistor(2.681*side,z2,1.512,.316,BLACK)
		grille(2.708*side,-2.718,1.34,1.061,5,.18,"0e161b","b78e55")
		for j in 2:
			var dx:float=side*(5.912-.244*j)
			wire([Vector3(x+side*.713,1.629,z),Vector3(dx,1.581,-.674),
				Vector3(dx-.171*side,1.538,1.86),Vector3(side*4.492,1.764,2.424+j*.282)],.104,"be8a3b" if j else "abafa3",METAL,6)
			slab(4.313*side,2.417+j*.292,.388,.261,"665d4e",1.333,.596,.071,METAL)
		vias(2.197*side-.881,5.178,1.327,8)
	bake(rear,"InstrumentBus")

func _contact():
	var reverse:=id in ["whorl","atlas"]
	var sign_z:=1. if reverse else -1.
	for side:int in [-1,1]:
		var x:float=4.593*side
		var z:float=-2.014*sign_z
		for i in 3:
			var radius_l:float=1.512-.327*i
			band(x,z,radius_l,.167,["f3d09b","d8c7ca","8ab5c5"][i],1.431+i*.108,.137,GLASS,48)
			band(x,z,radius_l-.196,.039,bezel,1.418+i*.108,.116,METAL,48)
		pill(x,z,.534,.534,ROSE,1.799,.347,GLASS,36)
		disk(x,z,.126,ICE,2.141,.047,LAMP,20)
		for i in 7:
			var a:=TAU*(i+.22)/7.
			var pos:=ray(a,1.379)
			disk(x+pos.x,z+pos.y,.075,"171b31",1.599,.064,INK,14)
			if (i+serial)%3==0:disk(x+pos.x,z+pos.y,.053,ICE,1.66,.03,LAMP,12)
		for j in 3:
			var shift:float=.217*j
			wire([Vector3(side*1.992,1.789,sign_z*(-4.2+shift)),
				Vector3(side*(2.798+shift),1.622,sign_z*(-4.743+shift)),
				Vector3(side*4.191,1.497,sign_z*(-4.581+shift)),
				Vector3(side*(4.781+shift),1.562,z-sign_z*1.268)],.076,["cea38c","90d2dd","8887b5"][j],GLASS,7)
			wire([Vector3(x+.531*side,1.558,z+sign_z*1.114),
				Vector3(side*(6.172-shift),1.523,-.344*sign_z),
				Vector3(side*(6.026-shift),1.633,1.581*sign_z),
				Vector3(side*4.639,1.617,sign_z*(2.273+shift))],.081,"d4c9b6" if j else ICE,GLASS if j else LAMP,6)
		for i in 5:
			var d:float=(.363+i*.992)*sign_z
			var w:float=.27-.031*i
			pill(.503*side,d,w,w,"dfcbaf",1.394,.237,GLASS,20)
			disk(.503*side,d,w*.342,ICE,1.61,.044,LAMP,14)
	arc(0.,0.,1.363,radius-.554,.0,TAU,.047,ROSE,GLASS,.129,.036)
	bake(rear,"Returns")


func _lid():
	var mark_id:=str(grade)+"."+str(serial)
	if circular:
		disk(.0,.0,radius+.124,BLACK,0.,.137,SOFT,80)
		disk(.0,.0,radius+.094,trim,.116,.194,stock,80,radius-.066)
		disk(.0,.0,radius-.139,dark,.293,.098,METAL,76)
		band(.0,.0,radius-.284,.089,bezel,.388,.057,stock,76)
		band(.0,.0,radius-.49,.031,bevel,.391,.042,METAL,76)
		for i in 72:
			var a:float=TAU*i/72.
			radial(.0,.0,.396,radius-.626,radius-.423,a,.043 if i%6==0 else .016,bevel,METAL)
	else:
		slab(.0,.0,16.313,11.466,BLACK,.0,.123,.514,SOFT)
		slab(.0,.0,16.16,11.333,bezel,.117,.129,.459,METAL)
		slab(.0,.0,16.043,11.193,dark,.247,.134,.397,METAL)
		for side:int in [-1,1]:
			for j in 4:
				grille(side*4.833,-3.543+j*2.298,.382,2.462,7,.252,BLACK,"656d5f")
			slab(side*2.915,.0,.37,9.743,"465246",.362,.126,.164,METAL)
			slab(side*2.915,.0,.181,9.268,"786e53",.486,.045,.079,METAL)
	if grade==2:
		slab(0.,-1.522,4.681,4.128,BLACK,.386,.097,.379,SOFT)
		slab(0.,-1.522,4.457,3.919,"ad9c7b",.463,.074,.257,METAL)
		mark(0.,-2.827,.552,"SURVEY   /   "+mark_id,.327,"302922")
		mark(0.,-2.132,.553,"FIELD  SERVICE",.242,"363221")
		for j in 23:
			slab(-1.636+j*.149,-1.294,.044+.069*absf(sin(j*.927)),.728,"3e3730",.553,.027,0.,INK)
		mark(0.,-.398,.556,"R E T I R E D",.397,"733f2f")
		for side:int in [-1,1]:
			for e:int in [-1,1]:pin(side*1.982,-1.538+e*1.693,.541,.118,.203,BRASS)
		if circular:
			for side:int in [-1,1]:
				var x:float=side*3.636
				grille(x,-.986,.395,1.551,11,.238,BLACK,"565d4e")
				for j in 3:pin(x,1.112+j*.721,.399,.185,.63,STEEL)
	elif grade==3:
		for i in 6:
			var turn:=i*TAU/6.
			var point:=ray(turn,3.324)
			push(point.x,point.y,.397,-turn)
			slab(.0,.0,2.783,2.698,"5c523c",.0,.081,.214,METAL)
			slab(.0,.0,2.598,2.523,"c7943b",.076,.053,.154,METAL)
			for j in 6:
				var nx:float=-1.104+j*.438
				push(nx,.0,.126,.0,.0,(-.144 if j%2 else .144))
				slab(.0,.0,.443,2.151,"b98937",.0,.06,.027,METAL)
				pop()
			slab(.0,.0,.079,2.198,BLACK,.193,.048,.016,INK)
			slab(.0,.0,2.262,.117,"e4c280",.213,.038,.016,METAL)
			pop()
		disk(0.,.0,2.15,BLACK,.396,.133,SOFT,48)
		disk(0.,.0,2.026,"78868c",.52,.138,METAL,48)
		disk(.0,.0,1.893,"243240",.646,.081,METAL,48)
		mark(.0,-.614,.744,"ORBITAL",.397,PALE)
		mark(.0,.064,.749,mark_id,.381,PALE)
		for j in 8:
			var t:=ray(TAU*j/8.,1.837)
			pin(t.x,t.y,.73,.124,j*.021,STEEL)
	else:
		var lobes:int={"whorl":6,"reef":9,"atlas":5,"beacon":12}[id]
		for i in lobes:
			var angle_i:=TAU*i/lobes
			var point:=ray(angle_i,3.264)
			push(point.x,point.y,.395,-angle_i)
			var w:=minf(1.41,7.12/lobes)
			pill(.0,.0,w,2.889,PALE,.161,.228,GLASS,28)
			pill(.0,-.263,w*.633,2.38,dark,.368,.118,METAL,24)
			slab(.0,-.486,.046,3.541,bevel,.491,.027,.02,METAL)
			for j in 4:
				disk(.0,-2.036+j*.592,.098-j*.013,ICE,.491,.06,LAMP,16)
			pop()
		band(.0,.0,2.414,.232,PALE,.72,.119,GLASS,52)
		disk(.0,.0,2.259,DEEP,.728,.079,METAL,56)
		for j in 4:
			band(.0,.0,1.87-j*.382,.163,"d0d4c9",.806+j*.024,.101,GLASS,52)
		pill(.0,.0,.525,.525,ROSE,.951,.227,GLASS)
	bake(panel,"FieldHatch")
	if pearl:
		band(.0,.0,.884,.257,PALE,.0,.146,GLASS,42)
		disk(.0,.0,.662,INDIGO,.037,.089,METAL,36)
		arc(0.,.0,.157,.481,.49,5.78,.098,ICE,LAMP)
		disk(.0,-.461,.101,ROSE,.145,.042,LAMP,18)
	else:
		slab(.0,.0,2.376,1.978,BLACK,.0,.096,.471,SOFT)
		slab(.0,.0,2.187,1.811,FIX,.079,.19,.406,RESIN)
		for j in 5:slab(.0,-.526+j*.262,1.387,.105,"813e2e",.266,.054,.042,SOFT)
		mark(.0,.184,.334,"GRIP",.342,WHITE)
		line(-.241,-.183,.0,-.412,.064,PALE,.336)
		line(.0,-.412,.241,-.183,.064,PALE,.336)
	latch=bake(panel,"HatchGrip",handle()-Vector3.UP*.321)

func handle()->Vector3:
	return Vector3(.0,1.239 if pearl else (.989 if grade==3 else .724),2.512)

func _locks():
	var n:=C.lock_count(id)
	if circular:
		for j in n:
			var a:float=TAU*j/n+(.0 if n==3 else PI*.25 if n==4 else PI*.5)
			var pos:=polar(a,radius-.958,.796 if pearl else .648)
			spots.append(pos)
	else:
		if n==2:spots=[Vector3(-6.994,.662,.0),Vector3(6.994,.662,.0)]
		else:spots=[Vector3(-6.971,.662,-3.673),Vector3(6.971,.662,-3.673),Vector3(.0,.662,4.387)]
	for spot in spots:
		disk(spot.x,spot.z,.532,BLACK,.366,spot.y-.448,SOFT,32)
		band(spot.x,spot.z,.519,.074,bezel,spot.y-.149,.122,stock,36)
		arc(spot.x,spot.z,spot.y-.143,.564,-PI*.5,.0,.054,gold)
		radial(spot.x,spot.z,spot.y-.129,.485,.609,-PI*.5,.092,gold)
		radial(spot.x,spot.z,spot.y-.129,.485,.609,.0,.092,gold)
		bake(panel,"Collar"+str(clips.size()))
		disk(.0,.0,.421,PALE if pearl else STEEL,-.126,.174,stock,32)
		disk(.0,.0,.339,"394448",.046,.053,METAL,30)
		slab(.0,.0,.137,.62,BLACK,.092,.048,.066,SOFT)
		disk(.0,-.252,.073,ICE if pearl else AQUA,.131,.044,LAMP,16)
		clips.append(bake(panel,"Keeper"+str(clips.size()),spot))

func deploy(t:float,roof:float):
	# A deep hatch comes to rest on edge just above the opposite end of the
	# housing. The grip stays within reach throughout the reverse movement.
	var d:=radius if circular else 5.733
	var a:=deg_to_rad(67.)*smoothstep(.0,1.,t)
	panel.rotation.x=a
	panel.position=Vector3(.0,roof+d*sin(a)+.311*sin(t*PI),-(5.384+d*cos(a))*t)

