extends "res://specialists/front.gd"
## Return freight from a civilian research mission. Bellows, iris control,
## measured flux, wheel detents and wing tilt all occupy the actual instrument.
const ALLOY:="c4c5c0"
const DARK:="28313a"
const MLI:="be8d3c"
const FILM:="dda850"
const THERMAL:="b18445"
const BLANK:="1b2630"
const OXIDE:="826743"
const IVORY:="ebe6d5"
const EYE:=Vector3(-1.725,.0,-.41)
const SUN_AXIS:=5.158
const SUN_W:=4.111
const BLUE_CELL:="223e73"
var stars:Array[MeshInstance3D]=[]
var wings:Array[Node3D]=[]
var iridescent:Array[StandardMaterial3D]=[]
var rays:Array[Node3D]=[]
var pigments:Array[StandardMaterial3D]=[]
var glint:StandardMaterial3D

func _fabricate():
	match id:
		"iris":_camera()
		"halo":_samples()
		"sun":_array()

func _metal_sheet(b:Batch,a:Vector3,d:Vector3,c:Vector3,col:Color):
	var index:=b.points.size()
	var n:Vector3=(c-a).cross(d-a).normalized()
	b.vert(frame*a,normal_frame*n,col)
	b.vert(frame*d,normal_frame*n,col)
	b.vert(frame*c,normal_frame*n,col)
	b.tri(index,index+1,index+2)

func _foil(x:float,z:float,w:float,d:float,y:float,tone:=FILM):
	# Small creases break specular highlights into real planar folds. The
	# boundary remains continuous with the braided edging around each sheet.
	slab(x,z,w+.071,d+.071,OXIDE,y,.069,.069,METAL)
	var rows:=maxi(2,roundi(d/.344))
	var columns:=maxi(2,roundi(w/.354))
	var pts:=PackedVector3Array()
	var b:=_bucket(METAL)
	for row_id in range(rows+1):
		for col_id in range(columns+1):
			var edge:=row_id==0 or row_id==rows or col_id==0 or col_id==columns
			var h:=.042 if edge else .046+absf(sin(col_id*10.377+row_id*.913+z+x))*.134
			var dx:=.0 if edge else sin(row_id*.415+col_id*2.665)*.107
			var dz:=.0 if edge else cos(row_id*.917-col_id*.836)*.092
			pts.append(Vector3(x-w*.5+w*col_id/columns+dx,y+.057+h,z-d*.5+d*row_id/rows+dz))
	for row_id in rows:
		for col_id in columns:
			var a:=row_id*(columns+1)+col_id
			var btm:=a+columns+1
			var pigment:=Color(tone).darkened(.052*(.5+.5*sin(row_id+col_id*12.831)))
			_metal_sheet(b,pts[a],pts[a+1],pts[btm+1],pigment)
			_metal_sheet(b,pts[a],pts[btm+1],pts[btm],pigment)
	for side:int in [-1,1]:
		slab(x+side*w*.5,z,.071,d+.09,"946937",y+.075,.09,.027,METAL)
		slab(x,z+side*d*.5,w+.09,.071,"b59356",y+.075,.09,.027,METAL)
		for k in 3:disk(x+side*w*.466,z+(k-1)*d*.415,.061,STEEL,y+.174,.039,METAL,12)

func _port(x:float,z:float,y:float,r:float):
	disk(x,z,r,BLANK,y,.116,SOFT)
	disk(x,z,r*.881,STEEL,y+.11,.22,METAL)
	disk(x,z,r*.714,BLACK,y+.322,.068,SOFT)
	band(x,z,r*.768,.064,ALLOY,y+.388,.083,METAL)
	for j in 6:
		var at:=ray(j*TAU/6.,r*.46)
		disk(x+at.x,z+at.y,.061,BRASS,y+.394,.103,METAL,12)
	disk(x,z,.068,BRASS,y+.394,.121,METAL,12)

