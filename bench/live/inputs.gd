extends RefCounted
## Actuate the manufactured controller surfaces and observe the returned
## channels. Never infer a completed measurement from visual animation.
const Parts=preload("res://bench/live/parts.gd")
const Pixels=preload("res://bench/live/pixels.gd")
const Faces=preload("res://bench/neighborhood/faces.gd")
const MOUSE_CM:=7.28
var deck
var m
var shapes:Dictionary={}
var sticks:Dictionary={}
var pivots:Dictionary={}
var buttons:Dictionary={}
var keyboard_rows:=[]
var leds:Dictionary={}
var _screen:Pixels
var _led:MeshInstance3D
var _wake_button:Node3D
var _wake_height:=0.
var _pointer:Node3D
var _chassis:Node3D
var _stripe:Array=[]
var _tone:AudioStreamPlayer
var _monitor_samples:={}
var _shape_keys:={}
var _down:={}
var _target:Node3D
var _mouse_origin:=Vector3.ZERO
var _palm:Node3D
var _target_band:MeshInstance3D
var _target_tag:Label3D
var _palm_tag:Label3D
var _sensor_tag:Label3D
var _trail:Array[MeshInstance3D]=[]
var _overlay_inks:={}
var _lift:=Vector3.UP
var _idle:=0.

func setup(d):
	deck=d
	m=d.m
	match d.kind:
		"pad":_pad()
		"handheld":_handheld()
		"arcade":_arcade()
		"keyboard":_keyboard()
		"synth":_synth()
		"mouse":_mouse()
	_service_link()

func cleanup():
	if is_instance_valid(_screen):_screen.paint=Callable()
	if is_instance_valid(_tone):
		if m.monitor_pitch.is_connected(_listen):m.monitor_pitch.disconnect(_listen)
		_tone.stop()
		_tone.stream=null
		_monitor_samples.clear()
	deck=null
	m=null

func _service_link():
	var g=deck.geo
	if m.kind=="pad":
		# Battery and rumble tests run over a paired receiver. A USB supply
		# would mask the disconnected pack the player is trying to diagnose.
		var receiver:Node3D=g.group(deck.root,Vector3(9.223,.238,-2.778))
		g.box(receiver,Vector3.ZERO,Vector3(1.361,.689,2.69),"192329",.16)
		g.box(receiver,Vector3(0.,.262,.0),Vector3(1.181,.269,2.563),"556367",.128)
		g.rod(receiver,Vector3(0.,0.,-1.181),Vector3(0.,.061,-1.802),.198,"162026")
		g.flex(receiver,[Vector3(0.,.061,-1.666),Vector3(.114,.132,-2.611),Vector3(1.236,.044,-3.643),Vector3(2.512,-.046,-9.48)],.109,"242a2e",7)
		_legend(receiver,Vector3(0.,.408,-.342),"RF",.367,"eff1d8")
		g.disk(receiver,Vector3(0.,.431,.591),.179,.056,"72f4c9" if m.alive() else "ffc052")
		deck.include(receiver.position,Vector2(1.488,3.114),deck.root)
		return
	var parent:Node3D=_chassis if m.kind=="mouse" else deck.root
	var extent:Vector2=deck.ext
	var side:=.0
	if m.kind=="synth" or m.kind=="keyboard":side=-.466*extent.x
	var anchor:=Vector3(side,maxf(.49,deck.top()*.458),-extent.y+.285)
	var grip:Node3D=g.group(parent,anchor)
	g.box(grip,Vector3(0.,0.,-.574),Vector3(.914,.49,1.114),"283135",.13)
	g.box(grip,Vector3(0.,.018,-.889),Vector3(.921,.487,.096),"d2ab63",.039)
	for i in 5:g.rod(grip,Vector3(0.,.0,-1.11-.122*i),Vector3(0.,.0,-1.196-.122*i),.249-.019*i,"1c2227")
	g.flex(grip,[Vector3(0.,0.,-1.634),Vector3(.164,-.026,-2.908),Vector3(2.404,-anchor.y*.68,-5.337),Vector3(4.672,-anchor.y*.516,-12.281)],.139,"222b2d",6)
	deck.include(anchor+Vector3.FORWARD*.634,Vector2(1.392,1.371),parent)

