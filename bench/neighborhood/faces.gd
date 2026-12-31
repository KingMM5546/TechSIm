extends "res://bench/neighborhood/shell_finish.gd"
## Public faces are seen on the shelf and in the hand. They stay physically
## attached underneath the repair fixture when its service panel faces up.
func draw_face(kind:String) -> void:
	match kind:
		"radio": _radio()
		"mouse": _mouse()
		"router": _router()
		"player": _player()
		"camera": _camera()
		"keyboard": _keyboard()
		"speaker": _speaker()
		"reader": _reader()
		"phone": _phone()
		"tablet": _tablet()
		"arcade": _arcade()
		"handheld": _handheld()
		"synth": _synth()
		"laptop": _laptop()
		"mini": _mini()
		"gpu": _gpu()

func _radio() -> void:
	slab(0.,0.,20.63,11.81,"edb269",-.031,.193,1.02)
	slab(0.,0.,20.23,11.38,"f3dfac",.123,.156,.93)
	slab(-4.452,.00,9.452,9.927,"543c2e",.28,.093,.668,SOFT)
	for i in 19:
		slab(-4.46,-4.507+i*.5,9.161,.244,"ebc585",.357,.142,.115)
	slab(4.822,-2.412,8.169,3.69,"5b382b",.279,.08,.466)
	slab(4.822,-2.412,7.794,3.312,"363536",.359,.084,.28,GLASS)
	for i in 25:
		slab(1.469+i*.28,-2.93,.057,.744 if i%4==0 else .354,"e6c384",.44,.022,0.,INK)
	slab(5.826,-2.43,.16,2.488,"ff744b",.46,.053,.041)
	mark(4.727,-1.689,.474,"88     92     96     100    104    108",.297,CREAM)
	dial(6.22,2.116,1.978,.289,.52,"d97c38",CREAM,.51)
	dial(2.24,2.43,1.043,.289,.496,"4e3831",WHITE,-.67)
	_imprint(2.213,.54,.298,"FINCH",.339,"8a4c27")
	slab(-4.38,3.329,3.693,1.074,"9f4328",.483,.142,.16,METAL)
	mark(-4.38,3.329,.634,"F M",.534,"ffe5a5")
	if low_detail:return
	# Finch. The vertical threads sit behind the cast horizontal slats.
	bezel(0.,0.,20.138,11.307,.899,.073,.253,.054,"bb7a3b")
	bezel(-4.452,0.,9.718,10.192,.792,.121,.283,.118,"be7431")
	for i in 38:
		slab(-8.752+i*.234,0.,.04,9.671,"75523b",.369,.021,.0,SOFT)
	bezel(-4.38,3.329,3.798,1.159,.193,.068,.494,.121,"e3a653")
	bezel(4.822,-2.412,8.452,3.998,.596,.151,.278,.138,"b77b4b")
	bezel(4.822,-2.412,8.045,3.611,.429,.065,.354,.114,"9c8063")
	for i in 5:
		var x:=1.496+1.673*i
		slab(x,-3.603,.118,.085,"e9ba74",.448,.016,.0,INK)
	band(6.22,2.116,2.243,.086,"ae7948",.28,.046,METAL,54)
	_register(6.22,2.116,2.589,.282,29,"8e5337",.918,4.608)
	band(2.24,2.43,1.199,.076,"a17546",.28,.048,METAL,42)
	_register(2.24,2.43,1.437,.282,17,"8e5337",.876,4.713)

func _mouse() -> void:
	push(0.,0.,-.081,0.,0.,0.,Vector3(4.247,1.,6.58))
	var profile := [Vector3(1.,.009,0.),Vector3(.96,.522,.426),Vector3(.81,.995,.908),
		Vector3(.62,1.26,1.238),Vector3(.35,1.434,1.409),Vector3(.08,1.494,1.538)]
	_rim(_bucket(RESIN),Vector3.ZERO,Vector2.ZERO,56,profile,Color("d4d0bb"))
	pop()
	var seam := []
	for i in 41:
		var x := (i-20)*.186
		var z := -.948 - cos(i*.065)*.089
		seam.append(Vector3(x,_mouse_height(x,z)+.012,z))
	wire(seam,.048,INK_DARK,SOFT,1)
	seam.clear()
	for i in 28:
		var z := -.932-i*.196
		seam.append(Vector3(0.,_mouse_height(0.,z)+.012,z))
	wire(seam,.053,INK_DARK,SOFT,1)
	slab(0.,-2.982,1.463,2.091,"30404f",.884,.381,.59,SOFT)
	slab(0.,-2.991,.756,1.87,"405563",1.183,.294,.354,SOFT)
	for i in 6:
		slab(0.,-3.633+.262*i,.676,.087,STEEL,1.458,.048)
	mark(0.,2.077,1.399,"ACORN",.469,"375260")
	disk(.0,.423,.206,"479d98",1.413,.052,GLASS,16)
	if low_detail:return
	band(.0,.423,.281,.082,"546a67",1.389,.044,METAL,28)
	disk(-.062,.358,.062,"92d9c6",1.464,.021,GLASS,14)
	for u in [-1.,1.]:
		_mouse_grip(u)
		slab(u*.398,-2.956,.075,1.729,"657b83",1.243,.117,.037,METAL)
	# The arch of the thumb rubber follows the shell in both directions.
	for ridge in 2:
		var arc:=[]
		for i in 15:
			var x:float=(i-7)*.128
			var z:float=1.399-ridge*.139-.306*cos(i*PI/7.-PI)
			arc.append(Vector3(x,_mouse_height(x,z)+.011,z))
		wire(arc,.025,"697c77",RESIN,1,5)

