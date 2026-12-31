extends "res://specialists/fabrication.gd"
## A recovered resonator and its translator collar. Centimetres in the
## cradle. The sensing side fits in the .32 cm recess on the stand.
const K=preload("res://specialists/instruments.gd")
const IVORY:="e0d4bd"
const AURIC:="b99c68"
const INLAY:="9c8269"
const FLOOR:="202b3c"
const BRONZE:="7c655d"
const STAR:="c5faff"
const SOOT:="151826"
const VEIN:="896793"
const OPAL:="86aab5"

var root:Node3D
var index:=0
var kind:=""
var title:=""
var pigment:=""

func build(at:Node3D,id:String,p:int,mono:Font,copy:Font)->Node3D:
	root=at
	pearl=true
	index=p
	kind=K.repair(id,p)
	title=K.CODES[p]+"   "+K.module(id,p).to_upper()
	pigment={"orbit":"253850","weave":"413451","chorus":"224448"}[kind]
	tiny=mono
	printed=copy
	# The convex collar sits against the top spring. Ceramic flanges at
	# the sides are the only parts that bear against the laboratory clamp.
	slab(0.,0.,3.532,4.361,BRONZE,-.025,.111,.97,METAL)
	slab(0.,0.,3.573,4.404,IVORY,.052,.093,.978,GLASS)
	slab(0.,0.,3.438,4.316,INLAY,.142,.039,.926,METAL)
	slab(0.,0.,3.353,4.203,pigment,.175,.026,.879,GLASS)
	_ribs(true)
	_connector(.147)
	_collar(.243)
	bake(root,"Receiver")
	disk(1.273,1.622,.082,AQUA,.271,.038,LAMP)
	var status:=bake(root,"Readback")
	push(0.,0.,0.,0.,0.,PI)
	slab(0.,0.,3.443,4.29,AURIC,.017,.038,.939,METAL)
	slab(0.,0.,3.334,4.198,pigment,.052,.024,.857,GLASS)
	_ribs(false)
	_connector(.036)
	_collar(.087)
	disk(.0,-.076,1.203,AURIC,.069,.039,METAL,62)
	disk(.0,-.076,1.133,SOOT,.103,.014,GLASS,60)
	match kind:
		"orbit":_tide()
		"weave":_sky()
		"chorus":_crown()
	pop()
	bake(root,"Resonator")
	return status

func _collar(level:float):
	slab(.0,-1.706,2.427,.512,AURIC,level,.041,.163,METAL)
	slab(.0,-1.706,2.341,.448,DEEP,level+.038,.031,.147,SOFT)
	mark(.0,-1.684,level+.082,title,.239,STAR)
	# The small ring of contact points is also the orientation mark.
	for j in index+1:
		var x:float=(j-index*.5)*.267
		disk(x,1.561,.102,BRONZE,level,.031,METAL,16)
		disk(x,1.561,.058,ICE,level+.033,.025,LAMP,16)

func _connector(y:float):
	# Both faces terminate at the same set of closely spaced axons. The
	# receiver has thirteen sprung contacts on a .161 cm pitch.
	for edge:int in [-1,1]:
		slab(.0,edge*2.063,2.214,.309,SOOT,y,.056,.091,SOFT)
		for j in 13:
			var px:float=(j-6)*.161
			slab(px,edge*2.069,.092,.291,AURIC,y+.053,.046,.043,METAL)
			slab(px,edge*2.093,.041,.206,IVORY,y+.096,.028,.018,GLASS)

func _ribs(inside:bool):
	var y:=.221 if inside else .092
	for side:int in [-1,1]:
		for j in 4:
			var x:float=side*(1.339+.081*j)
			var stem:float=side*(.529+j*.139)
			var offset:float=.099*j
			var tint:String=[IVORY,OPAL,VEIN,AURIC][j]
			var fibre:=[
				Vector3(stem,y,-2.053),Vector3(x*.883,y+.01,-1.553+offset),
				Vector3(x,y+.034,-.537),Vector3(x,y+.044,.514),
				Vector3(x*.918,y+.014,1.501-offset),Vector3(stem,y,2.059)]
			wire(fibre,.029,tint,GLASS if j<3 else METAL,5,7)
		for j in 5:
			var z:float=(j-2)*.54
			var w:float=1.504-.014*j*j+.059*j
			var hot:bool=(j+index)%3==0
			pill(w*side,z,.112,.143,"90765a",y+.041,.094,METAL,14)
			disk(w*side,z,.055,ICE if hot else FLOOR,y+.123,.026,LAMP if hot else INK,14)
		for edge:int in [-1,1]:
			var x:float=side*1.189
			var z:float=edge*1.357
			band(x,z,.14,.033,AURIC,y+.014,.031,METAL,18)
			pill(x,z,.094,.094,IVORY,y+.047,.073,GLASS,16)
	# Thin, luminous threads run to the part’s visible mechanism.
	for i in 12:
		var t:=TAU*i/12.
		var a:=ray(t,1.134)
		var b:=ray(t+.076,1.336)
		line(a.x,a.y-.076,b.x,b.y-.076,.024,OPAL,y+.001,.021,METAL)

func _tide():
	for i in 4:
		var r:float=.993-.198*i
		var y:float=.118+.018*i
		band(0.,-.076,r,.132,IVORY,y,.054,GLASS,40)
		band(0.,-.076,r,.026,AURIC,y+.049,.017,METAL,40)
		var pt:=ray(.523+2.16*i,r-.052)
		disk(pt.x,pt.y-.076,.052,ICE,y+.062,.029,LAMP,16)
	pill(.0,-.076,.197,.197,OPAL,.144,.106,GLASS,24)
	disk(.0,-.076,.079,STAR,.246,.018,LAMP,16)

func _sky():
	for i in 7:
		var pt:=ray(TAU*i/7.,.798)
		var pt2:=ray(TAU*(i+3)/7.,.798)
		line(pt.x,pt.y-.076,pt2.x,pt2.y-.076,.077,AURIC,.119,.047,METAL)
		line(pt.x,pt.y-.076,pt2.x,pt2.y-.076,.026,IVORY,.166,.025,GLASS)
		pill(pt.x,pt.y-.076,.167,.167,IVORY,.161,.092,GLASS,22)
		disk(pt.x,pt.y-.076,.065,STAR if i%3==0 else SOOT,.241,.021,LAMP if i%3==0 else INK,16)
	band(.0,-.076,.193,.037,INLAY,.179,.04,METAL,24)
	disk(.0,-.076,.126,ICE,.22,.025,LAMP,18)

func _crown():
	for i in 3:
		var x:float=(i-1)*.547
		var h:float=1.773 if i==1 else 1.394
		slab(x,-.076,.461,h,AURIC,.116,.069,.221,METAL)
		slab(x,-.076,.369,h-.083,IVORY,.181,.05,.181,GLASS)
		for j in i+1:
			var dz:=.234*(j-i*.5)
			disk(x,dz-.076,.063,INDIGO,.224,.018,INK,14)
		disk(x,h*.5-.213,.048,ICE,.231,.026,LAMP,14)