func _pad():
	deck.pitch=69.
	_wake_button=deck.original("power")
	_wake_height=_wake_button.position.y
	deck.area("wake",Vector3(0.,1.85,.426),Vector2(1.34,1.32))
	deck.tip("wake","Power   ·   Check receiver link")
	for i in 2:
		var side:="left" if i==0 else "right"
		var sign_x:=float(i*2-1)
		var cap:Node3D=deck.original(side)
		sticks[side]=cap
		pivots[side]=cap.position
		deck.area(side,Vector3(sign_x*2.72,2.766,.84),Vector2(2.4,2.4))
		deck.tip(side,("Left" if i==0 else "Right")+" stick   ·   circle or tap center")
		var key:="rumble"+str(i)
		deck.area(key,Vector3(sign_x*3.75,1.8,-2.893),Vector2(1.25,1.18))
		deck.tip(key,"Pulse left motor" if i==0 else "Pulse right motor")
	var cross:Node3D=deck.original("dpad")
	shapes.dpad=cross
	pivots.dpad=cross.position
	var keys:MeshInstance3D=deck.original("buttons")
	var group:Node3D=deck.geo.group(deck.face,keys.position)
	var caps:=Parts.split(keys,group,_buttons,"arc_buttons")
	for i in 4:
		var id:="face"+str(i)
		if id in caps:buttons[id]=caps[id]
	_cross(Vector3(-5.38,2.01,-1.17),Vector3(5.36,2.031,-1.23),.917,1.02,1.05)
	_led=deck.geo.box(deck.face,Vector3(0.,1.77,1.54),Vector3(1.04,.057,.16),"384348",.069)

func _buttons(pos:Vector3)->String:
	return "face"+str(posmod(roundi(Vector2(pos.x,pos.z).angle()*2./PI),4))

func _cross(dpad:Vector3,abxy:Vector3,dr:float,ar:float,size:float):
	for i in 4:
		var dir:=Vector3(cos(PI*.5*i),0.,sin(PI*.5*i))
		var a:="dpad"+str(i)
		var b:="face"+str(i)
		deck.area(a,dpad+dir*dr,Vector2.ONE*size)
		deck.area(b,abxy+dir*ar,Vector2.ONE*size)
		deck.tip(a,"D-pad   "+m.DIRECTIONS[i])
		deck.tip(b,"Button   "+m.FACES[i])

func _handheld():
	deck.pitch=74.
	shapes=deck.group_face(_portable_key)
	for i in 2:
		var side:="left" if i==0 else "right"
		var u:=float(i*2-1)
		var pivot:=Vector3(9.789*u,.372,2.016*u)
		sticks[side]=shapes[side]
		pivots[side]=pivot
		deck.area(side,pivot+Vector3.UP*.248,Vector2.ONE*2.66)
		deck.tip(side,("Left" if i==0 else "Right")+" stick   ·   circle or tap center")
	pivots.dpad=Vector3(-9.79,.359,2.031)
	_cross(Vector3(-9.79,.603,2.031),Vector3(9.771,.49,-1.971),.91,1.166,1.106)
	for i in 4:
		var id:="face"+str(i)
		if id in shapes:
			buttons[id]=shapes[id]
			_legend(buttons[id],deck.areas[id][1]+Vector3.UP*.019,m.FACES[i],.376,"f6e8bc")
	_screen=Pixels.new()
	_screen.attach(deck,"Handheld",Vector3(0.,.317,0.),Vector2(13.13,8.384),Vector2i(640,408),_portable_lcd)

func _portable_key(v:Vector3)->String:
	var p:=Vector2(v.x,v.z)
	if v.y>.377:
		if p.distance_to(Vector2(-9.789,-2.016))<1.13:return "left"
		if p.distance_to(Vector2(9.789,2.016))<1.13:return "right"
	if v.y>.345 and p.distance_to(Vector2(-9.79,2.031))<1.407:return "dpad"
	if v.y>.348 and p.distance_to(Vector2(9.771,-1.971))<1.806:
		return _buttons(Vector3(v.x-9.771,0.,v.z+1.971))
	return ""