func _camera():
	box(19.771,15.29,1.318,ALLOY,DARK,"99855e",STEEL)
	for side:int in [-1,1]:
		_foil(-1.641,side*6.418,13.673,1.128,.009)
		_foil(8.499,side*3.096,.755,5.896,.014)
	_foil(-8.557,.0,1.093,11.571,.016)
	for side:int in [-1,1]:
		for edge:int in [-1,1]:
			slab(side*8.716,edge*6.233,.937,.941,ALLOY,.023,.421,.191,METAL)
			pin(side*8.716,edge*6.233,.427,.226,.251,DARK)
	slab(6.121,.0,3.399,11.639,"111a21",.0,.192,.381,SOFT)
	slab(6.121,.0,3.161,11.396,"505a5f",.169,.106,.297,METAL)
	mark(6.126,-4.933,.288,"I R I S",.503,CREAM)
	_port(5.399,-3.517,.28,.562)
	_port(6.857,-3.517,.28,.562)
	grille(6.113,-1.861,.274,2.242,5,.228,BLACK,"717875")
	mark(6.122,-.637,.289,"FLUX",.285,PALE)
	display(Vector3(6.117,.276,.298),2.906,1.265,AQUA)
	mark(6.117,1.556,.292,"COUNTS",.321,PALE)
	disk(6.121,3.632,1.293,BLANK,.278,.189,SOFT,36)
	for j in 22:
		var pt:=ray(j*TAU/22.,.981)
		disk(6.121+pt.x,3.632+pt.y,.077,DULL,.459,.049,METAL,12)
	for k in 3:
		var v:=ray(k*TAU/3.,.59)
		disk(6.121+v.x,3.632+v.y,.157,"296b77",.481,.104,GLASS)
	bake(deck,"DetectorBus")
	push(EYE.x,EYE.z,.0)
	disk(0.,0.,5.44,"161f26",.013,.228,SOFT,88)
	band(.0,.0,5.477,.307,ALLOY,.232,.177,METAL,72)
	band(.0,.0,5.271,.601,DARK,.414,.172,METAL,72)
	ruler(.0,.0,.585,4.922,-1.336,1.336,32,16,PALE,.296,.044)
	for i in 3:
		var pt:=ray((i-1)*1.336,5.538)
		var w:=1.041 if i==2 else .802
		slab(pt.x,pt.y,w,.684,OXIDE,.417,.116,.122,METAL)
		slab(pt.x,pt.y,w-.067,.621,BLACK,.528,.101,.119,SOFT)
		mark(pt.x,pt.y,.641,str(K.input(id,i)),.41,PALE)
	for i in 19:
		var t:=TAU*(i+.5)/19.
		var pos:=ray(t,5.323)
		pin(pos.x,pos.y,.422,.098,t,DULL)
	disk(.0,.0,4.676,BLACK,.215,.38,METAL,80)
	disk(.0,.0,4.459,"111722",.563,.181,GLASS,80)
	band(.0,.0,4.187,.216,"967448",.698,.126,METAL,72)
	disk(.0,.0,3.933,"132232",.714,.083,GLASS,72)
	pill(.0,.0,3.61,3.61,"113a46",.737,.147,GLASS,72)
	band(.0,.0,3.682,.084,DARK,.864,.114,METAL,72)
	slab(.0,5.513,2.021,.689,OXIDE,.423,.128,.151,METAL)
	slab(.0,5.513,1.933,.614,BLACK,.546,.081,.126,SOFT)
	mark(.0,5.513,.639,"Ø   mm",.354,PALE)
	pop()
	bake(deck,"Lens")
	band(.0,.0,4.902,.626,BLACK,.0,.534,SOFT,76)
	band(.0,.0,4.676,.123,ALLOY,.51,.088,METAL,76)
	for j in 72:
		var t:=TAU*j/72.
		radial(.0,.0,.523,4.306,4.856,t,.171,DARK,METAL,.106)
	radial(.0,.0,.63,4.256,4.907,.0,.147,AMBER,LAMP)
	keep("Wheel",EYE+Vector3.UP*.581)
	register_wheel(EYE+Vector3.UP*1.237,4.701,1.336)
	for i in 12:
		push(.0,.0,.0,-i*TAU/12.)
		slab(.0,.0,2.363,1.018,"383f45" if i%2 else "232932",.0,.077,.427,METAL)
		slab(.0,.0,2.098,.119,"545355",.068,.037,.056,METAL)
		pop()
		keep("Blade"+str(i))
	# Stars are real pinpoints in the baffled aperture. Their brightness
	# depends on the simulated photon count, independent of the wheel.
	for i in 5:
		var light:=StandardMaterial3D.new()
		light.albedo_color=Color("9dd4ff")
		light.emission_enabled=true
		light.emission=Color("a3ddff")
		light.roughness=.12
		for j in 11:
			var r:=sqrt((j*5.+i+.5)/55.)*2.76
			var p:=ray((j*5+i)*2.391,r)
			disk(p.x,p.y,.068-.009*i,PALE,.0,.021,LAMP,12)
		var obj:=keep("Stars"+str(i),EYE+Vector3.UP*.901)
		obj.material_override=light
		stars.append(obj)
		pigments.append(light)
	disk(.0,.0,.124,ICE,.0,.027,LAMP,28)
	for j in 4:radial(.0,.0,.027,.118,.326,j*PI*.5,.017,PALE,LAMP)
	keep("GuideStar",EYE+Vector3.UP*.935)

