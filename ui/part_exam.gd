extends RefCounted
## Read-only access to the exact parts on the mat. Electrical observations
## are the same spot values available with tool 4 and share the probe log.
const Model=preload("res://ui/part_model.gd")
const Gauge=preload("res://ui/contact_meter.gd")
const Notes=preload("res://bench/part_notes.gd")
const T=preload("res://bench/teardown.gd")
const Spot=preload("res://bench/spot.gd")
const Catalog=preload("res://shop/catalog.gd")
var g
var ui
var id:=""
var ids:Array=[]
var low:=false
var stage
var dial
var lamp:Button
var history:Label
var ranges:Dictionary={}
var probes
var previous:Button
var next:Button
var return_button:Button
var fit_button:Button

func attach(game):
	g=game
	ui=g.ui

func allowed()->bool:
	var b=g.bench
	return is_instance_valid(b) and b.parts and b.view in ["device","scope","table"] and not (b.dock_open or b.drag or b.testing) and T.engaged(b.r)

func enter():
	if not allowed():
		if is_instance_valid(g.bench) and not g.bench.drag:
			ui.toast("Open the housing and use "+g.key(KEY_V)+" for Parts first.",false)
		return
	var b=g.bench
	ids=Notes.controls(b.r)
	var target:String=b.hover
	if T.is_stud(target):target=T.owner(target)
	if target.begins_with("under_"):target=target.trim_prefix("under_")
	if target=="td_socket":target="td_wire"
	b.jig.settle_for_inspection()
	g.overlay("examine","scope_in")
	select(target if target in ids else "td_main")

func source(part:String)->Node3D:
	return g.bench.jig.inspection(part)

func describe(r:Dictionary)->String:
	var state:="On the mat" if T.is_out(r,id) or id in r.get("removed",[]) else "In the assembly"
	if id=="td_main" and T.lifted(r):return "Service side    /    P1   •   L1   •   C1"
	if r.teardown.damage==id:return "Bent clip    /    Check the retainer on the mat"
	if id=="td_gate":return "Keeper open" if r.teardown.unlock else "Keeper closed"
	if id=="td_edge":return "Contact surface    /    P1"
	if id.begins_with("td_new"):return "Spare from the parts tray"
	if id=="td_link" and T.soldered(r):return "Soldered part    /    Link station"
	var studs:=T.studs(r,id)
	if not studs:return state
	var tight:=0
	for s in studs:
		if T.state(r,s)==2:tight+=1
	return state+"    /    %d of %d fasteners secure"%[tight,studs.size()]

func select(part:String):
	if g.mode!="examine" or not allowed() or not (part in ids):return
	var r:Dictionary=g.bench.r
	var node:=source(part)
	if not is_instance_valid(node):
		close()
		ui.toast("Check the exposed side of the board.",false)
		return
	id=part
	var index:=ids.find(id)
	var title:=Notes.title(r,id)
	var sample:=T.probe(r,id)
	var is_seat:bool=id in T.modules(r) or id in ["motor_l","motor_r"]
	var job:="Check the seat" if is_seat else "Inspect the part" if sample else "Inspect the assembly"
	ui.page("Parts    /    "+("Reverse" if T.lifted(r) else "Components"),job,-1,540)
	g.back=close
	ui.body.add_theme_constant_override("separation",6)
	var shade=ui.plate(ui.modal,0,0,1280,720,Color("071c1bd1"),0)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.move_child(shade,1)
	var nav=ui.row()
	previous=ui.small_button(nav,"Previous part",step.bind(-1))
	next=ui.small_button(nav,"Next part",step.bind(1))
	ui.line(Notes.description(r,id),17,ui.INK)
	ui.rule()
	stage=Model.new()
	stage.setup(g)
	stage.read_model(id,node,title,describe(r),index,ids.size())
	stage.label_name.text=Catalog.MODEL[T.name_of(r)].to_upper()+"    ·    INSPECTION"
	stage.legend.text="Drag to turn    ·    Right-drag to pan    ·    Scroll to zoom    ·    Double-click to fit"
	var view=ui.row()
	ui.small_button(view,"Flip over",flip)
	lamp=ui.small_button(view,"",relight)
	fit_button=ui.small_button(view,"Fit in view",reset)
	light(low)
	dial=null
	probes=null
	ranges={}
	if sample:
		var volts:bool=Spot.unit(id)=="V"
		ui.pair("Junction fixture" if volts else "Seat fixture" if is_seat else "Isolated fixture","Reference    "+Spot.normal(id))
		var modes=ui.row()
		ranges["Ω"]=ui.small_button(modes,"Ω    Resistance",range_set.bind("Ω"))
		ranges["Vf"]=ui.small_button(modes,"Vf    Diode",range_set.bind("Vf"))
		dial=Gauge.new()
		ui.body.add_child(dial)
		dial.setup(g)
		dial.measured.connect(measure)
		dial.advice="Choose a range to see A and B on the part."
		probes=Contacts.new()
		probes.attach(stage,dial,ui,id)
		var pair:Array=r.casefile.get("spots",{}).get(id,[])
		var caption:="Your first and latest readings will appear in the ticket’s Probe log."
		if pair:caption="Probe log    ·    "+Spot.value(id,pair[0])+"   →   "+Spot.value(id,pair[1])
		history=ui.line(caption,15,ui.SUB)
	else:
		var box=ui.card(ui.body,ui.PALE,15)
		ui.text_block(box,"LOW LIGHT",14,ui.GREEN,ui.tracked)
		ui.text_block(box,"Move the light across the board. Watch for shadows under raised contacts and uneven gaps at the edges.",17,ui.CREAM,ui.normal)
		var point:="td_edge" if T.lifted(r) else "td_wire"
		ui.line("Choose a connector or module for a two-point measurement.",16)
		ui.slim("Check "+Notes.title(r,point),select.bind(point))
	return_button=ui.action("Return to Parts",close,false)