func _arcade():
	deck.pitch=73.
	shapes=deck.group_face(_arcade_key)
	sticks.joystick=shapes.joystick
	pivots.joystick=Vector3(-2.853,.437,3.496)
	deck.area("joystick",Vector3(-2.853,.72,3.496),Vector2.ONE*3.31)
	deck.area("fire",Vector3(2.147,.634,4.25),Vector2.ONE*1.92)
	deck.area("jump",Vector3(3.984,.634,2.633),Vector2.ONE*1.92)
	deck.tip("joystick","Stick   ·   sweep all eight gates")
	deck.tip("fire","Fire")
	deck.tip("jump","Jump")
	buttons.fire=shapes.fire
	buttons.jump=shapes.jump
	_screen=Pixels.new()
	_screen.attach(deck,"Arcade",Vector3(0.,.461,-3.718),Vector2(8.569,6.425),Vector2i(496,372),_arcade_lcd)

func _arcade_key(v:Vector3)->String:
	var p:=Vector2(v.x,v.z)
	if v.y>.451 and p.distance_to(Vector2(-2.853,3.496))<.961:return "joystick"
	if v.y>.389 and p.distance_to(Vector2(2.147,4.25))<.91:return "fire"
	if v.y>.389 and p.distance_to(Vector2(3.984,2.633))<.91:return "jump"
	return ""

func _legend(node:Node3D,at:Vector3,value:String,scale:float,ink:String):
	var text:Label3D=deck.geo.label(node,at,value,scale,ink)
	text.font=m.h.bold
	text.shaded=false
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _keyboard():
	deck.pitch=72.
	var print_keys:={}
	for row in m.KEYS.size():
		var x:=-15.641
		var z:float=(row-2)*2.311
		var cuts:=[]
		for i in m.KEYS[row].size():
			var width:float=m.KEYS_WIDE[row].get(i,1.)*1.954
			var label:String=m.KEYS[row][i]
			var space:=label.begins_with("space")
			var id:String=label if space else "key"+label
			var center:=Vector3(x+width*.5,1.076,z)
			x+=width
			deck.area(id,center,Vector2(width-.038,2.26))
			deck.tip(id,"Space   ·   "+("left edge" if id=="spaceL" else "right edge") if space else label)
			var key:="space" if space else id
			cuts.append([x,key])
			_shape_keys[id]=key
			if not space and (row==4 or width>2. or label.length()>1 or not label in Faces.LEGENDS):
				print_keys[key]=[label,center,mini(4,label.length())]
		keyboard_rows.append(cuts)
	shapes=deck.group_face(_cap_key)
	for id in _shape_keys:
		var key:String=_shape_keys[id]
		if not key in shapes:continue
		var button:Node3D=shapes[key]
		buttons[key]=button
		var center:Vector3=deck.areas[id][1]
		var offset:Vector3=Vector3(.548 if key!="space" else (2.535 if id=="spaceR" else -2.535),.013,.625)
		# Contrast against both the pale caps and the orange space bar.
		leds[id]=_mark_mesh(deck.geo.disk(button,center+offset,.128,.031,"243d3e"),"243d3e")
		_mark_mesh(deck.geo.disk(leds[id],Vector3.DOWN*.011,.185,.023,"112b2c"),"112b2c")
		leds[id].visible=false
		if id in print_keys:
			var props:Array=print_keys[id]
			_legend(button,center,props[0],.455 if props[2]<=2 else .368,"293d35")

func _cap_key(p:Vector3)->String:
	if p.y<.376:return ""
	var row:=clampi(roundi(p.z/2.311)+2,0,4)
	for cut in keyboard_rows[row]:
		if p.x<cut[0]:return cut[1]
	return ""

