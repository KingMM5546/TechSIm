extends "res://bench/neighborhood/kit.gd"
## Populated PCB stock, modelled in cm. The component plane is the top
## of its own laminate. All geometry, even the fine screen printing, uses
## the existing finish batches. No per-lead nodes, textures or lights.
const SCREEN := "c3cfab"
const CASE_INK := "939789"
var _pad_shadow:="1d332c"
var _etched_return:="53704e"
const MASK := {
	"radio":"235236","mouse":"1b5546","router":"174658","player":"325737",
	"camera":"234731","keyboard":"245638","speaker":"164a41","reader":"304d41",
	"phone":"1d394b","tablet":"303f51","arcade":"265a45","handheld":"1d5640",
	"synth":"284e38","laptop":"223e50","mini":"204731","gpu":"273543"
}
# Three by five plotter alphabet for package codes, printed into the ink mesh.
# abc / def / ghi / jkl / mno. A space lifts the pen.
const STENCIL := {
	"0":"acoma", "1":"dbn mo", "2":"acigmo", "3":"acom gi",
	"4":"agi co", "5":"cagiom", "6":"camoig", "7":"acfn",
	"8":"acoma gi", "9":"igacom", "A":"maco gi", "B":"mabfhlnm gh",
	"C":"camo", "D":"mabflnm", "E":"camo gi", "F":"mac gi", "G":"camoih",
	"H":"am co gi", "I":"ac bn mo", "J":"ac comj", "K":"am cgo",
	"L":"amo", "M":"maeco", "N":"maoc", "O":"acoma", "P":"macig",
	"Q":"acoma ho", "R":"macig ho", "S":"cagiom", "T":"ac bn", "U":"amoc",
	"V":"ajnlfc", "W":"amkoc", "X":"ao cm", "Y":"ahc hn", "Z":"acmo", "-":"gi"
}

func _strip(a:Vector2,b:Vector2,width:float,y:float,tint:Color,finish:=INK) -> void:
	var t:=(b-a).normalized()
	var n:=t.orthogonal()*width*.5
	var v0:=a-t*width*.44
	var v1:=b+t*width*.44
	_bucket(finish).quad(frame*Vector3(v0.x+n.x,y,v0.y+n.y),frame*Vector3(v1.x+n.x,y,v1.y+n.y),
		frame*Vector3(v1.x-n.x,y,v1.y-n.y),frame*Vector3(v0.x-n.x,y,v0.y-n.y),normal_frame.y.normalized(),tint)

func _swatch(x:float,z:float,w:float,d:float,y:float,col:String,finish:=INK) -> void:
	var o:=frame*Vector3(x-w*.5,y,z-d*.5)
	var a:=frame.basis.x*w
	var b:=frame.basis.z*d
	_bucket(finish).quad(o,o+a,o+a+b,o+b,normal_frame.y.normalized(),Color(col))

func _stamp(x:float,z:float,code:String,height:=.123,y:=.017,col:=SCREEN) -> void:
	if low_detail:return
	var tint:=Color(col)
	var u:=x-(code.length()-1)*height*.429
	for letter in code:
		var start:=true
		var q:=Vector2.ZERO
		for stroke in STENCIL.get(letter,""):
			if stroke==" ":
				start=true
				continue
			var index:int=stroke.unicode_at(0)-97
			var p:=Vector2(u+float(index%3-1)*height*.255,z+float(index/3-2)*height*.25)
			if not start:_strip(q,p,height*.106,y,tint)
			start=false
			q=p
		u+=height*.858

# A plated barrel, recessed centre and rolled lip. A single fan avoids a
# real boolean cut through the board and keeps oblique views free of holes.
func _via(x:float,z:float,r:=.062,y:=.014,col:="ad8850") -> void:
	if low_detail:return
	var b:=_bucket(METAL)
	var base:=b.points.size()
	var normal:=normal_frame.y.normalized()
	var p:=frame*Vector3(x,y,z)
	var edge:=Color(col).lightened(.104)
	var wall:=edge.darkened(.826)
	b.vert(p,normal,Color("142322"))
	for i in 8:
		var t:=float(i)*PI*.25
		var radial:=Vector3(cos(t),0.,sin(t))
		var dir:=frame.basis*radial*r
		b.vert(p+dir*.481,normal,wall)
		b.vert(p+dir*.481,(normal_frame*(Vector3.UP-radial*.465)).normalized(),edge.lightened(.141))
		b.vert(p+dir+frame.basis.y*.004,(normal_frame*(Vector3.UP+radial*.473)).normalized(),edge)
		var a:=base+1+i*3
		var c:=base+1+((i+1)%8)*3
		b.tri(base,a,c)
		b.tri(a+1,a+2,c+2)
		b.tri(a+1,c+2,c+1)

func _corners(x:float,z:float,w:float,d:float,size:=.167,y:=.016,col:=SCREEN) -> void:
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var a:=Vector2(x+u*w*.5,z+v*d*.5)
			_strip(a,a-Vector2(u*size,0.),.026,y,Color(col))
			_strip(a,a-Vector2(0.,v*size),.026,y,Color(col))

