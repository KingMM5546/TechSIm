extends Node3D
## One purchased shop. It owns scenery, collision and displays only.
## Economy and inventory stay in career and the existing shop dispatcher.
const Plan=preload("res://locations/plan.gd")
const Floor=preload("res://locations/floor.gd")
const Shell=preload("res://locations/shell.gd")
const Opening=preload("res://garage/opener.gd")
const Passage=preload("res://locations/passage.gd")
const Stock=preload("res://locations/stock.gd")
const Contacts=preload("res://garage/contacts.gd")

var service=preload("res://locations/service.gd").new()
var lab=preload("res://locations/inspection.gd").new()
var line=preload("res://locations/production.gd").new()
var furnishings=preload("res://locations/interior.gd").new()
var keepsakes:=preload("res://locations/keepsakes.gd").new()
var plan:Plan
var contacts:=Contacts.new()
var sashes:Array[MeshInstance3D]=[]
var hatches:Array[MeshInstance3D]=[]
var hatch_open:=.0
var hatch_target:=.0
var switch:=Opening.new()
var print_wall:=preload("res://locations/sky_frame.gd").new()
var motion:=true
var opened:=.0
var wanted:=.0

func build(number:int):
	plan=Plan.new(number)
	position=plan.offset
	name=Plan.NAMES[number]
	var floor3:=Floor.new()
	add_child(floor3)
	floor3.build(plan)
	Shell.new().build(self)
	add_child(contacts)
	for area in plan.fixtures:
		var p:=area.get_center()
		contacts.contact(p.x,.005,p.y,area.size.x+.664,area.size.y+.664,.57,3.271)
	add_child(switch)
	switch.rotation.y=PI*.5
	switch.position=Vector3(plan.door.x,1.527,plan.door.y)
	Passage.new().hang(self,number,Vector3(plan.travel.x,1.661,plan.travel.y),PI*.5 if plan.works else PI)
	service.build(self)
	lab.build(self)
	line.build(self)
	furnishings.build(self)
	keepsakes.build(self)
	print_wall.build(self)
	preload("res://locations/terrace.gd").new().build(self)
	preload("res://locations/pendants.gd").new().build(self)
	contacts.seal()

func _sash():
	# Counterweights couple the two panels until the lower one catches.
	# The top pane then extends on its own. The courier slot can stay
	# available to Kit and Rosa while the two service lanes are closed.
	var high:=lerpf(1.716,.276,smoothstep(.0,1.,opened))
	for i in sashes.size():
		var y:=minf(high,1.046) if i<2 else high
		sashes[i].position.y=y
		sashes[i].visible=y>.334
	var header:=lerpf(1.633,.064,smoothstep(.0,1.,hatch_open))
	for i in hatches.size():
		var y:=minf(header,.872) if i==0 else header
		hatches[i].position.y=y
		hatches[i].visible=y>.077

func set_motion(enabled:bool):
	motion=enabled
	line.set_motion(enabled)
	if not motion:
		keepsakes.settle()
		hatch_open=hatch_target
		opened=wanted
		_sash()
		switch.state(wanted==0.,false)

func advance(dt:float):
	if not motion:return
	service.advance(dt)
	lab.advance(dt)
	line.advance(dt)
	keepsakes.advance(dt)
	switch.tick(dt)
	if opened!=wanted or hatch_open!=hatch_target:
		hatch_open=move_toward(hatch_open,hatch_target,dt*1.176)
		opened=move_toward(opened,wanted,dt*.676)
		_sash()

func sync(data:Dictionary,enabled:bool,arriving:=false):
	motion=enabled
	wanted=0. if data.get("closed",false) else 1.
	hatch_target=1. if data.get("rent",false) or data.get("delivery",false) else 0.
	if arriving or not motion:
		opened=wanted
		hatch_open=hatch_target
	switch.state(wanted==0.,motion and not arriving)
	_sash()
	service.sync(data)
	keepsakes.sync(data,motion,arriving)
	print_wall.sync(data)
	furnishings.clock(float(data.get("clock_minutes",540.)))
	var career:Dictionary=data.get("career",{})
	lab.sync(career)
	line.sync(career,not data.get("closed",false),enabled,arriving)

func line_progress(career:Dictionary):
	line.line_progress(career)
