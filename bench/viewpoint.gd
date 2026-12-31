extends RefCounted
## Worktop coordinates are centimetres. Pan is expressed in camera plane units
## (right, 0, down), so right-drag toward an edge shows that edge even in orbit.
const Hardware=preload("res://bench/hardware.gd")
const Fit=preload("res://bench/service.gd")

static func orient(b):
	# Orbit the lens. The device, cables, hit boxes and trays stay on the mat.
	b.model.pad.rotation=Vector3.ZERO
	if b.parts:
		b.model.pad.position=Vector3.ZERO
		return
	if b.wide:
		b.model.pad.position=Vector3(0,.41 if b.r.kind=="tv" else .068,0)
	else:
		b.model.pad.position=Vector3(0,2.96,.6)

static func optics(b):
	var target:=Vector3(0,0,-2.)
	var pitch:=45.
	var size:=49.5
	var yaw:=0.
	match b.view:
		"table":
			pitch+=b.table_look.y
			yaw=b.table_look.x
			target.z+=maxf(0.,b.table_look.y)*.75
		"device":
			target=Vector3(0,3.46,1.413)
			size=16.46
			if b.r.stage=="tighten":
				target=Vector3(0,3.35,-1.61)
				size=22.94
			pitch=76.
		"drawer":
			target=Vector3(0,-4.25-b.drawer*5,21.8)
			size=30.7
			pitch=56.
		"arrange":
			target=Vector3(0,3,-2.52)
			size=40.5
			pitch=81.
		"scope":
			target=Vector3(2.71,4.005,.222)
			pitch=69.
			size=4.176/b.scope_zoom
	orient(b)
	if b.wide:
		b.panel_light.visible=b.r.stage=="inside" and b.lit
		b.panel_light.light_energy=.202 if b.r.kind=="tv" else .227
		b.table.scope_body.position=Vector3(38.7,-.28,8.86)
	if b.wide and b.view in ["device","scope","table"]:
		var kind:String=b.r.kind
		target=Vector3(0,3.,1.12)
		if b.view=="scope":
			b.panel_light.light_energy=.416
			pitch=84.7 if kind=="pc" else 73.
			target=b.model.pad.to_global(b.model.lens_center)
			size=(10.46 if kind=="tv" else 7.46)/b.scope_zoom
		elif b.view=="table":
			pitch=59.+b.table_look.y
			yaw=b.table_look.x
			size=62. if kind=="pc" else 55.1
			target.y=9.73 if kind=="pc" else 3.5
			target.z+=maxf(0.,b.table_look.y)*.75
		else:
			pitch=84.6 if kind=="pc" else 76.5
			var ext:Vector2=Hardware.EXTENT[kind]
			# Leave clearance above and below the four-pocket rail and at
			# the right-hand Tests tab. A mouse should not inherit TV margins.
			var auto_size:=maxf(19.9,maxf(ext.y*2.49+1.22,(ext.x+4.63)*1.47))
			# The raised cradle is wider than the screw rail. Bias the open
			# view toward it, while reserving the same camera scale at refit.
			if kind in Hardware.Devices.IDS:
				var left:=ext.x*1.593+3.01
				var right:=ext.x+4.5
				var offset:=maxf(0.,(left-right)*.31)
				auto_size=maxf(auto_size,maxf((left-offset)/.835,(right+offset)/.693))
				if b.r.stage=="inside":
					target.x=-offset
					if ext.x>11. or ext.y>=9.:pitch=80.6
			size={"console":34.62,"tv":47.21,"pc":46.42}.get(kind,auto_size)
			target.y=Hardware.HEIGHT[kind] if b.r.stage!="inside" else minf(4.08,Hardware.HEIGHT[kind])
			if b.r.stage=="inside" and Fit.parked(b.r):
				target.x=5.8
				size=maxf(size,37.8)
			target.z=.69 if kind=="pc" else (.929 if kind in ["console","tv"] else .33)
			if b.r.stage=="inside":
				if kind in Hardware.Devices.IDS and (ext.x>11. or ext.y>=9.):target.z=-.63
				if kind in ["tv","console"]:
					pitch=81.8 if kind=="tv" else 80.6
					target.z=-.92
	if b.parts and b.view in ["device","scope"]:
		pitch=82.5
		target=Vector3(0,1.04,.342)
		size=25.935
		if b.view=="scope":
			target=b.parts_lens
			size=7.759/b.scope_zoom
	elif b.view=="scope" and b.Teardown.engaged(b.r) and not b.Lesson.explains(b):
		target=b.parts_lens
	elif b.view=="device" and b.r.has("casefile") and b.dock_shift>0.:
		size*=1.+.09*minf(1.,b.dock_shift/1.58)
	if b.view=="device":
		pitch=clampf(pitch-rad_to_deg(b.tilt),36.,89.82)
		yaw=clampf(-rad_to_deg(b.spin),-55.,55.)
	elif b.view=="table":
		pitch=clampf(pitch,32.,88.)
	var camera:Camera3D=b.camera
	camera.rotation_degrees=Vector3(-pitch,yaw,0)
	camera.size=size/(b.zoom if b.view in ["table","device"] else 1.)
	var distance:=7.5 if b.view=="scope" else (31.0 if b.view=="device" else 100.0)
	if b.wide or b.parts: distance=31. if b.view=="scope" else 108.
	b.optical_mask.visible=b.view=="scope"
	b.key_light.directional_shadow_max_distance=distance*1.55
	b.key_light.shadow_bias=.74 if b.view=="scope" else .49
	b.key_light.shadow_normal_bias=1.1 if b.view=="scope" else .849
	b.key_light.light_energy=.538 if b.view=="scope" else .463
	camera.environment.ambient_light_energy=.77 if b.view=="scope" else .57
	var limit:=pan_bounds(b,target)
	var pan:Vector3=b.scope_origin if b.view=="scope" else b.offset
	pan.x=clampf(pan.x,limit.position.x,limit.end.x)
	pan.z=clampf(pan.z,limit.position.y,limit.end.y)
	if b.view=="scope": b.scope_origin=pan
	else: b.offset=pan
	# Make room for the pull-out without changing the player's pan or zoom.
	var room:float=camera.size*.224*b.dock_shift if b.view in ["device","table"] else 0.
	camera.position=target+camera.basis.z*distance+camera.basis.x*(pan.x+room)-camera.basis.y*pan.z
	b.hover=""
	b.pointer.queue_redraw()