# Draw one folded ribbon of tinned copper. Each profile point stores the
# displacement along Z, its height, and the normal angle to the vertical.
# The heel descends from the case, then levels at a rounded solder toe.
func _formed(x:float,z:float,w:float,profile:Array,col:String) -> void:
	var b:=_bucket(METAL)
	var half:=frame.basis.x*w*.5
	var roll:=normal_frame.x.normalized()*.344
	var c:=Color(col)
	for i in profile.size():
		var v:Vector3=profile[i]
		var p:=frame*Vector3(x,v.y,z+v.x)
		var n:=(normal_frame*Vector3(0.,cos(v.z),sin(v.z))).normalized()
		var base:=b.points.size()
		b.vert(p-half,(n-roll).normalized(),c)
		b.vert(p+half,(n+roll).normalized(),c)
		if i:
			b.tri(base-2,base-1,base+1)
			b.tri(base-2,base+1,base)

const LEAD := [Vector3(-.018,.164,0.),Vector3(.051,.164,.16),Vector3(.107,.068,1.01),
	Vector3(.149,.056,.032),Vector3(.209,.056,.27),Vector3(.233,.021,1.29)]
const END_CAP := [Vector3(.119,.136,.0),Vector3(.17,.136,.24),Vector3(.193,.119,1.302),
	Vector3(.197,.076,1.496),Vector3(.21,.048,.719),Vector3(.261,.019,.471)]

func _legs(span:float,depth:float,count:int) -> void:
	var step:=span/count
	for i in count:
		var x:=(i-(count-1)*.5)*step
		_swatch(x,depth+.124,step*.756,.262,.019,"8e8c7b",METAL)
		_formed(x,depth,step*.521,LEAD,"c6cac8")

func _chip(x:float,z:float,w:float,d:float,name_id:="",yaw:=0.) -> void:
	push(x,z,0.,yaw)
	var bga:=name_id in ["DSP","CMOS","CANVAS","VRAM","INK"]
	var narrow:=maxf(w,d)>1.52*minf(w,d)
	var lot:=absi(roundi((x*37.+z*61.)*11.))%900+100
	var tint:="2b3033" if lot%2 else "303337"
	_swatch(0.,0.,w+.23,d+.23,.012,_pad_shadow)
	_corners(0.,0.,w+.31,d+.31,.188)
	if bga:
		slab(0.,0.,w+.079,d+.081,"475343",.02,.058,.038,LAMINATE)
		for u in [-1.,1.]:
			for i in int(w/.219):
				_swatch((i-(int(w/.219)-1)*.5)*.219,u*(d*.5+.017),.087,.086,.082,"a48d60",METAL)
	else:
		for side in 4:
			var width:=w if side%2==0 else d
			if narrow and width<maxf(w,d):continue
			var depth:=(d if side%2==0 else w)*.5
			push(.0,.0,0.,side*PI*.5)
			_legs(width-.194,depth,maxi(4,roundi((width-.194)/(.199 if narrow else .157))))
			pop()
	slab(0.,0.,w,d,"1b2125",.057,.111,.055,RESIN)
	slab(0.,0.,w-.014,d-.014,tint,.157,.157,.063,RESIN,.046)
	# Shallow moulded index, laser-etched maker bar and date/lot code.
	var r:=minf(.071,d*.047)
	disk(-w*.5+.183,-d*.5+.161,r,"141b1e",.313,.009,INK,12)
	disk(-w*.5+.183,-d*.5+.17,r*.813,"3f4343",.321,.005,INK,12)
	if name_id:
		var h:=minf(minf(w*.126,.247),d*.19)
		mark(0.,-d*.355 if name_id=="CMOS" else -d*.049,.325,name_id,h,"bbbcae")
		_stamp(0.,d*(.356 if name_id=="CMOS" else .179),"2"+str(lot)+" A",minf(.116,d*.093),.319,CASE_INK)
		_swatch(-w*.229,-d*.299,w*.113,.029,.319,CASE_INK)
	elif d>w*1.5:
		push(0.,0.,0.,PI*.5)
		_stamp(0.,0.,"K "+str(lot),.151,.321,CASE_INK)
		pop()
	pop()

# Only the two cheeks of a chip resistor or capacitor need closing. The
# folded terminals meet the ceramic directly, with no hidden box faces.
func _cheeks(x:float,z:float,w:float,d:float,h:float,finish:int,tint:Color) -> void:
	var b:=_bucket(finish)
	var o:=frame*Vector3(x-w*.5,.021,z-d*.5)
	var across:=frame.basis.x*w
	var up:=frame.basis.y*(h-.021)
	var along:=frame.basis.z*d
	var n:=normal_frame.x.normalized()
	b.quad(o,o+up,o+along+up,o+along,-n,tint)
	o+=across
	b.quad(o,o+along,o+along+up,o+up,n,tint)

