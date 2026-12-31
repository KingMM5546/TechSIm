extends "res://bench/neighborhood/board_lands.gd"
## Each populated board and its fixed hardware are baked once. Loose parts,
## fixtures and repair targets are projected separately by interventions.gd.

func _magnet(x:float,z:float,r:float,tag:String) -> void:
	# Basket, pressed spoke ribs, ferrite stack and spun pole plate. The real
	# lead on the left speaker comes out at the bevel on the pole piece.
	push(x,z)
	disk(0.,0.,r,"1f2325",.015,.164,SOFT,44)
	for i in 3:band(0.,0.,r*(.891-.058*i),r*.033,"363c3f",.152,.093,SOFT,40)
	band(0.,0.,r,.143,"748083",.153,.127,METAL,44)
	band(0.,0.,r-.165,.083,"adada4",.171,.139,METAL,44)
	for i in 8:
		push(0.,0.,.187,TAU*i/8+.164)
		slab(0.,r*.763,r*.222,r*.426,"848884",.041,.156,.127,METAL)
		slab(0.,r*.764,r*.096,r*.314,"a0a29d",.177,.081,.107,METAL)
		slab(0.,r*.762,r*.033,r*.219,"6c7575",.245,.019,.034,METAL)
		pop()
	disk(0.,0.,r*.664,"676f6e",.216,.267,METAL,38)
	band(0.,0.,r*.64,.059,"9b9f98",.474,.023,METAL,40)
	disk(0.,0.,r*.562,"35393a",.459,.232,SOFT,38)
	disk(0.,0.,r*.518,"a3a69e",.665,.176,METAL,42,r*.481)
	band(0.,0.,r*.456,.034,"767a74",.833,.021,METAL,44)
	disk(0.,0.,r*.398,"cfccba",.835,.022,INK,42)
	mark(0.,-.286,.876,tag,r*.109,"313337")
	_swatch(0.,.047,r*.579,.028,.866,"9b8970")
	mark(0.,.352,.876,"8 Ω",r*.081,"313337")
	_stamp(0.,.808,"SP 16",.142,.866,"69675b")
	pop()

# The exposed ICs are soldered to local carriers. Folded metal surrounds
# the pads instead of passing through the silicon or the flex cable.
func _sensor_carrier() -> void:
	push(-2.511,-.097)
	bezel(0.,0.,6.668,5.733,.216,.149,.014,.229,"898e8c")
	bezel(0.,0.,6.297,5.362,.153,.076,.017,.093,"53595c")
	_chip(-.149,.06,4.74,3.824,"CMOS")
	for u in [-1.,1.]:
		_smd(-.118,u*2.309,13,false,.661,2)
		_fence(2.511*u,0.,9,true,.332)
	_smd(2.745,-1.523,4,true,.557,4)
	_smd(2.745,1.559,4,true,.557,2)
	pop()

func _panel_carrier() -> void:
	plate(-1.261,.061,8.832,6.808,.038,"a9aba3")
	bezel(-1.261,-5.498,8.832,4.378,.197,.136,.012,.199,"9fa397")
	_chip(-1.275,-5.79,3.616,1.89,"INK")
	_smd(-1.222,-4.157,8)
	_crystal(-4.174,-6.511,false,"16")
	_smd(-4.198,-5.473,5,false,.646,3)
	_driver(1.775,-6.056,false,"D7")
	_smd(1.755,-4.929,5,false,.614,3)
	_stamp(-3.928,-4.253,"U1",.147)
	_corners(-1.264,-5.81,4.159,2.397)
	_swatch(-1.294,-3.274,1.934,.558,.318,"363a37")
	for i in 11:_swatch(-2.049+i*.152,-3.176,.071,.234,.324,"c6a675",METAL)

func _stick_carrier() -> void:
	bezel(0.,-4.981,7.139,3.716,.24,.145,.016,.198,"a8b5a7")
	_chip(.0,-5.214,4.038,2.481,"PIP  8")
	_smd(.0,-3.457,9,false,.59,1)
	for u in [-1.,1.]:
		_smd(2.827*u,-5.161,7,true,.712,3)
		_fence(2.419*u,-5.317,7,true,.345)
	_stamp(-2.674,-3.799,"U2",.129)