func light(value:bool):
	low=value
	stage.set_light(value)
	stage.camera.environment.ambient_light_energy=.22 if value else .44
	stage.beam.light_energy=.83 if value else .32
	lamp.text="Even light" if low else "Low light"
	lamp.tooltip_text="Move the pointer over the model to sweep the light." if low else "Examine edges and surface detail."

func relight():
	g.cues.play("toggle")
	light(not low)

func reset():
	g.cues.play("notes")
	stage._reset()

func flip():
	g.cues.play("rear_view")
	stage.flip()

func step(by:int):
	if g.mode!="examine" or not ids:return
	g.cues.play("notes")
	select(ids[posmod(ids.find(id)+by,ids.size())])
	if g.mode=="examine":
		var return_focus:=previous if by<0 else next
		return_focus.grab_focus()

func range_set(which:String):
	if g.mode!="examine" or not allowed() or which not in ranges or not is_instance_valid(dial):return
	g.cues.play("toggle")
	dial.set_mode(which)
	for key in ranges:
		var b:Button=ranges[key]
		ui.decorate(b,key==which,16)
		b.accessibility_name=b.text+(" selected" if key==which else "")
		b.focus_neighbor_bottom=b.get_path_to(probes)
		b.focus_next=b.get_path_to(probes if key==which else return_button)
	var selected:Button=ranges[which]
	var other:Button=ranges["Vf" if which=="Ω" else "Ω"]
	fit_button.focus_next=fit_button.get_path_to(selected)
	selected.focus_previous=selected.get_path_to(fit_button)
	probes.focus_previous=probes.get_path_to(selected)
	probes.focus_next=probes.get_path_to(other)
	other.focus_previous=other.get_path_to(probes)
	return_button.focus_previous=return_button.get_path_to(other)
	probes.connect_leads()
	stage.legend.text="Tab   Focus probes    ·    ↑ ↓   Choose A / B    ·    Enter   Touch"

func measure(which:String,forward:bool):
	if g.mode!="examine" or not allowed() or not is_instance_valid(dial):return
	if which not in ranges or dial.mode!=which:return
	probes.release()
	if not stage.contacts_exposed():
		dial.read("− − −","Turn the component toward you to reach the contacts.",false,false)
		return
	var r:Dictionary=g.bench.r
	var sample:=T.probe(r,id)
	if not sample:return
	var volts:=Spot.unit(id)=="V"
	if volts!=(which=="Vf"):
		dial.read("RANGE","Match the range to the reference units.",true,false)
		g.cues.play("probe_off")
		return
	if volts and not forward:
		dial.read("REVERSE","Reverse bias. Swap the leads to read Vf.",true,false)
		g.cues.play("probe_off")
		return
	var n:String=sample[0]
	var code:=Spot.code(id,n)
	var open_seat:bool=n=="OL" and (T.is_out(r,id) or id in r.get("removed",[])) and id!="td_link"
	var text:="Seat empty    /    Open path expected" if open_seat else code.capitalize()+"    /    Saved in the probe log"
	dial.read(Spot.value(id,n),text,code!="IN RANGE" and not open_seat)
	g.cues.play("probe_off" if n=="OL" else "probe_live")
	if Spot.note(r,id):g.bench_changed()
	var pair:Array=r.casefile.get("spots",{}).get(id,[])
	if pair:history.text="Probe log    ·    "+Spot.value(id,pair[0])+"   →   "+Spot.value(id,pair[1])

