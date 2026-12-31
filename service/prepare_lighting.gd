extends SubViewport
## Prepare the first lit surfaces behind the opening screen. Compatibility
## needs real draws, including both projection types and their shadow passes.
## This private world has no campaign, sound engine, clock or player input.
## Resolve the owners only after the loading thread has returned each script.
enum Shot { ROOM, FURNITURE, COFFEE, STAND, SWITCH, DRIVE, COUNTER, WALKERS, STREET,
	WORKTOP, CLEAR, BENCH, TOOLS, TABLE, CLOSEUP, METER, CUTAWAY, CONTACT, MODULE, DONE }
var shot:=Shot.ROOM
var amount:=0.
var room
var pad
var meter
var _groups:Array[Array]=[]
var _shown:=0
var _stride:=1
var _last:=0

func setup(owner:Control):
	name="PrepareLighting"
	size=Vector2i(240,135)
	own_world_3d=true
	msaa_3d=owner.get_viewport().msaa_3d
	gui_disable_input=true
	process_mode=Node.PROCESS_MODE_DISABLED
	render_target_update_mode=UPDATE_DISABLED
	owner.add_child(self)

func _gather(scene:Node):
	# The first meshes include large multi-surface structures. Expose those
	# individually, then introduce the smaller fittings a handful at a time.
	_groups.clear()
	_shown=0
	var total:=0
	var part:Array=[]
	for item in scene.find_children("*","GeometryInstance3D",true,false):
		if not item.is_visible_in_tree():continue
		item.hide()
		part.append(item)
		total+=1
		if part.size()>=(1 if total<21 else (4 if total<60 else 8)):
			_groups.append(part)
			part=[]
	if part:_groups.append(part)
	_stride=1
	_last=Time.get_ticks_msec()

func _reveal(start:float,end:float)->bool:
	var now:=Time.get_ticks_msec()
	var ms:=now-_last
	_last=now
	# Already-compiled groups can share a frame. Slow frames get a smaller
	# batch next time, so progress and window close remain responsive.
	if ms<40:_stride=mini(4,_stride+1)
	elif ms>125:_stride=1
	for i in _stride:
		if _shown==_groups.size():break
		for m in _groups[_shown]:m.show()
		_shown+=1
	amount=lerpf(start,end,float(_shown)/maxi(1,_groups.size()))
	if _shown<_groups.size():return false
	_groups.clear()
	return true

func _room(open:bool):
	# Only the visual inputs. There is no ticket, payment, random roll or
	# connection to the session the player might choose on the next screen.
	var home=load("res://garage/home.gd").fresh()
	room.sync({"home":home,"day":1,"closed":not open,"queue":["Maya"] if open else [],
		"tickets":{},"bays":["","","","",""],"station_name":"Sunpatch","playing":true})

func _controller():
	pad=load("res://bench/bench.gd").new()
	add_child(pad)
	var model=pad.new_repair()
	model.casefile=pad.Diagnosis.fresh(0,true,false)
	pad.equipment={pad.Catalog.TESTER.pad:true}
	pad.start(model,pad.new_layout(),true,false,{},true)
	_gather(pad)

func _reader():
	var hud:=Control.new()
	add_child(hud)
	meter=load("res://ui/diagnostics.gd").new()
	meter.attach(hud,pad)
	pad.dock_open=true
	meter.instruments.update(.1)

func _cutaway():
	# The inspection rail shows its own lit 3D scene. Prepare its shadow
	# passes before the player takes control. No input or measurement.
	var panel=meter.instruments
	panel.reset()
	panel.screen="visual"
	panel.meter.start("visual",pad.Diagnosis.reading(pad.r,"visual"))
	panel._mount()

func _section(index:int):
	# Moving focus away can dismiss the dock between the three shots.
	if not meter.instruments.deck:return
	var viewer=meter.instruments.deck.driver.viewer
	viewer.camera.position.x=index*viewer.aperture
	viewer.screen.render_target_update_mode=UPDATE_ONCE

func pump(loader)->bool:
	var advance:=true
	match shot:
		Shot.ROOM:
			if not loader.ready("res://garage/garage.gd"):return false
			room=load("res://garage/garage.gd").new()
			add_child(room)
			room.set_active(false)
			_room(false)
			room.begin_morning()
			_gather(room)
			amount=.05
		Shot.FURNITURE:
			advance=_reveal(.05,.49)
		Shot.COFFEE:
			room._morning.advance(1.48)
			amount=.51
		Shot.STAND:
			room.skip_morning()
			amount=.53
		Shot.SWITCH:
			var pt:Vector2=room.STATIONS.door
			room.body.position=Vector3(pt.x-1.7,.002,pt.y)
			room.body.rotation.y=-PI*.5
			room.camera.rotation.x=-.2
			amount=.56
		Shot.DRIVE:
			room.watch_shutter()
			amount=.59
		Shot.COUNTER:
			_room(true)
			amount=.63
		Shot.WALKERS:
			room._street.advance(.2)
			amount=.67
		Shot.STREET:
			room._street.advance(1.7)
			room.body.position=Vector3(-2.32,.002,-.25)
			room.body.rotation.y=PI/2.
			room.camera.rotation.x=-.085
			amount=.70
		Shot.WORKTOP:
			room.body.position=Vector3(.64,.002,-1.99)
			room.body.rotation.y=0.
			room.camera.rotation.x=-.2
			amount=.73
		Shot.CLEAR:
			room.free()
			amount=.75
		Shot.BENCH:
			if not loader.ready("res://bench/bench.gd"):return false
			_controller()
			amount=.77
		Shot.TOOLS:
			advance=_reveal(.77,.89)
		Shot.TABLE:
			pad.switch("table",false)
			pad.optical_mask.show()
			amount=.93
		Shot.CLOSEUP:
			pad.switch("device",false)
			amount=.95
		Shot.METER:
			if not loader.ready("res://ui/diagnostics.gd"):return false
			_reader()
			amount=.97
		Shot.CUTAWAY:
			_cutaway()
			_section(0)
			amount=.98
		Shot.CONTACT:
			_section(1)
			amount=.986
		Shot.MODULE:
			_section(2)
			amount=.99
		Shot.DONE:
			amount=1.
			return true
	if shot!=Shot.CLEAR:render_target_update_mode=UPDATE_ONCE
	if advance:shot+=1
	return false
