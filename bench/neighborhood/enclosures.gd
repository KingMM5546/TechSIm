extends "res://bench/neighborhood/shell_finish.gd"
## The same split line, rim molding and fastener map are used on the counter,
## on the mat, and on the separate service panel parked beside it.
# Side, service panel, trim, corner radius, clearance for face controls, lid depth.
const CASE := {
	"radio":["af522c","e88b43","f8d692",1.14,.87,.36],
	"mouse":["3c5261","e1dac6","499496",2.12,1.52,.39],
	"router":["324052","e6e0cf","e3a55b",1.24,.18,.37],
	"player":["354e76","46618d","f4a13e",.85,.37,.38],
	"camera":["272c31","494f51","c7c2b4",.78,2.72,.39],
	"keyboard":["355649","65836b","dec89f",.86,1.17,.39],
	"speaker":["194f51","2c7676","dda252",4.92,.66,.4],
	"reader":["93452c","ba6041","eeb775",1.07,.28,.25],
	"phone":["263b50","45647d","76b5c8",1.18,.13,.24],
	"tablet":["937c9a","c3afc4","734f6c",1.09,.16,.24],
	"arcade":["a52e36","d94e49","ffb950",1.62,.78,.32],
	"handheld":["302c46","4e4968","74c2a0",2.56,.74,.33],
	"synth":["773f2e","d2c8b6","b9573c",.67,1.2,.33],
	"laptop":["37444e","63707b","a9b4b5",.96,.13,.32],
	"mini":["965534","d4cbb1","5a4130",1.49,.16,.38],
	"gpu":["24282f","394151","df8242",.66,.27,.36]
}

static func lid_depth(kind:String) -> float:
	return CASE[kind][5]

static func deck(kind:String) -> float:
	var h:float = Devices.HEIGHT[kind]
	var control:float = CASE[kind][4]
	var gap:float = h-lid_depth(kind)-control
	return h-lid_depth(kind)-minf(1.85,gap*.69)

static func lift(kind:String) -> float:
	return (Devices.HEIGHT[kind]-lid_depth(kind)-deck(kind)-.056)/1.61

func _outline(kind:String,w:float,d:float,r:float,col:String,y:float,h:float,finish:int) -> void:
	if kind=="mouse":
		push(0.,0.,y,0.,0.,0.,Vector3(w*.5,1.,d*.5))
		disk(0.,0.,1.,col,0.,h,finish,60)
		pop()
	else:
		slab(0.,0.,w,d,col,y,h,r,finish,.053)