# Interleaved contacts on each pressure pad. They travel with the key strip.
func _key_fingers(x:float,z:float) -> void:
	disk(x,z,.558,"171f21",.119,.048,SOFT,16)
	band(x,z,.539,.037,"998057",.163,.023,METAL,18)
	for i in 7:
		var offset:float=(i-3)*.103
		var w:float=.596-absf(offset)*.39
		var side:=1. if i%2==0 else -1.
		_swatch(x+side*(.341-w*.5),z+offset,w,.069,.181,"c19d5d",METAL)
	for u in [-1.,1.]:
		_swatch(x+u*.338,z,.054,.643,.184,"b38b4d",METAL)

func _switch_pad(x:float,z:float) -> void:
	# A single rolled profile per through-pin replaces three cylinders.
	# This matters on the 45-key matrix, especially in the full parts view.
	var p:=Vector3(x,0.,z)
	_rim(_bucket(SOFT),p,Vector2(.761,.683),2,
		[Vector3(.094,.009,0.),Vector3(.094,.045,0.),Vector3(.079,.063,PI*.5)],Color("1c4035"))
	_rim(_bucket(RESIN),p,Vector2(.147,.147),3,
		[Vector3(.207,.049,0.),Vector3(.215,.184,0.),Vector3(.184,.229,.793),
		Vector3(.138,.248,PI*.5)],Color("303537"))
	_via(x,z,.166,.258,"626666")
	for u in [-1.,1.]:
		var pin:=Vector3(x+.625*u,0.,z-.302*u)
		_rim(_bucket(METAL),pin,Vector2.ZERO,10,
			[Vector3(.155,.052,0.),Vector3(.161,.104,.45),Vector3(.085,.189,.85),
			Vector3(.071,.199,PI*.5)],Color("bcbeba"))
		_swatch(pin.x,pin.z,.085,.086,.204,"b59868",METAL)
		_swatch(x+.49*u,z+.482*u,.217,.087,.069,"586458")
		_swatch(x+.49*u,z+.482*u,.091,.071,.082,"9c9484",METAL)

func _laptop_loop(u:float) -> void:
	# Each cold plate enters the inboard edge of its DSP. A flattened pair
	# follows the fan scroll, clear of the full width of both open RAM clips.
	slab(u*8.018,-8.043,1.187,.539,"8c583b",.122,.269,.103,METAL)
	slab(u*8.018,-8.098,1.155,.399,"c88c56",.381,.086,.071,METAL)
	slab(u*11.257,1.297,.853,1.467,"8a573f",.298,.107,.071,METAL)
	slab(u*11.236,1.273,.823,1.411,"cb8e5d",.399,.138,.071,METAL)
	for i in 2:
		var d:=float(i)*.385
		# End sections sink into the two machined saddles. Avoid open
		# cylinder ends or changes of radius where the runs turn a corner.
		push(0.,0.,.433,0.,0.,0.,Vector3(1.,.719,1.))
		wire([Vector3(u*(8.21-d),-.178,-8.159),Vector3(u*(7.528-d),-.046,-7.669),
			Vector3(u*(6.478-d),.103,-6.211),Vector3(u*(6.135-d),.122,-4.441),
			Vector3(u*(6.475-d),.142,-2.257),Vector3(u*(7.819-d),.135,-.636+d),
			Vector3(u*9.427,.115,-.229+d),Vector3(u*10.436,.093,.053+d),
			Vector3(u*11.217,-.03,.763+d)],.147,COPPER,METAL,5,10)
		pop()
		slab(u*(8.127-d),-7.861,.219,.165,"b8b7aa",.434,.055,.042,METAL)
		slab(u*11.337,1.126+d,.353,.091,"986247",.536,.022,.031,METAL)

func _mini_loop() -> void:
	# Everything, including the solder lands, remains below the parked
	# blower's .756 cm service plane. No copper projects into the pivot rail.
	for p in [Vector2(5.817,-3.496),Vector2(2.011,1.72)]:
		slab(p.x,p.y,1.199,.715,"97593a",.379,.156,.083,METAL)
		slab(p.x,p.y,1.099,.332,"c88b56",.513,.119,.067,METAL)
		for u in [-1.,1.]:
			slab(p.x+u*.394,p.y,.066,.443,"adaba1",.624,.031,.028,METAL)
	for i in 2:
		var d:=(float(i)-.5)*.391
		push(d,0.,.531,0.,0.,0.,Vector3(1.,.64,1.))
		wire([Vector3(5.817,-.056,-3.476),Vector3(5.503,.031,-2.65),
			Vector3(4.479,.0,-1.464),Vector3(2.554,.019,.514),Vector3(2.011,-.055,1.706)],
			.149,COPPER,METAL,6,10)
		pop()

