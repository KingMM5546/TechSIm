extends "res://tests/home3_view.gd"
const SHOTS={
	"switch":[Vector3(3.617,1.632,2.308),Vector3(5.41,1.421,2.635)],
	"lounge":[Vector3(.041,1.632,.561),Vector3(4.63,1.502,.844)],
	"office":[Vector3(2.055,1.632,-1.446),Vector3(5.46,1.436,-1.625)],
	"shelves":[Vector3(-.414,1.632,.482),Vector3(-1.606,1.57,-3.887)],
	"shutter":[Vector3(1.899,1.632,.359),Vector3(-5.26,1.441,.041)],
	"toolkit":[Vector3(.628,1.632,-2.051),Vector3(.647,1.337,-4.201)],
	"stereo":[Vector3(.525,1.632,1.711),Vector3(1.069,1.33,4.059)],
	"cell":[Vector3(-1.414,1.632,1.193),Vector3(-1.64,1.466,4.044)]
}

func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	data.closed=true
	room.sync(data)
	await frames(4)
	if capture:
		for label in SHOTS:
			await aim(SHOTS[label][0],SHOTS[label][1])
			await snap(label+"-art")
			var draws:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var tris:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			print(label," ",draws," draws, ",tris," primitives")
		for plant in ["trailing","leaf"]:
			var at:Vector3=room.fit.PLANT_AT[plant]
			var eye:=Vector3(.941,1.632,2.328) if plant=="trailing" else Vector3(3.601,1.632,-1.423)
			await aim(eye,at)
			room.living.activity.start("water",plant)
			room.living.activity._advance(.843)
			await frames(1)
			await snap(plant+"-watering")
			room.living.interrupt()
		await aim(Vector3(3.545,1.632,.951),Vector3(4.523,.794,.732))
		room.pet_bean()
		for i in 3:
			var advance:=.561 if i==0 else .408
			room.lounge.update(advance)
			room.living.activity._advance(advance)
			await frames(1)
			await snap("scratch"+str(i))
		room.living.interrupt()
		data.closed=false
		data.automation=true
		data.sleeve="hiphop"
		s.tier=3
		room.sync(data)
		room._process(2.)
		for id in ["lounge","cell","shutter","office","shelves","stereo"]:
			await aim(SHOTS[id][0],SHOTS[id][1])
			await snap(id+"-future")
	room.queue_free()
	await frames(3)
	print(checks," art reviews, ",errors," errors")
	quit(int(errors>0))
