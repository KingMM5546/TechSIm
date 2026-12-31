extends "res://specialists/front.gd"
## Restitution intake. Recovered music deck, touring arc lamp and slide viewer.
var bulb_nodes:Array[MeshInstance3D]=[]
var phosphor:Array[StandardMaterial3D]=[]
var films:Array[Node3D]=[]
var tint:StandardMaterial3D
var blank:Node3D
var white_out:Label3D

func _fabricate():
	match id:
		"loop":_tape()
		"glow":_lamp()
		"vista":_viewer()

func _tape():
	box(19.6,12.9,1.13,"a93f1f","303737","c75a24",DULL)
	for sx:int in [-1,1]:
		slab(8.51*sx,-.67,.442,8.24,"503e34",.003,.094,.176,RESIN)
		slab(8.51*sx,-.67,.317,8.13,"b67741",.07,.142,.116,RESIN)
		for i in 6:
			line(8.47*sx,-4.3+i*.87,8.49*sx,-3.58+i*.87,.039,"95542e",.216)
		pin(8.51*sx,-4.32,.226,.083,.91,BRASS)
		pin(8.51*sx,3.018,.226,.083,.32,BRASS)
	slab(0,-1.713,16.29,7.388,"1d2526",.003,.18,.66,RESIN)
	slab(0,-1.703,16.118,7.212,"273032",.16,.077,.621,METAL)
	for sx:int in [-1,1]:
		disk(sx*4.041,-1.904,3.431,VOID,.236,.112,SOFT,56)
		disk(sx*4.041,-1.904,3.281,"786853",.33,.087,METAL,56)
		disk(sx*4.041,-1.904,3.194,"141a1e",.406,.142,SOFT,56)
		disk(sx*4.041,-1.904,2.91 if sx<0 else 2.46,"664131",.516,.38,RESIN,56)
		for ring in 5:
			band(sx*4.041,-1.904,1.91+ring*.112,.031,"44291f",.885,.029,INK,48)
		var x:float=sx*2.42
		disk(x,1.236,.53,GUN,.232,.154,METAL)
		disk(x,1.236,.461,BLACK,.329,.561,SOFT)
		disk(x,1.236,.416,STEEL,.872,.086,METAL)
		pin(x,1.236,.974,.179,.412,BRASS)
		ruler(x,1.236,.976,.272,0,TAU,12,3,GUN,.078,.019)
		wire([Vector3(sx*6.72,.687,-.99),Vector3(sx*5.38,.694,.34),
			Vector3(sx*2.39,.566,1.702),Vector3(sx*.57,.675,1.779),Vector3.ZERO+Vector3(0,.676,1.816)],.066,"854d34",RESIN,7,9)
	slab(0,1.297,2.732,1.296,BLACK,.236,.48,.272,SOFT)
	slab(0,1.292,2.513,1.154,"8b8b82",.697,.232,.213,METAL)
	slab(0,1.292,1.695,.991,"313534",.927,.068,.071,METAL)
	mark(0,1.337,1.011,"VELVET",.284,PALE)
	pin(-1.,1.265,.935)
	pin(1.,1.265,.935)
	slab(0,-3.879,.257,1.736,BLACK,.23,.079,.094,SOFT)
	disk(0,-4.164,.12,"7fd6aa",.304,.066,LAMP)
	slab(-3.46,3.562,.066,2.908,PALE,.009,.017,0.,INK)
	mark(-4.114,5.049,.029,"IPS",.325,PALE)
	mark(5.703,2.579,.022,"LOOP  •  77",.43,PALE)
	grille(5.7,4.77,.018,3.746,6,.175,BLACK,GUN)
	display(Vector3(5.681,.018,3.506),3.52,1.091,AMBER)
	bake(deck,"TapePath")
	for side:int in [-1,1]:
		band(0,0,3.06,.369,"b9b7a8",0,.132,METAL,56)
		band(0,0,2.833,.041,"968e81",.126,.039,METAL,48)
		disk(0,0,1.405,"acaea3",0,.153,METAL,40)
		for i in 3:
			var t:=TAU*i/3.+side*.259
			var pos:=ray(t,1.858)
			push(pos.x,pos.y,0.,-t)
			slab(0,0,1.188,2.054,"b8b9b1",0,.138,.309,METAL)
			slab(0,-.127,.916,.908,"4e5754",.136,.029,.383,RESIN)
			slab(0,-.127,.736,.715,"232b2b",.163,.033,.31,INK)
			pin(0,.58,.165,.094,.288)
			pop()
		disk(0,0,1.031,"313a3a",.127,.201,RESIN)
		disk(0,0,.82,"c44f21" if side<0 else CREAM,.318,.068,RESIN)
		disk(0,0,.591,BLACK,.381,.116,SOFT)
		for i in 3:
			var a:=ray(TAU*i/3.,.426)
			disk(a.x,a.y,.095,BRASS,.491,.029,METAL,12)
		disk(0,0,.263,STEEL,.483,.162,METAL)
		pin(0,0,.65,.084,1.55)
		keep("Supply" if side<0 else "Takeup",Vector3(side*4.041,.94,-1.904))
	switch_knob(Vector3(-6.02,.018,4.279),1.178,AMBER,1.126)
	analog(Vector3(.183,.009,3.936),1.574,"RPM",80,"b2915a")

