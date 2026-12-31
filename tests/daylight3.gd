extends "res://tests/home3_view.gd"
## Exercise clock-driven garage color and the neighborhood in isolation.
func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	data.clock_minutes=525
	room.sync(data)
	await frames(4)
	var sun=room.daylight
	check(sun.panes.size()==20,"front windows of ten houses")
	check(not sun.outdoor.is_empty(),"daylight reacts on baked houses")
	check(sun.ambient!=null,"front spill intact")
	check(sun.sun.light_color.is_equal_approx(Color("ffdeb0")),"morning palette")
	check(sun.sun.global_basis.z.normalized().dot(Vector3(-1.,.423,.506).normalized())>.99999,"entry direction")
	var lights=func():
		var n:=0
		for w in sun.panes:
			if w[0].visible:n+=1
		return n
	check(lights.call()==0,"all window lights off at open")
	room.set_motion(false)
	var reference:Dictionary=s.duplicate(true)
	var sequence:Array=[]
	for t in [540,740,922,1019,1080]:
		data.clock_minutes=t
		room.sync(data)
		room.set_clock(t)
		await frames(2)
		check(sun.minute==float(t),"clock settles in reduced motion")
		var count:int=lights.call()
		print(t," min, window lamps ",count," sky ",sun.env.fog_light_color," sun ",snappedf(sun.sun.light_energy,.001)," draw ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sequence.append([count,sun.sun.light_energy])
		await aim(Vector3(-2.5,1.63,-.15),Vector3(-10.2,1.465,-.125))
		await snap("clock-"+str(t)+"-counter")
		await aim(Vector3(-4.675,1.72,-1.373),Vector3(-25.4,3.141,-2.133))
		await snap("clock-"+str(t)+"-facade")
		await aim(Vector3(-1.499,1.65,-2.381),Vector3(4.73,1.143,2.122))
		await snap("clock-"+str(t)+"-room")
	check(s==reference,"clock does not change switch or prop state")
	check(sequence[1][1]>sequence[0][1] and sequence[1][1]>sequence[3][1] and sequence[3][1]>sequence[4][1],"light curve")
	check(sequence[2][0]==0 and sequence[3][0]>0 and sequence[3][0]<20 and sequence[4][0]==20,"staggered lit windows")
	data.day=3
	data.clock_minutes=540
	room.sync(data)
	check(sun.minute==540. and sun.sun.light_energy<sequence[0][1],"high thin cloud day")
	await aim(Vector3(-2.5,1.63,-.15),Vector3(-10.2,1.465,-.125))
	await snap("clock-haze")
	room.set_motion(true)
	room.set_clock(960)
	check(sun.minute==540.,"time skip eases")
	for i in 175:sun.advance(.0333)
	check(is_equal_approx(sun.minute,960.),"time skip reached the right light")
	data.day=8
	data.clock_minutes=525
	s.tier=3
	room.sync(data)
	check(sun.sun.light_color.is_equal_approx(Color("e3ebe8")),"cool task light in renovated shop")
	check(lights.call()==0,"reset lamps")
	check(sun.minute==525.,"morning after rent day")
	room.queue_free()
	await frames(4)
	print("Clock lighting ",checks," checks, ",errors," errors")
	quit(1 if errors else 0)
