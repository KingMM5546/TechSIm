extends SceneTree
const Garage=preload("res://garage/garage.gd")
const Home=preload("res://garage/home.gd")
var room:Garage
var capture:=OS.get_cmdline_user_args().has("--capture")
var s:=Home.fresh()
var data:={"home":s,"day":1,"closed":false,"tickets":{},"bays":["","","","",""],"station_name":"Sunpatch","playing":true}
var checks:=0
var errors:=0

func _initialize():
	if not OS.get_cmdline_user_args().has("--fixture"): quit(2)
	else: call_deferred("run")

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		printerr("FAIL ",what)
		errors+=1

func frames(n:int):
	for i in n: await process_frame

func aim(at:Vector3,look:Vector3):
	room.body.position=at-Vector3.UP*1.63
	var delta:=at-look
	room.body.rotation.y=atan2(delta.x,delta.z)
	room.camera.rotation.x=-atan2(delta.y,Vector2(delta.x,delta.z).length())
	await frames(2)

func snap(id:String):
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/three/home-"+id+".png")==OK,id)

func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(8)
	for lvl in 4:
		s.tier=lvl
		data.automation=lvl>1
		room.sync(data)
		room._process(1.3)
		await aim(Vector3(.34,1.63,-2.273),Vector3(.33,1.425,4.004))
		await snap("wall"+str(lvl))
		await aim(Vector3(-1.384,1.632,1.192),Vector3(-1.635,1.547,4.054))
		check(room.fit.tier==lvl,"change tier")
		await snap("cell"+str(lvl))
		await aim(Vector3(.17,1.63,2.971),Vector3(-.11,1.227,-3.64))
		await snap("work"+str(lvl))
	for spot in ["upgrades","radio","coffee"]:
		var center:Vector2=room.STATIONS[spot]
		await aim(Vector3(center.x,1.63,center.y-1.45),Vector3(center.x,1.368,center.y))
		check(room.station()==spot,"face "+spot+" selected "+room.station())
		await snap(spot)
	await aim(Vector3(3.377,1.63,.914),Vector3(3.662,1.17,4.047))
	await snap("cafe")
	print(checks," home visuals, ",errors," errors")
	room.queue_free()
	await frames(4)
	quit(int(errors>0))