func draw_body(kind:String) -> void:
	var spec:Array = CASE[kind]
	var e:Vector2 = Devices.EXTENT[kind]
	var h:float = Devices.HEIGHT[kind]
	var y:float = spec[4]
	var top := h-lid_depth(kind)
	var radius:float = spec[3]
	var base := deck(kind)
	var color:String = spec[0]
	var finish := METAL if kind in ["phone","tablet","laptop","gpu","camera"] else RESIN
	var shoulder := minf(.22,(base-y)*.27)
	_outline(kind,2.*e.x,2.*e.y,radius,color,y,base-y,finish)
	_outline(kind,2.*e.x+.032,2.*e.y+.032,radius,spec[2],y+shoulder*.39,shoulder*.49,METAL)
	var wall := top-base
	var inlay := minf(.30,radius*.47)
	if kind=="mouse":
		push(0.,0.,base-.05,0.,0.,0.,Vector3(e.x,1.,e.y))
		var profile := [Vector3(1.,0.,0.),Vector3(1.,wall-.079,0.),Vector3(.994,wall,PI*.5),
			Vector3(.94,wall,PI*.5),Vector3(.934,wall-.069,PI),Vector3(.934,0.,PI)]
		_rim(_bucket(finish),Vector3.ZERO,Vector2.ZERO,60,profile,Color(color),false)
		pop()
	else:
		var profile := [Vector3(radius,0.,0.),Vector3(radius,wall-.063,0.),Vector3(radius-.05,wall,PI*.5),
			Vector3(radius-inlay+.05,wall,PI*.5),Vector3(radius-inlay,wall-.049,PI),Vector3(radius-inlay,0.,PI)]
		_rim(_bucket(finish),Vector3(0.,base-.035,0.),e-Vector2.ONE*radius,
			clampi(4+ceili(radius*3.),4,11),profile,Color(color),false)
	# A proud rubber parting strip and rolled stop on the open rim.
	if kind!="mouse":
		var cutline:="263539" if kind not in ["player","gpu","phone","tablet","laptop","camera"] else "151e26"
		bezel(0.,0.,e.x*2.+.018,e.y*2.+.018,radius+.009,.047,top-.151,.116,cutline,SOFT)
		bezel(0.,0.,e.x*2.-.114,e.y*2.-.114,radius-.057,.066,top-.066,.043,Color(color).lightened(.137).to_html(false),finish)
	_keepers(kind,top,color)
	var studs:Vector3 = Devices.SCREWS[kind]
	for x in [-studs.x,studs.x]:
		for z in [studs.y,studs.z]:
			disk(x,z,.475,color,base-.024,wall-.064,RESIN,24,.445)
			band(x,z,.366,.088,Color(color).lightened(.104).to_html(false),top-.122,.073,RESIN,26)
			disk(x,z,.295,BRASS,top-.106,.075,METAL,24)
			band(x,z,.251,.069,"dfb669",top-.044,.028,METAL,24)
			disk(x,z,.161,VOID,top-.034,.022,SOFT,18)
	# I/O faces share the long edges of the case, and stay with the lower shell.
	var cy := (y+top)*.5
	var port_h := minf(.58,(top-y)*.44)
	push(0.,e.y-.015,cy,0.,PI*.5)
	match kind:
		"router":
			_network_bank()
		"gpu":
			# The actual output panel is on the left edge with the I/O cans.
			slots(0.,0.,32,.654,1.56,.33,.021,VOID)
		"keyboard","synth","laptop","mini":
			for i in 2:
				var x:float=-e.x*.57+i*2.039
				bezel(x,0.,1.835,port_h+.366,.197,.087,.008,.059,"202a2f",SOFT)
				port(x,0.,0.,1.46,port_h,BLUE if i==0 else RUBBER)
			slots(e.x*.37,0.,9,.268,port_h,.108,.021)
		"mouse":
			pass
		_:
			port(0.,0.,0.,1.128,port_h*.757)
			if kind in ["phone","tablet","handheld"]:
				for u in [-1.,1.]:
					slots(1.96*u,0.,5,.212,port_h*.68,.104,.024)
			elif kind in ["radio","player","arcade","speaker"]:
				bezel(0.,0.,1.69,.911,.253,.103,.009,.079,"242429",SOFT)
	pop()
	if kind in ["keyboard","laptop","synth","mini","gpu","router","phone","tablet"]:
		for side in [-1.,1.]:
			push(side*e.x,0.,cy,side*PI*.5,PI*.5)
			if kind in ["tablet","phone"]:
				for joint in [-1.,1.]:
					slab(joint*(e.y-1.928),0.,.152,top-y-.215,"717987",.003,.018,0.,SOFT)
			elif kind=="gpu":
				_expansion_bracket(side)
			elif kind=="synth":
				# Small-batch end cheeks protect the exposed key bed.
				slab(0.,0.,14.574,2.006,"60372a",.001,.108,.364,RESIN)
				bezel(0.,0.,14.298,1.78,.301,.057,.105,.038,"b37249")
				for i in 3:slab(0.,-.29+.29*i,12.981,.059,"412827",.111,.016,.0,SOFT)
			else:
				slots(0.,0.,19,e.y*.071,port_h*1.31,.099,.022)
			pop()

func _network_bank():
	# Match the four individual connector shields on the Harbor mainboard.
	slab(-2.003,0.,12.106,2.226,"252a31",.004,.062,.248,SOFT)
	for i in 4:
		var x:float=-6.651+i*3.099
		var clip:="408985" if i==0 else "d4a052"
		slab(x,0.,2.453,1.972,clip,.051,.067,.151)
		bezel(x,0.,2.441,1.967,.151,.071,.106,.047,"b7b8ac")
		slab(x,-.157,2.062,1.218,VOID,.108,.033,.092,SOFT)
		slab(x,.544,.94,.38,VOID,.109,.034,.073,SOFT)
		for pin in 8:
			slab(x+(pin-3.5)*.204,-.481,.071,.493,"d09247",.141,.025,0.,METAL)
		for u in [-1.,1.]:
			slab(x+.803*u,.633,.269,.176,"2c4843",.119,.035,.038,GLASS)
		mark(x,-1.338,.042,"WAN" if not i else str(i),.319,"eae5d1")
	slots(7.11,.0,8,.314,1.214,.123,.025,"151c25")