func _synth():
	deck.pitch=68.
	shapes=deck.group_face(_synth_key)
	var whites:=0
	for i in 25:
		var black:=i%12 in [1,3,6,8,10]
		var id:="note"+str(i)
		var center:=Vector3((whites-7.5 if black else whites-7.)*2.063,1.106 if black else .643,1.301 if black else 3.15)
		var extent:=Vector2(1.145,5.09) if black else Vector2(2.04,8.7)
		if not black:whites+=1
		deck.area(id,center,extent,1 if black else 0)
		deck.tip(id,"MIDI   %d   ·   "%(48+i)+m._keys[id])
		buttons[id]=shapes[id]
		var place:=center+Vector3(0.,.012,1.89 if black else 3.49)
		if i%12==0:_legend(buttons[id],place,m._keys[id],.385,"405156")
		leds[id]=deck.geo.disk(buttons[id],place+Vector3.BACK*(.335 if i%12==0 else 0.),.119,.028,"243d3e")
		leds[id].visible=false
	for i in 8:
		var id:="tone"+str(i)
		var center:=Vector3(4.131+(i%4)*3.061,.792,-5.74+floori(i/4.)*2.776)
		deck.area(id,center,Vector2(2.59,2.32))
		deck.tip(id,"Reference tone   ·   440 Hz")
		buttons[id]=shapes[id]
		_legend(buttons[id],center,"REF" if i==0 else str(i+1),.445,"452d20")
	_setup_tone()

func _synth_key(p:Vector3)->String:
	if p.z< -1.224:
		# Only the 4 x 2 pad bank travels. Exclude the right wood cheek
		# and the narrow return along the back edge of the white keys.
		if p.x>2.806 and p.x<14.67 and p.y>.304 and p.z> -6.901 and p.z< -1.78:
			var ix:=clampi(roundi((p.x-4.131)/3.061),0,3)
			return "tone"+str(ix+4*int(p.z> -4.35))
		return ""
	if absf(p.x)>15.51 or p.y<.288:return ""
	var black:=p.y>.648
	var n:=clampi(roundi(p.x/2.063+(6.5 if black else 7.)),0,14)
	var note:int=[0,2,4,5,7,9,11][n%7]+12*floori(n/7.)+int(black)
	return "note"+str(note)

func _setup_tone():
	# Monitor the electrical return on the same input edge as the physical
	# key click. Reference pads bypass the keybed. Both use the Tools mix.
	_tone=AudioStreamPlayer.new()
	_tone.bus=&"Tools"
	deck.root.add_child(_tone)
	m.monitor_pitch.connect(_listen)

func _listen(midi:int):
	# A new measurement silences the previous burst, including when the
	# current one produced no signal. This also handles rapid finger slides.
	_tone.stop()
	if midi<0 or AudioServer.get_bus_index(&"Tools")<0:
		_tone.stream=null
		return
	if midi not in _monitor_samples:_monitor_samples[midi]=_burst(midi)
	_tone.stream=_monitor_samples[midi]
	_tone.play()

func _burst(midi:int)->AudioStreamWAV:
	# One isolated diagnostic oscillator, 217 ms with zero-ended attack
	# and release. Peak stays below -22 dBFS even at the lowest register.
	var hz:=440.*pow(2.,(midi-69)/12.)
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=24000
	var bytes:=PackedByteArray()
	bytes.resize(10400)
	for i in 5200:
		var envelope:=smoothstep(0.,164.,float(i))*(1.-smoothstep(2590.,5199.,float(i)))
		bytes.encode_s16(i*2,roundi(sin(i*TAU*hz/24000.)*envelope*2280.))
	sample.data=bytes
	return sample

func _mouse():
	deck.pitch=78.
	shapes=deck.group_face(_mouse_key)
	deck.area("mouseL",Vector3(-1.763,1.13,-3.067),Vector2(2.85,4.315))
	deck.area("mouseR",Vector3(1.763,1.13,-3.067),Vector2(2.85,4.315))
	deck.area("wheel",Vector3(0.,1.52,-2.995),Vector2(1.426,2.266),2)
	deck.tip("mouseL","Left switch")
	deck.tip("mouseR","Right switch")
	deck.tip("wheel","Scroll or drag the wheel")
	deck.tip("track","Drag the palm crosshair")
	_mouse_origin=deck.face.position+Vector3(0.,1.382,2.077)
	deck.area("track",_mouse_origin,Vector2(5.2,4.16),0,deck.root)
	deck.include(Vector3(MOUSE_CM+2.6,0.,0.),Vector2(5.1,13.6),deck.root)
	_chassis=deck.geo.group(deck.root)
	deck.pad.reparent(_chassis)
	deck.face.reparent(_chassis)
	_tracking_marks()
	for i in 7:
		var tooth:Node3D=deck.geo.box(deck.face,Vector3(0.,1.524,-3.65+.22*i),Vector3(.593,.034,.07),"8da9a9",.032)
		_stripe.append(tooth)

