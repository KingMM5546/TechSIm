extends RefCounted
## Presentation only. A mark is a molded clip or the end of the open seam,
## and stays registered to the same physical spot while the lens moves.
const Seam=preload("res://bench/seam.gd")
const Profile=preload("res://bench/seam_profile.gd")
const CLIPS:=["device_keyboard_left_clip","device_laptop_clip_l","device_mouse_catch","device_laptop_clip_r","device_keyboard_right_clip"]
const INK:=Color("102327")
const GOLD:=Color("ffcd72")
const CREAM:=Color("fff2cf")
const MINT:=Color("82e2c5")

var _pop:={}
var _last:=-2.
var _base:=Transform3D.IDENTITY
var _lid:MeshInstance3D

func bind(lid:MeshInstance3D):
	_lid=lid
	_base=lid.transform
	_pop.clear()

func advance(b,profile:Profile,start:int,n:int):
	for i in profile.clips.size():
		var at:=profile.clips[i]
		if n and posmod(at-start,Seam.LENGTH)<=n: continue
		if not Seam.contains(b.r,at): continue
		if not b.reduced: _pop[at]=b.marker_time
		if b.marker_time-_last<.070: continue
		_last=b.marker_time
		b.sound.emit(CLIPS[i%CLIPS.size()])

func kick(b) -> float:
	if b.reduced: return 0.
	var age:float=b.marker_time-_last
	return sin(PI*age/.115) if age<.115 else 0.

func pose(b,profile:Profile):
	if not _pop.is_empty(): b.pointer.queue_redraw()
	if not is_instance_valid(_lid) or b.reduced: return
	var n:=Seam.span(b.r)
	if not n: return
	var point:=profile.local(Seam.start(b.r)+roundi(n*.5))
	var away:=Vector3(point.x,0.,point.y).normalized()
	var extent:=profile.extent
	var progress:=float(n)/Seam.LENGTH
	var rise:=clampf(b.camera.size*.010,.145,.34)*(.18+.74*progress+.12*kick(b))
	# Slightly tilt the loosened side. Pivot around the mesh, including the
	# full-height PC which was authored relative to its base, not its panel.
	var angle:=rise*(1.-progress*.70)/extent.length()
	var pivot:=_lid.mesh.get_aabb().get_center()
	var tilt:=Basis(away.cross(Vector3.UP),angle)
	var basis:=tilt*_base.basis
	_lid.transform=Transform3D(basis,_base*pivot+Vector3.UP*rise-basis*pivot)

func draw(b,profile:Profile,aim:int,slipped:bool):
	var pen:Control=b.pointer
	var n:=Seam.span(b.r)
	var a:=Seam.start(b.r)
	var scale:=clampf(minf(profile.bounds.size.x,profile.bounds.size.y)/178.,.65,1.)
	var line:=profile.points
	pen.draw_polyline(line,Color("102327de"),4.15*scale,true)
	pen.draw_polyline(line,Color("ffe0a3ee"),1.50*scale,true)
	if n:
		var free:=profile.line(a,n)
		pen.draw_polyline(free,Color("081316e9"),5.8*scale,true)
		pen.draw_polyline(free,MINT,2.5*scale,true)
		for end in [a,Seam.end(b.r)]:
			var anchor:=profile.point(end)
			pen.draw_circle(anchor,6.3*scale,INK,true,-1.,true)
			pen.draw_circle(anchor,4.3*scale,GOLD,true,-1.,true)
			pen.draw_circle(anchor,2.*scale,INK,true,-1.,true)
	for at in profile.clips:
		var p:=profile.point(at)
		if not Seam.contains(b.r,at):
			var normal:=profile.outward(at)
			var side:=normal.orthogonal()*4.55*scale
			pen.draw_line(p-side,p+side,INK,7.*scale,true)
			pen.draw_line(p-side*.83,p+side*.83,GOLD,3.5*scale,true)
		elif _pop.has(at):
			var t:=clampf((b.marker_time-_pop[at])/.22,0.,1.)
			if t>=1.: _pop.erase(at)
			else:
				pen.draw_circle(p,scale*(6.+t*12.),Color(MINT,1.-t),false,1.9,true)
	if aim<0: return
	var tip:=profile.point(aim)
	if slipped:
		pen.draw_circle(tip,11.,INK,false,4.,true)
		pen.draw_circle(tip,11.,GOLD,false,2.,true)
		return
	if not b.seam_active():
		pen.draw_circle(tip,8.,INK,false,3.6,true)
		pen.draw_circle(tip,8.,CREAM,false,1.8,true)
	else:
		pen.draw_circle(tip,3.5,INK,true,-1.,true)
		pen.draw_circle(tip,2.2,CREAM,true,-1.,true)

static func panel(b) -> MeshInstance3D:
	if b.model.models.has("cover"): return b.model.models.cover
	if b.model.models.has("rear"): return b.model.models.rear.get_child(0)
	return null

static func carry(b,id:String,source:Transform3D):
	var node:=panel(b)
	if not node: return
	var seated:=node.global_transform
	var closed:=source if id=="rear" else seated
	var parked:=seated if id=="rear" else source
	var start:=0. if id=="rear" else 1.
	node.global_transform=source
	var anim:=node.create_tween()
	anim.tween_method(_place.bind(node,closed,parked,node.mesh.get_aabb()),start,1.-start,.54 if b.wide else .49)

static func _place(t:float,node:MeshInstance3D,closed:Transform3D,parked:Transform3D,box:AABB):
	if t<=0. or t>=1.:
		node.global_transform=closed if t<=0. else parked
		return
	# First clear the lip, roll the panel over the mat, then lower it onto
	# the support. Compensate the lowest edge of the turning rectangle.
	var pivot:=box.get_center()
	var half:=box.size*.5
	var a:=closed*pivot
	var z:=parked*pivot
	var center:=a.lerp(z,smoothstep(.04,.79,t))
	var rot:=closed.basis.slerp(parked.basis,smoothstep(.10,.77,t))
	var foot_a:=(closed.basis.transposed().y).abs().dot(half)
	var foot_z:=(parked.basis.transposed().y).abs().dot(half)
	var foot:=(rot.transposed().y).abs().dot(half)
	center.y=lerpf(a.y-foot_a,z.y-foot_z,smoothstep(.70,1.,t))+foot+sin(PI*t)*1.72
	node.global_transform=Transform3D(rot,center-rot*pivot)