func _expansion_bracket(side:float):
	if side>0.:
		# Service harness used by the live test fixture.
		slab(.0,.0,2.964,1.691,"131923",.009,.137,.137,SOFT)
		bezel(.0,.0,2.852,1.604,.128,.092,.127,.055,"555e63")
		for i in 4:
			for z in [-.307,.307]:
				slab((i-1.5)*.633,z,.482,.464,"373c41",.126,.05,.094)
				slab((i-1.5)*.633,z,.181,.16,"b89263",.171,.026,.0,METAL)
		for u in [-1.,1.]:slots(u*3.888,0.,10,.33,1.117,.187,.03,VOID)
		return
	slab(0.,0.,11.986,3.638,"8c9398",.004,.074,.133,METAL)
	slots(0.,-.907,32,.318,1.146,.164,.079,"252934")
	for i in 4:
		var u:float=-3.243+i*2.197
		bezel(u,.664,1.976,1.145,.126,.094,.071,.074,"42464a")
		slab(u,.664,1.749,.908,VOID,.077,.062,.074,SOFT)
		slab(u,.733,1.367,.254,"36383b",.129,.042,.052)
		for j in 10:
			slab(u+(j-4.5)*.124,.632,.064,.092,"d4b67b",.169,.025,.0,METAL)