func _mouse_grip(u:float):
	# A moulded patch cut into the curved sidewall. Keeping these points
	# on the same sampled profile as the buttons avoids a flat sticker.
	var b:=_bucket(SOFT)
	var strips:=8
	var stations:=26
	var last:=PackedVector3Array()
	for i in stations+1:
		var row:=PackedVector3Array()
		var t:=float(i)/stations
		var width:=pow(maxf(sin(t*PI),.024),.411)
		var z:=t*5.16-.78
		for j in strips+1:
			var r:=.887+(float(j)/strips-.5)*.173*width
			var x:=u*4.247*sqrt(r*r-pow(z/6.58,2.))
			var y:=_mouse_height(x,z)+.026+.041*width*sin(PI*j/strips)
			row.append(Vector3(x,y,z))
			if not i or not j:continue
			var shade:=Color("3f5a63") if j in [1,strips] else Color("516a72")
			var norm:=(row[j-1]-last[j-1]).cross(last[j]-last[j-1]).normalized()*u
			if norm.length_squared()<.91:norm=Vector3(u,.287,.0).normalized()
			var n:=(normal_frame*norm).normalized()
			if u>0.:b.quad(frame*last[j-1],frame*last[j],frame*row[j],frame*row[j-1],n,shade)
			else:b.quad(frame*last[j],frame*last[j-1],frame*row[j-1],frame*row[j],n,shade)
		if i%2==0 and i>2 and i<stations-2:
			var crease:=[]
			for j in range(2,strips-1):crease.append(row[j]+Vector3.UP*.016)
			wire(crease,.027,"729092",SOFT,1,5)
		last=row

func _mouse_height(x:float,z:float) -> float:
	var rad := Vector2(x/4.247,z/6.58).length()
	var old := Vector2.ZERO
	for next:Vector2 in [Vector2(0.,1.494),Vector2(.08,1.494),Vector2(.35,1.434),Vector2(.62,1.26),Vector2(.81,.995),Vector2(.96,.522),Vector2(1.,.009)]:
		if rad<next.x: return remap(rad,old.x,next.x,old.y,next.y)-.081
		old = next
	return 0.

func _router() -> void:
	slab(0.,0.,21.784,13.838,"ded9c8",-.031,.115,1.139)
	for side in [-1.,1.]:
		push(side*7.015,-.681,.081,.28*side)
		slots(0.,0.,11,.342,7.236,.125,.021,"444f59")
		pop()
	slab(0.,4.711,18.884,2.27,"313f4a",.072,.076,.398)
	mark(0.,-.432,.112,"H A R B O R",1.162,"425360")
	mark(0.,1.074,.112,"R 6",.584,"96672d")
	for i in 7:
		var x:float=-6.79+i*2.255
		slab(x,4.681,.788,.376,MINT if i<4 else "676e6a",.142,.038,.161,GLASS)
		if not low_detail:
			bezel(x,4.681,1.076,.626,.259,.065,.131,.034,"707977")
	if low_detail:return
	bezel(0.,0.,21.407,13.542,1.026,.057,.072,.043,"aca89b")
	bezel(0.,4.711,19.224,2.554,.541,.131,.082,.074,"a28c65")
	slab(-1.144,4.712,.058,1.736,"a19980",.149,.018,.0,INK)
	for u in [-1.,1.]:
		push(u*7.015,-.681,.081,.28*u)
		bezel(0.,0.,3.986,7.712,.235,.054,.002,.036,"b7b09f")
		pop()
		slab(u*1.825,1.1,1.672,.048,"a77e51",.086,.019,.0,INK)