func _ink(color:String)->StandardMaterial3D:
	if color not in _overlay_inks:
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_overlay_inks[color]=mat
	return _overlay_inks[color]

func _mark_mesh(node:MeshInstance3D,color:String)->MeshInstance3D:
	node.material_override=_ink(color)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _mark_tag(parent:Node3D,offset:Vector3,label:String)->Label3D:
	var tag:Label3D=deck.geo.label(parent,offset,label,.43,"fff5d7")
	tag.font=m.h.bold
	tag.shaded=false
	tag.outline_size=10
	tag.outline_modulate=Color("112b2c")
	tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return tag

func _tracking_marks():
	# Lift the guides along the orthographic viewing ray. Their aim plane
	# stays registered to the captured palm at every zoom, above the shell.
	_lift=Vector3(0.,1.,tan(deg_to_rad(90.-deck.pitch)))
	_mouse_origin+=_lift*(deck.top()+.18-_mouse_origin.y)
	var g=deck.geo
	var radius:float=m.TRACK_RADIUS*MOUSE_CM
	_target=g.group(deck.root,_mouse_origin+Vector3.RIGHT*MOUSE_CM)
	var border:=_mark_mesh(g.ring(_target,Vector3.ZERO,radius+.093,"112b2c"),"112b2c")
	border.mesh.inner_radius=radius-.093
	_target_band=_mark_mesh(g.ring(_target,_lift*.09,radius+.048,"ffdb84"),"ffdb84")
	_target_band.mesh.inner_radius=radius-.048
	_target_tag=_mark_tag(_target,Vector3(0.,.16,1.83),"TARGET")
	_palm=g.group(deck.root,_mouse_origin)
	for i in 4:
		var arm:Node3D=g.group(_palm)
		arm.rotation.y=i*PI*.5
		_mark_mesh(g.box(arm,Vector3(.559,0.,0.),Vector3(.54,.03,.193),"112b2c",.05),"112b2c")
		_mark_mesh(g.box(arm,Vector3(.559,.024,0.),Vector3(.429,.016,.082),"ffffec",.03),"ffffec")
	_palm_tag=_mark_tag(_palm,Vector3(0.,.06,1.25),"PALM")
	_pointer=g.group(deck.root,_mouse_origin)
	_mark_mesh(g.disk(_pointer,Vector3.ZERO,.306,.03,"112b2c"),"112b2c")
	_led=_mark_mesh(g.disk(_pointer,_lift*.023,.221,.015,"72f4c9"),"72f4c9")
	_sensor_tag=_mark_tag(_pointer,Vector3(0.,.05,-.66),"SENSOR")
	for i in m.TRACK_SAMPLES:
		var mark:=_mark_mesh(g.disk(deck.root,Vector3.ZERO,.105,.018,"112b2c"),"112b2c")
		_mark_mesh(g.disk(mark,_lift*.015,.064,.01,"ffb252"),"ffb252")
		_trail.append(mark)

func _mouse_key(v:Vector3)->String:
	if v.z< -.988 and v.y>.148 and absf(v.x)>.251:
		if v.y>1.18 and absf(v.x)<.76 and v.z> -4.034:return ""
		return "mouseL" if v.x<0. else "mouseR"
	return ""

func update(delta:float):
	_idle+=delta
	if m.kind=="mouse":_track()
	if m.kind=="pad":_motors()
	for id in sticks:_update_stick(id)
	if "dpad" in shapes:_cross_press()
	_keys_down(delta)
	if _screen:
		_screen.dimmed=not m.alive()
		_screen.queue_redraw()

