extends Node3D

signal changed
signal feedback(message:String,success:bool)
signal leave

const Rules=preload("res://bench/repair.gd")
const Model=preload("res://bench/controller.gd")
const Table=preload("res://bench/furniture.gd")
const KEYS=[KEY_1,KEY_2,KEY_3]
const DRAWERS=["Upper drawer","Lower drawer"]
const LAYER=1
var model=Model.new()
var table=Table.new()
var racks=Table.new()
var camera:=Camera3D.new()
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
static func valid_state(repair:Dictionary,layout:Dictionary)->bool: return Rules.valid(repair,layout)

func start(repair:Dictionary,layout:Dictionary,is_tech:bool,has_power:bool):
	r=repair
	slots=layout
	tech=is_tech
	powered=has_power
	rear=r.stage not in ["diagnose","test"]
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.cull_mask=LAYER
	camera.current=true
	camera.far=280
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("392818")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("fff5ec")
	camera.environment.ambient_light_energy=.39
	var key=DirectionalLight3D.new()
	key.light_color=Color("ffe1ab")
	key.light_energy=.39
	key.light_cull_mask=LAYER
	key.shadow_enabled=true
	key.directional_shadow_max_distance=155
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias=.22
	key.shadow_normal_bias=.67
	key.rotation_degrees=Vector3(-61,-32,0)
	add_child(key)
	var fill=DirectionalLight3D.new()
	fill.light_cull_mask=LAYER
	fill.light_color=Color("d4eafa")
	fill.light_energy=.14
	fill.rotation_degrees=Vector3(-37,137,0)
	add_child(fill)
	var base=Node3D.new()
	base.name="Worktop"
	add_child(base)
	table.build(base)
	build_overlay()
	draw_controller()
	draw_storage()
	pose()

func build_overlay():
	add_child(optical_mask)
	optical_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	optical_mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mask:=ShaderMaterial.new()
	mask.shader=Shader.new()
	mask.shader.code="""shader_type canvas_item;
	void fragment(){
		vec2 p=(SCREEN_UV-vec2(.5,.48))/SCREEN_PIXEL_SIZE;
		float d=length(p)*SCREEN_PIXEL_SIZE.y;
		COLOR=vec4(.016,.021,.018,smoothstep(.335,.402,d)*.965);
	}"""
	optical_mask.material=mask
	add_child(pointer)
	pointer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pointer.draw.connect(draw_cursor)

func draw_cursor():
	if view=="arrange" and (arranged!="" or drag):
		var color:=Color("69ecbc") if hover.begins_with("bay") else Color("ff9652")
		pointer.draw_rect(Rect2(cursor-Vector2(21,36),Vector2(42,72)),color,false,2,true)
	if tool=="hand" or view=="arrange" or cursor.y<72 or cursor.y>606: return
	var end=cursor+Vector2(32,54)
	if tool=="tweezers":
		for s in [-1,1]:
			var point=cursor+Vector2(4*s,0)
			pointer.draw_line(point,end+Vector2(6*s,0),Color("242729"),5,true)
			pointer.draw_line(point,point.lerp(end,.4),Color("e1e1db"),2,true)
	else:
		pointer.draw_line(cursor,end,Color("252626"),5,true)
		pointer.draw_line(cursor,cursor.lerp(end,.52),Color("d4ceaf"),2.5,true)
		pointer.draw_line(cursor.lerp(end,.39),end,Color("d0a25d" if tool=="driver" else "61dba5"),9,true)
		if tool=="driver": pointer.draw_line(cursor.lerp(end,.51),cursor.lerp(end,.93),Color("0c5446"),10,true)
	if drag and drag.id.begins_with("screw") and drag.precision:
		pointer.draw_circle(cursor,6.,Color("c2bbb1"))
		pointer.draw_line(cursor-Vector2(4,0),cursor+Vector2(4,0),Color.BLACK,2)
		pointer.draw_line(cursor-Vector2(0,4),cursor+Vector2(0,4),Color.BLACK,2)

