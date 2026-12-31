extends RefCounted
## The hand-sized tool and the tiny tray glyph have different readability
## needs. Keep the existing working tip and grip coordinates in tool space.
const NICKEL:=[Color("577677"),Color("e0e6d8"),Color("fff7d8"),Color("92aaa6"),Color("506762"),Color("9baea2")]
const BRONZE:=[Color("924523"),Color("e5a265"),Color("ffeabc"),Color("dea361"),Color("885031"),Color("d0884a")]
const TEAL:=[Color("15392f"),Color("348968"),Color("5aa282"),Color("1c644e"),Color("14382e"),Color("24584a")]
const SHADE:=Color("03141174")
const CHAR:=Color("112722")
const CREAM:=Color("fbebc0")
const LIGHT:=Color("fff8dc94")
const STEEL:=Color("b5c7bc")
const STOPS:=[0.,.18,.27,.54,.91,1.]
var h

# Each pair of vertices shares a normal to the local shaft. The thin
# light stripe is on the side facing the station lamp, even on pad B.
func sleeve(x:float,y:float,w:float,d:float,stops:Array,side:float):
	for i in range(1,STOPS.size()):
		var u:float=y+STOPS[i-1]*d
		var v:float=y+STOPS[i]*d
		var a:Color=stops[i-1] if side>0 else stops[stops.size()-i]
		var b:Color=stops[i] if side>0 else stops[stops.size()-i-1]
		h.draw_polygon(PackedVector2Array([Vector2(x,u),Vector2(x+w,u),Vector2(x+w,v),Vector2(x,v)]),PackedColorArray([a,a,b,b]))

func glint(x:float,y:float,w:float,d:float,tone:Color):
	h.line(Vector2(x,y),Vector2(x+w,y+d),tone,.76)

func shadow(host,id:String,angle:float):
	h=host
	var v:=Vector2(1.95,3.16).rotated(-angle)
	var extent:=Vector2(20.,0.) if id in ["wick","solder"] else Vector2(9.,0.)
	if id=="wick":
		h.dot(Vector2(-18.,-.5)+v,23.6,SHADE)
	elif id=="tweezers" or id=="check":
		for side in [-1.,1.]:
			var off:=Vector2(0.,9.*side)+v
			h.line(off+Vector2(-36.,0.),off+extent,SHADE,8.)
	else:
		h.line(Vector2(-37.,0.)+v,extent+v,SHADE,17.)
		h.dot(Vector2(-36.,0.)+v,9.,SHADE)
	h=null

func finish(host,id:String,angle:float,large:bool):
	h=host
	var side:=1. if cos(angle)>0. else -1.
	if id=="check":
		for i in 2:
			var y:=-9.+i*18.
			var col:=Color("ce6249") if i else Color("779793")
			h.outline(Rect2(-38.6,y-6.26,43.,11.61),col,4,1)
			if not large:continue
			sleeve(11.6,y-3.95,5.,8.,NICKEL,side)
			glint(16.,y+1.45,22.,0.,SHADE)
			glint(16.,y-1.15,23.,0.,CREAM)
			h.line(Vector2(8.,y-side*7.5),Vector2(8.,y+side*5.5),LIGHT,1.)
			for j in 8:
				var x:=-31.+3.*j
				h.line(Vector2(x,y+1.),Vector2(x,y+4.),SHADE,.71)
	elif large:
		match id:
			"wick":_wick(side)
			"tweezers":_tweezers(side)
			"flux":_flux(side)
			"solder":_iron(side)
	h=null

