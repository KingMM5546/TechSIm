extends "res://bench/neighborhood/detail.gd"
## Tactile fittings for the field instruments. One cached mesh per physical
## part, not per stroke. The front datum of a clamshell is y = 0.
const GASKET:="192427"
const NICKEL:="a5aeab"
const ETCH:="596763"
const BOOT:="21272a"
const CAP:="374653"

func _key(tag:String,v:Vector2)->String:
	return "Fixture_%s_%d_%d"%[tag,roundi(v.x*10000),roundi(v.y*10000)]

func shell(parent:Node3D,v:Vector2,skin:String,h:float) -> void:
	var key:=_key("body_"+skin+"_"+str(roundi(h*10000)),v)
	part(parent,key,_shell.bind(v.x,v.y,skin,h))

func _shell(w:float,d:float,skin:String,h:float) -> void:
	var rad:=clampf(minf(w,d)*.072,.271,.721)
	var small:=d<5.
	var light:=Color(skin).get_luminance()>.53
	slab(0.,0.,w,d,BOOT,-h,h*.861,rad,SOFT)
	slab(0.,0.,w-.104,d-.104,"565f60",-h*.349,h*.213,rad*.962,METAL)
	slab(0.,0.,w-.174,d-.174,skin,-h*.355,h*.355,rad*.902,RESIN)
	bezel(0.,0.,w-.083,d-.083,rad,.064,-h*.218,.086,"162326",SOFT)
	if not small:
		bezel(0.,0.,w-.357,d-.357,rad*.813,.035,-.006,.022,"a29d86" if light else "6c7772",INK)
	# The slot in each screw is recessed between two reflecting shoulders.
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			push(sx*(w*.5-.53),sz*(d*.5-.53),0.,sx*sz*.66)
			disk(0.,0.,.197,"4e524a",-.004,.029,SOFT,20)
			disk(0.,0.,.156,"96998e",.026,.061,METAL,20,.112)
			slab(0.,0.,.192,.049,"252a2d",.084,.011,0.,INK)
			slab(0.,.032,.16,.012,"d8dad3",.087,.006,0.,INK)
			pop()
		if not small:
			# The elastic side moulding leaves the front plane fully clear.
			for sign_z in [-1.,1.]:
				for i in 5:
					var z:float=sign_z*(d*.5-1.047-.187*i)
					slab(sx*(w*.5-.047),z,.202,.107,BOOT,-.804*h,.522*h,.043,SOFT)
	# Stamped reference bands next to the LV meter display.
	if w>14.9 and w<15.2 and d>22.:
		for sx in [-1.,1.]:
			slab(4.518*sx,-10.369,1.494,.047,"8a8775",.002,.012,0.,INK)
			for i in 3:
				slab((6.619-i*.22)*sx,9.987,.082,.295,"8b8873",.001,.018,.019,INK)

func switch_key(parent:Node3D,v:Vector2,col:String) -> void:
	part(parent,_key("cap_"+col,v),_button.bind(v.x,v.y,col))

func _button(w:float,d:float,col:String) -> void:
	var rad:=clampf(minf(w,d)*.11,.081,.236)
	var top:=Color(col)
	var dark:=top.darkened(.326).to_html(false)
	slab(0.,0.,w,d,dark,0.,.234,rad,SOFT)
	slab(0.,-.013,w-.035,d-.047,col,.154,.176,rad*.921,RESIN,.072)
	if w>2. and d>1.2:
		slab(0.,d*.5-.113,w-.42,.038,dark,.328,.008,0.,INK)
		slab(0.,-d*.5+.105,w-.42,.023,top.lightened(.207).to_html(false),.327,.008,0.,INK)

func optics(parent:Node3D,extent:Vector2) -> void:
	part(parent,_key("lens",extent),_optics.bind(extent.x,extent.y))

func _optics(w:float,d:float) -> void:
	slab(0.,0.,w+.615,d+.615,GASKET,-.209,.169,.266,SOFT)
	bezel(0.,0.,w+.503,d+.503,.214,.082,-.071,.077,"7e8985")
	bezel(0.,0.,w+.34,d+.34,.151,.137,-.063,.075,"263438",RESIN)
	slab(0.,0.,w+.087,d+.087,"0d1b1f",-.071,.058,.042,GLASS)
	# Cut a fine reflected line in the lip; no bright glare across the text.
	slab(0.,d*.5+.088,w-.12,.026,"586561",.011,.009,0.,METAL)

func load_knob(parent:Node3D) -> void:
	part(parent,"Fixture_LoadDial",_knob)