func _samples():
	round_case(8.91,ALLOY,"374149",MLI)
	disk(.0,.0,7.967,BLACK,.03,.196,SOFT,80)
	band(.0,.0,7.973,.414,MLI,.204,.146,METAL,72)
	band(.0,.0,7.419,.537,DARK,.223,.127,METAL,72)
	ruler(.0,.0,.346,7.017,-PI,PI,72,6,PALE,.333,.042)
	for i in 12:
		var t:=i*TAU/12.
		var pt:=ray(t,7.768)
		pin(pt.x,pt.y,.363,.132,t,STEEL)
	for i in 6:
		var at:=ray(-i*TAU/6.,6.725)
		mark(at.x,at.y,.377,str(i*60),.352,PALE)
	for theta in [-.126,.126]:
		radial(.0,.0,.386,6.673,7.746,theta,.093,AMBER,LAMP)
	slab(0.,6.766,4.377,1.877,BLACK,.289,.264,.491,SOFT)
	mark(.0,-7.947,.441,"H A L O",.324,CREAM)
	display(Vector3(.0,.569,6.717),3.866,1.206,AQUA)
	bake(deck,"IndexPlate")
	disk(.0,.0,6.308,"979790",0.,.328,METAL,72)
	band(.0,.0,6.288,.241,BLANK,.317,.151,METAL,72)
	disk(.0,.0,5.975,"343e47",.314,.114,METAL,72)
	for j in 6:
		var t:=j*TAU/6.
		var u:=ray(t,4.486)
		push(u.x,u.y,.427,-t)
		disk(.0,.0,1.441,BLACK,.0,.237,SOFT,36)
		disk(.0,.0,1.311,ALLOY,.211,.106,METAL,36)
		band(.0,.0,1.289,.218,"a4814f",.307,.273,METAL,36)
		disk(.0,.0,1.092,BLANK,.319,.221,GLASS,36)
		pill(.0,.0,.917,.917,["674232","858071","487375","895833","826e89","957668"][j],.551,.192,GLASS,32)
		for z in 5:
			var v:=ray(z*TAU/5.,.46)
			pill(v.x,v.y,.18+.081*sin(j+z),.199,"e7cca1",.653,.117,METAL,12)
		for i in 4:
			var q:=ray((i+.5)*PI*.5,1.219)
			pin(q.x,q.y,.565,.073,t,STEEL)
		pop()
		var label_at:=ray(t+.52,4.482)
		disk(label_at.x,label_at.y,.472,DARK,.427,.222,RESIN,24)
		mark(label_at.x,label_at.y,.659,str(j*60),.279,PALE,-t)
	radial(.0,.0,.948,5.911,6.299,.0,.132,AMBER,LAMP)
	keep("Carousel",Vector3.UP*.372)
	disk(.0,.0,2.868,DARK,.673,.422,METAL,56)
	disk(.0,.0,2.733,BLACK,1.077,.091,SOFT,56)
	band(.0,.0,2.741,.119,ALLOY,1.137,.132,METAL,56)
	mark(.0,1.746,1.184,"INDEX",.33,PALE)
	mark(.0,2.184,1.184,"°",.283,DULL)
	bake(deck,"FixedHub")
	switch_knob(Vector3(.0,1.17,.0),1.142,AMBER,1.149)