func _player() -> void:
	slab(0.,0.,11.029,14.239,"3c5686",-.011,.121,.837)
	slab(0.,-1.523,9.871,8.717,STEEL,.087,.059,.716,METAL)
	slab(0.,-1.523,9.552,8.397,"192733",.151,.038,.617,GLASS)
	slab(0.,-1.411,8.614,4.494,"6a706a",.186,.046,.381,SOFT)
	for u in [-1.,1.]:
		var x:float = u*2.337
		disk(x,-1.453,1.687,"302e2b",.21,.052,SOFT,28)
		disk(x,-1.453,1.127,"cabd99",.261,.045,RESIN,24)
		disk(x,-1.453,.651,VOID,.305,.037,SOFT,16)
		for i in 6:
			push(x,-1.453,.309,TAU*i/6.)
			slab(0.,.596,.269,.378,"d8cbb0",0.,.051)
			pop()
	slab(0.,-4.629,7.017,.221,"e4873c",.201,.047)
	mark(0.,1.681,.239,"L O O P     K 7",.618,CREAM)
	for i in 5:
		var x:float=-3.811+i*1.898
		slab(x,4.827,1.614,1.907,"f2a13c" if i==1 else "c0c6c6",.094,.238,.202)
		if not low_detail:
			for j in 2:slab(x,5.449+.121*j,1.039,.044,"c07739" if i==1 else "868d8b",.331,.026,0.,SOFT)
	if low_detail:return
	# Continuous return spring gap behind the five transport keys.
	slab(0.,4.827,9.671,2.372,"192533",.102,.014,.324,SOFT)
	bezel(0.,4.827,9.988,2.693,.435,.106,.101,.015,"949fac")
	bezel(0.,-1.523,10.104,9.013,.849,.088,.109,.058,"90a5b9")
	bezel(0.,-1.411,8.893,4.776,.501,.089,.174,.064,"48515a")
	slab(0.,-4.753,8.453,1.497,"293b49",.188,.019,.167,GLASS)
	for i in 28:
		slab((i-13.5)*.258,-4.927,.086,.274 if i%3==0 else .172,"d7c192",.207,.034,.0,INK)
	for x in [-2.337,2.337]:
		band(x,-1.453,1.768,.063,"b39978",.211,.039,METAL,36)
		band(x,-1.453,1.032,.073,"9f8f71",.298,.026,RESIN,28)
		for i in 6:
			var a:=TAU*i/6.
			disk(x+.885*sin(a),-1.453+.885*cos(a),.118,"635845",.304,.021,SOFT,12)
	for u in [-1.,1.]:
		slab(u*3.125,3.184,2.959,.078,"93afc2",.109,.014,.0,INK)

func _camera() -> void:
	slab(0.,0.,14.864,9.22,"d5cec1",-.02,.217,.685,METAL)
	slab(0.,.565,14.719,5.643,"343638",.168,.272,.493,SOFT)
	slab(-5.822,.466,2.369,6.945,"262c2f",.326,1.151,.792,SOFT)
	disk(.879,.489,3.782,INK_DARK,.262,.541,RESIN,52)
	disk(.879,.489,3.476,"a4a49b",.765,.476,METAL,52)
	disk(.879,.489,3.388,INK_DARK,1.232,1.144,RESIN,56)
	band(.879,.489,3.42,.081,STEEL,2.136,.265,METAL,52)
	lens(.879,.489,2.381,2.274)
	mark(.879,-2.376,2.43,"ORIOLE    •    35 mm",.26,CREAM)
	slab(5.279,-2.752,2.372,1.457,VOID,.224,.202,.191)
	slab(5.279,-2.752,2.062,1.109,"f8e3b5",.424,.079,.121,GLASS)
	mark(-3.421,-3.588,.219,"ORIOLE",.519,INK_DARK)
	if low_detail:return
	# Fine fluting lives outside the focusing barrel. A gold datum near
	# its zero mark reads even when the camera is foreshortened.
	for i in 60:
		push(.879,.489,1.295,TAU*i/60.)
		slab(0.,3.397,.157,.117,"30363b",0.,.769,.031,RESIN)
		pop()
	band(.879,.489,3.53,.112,"6c6c68",.916,.119,METAL,56)
	band(.879,.489,3.386,.059,"777f87",2.347,.091,METAL,56)
	band(.879,.489,2.652,.064,"967e53",2.376,.044,METAL,48)
	slab(.879,-2.614,.099,.346,"f2c378",2.38,.055,.018,METAL)
	_register(.879,.489,3.241,2.38,34,"687078",.716,4.031)
	# Matte grip, wrapped leatherette return, and a ribbed flash diffuser.
	bezel(-5.822,.466,2.137,6.698,.709,.081,1.411,.102,"1b2024",SOFT)
	for i in 21:
		slab(-5.822,-1.868+i*.237,1.535,.077,"434645",1.47,.062,.038,SOFT)
	bezel(5.279,-2.752,2.584,1.661,.301,.079,.199,.174,"a6a29a")
	for j in 12:
		slab(4.425+.154*j,-2.752,.05,.919,"e2c794",.502,.032,.0,GLASS)
	for u in [-1.,1.]:
		slab(5.441+u*.364,-.824,.481,.243,"171d22",.44,.042,.114,GLASS)
		disk(5.441+u*.364,-.824,.073,"486379",.473,.028,GLASS,16)
	for i in 4:
		slab(5.623,.626+i*.327,1.221,.069,"1a2429",.44,.017,.026,SOFT)

