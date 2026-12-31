extends "res://locations/stock.gd"
## Wall-mounted cyanotype. Mat, foil and guide stars are actual geometry.
## One print loads when the player enters Tramworks or swaps a plate.
const Survey=preload("res://campaign/survey.gd")
const Shapes=preload("res://campaign/constellations.gd")
const Depot=Vector3(13.016,1.640,-3.837)
const DIM=Vector2(1.794,1.009125)
const OFFSET=Vector3(0,.028,.013)
var holder:Node3D
var print3:Node3D
var proof:=-2
var grade:=-1

func build(room):
	if not room.plan.works:return
	holder=group(room,"School darkroom",Depot,PI)
	install(holder,"Observatory mount",_mount)

func sync(data:Dictionary):
	if not holder:return
	var folder:Dictionary=data.get("career",{}).get("survey",{})
	var index:int=folder.get("wall",-1)
	var q:int=folder.quality[index] if index>=0 else 0
	if proof==index and grade==q:return
	proof=index
	grade=q
	if print3:
		holder.remove_child(print3)
		print3.queue_free()
	print3=group(holder,"School plate")
	var art:Texture2D=load(Shapes.path(proof if proof>=0 else 3))
	print_sheet(print3,art,OFFSET,DIM,true)
	if proof>=0:
		install(print3,"Guide stars %d-%d"%[proof,grade],_draw_field)
	var copy:="PINE STREET SCHOOL      /      OBSERVATORY"
	if proof>=0:
		copy="PINE STREET      /      "+Survey.TITLE[proof].to_upper()
		if grade==2:copy+="      /      GOLD"
	tag(print3,Vector3(.0,-.509,.021),copy,.026,"262827",0.,true)

func _mount():
	box(0,0,-.017,1.950,1.138,.049,DEEP,METAL,.008)
	box(0,0,.009,1.905,1.103,.006,"dbddc6",INK)
	for u in SIDES:
		box(.965*u,0,.003,.039,1.159,.059,"3a291e",OAK,.007)
		box(.937*u,0,.016,.016,1.098,.019,BRONZE,BRASS,.002)
		box(.0,.559*u,.003,1.916,.044,.058,"543b2a",OAK,.006)
		box(.0,.536*u,.013,1.883,.009,.016,BRONZE,BRASS,.002)
		box(.0,.401*u,-.046,1.888,.061,.021,DUSK,METAL,.006)
		for t in SIDES:rivet(.963*u,.559*t,.033,.008)
	box(.0,-.509,.015,1.092,.046,.007,"e9bc74",BRASS,.003)
	for u in SIDES:rivet(.524*u,-.509,.019,.006)

func point(p:Vector2)->Vector3:
	return OFFSET+Vector3(p.x,-p.y,2.26)*DIM.y/428.

func _draw_field():
	var tint:="f2d696" if grade==2 else "adcdef"
	for stroke in Shapes.FIELDS[proof]:
		for i in range(1,stroke.size()):pipe(point(stroke[i-1]),point(stroke[i]),.00132,tint,LIGHT,6)
	var stars:=Shapes.points(proof)
	for i in stars.size():
		var at:=point(stars[i])
		var r:=.0044+.003*(.5+.5*sin(i*46.8+proof))
		pipe(at,at+BACK*.003,r,"fffae7",LIGHT,14)
		if r>.0065:
			for axis in [RIGHT,UP]:
				pipe(at-axis*r*2.7,at+axis*r*2.7,.00097,tint,LIGHT,5)