func _array():
	box(14.93,15.285,1.121,STEEL,DARK,"b89958",ALLOY)
	for side:int in [-1,1]:
		_foil(3.581*side,-.379,1.558,12.021,.044)
		_foil(5.741*side,-.035,2.011,12.661,.017)
		for j in 4:
			var z:float=-4.858+j*3.24
			slab(side*4.845,z,.689,1.693,ALLOY,.023,.192,.107,METAL)
			push(side*SUN_AXIS,z,.374,.0,PI*.5)
			disk(.0,.0,.252,GUN,-.783,1.56,METAL)
			band(.0,.0,.302,.057,MLI,-.751,.238,METAL,24)
			band(.0,.0,.302,.057,MLI,.477,.238,METAL,24)
			pop()
			pin(side*4.632,z,.201,.151,.611,BRASS)
		wire([Vector3(side*4.977,.173,-4.937),Vector3(side*4.376,.336,-5.873),
			Vector3(side*3.196,.357,-5.887),Vector3(side*2.44,.449,-4.8)],.123,"b2b3a1",METAL,7)
		_port(side*1.589,-4.713,.269,.636)
	slab(0.,-1.754,5.324,9.74,BLACK,-.009,.274,.518,SOFT)
	slab(.0,-1.762,5.119,9.532,"4d5558",.251,.168,.477,METAL)
	mark(.0,-5.839,.426,"S O L S T I C E",.373,PALE)
	for side:int in [-1,1]:pin(2.139*side,-5.792,.436,.141,.154)
	slab(.0,-2.742,4.503,1.216,BLACK,.421,.179,.231,SOFT)
	for i in 10:
		slab(-1.816+i*.402,-2.733,.301,.752,"35504d",.595,.054,.048,GLASS)
	mark(.0,-1.501,.453,"ARRAY   •   OUTPUT",.324,PALE)
	display(Vector3(.0,.428,-.313),4.229,1.485,AQUA)
	grille(0.,1.759,.419,4.223,6,.303,BLACK,"676964")
	mark(.0,3.809,.017,"DEPLOY   /   °",.387,PALE)
	bake(deck,"HingeBus")
	track(Vector3(-2.218,.024,5.055),Vector3(2.218,.024,5.055),1.259,"eebd56")
	motion="wing"
	for side:int in [-1,1]:
		var wing:=branch("West" if side<0 else "East",Vector3(SUN_AXIS*side,.379,.0))
		wings.append(wing)
		var cx:=side*(SUN_W*.5+.125)
		slab(cx,0.,SUN_W,11.914,ALLOY,-.108,.258,.199,METAL)
		slab(cx,0.,SUN_W-.369,11.628,"182537",.127,.077,.137,METAL)
		for row_id in 12:
			for col in 4:
				var x:float=cx+(col-1.5)*.902
				var z:float=(row_id-5.5)*.937
				var color:String=["283e70","1b395b","1c426d"][(row_id+col)%3]
				slab(x,z,.864,.901,color,.189,.039,.067,GLASS)
				for j in 6:
					slab(x-.359+j*.143,z,.012,.81,"6583a2",.226,.011,0.,METAL)
				slab(x,z,.827,.027,"cfab6d",.235,.017,.008,METAL)
		for corner:int in [-1,1]:
			for tip:int in [-1,1]:
				pin(cx+corner*(SUN_W*.5-.112),5.794*tip,.153,.084,.716)
		for j in 4:
			slab(side*.193,-4.844+j*3.24,.47,.914,MLI,-.126,.343,.112,METAL)
		bake(wing,"Laminates")
	for i in 10:
		slab(-1.816+i*.402,-2.733,.294,.734,AMBER if i>7 else AQUA,.649,.029,.042,LAMP)
		rays.append(keep("Output"+str(i)))

func _response(_dt:float):
	match id:
		"iris":
			var aperture:=1.459+dial*.819
			for j in 12:
				rig["Blade"+str(j)].position=EYE+polar(TAU*j/12.,aperture,.979+j*.006)
			for j in stars.size():
				var power:=clampf((watched*.039-j+.68)*.379,0.,1.)
				pigments[j].emission_energy_multiplier=power*1.24
				pigments[j].albedo_color=Color("173544").lerp(Color("c6d7e8"),power)
			rig.GuideStar.scale=Vector3.ONE*(.531+watched*.00463)
		"halo":
			rig.Carousel.rotation.y=deg_to_rad(watched)
		"sun":
			rig.Lever.position=spot(dial)-Vector3.UP*.406
			for j in 2:
				var side:=j*2-1
				wings[j].rotation.z=side*deg_to_rad(59.4-29.7*dial)
			for i in rays.size():rays[i].visible=watched>=(i+.5)*9.

