extends "res://bench/neighborhood/faces.gd"
## Low-detail exterior only, for distant customers. The shape keeps matching
## counter dimensions so changing mesh never teleports the carried ticket.
const Shell = preload("res://bench/neighborhood/enclosures.gd")

func draw(kind:String) -> void:
	var e:Vector2 = Devices.EXTENT[kind]
	var spec:Array = Shell.CASE[kind]
	var body_h:float = Devices.HEIGHT[kind]-spec[4]
	if kind=="mouse":
		push(0.,0.,.0,.0,.0,.0,Vector3(e.x,1.,e.y))
		disk(0.,0.,1.,spec[0],.0,body_h)
		pop()
	else:
		slab(.0,.0,e.x*2.,e.y*2.,spec[0],0.,body_h,spec[3])
		slab(.0,.0,e.x*1.994,e.y*1.994,spec[1],-.017,minf(.139,body_h*.142),spec[3])
	push(.0,.0,body_h)
	draw_face(kind)
	pop()