# Original single-stroke keycap lettering. Each point is row*10 + column
# on a 5 by 7 die. -1 lifts the pen. Small quads and rounded terminals share
# one ink surface, including when individual keys are split for testing.
const LEGENDS := {
	"A":[60,10,1,3,14,64,-1,30,34],"B":[0,60,63,54,44,33,30,-1,0,3,14,24,33],
	"C":[14,3,1,10,50,61,63,54],"D":[0,60,62,44,24,2,0],"E":[4,0,60,64,-1,30,33],
	"F":[4,0,60,-1,30,33],"G":[14,3,1,10,50,61,63,54,34,32],
	"H":[0,60,-1,4,64,-1,30,34],"I":[0,4,-1,2,62,-1,60,64],
	"J":[1,4,54,63,61,50],"K":[0,60,-1,4,40,-1,31,64],"L":[0,60,64],
	"M":[60,0,32,4,64],"N":[60,0,64,4],"O":[10,1,3,14,54,63,61,50,10],
	"P":[60,0,3,14,24,33,30],"Q":[10,1,3,14,54,63,61,50,10,-1,42,64],
	"R":[60,0,3,14,24,33,30,-1,32,64],"S":[14,3,1,10,20,31,33,44,54,63,61,50],
	"T":[0,4,-1,2,62],"U":[0,50,61,63,54,4],"V":[0,20,62,24,4],
	"W":[0,60,32,64,4],"X":[0,64,-1,4,60],"Y":[0,32,4,-1,32,62],"Z":[0,4,60,64],
	"1":[11,2,62,-1,60,64],"2":[10,1,3,14,24,60,64],
	"3":[0,4,32,33,44,54,63,61,50],"4":[4,40,44,-1,4,64],
	"5":[4,0,30,21,23,34,54,63,61,50],"6":[4,2,20,50,61,63,54,34,23,21,30],
	"7":[0,4,61],"8":[31,20,10,1,3,14,24,33,31,40,50,61,63,54,44,33],
	"9":[34,43,41,30,10,1,3,14,44,62,60],"0":[1,3,14,54,63,61,50,10,1,-1,41,23],
	"–":[30,34],"-":[30,34],"=":[20,24,-1,40,44],",":[52,61],".":[52,62],
	"/":[4,60],"[":[3,1,61,63],"]":[1,3,63,61],";":[12,22,-1,42,61],
	"'":[2,21],"+":[30,34,-1,12,52]
}

func _legend(x:float,z:float,glyph:String,step:=.092,y:=1.066,tint:="2f453e") -> void:
	if low_detail or not LEGENDS.has(glyph): return
	var b:=_bucket(INK)
	var n:=normal_frame.y.normalized()
	var ink:=Color(tint)
	var first:=true
	var prev:=Vector3.ZERO
	for code:int in LEGENDS[glyph]:
		if code<0:
			first=true
			continue
		var p:=Vector3(x+step*(code%10),y,z+step*floori(code/10.))
		if not first:
			var t:=(p-prev).normalized()*(step*.46)
			var side:=t.cross(Vector3.UP)
			b.quad(frame*(prev-t-side),frame*(p+t-side),frame*(p+t+side),frame*(prev-t+side),n,ink)
		prev=p
		first=false

# Print directly into the same mesh as a moving control, so the ink
# follows the physical button when the live fixture detaches it.
func _imprint(x:float,z:float,y:float,copy:String,height:float,tint:String):
	var step:=height/6.
	var x0:=x-(copy.length()*3.-1.)*step
	for i in copy.length():
		_legend(x0+i*6.*step,z-height*.5,copy[i],step,y,tint)

func _keycap(x:float,z:float,w:float,col:String):
	var skirt:=Vector2(w*.5-.364,.713)
	var profile:=[
		Vector3(.281,.366,-PI*.5),Vector3(.291,.421,.0),
		Vector3(.259,.658,.145),Vector3(.19,.964,.234),
		Vector3(.158,1.02,.786),Vector3(.104,1.053,PI*.5)]
	_rim(_bucket(RESIN),Vector3(x,0.,z),skirt,5,profile,Color(col))

# Separate whole-key text stays with the public model. The live rig
# prints its own movable modifiers using the current binding map.
const MODIFIERS := [
	{0:"Esc",13:"Bksp",14:"Del"},
	{0:"Tab",13:"\\",14:"Home"},
	{0:"Caps",12:"Enter",13:"End"},
	{0:"Shift",11:"Shift",12:"↑",13:"PgUp"},
	{0:"Ctrl",1:"Fn",2:"Alt",4:"Alt",5:"Menu",6:"Ctrl",7:"←",8:"↓",9:"→"}]
const ROWS := [
	[1,1,1,1,1,1,1,1,1,1,1,1,1,2,1],
	[1.5,1,1,1,1,1,1,1,1,1,1,1,1,1.5,1],
	[1.75,1,1,1,1,1,1,1,1,1,1,1,2.25,1],
	[2.25,1,1,1,1,1,1,1,1,1,1,1.75,1,1],
	[1.25,1.25,1.25,6.25,1,1,1,1,1,1]]
const LETTERS := [" 1234567890–=  "," QWERTYUIOP[]   "," ASDFGHJKL;'   "," ZXCVBNM,./   "]

func _keyboard() -> void:
	slab(0.,0.,33.414,13.43,"486153",-.041,.304,.759)
	slab(0.,0.,32.343,12.556,"202f2d",.206,.161,.524,SOFT)
	if not low_detail:
		bezel(0.,0.,32.672,12.814,.558,.068,.223,.137,"aa9264")
		for bank in 5:
			slab(0.,(bank-2)*2.311,31.44,2.137,"1c2221",.348,.026,.096,SOFT)
	for row in ROWS.size():
		var col := 0.
		for i in ROWS[row].size():
			var n:float = ROWS[row][i]
			var x := -15.641+(col+.5*n)*1.954
			var z := (row-2)*2.311
			var color := "ede1bf"
			if row==4 or i==0 or i==ROWS[row].size()-1 or n>=1.75: color="9dad92"
			if (row==0 and i==0) or (row==4 and n>4.) or (row==2 and i==12): color="e79842"
			if low_detail:
				slab(x,z,n*1.954-.14,2.09,"626859",.366,.417,.235)
				slab(x,z,n*1.954-.28,1.977,color,.696,.357,.216)
			else:
				_keycap(x,z,n*1.954,color)
				if i in MODIFIERS[row]:
					mark(x,z,1.065,MODIFIERS[row][i],.408,"293d35")
				if row<4 and n==1.:
					var letters:String = LETTERS[row]
					var glyph:=letters[i]
					_legend(x-.447,z-.557,glyph)
					if glyph in ["F","J"]:
						slab(x,z+.504,.618,.097,"cabf9e",1.052,.074,.048)
				if n>4.:
					for side in [-1.,1.]:
						slab(x+side*3.83,z,.813,.063,"c67633",1.054,.027,.031)
			col += n

