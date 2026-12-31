extends "res://bench/neighborhood/faces.gd"
## The Grove L14 opened for diagnostics. Both halves use the case finishes
## and local centimetres of the closed model. F5 through F8 are separate
## travelling keys, retained by the fixture in live/thermal.gd.

func draw_screen():
	slab(0.,-10.476,33.093,21.416,"536672",-.403,.484,.721,METAL)
	bezel(0.,-10.476,33.018,21.341,.683,.091,.055,.062,"9eabb2")
	slab(0.,-10.546,32.558,20.927,"121a1e",.063,.05,.516,SOFT)
	# Anodised reveal and a rubber light seal. The live pixels sit at .159.
	bezel(0.,-11.086,31.618,18.308,.261,.084,.092,.055,"455359")
	slab(0.,-11.086,31.473,18.16,"0e1418",.102,.042,.171,GLASS)
	# Unlit webcam, optical coating and a pair of microphone apertures.
	slab(0.,-20.47,3.416,.541,"222d35",.107,.024,.258,SOFT)
	band(0.,-20.47,.219,.043,"56626a",.128,.036,METAL,24)
	disk(0.,-20.47,.177,VOID,.132,.022,GLASS,24)
	disk(0.,-20.47,.104,"39536a",.148,.035,GLASS,18)
	disk(-.038,-20.506,.037,"7390a3",.182,.014,GLASS,12)
	for u in [-1.,1.]:
		disk(u*.962,-20.47,.081,VOID,.132,.017,SOFT,14)
		slab(11.981*u,-1.313,3.472,.125,"293538",.109,.043,.059,SOFT)
	_imprint(0.,-1.305,.129,"G R O V E",.436,"abb9b9")

func draw_keyboard():
	slab(0.,0.,32.944,22.216,"798c9a",-.121,.226,.733,METAL)
	bezel(0.,0.,32.813,22.077,.664,.077,.067,.056,"adbac1")
	slab(0.,-3.293,30.49,11.901,"556673",.099,.061,.382,METAL)
	bezel(0.,-3.293,30.426,11.839,.352,.084,.129,.052,"a5b1b5")
	slab(0.,-3.293,30.181,11.598,"18222a",.128,.083,.283,SOFT)
	# The screen barrel remains anchored to the palm rest.
	for side in [-1.,1.]:
		_hinge(12.22*side)
		_grille(15.769*side)
	slab(0.,-10.383,18.678,.575,"4a5a66",.103,.076,.245,METAL)
	slots(0.,-10.383,63,.287,.393,.133,.181,"192630")
	_trackpad()
	# Shared key die with Aster, pressed into a shallow scissor switch deck.
	for i in 8:
		var x:=(-13.148 if i<4 else 7.232)+1.972*(i%4)
		_cap(x,-7.992,1.862,1.518,"F"+str(i+1 if i<4 else i+5),true)
	for row in ROWS.size():
		var left:=-14.826
		for i in ROWS[row].size():
			var width:float=ROWS[row][i]*1.85325
			var key:=""
			if i in MODIFIERS[row]:
				key=MODIFIERS[row][i].to_upper()
				if row==4 and i>=5:key=["CTRL","←","↓","→","PGDN"][i-5]
			elif row<4:key=LETTERS[row][i]
			_cap(left+width*.5,-6.112+1.873*row,width-.132,1.712,key,i in MODIFIERS[row])
			left+=width

func _cap(x:float,z:float,w:float,d:float,key:String,modifier:bool):
	var profile:=[Vector3(.153,.204,-PI*.5),Vector3(.177,.257,0.),
		Vector3(.147,.485,.134),Vector3(.124,.528,.799),Vector3(.079,.549,PI*.5)]
	var inlay:=Vector2(w,d)*.5-Vector2.ONE*.177
	_rim(_bucket(RESIN),Vector3(x,0.,z),inlay,3,profile,Color("303c43" if modifier else "222d33"))
	var ink:="e0e4da"
	if key=="":
		slab(x,z+.251,3.14,.061,"49555c",.549,.012,.0,INK)
	elif key in ["↑","←","↓","→"]:
		push(x,z,.558,PI*.5*["↑","←","↓","→"].find(key))
		line(0.,-.361,0.,.326,.079,ink,.0,.01)
		for side in [-1.,1.]:line(side*.226,-.123,0.,-.361,.079,ink,.0,.01)
		pop()
	elif key=="\\":
		line(x-.142,z-.294,x+.142,z+.294,.084,ink,.553)
	elif modifier:
		var wscale:=minf(.919,(w-.314)/(.503*key.length()))
		push(x,z,.56,0.,0.,0.,Vector3(wscale,1.,1.))
		_imprint(0.,0.,0.,key,.503,ink)
		pop()
	else:
		_imprint(x-.033,z-.052,.562,key,.62,ink)
		if key in ["F","J"]:slab(x,z+.47,.511,.071,"9ba8a9",.548,.034,.033)

func _hinge(x:float):
	push(x-2.22,-10.532,.467,0.,0.,-PI*.5)
	disk(0.,0.,.481,"1b262c",0.,4.44,SOFT,24)
	disk(0.,0.,.499,"536570",.21,4.02,METAL,24)
	for y in [.322,3.953]:
		disk(0.,0.,.517,"939fa5",y,.164,METAL,24)
	pop()

func _grille(x:float):
	slab(x,-3.294,.688,10.672,"637886",.098,.026,.339,METAL)
	bezel(x,-3.294,.809,10.801,.397,.053,.101,.029,"96a7b0")
	dot_grid(x,-3.294,3,61,.19,.058,.127,"1b2c34")

func _trackpad():
	slab(0.,6.604,13.732,7.034,"475967",.101,.066,.46,METAL)
	bezel(0.,6.604,13.701,7.008,.449,.096,.131,.052,"afbdc1")
	slab(0.,6.604,13.481,6.777,"34434d",.133,.05,.333,SOFT)
	slab(0.,6.604,13.283,6.584,"8c9fae",.144,.059,.263,RESIN)
	slab(0.,10.769,6.531,.235,"516571",.103,.042,.113,METAL)
	slab(0.,10.726,5.929,.077,"93a4ae",.144,.011,.038,METAL)
