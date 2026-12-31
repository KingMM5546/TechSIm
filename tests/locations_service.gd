extends "res://tests/locations_walk.gd"
## Same actors, ticket props and production clock as a real shift. Exercise
## hand-to-hand returns, an automatic two-device intake, and one dog biscuit.
const Factory=preload("res://campaign/line.gd")
var transfers:=0
var exchanged:=[]
var spent:=.0

func record(who:String,id:int,pickup:bool):
	transfers+=1
	exchanged.append([who,id,pickup])

func prepare(site:int,motion:bool):
	data.day+=1
	data.queue=[]
	data.visits=[]
	data.jobs=[]
	data.pickups=[]
	data.tickets={}
	data.bays=["","","","",""]
	data.kinds={}
	data.carried=0
	data.tray=0
	data.tray_ids=[]
	data.rent=false
	data.delivery=false
	data.closed=false
	data.phase="open"
	data.cents=100
	data.books={"volume":0,"inputs":0}
	data.career={"site":site,"deeds":2,"cycles":0,"auto":true,"counter":true,"machines":5,"optics":4,"load":.0,
		"today":2,"lot":{},"pending":[],"records":[],"output":[0,0,0,0],"income":0,"expenses":0,"neighbors":0}
	room.set_motion(motion)
	room.sync(data)
	route=room.locations.current.plan

func approach(spot:String,pitch:=-.193):
	set_at(route.anchors[spot].approach+route.shift)
	face(route.anchors[spot].at+route.shift,pitch)
	check(room.station()==spot,"approach "+spot)

func walk_counter(actor,who:String,dt:float):
	room._clients.advance_clock(dt)
	room._clients._process(dt)
	if not is_instance_valid(actor):return
	if actor._device.visible:
		var here:Vector3=actor._device.global_position-route.offset
		check(here.x> -14.681 and here.x< -2.53 and absf(here.z)<7.628 and here.y>.59 and here.y<2.312,"claim "+who+" stayed at counter "+str(here))

func handover(site:int,motion:bool,who:String,id:String):
	prepare(site,motion)
	data.day+=1
	data.tickets={who:1}
	data.pickups=[{"name":who,"id":1}]
	data.jobs=[{"name":who,"kind":id,"id":1,"serial":38}]
	data.bays[0]="#38 READY"
	room.sync(data)
	check(room._clients.at_counter(who,true),"pickup standing at window")
	check(room._staging._devices[1].node.get_parent()==room._bays[0].part,"pickup starts on shelf")
	approach("pickup")
	data.carried=1
	data.bays[0]=""
	room.sync(data)
	var actor=room._clients._pickup.front()
	var in_hand:Transform3D=room._staging._devices[1].node.global_transform
	var n:=transfers
	data.carried=0
	data.tickets={}
	data.jobs=[]
	data.pickups=[]
	room.sync(data)
	check(room._staging._devices.is_empty(),"paid bay released")
	check(actor._device.global_position.distance_to(in_hand.origin)<.001,"hand projection exact")
	check(actor._device.global_transform.basis.is_equal_approx(in_hand.basis),"hand scale exact")
	for i in 138:walk_counter(actor,who,1./30.)
	check(not room._clients._transfers and transfers==n+1 and exchanged.back()==[who,1,true],"one handoff "+who)
	check(room._clients._pickup.is_empty(),"pickup clears the next appointment")
	# A delayed closure must not reopen the completed claim.
	data.closed=true
	room.sync(data)
	room.locations.current.advance(2.)
	check(room.locations.current.sashes[0].visible and not room._staging._devices and transfers==n+1,"close after pickup")

func crew(site:int,motion:bool):
	prepare(site,motion)
	approach("intake")
	data.day+=1
	data.queue=["Jo"]
	var second:={"kind":"pad","variant":1,"name":"Jo","group":2,"extra":{}}
	data.visits=[{"kind":"console","variant":3,"name":"Jo","group":2,"extra":second}]
	data.kinds={"Jo":"console"}
	room.sync(data)
	check(room._clients.at_counter("Jo",false),"crew visitor ready")
	var n:=transfers
	var changes:=Factory.step(data,.1,true)
	room.sync(data)
	check(changes.has("visit") and changes.visit.size==2,"family routed in one visit")
	check(not data.queue and not data.visits and data.career.pending.size()==1,"one item staged")
	var line=room.locations.current.line
	for expected in ["console","pad"]:
		if not data.career.lot:Factory.step(data,.1,false)
		room.line_progress(data.career)
		check(line.product_id==expected and line.cargo.visible,"actual crew device "+expected)
		check(not room._staging._devices,"no claim on the manual shelf")
		for i in 21:
			changes=Factory.step(data,Factory.duration(data.career)/21.,false)
			room.line_progress(data.career)
			room.locations.current.advance(.81)
			room._clients._process(.117)
		check(changes.has("shipped") and changes.shipped.id==expected,"correct receipt")
		check(not line.cargo.visible,"carrier cleared at dispatch")
	check(data.career.neighbors==2 and data.career.cycles==2 and data.career.records.size()==2,"two payouts")
	check(data.cents==100+data.books.volume-data.books.inputs,"crew ledger net")
	check(not room._clients._drop and transfers==n,"crew keeps manual line clear")
	check(not data.career.pending and not data.career.lot,"both lots fulfilled")

func memento():
	prepare(1,true)
	approach("biscuits",-.382)
	var keeps=room.locations.current.keepsakes
	check(keeps.biscuit.visible and not keeps.lifting,"no treat field required")
	await shot("lid")
	data.career.treat={"packed":data.day,"given":0}
	room.sync(data)
	check(keeps.lifting,"lift one biscuit")
	room.locations.current.advance(.489)
	check(keeps.lid.position.x>.144 and keeps.biscuit.position.y>.27,"clear rising biscuit")
	await shot("treat")
	room.locations.current.advance(1.26)
	room.sync(data)
	check(not keeps.biscuit.visible and not keeps.lifting,"do not take a second")
	var pocket:Dictionary=data.career.treat
	prepare(2,true)
	approach("lab_photo")
	check(not room.station_enabled("biscuits"),"jar remains in the store")
	data.career.treat=pocket
	data.day=pocket.packed
	data.career.site=1
	room.sync(data)
	check(not keeps.biscuit.visible and not keeps.lifting,"return with biscuit")
	room.set_motion(false)
	data.day+=1
	room.sync(data)
	check(keeps.biscuit.visible,"replenish")
	data.career.treat.packed=data.day
	room.sync(data)
	check(not keeps.lifting and not keeps.biscuit.visible and keeps.lid.rotation==Vector3.ZERO,"reduced motion settled")

func run():
	if not OS.has_feature("editor") or "--fixture" not in args or (capture and DisplayServer.get_name()=="headless"):
		quit(2)
		return
	folder="res://build/four/art/CounterProof/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(3)
	room._clients.exchange_completed.connect(record)
	room._clients.set_process(false)
	for site in [1,2]:
		for enabled in [false,true]:
			handover(site,enabled,"Maya","pad")
			handover(site,enabled,"Nina","tv")
			crew(site,enabled)
	room._clients.set_process(true)
	await memento()
	await visit(0)
	check(not room.station_enabled("biscuits") and not room.station_enabled("lab_photo"),"private keepsakes")
	room.queue_free()
	await frames(5)
	print("PASS" if not errors else "FAIL"," service ",checks," checks ",transfers," paid returns ",errors," errors")
	quit(int(errors>0))

