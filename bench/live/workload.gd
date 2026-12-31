extends RefCounted
## A small, real 3D stress scene on the PCIe fixture's return monitor.
## Frame cadence is intentionally trace-driven. It is the simulated card's
## output and never claims to be a benchmark of the player's actual GPU.
const RES:=Vector2i(316,302)
const SEGMENTS:=168
const SIDES:=12
static var rotor:Mesh
static var test_pattern:Shader
var surface:SubViewport
var camera:Camera3D
var target:MeshInstance3D
var sample:ShaderMaterial
var _last_frame:=-1
var _mode:=-1
var _angle:=0.

func setup(parent:Node):
	surface=SubViewport.new()
	surface.own_world_3d=true
	surface.msaa_3d=Viewport.MSAA_2X
	surface.size=RES
	surface.gui_disable_input=true
	surface.render_target_update_mode=SubViewport.UPDATE_DISABLED
	parent.add_child(surface)
	camera=Camera3D.new()
	surface.add_child(camera)
	camera.fov=43.
	camera.position=Vector3(0.,0.,9.4)
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("122e35")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("c3e1dc")
	camera.environment.ambient_light_energy=.613
	_light(Vector3(-36.,-36.,0.),"ffdfa9",1.283)
	_light(Vector3(59.,47.,0.),"b2fbf7",1.481)
	_light(Vector3(-28.,139.,0.),"ff903b",2.28)
	if not rotor:rotor=_surface()
	if not test_pattern:
		test_pattern=Shader.new()
		test_pattern.code="""
shader_type spatial;
render_mode cull_disabled;
uniform bool tiles;
void fragment(){
	vec2 coord=UV*vec2(56.,12.);
	vec2 cell=fract(coord);
	float bit=mod(floor(coord.x)+floor(coord.y),2.);
	vec3 color=mix(vec3(.015,.244,.21),vec3(.91,.649,.23),bit);
	if (!tiles) {
		color=mix(vec3(.035,.27,.28),vec3(1.,.40,.113),step(.48,UV.y));
		color=mix(color,vec3(.028,.041,.038),1.-smoothstep(.0,.072,abs(UV.y-.5)));
		color=mix(color,vec3(.2,.89,.72),1.-smoothstep(.0,.018,abs(UV.y-.18)));
	} else {
		color*=.53+.47*smoothstep(.0,.055,min(cell.x,cell.y));
	}
	ALBEDO=color;
	METALLIC=tiles ? 0.12 : 0.52;
	ROUGHNESS=tiles ? 0.48 : 0.236;
}
"""
	sample=ShaderMaterial.new()
	sample.shader=test_pattern
	target=MeshInstance3D.new()
	target.mesh=rotor
	target.material_override=sample
	target.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.add_child(target)

func _light(rotation:Vector3,color:String,power:float):
	var light:=DirectionalLight3D.new()
	surface.add_child(light)
	light.rotation_degrees=rotation
	light.light_color=Color(color)
	light.light_energy=power

static func _curve(t:float)->Vector3:
	var a:=2.*t
	var r:=1.873+.682*cos(t*3.)
	return Vector3(r*cos(a),r*sin(a),.877*sin(3.*t))

static func _surface()->ArrayMesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS+1:
		var t:=i*TAU/SEGMENTS
		var center:=_curve(t)
		var tangent:=(_curve(t+.001)-_curve(t-.001)).normalized()
		var normal:=tangent.cross(Vector3.BACK).normalized()
		var up:=normal.cross(tangent)
		for j in SIDES+1:
			var a:=j*TAU/SIDES
			var n:=normal*cos(a)+up*sin(a)
			mesh.set_uv(Vector2(float(i)/SEGMENTS,float(j)/SIDES))
			mesh.set_normal(n)
			mesh.add_vertex(center+n*.473)
			if not i or not j:continue
			var s:=SIDES+1
			var id:=i*s+j
			for index in [id-s-1,id-1,id,id-s-1,id,id-s]:mesh.add_index(index)
	return mesh.commit()

func update(dt:float,preset:int,frames:int,paused:bool):
	if preset<=0 or frames<=0:return
	if preset!=_mode:
		_mode=preset
		_last_frame=-1
		sample.set_shader_parameter("tiles",preset==2)
	if not paused:_angle+=dt
	var index:=floori(_angle*frames)
	if index==_last_frame:return
	_last_frame=index
	var phase:=float(index)/frames
	target.rotation=Vector3(.52+.48*sin(phase),.397*cos(.65*phase),.27+phase*.821)
	surface.render_target_update_mode=SubViewport.UPDATE_ONCE