func draw_lid(kind:String) -> void:
	var spec:Array = CASE[kind]
	var e:Vector2 = Devices.EXTENT[kind]
	var color:String = spec[1]
	var accent:String = spec[2]
	var radius:float = spec[3]
	var d := lid_depth(kind)
	var finish := METAL if kind in ["phone","tablet","laptop","gpu","camera"] else RESIN
	_outline(kind,2.*e.x-.08,2.*e.y-.08,radius-.026,"171d23",-d-.06,.123,SOFT)
	_rolled_lid(kind,e-Vector2.ONE*.023,radius,d,color,finish)
	var studs:Vector3 = Devices.SCREWS[kind]
	for x in [-studs.x,studs.x]:
		for z in [studs.y,studs.z]:
			_collar(x,z,spec[0],finish==METAL)
	match kind:
		"radio":
			battery_cover(-3.712,1.91,7.98,4.23,.001,"d57a39",accent)
			mark(-3.712,.488,.143,"2 × AA",.319,"7c361c")
			_panel_slots(-3.61,-2.592,18,.443,2.089,.171,.001,"713323","d27736","422a20")
			# Cast circular recess and a rolled, perforated speaker screen.
			disk(5.34,-1.06,2.921,"98481f",.002,.063,SOFT,52)
			band(5.34,-1.06,2.887,.137,"eaa65a",.05,.064,METAL,48)
			disk(5.34,-1.06,2.748,"c3703a",.062,.037,RESIN,48)
			dot_grid(5.34,-1.06,14,16,.376,.114,.105,"4d2e21",2.497)
			serial(5.34,3.15,.014,5.6,kind,true)
			for u in [-1.,1.]:
				_rubber_shoe(u*9.512,0.,4.388,.471,.006,.137,"613a29",true)
		"mouse":
			for u in [-1.,1.]:
				_notch_foot(0.,u*5.37,3.391,.82,.004,"efeee8")
			# Centre the optical window over the real tracking package.
			push(-1.024,.731)
			slab(0.,0.,2.573,2.797,"928c76",.004,.044,.758,SOFT)
			slab(0.,0.,2.412,2.663,spec[0],.035,.076,.688)
			bezel(0.,0.,1.967,2.292,.639,.088,.108,.056,"738789")
			slab(0.,0.,1.798,2.151,VOID,.103,.053,.514,GLASS)
			disk(0.,0.,.668,"301b1b",.14,.058,GLASS,30)
			band(0.,0.,.571,.057,"96746d",.198,.046,METAL,30)
			disk(0.,0.,.496,"622322",.188,.047,GLASS,28)
			disk(0.,0.,.313,"2c1319",.227,.033,GLASS,22)
			disk(-.128,-.087,.098,"f3935b",.26,.016,GLASS,14)
			pop()
			slab(1.362,.731,.809,1.567,VOID,.006,.066,.33,SOFT)
			slab(1.362,.43,.64,.823,accent,.07,.159,.218)
			for i in 3:slab(1.362,.231+.18*i,.463,.064,"87bcae",.225,.047,.026)
			mark(.0,-1.978,.029,Devices.MODEL[kind],.461,spec[0])
			mark(.0,2.851,.029,"2.4   GHz",.258,spec[0])
			lot_bars(2.495,.648,.672,1.076,.025,"534e45",19)
		"router":
			for i in 2:
				_panel_slots(0.,-4.29+8.58*i,38,.42,2.049,.179,.001,"b2ad9d","d5d0bd","373a3d")
			serial(0.,-.659,.024,8.96,kind,true)
			for i in 4:
				var x:float=-1.043+i*.691
				disk(x,1.686,.217,"6c6a5d",.002,.023,SOFT,18)
				disk(x,1.686,.151,accent,.019,.028,METAL,16)
			# Slotted wall-mount eyes, one at either side of the rating plate.
			for u in [-1.,1.]:
				var x:float=5.671*u
				_rubber_shoe(7.621*u,0.,4.736,1.434,.004,.141,RUBBER,true)
				slab(x,0.,.86,2.054,"c3bda9",.001,.034,.423)
				slab(x,-.287,.258,1.063,"343734",.035,.024,.073,SOFT)
				disk(x,.371,.332,"303534",.048,.019,SOFT,24)
		"player":
			battery_cover(0.,3.638,8.96,3.325,.012,"3c547c",accent)
			disk(0.,-1.966,3.261,"283750",.012,.042,SOFT,40)
			disk(0.,-1.966,3.135,"435473",.041,.053,RESIN,48)
			band(0.,-1.966,2.969,.117,accent,.084,.069,METAL,48)
			_register(0.,-1.966,2.749,.099,48,"9babc3")
			for i in 16:
				push(0.,-1.966,.097,i*TAU/16.)
				slab(0.,-2.082,.166,.596,VOID,0.,.018,.065,INK)
				pop()
			disk(0.,-1.966,1.537,"2f405d",.089,.042,SOFT,36)
			band(0.,-1.966,1.464,.045,"819090",.129,.024,METAL,36)
			mark(0.,-2.228,.137,"K7",.97,CREAM)
			mark(0.,-1.278,.139,"STEREO",.247,accent)
			mark(0.,-5.988,.028,"L O O P",.389,CREAM)
			for u in [-1.,1.]:
				_rubber_shoe(4.324*u,-1.766,3.897,.54,.005,.109,"253445",true)
		"camera":
			slab(-1.347,0.,8.917,6.447,"292e32",.003,.096,.354,SOFT)
			bezel(-1.347,0.,8.766,6.39,.328,.078,.095,.074,"858680")
			slab(-1.347,0.,8.63,6.22,"151a20",.005,.148,.29,SOFT)
			slab(-1.347,0.,8.223,5.786,"242f36",.148,.051,.12,GLASS)
			reflection(-1.347,0.,8.17,5.73,.204,"394953","2e3c43")
			slab(4.85,0.,3.221,6.047,"22272a",.002,.029,1.309,SOFT)
			disk(4.965,.456,1.502,"7a7c76",.027,.061,METAL,44)
			cross_pad(4.965,.456,1.452,.089)
			for i in 2:
				band(4.07+i*1.42,-2.19,.546,.119,"999d95",.028,.086,METAL,28)
				key(4.07+i*1.42,-2.19,.393,.026,VERMILION if i else STEEL)
			for i in 9:slab(-6.54,-1.776+i*.448,.619,.188,"242a2e",.003,.094,.092,SOFT)
			mark(4.712,2.561,.055,"MENU",.265,CREAM)
			mark(-1.347,3.838,.031,"ORIOLE    C3",.37,CREAM)
		"keyboard":
			for u in [-1.,1.]:
				slab(11.951*u,-4.48,3.767,2.005,VOID,.008,.041,.221,SOFT)
				bezel(11.951*u,-4.48,3.734,1.997,.213,.082,.026,.055,"435746")
				slab(11.951*u,-4.48,3.441,1.782,"2c4242",.049,.105,.152,SOFT)
				slots(11.951*u,-4.289,3,.211,2.899,.096,.157,VOID,true)
				for j in [-1.,1.]:slab(11.951*u+j*1.136,-5.12,.658,.298,"939986",.145,.066,.119,METAL)
				_rubber_shoe(11.951*u,4.51,3.444,.805,.011,.17,"2c3d38")
			slab(0.,-1.01,11.751,2.326,"4e6858",.001,.054,.314,SOFT)
			bezel(0.,-1.01,11.499,2.119,.201,.068,.05,.041,"bda677")
			mark(0.,-1.01,.064,"A S T E R     /     6 5",.91,accent)
			serial(0.,2.065,.023,6.984,kind,true)
			for u in [-1.,1.]:
				bezel(10.574*u,0.,4.116,2.039,.331,.054,.006,.039,"3e5549",RESIN)
				dot_grid(10.574*u,0.,8,4,.431,.119,.03,"20362a")
		"speaker":
			for u in [-1.,1.]:
				var center:float=5.261*u
				disk(center,0.,3.965,"183e41",.003,.088,SOFT,52)
				band(center,0.,3.898,.171,"539595",.067,.139,RESIN,52)
				band(center,0.,3.719,.116,accent,.079,.101,METAL,52)
				disk(center,0.,3.521,"1a5354",.077,.082,METAL,48,3.462)
				dot_grid(center,0.,17,19,.406,.143,.167,"0c2729",3.26)
			push(0.,0.,.014,PI*.5)
			slab(0.,0.,6.159,1.591,"21595b",.004,.046,.411,SOFT)
			bezel(0.,0.,6.013,1.492,.367,.059,.044,.042,"977452")
			mark(0.,0.,.062,"FERRY  S8",.563,CREAM)
			pop()
		"reader":
			# Wrapped cover and stitched hinge with a two-piece folio seam.
			slab(0.,0.,13.364,18.971,color,.0,.013,.822,SOFT)
			bezel(0.,0.,13.373,18.981,.827,.069,.008,.037,"9d5034",SOFT)
			slab(-4.845,0.,.192,16.161,"964b31",.012,.036,.092,SOFT)
			for x in [-5.11,-4.611]:
				push(x,0.,.014,PI*.5)
				_broken_lines(0.,0.,15.887,.002,48,"e2a264")
				pop()
			push(.478,.0,.006)
			for i in 7:
				var dy := i*.296
				line(-3.599,-1.373+dy,0.,.182+dy,.113,"874022",.012)
				line(0.,.182+dy,3.599,-1.373+dy,.113,"874022",.012)
				line(-3.599,-1.337+dy,0.,.218+dy,.085,accent,.024)
				line(0.,.218+dy,3.599,-1.337+dy,.085,accent,.024)
			mark(0.,3.514,.031,"L  E  A  F",.71,WHITE)
			serial(0.,6.957,.016,4.816,kind,true)
			pop()
		"phone":
			bezel(0.,0.,8.639,15.643,.991,.049,.0,.035,"6c8298")
			# Pair of raised lens covers share the camera board centres.
			slab(-1.341,-4.861,4.066,3.397,"16202b",.004,.115,1.013,SOFT)
			bezel(-1.341,-4.861,4.019,3.352,.986,.062,.093,.059,"8396a4")
			slab(-1.341,-4.861,3.881,3.223,"253747",.008,.167,.917,METAL)
			for x in [-2.193,-.489]:lens(x,-5.354,.17,.708)
			disk(-.489,-4.052,.362,"817968",.179,.045,METAL,24)
			disk(-.489,-4.052,.294,"f8e7bf",.208,.039,GLASS,24)
			disk(-.489,-4.052,.181,"d7b072",.247,.018,GLASS,20)
			disk(-2.193,-4.052,.146,VOID,.178,.049,SOFT,18)
			band(-2.193,-4.052,.151,.024,"586977",.213,.023,METAL,16)
			mark(0.,1.055,.02,"M I C A",.504,"b1cadb")
			mark(0.,5.416,.02,"P4     /     128 GB",.256,SILVER)
			lot_bars(0.,5.975,1.942,.215,.016,"89a0af",21)
		"tablet":
			_stored_pen()
			bezel(0.,0.,18.542,24.122,.954,.051,.001,.032,"c9b5c8")
			slab(6.939,-9.023,2.118,2.119,"554855",.001,.057,.746,SOFT)
			lens(6.939,-9.023,.058,.698)
			mark(.0,.0,.018,"Canvas     /     D9",.909,"493748")
			mark(.0,.955,.021,"D I G I T I Z E R",.263,"5f4857")
			slab(0.,8.776,3.574,.966,"796174",.003,.053,.475,SOFT)
			for i in 3:
				var x:float=-.826+.827*i
				disk(x,8.776,.308,"413c41",.048,.036,SOFT,18)
				disk(x,8.776,.211,BRASS,.072,.038,METAL,18)
			for side in [-1.,1.]:
				slots(4.442*side,10.423,11,.27,.934,.118,.016,"635665")
		"arcade":
			battery_cover(0.,3.112,8.619,5.931,.013,"c5383a",accent)
			mark(0.,1.037,.151,"2 × AA",.358,"ffdab1")
			_panel_slots(0.,-2.921,13,.528,2.109,.259,.002,"812c31","b13738","4a1e2b")
			slab(0.,-5.848,6.673,1.681,"9c3435",.001,.057,.25,SOFT)
			bezel(0.,-5.848,6.479,1.506,.205,.071,.056,.045,"eaa44b")
			mark(0.,-5.848,.073,"P I P     8",.872,accent)
			for side in [-1.,1.]:
				for i in 9:slab(5.122*side,.116+i*.572,.417,.176,"af3436",.004,.079,.086)
		"handheld":
			for u in [-1.,1.]:
				var x:float=9.857*u
				var grip_col:="589082" if u<0. else "a8634e"
				slab(x,0.,4.62,5.439,"252339",.003,.117,1.988,SOFT)
				slab(x,0.,4.37,5.177,"393550",.104,.164,1.819,SOFT)
				bezel(x,0.,4.21,4.991,1.676,.058,.267,.039,grip_col)
				for i in 9:
					var w:float=2.996-absf(i-4)*.201
					slab(x,.414*(i-4),w,.156,"514965",.262,.057,.076,SOFT)
			_panel_slots(0.,-3.433,22,.481,1.586,.19,.002,"29283e","444159","1f1e2d")
			mark(0.,-.692,.035,"COAST    GO",.86,"abdcc6")
			slab(0.,2.22,10.958,2.314,"353048",.007,.068,.39,SOFT)
			slab(0.,2.22,10.78,2.157,"605a75",.052,.11,.315)
			for u in [-1.,1.]:
				slab(4.388*u,2.719,1.064,.228,"393750",.162,.091,.087,SOFT)
				slab(4.388*u,1.367,1.224,.213,"3b364f",.131,.049,.082,METAL)
			lot_bars(0.,2.22,3.527,.731,.169,"a59aaf",31)
		"synth":
			for u in [-1.,1.]:
				_panel_slots(10.876*u,0.,14,.454,7.261,.186,.002,"99947e","b9ab8b","4d4841")
				for j in [-1.,1.]:
					_rubber_shoe(10.856*u,5.394*j,3.71,.837,.007,.158,RUBBER)
			mark(0.,-2.244,.031,"LARK   /   25",.978,accent)
			for i in 12:
				slab(-4.509+i*.827,-.505,.203,.342+1.231*absf(sin(i*1.3)),accent,.014,.024,0.,INK)
			serial(0.,3.277,.009,7.069,kind,true)
		"laptop":
			for u in [-1.,1.]:
				_rubber_shoe(0.,9.628*u,25.8,.669,.007,.141,"2e363b")
				# Air slots sit over the two blowers. A cross rib keeps the
				# sheet stiff without adding an unrelated service hatch.
				var x:float=10.515*u
				_panel_slots(x,-5.437,26,.285,4.836,.153,.001,"222934","47545d","171d24")
				slab(x,-5.437,7.353,.177,"616e74",.087,.042,.064,METAL)
				for i in 9:
					slab(12.585*u,.603+i*.389,3.948,.166,"2d3740",.006,.041,.072,SOFT)
			mark(0.,.109,.023,"G R O V E    /    L 1 4",.862,"cbd3d0")
			serial(0.,5.191,.024,6.961,kind,true)
		"mini":
			disk(0.,-.694,4.974,"614739",.003,.078,SOFT,52)
			band(0.,-.694,4.89,.143,"b27e4e",.064,.077,METAL,60)
			disk(0.,-.694,4.703,"897d67",.059,.051,METAL,56)
			dot_grid(0.,-.694,23,26,.399,.15,.117,"2b2d29",4.418)
			mark(0.,5.324,.028,"G R O V E     N 5",.535,accent)
			for u in [-1.,1.]:
				_rubber_shoe(6.51*u,-.025,8.48,1.152,.005,.161,RUBBER,true)
		"gpu":
			_gpu_plate(accent)

