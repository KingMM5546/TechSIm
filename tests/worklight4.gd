extends "res://tests/home3_view.gd"
## Native room geometry, lighting, lens and reduced-motion shop. Compare a
## static room with and without conservative shadow exclusion. This probe
## never changes a service ticket or reads a profile.
const OFF=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ON=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
var observations:=0
var peak_removed:=0
var saved_frames:=0

func image() -> Dictionary:
	await frames(3)
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image()
	if result.get_format()!=Image.FORMAT_RGBA8:result.convert(Image.FORMAT_RGBA8)
	return {
		"image":result,"bytes":result.get_data(),
		"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	}

func difference(a:PackedByteArray,b:PackedByteArray)->Vector2i:
	if a==b:return Vector2i.ZERO
	var peak:=0
	var changed:=0
	for i in a.size():
		var d:=absi(a[i]-b[i])
		peak=maxi(peak,d)
		if d>4:changed+=1
	return Vector2i(changed,peak)

func compare(time:int,vantage:String):
	var light:=room.daylight
	var subset:int=light._tools.filter(func(node):return node.cast_shadow==OFF).size()
	for object in light._tools:object.cast_shadow=ON
	var before:=await image()
	light._paint()
	var after:=await image()
	var expected:int=before.primitives-after.primitives
	var diff:=difference(before.bytes,after.bytes)
	var tag:=str(time)+"-"+vantage
	if diff.x>0:
		for object in light._tools:object.cast_shadow=ON
		var again:=await image()
		var moving:=difference(before.bytes,again.bytes)
		print("REFERENCE ",tag," repeated base ",moving)
		light._paint()
		# An unrelated material driven by shader TIME can move between
		# captures. Always print its magnitude and save both frames.
		if capture:
			before.image.save_png("res://build/four/light-"+tag+"-all.png")
			after.image.save_png("res://build/four/light-"+tag+"-desk.png")
			saved_frames+=2
		check(diff.x<=moving.x+6 and diff.y<=moving.y+4,"visible difference "+tag)
	check(expected>=0,"no additional submissions "+tag)
	peak_removed=maxi(peak_removed,expected)
	print("LIGHT ",tag,"  off ",subset,"/",light._tools.size(),"  primitives ",before.primitives," > ",after.primitives,"  draws ",before.draws," > ",after.draws,"  changed channels (4+) and max difference ",diff)
	observations+=1

func run():
	if DisplayServer.get_name()=="headless" or not OS.has_feature("editor"):
		quit(2)
		return
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.set_motion(false)
	data.clock_minutes=540
	room.sync(data)
	await frames(7)
	room.process_mode=Node.PROCESS_MODE_DISABLED
	var lighting:=room.daylight
	check(lighting._tools.size()>=5,"real desk tools")
	var tracked:=lighting._tools.duplicate()
	var views:={
		"wall":[Vector3(.61,1.63,-1.692),Vector3(.47,1.064,-3.64)],
		"wide":[Vector3(-2.2,1.59,.926),Vector3(.782,1.307,-2.963)],
		"door":[Vector3(-2.32,1.632,-.25),Vector3(-5.72,1.341,-.25)]}
	for time in [540,735,891,1019,1080,540]:
		room.set_clock(time)
		check(lighting.minute==float(time),"clock seeks "+str(time))
		check(lighting._tools==tracked,"stable fixture identities")
		var active:=0
		for node in tracked:
			var bounds:AABB=node.global_transform*node.get_aabb()
			var n:=lighting.sun.global_basis.z
			var at:=bounds.position+n*((-5.5-bounds.position.x)/n.x)
			if node.cast_shadow==OFF:
				check(at.y>3.27 or at.z>3.31,"whole silhouette outside west opening")
			else:active+=1
		if time==1080:check(active==tracked.size(),"all dynamic casters restored by dusk")
		if time==540:check(active<tracked.size(),"morning culling active")
		for id in views:
			await aim(views[id][0],views[id][1])
			await compare(time,id)
	check(peak_removed>0,"real shadow pass reduction")
	room.queue_free()
	await frames(4)
	print("LIGHT frames saved ",saved_frames)
	print("PASS" if not errors else "FAIL"," LIGHT ",checks," checks, ",observations," comparisons, ",peak_removed," peak fewer primitives, ",errors," issues")
	quit(int(errors>0))