func _speaker() -> void:
	slab(0.,0.,23.942,10.536,"265d60",-.074,.235,4.851,SOFT)
	for u in [-1.,1.]:
		loudspeaker(5.631*u,0.,4.338,.024,"d5ae66")
	for i in 3:
		key(0.,-2.071+2.071*i,.652,.175,"d6b270" if i==1 else "4b8587",.224)
		if i!=1:
			slab(0.,-2.071+2.071*i,.661,.105,CREAM,.448,.038)
			if i==0: slab(0.,-2.071,.106,.66,CREAM,.452,.04)
		elif not low_detail:
			mark(0.,0.,.464,"L/R",.462,"204344")
	if low_detail:return
	# The driver surrounds slope down to a fabric baffle. Rings stay
	# outside the 3.55 cm moving cone and below the live channel lamps.
	bezel(0.,0.,23.483,10.116,4.717,.093,.136,.069,"498585")
	slab(0.,0.,1.845,6.264,"174245",.158,.039,.871,SOFT)
	for i in 3:
		band(0.,-2.071+2.071*i,.805,.062,"638075",.181,.025,METAL,32)
	for u in [-1.,1.]:
		var x:float=5.631*u
		band(x,0.,4.504,.169,"102e34",.158,.066,SOFT,56)
		band(x,0.,4.314,.064,"ebc37e",.281,.042,METAL,56)
		band(x,0.,3.943,.086,"65584b",.291,.026,METAL,48)
		band(x,0.,1.281,.061,"646967",.595,.024,SOFT,36)
		for i in 8:
			push(x,0.,.307,i*PI*.25)
			slab(0.,4.149,.329,.068,"8e693e",0.,.023,.021,METAL)
			pop()
		for i in 5:
			var xpos:float=u*(10.487+.216*i)
			var w:float=4.358-.467*i
			slab(xpos,0.,.098,w,"193f43",.156,.024,.044,SOFT)

func _reader() -> void:
	slab(0.,0.,13.83,19.343,"272d32",-.047,.155,.92)
	slab(-.321,-.736,10.902,15.579,"cec9ac",.09,.077,.204,INK)
	if low_detail:
		for i in 14:
			var w:=8.847 if i%5!=4 else 4.481
			slab(-4.794+w*.5,-5.716+i*.822,w,.133,"777564",.167,.01,0.,INK)
	else:
		bezel(0.,0.,13.49,19.017,.814,.058,.091,.042,"60605a")
		bezel(-.321,-.736,11.264,15.921,.367,.138,.1,.063,"596058")
		_leaf_page()
	for z in [-1.36,1.36]:
		if not low_detail:
			slab(5.981,z,.793,2.246,"151e23",.092,.038,.303,SOFT)
		slab(5.981,z,.584,2.054,"85877d",.071,.132,.223)
		if not low_detail:mark(5.981,z,.219,"›" if z>0. else "‹",.622,"22302c")
	mark(0.,8.26,.135,"L E A F",.426,"bbb9a9")

func _leaf_page():
	# The same first page and pear-tree etching shown by the live reader.
	# The refreshed e-ink display covers this retained image at y = .201.
	var ink:="36403a"
	mark(-.321,-7.573,.184,"T H E   O R C H A R D",.443,ink)
	for z in [-6.888,4.752]:slab(-.321,z,8.971,.044,ink,.169,.01,0.,INK)
	band(.944,-5.041,1.012,.042,ink,.169,.009,INK,42)
	for i in 9:
		slab(-.321,-4.217+.073*i,4.496-.171*i,.034,ink,.17,.011,.0,INK)
		var ray:=Vector2.from_angle(-PI*.5+sin(i*4.3)*.746)
		var tip:=Vector2(-.992,-4.061)+ray*(1.721+.361*cos(i*2.))
		line(-.992,-4.061,tip.x,tip.y,.051,ink,.17,.013,INK)
		var fork:=tip-ray*.674
		var leaf:=fork+ray.rotated(.834)*.743
		line(fork.x,fork.y,leaf.x,leaf.y,.037,ink,.17,.012,INK)
	mark(-.321,-2.659,.181,"The first frost",.735,ink)
	mark(-.321,-.062,.182,"Each morning, before the\nsun warmed the glass, we\ncounted the tracks below\nthe old pear tree.",.478,ink)
	mark(-.321,2.614,.182,"By Friday the smallest set\nled to our door.",.478,ink)
	mark(-.321,5.867,.182,"1",.444,ink)