func close():
	if g.mode!="examine":return
	g.cues.play("scope_out")
	stage=null
	dial=null
	probes=null
	ranges={}
	g.return_to_bench()

## Contacts stay in the inspection copy's local coordinate system. L1,
## P1, C1 and J1 use the same positions as the model builder in jig.gd.
## Module readings belong to the simulated seat fixture, so the probes
## clamp across its outline. No geometry on the live mat is changed.
class Contacts extends Control:
	const AREA:=Vector2(600,413)
	const OFFSET:=Vector2(14,80)
	const IDLE:="Tap A and B on the part, or drag between them."
	var host
	var gauge
	var palette
	var part:=""
	var tips:=[Vector2.ZERO,Vector2.ZERO]
	var handles:=[Vector2.ZERO,Vector2.ZERO]
	var armed:=-1
	var pointed:=-1
	var dragging:=false
	var arm_start:=Vector2.ZERO
	var cursor:=Vector2.ZERO
	var was_armed:=false
	var key_tip:=0
	var clipped:=false

	func attach(model,meter,theme_ui,part_id:String):
		host=model
		gauge=meter
		palette=theme_ui
		part=part_id
		host.add_child(self)
		palette.rect(self,OFFSET.x,OFFSET.y,AREA.x,AREA.y)
		mouse_filter=MOUSE_FILTER_PASS
		mouse_default_cursor_shape=CURSOR_POINTING_HAND
		clip_contents=true
		accessibility_name="Probe contacts A and B"
		accessibility_description="Enter touches the selected contact. Up and down select A or B."
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_exited.connect(func():pointed=-1;queue_redraw())
		get_window().focus_exited.connect(release)
		set_process(false)
		hide()

	func connect_leads():
		release()
		key_tip=0
		focus_mode=FOCUS_ALL
		gauge.advice=IDLE
		gauge.queue_redraw()
		show()
		_update_points()
		set_process(true)

	func _point(n:int)->Vector3:
		var side:=-1. if n==0 else 1.
		var anchor:=Vector3.ZERO
		match part:
			"td_edge":anchor=Vector3(5.336+side*2.016,.421,3.465)
			"td_card","td_new_card":anchor=Vector3(side*2.46,.3,1.799)
			"td_link","td_new_link":
				anchor=Vector3(side*1.718,.209,0.) if T.soldered(host.g.bench.r) else Vector3(side*1.655,.234,0.)
			"td_wire":anchor=Vector3(-.711,.347,side*.303)
			_:
				if host.pins.size()!=2:return host.mesh.global_position
				anchor=host.pins[n]
		return host.mesh.global_transform*(host.probe_pose*anchor)

	func _update_points():
		var prior:=clipped
		clipped=not host.contacts_exposed()
		var changed:=false
		for n in 2:
			var projected:Vector2=host.camera.unproject_position(_point(n))*AREA/Vector2(host.stage.size)
			if not projected.is_equal_approx(tips[n]):changed=true
			tips[n]=projected
			if not Rect2(4,4,AREA.x-8.,AREA.y-8.).has_point(projected):clipped=true
		if tips[0].distance_to(tips[1])<32.:clipped=true
		if clipped:
			if prior!=clipped:release()
			queue_redraw()
			return
		if not changed and prior==clipped:return
		var axis:Vector2=tips[0].direction_to(tips[1])
		for n in 2:
			var side:=-1. if n==0 else 1.
			var lift:=-1. if tips[n].y>AREA.y*.5 else 1.
			var handle:Vector2=tips[n]+axis*(side*38.)+Vector2(0.,lift*42.)
			if absf(axis.y)>.69:handle=tips[n]+Vector2(side*55.,lift*17.)
			handles[n]=handle.clamp(Vector2(24.,24.),AREA-Vector2(24.,24.))
		queue_redraw()

	func _process(_delta):
		if not is_instance_valid(gauge):return
		if gauge.origin>=0 and armed>=0:release()
		_update_points()

	func _hit(at:Vector2)->int:
		if clipped:return -1
		for n in 2:
			if at.distance_to(handles[n])<=25. or at.distance_to(tips[n])<=15.:return n
		return -1

	func _has_point(at:Vector2)->bool:
		return visible and (dragging or _hit(at)>=0)

	func release():
		armed=-1
		dragging=false
		if is_instance_valid(gauge) and gauge.meter=="· · ·" and gauge.origin<0:
			gauge.read("− − −",IDLE,false,false)
		queue_redraw()

	func _touch(n:int):
		if n<0 or clipped or not gauge.mode:return
		if armed==n:
			release()
			return
		if armed<0:
			armed=n
			key_tip=1-n
			gauge.read("· · ·","Touch "+("B" if n==0 else "A")+" to complete the reading.",false,false)
			host.g.cues.play("toggle")
		else:
			var direction:=armed==0
			release()
			gauge.measured.emit(gauge.mode,direction)
			key_tip=0
		queue_redraw()

	func _gui_input(e:InputEvent):
		if clipped:return
		if e is InputEventKey and e.pressed:
			match e.keycode:
				KEY_UP,KEY_DOWN:key_tip=1-key_tip
				KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
					if not e.echo:_touch(key_tip)
				_:return
			accept_event()
			queue_redraw()
		elif e is InputEventMouseMotion:
			pointed=_hit(e.position)
			cursor=e.position
			if dragging and (e.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:release()
			if dragging:accept_event()
			queue_redraw()
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			var n:=_hit(e.position)
			if e.pressed:
				if n<0:return
				arm_start=e.position
				cursor=e.position
				was_armed=armed>=0
				dragging=true
				if not was_armed:_touch(n)
			elif dragging:
				dragging=false
				if n<0:release()
				elif n!=armed or was_armed:_touch(n)
			else:return
			accept_event()
			queue_redraw()

	func _draw():
		if clipped:
			draw_style_box(palette.style(palette.DEEP,6),Rect2(112,357,376,40))
			draw_string(palette.medium,Vector2(112,383),"Fit in view to reach both probe contacts",HORIZONTAL_ALIGNMENT_CENTER,376,16,palette.CREAM)
			return
		for i in 2:
			var tip:Vector2=tips[i]
			var tab:Vector2=handles[i]
			var active:bool=i==armed or gauge.done
			var fg:Color=palette.GREEN if active else palette.CREAM
			var body:Color=palette.ACTIVE if active else palette.DEEP
			var outer:Color=palette.DEEP
			draw_line(tip,tab,outer,6.,true)
			draw_line(tip,tab,fg,2.,true)
			draw_circle(tip,7.,outer,true,-1,true)
			draw_arc(tip,5.,0.,TAU,28,fg,2.,true)
			draw_circle(tab,21.,body,true,-1,true)
			draw_arc(tab,19.,0.,TAU,48,fg,2.,true)
			if i==pointed or has_focus() and key_tip==i:
				draw_arc(tab,23.,0.,TAU,48,palette.DEEP,4.,true)
				draw_arc(tab,23.,0.,TAU,48,palette.GREEN,2.,true)
			draw_string(palette.heavy,tab+Vector2(-18.,6.),"A" if i==0 else "B",HORIZONTAL_ALIGNMENT_CENTER,36,18,fg)
		if armed>=0 and dragging and cursor.distance_to(arm_start)>8.:
			var tip:=cursor.clamp(Vector2.ZERO,AREA)
			var side:=-1. if armed==0 else 1.
			var elbow:Vector2=handles[armed].lerp(tip,.5)+Vector2(16.*side,31.)
			var cable:=PackedVector2Array()
			for i in 17:
				var t:=i/16.
				cable.append(handles[armed].lerp(elbow,t).lerp(elbow.lerp(tip,t),t))
			draw_polyline(cable,palette.DEEP,5.,true)
			draw_polyline(cable,palette.CUE,2.,true)
			draw_circle(tip,6.,palette.CREAM,true,-1,true)
