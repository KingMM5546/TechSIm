extends "res://tests/teardown.gd"
## Real viewport events for the desk, both drawers, resistance scale and jaw
## contact. The enlarged meter shots use a temporary inspection camera only
## after reading the display in normal play. No save file is read or written.
const Route=preload("res://tests/seam4_input.gd")
var folder:=""
var images:=0
var sample:=false

# Optional uncapped authoring sample. Keep readback and PNG work outside
# the sample, move real tweezers over their connector, then restore the tip.
func intervals(id:String):
	var b=game.bench
	var tip:Vector2=b.cursor
	for i in 12:await process_frame
	var costs:=PackedFloat64Array()
	var stamp:=Time.get_ticks_usec()
	for i in 60:
		if id.begins_with("jaws"):Route.motion(b,tip+Vector2.from_angle(TAU*i/60.)*12.,b.cursor,0)
		await process_frame
		var now:=Time.get_ticks_usec()
		costs.append((now-stamp)*.001)
		stamp=now
	costs.sort()
	print("INTERVALS ",id," median %.2f ms p95 %.2f ms max %.2f ms"%[costs[30],costs[57],costs[59]])
	if id.begins_with("jaws"):Route.motion(b,tip,b.cursor,0)

func picture(id:String):
	if sample and id in ["organizer","jaws-pad","jaws-radio","whole-phone","whole-tv"]:await intervals(id)
	if not capture: return
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels:=root.get_texture().get_image()
	expect(pixels.save_png(folder+id+".png")==OK,"record "+id)
	print("DESK ",id," ",pixels.get_size()," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," calls")
	images+=1

func storage():
	context="moving tools and removable dividers"
	var b=game.bench
	key(KEY_T)
	click(target("drawer0"))
	b.racks.advance(.5)
	expect(b.view=="drawer" and b.drawer==0 and b.racks.trays[0].visible,"drawer handle")
	var collar=b.racks.cells[0].get_node("Key collar").mesh
	click(target("driver"))
	expect(b.tool=="driver","pick driver")
	expect(b.racks.cells[0].get_node("Key collar").mesh==collar,"immutable collar geometry")
	click(target("bay0"))
	expect(b.tool=="hand","return driver to original home")
	key(KEY_Q)
	b.racks.advance(.5)
	expect(b.racks.trays[1].visible and not b.racks.trays[0].visible,"other drawer")
	b.upgrades.append("UP39")
	b.racks.upgrades=b.upgrades
	key(KEY_A)
	expect(b.racks.cells.size()==12 and b.view=="arrange","both rows and staging")
	for row in 3:
		expect(b.racks.cells[row*4].get_parent().find_child("Positions *",false,false)!=null,"index strip "+str(row))
	var state:Dictionary=b.slots.duplicate()
	await picture("organizer")
	click(target("divider_b"))
	click(target("bay9"))
	expect(b.slots==state,"no divider on staging")
	key(KEY_ESCAPE)
	key(KEY_X)
	b.upgrades.erase("UP39")

func jaws(kind:String):
	context="microscope registration"
	var b=game.bench
	var original:Dictionary=b.r.duplicate(true)
	key(KEY_3)
	var id:="plug" if kind=="pad" else "td_wire"
	if kind!="pad":
		key(KEY_V)
		expect(b.parts,"inspect harness")
	var p:=target(id)
	Route.motion(b,p,b.cursor,0)
	await process_frame
	await process_frame
	var unzoomed:float=b.held.global_basis.z.length()/b.camera.size
	expect(is_equal_approx(unzoomed,17.7/720.),"normal reach")
	key(KEY_C)
	expect(b.view=="scope","scope key")
	p=target(id)
	if not p.is_finite(): return
	Route.motion(b,p,b.cursor,0)
	await process_frame
	await process_frame
	expect(b.held.visible and b.held.key=="tweezers","visible held tool")
	var steel:=false
	for i in b.held.mesh.mesh.get_surface_count():
		var base:Material=b.held.mesh.mesh.surface_get_material(i)
		if base.resource_name=="nickel":
			var over:Material=b.held.mesh.get_surface_override_material(i)
			steel=over!=null and base!=over
	expect(steel,"held tip has a separate finish")
	expect(b.camera.unproject_position(b.held.grip.global_position).distance_to(p)<.025,"idle tip at cursor")
	expect(b.held.global_basis.z.length()/b.camera.size>unzoomed*1.32,"magnification")
	expect(b.at(p)==id,"target still reachable "+id+" got "+b.at(p))
	await picture("jaws-"+kind)
	raw(p,true)
	await process_frame
	await process_frame
	expect(b.camera.unproject_position(b.held.grip.global_position).distance_to(p)<.025,"contact tip at cursor")
	expect(b.r==original,"no service before release")
	if kind=="pad":await picture("pressed-pad")
	raw(p,false)
	key(KEY_C)
	if kind=="pad":
		expect(not b.r.connected,"unplug with normal scope click")
		click(target("plug"),target("socket"))
		expect(b.r.connected,"reconnect seated plug")
	else:
		expect(Deep.is_out(b.r,id),"release harness "+kind)
		click(target(id),target("td_socket"))
		expect(not Deep.is_out(b.r,id),"reseat harness "+kind)
		key(KEY_V)
	key(KEY_SPACE)

func detail_meter():
	var b=game.bench
	context="changing scale on the physical meter"
	_probe("plug","3.72 V")
	var t=b.table
	expect(t._meter_unit=="V" and t._meter_text=="3.72" and t._lcd.visible,"volts on physical unit")
	key(KEY_V)
	key(KEY_4)
	if capture:
		# Finish the switch to the parts mat and the probe equip before
		# timing a measurement. The engine callback includes driver waits.
		for i in 12:await process_frame
	var p:=target("td_wire")
	var before:Dictionary=b.r.duplicate(true)
	var tick:=Time.get_ticks_usec()
	click(p)
	var reading_us:=Time.get_ticks_usec()-tick
	expect(b.reading=="0.12 Ω" and b.r==before,"test lead without changing the repair")
	expect(t._meter_unit=="Ω" and t._meter_text=="0.12" and t._lcd.visible,"ohms on physical unit")
	if capture:
		await RenderingServer.frame_post_draw
		print("DESK click to state ",reading_us," us / frame_post_draw ",Time.get_ticks_usec()-tick," us (includes driver wait)")
	key(KEY_SPACE)
	var lcd:Mesh=t._lcd.mesh
	t.set_meter("0.12","Ω")
	expect(t._lcd.mesh==lcd,"no work for unchanged reading")
	key(KEY_V)
	key(KEY_T)
	b.pointer.visible=false
	await picture("meter-distance")
	b.camera.size=11.9
	b.camera.rotation_degrees=Vector3(-33.,0.,0.)
	b.camera.position=t._lcd.global_position+b.camera.global_basis.z*75.+b.camera.global_basis.y*-2.134
	var mat:Basis=t._lcd.global_basis
	var cursor:Vector3=mat.inverse()*(-t.meter_selector.global_basis.z)
	expect(cursor.is_equal_approx(Vector3(cos(deg_to_rad(-79.2)),0.,sin(deg_to_rad(-79.2)))),"pointer at physical Ω mark")
	await picture("meter-ohms")
	t.set_meter("0.12","V")
	expect(t._lcd.mesh!=lcd and t._meter_text=="0.12","same digits, different legend")
	cursor=mat.inverse()*(-t.meter_selector.global_basis.z)
	expect(cursor.is_equal_approx(Vector3(cos(deg_to_rad(-135.3)),0.,sin(deg_to_rad(-135.3)))),"pointer at physical DC V mark")
	await picture("meter-volts")
	t.set_meter("OL","Ω")
	expect(t._lcd.visible and not t.display.visible,"overload segments")
	await picture("meter-open")
	t.set_meter("ERR")
	expect(not t._lcd.visible and t.display.visible,"non-numeric fallback")
	t.set_meter("0.00")
	expect(t._lcd.visible and t._meter_unit=="V","reset to volts")

func lamp(kind:String):
	context="lamp at the side of "+kind
	var b=game.bench
	var rig:Node3D=b.table.lamp_rig
	key(KEY_SPACE)
	key(KEY_T)
	var p:=target("lamp")
	expect(b.at(p)=="lamp" and (is_instance_valid(b.table._lamp_mat) and b.table._lamp_mat.visible)==b.wide,"lamp remains accessible")
	var end:=rig.to_global(Vector3(-4.5,.56,-21.6))
	if kind!="tv":expect(Vector2(end.x,end.z).distance_to(Vector2(-41.3,-28.75))<.01,"mains socket")
	if b.wide:
		expect(rig.position.z-5.33> -13.45,"base clear of oak chest")
	var lit:bool=b.lit
	click(p)
	expect(b.lit!=lit and b.table.task_light.visible==b.lit,"physical switch")
	click(p)
	expect(b.lit==lit,"restore lamp")
	if kind in ["tv","phone"]:
		await picture("whole-"+kind)
	if kind=="tv":
		# Signed clearance from lamp vertices to the upright TV cover proxy
		# measured along the lid normal, within the actual panel rectangle.
		var gap:=INF
		var chest:=AABB(Vector3(-57.505,-.28,-24.705),Vector3(12.51,12.76,11.25))
		var clean:=true
		var connected:=false
		var hood_right:=-INF
		for t in b.model.targets:
			if t[1]!="cover":continue
			var half:Vector3=t[2].size*.5
			for body:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
				var pose:Transform3D=t[0].global_transform.affine_inverse()*body.global_transform
				for i in body.mesh.get_surface_count():
					for v:Vector3 in body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
						var point:=body.to_global(v)
						if chest.has_point(point):clean=false
						if point.distance_to(Vector3(-41.024,-.126,-27.965))<.2:connected=true
						if body==b.table._lamp_mat:continue
						if point.y>7.:hood_right=maxf(hood_right,point.x)
						var q:Vector3=pose*v-t[2].get_center()
						if absf(q.x)<half.x and absf(q.z)<half.z:gap=minf(gap,q.y-half.y)
		print("DESK lamp to TV proxy ",snappedf(gap,.001)," cm")
		expect(is_finite(gap) and gap>0.,"lamp clears upright panel")
		expect(clean and connected,"TV lead passes chest to power strip")
		key(KEY_X)
		# The unrotated orthographic view also needs a clear silhouette.
		var left:=INF
		for mesh:MeshInstance3D in b.model.models.rear.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				for v:Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					left=minf(left,mesh.to_global(v).x)
		var separation:float=(left-hood_right)*root.get_visible_rect().size.y/b.camera.size
		print("DESK open silhouette gap %.1f viewport px"%separation)
		expect(is_finite(separation) and separation>4.,"visible gap at default view")
		return
	key(KEY_X)

func fastener_rail():
	context="tray identity, removal and reseating"
	var b=game.bench
	key(KEY_1)
	click(target("slot0"))
	expect(b.selected<0,"cannot arm a screw until the panel is back")
	key(KEY_SPACE)
	click(target("cover"))
	expect(b.r.stage=="tighten","select the panel in its carrier")
	await frames(14)
	key(KEY_1)
	click(target("slot3"))
	expect(b.selected==3 and not b.model.models.has("screw3"),"selected screw leaves its own well")
	await picture("thread-choice-"+b.kind())
	var turns:Array=b.r.turns.duplicate()
	turn("screw0")
	expect(b.r.turns==turns,"do not insert the wrong length or pitch")
	for i in 4:
		click(target("slot"+str(i)))
		expect(b.selected==i,"select matching screw "+str(i))
		turn("screw"+str(i))
		expect(not Fasteners.loose(b.r,i) and b.selected<0,"screw leaves the tray and clears selection")
	expect(b.r.stage=="test" and Fasteners.valid(b.r),"all four screws back")

func run():
	var flags:=OS.get_cmdline_user_args()
	capture="--capture" in flags
	sample="--sample" in flags
	if not OS.has_feature("editor") or "--fixture" not in flags or ((capture or sample) and DisplayServer.get_name()=="headless"):
		quit(2)
		return
	if sample:
		Engine.max_fps=0
		print("DESK viewport ",root.size," adapter ",RenderingServer.get_video_adapter_name()," 60 intervals after settling, uncapped launch required")
	if capture:
		folder="res://build/four/desk_survey/"+str(OS.get_process_id())+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await process_frame
	for kind in ["pad","phone","radio","tv","mouse","console"]:
		setup(kind,0,true)
		if kind=="pad":await storage()
		open()
		if not errors:await lamp(kind)
		if kind in ["pad","phone","radio"] and not errors:await jaws(kind)
		if kind=="pad" and not errors:await detail_meter()
		if kind in ["mouse","console"] and not errors:await fastener_rail()
		game.bench.free()
		if errors:break
	await process_frame
	print("FAIL" if errors else "PASS"," desk ",checks," checks ",errors," errors ",images," images ",folder)
	quit(1 if errors else 0)