func _phone() -> void:
	slab(0.,0.,8.921,15.872,VOID,-.031,.091,1.147,GLASS)
	slab(0.,0.,8.385,15.259,"14242a",.057,.03,.89,GLASS)
	reflection(0.,0.,8.236,15.156,.091,"2f4148","203037")
	slab(0.,-6.921,2.891,.52,"0c1114",.086,.016,.257,SOFT)
	slab(0.,6.979,3.166,.126,"4a646c",.084,.016,.051,GLASS)
	disk(1.101,-6.921,.182,"273946",.099,.021,GLASS,16)
	if low_detail:return
	bezel(0.,0.,8.943,15.849,1.123,.065,.01,.062,"78939d")
	bezel(0.,0.,8.515,15.387,.965,.068,.052,.044,"131a21")
	band(1.101,-6.921,.158,.039,"425d70",.107,.017,METAL,22)
	disk(1.052,-6.953,.051,"89b7c5",.12,.006,GLASS,12)
	slab(0.,-7.69,1.96,.162,"354652",.06,.038,.076,METAL)
	# The earpiece remains visible above the service report window.
	for i in 14:disk((i-6.5)*.121,-7.69,.043,VOID,.096,.014,SOFT,8)
	for i in 2:disk(-.991+i*.258,-6.921,.091,"233443",.103,.016,GLASS,16)

func _tablet() -> void:
	slab(0.,0.,18.894,24.491,VOID,-.067,.142,1.022,GLASS)
	slab(0.,0.,17.195,22.878,"213039",.071,.048,.694,GLASS)
	reflection(0.,0.,17.06,22.772,.121,"364853","2d3b46")
	disk(0.,-11.816,.155,"3d4e60",.076,.046,GLASS,14)
	for i in 3:
		slab(-7.451,-8.367+i*1.181,1.051,.849,["785b6a","525b6c","425359"][i],.122,.014,.071,GLASS)
	if low_detail:return
	bezel(0.,0.,18.871,24.453,1.033,.112,.035,.074,"b6a3b5")
	bezel(0.,0.,17.342,23.038,.746,.097,.078,.051,"2e3641")
	band(.0,-11.816,.24,.064,"776578",.08,.041,METAL,28)
	disk(-.047,-11.853,.052,"7395ac",.121,.018,GLASS,16)
	for u in [-1.,1.]:
		for i in 10:
			disk(u*(5.222+i*.207),-11.82,.056,"546072",.076,.031,SOFT,10)
	_swatch(-7.451,-8.367,0.)
	_swatch(-7.451,-7.186,.731)
	_swatch(-7.451,-6.005,1.312)

func _swatch(x:float,z:float,phi:float):
	push(x,z,.136,phi)
	line(-.232,.114,.038,-.118,.046,"9aa6af",.0,.011,GLASS)
	line(.038,-.118,.217,-.023,.046,"9aa6af",.0,.011,GLASS)
	pop()

func _arcade() -> void:
	slab(0.,0.,12.021,17.443,"dc564b",-.022,.269,1.592)
	slab(0.,-3.539,10.4,8.748,"2d3235",.204,.168,.82)
	slab(0.,-3.718,8.813,6.625,"253b41",.377,.072,.286,GLASS)
	reflection(0.,-3.718,8.654,6.547,.453,"3c555c","30474d")
	_imprint(0.,.182,.388,"P I P  8",.352,GOLD)
	disk(-2.853,3.496,1.679,"332d36",.208,.161,RESIN,28)
	# Keep the fixed socket below the moving gimbal cut (y = .451).
	disk(-2.853,3.496,1.307,VOID,.36,.083,SOFT,28)
	disk(-2.853,3.496,.936,GOLD,.437,.283,RESIN,28,.841)
	key(2.147,4.25,.878,.259,"ffce54",.314)
	key(3.984,2.633,.878,.259,"e6e3cc",.314)
	for i in 2: slab(-.774+i*1.548,6.292,1.16,.369,INK_DARK,.259,.161,.175)
	slots(3.117,6.784,6,.371,1.194,.108,.268,VOID)
	if low_detail:return
	bezel(0.,0.,11.573,17.019,1.376,.066,.201,.083,"ad353b")
	bezel(0.,-3.539,10.618,8.966,.937,.134,.226,.105,"933138",SOFT)
	bezel(0.,-3.718,9.141,6.924,.388,.104,.366,.069,"535b5a")
	# Eight gate notches on the housing align with the real stick sweeps.
	band(-2.853,3.496,1.81,.138,"c98c45",.228,.137,METAL,40)
	_register(-2.853,3.496,2.041,.249,8,"ffe1a4")
	band(-2.853,3.496,.678,.063,"d39345",.692,.037,RESIN,32)
	disk(-2.853,3.496,.596,"ffd769",.706,.045,RESIN,28,.543)
	band(2.147,4.25,1.103,.116,"993335",.245,.097,SOFT,32)
	band(3.984,2.633,1.103,.116,"993335",.245,.097,SOFT,32)
	_imprint(2.147,4.25,.648,"FIRE",.291,"713716")
	_imprint(3.984,2.633,.648,"JUMP",.291,"5c3630")
	for u in [-1.,1.]:
		bezel(.774*u,6.292,1.36,.569,.276,.074,.241,.071,"ab3236",SOFT)
	for i in 3:
		var z:=5.917+i*.374
		line(-4.732,z,-2.249,z+.951,.141,"ffbc67" if i==1 else "be3632",.25,.013,INK)
	bezel(3.117,6.784,2.526,1.675,.454,.064,.237,.048,"aa3638",SOFT)