static func pan_bounds(b,target:Vector3)->Rect2:
	# Include the parked cover and any loose subassembly. Even at maximum zoom
	# each active target can be brought back to the optical centre without R.
	var camera:Camera3D=b.camera
	var half:=camera.size*Vector2(.36,.28)
	if b.view=="table": half=Vector2(49.,22.)
	if b.view in ["drawer","arrange"]: half=Vector2(22.,10.)
	if b.view=="scope": half=Vector2.ONE*camera.size*.5
	var area:=Rect2(-half,2.*half)
	if b.view in ["drawer","arrange"]: return area
	for item in b.model.targets:
		if b.view=="scope" and not (item[0]==b.model.pad or b.model.pad.is_ancestor_of(item[0])): continue
		var world:Vector3=item[0].to_global(item[2].get_center())-target
		area=area.expand(Vector2(camera.basis.x.dot(world),-camera.basis.y.dot(world)))
	return area.grow(camera.size*.14)

static func pan(b,delta:Vector2,origin:Vector3):
	var world:Vector3=Vector3(delta.x,0.,delta.y)*b.camera.size/b.get_viewport().get_visible_rect().size.y
	if b.view=="scope": b.scope_origin=origin+world
	else: b.offset=origin+world
	optics(b)

static func magnify(b,closer:bool):
	if b.view not in ["scope","device","table"]: return
	var size:float=b.camera.size
	if b.view=="scope":
		b.sound.emit("focus")
		b.scope_zoom=clampf(b.scope_zoom*(1.14 if closer else 1./1.14),.45,2.23)
	else:
		b.sound.emit("zoom")
		b.zoom=clampf(b.zoom*(1.13 if closer else 1./1.13),.8,3.45)
	optics(b)
	# Keep the point beneath the pointer stable. Scope magnification uses the
	# same anchor only within the visible lens.
	var frame:Rect2=b.get_viewport().get_visible_rect()
	var point:Vector2=b.cursor-frame.get_center()
	if b.view=="scope" and point.length()>frame.size.y*.583: return
	var adjustment:Vector3=Vector3(point.x,0,point.y)*(size-b.camera.size)/frame.size.y
	if b.view=="scope": b.scope_origin+=adjustment
	else: b.offset+=adjustment
	optics(b)

static func rotate(b,delta:Vector2):
	if b.view=="table":
		b.table_look=(b.drag.look+delta*Vector2(-.11,.11)).clamp(Vector2(-36,-20),Vector2(36,30))
	elif b.view=="device":
		b.spin=clampf(b.drag.spin+delta.x*.006,-.96,.96)
		b.tilt=clampf(b.drag.tilt+delta.y*.005,-.28,.85)
	else: return
	optics(b)
