extends "res://bench/neighborhood/kit.gd"
## A tool parting line, a machined outside radius and the catch behind that
## radius. Built with the case, in the local centimetres of each product.
## +Y points away from the mat on the service side. Public faces are flipped
## by Assembly, so the same profiles can be used to trim their bezels.
const EDGE_REACH:={
	"radio":.259,"mouse":.243,"router":.213,"player":.154,
	"camera":.156,"keyboard":.209,"speaker":.292,"reader":.206,
	"phone":.082,"tablet":.107,"arcade":.268,"handheld":.261,
	"synth":.186,"laptop":.137,"mini":.223,"gpu":.124
}

# The pick samples the full outer size at the bottom of this wall. Roll
# only its upper shoulder, leaving the real contact contour undisturbed.
func _rolled_lid(kind:String,e:Vector2,r:float,d:float,col:String,finish:int):
	var width:float=EDGE_REACH[kind]
	var depth:=minf(d*.68,width*.81)
	var curve:=[Vector3(r-.045,-d,-PI*.5),Vector3(r,-d+.045,0.)]
	for j in 6:
		var t:=j*PI*.1
		curve.append(Vector3(r-width*(1.-cos(t)),-depth*(1.-sin(t)),t))
	if kind=="mouse":
		push(0.,0.,0.,0.,0.,0.,Vector3(e.x,1.,e.y))
		for i in curve.size():curve[i].x=1.+(curve[i].x-r)/e.x
		_rim(_bucket(finish),Vector3.ZERO,Vector2.ZERO,72,curve,Color(col))
		pop()
	else:
		_rim(_bucket(finish),Vector3.ZERO,e-Vector2.ONE*r,clampi(6+ceili(r*2.7),6,17),curve,Color(col))

func _collar(x:float,z:float,case_col:String,alloy:bool):
	# A stepped countersink. No stamp or pin here can be mistaken for a
	# second screw. Keep the crown below the seated fastener at .06 cm.
	var col:=Color(case_col).darkened(.215).to_html(false)
	disk(x,z,.533,col,-.019,.046,RESIN,28,.492)
	band(x,z,.459,.078,"989b96" if alloy else "857d72",.012,.036,METAL,32)
	band(x,z,.403,.058,"393736",.019,.031,METAL,28)
	disk(x,z,.35,"121517",.016,.016,SOFT,28)

func _keepers(kind:String,top:float,col:String):
	# Read the actual touch sequence at mesh construction time. A static
	# preload would introduce a cycle because the path reads the case radii.
	var path=load("res://bench/seam_profile.gd").new(kind)
	var count:int=path.rim.size()
	var shade:=Color(col).darkened(.32).to_html(false)
	for at:int in path.clips:
		var j:=roundi(float(at)/path.UNIT)%count
		var p:Vector2=path.rim[j]
		var tangent:Vector2=(path.rim[(j+1)%count]-path.rim[(j-1+count)%count]).normalized()
		var width:=.631 if kind in ["phone","reader","mouse"] else .89
		push(p.x,p.y,top-.043,-tangent.angle())
		slab(0.,.123,width,.17,shade,.0,.014,0.,SOFT)
		slab(0.,.126,width-.113,.097,VOID,.014,.011,0.,SOFT)
		slab(0.,.188,width-.226,.062,col,.014,.016,0.)
		pop()

func _rubber_shoe(x:float,z:float,w:float,d:float,y:float,h:float,ink:String,vertical:=false):
	# A thin pressure-sensitive pad cut in a recessed metal seat. Reserve
	# the free margin for the blade with a small removal notch at one end.
	if vertical:push(x,z,y,PI*.5)
	else:push(x,z,y)
	var r:=minf(.46,d*.434)
	slab(0.,0.,w+.182,d+.181,"1b2528",0.,h*.345,r+.093,SOFT)
	slab(0.,0.,w,d,ink,h*.12,h*.88,r,SOFT)
	if not low_detail:
		var rows:=clampi(floori((w-2.*r)/.201),4,65)
		var shade:=Color(ink).lightened(.078).to_html(false)
		for i in rows:
			var center:=(i-(rows-1)*.5)*.188
			line(center-.039,-d*.271,center+.039,d*.271,.035,shade,h-.002,.012,SOFT)
	pop()

func _notch_foot(x:float,z:float,w:float,d:float,y:float,col:String):
	slab(x,z,w+.192,d+.171,"1d262a",y,.034,d*.483,SOFT)
	slab(x,z,w,d,col,y+.021,.063,d*.464,SOFT)
	for side in [-1.,1.]:
		slab(x+side*w*.37,z,w*.035,d*.673,"d6d6cc",y+.084,.008,0.,INK)

# Only the public models and service parts use these fine marks. Broad
# shapes survive the low-detail counter prop, which omits the small lines.
func _register(x:float,z:float,r:float,y:float,n:int,ink:String,angle:=0.,arc:=TAU):
	if low_detail:return
	for i in n:
		var phi:=angle+float(i)/n*arc
		var ray:=Vector2(sin(phi),cos(phi))
		var a:=ray*(r-(.248 if i%4==0 else .136))
		var b:=ray*r
		line(x+a.x,z+a.y,x+b.x,z+b.y,.047 if i%4==0 else .031,ink,y,.011,INK)

func _panel_slots(x:float,z:float,n:int,pitch:float,length:float,width:float,y:float,well:String,machine:String,inside:String):
	var face_w:=(n-1)*pitch+width+.379
	var face_d:=length+.36
	slab(x,z,face_w+.095,face_d+.095,well,y,.032,.238,SOFT)
	slab(x,z,face_w,face_d,machine,y+.022,.055,.198)
	slots(x,z,n,pitch,length,width,y+.08,inside)

func _broken_lines(x:float,z:float,w:float,y:float,count:int,ink:String):
	if low_detail:return
	for i in count:
		var center:=x-w*.5+(i+.5)*(w/count)
		slab(center,z,w*.51/count,.053,ink,y,.011,0.,INK)

