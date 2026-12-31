extends StaticBody3D
## Shared physical envelope for the streetside stores. The mezzanine is
## independently walkable above the last production line. Its tread nosings
## use one continuous inclined collision shape to keep camera motion smooth.
const Plan=preload("res://locations/plan.gd")

func _shape(dim:Vector3,center:Vector3,angle:=.0):
	var hit:=CollisionShape3D.new()
	var rect:=BoxShape3D.new()
	rect.size=dim
	hit.shape=rect
	hit.position=center
	hit.rotation.z=angle
	add_child(hit)

func _rect(rect:Rect2,base:float,h:float):
	var mid:=rect.get_center()
	_shape(Vector3(rect.size.x,h,rect.size.y),Vector3(mid.x,base+h*.5,mid.y))

func build(plan:Plan):
	name="Solid joinery"
	collision_layer=16
	collision_mask=0
	var area:=plan.bounds
	var mid:=area.get_center()
	var height:=7.1 if plan.works else 4.22
	_rect(area.grow(.11),-.22,.22)
	for side:float in [-1.,1.]:
		_shape(Vector3(area.size.x,height,.168),Vector3(mid.x,height*.5,(area.size.y*.5+.084)*side))
		_shape(Vector3(.168,height,area.size.y),Vector3(mid.x+(area.size.x*.5+.084)*side,height*.5,0.))
	for key in plan.records:
		if key=="stair":continue
		_rect(plan.records[key],0.,2.864 if plan.works else 2.43)
	if not plan.works:return
	var h:=Plan.DECK
	var left:=Plan.STEP_END
	var upper:=Vector2(left,Plan.DECK_START)
	var length:=area.end.x-left
	_rect(Rect2(upper,area.end-upper),h-.211,.211)
	var slope:=atan2(h,Plan.STEP_RUN)
	var up:=Vector3(-sin(slope),cos(slope),0.)
	var center:=Vector3((Plan.STEP_X+left)*.5,h*.5,Plan.STEP_Z)
	_shape(Vector3(Vector2(Plan.STEP_RUN,h).length(),.211,Plan.WIDTH),center-up*.1055,slope)
	# Rails on both sides of the staircase, plus the return at the landing.
	_shape(Vector3(Plan.STEP_RUN+.04,4.863,.082),Vector3(left-Plan.STEP_RUN*.5,2.431,Plan.STEP_Z-Plan.WIDTH*.5))
	_shape(Vector3(.082,1.221,Plan.STEP_Z-Plan.WIDTH*.5-upper.y),Vector3(left,h+.611,(Plan.STEP_Z-Plan.WIDTH*.5+upper.y)*.5))
	_shape(Vector3(length,1.222,.106),Vector3(left+.5*length,h+.611,Plan.DECK_START))
	# Keep the capsule clear of the low stringer beneath the treads.
	_rect(Rect2(left-.102,Plan.STEP_Z-Plan.WIDTH*.5,.171,Plan.WIDTH),0.,h-.195)
	for i in 4:
		var pot:=CollisionShape3D.new()
		var body:=CylinderShape3D.new()
		body.radius=.182
		body.height=.49
		pot.shape=body
		pot.position=Vector3(3.953+3.453*i,h+.245,4.868)
		add_child(pot)
	_rect(Rect2(4.86,6.646,4.821,.714),h,1.524)
	_rect(Rect2(12.01,6.697,3.912,.663),h,1.423)