func _pull(x:float,z:float,x1:float,z1:float) -> void:
	_corners(x,z+.084,.867,.951,.112)
	slab(x,z+.084,.718,.804,"403c34",.034,.216,.152,SOFT)
	slab(x1,z1+.084,.805,.737,"d8c79e",.034,.237,.113)
	for i in 2:
		var d := .246*i
		disk(x,z+d,.135,"8b877b",.232,.066,METAL,12)
		disk(x,z+d,.117,SILVER,.285,.105,METAL,12,.071)
		disk(x1,z1+d,.135,"bd935e",.252,.067,METAL,12)
		disk(x1,z1+d,.113,"b0b6ae",.308,.09,METAL,12,.075)
		wire([Vector3(x,.371,z+d),Vector3(x*.68+x1*.32,.6,z+d+.051),
			Vector3(x*.19+x1*.81,.36,z1+d+.335),Vector3(x1,.349,z1+d)],
			.087,VERMILION if not i else RUBBER)

# -2 preserves the original single draw. -1 is the permanent substrate.
# Individual sockets use the exact same templates in the exploded parts view.
func draw(kind:String,portion:=-2) -> void:
	_mask_tints(kind)
	var e:Vector2 = Devices.EXTENT[kind]
	var radius:float = Shell.CASE[kind][3]
	var c:String = MASK[kind]
	if portion in [-2,-1]:
		if kind=="mouse":
			push(0.,0.,0.,0.,0.,0.,Vector3(e.x-.441,1.,e.y-.584))
			disk(.0,.0,1.,c,.002,.125,LAMINATE,52)
			pop()
		else:
			slab(0.,0.,e.x*2.-.836,e.y*2.-.836,c,.001,.126,maxf(.22,radius-.36),LAMINATE,.033)
	push(0.,0.,.127)
	if portion in [-2,-1]:
		_traces(kind)
		_lands(kind)
	match kind:
		"radio":
			if portion in [-2,0]:
				_magnet(-5.319,-.502,3.339,"FINCH")
			if portion in [-2,1]:
				_pull(-3.01,2.043,-.769,1.246)
			if portion in [-2,2]:
				disk(5.558,.096,1.42,INK_DARK,.017,.151,SOFT,32)
				wheel(5.558,.096,1.336,.162,"d2bd92",STEEL,8)
			if portion in [-2,-1]:
				_chip(1.11,.043,2.751,1.663,"FM  21")
				_smd(1.111,-1.38,6)
				for i in 3: _cap(7.943,-.983+i*1.011)
			if portion in [-2,1]:
				cell(3.84,3.377,8.786,2.849,.041,"2 × AA")
			if portion in [-2,3]:
				for i in 2:
					wire([Vector3(-8.,.342,-4.56+i*.317),Vector3(7.751,.342,-4.56+i*.317)],.136,STEEL,METAL,1)
				for side in [-1.,1.]:
					slab(7.56*side,-4.391,.547,1.211,"53534e",.031,.521,.112,SOFT)
					slab(7.56*side,-4.391,.313,.989,"b8b8b4",.518,.068,.041,METAL)
			if portion in [-2,-1]:
				mark(5.409,-1.555,.028,"ANT +",.218,"dfdab5")
				mark(1.15,1.391,.025,"FINCH   /   FM 1.2",.214,"b8c8ac")
				mark(-1.229,4.621,.021,"F 01",.281,CREAM)
		"mouse":
			if portion in [-2,2]:
				_chip(-1.024,.731,1.449,1.714)
				lens(-1.024,.731,.309,.558)
			if portion in [-2,-1]:
				for u in [-1.,1.]:
					slab(u*2.157,-2.711,.818,1.813,INK_DARK,.035,.431,.115)
					slab(u*2.157,-3.057,.367,.55,CREAM,.46,.245,.086)
					_smd(u*2.892,-.361,4,true)
			if portion in [-2,0]:
				cell(-.019,3.63,3.311,2.531,.044,"850 mAh")
				_pull(-1.286,2.55,-2.461,1.563)
			if portion in [-2,-1]:
				_cap(-2.512,1.09,.239)
				_cap(1.785,-.889,.244)
		"router":
			if portion in [-2,0]:
				plate(0.,.834,6.276,4.052,.037)
				mark(0.,.864,.302,"HARBOR    /    RF",.356,"494a4a")
			if portion in [-2,-1]:
				for u in [-1.,1.]:
					_chip(5.319*u,1.563,2.459,2.319,"RX  6")
					_smd(5.319*u,3.355,6)
					_smd(8.919*u,-.772,8,true)
					for i in 3: _cap(u*8.042,i*1.024+.493,.344)
					plate(7.09*u,-4.415,2.747,1.571,.056,"c7b48f")
			if portion in [-2,1]:
				for i in 4:
					var x := -6.651+i*3.099
					plate(x,5.263,2.839,1.797,.031)
					slab(x,5.978,2.346,.368,"2c343b",.286,.099,.039)
			if portion in [-2,-1]:
				_smd(-.0,-4.979,14)
				mark(-2.579,-3.864,.028,"MAIN",.267,"c6d1c0")
				mark(2.579,-3.864,.028,"AUX",.267,"c6d1c0")
		"player":
			if portion in [-2,0]:
				plate(-.048,-4.274,7.487,3.496,.006,"bdb397")
				for u in [-1.,1.]: wheel(2.018*u,-4.256,1.466,.279,INK_DARK,CREAM,6)
			if portion in [-2,-1]:
				_cap(3.776,-.599,.364)
			if portion in [-2,1]:
				motor(2.317,2.521,1.426,.056)
			if portion in [-2,-1]:
				_chip(-1.586,4.797,3.186,1.45,"K7")
				_smd(2.206,5.236,7)
				_pull(-3.895,-2.468,-4.272,2.009)
		"camera":
			if portion in [-2,0]:
				_sensor_carrier()
			if portion in [-2,-1]:
				for i in 3:
					_cap(4.331+i*.786,-2.675,.286)
					_smd(1.658,-3.46+i*.505,4,false,.728,2+i)
				_chip(3.261,2.406,2.949,1.588,"IMG")
			if portion in [-2,1]:
				plate(5.711,1.99,1.312,1.905,.023)
			if portion in [-2,-1]:
				_smd(-2.461,3.505,9)
		"keyboard":
			if portion in [-2,0]:
				for row in 3:
					for i in 15:
						var x := (i-7)*1.961
						var z := -4.394+row*2.055
						_switch_pad(x,z)
			if portion in [-2,-1]:
				_chip(-11.549,3.249,3.629,2.427,"ASTER")
				_smd(-11.418,5.191,9)
			if portion in [-2,1]:
				plate(11.773,3.552,3.895,2.919,.034)
				mark(11.77,3.565,.307,"65",.67,"4e5353")
		"speaker":
			for u in [-1.,1.]:
				if portion in [-2,0 if u<0. else 1]: _magnet(6.161*u,.0,3.796,"FERRY")
			if portion in [-2,-1]:
				_smd(0.,3.722,8)
				_chip(.146,2.353,2.432,1.023,"AMP")
				_smd(.078,-3.858,7)
		"reader":
			if portion in [-2,0]:
				_panel_carrier()
			if portion in [-2,1]:
				cell(-1.263,5.846,8.737,4.16,.065,"1,800 mAh")
				_pull(-4.792,4.581,-5.933,2.817)
			if portion in [-2,-1]:
				plate(4.741,-5.526,1.613,3.591,.034)
				_smd(4.496,5.593,7,true)
			if portion in [-2,0]:
				ribbon([Vector3(-1.227,.449,-3.541),Vector3(-1.227,.781,.0),Vector3(-1.227,.36,3.763)],1.415)
		"phone":
			if portion in [-2,0]:
				cell(-.621,-.283,5.357,6.611,.031,"3,200 mAh",false)
			if portion in [-2,-1]:
				_chip(2.952,-.966,1.045,3.104)
				_smd(2.874,2.473,4,true)
			if portion in [-2,1]:
				plate(-1.341,-5.347,3.396,2.311,.046,"555d62")
				for x in [-2.193,-.489]: lens(x,-5.354,.307,.661)
				plate(1.854,-5.176,1.905,2.739,.044)
			if portion in [-2,-1]:
				ribbon([Vector3(1.301,.419,-3.927),Vector3(1.876,.761,-1.016),Vector3(1.864,.637,2.733)],.56)
				_smd(-2.838,4.347,4,true)
		"tablet":
			if portion in [-2,0]:
				cell(-3.737,2.513,7.524,14.871,.009,"3,600 mAh")
			if portion in [-2,1]:
				cell(3.108,2.514,5.461,14.878,.009,"3,600 mAh")
			if portion in [-2,-1]:
				_chip(-4.98,-8.025,4.16,3.267,"CANVAS")
				plate(-.33,-8.128,3.845,3.221,.016)
				_smd(-4.976,-5.845,10)
				_smd(-.393,-5.841,8)
				_smd(2.876,-7.926,6,true)
				_pull(.221,-4.844,1.813,-5.803)
				_smd(7.934,2.403,7,true)
				plate(7.401,7.674,1.517,3.538,.02)
		"arcade":
			if portion in [-2,0]:
				_stick_carrier()
			if portion in [-2,-1]:
				_cap(-4.55,-1.746,.297)
				_cap(4.55,-1.746,.297)
				_smd(-4.836,1.008,7,true)
				_smd(4.836,1.008,7,true)
			if portion in [-2,1]:
				cell(.0,6.781,7.476,1.897,.028,"2 × AA")
		"handheld":
			if portion in [-2,0]:
				cell(-1.593,.0,7.794,7.045,.026,"4,600 mAh")
				_pull(-5.069,-2.724,-6.441,-3.875)
			if portion in [-2,1]:
				plate(-9.123,-1.389,3.684,3.491,.02)
				disk(-9.121,-1.365,1.423,"3a4049",.283,.342,SOFT,24)
				disk(-9.121,-1.365,.818,STEEL,.623,.21,METAL,22)
			if portion in [-2,-1]:
				_chip(-8.723,2.106,2.939,1.71,"INPUT")
				_smd(-6.524,.849,6,true)
				_smd(3.11,-2.669,5,true)
				_cap(10.027,-2.894,.342)
		"synth":
			if portion in [-2,0]:
				for i in 15:
					var x := (i-7)*2.035
					slab(x,4.69,1.751,3.558,"233f42",.024,.102,.126)
					for row in 2:
						_key_fingers(x,3.956+row*1.48)
			for u in [-1.,1.]:
				if portion not in [-2,1 if u<0. else 2]: continue
				for i in 4: _cap((i*1.179+7.543)*u,-5.69,.397)
				_chip(9.441*u,-2.886,4.469,2.421,"VOICE")
				_smd(9.531*u,-.949,10)
				plate(13.931*u,-2.776,2.36,4.225,.084)
				_smd(13.259*u,1.742,9)
		"laptop":
			for u in [-1.,1.]:
				if portion not in [-2,1 if u<0. else 2]: continue
				fan(10.663*u,-4.322,4.117,.076,"adad9d",13)
				heatsink(10.52*u,-8.791,6.816,1.042,.038,27)
				_smd(15.442*u,-4.612,12,true)
				_chip(12.829*u,1.338,3.848,1.829,"DSP")
				_laptop_loop(u)
			if portion in [-2,0]:
				cell(.0,6.123,24.581,6.415,.043,"54 Wh")
			if portion in [-2,-1]:
				plate(.0,-8.455,8.284,2.026,.04)
				_chip(-8.493,1.366,2.681,1.614,"USB")
				for i in 4: _cap(7.742+.882*(i%2),1.323+.78*floorf(i/2.),.312)
		"mini":
			if portion in [-2,0]:
				heatsink(3.264,-.884,6.68,6.42,.032,21,.284)
				_mini_loop()
			if portion in [-2,-1]:
				_smd(-2.734,5.898,16)
				for i in 3: _cap(-6.632+.889*i,4.435,.342)
				_chip(-.62,4.627,2.463,1.198,"FAN")
				plate(.0,-5.779,7.984,1.102,.051)
		"gpu":
			if portion in [-2,0]:
				for i in 3:
					_chip(9.305,-3.299+i*3.367,2.621,2.318,"VRAM")
					plate(11.983,-2.357+i*2.386,1.249,1.833,.039)
			if portion in [-2,-1]:
				for z in [-4.711,4.741]:
					_smd(-6.27,z,18)
			if portion in [-2,1]:
				heatsink(-6.322,-.036,8.484,7.769,.041,23,.178)
			if portion in [-2,-1]:
				for i in 8: _cap(-11.424,-3.32+i*.928,.328)
				for i in 4:
					slab(-12.759,-3.243+i*2.197,1.016,1.632,STEEL,.013,.316,.131,METAL)
	pop()
