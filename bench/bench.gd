extends Node3D

signal changed
signal feedback(message:String,success:bool)
signal leave
signal sound(cue:String)
signal caddy
signal rework
signal measured(id:String,n:String)
signal dock_input(id:String)
var last_reading_note:=""

const Fasteners=preload("res://bench/fasteners.gd")
const FastenerMesh=preload("res://bench/fastener_mesh.gd")
const Viewpoint=preload("res://bench/viewpoint.gd")
const PickMotion=preload("res://bench/pick_motion.gd")
const DriverDial=preload("res://bench/driver_dial.gd")
const MouseHold=preload("res://bench/mouse_hold.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Jig=preload("res://bench/jig.gd")
const Swab=preload("res://bench/swab.gd")
const Teardown=preload("res://bench/teardown.gd")
const Hardware=preload("res://bench/hardware.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const Held=preload("res://bench/held.gd")
const Layout=preload("res://bench/organizer.gd")
const OrganizationUI=preload("res://bench/organizer_overlay.gd")
const Bindings=preload("res://ui/bindings.gd")
const Lesson=preload("res://bench/lesson.gd")

const Rules=preload("res://bench/repair.gd")
const Model=preload("res://bench/controller.gd")
const Table=preload("res://bench/furniture.gd")
const KEYS=[KEY_1,KEY_2,KEY_3]
const DRAWERS=["Upper drawer","Lower drawer"]
const LAYER=1
static var studio_sky:Sky
var model
var pick_motion:PickMotion
var mouse_hold:=MouseHold.new()
var equipment:Dictionary={}
var dock_open:=false
var dock_shift:=0.
var tester_connected:=false
var tester_ordered:=false
var held:=Held.new()
var wide:=false
var reduced:=false
var assist:=false
var coach:=true
var bindings:Dictionary={}
var optics:=0
var upgrades:Array=[]
var wear:Callable
var supply_guard:Callable
var life:Dictionary={}
var organizer:=OrganizationUI.new()
var lesson:=Lesson.new()
var stock:Dictionary={}
var lit:=true
var testing:=""
var meter_face=preload("res://ui/probe_meter.gd").new()
var reading:=""
var reading_time:=0.
var marker_time:=0.
var force_target:=""
var force_expiry:=0.
var hint_target:=""
var instrument:=false
var safe:=true
var parts:=false
var parts_lens:=Vector3.ZERO
var jig=Jig.new()
var swab:Swab
var last_frame:=0.
var since_click:=0.
var table=Table.new()
var racks=Table.new()
var camera:=Camera3D.new()
var key_light:=DirectionalLight3D.new()
var panel_light:=DirectionalLight3D.new()
var scope_zoom:=1.0
var scope_origin:=Vector3.ZERO
var optical_mask:=ColorRect.new()
var pointer:=Control.new()
var device:Node3D
var storage:Node3D
var r:Dictionary
var slots:Dictionary
var tech:bool
var powered:bool
var tool:="hand"
var view:="table"
var drawer:=0
var rear:=false
var hover:=""
var selected:=-1
var drag:Dictionary={}
var tilt:=0.
var spin:=0.
var offset:=Vector3.ZERO
var zoom:=1.
var previous:="table"
var previous_rear:=false
var table_look:=Vector2.ZERO
var arranged:=""
var cursor:=Vector2.ZERO

static func new_repair()->Dictionary: return Rules.fresh()
static func new_layout()->Dictionary: return Rules.layout()
static func valid_state(repair:Dictionary,layout:Dictionary)->bool: return (Fit.valid(repair) and Rules.valid(Rules.fresh(),layout)) if repair.has("kind") else Rules.valid(repair,layout)

func start(repair:Dictionary,layout:Dictionary,is_tech:bool,has_power:bool,supplies:Dictionary={},less_motion:=false):
	r=repair
	parts=Teardown.engaged(r) and (not Teardown.closed(r) and (not r.removed or r.teardown.out or r.teardown.studs or r.teardown.damage))
	reduced=less_motion
	stock=supplies
	racks.bindings=bindings
	racks.upgrades=upgrades
	racks.stock=stock
	# A user may assign another physical key to a standard tool.
	table.bindings=bindings
	wide=repair.has("kind")
	model=Hardware.new(r.kind) if wide else Model.new()
	pick_motion=PickMotion.new(kind())
	held.reduced=reduced
	add_child(held)
	slots=layout
	tech=is_tech
	powered=has_power
	rear=true
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.cull_mask=LAYER|2
	camera.current=true
	camera.far=280
	if DisplayServer.get_name()!="headless":
		preload("res://bench/work_light.gd").fit(camera)
	camera.environment=Environment.new()
	if not studio_sky:
		studio_sky=Sky.new()
		var panorama:=PanoramaSkyMaterial.new()
		panorama.panorama=preload("res://assets/maps/studio_small_08_1k.hdr")
		studio_sky.sky_material=panorama
	camera.environment.sky=studio_sky
	camera.environment.sky_rotation=Vector3(.104,1.11,-.061)
	camera.environment.background_energy_multiplier=.775
	camera.environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("392818")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	camera.environment.ambient_light_color=Color("fff5ec")
	camera.environment.ambient_light_energy=.58
	var key=key_light
	key.light_color=Color("ffedd6")
	key.light_energy=.46
	key.light_cull_mask=LAYER|2
	key.shadow_enabled=true
	key.shadow_opacity=.872
	key.directional_shadow_max_distance=155
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias=.61
	key.shadow_normal_bias=1.35
	key.rotation_degrees=Vector3(-61,-32,0)
	add_child(key)
	var fill=DirectionalLight3D.new()
	fill.light_cull_mask=LAYER|2
	fill.light_color=Color("d4eafa")
	fill.light_energy=.158
	fill.rotation_degrees=Vector3(-37,137,0)
	add_child(fill)
	if wide:
		panel_light.light_color=Color("ffeada")
		panel_light.light_energy=.40
		panel_light.rotation_degrees=Vector3(-83.,11.,0)
		panel_light.light_cull_mask=2
		add_child(panel_light)
	else: panel_light.free()
	var base=Node3D.new()
	base.name="Worktop"
	add_child(base)
	table.build(base)
	table.set_wide(wide or parts,kind()=="tv")
	view="device"
	build_overlay()
	draw_controller()
	draw_storage()
	pose()
	lesson.update(self,0.)

func build_overlay():
	add_child(optical_mask)
	optical_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	optical_mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mask:=ShaderMaterial.new()
	mask.shader=preload("res://bench/optics.gdshader")
	optical_mask.material=mask
	add_child(pointer)
	pointer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pointer.draw.connect(draw_cursor)

func draw_cursor():
	if view=="arrange":
		organizer.draw(self)
		return
	if seam_ready():
		pick_motion.project(self)
		pick_motion.draw(self)
		return
	lesson.draw(self)
	if has_parts_tab(): jig.draw_tab(self)
	if not held.visible: return
	meter_face.draw()
	pointer.draw_circle(cursor,3.12,Color("1c3734bb"))
	pointer.draw_circle(cursor,1.76,Color("f9db99" if not hover else "85ffd6"))
	DriverDial.draw(self)
	if drag.has("wipe"):jig.draw_wipe(pointer,cursor,drag.wipe)
	if swab and (drag.has("swab") or (swab.covered and hover==swab.target)):swab.draw(pointer,cursor)
	if drag and drag.precision and (wide or parts):
		var destination:=Lesson.drag_end(self,drag.id)
		if destination:
			for entry in model.targets:
				if entry[1]==destination:
					var goal:Vector2=camera.unproject_position(entry[0].to_global(entry[2].get_center()))
					pointer.draw_arc(goal,15.,0.,TAU,32,Color("78ffce"),2.6,true)

func _process(dt):
	if not r: return
	if racks.moving():
		racks.advance(dt)
		hover=at(cursor)
		pointer.queue_redraw()
	if wide: model.update(dt,testing,reduced)
	if pointer.visible: lesson.update(self,dt)
	if not seam_ready() or not pick_motion.process(self):
		held.follow(camera,cursor,pointer.visible and is_processing_unhandled_input() and view!="arrange" and not dock_open and not drag.get("right",false),not drag.is_empty(),view=="scope")
		if held.visible and held.key=="swab":
			# Keep the cotton end visible against the board under magnification.
			held.mesh.scale=Vector3.ONE*((2.4 if view=="scope" else 1.5) if tool=="swab" else 1.)
	reading_time=maxf(0.,reading_time-dt)
	marker_time+=dt
	if force_target and marker_time>force_expiry: force_target=""
	if marker_time-last_frame>.041 and pointer.visible and (reading_time>0. or wide or instrument or lesson.showing(self) or lesson.remaining>0. or assist or not tech):
		last_frame=marker_time
		pointer.queue_redraw()

func set_active(active:bool):
	set_process_unhandled_input(active)
	pointer.visible=active
	held.visible=false
	if not active:
		force_target=""
		lesson.clear()
		testing=""
	if not active and (drag or swab or arranged or organizer.armed or organizer.confirm>=0): cancel()
	if active:_settling()

func draw_controller():
	_clear_swab()
	# The parts mat occupies the whole bench. Move the controller's divided
	# tray and optics clear before rendering either side, including a resume.
	if table.wide_mat.visible!=(wide or parts):
		table.set_wide(wide or parts,kind()=="tv")
	if device: device.free()
	device=Node3D.new()
	add_child(device)
	if parts:
		jig.build(model,device,r)
	else:
		model.build(device,r,rear,tech or (Teardown.engaged(r) and not Lesson.explains(self)),selected)
	if Rules.Seam.eligible(r): pick_motion.visual.bind(model.models.cover)
	if wide and r.stage=="inside":
		for geo in model.pad.find_children("*","MeshInstance3D",true,false):
			geo.layers=3
	held.set_screw(FastenerMesh.for_socket(model.library["Fastener"],r,selected) if selected>=0 else null)
	device.visible=view!="arrange"
	orient()
	# Bind the cleanable material when equipping the swab so the first
	# stroke never has to wait for shader setup. Fit the camera on press.
	if wide and tech and not assist and not parts and tool=="swab" and r.stage=="inside" and not Fit.done(r):
		var task:=Fit.current(r)
		if task[1]=="swab":swab=Swab.new(self,task[0])

func draw_storage():
	if storage: storage.free()
	storage=Node3D.new()
	add_child(storage)
	racks.tools(storage,slots,tool,powered,drawer if view=="drawer" else -1,view=="arrange",wide)
	if reduced: racks.advance(1.)
	device.visible=view!="arrange"
	$Worktop.visible=view!="arrange"

func orient():
	Viewpoint.orient(self)

func _settling(_progress:=0.):
	if not parts or drag or dock_open or not pointer.visible or view not in ["device","scope","table"]:return
	if not is_processing_unhandled_input():return
	# A stationary cursor still crosses a moving part. Inspector, scope and
	# tool must all see the projection displayed at the end of the tween tick.
	var current:=pick_at(cursor)
	if current!=hover:
		hover=current
		pointer.queue_redraw()

func pose():
	Viewpoint.optics(self)
	_settling()

func switch(next:String,audible:=true):
	if seam_active(): pick_motion.interrupt(self)
	force_target=""
	var was=view
	if next!=view and view!="scope" and next!="scope": offset=Vector3.ZERO
	if next in ["scope","arrange","drawer"]: dock_open=false
	lesson.clear()
	view=next
	if audible:
		if view=="drawer": sound.emit("drawer2" if drawer else "slide")
		elif was=="drawer": sound.emit("close2" if drawer else "shut")
		elif view=="scope": sound.emit("scope_in")
		elif was=="scope": sound.emit("scope_out")
		elif view=="device": sound.emit("rear_view")
		else: sound.emit(view)
	if wide or parts or device.has_node("PartsMat"): draw_controller()
	arranged=""
	organizer.clear()
	draw_storage()
	pose()

func reset_pose():
	if seam_active(): pick_motion.interrupt(self)
	force_target=""
	lesson.clear()
	tilt=0
	spin=0
	offset=Vector3.ZERO
	zoom=1.
	table_look=Vector2.ZERO

func equip(next:String,audible:=true):
	if seam_active(): pick_motion.interrupt(self)
	_clear_swab()
	meter_face.last=false
	if next==tool: next="hand"
	force_target=""
	if next in Catalog.ITEMS and stock.get(next,0)==0:
		feedback.emit("Out of stock. Order from the yellow phone.",false)
		return
	if next!="hand": dock_open=false
	tool=next
	lesson.clear()
	selected=-1
	held.set_tool("swab" if tool=="cleaner" else tool,powered)
	if audible: sound.emit("powered" if powered and tool=="driver" else "swab" if tool=="cleaner" else tool)
	draw_storage()
	# Tool selection does not change a single component on the parts mat.
	if parts and device.has_node("PartsMat"):held.set_screw(null)
	else:draw_controller()
	_settling()
	pointer.queue_redraw()
	feedback.emit(tool_name(),true)

func tool_name()->String:
	if tool=="cleaner": return "Contact pen"
	if tool in Catalog.ITEMS: return Catalog.TITLE[tool]+"  ×"+str(stock.get(tool,0))
	if tool=="meter": return "Probes   "+(reading if reading_time>0 else "")
	if tool=="driver": return ("Electric " if powered else "Manual ")+Fasteners.bit(r)
	return Rules.NAMES[tool]

func shortcut(key:int):
	if testing:
		if key==KEY_ESCAPE:
			testing=""
			sound.emit("cancel")
		return
	if drag:
		if key==KEY_ESCAPE:
			sound.emit("cancel")
			cancel()
		return
	if view=="arrange":
		if organizer.confirm>=0:
			if key==KEY_ESCAPE: reset_action("no")
			elif key in [KEY_ENTER,KEY_KP_ENTER]: reset_action("yes")
			return
		if key==KEY_ESCAPE and arranged:
			cancel()
			sound.emit("cancel")
			return
		if key==KEY_R:
			reset_action("reset"+str(drawer))
			return
		if key==KEY_Q:
			drawer=1-drawer
			sound.emit("select_tool")
			pointer.queue_redraw()
			return
		if key not in [KEY_ESCAPE,KEY_A,KEY_D,KEY_T]: return
	if key==KEY_G or (key==KEY_ESCAPE and dock_open):
		toggle_dock()
		return
	if dock_open:
		if key in [KEY_ENTER,KEY_KP_ENTER]: dock_input.emit(next_check())
		elif key==KEY_R:
			reset_pose()
			pose()
		return
	if key in KEYS:
		equip(Rules.TOOLS[KEYS.find(key)])
		return
	match key:
		KEY_F2: lesson.toggle(self)
		KEY_V: toggle_parts()
		KEY_ENTER,KEY_KP_ENTER:
			if assist: assisted_action()
		KEY_E:
			if hover.begins_with("drawer"): act(hover,"",0.)
			elif view=="drawer": switch("table")
			elif view=="table" and hover=="scope": shortcut(KEY_C)
			elif view=="table": switch("drawer")
		KEY_4: equip("meter")
		KEY_B: caddy.emit()
		KEY_L: act("lamp","",0)
		KEY_H: lesson.toggle(self)
		KEY_ESCAPE:
			if view=="table": leave.emit()
			elif view=="scope": return_from_scope()
			elif view=="arrange": switch("drawer")
			else:
				reset_pose()
				switch("table")
		KEY_A:
			if view=="arrange": switch("drawer")
			else:
				if tool!="hand": equip("hand",false)
				reset_pose()
				switch("arrange")
		KEY_D,KEY_Q:
			if view=="drawer" or key==KEY_Q: drawer=1-drawer
			switch("drawer")
		KEY_X:
			reset_pose()
			switch("device")
		KEY_C:
			if view=="scope":
				return_from_scope()
			elif r.stage!="inside" or "board" in r.removed:
				feedback.emit("Expose the installed logic board first.",false)
			else:
				scope_zoom=1.0
				if parts or (Teardown.engaged(r) and not Lesson.explains(self)):
					# Uncoached magnification follows the player's inspection, never
					# the location of the next required intervention.
					var focus_id:=hover if hover else Lesson.goal(self)
					if parts:parts_lens=jig.lens_point(camera,cursor,focus_id)
					else:
						parts_lens=model.pad.global_position
						for entry in model.targets:
							if entry[1]!=focus_id: continue
							parts_lens=entry[0].to_global(entry[2].get_center())
							break
				scope_origin=Vector3.ZERO
				previous=view
				previous_rear=rear
				rear=true
				switch("scope")
		KEY_T:
			reset_pose()
			switch("table")
		KEY_R:
			sound.emit("reset")
			if view=="scope":
				scope_origin=Vector3.ZERO
				scope_zoom=1.0
			else:
				reset_pose()
			pose()
		KEY_SPACE:
			equip("hand")
		KEY_U: act("undo","",0)

func return_from_scope(audible:=true):
	rear=previous_rear
	switch(previous,audible)

func has_parts_tab()->bool:
	return Teardown.engaged(r) and not dock_open and view in ["device","table"] and "parts" not in Lesson.zone_overlap(self)

func toggle_parts():
	if not Teardown.engaged(r):
		feedback.emit("Open the case before entering Parts.",false)
		return
	if parts and (r.teardown.out or r.teardown.studs or r.teardown.damage):
		feedback.emit(Teardown.blocker(r),false)
		return
	if not parts and wide and not Fit.done(r) and (r.step>0 or r.partial) and Teardown.closed(r):
		feedback.emit("Finish the current repair before opening the parts tray.",false)
		return
	parts=not parts
	if tool=="cleaner": equip("hand",false)
	force_target=""
	sound.emit("slide" if parts else "shut")
	hover=""
	reset_pose()
	switch("device",false)
	feedback.emit("Point and press "+Lesson.key(self,KEY_I)+" to inspect. Lift parts into the tray by hand." if parts else "Assembly view.",true)

func at(point:Vector2)->String:
	if not get_viewport().get_visible_rect().has_point(point): return ""
	if view=="scope" and point.distance_to(Vector2(640,345))>(309. if optics>=1 else 285.): return ""
	var pos=camera.project_ray_origin(point)
	var dir=camera.project_ray_normal(point)
	var found=racks.ray(pos,dir)
	if view in ["drawer","arrange"]: return found[0]
	for builder in [table,model]:
		var next=builder.ray(pos,dir,drag and drag.precision and drag.id in ["plug","fan_in","td_wire"])
		if next[1]<found[1]: found=next
	return found[0]

# Logical viewport coordinates. Interrupted work belongs to the ticket, while
# contact with the blade is scoped to this bench visit and this camera gesture.
func seam_ready()->bool:
	return not r.is_empty() and Rules.Seam.eligible(r) and tool=="pick" and rear and not parts and view in ["device","table"] and not dock_open and not testing and pointer.visible and is_processing_unhandled_input()

func seam_active()->bool:
	return drag.has("seam")

func seam_over(p:Vector2)->bool:
	return seam_ready() and pick_motion.hit(self,p)

func seam_progress()->float:
	if r.get("stage") in ["inside","tighten","test"]: return 1.
	return float(Rules.Seam.span(r))/Rules.Seam.LENGTH

func seam_path(reverse:bool=false,steps:int=144)->PackedVector2Array:
	return pick_motion.path(self,reverse,steps) if seam_ready() else PackedVector2Array()

func target_at(id:String)->Vector2:
	if id=="rear" and seam_ready(): return pick_motion.target(self)
	if not id: return Vector2.INF
	var builders:Array=[racks] if view in ["drawer","arrange"] else [model,table,racks]
	for builder in builders:
		for entry in builder.targets:
			if entry[1]!=id: continue
			var box:AABB=entry[2]
			# A center point may be under another part, or inside the upper HUD.
			for direction in [Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
				var world:Vector3=entry[0].to_global(box.get_center()+direction*box.size*.36)
				var point:=camera.unproject_position(world)
				if at(point)==id: return point
	return Vector2.INF

func pick_at(point:Vector2)->String:
	if seam_over(point): return "rear"
	if Jig.TAB.has_point(point) and has_parts_tab(): return "parts"
	var exact:=at(point)
	if view in ["drawer","arrange"] or (not assist and "UP35" not in upgrades): return exact
	if not get_viewport().get_visible_rect().has_point(point): return exact
	if exact not in ["","front","rear","frame","inside","board"]: return exact
	if view=="scope" and point.distance_to(Vector2(640,345))>(309. if optics>=1 else 285.): return exact
	var id:=Lesson.goal(self)
	if drag and drag.precision and drag.id in ["plug","fan_in","td_wire"]: id=Lesson.drag_end(self,drag.id)
	if id in ["","rear","cover","board"]: return exact
	# A nearby, visible small target may take priority over the surface on
	# which it's mounted. Never redirect one distinct component to another.
	var radius:=26. if assist else 18.
	return id if point.distance_to(target_at(id))<=radius else exact

func assisted_action():
	if seam_ready():
		pick_motion.step(self)
		return
	var id:=Lesson.goal(self)
	if not id:
		if Teardown.engaged(r) and not Lesson.explains(self):
			feedback.emit("Press %s to turn on the target guide, then use Enter."%Lesson.key(self,KEY_H),false)
		return
	if id=="parts": toggle_parts(); return
	if view=="drawer": id=Lesson.needed(self)
	elif r.stage in ["diagnose","isolate","test"]:
		toggle_dock()
		return
	var pos:=target_at(id)
	if not pos.is_finite():
		feedback.emit("Show the target before using Enter. "+guide(),false)
		return
	cursor=pos
	hover=id
	act(id,"",180. if Fasteners.is_thread(id) else 0.)
	pointer.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		force_target=""
		testing=""
		if drag or swab or arranged or organizer.armed or organizer.confirm>=0: cancel(true)

func _exit_tree():
	mouse_hold.finish()

func _restore_preview(previous:int):
	# A new camera, part or bench must never receive a stale deferred reset.
	if not is_inside_tree() or is_queued_for_deletion() or drag:return
	if not is_instance_valid(device) or device.get_instance_id()!=previous:return
	draw_controller()
	_settling()
	pointer.queue_redraw()

func cancel(defer_visual:=false):
	# Always clear command ownership synchronously. During focus propagation
	# Godot locks child removal. Only displaced plug/cable meshes need a rebuild.
	var source:String=drag.get("id","")
	var displaced:bool=source in ["plug","td_wire"] or (wide and Fit.drag_target(r.kind,source)!="")
	var moved:bool=displaced and drag.get("moved",false) and drag.get("precision",false)
	if drag.has("wipe"):jig.dry()
	_clear_swab()
	if parts:jig.hold(false)
	if seam_active(): pick_motion.interrupt(self)
	force_target=""
	mouse_hold.finish()
	held.stop_turn()
	drag={}
	lesson.clear()
	arranged=""
	organizer.clear()
	hover=""
	if moved:
		if defer_visual:_restore_preview.call_deferred(device.get_instance_id())
		else:draw_controller()
	_settling()
	pointer.queue_redraw()

func _clear_swab():
	if not swab:return
	swab.clear()
	swab=null
	if drag.has("swab"):drag={}
	pointer.queue_redraw()

func _swabbing()->bool:
	return swab!=null and (drag.has("swab") or swab.covered>0)

func _release_swab(id:String):
	if not swab:return
	swab.sample(self)
	if not swab.touching or not tech or assist or tool!="swab" or r.step!=swab.step:
		_clear_swab()
		feedback.emit("Keep the tip on the part until you lift the swab.",false)
	elif swab.amount()>=1.:
		act(id,id,0.)
		_clear_swab()
	elif not swab.covered:
		_clear_swab()
		feedback.emit("Wipe back and forth over the residue.",false)
	# A short, on-part pass can be followed by another. The ticket and
	# supply bin stay untouched while the dirt mask shows work in progress.

func _turn_press(id:String)->bool:
	if tool!="driver" or not Fasteners.is_thread(id): return false
	if id.begins_with("screw"):
		if r.stage not in ["loosen","tighten"]: return false
		var reason:=Fasteners.reject(r,int(id.right(1)),selected,tech)
		if reason:
			lesson.mark(cursor,id,false)
			feedback.emit(reason,false)
			return true
	elif Teardown.is_stud(id):
		if id not in Teardown.visible_ids(r): return false
	elif not wide or r.stage!="inside" or Fit.done(r) or Fit.current(r)[0]!=id: return false
	if powered or assist:
		drag={"id":id,"start":cursor,"precision":true,"automatic":true}
		return true
	var dial:=DriverDial.new()
	dial.begin(self,id,cursor)
	drag={"id":id,"start":cursor,"precision":true,"dial":dial}
	mouse_hold.begin(self,cursor,MOUSE_BUTTON_MASK_LEFT)
	return true

func _turn_event(e):
	var dial:DriverDial=drag.get("dial")
	if e is InputEventMouseMotion and dial:
		dial.sample(mouse_hold.track(e))
		held.dial_turn(dial.starting_spin,dial.sign_dir*dial.sweep)
		# Feed each half turn through the same command path. The second
		# detent can commit during one continuous hold, never on a stale up.
		while dial.ready():
			dial.committed+=1
			act(dial.id,dial.id,180.)
		pointer.queue_redraw()
	elif e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var id:String=drag.id
		drag={}
		mouse_hold.finish()
		if dial: held.stop_turn()
		if not dial:
			if cursor.distance_to(e.position)<24.: act(id,id,360. if powered else 180.)
		elif not dial.committed:
			var direction:="counterclockwise" if dial.sign_dir<0. else "clockwise"
			feedback.emit("Hold and circle "+direction+".",false)
		hover=pick_at(cursor)
		pointer.queue_redraw()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var viewport=get_viewport()
		viewport.set_input_as_handled()
		shortcut(Bindings.logical(bindings,e.physical_keycode if e.physical_keycode else e.keycode))
		return
	if seam_active():
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			pick_motion.interrupt(self)
		else:
			pick_motion.input(self,e)
			return
	if drag.has("dial") or drag.has("automatic"):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			cancel()
		else:
			_turn_event(e)
			return
	if drag and drag.get("right",false):
		if e is InputEventMouseMotion:
			var delta:=mouse_hold.track(e)
			Viewpoint.pan(self,delta,drag.scope if view=="scope" else drag.offset)
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and not e.pressed:
			mouse_hold.finish()
			drag={}
			hover=pick_at(cursor)
			pointer.queue_redraw()
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		cursor=e.position
		hover=pick_at(cursor)
		pointer.queue_redraw()
	if e is InputEventMouseMotion and drag:
		if drag.has("swab"):
			if e.button_mask&MOUSE_BUTTON_MASK_LEFT:swab.sample(self)
			else:cancel()
			return
		var motion:Vector2=cursor-drag.start
		if motion.length()<5 and not drag.moved: return
		drag.moved=true
		if view=="arrange": return
		if drag.precision:
			var origin:=camera.project_ray_origin(cursor)
			var dir:=camera.project_ray_normal(cursor)
			if drag.has("wipe"):
				jig.wipe(drag.wipe,camera,cursor)
			elif parts and drag.id=="td_wire":
				jig.drag(origin,dir)
			elif wide and Fit.drag_target(r.kind,drag.id):
				model.drag(origin,dir)
			elif drag.id=="plug" and model.models.has("plug"):
				var up=model.pad.global_basis.y
				var plane=Plane(up,model.pad.to_global(Model.PLUG))
				var intersection=plane.intersects_ray(origin,dir)
				if intersection: model.move_plug(model.pad.to_local(intersection))
			return
		if view=="scope":
			Viewpoint.pan(self,-motion,drag.scope)
		elif drag.pan:
			Viewpoint.pan(self,motion,drag.offset)
		else:
			Viewpoint.rotate(self,motion)
	elif e is InputEventMouseButton:
		if view=="arrange" and not drag:
			var button:=organizer.at(cursor)
			if organizer.confirm>=0 or button or organizer.armed:
				if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
					reset_action("no")
				elif e.button_index==MOUSE_BUTTON_LEFT:
					if e.pressed: organizer.armed=button
					else:
						if button and button==organizer.armed: reset_action(button)
						organizer.armed=""
				return
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
			force_target=""
			if drag or _swabbing() or (view=="arrange" and arranged!=""):
				sound.emit("cancel")
				cancel()
			drag={"right":true,"start":cursor,"id":"","precision":false,"scope":scope_origin,"offset":offset}
			mouse_hold.begin(self,cursor,MOUSE_BUTTON_MASK_RIGHT)
			return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and not drag:
			_clear_swab()
			Viewpoint.magnify(self,e.button_index==MOUSE_BUTTON_WHEEL_UP)
			hover=pick_at(cursor)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		if dock_open:
			if e.pressed and not testing: toggle_dock()
			return
		if e.pressed and not drag:
			if not get_viewport().get_visible_rect().has_point(cursor): return
			if seam_ready() and not e.shift_pressed and pick_motion.press(self): return
			if _turn_press(hover): return
			var precision=tech and not assist and hover=="plug" and tool=="tweezers" and not r.connected
			if Teardown.engaged(r):
				if hover=="td_wire" and tool=="tweezers" and Teardown.is_out(r,hover): precision=true
				if hover=="td_edge" and tool=="cleaner": precision=true
			if wide and tech and not assist and r.stage=="inside" and not Fit.done(r):
				var task:=Fit.current(r)
				if hover==task[0] and tool==task[1] and (Fit.drag_target(r.kind,hover) or tool=="swab"): precision=true
			if precision and tool=="swab" and not parts:
				if not swab:swab=Swab.new(self,hover)
				lesson.clear()
				drag={"id":hover,"start":cursor,"precision":true,"swab":true}
				swab.begin(self)
				return
			_clear_swab()
			var on_device:=false
			if view=="table":
				for entry in model.targets:
					if entry[1]==hover and (entry[0]==model.pad or model.pad.is_ancestor_of(entry[0])):
						on_device=true
						break
			drag={"id":hover,"start":cursor,"precision":precision,"device":on_device,"pan":e.shift_pressed,"moved":false,"look":table_look,"offset":offset,"spin":spin,"tilt":tilt,"scope":scope_origin}
			if parts and hover!="" and view in ["device","scope","table"]:
				# Pin a moving mesh to the actual position picked until release.
				# Rebuilds on cancellation or part changes discard this gesture.
				jig.hold(true)
				if hover=="td_edge" and tool=="cleaner" and tech and not assist and not r.teardown.damage and not Teardown.fixed(r,"contacts"):
					drag.wipe=Jig.Wipe.new()
					jig.wipe(drag.wipe,camera,cursor)
		elif not e.pressed and drag:
			var d=drag
			drag={}
			if d.has("swab"):
				_release_swab(d.id)
				return
			if parts:jig.hold(false)
			var travel:=0.
			if d.has("wipe"):
				if not get_viewport().get_visible_rect().has_point(cursor):
					jig.dry()
					feedback.emit("Stroke canceled. Keep the pen over P1 until you let go.",false)
					return
				jig.wipe(d.wipe,camera,cursor)
				jig.dry()
				travel=d.wipe.pass_length()
				if travel<24.:
					lesson.mark(cursor,"td_edge",false)
					feedback.emit("Sweep sideways across the gold fingers. Keep the pen on P1.",false)
					return
			if view=="arrange":
				arrange(d.id,hover,d.moved)
				return
			if d.precision and (d.id in ["plug","td_wire"] or (wide and Fit.drag_target(r.kind,d.id))): draw_controller()
			if d.moved and not d.precision: return
			if not get_viewport().get_visible_rect().has_point(cursor): return
			if d.id!="" and (d.precision or d.id==hover): act(d.id,hover,d.start.y-cursor.y,travel)

func reset_action(button:String):
	arranged=""
	if button.begins_with("reset"):
		organizer.confirm=int(button.right(1))
		drawer=organizer.confirm
		sound.emit("select_tool")
	elif button=="yes" and organizer.confirm>=0:
		var proposal:=Layout.defaults_for(slots,organizer.confirm)
		if Layout.commit(slots,proposal):
			sound.emit("reset")
			draw_storage()
			changed.emit()
			feedback.emit(DRAWERS[drawer]+" reset. Every tool has a home.",true)
		else:
			feedback.emit("No clear home for every item. Layout preserved.",false)
		organizer.clear()
	else:
		organizer.clear()
		sound.emit("cancel")
	pointer.queue_redraw()

func arrange(source:String,destination:String,moved:bool):
	var places:=Layout.locations(slots)
	if places.has(source) and not moved and arranged=="":
		sound.emit("select_tool")
		arranged=source
		pointer.queue_redraw()
		return
	if arranged!="": source=arranged
	arranged=""
	if not places.has(source): return
	var slot:=Layout.destination_id(places,destination)
	var reason:=Layout.move(slots,source,slot)
	if reason:
		feedback.emit(reason,false)
		return
	sound.emit("move_tool")
	draw_storage()
	hover=at(cursor)
	pointer.queue_redraw()
	changed.emit()
	feedback.emit(Layout.item_name(source)+"   /   "+Layout.name_of(slot),true)

func open_parts_from(id:String)->bool:
	if not Teardown.engaged(r) or parts or id in ["cover","undo",""]: return false
	if not wide: return tool=="hand" and id=="board"
	if Teardown.is_stud(id): return tool=="hand"
	if not Fit.done(r) and Fit.current(r)[0]==id: return false
	if tool=="driver" and (id.begins_with("bolt") or id.begins_with("seat")): return true
	return tool=="hand" and (id=="inside" or (Fit.done(r) and Fit.anchor_name(r.kind,id)!=""))

func act(id:String,end:String,arc:float,travel:=0.):
	if testing: return
	match id:
		"lamp":
			lit=not lit
			table.set_lamp(lit)
			if wide: panel_light.visible=r.stage=="inside" and lit
			sound.emit("toggle" if lit else "lamp_off")
			feedback.emit("Task lamp on" if lit else "Task lamp off",true)
			return
		"meter":
			equip(id)
			return
		"supplies":
			caddy.emit()
			return
	if id.begins_with("drawer"):
		var row:=int(id.right(1))
		var close:=view=="drawer" and row==drawer
		drawer=row
		switch("table" if close else "drawer")
		return
	if id in Rules.DIVIDERS:
		if "UP39" in upgrades: caddy.emit()
		else:
			sound.emit("insert")
			feedback.emit(Rules.NAMES[id]+". Use "+Lesson.key(self,KEY_A)+" to customize.",true)
		return
	if id=="scope":
		shortcut(KEY_C)
		return
	if id in Rules.TOOLS:
		if id=="insert":
			sound.emit("insert")
			feedback.emit("Bit insert. Press "+Lesson.key(self,KEY_A)+" to rearrange.",true)
		else: equip(id)
		return
	if id.begins_with("bay"):
		if slots.get(tool,-1)==int(id.substr(3)): equip("hand")
		return
	if id.begins_with("slot"):
		if id not in ["slot0","slot1","slot2","slot3"] or not Fasteners.loose(r,int(id.right(1))): return
		if tool!="driver" or r.stage!="tighten":
			feedback.emit("Use the driver to select screws during reassembly.",false)
			return
		var i=int(id.right(1))
		selected=i if i!=selected else -1
		sound.emit("slot" if selected>=0 else "unslot")
		draw_controller()
		return
	if id=="parts" or open_parts_from(id):
		toggle_parts()
		return
	if parts and id.begins_with("under_"):
		force_target=""
		feedback.emit("Lift the "+Teardown.part_label(r,id.trim_prefix("under_"))+" first.",false)
		return
	if Teardown.engaged(r) and id=="td_clean" and Teardown.lifted(r):
		equip("cleaner")
		return
	if tool=="meter" and r.stage=="inside" and rear and id!="undo":
		meter(id)
		return
	if id=="td_link" and parts and Teardown.station_available(r):
		if tool in ["hand","tweezers"]: rework.emit()
		else: feedback.emit("Select L1 with an empty hand or tweezers.",false)
		return
	if id in Rules.CHECKS or id in ["front","power","load","signal","isolate"]:
		feedback.emit("Use the test panel to check this device.",false)
		return
	if id=="undo" and wide and r.stage=="test" and r.applied:
		# Reopening is deliberate. Cut feed and invalidate the previous test
		# atomically before exposing any internals.
		Fit.apply(r,"isolate","hand",false,powered,"",0.,-1,stock)
		tester_connected=false
	# Assist removes the need for long pointer gestures. In Tech the player
	# still selects and matches each screw and handles all the same parts.
	var manual:bool=tech and (not assist or r.stage=="tighten")
	var swap:=id in ["rear","cover"] and not reduced
	var panel:=PickMotion.Visual.panel(self) if swap else null
	var lift_from:=panel.global_transform if panel else Transform3D.IDENTITY
	var result:=_operate(id,manual,end,arc,travel)
	var action_view:=view
	var contact:=target_at(id)
	if not contact.is_finite() and id not in ["isolate","load","signal","undo"]: contact=cursor
	if result[0]:
		if id=="undo":
			tester_connected=false
			Diagnosis.invalidate(r)
		selected=-1
		effect(id)
		if wear.is_valid():
			if tool=="driver" and Fasteners.is_thread(id):
				wear.call("bit1" if wide else "bit00")
			elif tool=="tweezers" and id!="undo":
				wear.call("tweezers")
		if tool in Catalog.ITEMS or tool=="cleaner":
			tool="hand"
			held.set_tool(tool,powered)
			draw_storage()
		if id in ["cover","rear","undo"]: parts=false
		if id in ["cover","rear","undo"] or (id=="td_main" and tool=="hand" and not r.teardown.damage):
			reset_pose()
			switch("device",false)
			if not wide and not parts: draw_controller()
		elif parts and Teardown.is_stud(id) and jig.refresh_stud(id):
			held.set_screw(null)
		else:
			draw_controller()
		if wide and view in ["scope","device"] and not parts:
			if view=="scope":
				scope_origin=Vector3.ZERO
				if Fit.done(r) or Fit.current(r)[0] in ["refit","lift"]: return_from_scope(false)
			pose()
		if not reduced:
			if swap: PickMotion.Visual.carry(self,id,lift_from)
			elif parts: jig.respond(id,powered,_settling)
			else: model.respond(id,powered)
		_settling()
		changed.emit()
	if id!="rear" and view==action_view and contact.is_finite() and not drag.has("dial"):
		lesson.mark(contact,id,result[0])
		pointer.queue_redraw()
	if not drag.has("dial") or not result[0] or drag.dial.finished(): feedback.emit(result[1],result[0])

func effect(id:String):
	if id=="rear": held.withdraw()
	elif not drag.has("dial"): held.strike(r.stage=="loosen" or id.begins_with("bolt"))
	var cue:=id
	if Teardown.handles(id):
		sound.emit(_work_cue(id))
		return
	if id.begins_with("screw") or id.begins_with("bolt") or id.begins_with("seat"):
		var index:=int(id.right(1))
		var action:="bolt" if id.begins_with("bolt") else "mount"
		if id.begins_with("screw"):
			if r.stage=="loosen": action="park" if r.turns[index]==0 else "loosen"
			else: action="seat" if r.turns[index]==2 else "tighten"
		cue=("spin_" if powered else "turn_")+action+str(index)
	else:
		match id:
			"plug","socket": cue="connect" if r.connected else "remove"
			"power": cue="power" if r.tested else "fault"
			"lead": cue="align" if r.routed else "unroute"
			"isolate": cue="energize" if r.applied else "isolate"
			"load","signal": cue=id+"_"+r.kind
			"rear": cue="release"
			"cover": cue="close_case"
			"tape": cue="anchor"
			"battery","motor_l","motor_r","board": cue=id+("_out" if id in r.removed else "_in")
	if wide and Fit.Devices.SFX.get(r.kind,{}).has(id): cue="device_"+r.kind+"_"+id
	sound.emit(cue)

func meter(id:String):
	var val:="0.00"
	var what:=""
	var unit:="V"
	var sample:=Teardown.probe(r,id) if parts else []
	meter_face.last=false
	if sample:
		measured.emit(id,sample[0])
		val=sample[0]
		unit=sample[1]
		what=sample[2]
	elif not wide and id in ["battery","plug","socket","board","lead","motor_l","motor_r"]:
		var pack:=id in ["plug","battery","lead"]
		if pack or r.connected: val="3.72"
		what="Cell voltage" if pack else "Board supply"
	elif wide and id in ["inside","fan_in","fan_out","jack","lift","die","old","damaged","strip","top","bottom","lint","tape","path","lock0","lock1"]:
		what="Service feed isolated"
	else:
		feedback.emit("Use the probes on an exposed test point.",false)
		return
	table.set_meter(val,unit)
	reading=val if val=="OL" else val+" "+unit
	reading_time=8.
	if wear.is_valid():
		wear.call("probes")
		changed.emit()
	sound.emit("probe_live" if val not in ["OL","0.00"] else "probe_off")
	if not sample or not meter_face.last: feedback.emit(what+"   /   "+reading,true)
	pointer.queue_redraw()

func hud()->Dictionary:
	var title:String={"table":"Whole bench","device":"Device","scope":"Microscope","drawer":DRAWERS[drawer],"arrange":"Organize"}[view]
	var label:String=Rules.NAMES.get(hover,{"supplies":"Supply caddy","lamp":"Task lamp","meter":"Multimeter"}.get(hover,""))
	if wide and Fit.anchor_name(r.kind,hover): label=Fit.anchor_name(r.kind,hover)
	if Teardown.engaged(r) and Teardown.handles(hover): label=Teardown.title(r,hover)
	if hover=="parts": label="Return to the bench" if parts else "Inspect the assembly"
	elif open_parts_from(hover): label="Inspect the assembly"
	elif hover.begins_with("under_"):label="Lift the "+Teardown.part_label(r,hover.trim_prefix("under_"))+" first."
	if parts and view=="device": title="Parts"
	if hover.begins_with("screw") or hover.begins_with("slot"):
		var index:=int(hover.right(1))
		label=Fasteners.code(r,index)+"   /   "+Fasteners.describe(r,index)
	elif hover.begins_with("bay"): label="Empty slot" if int(hover.substr(3)) not in slots.values() else "Reserved"
	elif selected!=-1: label="Holding "+Fasteners.code(r,selected)+"   /   "+Fasteners.describe(r,selected)
	if parts and label and view in ["device","scope"] and (hover in model.models or hover in ["td_edge","td_socket"]):
		label+="    /    "+Lesson.key(self,KEY_I)+"  Inspect"
	if dock_open or drag: label=""
	var stage:Array=Lesson.STEPS[r.stage]
	var info:=Lesson.instruction(self)
	if _swabbing():info.task=swab.hint()
	if view in ["drawer","arrange","scope"]: title=title.capitalize()
	info.merge({"tool":tool_name(),"view":title,"hover":label,"manual":not powered and not assist,
		"tool_key":"Kit" if tool=="cleaner" else Lesson.key(self,Lesson.TOOL_KEYS.get(tool,KEY_B)),"done":complete(),
		"controls":"Right-drag to pan    /    Wheel to zoom","hint":info.task,"clear_zones":Lesson.zone_overlap(self),
		"step":stage[0],"total":5,"stage":"Verified" if complete() else title if view in ["drawer","arrange"] else stage[1]})
	return info

func guide()->String:
	return swab.hint() if _swabbing() else Lesson.instruction(self).task

# A connection belongs to this bench visit. Ownership belongs to the run.
# The saved repair tracks completed observations, never pending scans.
func kind()->String:
	return r.get("kind","pad")

func tester_key()->String:
	return Catalog.TESTER[kind()]

func tester_name()->String:
	return Catalog.TESTER_NAME[tester_key()]

func has_tester()->bool:
	return equipment.get(tester_key(),false)==true

func complete()->bool:
	return r.tested and r.checks.size()==(Fit.CHECKS.size() if wide else Rules.CHECKS.size())

func toggle_dock():
	force_target=""
	if drag or view=="arrange" or not is_processing_unhandled_input(): return
	if testing:
		testing=""
		sound.emit("cancel")
		return
	if view in ["drawer","scope"]:
		reset_pose()
		switch("device",false)
	dock_open=not dock_open
	if dock_open and tester_connected and tool!="hand": equip("hand",false)
	sound.emit("dock_out" if dock_open else "dock_in")
	hover=""
	pointer.queue_redraw()

func next_check()->String:
	if r.stage not in ["diagnose","isolate","test"]: return ""
	if not has_tester(): return "missing"
	if complete(): return "done"
	if not tester_connected: return "connect"
	if r.stage=="isolate" or (wide and r.stage=="test" and not r.applied): return "isolate"
	if Diagnosis.has(r): return "observe"
	if not r.tested: return "power"
	for id in Fit.CHECKS if wide else Rules.CHECKS:
		if id not in r.checks: return id
	return "done"

func can_check(id:String)->bool:
	if not dock_open or not has_tester() or testing or drag or not is_processing_unhandled_input(): return false
	if r.stage not in ["diagnose","isolate","test"]: return false
	if id=="connect": return not tester_connected and not complete()
	if not tester_connected or tool!="hand": return false
	if id=="isolate": return next_check()==id
	if Diagnosis.has(r):
		return next_check()=="observe" and (id in Diagnosis.PROBES or id=="observe" or (id=="hypothesis" and r.stage=="diagnose"))
	if id=="power": return next_check()==id
	if not r.tested or r.stage!="test": return false
	if wide and not r.applied: return false
	return (id in Fit.CHECKS if wide else id in Rules.CHECKS) and id not in r.checks

func connect_tester()->bool:
	if not can_check("connect"): return false
	if tool!="hand": equip("hand",false)
	tester_connected=true
	sound.emit("fixture")
	feedback.emit(tester_name()+" connected.",true)
	return true

func record_sample(id:String,bits:int)->bool:
	if Diagnosis.has(r) or wide or id not in ["left","right","buttons","dpad"] or not can_check(id): return false
	if not tech or assist or bits<1 or bits>15: return false
	var seen:int=r.get("samples",{}).get(id,0)
	var combined:=bits|seen
	if combined==seen: return false
	if combined==15: return verify(id,true)
	if not r.has("samples"): r.samples={}
	r.samples[id]=combined
	sound.emit("sample_"+id)
	changed.emit()
	return true

func observe(id:String,summary:="")->bool:
	if not Diagnosis.has(r) or id not in Diagnosis.PROBES or not can_check(id): return false
	var result:=Diagnosis.observe(r,id,summary)
	if result[0]:
		sound.emit("observe" if not r.tested else "power")
		draw_controller()
		pointer.queue_redraw()
		changed.emit()
	last_reading_note=result[1] if result[0] else ""
	var warning:bool=result.size()>2 and result[2]
	feedback.emit(result[1],result[0] and not warning)
	return result[0]

func hypothesis(index:int)->bool:
	if not Diagnosis.has(r) or not can_check("hypothesis"): return false
	var result:=Diagnosis.hypothesis(r,index)
	if result[0]:
		sound.emit("isolate" if r.stage=="loosen" else "sample")
		if r.stage=="loosen":
			tester_connected=false
			dock_open=false
			reset_pose()
			switch("device",false)
		draw_controller()
		pointer.queue_redraw()
	changed.emit()
	# The report draws its own rejection and plays the error once.
	if result[0] or not dock_open:feedback.emit(result[1],result[0])
	return result[0]

func verify(id:String,full_input:=false)->bool:
	if Diagnosis.has(r) and id!="isolate": return false
	if id=="connect" or not can_check(id): return false
	if tech and not assist and not wide and id in ["left","right","buttons","dpad"] and not full_input: return false
	var result:Array=Fit.apply(r,id,"hand",tech,powered,"",0.,-1,stock) if wide else Rules.apply(r,id,"hand",tech,powered,"",0.,-1)
	if not result[0]:
		feedback.emit(result[1],false)
		return false
	effect(id)
	if r.stage=="loosen":
		tester_connected=false
		dock_open=false
		reset_pose()
		switch("device",false)
	else:
		draw_controller()
	pointer.queue_redraw()
	changed.emit()
	feedback.emit(result[1],true)
	return true

func _operate(id:String,manual:bool,end:String,arc:float,travel:float)->Array:
	var force:=force_target==id
	force_target=""
	if parts and not wide and id in r.removed and Teardown.pending(r,"td_main",2):return [false,"Secure the board screws before refitting modules."]
	if Teardown.handles(id):
		if not Teardown.engaged(r): return [false,"Expose the board first."]
		var work:=Teardown.intervention(r,id,tool)
		if work:
			var blocked:=Diagnosis.permit(r,work)
			if blocked: return [false,blocked]
		var original:bool=work!="" and not Teardown.fixed(r,work)
		var result:=Teardown.action(r,id,tool,manual,powered,end,arc,stock,travel,force)
		if result[0] and assist and Teardown.is_stud(id) and absi(Teardown.state(r,id))==1:
			result[1]="Halfway. Click or press Enter again."
		if result.size()>2:
			if result[2]=="warning":
				force_target=id
				force_expiry=marker_time+5.
			elif result[2]=="damage": Diagnosis.mistake(r,"Bent clip • "+Teardown.part_label(r,id))
		elif result[0] and original and work not in ["harness"] and work not in Teardown.required(r):
			Diagnosis.mistake(r,"Unneeded work • "+work)
		return result
	if Teardown.engaged(r):
		if r.teardown.damage: return [false,"Straighten the bent clip with tweezers."]
		if id!="cover":
			var blocked:=Diagnosis.permit(r,"original")
			if blocked: return [false,blocked]
		if wide and not Teardown.alternate(r) and not Fit.done(r) and id==Fit.current(r)[0]:
			if not Teardown.closed(r): return [false,Teardown.blocker(r)]
	# The manual rear command can consume only a completed physical stroke.
	# Click distance, keyboard shortcuts and the old cover proxy are not proof.
	if id=="rear" and Rules.Seam.eligible(r) and tool=="pick":
		if not seam_ready() or not pick_motion.trace.consume(r):
			return [false,"Insert the pick at the edge and follow the seam."]
	if wide and manual and tool=="swab" and r.stage=="inside" and not Fit.done(r) and Fit.current(r)[1]=="swab":
		# Only the released, fitted mask can authorize a manual swab.
		# Arbitrary cursor distance or an old release is never proof.
		if drag or not swab or swab.target!=id or end!=id or not swab.touching or swab.amount()<1.:
			return [false,"Wipe back and forth over the residue."]
		travel=Fit.SWAB_PASS
		_clear_swab()
	var result:Array=Fit.apply(r,id,tool,manual,powered,end,arc,selected,stock,travel,supply_guard,bindings) if wide else Rules.apply(r,id,tool,manual,powered,end,arc,selected,bindings)
	if id=="rear" and result[0] and pick_motion.trace.single: r.seam_run=true
	if Teardown.engaged(r) and wide and not Lesson.explains(self) and id!="rear":
		if result[0]:
			if not r.partial: result[1]=Fit.anchor_name(r.kind,id)+" serviced."
		elif not Teardown.alternate(r) and not Fit.done(r) and result[1]==Fit.guide(r,manual,stock):
			result[1]="Check the tool, neighboring parts and any retainers."
	return result

func _work_cue(id:String)->String:
	if Teardown.is_stud(id):
		var action:="bolt" if Teardown.state(r,id) in [0,-1] else "mount"
		return ("spin_" if powered else "turn_")+action+str(int(id.right(1))%4)
	if id==r.teardown.damage: return "unroute"
	if id=="td_wire": return "remove" if Teardown.is_out(r,id) else "connect"
	if id=="td_gate": return "top" if r.teardown.unlock else "lock0"
	if id=="td_edge": return "old"
	if id in ["td_link","td_new_link"]: return "strip" if Teardown.is_out(r,"td_link") else "align"
	if id in ["td_card","td_new_card"]: return "remove" if Teardown.is_out(r,"td_card") else "refit"
	if id=="td_main": return "board_out" if Teardown.lifted(r) else "board_in"
	return "lift" if Teardown.is_out(r,id) else "refit"