func _passive(x:float,z:float,model:int) -> void:
	var dark:=model%5 in [0,1]
	var ceramic:="c4a06c" if model%3 else "b0865a"
	_swatch(x,z,.306,.556,.013,_pad_shadow)
	_cheeks(x,z,.224,.251,.133,RESIN,Color("464339" if dark else ceramic))
	_swatch(x,z,.224,.248,.134,"25292a" if dark else ceramic,RESIN)
	for i in 2:
		push(x,z,0.,i*PI)
		_swatch(0.,.179,.259,.19,.017,"78694b",METAL)
		_cheeks(0.,.158,.231,.083,.123,METAL,Color("838886"))
		_formed(0.,0.,.235,END_CAP,"c2c5c0")
		pop()
	if dark:
		if model%2==0:_stamp(x,z,"0",.081,.139,"aaa994")
	else:
		_swatch(x,z+.085,.21,.021,.135,"d4b17e")

func _smd(x:float,z:float,n:int,vertical:=false,scale:=1.,series:=0) -> void:
	push(x,z,.007,PI*.5 if vertical else 0.,0.,0.,Vector3(scale,scale,scale))
	for i in n:
		var u:=(i-(n-1)*.5)*.434
		_passive(u,0.,i+series)
		if n>=4 and (i+series)%3==1 and i<n-1:
			# A tented return leaves the side of the land and drops to the
			# ground plane in the aisle between two neighbouring components.
			var v:=.186 if (i+series)%2 else -.186
			_swatch(u+.168,v,.142,.049,.018,_etched_return,LAMINATE)
			_via(u+.219,v,.054,.022,"85794e")
	pop()

# Radial electrolytic, printed sleeve polarity and three-part safety vent.
# Deliberately no cross slot that could be mistaken for a fastener.
func _cap(x:float,z:float,r:=.337) -> void:
	push(x,z)
	_corners(0.,0.,2.14*r,2.14*r,r*.41)
	_rim(_bucket(RESIN),Vector3.ZERO,Vector2.ZERO,18,
		[Vector3(r*1.062,.017,0.),Vector3(r*1.062,.076,.66),Vector3(r,.106,0.),
		Vector3(r,.488,.0),Vector3(r*.939,.523,.839)],Color("233440"))
	_rim(_bucket(METAL),Vector3.ZERO,Vector2.ZERO,18,
		[Vector3(r*.924,.497,0.),Vector3(r*.955,.532,.175),Vector3(r*.898,.557,1.56),
		Vector3(r*.817,.557,1.57),Vector3(r*.775,.54,2.396),Vector3(r*.726,.54,1.57)],Color("a9ada7"))
	for i in 3:
		var a:=TAU*i/3.+.221
		_strip(Vector2.ZERO,Vector2(cos(a),sin(a))*r*.541,.027,.549,Color("696d6d"))
	_swatch(r*.869,.0,.236*r,.57*r,.561,"c4cec0")
	_swatch(r*.869,.0,.112*r,.346*r,.565,"596071")
	pop()

# Ceramic oscillator can on a dark glass seal, with opposing end pads.
func _crystal(x:float,z:float,vertical:=false,code:="24") -> void:
	push(x,z,0.,PI*.5 if vertical else 0.)
	_corners(0.,0.,1.51,.772,.131)
	for u in [-1.,1.]:_swatch(.603*u,0.,.238,.47,.02,"a89e86",METAL)
	slab(0.,0.,1.249,.599,"262f31",.019,.107,.123,RESIN)
	slab(0.,0.,1.168,.517,"888984",.116,.097,.166,METAL)
	slab(0.,0.,1.083,.432,"c9c8b9",.19,.116,.182,METAL)
	_stamp(0.,0.,code+"M",.131,.318,"575c57")
	pop()

# Moulded ferrite inductor. The folded contacts end in exposed wet solder.
func _choke(x:float,z:float,code:="2R2",scale:=1.) -> void:
	push(x,z,0.,0.,0.,0.,Vector3(scale,scale,scale))
	_corners(0.,0.,1.266,1.073,.153)
	for u in [-1.,1.]:
		slab(u*.512,0.,.202,.736,"98968a",.021,.125,.049,METAL)
		slab(u*.485,0.,.146,.389,"aeada4",.061,.211,.041,METAL)
	slab(0.,0.,.992,.908,"21272b",.046,.114,.091,SOFT)
	slab(0.,0.,.967,.897,"45494b",.113,.342,.107,RESIN)
	_stamp(0.,0.,code,.169,.463,"a0a59b")
	pop()

# An eight-lead driver, regulator or line buffer with pin-one bar.
func _driver(x:float,z:float,vertical:=false,code:="A6") -> void:
	push(x,z,0.,PI*.5 if vertical else 0.)
	_corners(0.,0.,1.022,.929,.104)
	_swatch(0.,0.,.918,.727,.012,_pad_shadow)
	for j in 2:
		push(0.,0.,0.,j*PI)
		_legs(.736,.233,4)
		pop()
	slab(0.,0.,.897,.535,"252a2c",.037,.187,.047,RESIN)
	_stamp(.043,0.,code,.133,.233,"9b9d90")
	_swatch(-.317,0.,.03,.3,.232,"899486")
	pop()
