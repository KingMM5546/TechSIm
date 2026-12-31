extends RefCounted
## Aim at the visible repair plane using the same camera and hit volumes
## available to the mouse. Never mutate the ticket, stock or gesture.
const Pointer=preload("res://tests/seam4_input.gd")
const Fit=preload("res://bench/service.gd")

static func surface(b)->Transform2D:
	var id:String=Fit.current(b.r)[0]
	for entry in b.model.targets:
		if entry[1]!=id:continue
		var box:AABB=entry[2]
		var p:=box.get_center()
		var center:Vector2=b.camera.unproject_position(entry[0].to_global(p))
		var x:Vector2=b.camera.unproject_position(entry[0].to_global(p+Vector3.RIGHT*box.size.x))
		var z:Vector2=b.camera.unproject_position(entry[0].to_global(p+Vector3.BACK*box.size.z))
		return Transform2D(x-center,z-center,center)
	return Transform2D.IDENTITY

static func path(b)->PackedVector2Array:
	var plane:=surface(b)
	var result:=PackedVector2Array()
	for uv in [Vector2(-.32,-.18),Vector2(.32,-.18),Vector2(.32,.16),Vector2(-.32,.16),Vector2(-.32,0.),Vector2(.32,0.)]:
		result.append(plane*uv)
	return result

static func trace(b)->bool:
	var step:int=b.r.step
	var route:=path(b)
	Pointer.motion(b,route[0],b.cursor,0)
	Pointer.button(b,route[0],true)
	for i in range(1,route.size()):
		Pointer.motion(b,route[i],route[i-1])
	Pointer.button(b,route[-1],false)
	return b.r.step==step+1