func _knob() -> void:
	disk(0.,0.,2.641,BOOT,-.025,.591,SOFT,72,2.601)
	for i in 44:
		push(0.,0.,0.,TAU*i/44.)
		slab(0.,2.612,.141,.222,"313c3c",.056,.474,.069,SOFT)
		pop()
	disk(0.,0.,2.483,"9a9f99",.541,.19,METAL,72,2.353)
	band(0.,0.,2.337,.091,"414d4d",.726,.073,METAL,72)
	disk(0.,0.,2.277,"354349",.697,.137,RESIN,72,2.215)
	band(0.,0.,2.169,.044,"627073",.833,.018,METAL,72)
	disk(0.,0.,1.834,"2a3639",.834,.054,SOFT,64,1.791)
	disk(0.,0.,1.638,"515d60",.887,.055,METAL,64,1.593)
	band(0.,0.,1.541,.046,"717976",.94,.019,METAL,64)
	for i in 6:band(0.,0.,.963+i*.086,.017,"626d6d",.941,.009,METAL,56)
	slab(1.634,0.,1.714,.361,"1a252a",.831,.141,.117,SOFT)
	slab(1.666,0.,1.601,.226,"f0ac49",.942,.088,.092,RESIN)
	disk(.0,.0,.191,"d6ad72",.938,.083,METAL,24,.127)

func scale_marks(parent:Node3D) -> void:
	part(parent,"Fixture_LoadWattage",_scale_marks)

func _scale_marks() -> void:
	band(0.,0.,4.58,.11,"707874",.162,.069,METAL,90)
	band(0.,0.,4.492,.049,"ccb083",.217,.024,METAL,90)
	band(0.,0.,3.206,.065,"101d24",.333,.079,SOFT,72)
	for i in 40:
		if i%4==0:continue
		var mid:=i%2==0
		push(0.,0.,.439,PI*1.25-PI*1.5*i/40.)
		slab(3.291,0.,.192 if mid else .112,.041,"abab9f" if mid else "93968a",0.,.02,0.,INK)
		pop()

func meter_plate(parent:Node3D) -> void:
	part(parent,"Fixture_Probes",_meter_plate)

func _meter_plate() -> void:
	for side in [-1.,1.]:
		var x:float=4.161*side
		var col:="ae4738" if side>0. else "283337"
		slab(x,5.185,1.693,5.899,"b2ad96",.006,.139,.424,RESIN)
		bezel(x,5.185,1.56,5.784,.453,.093,.131,.153,"989984",METAL)
		slab(x,5.185,1.389,5.648,"65685c",.123,.064,.342,SOFT)
		slab(x,5.361,1.207,4.487,"53574f",.181,.027,.297,SOFT)
		for z in [4.167,6.53]:
			for lip in [-1.,1.]:
				slab(x+.611*lip,z,.189,.375,"b9b69f",.223,.369,.071,RESIN)
		slab(x,2.586,.826,.128,col,.213,.026,.056,RESIN)
		# A moulded boot and strain relief at each cable termination.
		var port:float=1.464*side
		disk(port,8.343,.854,"514e43",0.,.146,SOFT,28,.796)
		disk(port,8.343,.777,"9ba09a",.127,.129,METAL,32,.743)
		disk(port,8.343,.661,col,.243,.476,SOFT,32,.574)
		for i in 3:band(port,8.343,.391-.034*i,.105,col,.653+.094*i,.114,RESIN,24)
		mark(port*1.976,8.511,.039,"+" if side>0. else "−",.67,col)
	# Signal sockets are insulated wells with a visible annular seat.
	for i in 3:
		var x:=(i-1)*4.733
		var col:String=[BOOT,"424b48","be5543"][i]
		disk(x,.304,1.217,"938c73",.018,.162,METAL,32,1.163)
		band(x,.304,1.071,.283,col,.151,.221,RESIN,36)
		band(x,.304,.811,.176,"262826",.159,.196,SOFT,32)
		band(x,.304,.703,.196,"d8ac60",.243,.146,METAL,32)
		band(x,.304,.748,.052,"efc372",.364,.044,METAL,36)
		disk(x,.304,.513,"161d1d",.127,.212,SOFT,28)
		disk(x,.304,.231,"b78442",.337,.066,METAL,20)
		disk(x,.304,.101,"40372e",.397,.011,INK,20)
	for i in 5:
		slab(0.,8.994+i*.187,1.353,.098,"868273",.001,.016,.04,SOFT)

func probe(parent:Node3D,red:bool) -> void:
	part(parent,"Fixture_Probe"+str(int(red)),_probe.bind(red))

func _probe(red:bool) -> void:
	var ink:="bf4538" if red else "202c30"
	var edge:="93342c" if red else "162023"
	push(0.,0.,0.,0.,PI*.5-.102)
	disk(0.,0.,.047,"c2c8c1",-.051,.301,METAL,18,.131)
	disk(0.,0.,.148,ink,.203,.912,RESIN,24,.252)
	disk(0.,0.,.594,edge,.927,.287,SOFT,32,.568)
	disk(0.,0.,.614,ink,1.034,.096,RESIN,36)
	disk(0.,0.,.429,ink,1.178,2.954,RESIN,28,.368)
	disk(0.,0.,.427,edge,1.469,.092,SOFT,32)
	disk(0.,0.,.445,"beb9a8",1.573,.076,METAL,28)
	for k in 8:
		disk(0.,0.,.423-.003*k,edge,2.323+k*.168,.079,SOFT,32)
	disk(0.,0.,.384,edge,3.875,.256,SOFT,28,.294)
	for i in 4:disk(0.,0.,.286-.031*i,edge,4.085+i*.107,.168,SOFT,24)
	pop()