func draw_controller():
	if device: device.free()
	device=Node3D.new()
	add_child(device)
	model.build(device,r,rear,tech,selected)
	device.visible=view!="arrange"
	orient()

func draw_storage():
	if storage: storage.free()
	storage=Node3D.new()
	add_child(storage)
	racks.tools(storage,slots,tool,powered,drawer if view=="drawer" else -1,view=="arrange")
	device.visible=view!="arrange"
	$Worktop.visible=view!="arrange"

func orient():
	model.pad.rotation=Vector3(tilt,spin,0) if view!="scope" else Vector3.ZERO
	if not rear: model.pad.rotate_object_local(Vector3.FORWARD,PI)
	model.pad.position=Vector3(0,2.96 if rear else 2.,.6)+(Vector3.ZERO if view=="scope" else offset)

func pose():
	var target=Vector3(0,0,.2)
	var pitch=45.
	var size=50.
	var yaw=0.
	match view:
		"table":
			pitch+=table_look.y
			yaw=table_look.x
		"device":
			target=Vector3(0,2.3,-1.41)
			size=24.6
			pitch=76.
		"drawer":
			target=Vector3(0,-4.25-drawer*5,20.91)
			size=30.7
			pitch=56.
		"arrange":
			target=Vector3(0,3,-2.52)
			size=40.5
			pitch=81.
		"scope":
			target=Vector3(3.36,4.12,.16)
			pitch=69.
			size=5.84
	orient()
	optical_mask.visible=view=="scope"
	camera.rotation_degrees=Vector3(-pitch,yaw,0)
	camera.position=target+camera.basis.z*100.
	camera.size=size/(zoom if view in ["table","device"] else 1.)
	hover=""
	pointer.queue_redraw()

func switch(next:String):
	view=next
	arranged=""
	draw_storage()
	pose()

func reset_pose():
	tilt=0
	spin=0
	offset=Vector3.ZERO
	zoom=1.
	table_look=Vector2.ZERO

func equip(next:String):
	if next==tool: next="hand"
	tool=next
	selected=-1
	draw_storage()
	draw_controller()
	pointer.queue_redraw()
	feedback.emit(tool_name(),true)

func tool_name()->String:
	return "Powered PH00" if powered and tool=="driver" else Rules.NAMES[tool]

func shortcut(key:int):
	if drag:
		if key==KEY_ESCAPE: cancel()
		return
	if view=="arrange" and key not in [KEY_ESCAPE,KEY_A,KEY_D,KEY_T]: return
	if key in KEYS:
		equip(Rules.TOOLS[KEYS.find(key)])
		return
	match key:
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
				if tool!="hand": equip("hand")
				reset_pose()
				switch("arrange")
		KEY_D,KEY_Q:
			if view=="drawer" or key==KEY_Q: drawer=1-drawer
			switch("drawer")
		KEY_Z,KEY_X,KEY_F:
			rear=not rear if key==KEY_F else key==KEY_X
			reset_pose()
			switch("device")
		KEY_C:
			if view=="scope":
				return_from_scope()
			elif r.stage!="inside" or "board" in r.removed:
				feedback.emit("Expose the installed logic board first.",false)
			else:
				previous=view
				previous_rear=rear
				rear=true
				switch("scope")
		KEY_T:
			reset_pose()
			switch("table")
		KEY_R:
			reset_pose()
			pose()
		KEY_SPACE:
			equip("hand")
		KEY_U:
			if rear: act("undo","",0)
			else: feedback.emit("Turn to the rear to reopen the controller.",false)

func return_from_scope():
	rear=previous_rear
	switch(previous)

func at(point:Vector2)->String:
	if point.y<78 or point.y>603 or point.x<0 or point.x>1280: return ""
	if view=="scope" and point.distance_to(Vector2(640,345))>267: return ""
	var pos=camera.project_ray_origin(point)
	var dir=camera.project_ray_normal(point)
	var found=racks.ray(pos,dir)
	if view in ["drawer","arrange"]: return found[0]
	for builder in [table,model]:
		var next=builder.ray(pos,dir,drag and drag.precision and drag.id=="plug")
		if next[1]<found[1]: found=next
	return found[0]

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and drag: cancel()