func _handheld() -> void:
	slab(0.,0.,25.812,10.841,"49435c",-.046,.219,2.481)
	slab(0.,0.,14.217,10.071,INK_DARK,.111,.149,.79,SOFT)
	slab(0.,0.,13.412,8.61,"26333a",.251,.052,.29,GLASS)
	reflection(0.,0.,13.29,8.542,.306,"3d4f59","36444e")
	for u in [-1.,1.]:
		slab(9.799*u,0.,5.056,10.481,"64af97" if u<0 else "d07957",.118,.163,2.212)
		disk(9.789*u,2.016*u,1.439,VOID,.273,.102,SOFT,24)
		disk(9.789*u,2.016*u,1.041,"42444b",.371,.231,SOFT,24)
		band(9.789*u,2.016*u,.89,.091,"62626a",.591,.049,SOFT,20)
	cross_pad(-9.79,2.031,1.369,.268)
	for i in 4:
		var x:=9.771+cos(i*PI*.5)*1.166
		var z:=-1.971+sin(i*PI*.5)*1.166
		key(x,z,.53,.274,INK_DARK)
		if not low_detail:
			band(x,z,.687,.081,"8c4739",.274,.051,SOFT,28)
			mark(x,z,.504,["B","A","X","Y"][i],.397,"f5e4b7")
	if low_detail:return
	bezel(0.,0.,14.411,10.277,.894,.097,.147,.063,"211f30",SOFT)
	bezel(0.,0.,13.673,8.886,.391,.104,.223,.077,"454b58")
	_imprint(0.,4.68,.272,"COAST   GO",.286,"adb4ac")
	band(-9.79,2.031,1.557,.134,"378573",.27,.047,SOFT,36)
	for u in [-1.,1.]:
		var x:float=9.789*u
		var z:float=2.016*u
		var grip:="428d7b" if u<0. else "9b5038"
		# Fixed collar and travelling thumb pad must split at r = 1.13.
		band(x,z,1.589,.152,grip,.272,.061,SOFT,36)
		band(x,z,1.363,.053,"566266",.352,.039,METAL,36)
		band(x,z,.757,.05,"31343b",.592,.041,SOFT,28)
		for i in 16:
			var theta:=i*TAU/16.
			disk(x+.577*cos(theta),z+.577*sin(theta),.058,"57565e",.596,.047,SOFT,10)
		bezel(u*9.799,0.,4.942,10.324,2.14,.067,.246,.062,grip,SOFT)
		for j in 2:
			var rz:=4.01 if j else -4.01
			for i in 7:
				disk(x+(i-3)*.212,rz,.058,grip,.278,.032,SOFT,12)
			for i in 5:
				disk(x+(i-2)*.212,rz*1.048,.048,grip,.279,.036,SOFT,10)

func _synth() -> void:
	slab(0.,0.,33.24,15.894,"343b40",-.029,.316,.422)
	for u in [-1.,1.]: slab(16.43*u,0.,.86,15.877,"955238",.113,.459,.33)
	for i in 15:
		slab((i-7)*2.063,3.15,1.948,8.647,CREAM,.236,.401,.12)
	for i in 14:
		if i%7 in [2,6]: continue
		# The black key underside clears the white key cut at y = .648.
		slab((i-6.5)*2.063,1.301,1.104,5.036,VOID,.652,.448,.111)
	for i in 7:
		dial(-13.793+i*2.351,-4.166,.819,.278,.757,INK_DARK,CREAM,sin(i*.673),false)
	for i in 4:
		for j in 2:
			slab(4.131+i*3.061,-5.74+j*2.776,2.524,2.247,"ebb758" if j else "b96249",.291,.491,.303)
	_imprint(-7.631,-1.985,.307,"L A R K   /   25",.33,CREAM)
	if low_detail:return
	# Edge keys and raised note cheeks. Fixed print stops before either
	# moving pad bank. None of the panel ink is cut into key meshes.
	for u in [-1.,1.]:
		for i in 3:
			var x:float=(16.217+i*.213)*u
			slab(x,0.,.048,14.964,"723e2c",.57,.014,.0,INK)
		slab(15.68*u,-4.445,.095,5.621,"bf884f",.284,.031,.0,METAL)
		slab(-7.63+5.71*u,-1.982,4.313,.059,"8d9394",.287,.014,.0,INK)
	slab(0.,-1.345,31.303,.153,"bf6749",.282,.02,.059,SOFT)
	slab(0.,-7.382,31.173,.053,"b57a4c",.282,.034,.0,METAL)
	for i in 7:
		var x:float=-13.793+i*2.351
		band(x,-4.166,.956,.076,"6a6a60",.29,.088,METAL,32)
		_register(x,-4.166,1.119,.29,13,"d9c692",.869,4.898)
		var symbol:String=["ATT","DEC","SUS","REL","CUT","RES","VOL"][i]
		_imprint(x,-6.23,.308,symbol,.303,"d7cbac")
	for i in 4:
		for j in 2:
			var x:float=4.131+i*3.061
			var z:float=-5.74+j*2.776
			bezel(x,z,2.813,2.542,.418,.114,.282,.02,"1c282f",SOFT)
			# Small rubber returns along the thumb edge of each pad.
			var color:="c28142" if j else "903e33"
			slab(x,z+.782,1.537,.072,color,.774,.024,.033,SOFT)

