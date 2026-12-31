extends "res://tests/home3_view.gd"
## Render fixture for the actual garage. No career data is loaded or written.
## --capture records both eye-level gameplay and fixed-camera product photos.
const Club=preload("res://garage/fix_club.gd")
var folder:String

func snap(id:String):
	if not capture:return
	await frames(2)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+id+".png")==OK,"wrote "+id)

func set_stage(level:int,n:int):
	data.day=8+7*(level-1)
	data.club={"stage":level,"week":level+1,"sessions":level,"served":[1,2].slice(0,n),"models":["pad","mouse"].slice(0,n)}
	room.sync(data)

func sight(eye:Vector3,target:Vector3,want:String):
	await aim(eye,target)
	var got:String=room.station()
	check(got==want,"aim "+str(eye)+" at "+str(target)+" expected "+want+" got "+got)

func sample_frame()->Vector2i:
	await frames(2)
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func offscreen(box:Club):
	# Same bench-facing view, same tier and session. Explicitly hiding the
	# cabinet is the negative control for engine frustum culling.
	await aim(Vector3(.165,1.632,2.971),Vector3(-.11,1.227,-3.64))
	var visible:=await sample_frame()
	box.hide()
	var hidden:=await sample_frame()
	box.show()
	var again:=await sample_frame()
	print("BENCH facing away, draws/primitives on ",visible," off ",hidden," on ",again)
	check(visible==hidden and again==hidden,"no offscreen cabinet draw cost")

func survey(level:int):
	var box:Club=room.fit.club
	check(box.stage==level,"built stage")
	check(box.has_node("Driver") and box.has_node("Pick"),"bench tools")
	check(box.has_node("Tweezers")== (level>=2),"precision kit")
	var expected:int=[0,1,2,3,8][level]
	check(box.faces.size()==expected,"one ray region per installed section")
	var cabinet:Mesh=box.get_node("Lending cabinet").mesh
	check(cabinet.get_surface_count()==3,"batched finish count")
	check(not box.is_processing() and not box.is_physics_processing(),"no per-frame cabinet processing")
	var registered:=0
	for hit in room.living.targets:
		if hit.id=="club":
			check(hit.anchor==null,"registered in world space")
			registered+=1
	check(registered==expected,"no obsolete hit regions")
	for face in box.faces:
		var center:Vector3=box.to_global(face.get_center())
		await sight(Vector3(-4.04,1.632,2.22),center,"club")
		var bounds:AABB=box.global_transform*face
		check(bounds.position.y>1.59 and bounds.position.z>4.24,"lamp and player clearance")
	if level<3:
		await aim(Vector3(-4.04,1.632,2.22),box.to_global(Vector3(.605,.125,.125)))
		check(room.station()!="club","missing wing is clear")
	for body in box.find_children("*","StaticBody3D",true,false):
		check((body.collision_layer & room.body.collision_mask)==0,"walk capsule clear")
	var id:int=box.get_instance_id()
	for n in [0,1,2,0]:
		set_stage(level,n)
		check(id==room.fit.club.get_instance_id(),"same display on progress")
		check(box.plate.text.ends_with("1 session" if level==1 else "%d sessions"%level),"sponsorship count")
		check(box.tally.text.ends_with("%d / 2"%n),"numbered progress")
		for j in 2:check(box.marks[j].visible==(j<n),"progress marker")
	set_stage(level,mini(level-1,2))
	await sight(Vector3(-3.76,1.632,2.66),Vector3(-4.13,2.20,4.28),"club")
	await snap("walk-"+str(level))
	print("STAGE ",level," shots ",folder," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	await aim(Vector3(-4.,1.632,.3),Vector3(-4.13,2.2,4.28))
	check(room.station()!="club","reject out of range")
	await aim(Vector3(-2.44,1.632,1.025),Vector3(-3.49,1.635,4.238))
	await snap("wide-"+str(level))
	if not capture:return
	# Product photos show the library sign, without example career counts.
	box.plate.text="NEIGHBORHOOD"
	box.tally.text="Tool library"
	for mark in box.marks: mark.hide()
	await snap("room-"+str(level))
	var x:=-3.918 if level==2 else -4.13
	var center:=Vector3(x,2.24 if level==4 else 2.205,4.31)
	await aim(Vector3(x+.178,2.035,3.12 if level>=3 else 3.247),center)
	await snap("preview-"+str(level))
	await aim(Vector3(-3.984,1.632,3.125),center)
	await snap("angle-"+str(level))
	box.show_session(data.club)
	if level==4:await offscreen(box)

func run():
	if not OS.has_feature("editor") or (capture and DisplayServer.get_name()=="headless"):
		printerr("FAIL editor only, capture requires a display")
		quit(2)
		return
	folder="res://build/four/club_scene/"+str(OS.get_process_id())+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	room=Garage.new()
	root.add_child(room)
	room.set_motion(false)
	room.set_active(true)
	s.tier=3
	data.day=8
	data.clock_minutes=755.
	room.sync(data)
	await frames(8)
	var base_count:int=room.living.targets.size()
	check(not room.fit.club,"no club before funding")
	await aim(Vector3(-3.76,1.632,2.66),Vector3(-4.13,2.20,4.28))
	check(room.station()!="club","no hidden aim before funding")
	await snap("walk-0")
	print("BASE calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	for level in range(1,5):
		var start:=Time.get_ticks_usec()
		set_stage(level,0)
		print("BUILD ",level," sync ms ",snappedf(.001*(Time.get_ticks_usec()-start),.1))
		await survey(level)
	await sight(Vector3(-1.64,1.632,2.07),Vector3(-1.64,1.65,4.05),"upgrades")
	await sight(Vector3(-3.76,1.632,2.4),Vector3(-3.79,1.19,3.93),"switch:lamp")
	await sight(Vector3(-3.8,1.632,2.11),Vector3(-4.712,.438,3.386),"flower:window")
	await sight(Vector3(-4.074,1.632,2.22),Vector3(-4.13,2.2,4.28),"club")
	data.club={"stage":4,"sessions":104,"week":132,"served":[5],"models":["pad"]}
	room.sync(data)
	check(room.fit.club.plate.text.contains("104 sessions"),"repeated sponsorship")
	check(room.fit.club.plate.text.contains("132"),"funded week")
	await snap("repeat")
	for invalid in [{},{"stage":4},{"stage":5,"sessions":7,"week":8,"served":[]},{"stage":1,"sessions":1,"week":1,"served":[]},{"stage":4,"sessions":1,"week":2,"served":[]},null]:
		data.club=invalid
		room.sync(data)
		check(not room.fit.club and room.living.targets.size()==base_count and room.station()!="club","reset stale target")
	set_stage(4,2)
	check(room.station()=="club","reload installed display")
	s.tier=0
	room.sync(data)
	check(not room.fit.club and room.station()!="club","reset home")
	room.queue_free()
	await frames(4)
	print("PASS " if not errors else "FAIL ",checks," cabinet checks, ",errors," failures")
	quit(int(errors>0))
