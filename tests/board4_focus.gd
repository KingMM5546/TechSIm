extends "res://tests/exam3.gd"
## Start the usual dual-fault route. On the first visible frame of a lifted
## board inspect P1, use the contact fixture on the actual model and cancel a
## partial cleaning gesture. Then finish the normal diagnosis and pickup.
var early_turns:=0
var early_inputs:=0

func capture_teardown(view:String):
	if errors:return
	if view=="reverse":
		var b=game.bench
		var before:Dictionary=b.r.duplicate(true)
		var board:Node3D=b.model.models.td_main
		var initial:=target("td_edge")
		var model:Vector2=b.camera.unproject_position(board.to_global(Vector3(5.336,.421,3.465)))
		var arrival:=Engine.get_process_frames()
		expect(b.at(model)=="td_edge" and initial.distance_to(model)<12.,"contact surface maps to P1")
		expect(board.position.y>.3065,"board is still settling at input")
		if errors:return
		motion(model)
		expect(b.hover=="td_edge","moving P1")
		await key(KEY_I)
		expect(game.mode=="examine" and game.exam.id=="td_edge","immediate P1 inspection")
		if errors:return
		print("INSPECT key_frame=",arrival," mode_start_by=",Engine.get_process_frames()," item=",game.exam.id," model=",model)
		early_turns+=1
		await frames(12)
		await button("Ω")
		await frames(10)
		var q=game.exam.probes
		expect(q and not q.clipped,"P1 has two exposed image targets")
		if errors:return
		var a:Vector2=q.global_position+q.handles[0]
		var z:Vector2=q.global_position+q.handles[1]
		await click(a)
		expect(q.armed==0 and b.r==before,"probe A pending")
		await click(z)
		var result:Array=T.probe(b.r,"td_edge")
		expect(game.exam.dial.done and b.r.casefile.spots.td_edge==[result[0],result[0]],"P1 physical reading")
		await snap("early_probe")
		await button("Return to Parts")
		await click(target("td_main"))
		expect(not T.lifted(b.r),"return the bare board")
		await click(target("td_main"))
		expect(T.lifted(b.r),"lift once again")
		if errors:return
		var at:=target("td_edge")
		var trailing:=at
		for dy in 79:
			var q0:=at+Vector2(0.,dy)
			if b.at(q0)=="td_edge":trailing=q0+Vector2.DOWN
		motion(trailing)
		expect(b.hover=="td_main","initially bare board")
		await frames(7)
		expect(b.at(trailing)=="td_edge" and b.hover=="td_edge","moving contact takes focus under a still cursor")
		await key(KEY_I)
		expect(game.mode=="examine" and game.exam.id=="td_edge","inspect P1 after lift without moving")
		if errors:return
		await key(KEY_ESCAPE)
		await click(target("td_clean"))
		expect(b.tool=="cleaner" and T.cost(b.r)==T.cost(before),"choosing pen is free")
		var old:Dictionary=b.r.duplicate(true)
		var p:=target("td_edge")
		motion(p)
		mouse(p,true)
		motion(p+Vector2(-64.,3.),MOUSE_BUTTON_MASK_LEFT)
		await snap("early_wipe")
		await key(KEY_ESCAPE)
		mouse(active_cursor,false)
		await frames(2)
		expect(game.mode=="bench" and not b.drag and b.r==old,"abort a partial wipe")
		if errors:return
		p=target("td_edge")
		await click(p,p+Vector2(0.,74.))
		expect(b.r==old and b.tool=="cleaner","no contamination charge after slip")
		await snap("off_pad")
		await key(KEY_SPACE)
		expect(b.tool=="hand","set pen down")
		early_inputs+=1
	await super.capture_teardown(view)

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	folder="res://build/four/board4/focus"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await service("dual")
	if errors:return
	await collect("09")
	expect(game.d.last.variant==6 and game.d.last.mistakes==0,"unchanged clean return")
	expect(early_turns==1 and early_inputs==1,"early actions executed through pickup")
	await finish()