func _stored_pen():
	# The pen sits in its own soft trough. Switch, tip and tail all respect
	# the case envelope so the lifted panel still clears the cradle.
	var x:=-7.848
	slab(x,.045,1.771,18.494,"705b70",.004,.059,.838,SOFT)
	bezel(x,.045,1.682,18.397,.812,.048,.048,.042,"b4a1ad")
	slab(x,.045,1.494,18.186,"403546",.051,.057,.715,SOFT)
	push(x,-8.521,.137,0.,PI*.5)
	disk(0.,0.,.104,"343441",.0,.449,SOFT,16,.139)
	disk(0.,0.,.138,"b89679",.447,.45,METAL,18,.321)
	disk(0.,0.,.321,"dbcfb6",.867,14.911,RESIN,26)
	disk(0.,0.,.323,"ac8360",15.769,.191,METAL,28)
	disk(0.,0.,.318,"e4d7ba",15.958,1.218,RESIN,28,.247)
	pop()
	slab(x,-4.942,.341,1.612,"756374",.421,.088,.162,SOFT)
	slab(x,-4.942,.192,1.504,"b29cb1",.493,.064,.092,METAL)

func _gpu_plate(accent:String):
	# Rolled support frame on the long card. The service screws remain
	# the only fasteners on this panel.
	bezel(0.,0.,27.739,12.382,.461,.147,.001,.121,"626d71")
	for i in 3:
		var n := i*.644
		line(-12.051+n,.912,-8.756+n,-4.283,.251,accent,.011)
		line(-12.051+n,.912,-8.749+n,4.521,.251,accent,.011)
	mark(-1.056,-1.218,.023,"CINDER",1.75,SILVER)
	mark(-1.056,1.263,.023,"X  2",.861,accent)
	for i in 8:
		var n := i*.862
		line(4.429+n,3.441,6.232+n,-3.61,.591,"191e23",.009,.034,SOFT)
		line(4.578+n,3.391,6.381+n,-3.563,.129,"657279",.036,.028,METAL)
		for j in 7:
			var x:float=4.618+n+.258*j
			slab(x,2.695-j, .32,.076,"44494b",.046,.023,.0,METAL)
	slab(0.,5.447,16.214,.186,accent,.004,.031,0.,METAL)
	slab(.0,-5.447,14.21,.072,"75818a",.003,.057,.0,METAL)

func draw_shipped(kind:String) -> void:
	var studs:Vector3 = Devices.SCREWS[kind]
	for x in [-studs.x,studs.x]:
		for z in [studs.y,studs.z]:
			disk(x,z,.336,STEEL,.007,.064,METAL,20)
			for angle in [0.,PI*.5]:
				push(x,z,.067,angle)
				slab(0.,0.,.412,.102,INK_DARK,.0,.011,0.,SOFT)
				pop()
