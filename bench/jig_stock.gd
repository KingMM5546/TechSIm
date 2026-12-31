extends "res://bench/neighborhood/detail.gd"
## The service mat is a common measuring tool. Its tray, wells, fastener cups
## and swappable fixtures are cached at their working dimensions. Keep heights
## identical to the moving and touch surfaces in jig.gd.
const WIRE_COLORS:=[VERMILION,"1c2428","deb24c"]

func rail(parent:Node3D) -> void:
	part(parent,"ServiceMat_Rail",_frame)

func _frame() -> void:
	slab(0.,0.,41.59,19.01,"392921",0.,.311,.654,SOFT)
	slab(0.,0.,41.49,18.91,"a86d42",.232,.144,.617,METAL)
	bezel(0.,0.,41.427,18.841,.526,.085,.365,.066,"daae73")
	slab(0.,0.,41.226,18.651,"29554e",.288,.126,.47,SOFT)
	bezel(0.,0.,41.003,18.418,.393,.044,.405,.023,"102c27",SOFT)
	# Recessed slotted lock pins at the corners of the fixture.
	for x in [-20.11,20.11]:
		for z in [-8.742,8.742]:
			disk(x,z,.308,"112e2e",.413,.041,SOFT,20)
			disk(x,z,.236,"a27038",.453,.093,METAL,24,.181)
			disk(x,z,.181,"d4ae67",.544,.021,METAL,24)
			push(x,z,.564,.728 if x*z>0. else -.517)
			slab(0.,0.,.287,.062,"533718",0.,.014,.024,INK)
			pop()
	for u in [-1.,1.]:
		slab(10.11*u,-8.679,.028,.651,"75978a",.414,.014,0.,INK)
		for i in 3:slab(u*(19.497-.211*i),-8.679,.091,.34-.062*i,"bc9d65",.415,.012,.028,METAL)
		for i in 35:
			slab((i+1)*.527*u,8.635,.031,.283 if i%5==4 else .144,"86a49b",.414,.011,0.,INK)
	slab(0.,8.643,.565,.084,"b5a77d",.414,.013,.029,METAL)

func well(parent:Node3D,w:float,d:float,tone:String) -> void:
	part(parent,"ServiceMat_%s_%d_%d"%[tone,roundi(w*1000),roundi(d*1000)],_well.bind(w,d,tone))

func _well(w:float,d:float,tone:String) -> void:
	slab(0.,0.,w,d,"102925",-.234,.206,.318,SOFT)
	# A folded nickel lip around an anti-static insert.
	bezel(0.,0.,w-.038,d-.038,.353,.069,-.059,.107,"728379" if tone!="245346" else "a3c8ab")
	slab(0.,0.,w-.184,d-.184,"0e2421",-.103,.118,.282,SOFT)
	slab(0.,0.,w-.318,d-.315,tone,-.054,.073,.197,SOFT)
	if w>18.:
		for u in [-1.,1.]:
			for v in [-1.,1.]:
				var x:float=(w*.5-.482)*u
				var z:float=(d*.5-.531)*v
				slab(x,z-v*.21,.048,.475,"ba985c",.02,.014,0.,METAL)
				slab(x-u*.27,z,.596,.048,"ba985c",.02,.014,0.,METAL)
		if w<22.:
			for x in [-9.174,9.174]:
				for i in 21:
					slab(x,-5.202+.451*i,.376 if i%5==0 else .182,.027,"638378",.02,.012,0.,INK)
			for j in [-5.99,5.915]:
				slab(0.,j,17.431,.031,"4b685f",.02,.014,0.,INK)
	elif w>10.:
		for z in [-6.911,-1.072,3.851]:
			slab(0.,z,w-.883,.037,"50695f",.021,.022,.015,INK)
		# A shallow outline is still visible when a part has been installed.
		for r in [[0.,-4.43,8.276,4.567],[-2.227,1.786,4.652,2.07],[0.,5.315,8.562,1.924]]:
			bezel(r[0],r[1],r[2],r[3],.233,.038,.019,.023,"557870",SOFT)
	else:
		# Header and datum pin identify the position without a floating decal.
		var z:=-d*.5+.468
		slab(0.,z,w-.47,.673,"1c433c" if tone!="245346" else "336b58",.016,.027,.147,SOFT)
		for x in [-(w*.5-.519),w*.5-.519]:
			disk(x,z,.086,"cfaa68",.042,.018,METAL,14)
		for x in [-(w*.5-.461),w*.5-.461]:
			slab(x,.255,.041,minf(.854,d*.185),"587369",.019,.014,0.,INK)

