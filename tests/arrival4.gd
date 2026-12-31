extends "res://tests/counter4.gd"
## The first visitor is the walking objective, not a second queue. Drive
## the real switch, planner pin and counter. As in counter4, compress travel,
## waiting and service, and keep the campaign in a private fixture folder.
var hud
var paper
var room

func inspect_walk(label:String):
	await snap(label)
	var info:Dictionary=paper.info
	print("WALK ",label," frame=",Engine.get_process_frames()," goal=",game.goal(),
		" key=",info.key," station=",info.here," status=",info.line,
		" compass=",hud.destination_name if hud.compass.visible else "off"," edge=",hud.edge if hud.compass.visible else 0,
		" said=",paper.talk_name if paper.talk_time>0. else "",
		" caption=",game.guide_voice._caption," notice=",hud.result.text if hud.note.visible else "")

func face(station:String):
	var offset:=Vector2.LEFT if station=="door" else Vector2.RIGHT
	var at:Vector2=room.STATIONS[station]+offset*(1.7 if station=="door" else 1.4)
	room.body.position=Vector3(at.x,.002,at.y)
	room.body.rotation.y=atan2(offset.x,offset.y)
	room.camera.rotation.x=-.20
	await frames(3)
	expect(room.station()==station,"face "+station)

func opening(engineering:bool):
	seed(411127)
	game.start(engineering)
	await frames(4)
	if game.mode=="intro":await key(KEY_ESCAPE)
	d=game.d
	expect(game.mode=="walk" and room.station()=="door" and paper.info.here=="Garage switch","wall controls before opening")
	await key(KEY_E)
	expect(d.phase=="open" and d.queue.is_empty(),"switch opens the shop before anyone arrives")
	expect(game.goal()[0]=="intake" and (paper.info.navigate or hud.note.visible),"the switch points to the next stop")
	if game.reduced and game.coach:
		await inspect_walk("10_guided_open")
		expect(hud.compass.visible and hud.edge and "Drop-off" in paper.info.line,"direction at wall before anyone arrives")
		# Let the real campaign clock announce the first visitor. The
		# fixture runs at 30 simulated frames per second in both modes.
		var due:float=d.visits.front().at
		var start:=Engine.get_process_frames()
		while d.queue.is_empty() and Engine.get_process_frames()-start<80:await process_frame
		print("Scheduled arrival ",due,"s shown ",d.time,"s frame ",Engine.get_process_frames())
		expect(d.time>=due and d.time-due<=1./30.+.0001 and "Maya" in paper.info.line,"same-tick visible arrival")
	else:
		await inspect_walk("01_open" if engineering else "08_quiet_open")
		if engineering:expect(not hud.note.visible and not hud.destination_name and "counter" in paper.info.task,"countdown and marker without a second message")
		else:expect(hud.note.visible and "drop-off counter" in hud.result.text,"explicit guidance with directions off")
		await skip(6.)
	expect(d.queue==["Maya"],"one real arrival")
	if engineering:expect(game.cues.played.has("bell"),"arrival bell")
	expect(paper.talk_name=="Maya" and paper.talk_copy==game.speech("Maya",0) and paper.talk_time>0.,"arrival speech retained")

func first_visit():
	await opening(true)
	await inspect_walk("02_arrival")
	expect(paper.info.task=="Meet Maya at drop-off." and not paper.info.here,"one named walking task")
	expect(not hud.note.visible and not paper.info.line,"no redundant alert or count")
	expect(hud.compass.visible and not hud.edge and not hud.destination_name and hud.pointing.x>640.,"point to the correct lane without covering the sign")
	if errors:return
	await key(KEY_F3)
	await inspect_walk("03_caption")
	expect(paper.captioning and game.guide_voice.visible and game.guide_voice.last=="arrive","requested caption")
	expect("Maya" in paper.info.line and "Drop-off" in paper.info.line,"destination stays legible while speaking")
	await face("door")
	await inspect_walk("04_wall")
	expect(hud.edge and hud.compass.visible and paper.info.here=="Garage switch" and "Maya" in paper.info.line,"offscreen arrow and wall prompt coexist")
	await key(KEY_E)
	expect(game.mode=="door" and find_button("Show me drop-off")!=null,"garage stays open with a queue")
	await button("Show me drop-off")
	expect(hud.pinned=="intake" and hud.destination_name=="Drop-off" and paper.info.line=="1 drop-off","explicit pin has a full label and count")
	await interact("intake")
	expect(game.mode=="intake" and not hud.pinned,"real counter reached")
	await key(KEY_ESCAPE)
	expect(Bindings.assign(game.bindings,KEY_E,KEY_N)=="","alternate interaction")
	game.apply_preferences()
	await inspect_walk("05_near")
	expect(hud.target_here and hud.prompt_open and paper.info.here=="Meet Maya" and paper.info.key=="N","one remapped action within reach")
	expect(not paper.info.line and not hud.note.visible,"no duplicate caption beside the action")

