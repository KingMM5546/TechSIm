extends Node3D
## The tip is also the hit point, independent of viewport size and zoom.
const Furniture=preload("res://bench/furniture.gd")
const LENGTH_PX={"driver":19.6,"pick":20.9,"tweezers":17.7,"meter":17.8,
	"paste":18.6,"swab":16.4,"tape":17.2,"ribbon":14.7}
var key:="hand"
var grip:Node3D
var spin:=0.
var dip:=0.
var side:=-1.
var mesh:Node3D
var large:=false
var tween:Tween
var loaded:Node3D
var powered:=false
var reduced:=false
var _blade_axis:=Vector3.ZERO
var _release:=0.
static var _steel:StandardMaterial3D

# Lift the ground faces against the black shaft and dark boards. Override
# only the held mesh instance. The archive is shared with the drawer and shop.
func _jaws(item:MeshInstance3D):
	for i in item.mesh.get_surface_count():
		var mat:=item.mesh.surface_get_material(i) as StandardMaterial3D
		if not mat or mat.resource_name!="nickel":continue
		if not _steel:
			_steel=mat.duplicate() as StandardMaterial3D
			_steel.albedo_color=Color("d2d8dd")
			_steel.metallic=.615
			_steel.roughness=.322
		item.set_surface_override_material(i,_steel)

func set_tool(id:String,motor:bool):
	if key==id and motor==powered: return
	key=id
	_release=0.
	_blade_axis=Vector3.ZERO
	powered=motor
	if is_instance_valid(grip): grip.free()
	loaded=null
	if tween and tween.is_valid(): tween.kill()
	dip=0.
	spin=0.
	visible=key!="hand"
	if not visible: return
	grip=Node3D.new()
	add_child(grip)
	mesh=Furniture.tool_mesh(id,motor)
	if id=="tweezers":_jaws(mesh as MeshInstance3D)
	grip.add_child(mesh)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not reduced:
		tween=create_tween()
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(self,"dip",0.,.139).from(1.7)

func set_screw(screw:Mesh):
	if is_instance_valid(loaded): loaded.free()
	if not screw or key!="driver": return
	var fastener:=MeshInstance3D.new()
	loaded=fastener
	loaded.mesh=screw
	grip.add_child(loaded)
	loaded.position=Vector3(0,0,-.108)
	loaded.rotation.x=PI*.5
	loaded.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loaded.scale=Vector3.ONE*1.56

func dial_turn(start:float,angle:float):
	if reduced or key!="driver": return
	if tween and tween.is_valid(): tween.kill()
	dip=-.12
	spin=start-angle

func stop_turn():
	if reduced or key!="driver": return
	dip=0.
	spin=fposmod(spin,TAU)

func strike(out:bool):
	if reduced or key=="hand": return
	if tween and tween.is_valid(): tween.kill()
	tween=create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self,"dip",-.29,.045)
	if key=="driver":
		var sweep:float=PI*(5.9 if powered else .89)*(1 if out else -1)
		tween.parallel().tween_property(self,"spin",spin+sweep,.183 if powered else .218)
	tween.tween_property(self,"dip",0.,.139)

func follow(camera:Camera3D,cursor:Vector2,show_tool:bool,pressed:bool,microscope:=false):
	visible=show_tool and key!="hand" and camera.get_viewport().get_visible_rect().has_point(cursor)
	if not visible: return
	var depth:=camera.size*.262+.156
	var left:=cursor.x>1068
	var tip:=camera.project_position(cursor,depth)
	# A low wrist angle keeps the bit and tweezers visible over small sockets.
	var direction:=Vector3(-.685 if left else .685,-.824,.811 if key=="driver" else .391).normalized()
	if key=="pick":
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _release>0.: direction=direction.slerp(_blade_axis,_release)
	var across:=direction.cross(Vector3.BACK).normalized()*-1.
	var up:=direction.cross(across)
	var rotation_offset:=dip+(-.194 if pressed else 0.)
	var size_px:float=LENGTH_PX.get(key,16.)
	# Enlarge the steel arms with the scope, preserving a clear line of
	# sight to the socket and keeping the point of action at the cursor.
	var jaws:=microscope and key=="tweezers"
	if jaws:size_px*=clampf(8.86/camera.size,1.53,1.94)
	var s:=camera.size*size_px/720.
	global_transform=Transform3D(camera.global_basis*Basis(across,up,direction).scaled(Vector3.ONE*s),tip)
	grip.position.z=0. if jaws else rotation_offset
	grip.rotation.x=rotation_offset*.27 if jaws and not reduced else 0.
	grip.rotation.z=spin
	if is_instance_valid(loaded):
		# A carried short, medium or long screw meets the same exact cursor.
		grip.position.z-=loaded.position.z+loaded.mesh.get_aabb().position.y*loaded.scale.y

func withdraw():
	if reduced or key!="pick" or _blade_axis==Vector3.ZERO: return
	if tween and tween.is_valid(): tween.kill()
	_release=1.
	tween=create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self,"dip",.57,.09)
	tween.parallel().tween_property(self,"_release",0.,.205)
	tween.tween_property(self,"dip",0.,.115)

func follow_seam(camera:Camera3D,tip:Vector2,outward:Vector2,edge:Vector3,inserted:bool,pop:float):
	if key!="pick" or not is_instance_valid(grip): return
	var frame:=camera.get_viewport().get_visible_rect()
	visible=frame.has_point(tip)
	if not visible: return
	# Lift the wrist slightly toward the lens along a near screen boundary.
	# This leaves the seated blade visible even at the top of a tall shell.
	var room:=132.
	for i in 2:
		if absf(outward[i])<.001: continue
		var bound:=frame.end[i] if outward[i]>0. else frame.position[i]
		room=minf(room,(bound-tip[i])/outward[i]-9.)
	var lift:=sqrt(maxf(0.,pow(130./maxf(57.,room),2.)-1.))
	var basis:=camera.global_basis
	var pitch:=(.17+outward.y*basis.y.y)/maxf(.35,basis.z.y)
	var axis:=Vector3(outward.x,-outward.y,maxf(lift,maxf(.10,pitch))+pop*.135).normalized()
	_blade_axis=axis
	var across:=-axis.cross(Vector3.BACK).normalized()
	var face:=axis.cross(across)
	var scale_factor:=camera.size*20.9/720.
	# Keep the blade at the actual depth of the shell so it can slip under
	# the rolled lip and cast its own shadow onto the bench and housing.
	var depth:=-camera.to_local(edge).z-(.055 if inserted else .235)
	var contact:=camera.project_position(tip,depth)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	global_transform=Transform3D(camera.global_basis*Basis(across,face,axis).scaled(Vector3.ONE*scale_factor),contact)
	grip.rotation.z=0.
	grip.position.z=(-.39+pop*.117) if inserted else .095