func cancel():
	drag={}
	arranged=""
	hover=""
	draw_controller()
	pointer.queue_redraw()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var viewport=get_viewport()
		viewport.set_input_as_handled()
		shortcut(e.keycode)
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		cursor=e.position
		hover=at(cursor)
		pointer.queue_redraw()
	if e is InputEventMouseMotion and drag:
		var motion:Vector2=cursor-drag.start
		if motion.length()<5 and not drag.moved: return
		drag.moved=true
		if view=="arrange": return
		if drag.precision:
			if drag.id=="plug" and model.models.has("plug"):

				var origin=camera.project_ray_origin(cursor)
				var dir=camera.project_ray_normal(cursor)
				var up=model.pad.global_basis.y
				var plane=Plane(up,model.pad.to_global(Model.PLUG))
				var intersection=plane.intersects_ray(origin,dir)
				if intersection: model.move_plug(model.pad.to_local(intersection))
			return
		if view=="scope" or view=="drawer": return
		if view=="table" and not drag.device:
			table_look=(drag.look+motion*Vector2(-.09,.1)).clamp(Vector2(-18,-16),Vector2(18,28))
			pose()
			return
		if drag.pan:
			offset=(drag.offset+Vector3(motion.x,0,motion.y)*camera.size/720.).clamp(Vector3(-4,0,-2.2),Vector3(4,0,2.2))
		else:
			spin=drag.spin+motion.x*.012
			tilt=clampf(drag.tilt+motion.y*.006,-.74,.74)
		orient()
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
			if drag: cancel()
			elif view=="arrange": arranged=""
			else: equip("hand")
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and not drag and view in ["device","table"]:
			zoom=clampf(zoom*(1.13 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .88),.8,2.56)
			pose()
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		if e.pressed and not drag:
			if cursor.y<78 or cursor.y>603: return
			var precision=tech and ((hover=="plug" and tool=="tweezers" and not r.connected) or (hover.begins_with("screw") and r.stage=="loosen" and tool=="driver"))
			drag={"id":hover,"start":cursor,"precision":precision,"device":hover!="" and not hover.begins_with("drawer"),"pan":e.shift_pressed,"moved":false,"look":table_look,"offset":offset,"spin":spin,"tilt":tilt}
		elif not e.pressed and drag:
			var d=drag
			drag={}
			if view=="arrange":
				arrange(d.id,hover,d.moved)
				return
			if d.precision and d.id=="plug": draw_controller()
			if d.moved and not d.precision: return
			if cursor.y<78 or cursor.y>603 or cursor.x<0 or cursor.x>1280: return
			if d.id!="" and (d.precision or d.id==hover): act(d.id,hover,d.start.y-cursor.y)

func arrange(source:String,destination:String,moved:bool):
	if source in Rules.TOOLS and not moved and arranged=="":
		arranged=source
		return
	if arranged!="": source=arranged
	arranged=""
	if source not in Rules.TOOLS: return
	if not destination.begins_with("bay"):
		feedback.emit("Choose an empty recess. Nothing moved.",false)
		return
	var slot=int(destination.substr(3))
	if slot<0 or slot>=12 or slot in slots.values(): return
	slots[source]=slot
	draw_storage()
	changed.emit()
	feedback.emit(Rules.NAMES[source]+" relocated.",true)

func act(id:String,end:String,rise:float):
	if id.begins_with("drawer"):
		drawer=int(id.right(1))
		switch("drawer" if view!="drawer" else "table")
		return
	if id=="scope":
		shortcut(KEY_C)
		return
	if id in Rules.TOOLS:
		if id=="insert": feedback.emit("Bit insert. Press A to rearrange.",true)
		else: equip(id)
		return
	if id.begins_with("bay"): return
	if id.begins_with("slot"):
		if tool!="driver" or r.stage!="tighten":
			feedback.emit("Use the driver to select screws during reassembly.",false)
			return
		var i=int(id.right(1))
		selected=i if i!=selected else -1
		draw_controller()
		return
	if id in Rules.CHECKS or id in ["front","power"]:
		if rear:
			feedback.emit("Use Z to see the front.",false)
			return
	elif not rear:
		feedback.emit("Use X to see the rear.",false)
		return
	var result=Rules.apply(r,id,tool,tech,powered,end,rise,selected)
	if result[0]:
		selected=-1
		if id=="cover":
			reset_pose()
			switch("device")
		draw_controller()
		model.respond(id,powered)
		changed.emit()
	feedback.emit(result[1],result[0])