func _track():
	var tracking:bool=m.pressed=="track"
	var offset:Vector2=m.travel*MOUSE_CM if tracking else Vector2.ZERO
	_chassis.position=Vector3(offset.x,0.,offset.y)
	_palm.position=_mouse_origin+_chassis.position+_lift*.23
	_palm_tag.visible=not tracking
	var ready:bool=tracking and m.palm_on_target()
	_target_tag.text="RELEASE" if ready else "TARGET"
	_target_band.material_override=_ink("72f4c9" if ready else "ffdb84")
	_pointer.visible=tracking or m.caught(4)
	if _pointer.visible:
		var sample:Vector2=m._tracking*MOUSE_CM
		_pointer.position=_mouse_origin+Vector3(sample.x,0.,sample.y)+_lift*.31
		var follows:bool=m.cursor_follows() if tracking else m._attempts.get("track",false)
		_led.material_override=_ink("72f4c9" if follows else "ff985d")
		_sensor_tag.visible=not tracking or sample.distance_to(offset)>.16*MOUSE_CM
		# Keep the name clear of the target rim and the returning palm.
		var above:=-.66
		if absf(sample.x-MOUSE_CM)<2.55:above=minf(above,-1.83-sample.y)
		elif sample.distance_to(offset)<1.2:above=-1.18
		_sensor_tag.position.z=above
	for i in _trail.size():
		var dot:=_trail[i]
		dot.visible=_pointer.visible and i<m._sensor_path.size()-1
		if dot.visible:
			var xy:Vector2=m._sensor_path[i]*MOUSE_CM
			dot.position=_mouse_origin+Vector3(xy.x,0.,xy.y)+_lift*.18
	for i in _stripe.size():
		_stripe[i].position.z=-3.686+fposmod(i*.22+m._rotation*.017,1.54)
	for id in ["mouseL","mouseR"]:
		var active:=_is_down(id)
		var axis:=Basis(Vector3.RIGHT,-.029 if active else 0.)
		var pivot:=Vector3(0.,.934,-.96)
		shapes[id].transform=Transform3D(axis,pivot-axis*pivot)

func _motors():
	_wake_button.position.y=_wake_height-(.045 if _is_down("wake") else 0.)
	var rumbling:bool=m.selected in ["rumble0","rumble1"] and (m.pressed==m.selected or m.since<.32)
	var marker:=Vector3.ZERO
	if rumbling and not m.b.reduced:
		var side:=int(m.selected.right(1))
		var power:float=m.motor_level(side)
		if m._module_fault() and side==1 and fposmod(m.since,.166)>.093:power=0.
		marker=Vector3(.046*cos(_idle*79.),.0,.031*sin(_idle*61.))*power
	deck.pad.position.x=marker.x
	deck.pad.position.z=marker.z
	_led.material_override=deck.geo.mat("ffd784" if (rumbling or m.pressed=="wake") and m.alive() else "72f4c9" if m.alive() else "384348")

func _update_stick(id:String):
	var node:Node3D=sticks[id]
	var value:Vector2=m.travel if m.pressed==id else Vector2.ZERO
	if m.kind=="arcade" and m.local_fault() and not value and m.selected=="joystick":
		value.x=-.31
	var pivot:Vector3=pivots[id]
	var arc:=.357 if m.kind=="pad" else .132
	var tilt:=Basis(Vector3.RIGHT,value.y*arc)*Basis(Vector3.FORWARD,value.x*arc)
	var click:=.123 if m.pressed==id and id!="joystick" and m._tapped else .0
	if m.kind=="pad":
		node.transform=Transform3D(tilt,pivot-Vector3.UP*click)
	else:
		var travel:=.583 if m.kind=="arcade" else .369
		node.transform=Transform3D(tilt,pivot-tilt*pivot+Vector3(value.x*travel,-click,value.y*travel))

func _cross_press():
	var value:=Vector2.ZERO
	for i in 4:
		if _is_down("dpad"+str(i)):value=Vector2.from_angle(i*PI*.5)
	var pivot:Vector3=pivots.dpad
	var tilt:=Basis(Vector3.RIGHT,.132*value.y)*Basis(Vector3.FORWARD,.132*value.x)
	shapes.dpad.transform=Transform3D(tilt,pivot if m.kind=="pad" else pivot-tilt*pivot)

func _is_down(id:String)->bool:
	if m.pressed==id or id in m._held_keys:return true
	return m.selected==id and m.since<.091 and not m.b.reduced