func badge(parent:Node3D,width:float,tone:String) -> void:
	part(parent,"ServiceMat_Key_%s_%d"%[tone,roundi(width*1000)],_badge.bind(width,tone))

func _badge(w:float,col:String) -> void:
	slab(0.,0.,w+.127,1.031,"0e1d1c",-.117,.102,.209,SOFT)
	slab(0.,0.,w,.901,"ca9f63",-.066,.101,.165,METAL)
	slab(0.,0.,w-.12,.797,col,.016,.034,.112,RESIN)
	for x in [-1.,1.]:
		for i in 3:slab((w*.5-.189-i*.082)*x,0.,.033,.338,"e8c496",.051,.012,.009,INK)

func ferrule(parent:Node3D) -> void:
	part(parent,"ServiceMat_Insert",_ferrule)

func _ferrule() -> void:
	disk(0.,0.,.526,"0f1719",-.009,.121,SOFT,24)
	disk(0.,0.,.469,"795730",.111,.071,METAL,24,.445)
	band(0.,0.,.443,.172,"c59155",.177,.027,METAL,24)
	band(0.,0.,.454,.027,"edd092",.199,.011,METAL,24)
	disk(0.,0.,.268,"151d1e",.177,.032,SOFT,20)
	for i in 8:
		push(0.,0.,.206,TAU*i/8.)
		slab(0.,.379,.028,.097,"62442c",0.,.007,0.,INK)
		pop()

func socket(parent:Node3D) -> void:
	part(parent,"ServiceMat_J1",_socket)

func _socket() -> void:
	slab(0.,0.,1.746,1.392,"afa68e",-.28,.521,.152,RESIN)
	bezel(0.,0.,1.755,1.402,.138,.146,.236,.148,"f1e5c9",RESIN)
	slab(-.028,0.,1.483,1.105,"38342e",.231,.043,.103,SOFT)
	for i in WIRE_COLORS.size():
		var z:=(i-1)*.308
		slab(-.012,z,1.252,.119,"d9a864",.279,.075,.035,METAL)
		slab(.446,z,.263,.138,"ffdb8c",.35,.062,.033,METAL)
		slab(.914,z,.239,.142,"b4b5b1",-.155,.113,.055,METAL)
	for s in [-1.,1.]:
		slab(.54,.632*s,.295,.173,"e3d6b9",.347,.164,.042,RESIN)
		slab(-.289,.648*s,.556,.156,"bdb299",.369,.071,.044,RESIN)

func plug(parent:Node3D,askew:bool) -> void:
	part(parent,"ServiceMat_Plug_"+str(int(askew)),_plug.bind(askew))

func _plug(askew:bool) -> void:
	slab(0.,0.,1.698,1.284,"e4d9bf",-.311,.622,.143,RESIN)
	for i in WIRE_COLORS.size():
		slab(-.321+i*.231,0.,.112,.939,"baaa8e",.308,.114,.033,RESIN)
		slab(-.716,(i-1)*.303,.222,.201,"796b56",.302,.032,.056,SOFT)
		slab(-.711,(i-1)*.303,.136,.097,"cb974b",.33,.012,0.,METAL)
	slab(.548,0.,.178,1.134,"eb7150" if askew else "32675a",.305,.033,.027,INK)
	bezel(0.,0.,1.581,1.181,.097,.037,.296,.034,"bfb094",RESIN)

func pen(parent:Node3D) -> void:
	part(parent,"ServiceMat_ContactPen",_pen)

func _pen() -> void:
	push(0.,0.,0.,0.,0.,-PI*.5)
	disk(0.,0.,.426,"f4ebd2",-2.288,5.746,RESIN,32)
	disk(0.,0.,.224,"e2d4b8",-3.512,1.24,SOFT,24)
	disk(0.,0.,.222,"fff6e4",-3.721,.231,SOFT,24,.227)
	disk(0.,0.,.243,"dadbd3",-3.199,.885,METAL,24,.423)
	disk(0.,0.,.451,"214d45",-2.34,1.286,SOFT,28)
	for i in 9:
		disk(0.,0.,.47,"2f6755",-2.242+.124*i,.063,RESIN,28)
	for j in [-2.378,-1.115,2.357]:
		disk(0.,0.,.461,"d5a15f",j,.097,METAL,28)
	disk(0.,0.,.476,"265748",2.421,1.071,RESIN,32,.429)
	disk(0.,0.,.432,"193d35",3.479,.155,SOFT,32,.398)
	pop()
	mark(.51,0.,.435,"C O N T A C T",.291,"28473b")
	for i in 3:slab(1.78+i*.159,0.,.081,.368,"38946c",.412,.026,.018,INK)

