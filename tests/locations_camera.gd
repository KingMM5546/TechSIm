extends "res://tests/locations_walk.gd"
## Matched production views with movement, the actual clock and both
## addresses populated. Outdoor cameras are inspection views only.
var full:=false
var short:=false

func view(label:String,eye:Vector3,target:Vector3,fov:=62.):
	room.camera.fov=fov
	await aim(route.offset+eye,route.offset+target)
	await shot(label)
	if "--timing" in args and label in ["entry","arms","loft","counter","scope","cell","hangar","line"]:
		var deltas:=PackedFloat64Array()
		await frames(4)
		var start:=Time.get_ticks_usec()
		var previous:=start
		for j in 30:
			await process_frame
			var now:=Time.get_ticks_usec()
			deltas.append(.001*(now-previous))
			previous=now
		deltas.sort()
		print("Timing ",room.site," ",label," mean ",.001*(previous-start)/deltas.size()," ms, median ",deltas[14]," ms, p95 ",deltas[28]," ms")
	room.camera.fov=62.

func address(number:int):
	await visit(number)
	if "--close" in args:
		var camera_at:=Vector3(-1.591,1.631,-.373)
		var target:=Vector3(-5.501,1.569,.002)
		await view("open",camera_at,target)
		data.closed=true
		room.sync(data)
		await frames(18)
		await view("lower",camera_at,target)
		await frames(28)
		await view("closed",camera_at,target)
		data.rent=true
		room.sync(data)
		await frames(54)
		await view("courier",Vector3(-2.594,1.634,-1.434),Vector3(-5.521,1.421,-2.303))
		data.closed=false
		data.rent=false
		data.day+=1
		room.sync(data)
		await frames(52)
	else:
		await shot("entry")
	if number==1:
		if "--sight" in args:
			await view("street",Vector3(-4.124,1.63,1.206),Vector3(-6.928,1.011,3.568))
			await view("window",Vector3(-4.879,1.63,2.934),Vector3(-3.638,1.712,5.697))
			await view("lamp",Vector3(-2.692,1.633,1.939),Vector3(1.344,1.218,-2.634))
		await view("work",Vector3(-2.916,1.635,2.434),Vector3(.07,1.498,-3.866))
		await view("cell",Vector3(-3.422,1.633,-1.651),Vector3(-.346,1.379,3.477))
		await view("scope",Vector3(1.164,1.632,-.532),Vector3(3.436,1.463,-1.173))
		if not short:
			await view("biscuits",Vector3(-3.861,1.633,-1.576),Vector3(-4.675,1.19,-1.709),45.)
			await view("corner",Vector3(-10.994,1.507,8.791),Vector3(-4.588,1.668,1.641),48.)
			await view("counter",Vector3(-.219,1.631,.136),Vector3(-5.467,1.61,-.264))
			await view("threshold",Vector3(-2.214,1.644,.147),Vector3(-5.643,1.331,2.003))
			await view("pavement",Vector3(-10.825,1.29,5.527),Vector3(-4.673,1.457,.58),48.)
			await view("tel",Vector3(1.757,1.631,-1.253),Vector3(2.218,1.25,-3.471))
			await view("labels",Vector3(-2.393,1.637,-1.656),Vector3(-2.675,1.325,-3.737))
			await view("enamel",Vector3(.23,1.631,-1.239),Vector3(.21,1.447,-3.491))
			await view("radio",Vector3(1.704,1.644,1.098),Vector3(.806,1.284,3.691))
			await view("register",Vector3(-2.535,1.633,1.376),Vector3(-5.612,1.203,.326))
			await view("order",Vector3(-2.763,1.631,-1.422),Vector3(-5.357,1.543,-1.047))
			await view("display",Vector3(1.822,1.628,2.196),Vector3(2.991,1.362,3.758))
			await view("books",Vector3(-3.771,1.628,-2.113),Vector3(-4.836,1.418,-3.716))
			await view("upright",Vector3(.119,1.638,1.462),Vector3(3.511,1.307,1.333))
	else:
		if "--sight" in args:
			await view("fromWest",Vector3(-2.723,1.63,3.587),Vector3(8.337,1.466,-1.882))
			await view("fromSouth",Vector3(-1.732,1.63,-2.178),Vector3(9.031,1.491,1.106))
			await view("fromNorth",Vector3(.718,1.63,3.713),Vector3(8.336,1.483,-2.611))
			await view("eastExit",Vector3(15.466,1.63,-2.649),Vector3(-4.497,1.458,.043))
			await view("clock",Vector3(11.061,4.857,4.956),Vector3(16.558,4.286,.004))
			await view("draft",Vector3(13.642,4.845,5.063),Vector3(13.596,4.693,6.758))
		await view("line",Vector3(1.119,1.633,-1.824),Vector3(7.594,1.559,.131))
		await view("arms",Vector3(6.457,1.633,.644),Vector3(5.746,1.519,-1.048))
		await view("loft",Vector3(4.072,4.857,5.219),Vector3(8.63,1.326,.136))
		await view("lab",Vector3(7.092,1.631,-2.116),Vector3(8.766,1.51,-6.556))
		await view("scope",Vector3(7.614,1.632,-4.692),Vector3(8.388,1.492,-6.917))
		if not short:
			await view("pavement",Vector3(-11.983,1.73,5.336),Vector3(-4.662,2.197,.588),48.)
			await view("counter",Vector3(.478,1.633,1.376),Vector3(-5.291,1.747,.112))
			await view("work",Vector3(-1.723,1.631,-1.363),Vector3(.163,1.723,-6.732))
			await view("gallery",Vector3(2.839,1.63,-2.613),Vector3(6.336,2.269,4.439))
			await view("stairs",Vector3(-4.752,1.631,6.161),Vector3(1.917,2.949,6.573))
			await view("picture",Vector3(5.724,1.626,-5.887),Vector3(5.386,1.713,-7.242))
			await view("ledger",Vector3(7.314,4.84,5.044),Vector3(7.073,4.615,6.772))
			await view("readout",Vector3(1.701,1.638,1.344),Vector3(3.631,1.418,.922))
			await view("bench",Vector3(-2.918,1.63,-4.278),Vector3(-5.117,1.235,-4.381))
			await view("balcony",Vector3(2.661,4.851,5.986),Vector3(14.58,4.51,6.236))
			await view("wall",Vector3(13.792,1.632,-2.601),Vector3(9.008,1.77,-4.956))
			await view("running",Vector3(14.881,1.63,.447),Vector3(9.167,1.594,1.927))
			await view("hangar",Vector3(13.826,4.844,5.175),Vector3(2.883,1.797,1.101))
			await view("rear",Vector3(11.365,1.62,3.062),Vector3(15.754,1.895,2.724))
	if full:
		for tier in ([0,1,2] if number==1 else [0,2,3,4,5]):
			data.career.machines=tier
			var task:=maxi(0,tier-2)
			data.career.load=.44 if tier else 0.
			data.career.lot={"id":["pad","loop","gust","iris"][task],"tier":task} if tier else {}
			var opt:=mini(tier,4)
			data.career.optics=opt
			data.career.active={} if opt==0 else {"ticket":{"id":["","loop","gust","iris","whorl"][opt],"tier":opt},"state":{"proof":7 if tier==5 else mini(tier,3)}}
			room.sync(data)
			if number==1:
				await view("parcel"+str(tier),Vector3(-1.191,1.642,.968),Vector3(-1.886,1.278,3.541))
				await view("optics"+str(tier),Vector3(1.016,1.633,-.726),Vector3(3.146,1.421,-1.348))
			else:
				await view("fleet"+str(tier),Vector3(4.576,4.87,5.161),Vector3(8.762,1.296,.165))
				if tier>=3:
					await view("active"+str(tier),Vector3(9.728,1.642,route.ROWS[task-1]+1.411),Vector3(9.234,1.358,route.ROWS[task-1]))
				await view("devices"+str(tier),Vector3(8.439,1.632,-4.251),Vector3(8.048,1.367,-6.791))