func _surface(color:Color,gain:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=.13
	m.roughness=.2
	m.emission_enabled=true
	m.emission=color
	m.emission_energy_multiplier=gain
	return m

func _lamp():
	round_case(7.96,"cd5923","26343b","505d5c")
	band(0,-1.281,5.243,.304,GUN,.092,.35,METAL,64)
	band(0,-1.281,4.91,.159,BRASS,.311,.172,METAL,64)
	disk(0,-1.281,4.782,BLACK,.075,.343,SOFT,64)
	for side:int in [-1,1]:
		for j in 16:
			var theta:float=side*(.987+j*.085)
			var pos:=ray(theta,6.62)
			push(pos.x,pos.y,.01,-theta)
			slab(0,0,.218,1.02,BLACK,0,.048,.094,SOFT)
			pop()
	for j in 12:
		var v:=ray(TAU*j/12.,5.073)
		pin(v.x,v.y-1.281,.452,.083,j*.078,BRASS)
	mark(0.,6.428,.031,"G L O W    /    A R C",.373,PALE)
	slab(0.,4.838,8.55,1.877,GUN,.026,.169,.53,METAL)
	for j in 3:
		disk((j-1)*2.75,4.872,.828,VOID,.181,.172,SOFT,32)
	display(Vector3(0.,.44,-1.281),2.852,1.302,PALE)
	bake(deck,"Reflector")
	for j in 12:
		var v:=ray(TAU*j/12.,3.343)
		disk(v.x,v.y-1.281,.837,"9eaeac",.413,.113,METAL,32)
		disk(v.x,v.y-1.281,.696,"515c5c",.517,.093,METAL,28)
		band(v.x,v.y-1.281,.708,.074,STEEL,.566,.23,METAL,32)
	bake(deck,"Optics")
	for phase_index in 3:
		for j in 4:
			var v:=ray(TAU*(phase_index+j*3)/12.,3.343)
			pill(v.x,v.y-1.281,.616,.616,"b9c2bc",.689,.46,GLASS,28)
		var nu:=bake(deck,"Array"+str(phase_index))
		var material:=_surface(Color("35474a"),0.)
		nu.material_override=material
		bulb_nodes.append(nu)
		phosphor.append(material)
	var keys:Array[Vector3]=[]
	for j in 3:
		var at:=Vector3((j-1)*2.75,.336,4.872)
		var color:String=["fa8569","8add9f","86aedf"][j]
		disk(0,0,.701,color,0,.309,RESIN,36)
		disk(0,0,.598,"263336",.283,.053,RESIN,32)
		mark(0.,.019,.349,["R","G","B"][j],.527,color)
		keep("Key"+str(j),at)
		keys.append(at+Vector3.UP*.36)
	register_keys(keys,1.09)
	for j in 5:
		band(0,-1.281,1.907+.105*j,.048,"334442",.431,.055,METAL,48)
	bake(deck,"LightWell")

func _viewer():
	box(18.44,12.515,1.29,"a55529","735038","b48452","846749")
	slab(-2.68,-1.787,10.932,7.18,"302b27",0,.345,.81,RESIN)
	slab(-2.68,-1.787,10.438,6.671,"69635c",.326,.294,.726,METAL)
	slab(-2.68,-1.787,10.128,6.359,"1f2625",.586,.262,.627,SOFT)
	slab(-2.68,-1.787,9.619,5.86,"0e252b",.817,.117,.361,INK)
	disk(5.63,-2.049,2.518,"302e2c",0,.37,RESIN,52)
	knurl(5.63,-2.049,.341,2.28,.921,"36383a","464749",METAL,56)
	disk(5.63,-2.049,1.99,"1f2529",1.255,.179,METAL,52)
	band(5.63,-2.049,1.873,.067,BRASS,1.416,.098,METAL,48)
	disk(5.63,-2.049,1.67,"302d3b",1.425,.078,GLASS,48)
	pill(5.63,-2.049,1.353,1.353,"235154",1.488,.418,GLASS,44)
	pill(5.282,-2.371,.213,.236,"98ada9",1.861,.051,LAMP,24)
	ruler(5.63,-2.049,1.445,1.891,-1.435,1.435,30,5,PALE,.116,.022)
	mark(5.63,.877,.019,"V I S T A",.429,CREAM)
	grille(5.63,3.793,.025,3.913,10,.268,"262624","594635")
	slab(-2.706,3.577,10.869,3.18,"2a3131",.01,.219,.47,SOFT)
	display(Vector3(.519,.989,.023),2.63,1.052,CREAM)
	bake(deck,"Viewer")
	var frame:=branch("Frames",Vector3(-2.68,.962,-1.787))
	for i in 3:
		var c:String=["454748","30445d","244641"][i]
		var sun:String=["ffc368","e87f65","f6d18d"][i]
		var scene:=arm(frame,"Projection"+str(i))
		films.append(scene)
		slab(0,0,9.316,5.519,c,0,.034,.19,LAMP)
		for layer in 6:
			slab(0.,-.147+layer*.272,9.312,.289,Color(c).lerp(Color(sun),.099*layer).to_html(false),.038,.008,0,LAMP)
		disk((i-1)*2.66,-.814,.976,sun,.056,.039,LAMP,42)
		for layer in 2:
			for j in 33:
				var x:float=4.497-j*.281
				var hh:float=1.324+absf(sin(j*.271+i+layer))*1.14+sin(j*.39+layer)*.269+(.372 if j%3==0 else 0.)-.543*layer
				slab(x,2.598-hh*.5,.287,hh,"34433a" if layer==0 else "182829",.128+layer*.05,.024,0,LAMP)
				if layer==1 and j%3==0:
					for q in 3:
						slab(x,2.598-hh+.293+q*.235,.12,.096,AMBER,.215,.019,0,LAMP)
		bake(scene,"Sky")
	slab(0,0,9.44,5.63,"18221f",.267,.011,.14,GLASS)
	blank=bake(frame,"Shutter")
	tint=StandardMaterial3D.new()
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color=Color(0.,.01,.02,.76)
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blank.material_override=tint
	track(Vector3(-5.821,.23,3.314),Vector3(.24,.23,3.314),1.295,"b65726")

func _response(dt:float):
	match id:
		"loop":
			if not reduced:spin=fposmod(spin+watched*dt*TAU/60.,TAU*9.)
			rig.Supply.rotation.y=spin*.89
			rig.Takeup.rotation.y=spin
		"glow":
			for j in 3:
				var lit:=selected==j
				var c:Color=Color(["ed4539","39ed91","467af2"][j]) if lit else Color("485857")
				var gain:float=clampf(watched/K.standard(id,j),0.,1.) if lit else 0.
				var m:=phosphor[j]
				m.albedo_color=Color("405351").lerp(c,gain)
				m.emission=c
				m.emission_energy_multiplier=gain*.927
				rig["Key"+str(j)].position.y=.211 if (active and index==j) or (lit and pulse and not reduced) else .336
		"vista":
			for j in 3:films[j].visible=selected==j
			var brightness:=watched/float(K.standard(id,maxi(0,selected)))
			tint.albedo_color.a=clampf(.973-brightness*.943,.03,.973)