func clear_notice():
	var bounds:Rect2=hud.note.get_rect()
	# The quote can reach y=89. Even the widest clock ends at x=456.
	var status:float=hud.medium.get_string_size(paper.info.line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38.
	expect(bounds.end.y<=81. and bounds.position.x>=456. and bounds.end.x<=1244.-status-12.,"notice clears speech, clock and queue")

func queue_and_claim():
	var second:Dictionary=d.visits[1]
	await skip(second.at-d.time+.03)
	await inspect_walk("06_queue")
	expect(d.queue==["Maya",second.name] and second.name!="Maya" and shop.waiting().size()==3,"two visitors with three devices")
	expect(paper.info.line=="2 drop-offs" and paper.info.here=="Drop-off" and hud.note.visible and second.name in hud.result.text,"new visitor and queue stay visible")
	clear_notice()
	await key(KEY_N)
	expect(game.mode=="intake","remapped interaction opens the offer")
	await button("Accept repair")
	expect(shop.tray_count()==1 and "Tray" in paper.info.line and "1 drop-off" in paper.info.line,"tray and waiting visitor")
	game.bindings.clear()
	game.apply_preferences()
	await interact("shelf")
	await button("Store the whole")
	await button("01")
	expect(game.goal()[0]=="bench" and "Maya" in paper.info.line and "1 drop-off" in paper.info.line,"carried job takes priority")
	restore_job(1)
	await interact("shelf")
	await button("Store and notify")
	await skip(maxf(shop.job(1).arrival,d.visits[1].at)-d.time+.05)
	await inspect_walk("07_pickup")
	expect(d.pickups.size()==1 and "1 pickup" in paper.info.line and "drop-off" in paper.info.line,"both service lines visible")
	expect(hud.note.visible and hud.result.text=="2 drop-offs and 1 pickup waiting.","mixed arrival alert agrees with both counts")
	clear_notice()
	expect(game.goal()[0]=="shelf" and game.goal()[1].contains("Maya"),"claim still takes priority")
	await skip(50.)
	await skip(1500.)
	expect(hud.note.visible and "5 PM" in hud.result.text,"closing time still announced")

func replay_destination(id:String,word:String):
	if errors:return
	game.cues.speaker.stop()
	await key(KEY_F3)
	var voice=game.guide_voice
	print("PICKUP ",d.carried," ",game.goal()," ",voice._caption)
	expect(voice.context()==id and voice.visible and word in voice._caption and game.cues.instruction==id,"spoken "+id)

func return_from_bench():
	for i in 4:
		if game.mode=="bench":await key(KEY_ESCAPE)
	expect(game.mode=="walk","bench releases to the room")

func revisit_claim():
	var ticket:Dictionary=shop.job(2)
	var r:Dictionary=ticket.repair
	var paid:int=d.cents
	expect(ticket.kind=="keyboard" and ticket.ready and ticket.arrived,"ready for a second look")
	await interact("bench")
	if errors:return
	await replay_destination("pickup","counter")
	expect(ticket.name in paper.info.done_text,"already notified owner on HUD")
	await key(KEY_G)
	await replay_destination("pickup","counter")
	await return_from_bench()
	if errors:return
	expect(ticket.ready and d.cents==paid,"viewing did not reopen the job")
	# Open a second time, lift one retainer, then change our mind.
	expect(Fit.apply(r,"isolate","hand",true,false,"",0.,-1,d.stock)[0],"switch off")
	D.invalidate(r)
	expect(Fit.apply(r,"undo","hand",true,false,"",0.,-1,d.stock)[0],"reopen")
	good(shop.commit_repair())
	game.walk()
	expect(not ticket.ready and ticket.arrived and not r.tested,"original owner waiting for recheck")
	await interact("pickup")
	expect(find_button("Show me the bench")!=null and not find_button("Return device"),"unverified repair needs the bench")
	await key(KEY_ESCAPE)
	expect(W.Fasteners.turn(r,0,-1,false,true)[0],"loosen one retainer")
	expect(Fit.apply(r,"undo","hand",true,false,"",0.,-1,d.stock)[0],"re-seat")
	good(W._process_job(r,d.stock,1))
	expect(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"restore power")
	for probe in D.requirements(r):expect(D.observe(r,probe)[0],"repeat "+probe)
	good(shop.commit_repair())
	game.walk()
	game.persist()
	expect(not ticket.ready and r.tested and Journal.valid(d),"retest needs sign-off")
	await replay_destination("shelf","shelf")
	await interact("pickup")
	expect(find_button("Show me the shelf")!=null and not find_button("Show me the bench") and not find_button("Return device"),"retested repair needs only the shelf")
	await snap("12a_signoff")
	await button("Show me the shelf")
	expect(game.goal()[0]=="shelf","pin after retest")
	await interact("shelf")
	await button("Store and notify")
	expect(ticket.ready and ticket.arrived and d.cents==paid and d.pickups.size()==1,"just one claim and no duplicate bonus")
	await interact("shelf")
	await button("02")
	await replay_destination("pickup","counter")

func two_claims():
	# The first two same-day owners are Maya and the keyboard customer.
	# Keep the radio as a check of tomorrow's paid tester vs today's loan.
	game.start(true)
	await frames(4)
	if game.mode=="intro":await key(KEY_ESCAPE)
	d=game.d
	await interact("door")
	historic_schedule()
	await skip(65.)
	good(shop.accept())
	good(shop.decline())
	good(shop.accept())
	good(shop.accept())
	good(shop.batch())
	good(shop.take(1))
	game.sync_world()
	expect(shop.job(1).same and shop.job(2).same and shop.job(3).kind=="radio","two same-day pickups and a radio")
	if errors:return
	restore_job(1)
	good(shop.store_device())
	good(shop.take(1))
	game.walk()
	await replay_destination("early","safe on the shelf")
	good(shop.take(2))
	restore_job(2)
	good(shop.store_device())
	game.walk()
	await skip(21.)
	expect(d.pickups.size()==2 and d.pickups.front().id==1 and d.pickups.back().id==2,"physical arrivals in appointment order")
	game.guide_voice.tip("bonus")
	await replay_destination("fetch","shelf")
	await interact("shelf")
	await button("02")
	expect(game.goal()[0]=="shelf" and "Maya" in game.goal()[1] and "01" in game.goal()[1],"wrong owner gets the first bay number")
	expect(hud.note.visible and "Maya" in hud.result.text and "01" in hud.result.text,"at the shelf the prompt still identifies whose bay to use")
	await replay_destination("swap","switch devices")
	await inspect_walk("12_switch")
	await interact("pickup")
	expect(not find_button("Return device"),"cannot hand off second ticket to first customer")
	await key(KEY_ESCAPE)
	await interact("shelf")
	await button("01")
	expect(game.goal()[0]=="pickup","carry the right job")
	await replay_destination("handover","counter")
	await interact("pickup")
	await button("Return device")
	await button("Done")
	await replay_destination("fetch","shelf")
	await interact("shelf")
	await button("02")
	await replay_destination("pickup","counter")
	await revisit_claim()
	if errors:return
	await interact("pickup")
	await button("Return device")
	await button("Done")
	expect(not d.pickups and d.books.paid==2,"both claims paid exactly once")
	good(shop.take(3))
	good(shop.order({"signal":1},false))
	game.walk()
	await replay_destination("gear","borrow")
	good(shop.store_device())
	good(shop.close_day())
	good(shop.next_day())
	good(shop.open())
	good(shop.take(3))
	game.walk()
	expect(game.goal()[0]=="delivery","today's purchased signal tester")
	await replay_destination("tester_delivery","drop-off")
	await interact("bench")
	expect(game.bench.tester_ordered and not game.bench.has_tester(),"purchase locks until collection")
	await key(KEY_G)
	await key(KEY_F3)
	expect(game.guide_voice.visible and "drop-off" in game.guide_voice._caption,"ordered purchase F3 on the bench")
	await snap("13_signal")
	if errors:return
	await return_from_bench()
	good(shop.collect())
	game.walk()
	expect(game.goal()[0]=="bench" and game.guide_voice.context() not in ["tester_delivery","gear"],"collected purchase is usable")
	game.persist()
	restore_snapshot()

func quiet():
	game.reduced=true
	game.coach=false
	game.cues.muted=true
	game.apply_preferences()
	await opening(false)
	await inspect_walk("09_quiet")
	expect(room.station()=="door" and paper.info.here=="Garage switch","reduced motion preserves the player's view")
	expect(not hud.compass.visible and not paper.info.navigate and paper.info.line=="1 drop-off","optional directions stay off")
	expect(hud.note.visible and "Maya" in hud.result.text,"arrival text with sound and directions off")
	game.coach=true
	game.apply_preferences()
	await opening(false)
	await inspect_walk("11_guided")
	expect(hud.compass.visible and hud.edge and "Maya" in paper.info.line and not hud.note.visible,"wall still gives a direction with motion reduced")

func run():
	capture=DisplayServer.get_name()!="headless"
	folder="res://build/four/arrival/"+str(OS.get_process_id())+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(9)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"private run")
	shop.save_path=folder+"walk.save"
	hud=game.ui
	paper=hud.paper
	room=game.garage
	print("ARRIVAL ",folder," window=",DisplayServer.window_get_size())
	await first_visit()
	if errors:return
	await queue_and_claim()
	if errors:return
	await two_claims()
	if errors:return
	await quiet()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS walk arrivals ",count," failures ",errors)
	quit(1 if errors else 0)