func _keys_down(delta:float):
	for id in buttons:
		var held:=_is_down(id)
		var shift:=0.
		var depth:=.154
		if m.kind=="keyboard":
			depth=.286
			if id=="space":
				var left:bool=_is_down("spaceL") or m._sticky_space()
				var right:bool=_is_down("spaceR")
				held=left or right
				shift=(int(left)-int(right))*.032
		elif m.kind=="synth":depth=.211
		elif m.kind=="handheld":depth=.091
		var amount:=1. if held else 0.
		if not m.b.reduced and not held:amount=move_toward(_down.get(id,0.),0.,delta*13.)
		_down[id]=amount
		var button:Node3D=buttons[id]
		var tilt:=Basis(Vector3.BACK,shift)
		var base:=Vector3(-2.207,0.,0.)
		if m.kind=="synth" and id.begins_with("note"):
			base=Vector3(0.,.542,-1.11)
			tilt=Basis(Vector3.RIGHT,.03*amount)
			depth=.032
		button.transform=Transform3D(tilt,base-tilt*base-Vector3.UP*depth*amount)
	for id in leds:
		var light:MeshInstance3D=leds[id]
		light.visible=id in m._visited_keys or id in m._held_keys
		if light.visible:
			var returned:bool=m._held_keys.get(id,m._visited_keys.get(id,false)) and not (id=="spaceL" and m._sticky_space())
			if m.kind=="keyboard" and m.missed_contact(id):returned=false
			var ink:="72f4c9" if returned else "ff8743"
			light.material_override=_ink(ink) if m.kind=="keyboard" else deck.geo.mat(ink)

func _portable_lcd(s):
	s.text("FIELD INPUTS",26.,46.,28,s.LIT,-1.,false,true)
	s.text("%02d / 18"%roundi(m.progress*18.),452.,46.,30,s.GOOD)
	s.line(Vector2(22,64),Vector2(618,64))
	_stick_lcd(s,"left",Vector2(161.,196.),91.,4)
	_stick_lcd(s,"right",Vector2(479.,196.),91.,4)
	s.text("L3",33.,112.,26,_color(s,"left"))
	s.text("R3",548.,112.,26,_color(s,"right"))
	for i in 4:
		var a:="dpad"+str(i)
		var b:="face"+str(i)
		s.text(["→","↓","←","↑"][i],40.+60.*i,380.,33,_color(s,a),52.,true,true)
		s.text(m.FACES[i],362.+60.*i,380.,31,_color(s,b),52.,true)
	s.bar(Vector2(24.,398.),Vector2(592.,4.),m.progress)

func _arcade_lcd(s):
	s.text("GATE TEST",24.,47.,31,s.LIT,-1.,false,true)
	s.text("%02d / 10"%roundi(m.progress*10.),340.,47.,29,s.GOOD)
	s.line(Vector2(19.,64.),Vector2(476.,64.))
	_stick_lcd(s,"joystick",Vector2(157.,194.),93.,8)
	for i in 2:
		var id:="fire" if i==0 else "jump"
		var at:=Vector2(373.,151.+87.*i)
		s.stripe(at-Vector2(73.,29.),Vector2(146.,58.),s.WELL)
		s.text(id.to_upper(),at.x-73.,at.y+11.,31,_color(s,id),146.,true)

func _color(s,id:String)->Color:
	if m.pressed==id:return s.LIT
	if not id in m._attempts:return s.MUTED
	return s.GOOD if m._attempts[id] else s.WARN

func _stick_lcd(s,id:String,c:Vector2,r:float,n:int):
	s.ring(c,r)
	s.line(c-Vector2.RIGHT*r,c+Vector2.RIGHT*r)
	s.line(c-Vector2.DOWN*r,c+Vector2.DOWN*r)
	var value:Vector2=m.travel if m.pressed==id else Vector2.ZERO
	var answer:Vector2=m._stick_return(id,value)
	for i in n:
		var dir:=Vector2.from_angle(TAU*i/n)
		var active:bool=bool(m._banks[id]&(1<<i))
		var ok:bool=m._attempts.get(id+"_gate_"+str(i),false)
		s.draw_circle(c+dir*r,10.,s.GOOD if active and ok else s.WARN if active else s.MUTED)
	s.draw_circle(c+answer*r,11.,s.GOOD if answer.distance_to(value)<.1 else s.WARN)
	s.ring(c+value*r,17.,s.LIT)
	var value_text:="X%+03d Y%+03d"%[roundi(answer.x*100.),roundi(-answer.y*100.)]
	s.text(value_text,c.x-143.,c.y+145.,26,s.LIT,286.,true)