func run():
	if not OS.has_feature("editor") or "--fixture" not in args or not capture or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var revision:="LocationCamera"
	var time:=711.
	for arg in args:
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
		if arg.begins_with("--clock="):time=float(arg.trim_prefix("--clock="))
	if not revision.is_valid_identifier():
		quit(2)
		return
	folder="res://build/four/art/"+revision+"/"
	full="--variants" in args
	short="--quick" in args
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	data.queue=["Maya","Nina","Eli"]
	data.kinds={"Maya":"pad","Nina":"tv","Eli":"keyboard"}
	data.tickets={"Ren":1,"Jo":2,"Sam":4}
	data.jobs=[{"name":"Ren","id":1,"serial":38,"kind":"laptop"},{"name":"Jo","id":2,"serial":39,"kind":"console"},{"name":"Sam","id":4,"serial":40,"kind":"pc"}]
	data.bays=["#38 READY","#39 JO","","#40 SAM",""]
	data.career={"site":0,"deeds":2,"optics":4,"auto":true,"cycles":219,"load":.573,"machines":5,"today":2,"lot":{"id":"pad","tier":0}}
	data.clock_minutes=time
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(4)
	for number in [1,2]:
		data.career.machines=5
		data.career.optics=4
		data.career.load=.229
		data.career.lot={"id":"pad","tier":0}
		data.career.active={}
		await address(number)
	await visit(0)
	room.queue_free()
	await frames(5)
	print("PASS" if not errors else "FAIL"," address ",checks," checks ",shots," captures ",errors," errors")
	quit(int(errors>0))