func _laptop() -> void:
	slab(0.,0.,33.149,22.346,"758795",-.062,.139,.858,METAL)
	slab(0.,-10.391,28.976,.616,"2a333c",.012,.084,.192,SOFT)
	for i in 3:
		var z := -.552+i*.659
		line(-2.246,z,.0,z-1.319,.223,"c2c7bd",.068,.034,METAL)
		line(.0,z-1.319,2.246,z,.223,"c2c7bd",.068,.034,METAL)
	mark(0.,2.141,.096,"G R O V E",.48,"d6d5c6")
	if low_detail:return
	bezel(0.,0.,32.988,22.23,.801,.081,.057,.06,"a8b3b4")
	bezel(0.,0.,32.728,21.971,.699,.046,.066,.023,"535e68",SOFT)
	# The real display hinge folds this outside leaf up for memory tests.
	for u in [-1.,1.]:
		var x:float=12.032*u
		slab(x,-10.391,4.258,.775,"434b51",.072,.045,.189,METAL)
		slab(x,-10.391,4.026,.603,"9ea7ac",.108,.019,.127,METAL)
		for j in [-1.,1.]:
			slab(x+1.698*j,-10.391,.107,.644,"45515b",.111,.018,.0,SOFT)
	slab(0.,-10.391,18.676,.147,"202d32",.092,.017,.069,SOFT)
	slab(0.,10.796,7.671,.13,"4c5962",.077,.023,.064,SOFT)

func _mini() -> void:
	slab(0.,0.,16.943,14.813,"e5dbbf",-.038,.134,1.304)
	for i in 17:
		slab(-6.773+i*.847,0.,.594,12.631,"a26641",.089,.059,.256)
	slab(.0,.0,7.013,4.218,"e2d8ba",.106,.052,.491)
	mark(0.,0.,.161,"G R O V E",.72,"624630")
	if low_detail:return
	bezel(0.,0.,16.632,14.481,1.174,.096,.083,.04,"b19166")
	for i in 17:
		var x:float=(i-8)*.847
		# Extruded slats thin towards the light. Split the recess before
		# the centre plate to avoid a grille cut across the badge.
		if absf(x)<3.55:
			for u in [-1.,1.]:_slat(x,4.169*u,3.882)
		else:_slat(x,0.,12.207)
	bezel(0.,0.,6.748,3.966,.383,.087,.138,.021,"a27952")
	for u in [-1.,1.]:
		slab(0.,1.109*u,4.89,.063,"c2996b",.147,.013,.0,INK)

func _slat(x:float,z:float,length:float):
	slab(x,z,.348,length,"563d32",.143,.011,.163,SOFT)
	slab(x-.191,z,.041,length-.291,"d49a61",.147,.01,.0,METAL)

func _gpu() -> void:
	slab(0.,0.,28.385,13.093,"373f46",-.254,.28,.666)
	for i in [-1.,1.]:
		push(i*6.554,0.,.008,0.,0.,0.,Vector3(1.,.388,1.))
		fan(0.,0.,5.822,0.,"b96635",11)
		pop()
	for i in [-1.,1.]:
		slab(0.,i*5.947,23.934,.291,"d5753c",.019,.076,.129,METAL)
	if low_detail:return
	# Spun fan rings sit outside the moving blade cut, r = 5.572.
	bezel(0.,0.,28.204,12.937,.569,.111,.023,.079,"242b33",SOFT)
	for u in [-1.,1.]:
		var x:float=u*6.554
		band(x,0.,5.92,.167,"242b32",.037,.141,SOFT,64)
		band(x,0.,5.896,.058,"697177",.165,.046,METAL,64)
		for j in 2:
			var z:=1. if j else -1.
			line(11.853*u,z*5.947,13.52*u,z*4.284,.296,"d5753c",.021,.078,METAL)
			line(11.639*u,z*5.497,13.198*u,z*3.939,.097,"828583",.027,.058,METAL)
			for i in 3:
				var d:float=2.829+i*.655
				line((.581+i*.503)*u,z*d,(1.574+i*.503)*u,z*4.991,.237,"23292d",.025,.048,SOFT)
		slab(13.532*u,0.,.363,7.627,"20262d",.022,.093,.169,SOFT)
		for i in 13:
			slab(13.532*u,(i-6)*.518,.29,.179,"50575c",.106,.049,.021,METAL)
	# Central stamped spine. Its two chevrons echo the rear support frame.
	for i in 2:
		var z:float=i*.47-.242
		line(-.392,z-.154,0.,z+.129,.114,"df8242",.047,.061,METAL)
		line(0.,z+.129,.392,z-.154,.114,"df8242",.047,.061,METAL)
