## Both sides of a residential street, all in three dimensions. The positions
## are relative to the driveway, in metres, with the road running along X.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const CEDAR := preload("res://garage/fittings/Cedar.scn")
const ROWAN := preload("res://garage/fittings/Rowan.scn")
const WILLOW := preload("res://garage/fittings/Willow.scn")
const HONEY := preload("res://garage/fittings/Honey.scn")
const VERGES := preload("res://garage/fittings/Verges.scn")
const HORIZON := preload("res://garage/horizon.gdshader")
const LOT := 10.4
const FRONT := -22.486
const APERTURE := 3.205
const JAMB := .239
var houses := []
var dome: MeshInstance3D
var _bounds: Array[AABB] = []
var _parts: Array[MeshInstance3D] = []
var _eye := Vector3.INF


func _piece(key: String, x: float, z: float, yaw := 0., size := 1., source := VERGES) -> MeshInstance3D:
	var item := Pieces.attach(self,key,Vector3(x,0,z),source)
	item.rotation.y = yaw
	item.scale = Vector3.ONE*size
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bounds.append(item.transform*item.get_aabb())
	_parts.append(item)
	return item


func _home(design: PackedScene, x: float, z: float, yaw := 0.) -> void:
	var item := _piece("Residence",x,z,yaw,1.,design)
	item.name = "No_"+str(12+houses.size())
	item.set_meta("facade",design.resource_path.get_file().get_basename())
	houses.append(item)


func setup() -> void:
	name = "Pine Street"
	_sky()
	# Alternating side lots keep the street in frame even at the door jambs.
	var homes := [WILLOW,HONEY,CEDAR,ROWAN,WILLOW,CEDAR]
	for i in homes.size():
		var x := (float(i)-2.5)*LOT+.32
		_home(homes[i],x,FRONT)
		var tree := "Elm" if i%2==1 else "Alder"
		var tree_x := x+.438*LOT
		_piece(tree,tree_x,-17.542,i*1.95,.989 if i!=2 else 1.131)
		_piece("Birch",x-3.57,-21.035,i*.883,.853)
		_piece("Hedge",x,-26.212,0.,1.437)
		if i in [1,4]:
			_piece("Post",x-2.711,-15.69)
	for i in [-2,-1,0,1,2]:
		_piece("Hills",i*14.1,-31.94)
	for side in [-1.,1.]:
		_piece("Fence",side*6.879,-2.614,-side*PI*.5)
		_piece("Hedge",side*6.427,-2.984,-side*PI*.5)
		_home(ROWAN if side>0 else WILLOW,side*12.564,1.997,PI)
		_home(HONEY if side>0 else CEDAR,side*22.964,1.997,PI)
		_piece("Elm",side*7.982,-2.729,2.354*side,1.036)
		_piece("Birch",side*12.719,-6.298,.318*side,1.13)
		_piece("Alder",side*18.143,-5.116,.478*side,1.151)
		_piece("Elm",side*24.117,-6.062,1.54*side,.975)
		_piece("Fence",side*17.862,-6.596)
		_piece("Hedge",side*26.289,-6.155)
		_piece("Post",side*14.617,-6.846)
		_piece("Turn",side*33.47,-11.9,-side*PI*.5)
		_piece("Hills",side*35.371,-11.978,-side*PI*.5)
		_piece("Hills",side*30.786,-1.681,-side*PI*.5)
		_piece("Elm",side*31.818,-7.528,1.981*side,1.357)
		_piece("Alder",side*32.69,-13.607,.527*side,1.304)


func _process(_dt: float) -> void:
	# Frustum tests alone cannot see the garage walls. At each camera position
	# project the two west jambs across the neighborhood. Exclude only complete
	# props behind one side wall. Keep the full skyline through either window.
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var eye := to_local(camera.global_position)
	if _eye.distance_squared_to(eye)<.0009: return
	_eye = eye
	var z := maxf(eye.z-JAMB,.002)
	var left := (-APERTURE-eye.x)/z
	var right := (APERTURE-eye.x)/z
	for i in _bounds.size():
		var bounds := _bounds[i]
		var rear := eye.z-bounds.position.z
		var front := eye.z-bounds.end.z
		var l := eye.x+minf(left*rear,left*front)
		var r := eye.x+maxf(right*rear,right*front)
		var show := eye.z<=JAMB or (l<=bounds.end.x and r>=bounds.position.x)
		if show!=_parts[i].visible: _parts[i].visible = show


func _sky() -> void:
	dome = MeshInstance3D.new()
	add_child(dome)
	dome.name = "Afternoon sky"
	var sphere := SphereMesh.new()
	sphere.radius = 49.
	sphere.height = 98.
	sphere.radial_segments = 38
	sphere.rings = 24
	var material := ShaderMaterial.new()
	material.shader = HORIZON
	sphere.material = material
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.position.z = 4.