func _wick(side:float):
	glint(-1.,-5.54*side,41.,0.,CREAM)
	glint(3.,5.2*side,37.,0.,SHADE)
	for i in 8:
		var x:=1.3+i*5.
		glint(x,1.1,1.72,3.39,Color("ffe1ac"))
		glint(x-.1,-1.6,1.92,-3.21,Color("e49251"))
	var hub:=Vector2(-18.,-1.)
	h.draw_arc(hub,20.7,PI-.32,TAU-.34,27,CREAM,1.12,true)
	h.draw_arc(hub,20.6,.18,PI-.32,27,Color("873f1e"),1.6,true)
	for i in 4:
		var r:=10.8+i*2.96
		h.draw_arc(hub,r,4.01,5.038,18,LIGHT,.97,true)
		h.draw_arc(hub,r,.62,1.84,18,SHADE,.71,true)
		h.draw_arc(hub,r,2.796,3.121,8,CREAM,.91,true)
	h.ring(hub,7.1,Color("3f322a"),1.1)
	h.draw_arc(hub,8.44,1.29,3.,15,CREAM,1.26,true)

func _iron(side:float):
	sleeve(-36.,-9.87,28.,17.21,TEAL,side)
	for i in 7:
		var x:=-34.+i*4.
		h.line(Vector2(x,-8.28),Vector2(x,5.4),Color("083d32"),1.35)
		glint(x+.78,-7.4,0.,4.36,Color("96ccb292"))
	glint(-37.,-8.56*side,26.,0.,LIGHT)
	sleeve(-8.1,-10.43,12.09,19.98,BRONZE,side)
	for x in [-6.61,2.49]:
		h.line(Vector2(x,-9.61),Vector2(x,8.78),Color("784525"),.87)
		glint(x+.84,-8.65,0.,15.63,LIGHT)
	sleeve(5.1,-5.5,14.76,11.0,NICKEL,side)
	for x in [8.,10.,12.]:
		h.line(Vector2(x,-3.6),Vector2(x,-1.7),CHAR,1.)
	h.line(Vector2(18.78,-5.4),Vector2(18.78,5.4),CHAR,1.3)
	var tip:=Vector2(42.57,1.85)
	h.shape(PackedVector2Array([Vector2(20,-4.78),Vector2(33,-2.77),tip,Vector2(31.26,-.46),Vector2(20,-1.28)]),Color("fff0cb" if side>0 else "789088"))
	h.shape(PackedVector2Array([Vector2(20.,-.96),Vector2(32.,-.91),tip,Vector2(20.,4.8)]),Color("6a7770" if side>0 else "fff2d3"))
	h.line(Vector2(21.,1.),tip,Color("b1bfb3"),1.24)
	h.line(Vector2(32.33,-2.238),tip,Color("f9f6e4"),.84)
	h.line(Vector2(20.66,4.42),tip,Color("445b57"),.97)

func _tweezers(side:float):
	for s in [-1.,1.]:
		var bend:=Vector2(11.,s*10.)
		var tip:=Vector2(42.,s*3.)
		h.line(Vector2(-13.,s*6.84+side*1.88),bend+Vector2(0.,side*1.9),SHADE,1.65)
		h.line(bend+Vector2(0.,side*1.9),tip,Color("8ba5a3"),1.66)
		h.line(bend-Vector2(0.,side*1.45),Vector2(28.,s*7.-side*1.8),Color("fff7e0"),1.37)
		h.line(Vector2(28.,s*7.-side),tip,Color("d2dcd2"),1.5)
		h.dot(tip,1.51,CREAM)
	h.outline(Rect2(-39.29,-6.74,24.8,13.48),Color("859a8e"),3,1)
	glint(-37.,-4.07*side,20.,0.,LIGHT)

func _flux(side:float):
	sleeve(-37.93,-7.8,6.86,15.72,NICKEL,side)
	sleeve(15.44,-7.4,10.75,15.,TEAL,side)
	for i in 3:glint(17.63+i*2.94,-5.3,0.,10.63,SHADE)
	glint(27.33,-4.31,7.7,3.2,CREAM)
	glint(27.33,4.31,7.7,-3.2,Color("506966"))
	glint(-27.,5.,41.,0.,Color("aa5424"))
	h.dot(Vector2(40.22,.09),.92,CREAM)
