extends "res://tests/home3_view.gd"
## Two unlike units on one visit. Verify serial identity during intake, storage,
## collection and after compressing the gap between appointments.
const A={"id":1,"serial":17,"name":"June","kind":"radio"}
const B={"id":2,"serial":18,"name":"June","kind":"pc"}
const FIRST={"id":1,"name":"June"}
const SECOND={"id":2,"name":"June"}
var clients
var stage
var events:=[]
var doubled:=false
var gaps:=0.


func tick(seconds:float):
	for i in int(ceil(seconds*30.)):
		clients.advance_clock(1./30.)
		clients._process(1./30.)
		if clients._exiting.size()+clients._drop.size()+clients._pickup.size()>1:
			doubled=true
		if not clients._pickup.is_empty():
			gaps=maxf(gaps,clients._pickup[0].pose.grip_gap)


func line():
	if clients._pickup.is_empty(): return {}
	var n=clients._pickup[0]
	return {"ticket":n.ticket,"name":n.owner_name,"serial":n.serial,"kind":n.motion.kind}


func visit(day:int,skip:bool):
	events.clear()
	doubled=false
	gaps=0.
	data={"home":s,"day":day,"closed":false,"tickets":{},"jobs":[],"queue":["June"],
		"kinds":{"June":"radio"},"bays":["","","","",""],"carried":0,"pickups":[],"serials":{}}
	room.sync(data)
	check(clients.at_counter("June",false),"one source")
	check(clients._drop.size()==1 and clients._drop[0].motion.kind=="radio","intake match")
	data.jobs=[A,B]
	data.tickets.June=1
	data.serials.June=17
	data.queue.clear()
	data.tray_ids=[1,2]
	room.sync(data)
	check(stage._devices.size()==2,"two customer props")
	check(stage._devices[1].kind=="radio" and stage._devices[1].serial==17,"first on tray")
	check(stage._devices[2].kind=="pc" and stage._devices[2].serial==18,"second on tray")
	check(stage._devices[1].node.position.distance_to(stage._devices[2].node.position)>.29,"separate pads")
	data.bays=["17 June","18 June","","",""]
	data.tray_ids=[]
	room.sync(data)
	for i in 2:
		check(room._bays[i].part.get_child_count()==1,"right shelf")
	tick(17.)
	data.approaching=[{"id":1,"name":"June","eta":6.}]
	room.sync(data)
	tick(6.05)
	data.approaching=[]
	data.pickups=[FIRST]
	data.carried=1
	data.bays[0]=""
	room.sync(data)
	tick(3.)
	check(clients.at_counter("June",true),"first saw counter")
	check(line()=={"ticket":1,"name":"June","serial":17,"kind":"radio"},"first claim identity "+str(line()))
	check(room.carried_anchor.get_child_count()==1,"hand one")
	clients.speak("June",1.1)
	tick(1.34)
	data.carried=0
	data.pickups=[]
	data.jobs=[B]
	data.tickets.June=2
	data.serials.June=18
	data.kinds.June="pc"
	data.approaching=[{"id":2,"name":"June","eta":16.}]
	room.sync(data)
	check(not stage._devices.has(1),"no paid model")
	check(stage._devices[2].serial==18 and stage._devices[2].kind=="pc","second unaltered")
	if not skip:
		tick(5.)
		check(clients._pickup.is_empty(),"first departure with pending second claim")
		tick(11.)
	data.approaching=[]
	data.pickups=[SECOND]
	room.sync(data)
	tick(12.)
	check(clients.at_counter("June",true),"second saw counter")
	check(line()=={"ticket":2,"name":"June","serial":18,"kind":"pc"},"second identity "+str(line()))
	data.carried=2
	data.bays[1]=""
	room.sync(data)
	check(room.carried_anchor.get_child_count()==1,"hand two")
	data.pickups=[]
	data.jobs=[]
	data.carried=0
	data.tickets={}
	data.serials={}
	room.sync(data)
	tick(19.)
	check(not doubled,"one actor across both payments")
	check(events==[1,-1,-2],"one drop-off and both payments "+str(events))
	check(clients._drop.is_empty() and clients._pickup.is_empty() and clients._exiting.is_empty(),"empty street")
	check(stage._devices.is_empty(),"no stale props")
	print("Day ",day,", skip ",skip,", events ",events,", max wrist reach gap ",snappedf(gaps,.00001))


func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	clients=room._clients
	stage=room._staging
	clients.set_process(false)
	clients.exchange_completed.connect(func(who,id,pickup):
		if who=="June": events.append(-id if pickup else id))
	visit(1,false)
	visit(2,true)
	print(checks," duplicate ticket checks, ",errors," errors")
	room.queue_free()
	await frames(3)
	quit(int(errors>0))