func hud()->Dictionary:
	var title={"table":"Whole bench","device":"Rear" if rear else "Front","scope":"Microscope","drawer":DRAWERS[drawer],"arrange":"Organize"}[view]
	var legend="F   Flip     Z / X   Front / Rear     D   Drawers     1 / 2 / 3   Tools     Space   Hand     T   Table     R   Reset     Esc   Back"
	if view=="drawer": legend="Click a tool to swap     Q   Other drawer     A   Arrange     Space   Hand     T   Table     Z / X   Front / Rear"
	if view=="scope": legend="1   Driver     2   Nylon pick     3   Tweezers     Space   Hand     C   Leave scope     T   Table"
	if view=="arrange": legend="Drag to a vacant recess or click both slots     Right-click   Cancel     A   Done     T   Table"
	var label=Rules.NAMES.get(hover,"")
	if hover.begins_with("screw") or hover.begins_with("slot"): label="PH00   /   "+str(int(hover.right(1))+1)
	if hover.begins_with("bay"): label="Empty slot" if int(hover.substr(3)) not in slots.values() else "Reserved"
	if selected!=-1: label="Screw %d selected"%(selected+1)
	return {"hint":guide(),"controls":legend,"tool":tool_name(),"view":title,"hover":label}

func guide()->String:
	if view=="arrange": return "Both drawers below   /   Mat above   •   "+("Select a tool or insert." if not arranged else "Choose an empty destination.")
	if view=="drawer": return "Click a tool to equip it, then press X for the rear or Z for the front."
	if r.stage=="diagnose": return "Press Z for the front. With an empty hand, press the round power button."
	if r.stage in ["loosen","tighten"]:
		if not rear: return "Press X to inspect the rear housing."
		if r.stage=="loosen" and r.turns.count(0)==4: return "Switch to the nylon pick (2) and click the shell to release its clips."
		if tool!="driver": return "Open the drawer (D) and pick up the PH00 driver, or press 1."
		var how="once" if powered else "twice"
		if r.stage=="tighten":
			if tech:
				if selected>=0: return "Screw %d in hand. Click its original hole %s." % [selected+1,how]
				if 1 in r.turns: return "Finish tightening screw %d with one more click, then select the next screw." % (r.turns.find(1)+1)
				return "Select a numbered screw from the tray, then click the matching hole "+how+".   X   Reset view"
			return "Click each hole "+how+". You can also select a screw from the upper tray first."
		return ("Drag each screw upward " if tech else "Click each screw ")+how+". Four numbered tray slots preserve their positions."
	if r.stage=="inside":
		if not rear: return "Press X to inspect the exposed board."
		if r.removed: return "T   Whole bench. With an empty hand, refit "+("the board first." if "board" in r.removed else "each parked module from its tray.")
		if not r.connected:
			var action="Drag the plug into its socket" if tech else "Click the loose white plug"
			return ("C   Inspect with the scope. " if view!="scope" else "")+action+" with tweezers (3)."
		if not r.routed: return "Press 2 for the nylon pick. Click the cable guide beneath the plug to secure the wires."
		return "T   Whole bench. Press Space, then click the rear shell in the left tray."
	if rear: return "Z   Front face. Press Space for an empty hand, then switch on power.   U   Reopen"
	if not r.tested: return "Press the center power button with an empty hand to test the repair."
	for id in Rules.CHECKS:
		if id not in r.checks: return "Verify the "+Rules.NAMES[id].to_lower()+"   /   "+str(r.checks.size())+" of 5 checks complete."
	return "Checks complete. Esc back to garage, then shelve for pickup.   X then U   Reopen"
