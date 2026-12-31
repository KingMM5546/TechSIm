extends TextureRect
## Orthographic close-ups of the four original garage meshes. Positions are
## metres in their original authoring frames. Only these view instances move.
const DOM:=Vector2(730,630)
const FAN_CENTER:=Vector3(.053,.209,.179)
const CRT_SOURCE:="""
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec2 trim;
uniform float clock;
uniform bool still;
float border(vec2 p,vec2 b,float r){
	vec2 d=abs(p)-b+vec2(r);
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-r;
}
float stripe(float x,float w){return 1.0-smoothstep(w,w+.004,abs(x));}
void fragment(){
	vec2 uv=UV-.5;
	vec2 a=uv*vec2(1.54,1.);
	float edge=border(a,vec2(.766,.496),.139);
	if(edge>0.)discard;
	vec2 raster=uv*(1.+.077*dot(uv,uv));
	float z=still ? .0 : clock;
	raster.x+=trim.x*.061*(uv.y+.11)+.006*trim.x*sin(uv.y*4.+z*1.29);
	raster.y+=trim.y*.041+(still ? .0 : z*trim.y*.047);
	vec2 p=(fract(raster+.5)-.5)*vec2(1.54,1.);
	float lines=max(stripe(fract(p.x*8.+.5)-.5,.012),stripe(fract(p.y*8.+.5)-.5,.017));
	float scope=max(stripe(length(p)-.332,.006),stripe(length(p)-.3,.002));
	float cross=max(stripe(p.y,.004),stripe(p.x,.003));
	float frame=stripe(border(p,vec2(.69,.44),.085),.0036);
	float t=min(step(abs(p.x),.042)*step(-.072,p.y),step(p.y,.17));
	t=max(t,step(abs(p.x),.161)*step(-.15,p.y)*step(p.y,-.068));
	float luma=.23*lines+.9*scope+.93*t+.76*frame+.34*cross;
	float bars=step(abs(p.y),.22)*step(.413,abs(p.x))*step(abs(p.x),.595);
	luma+=bars*(floor((p.y+.25)*18.)/9.+.1)*step(.09,fract(p.y*18.));
	luma*=1.-smoothstep(.0,.025,edge+.024);
	vec3 green=vec3(.52,1.,.74);
	vec3 glow=green*exp(-8.*dot(p,p))*.13+vec3(.027,.085,.075);
	float phosphor=.87+.13*cos(UV.y*119.*6.283185);
	vec3 col=glow+green*min(1.,luma)*phosphor;
	col+=vec3(.1,.17,.15)*exp(-15.*dot(a+vec2(.41,.32),a+vec2(.41,.32)));
	ALBEDO=col*(.64+.36*smoothstep(.0,.047,-edge));
}
"""
var stage:SubViewport
var item:MeshInstance3D
var rotor:Node3D
var crt:ShaderMaterial
var frame:=Transform3D.IDENTITY
var origin:=Vector2.ZERO
var density:=1000.
var source_mesh:Mesh
var blade_count:=0
var housing_count:=0
var mesh_count:=0

func _lamp(dir:Vector3,hex:String,energy:float,shadow:=false):
	var lamp:=DirectionalLight3D.new()
	stage.add_child(lamp)
	lamp.light_color=Color(hex)
	lamp.rotation_degrees=dir
	lamp.light_energy=energy
	lamp.shadow_enabled=shadow
	lamp.directional_shadow_max_distance=3.2
	lamp.shadow_bias=.027
	lamp.shadow_normal_bias=.84

func setup(mesh:Mesh,id:String):
	source_mesh=mesh
	var support:=Transform3D.IDENTITY
	var view:=Basis.IDENTITY
	var center:=Vector3.ZERO
	match id:
		"compact":
			center=Vector3(.0,.197,.19)
			origin=Vector2(232,312)
			density=934.
			view=Basis(Vector3.RIGHT,.201)*Basis(Vector3.UP,-.096)
		"pocket":
			support=Transform3D(Basis(Vector3.RIGHT,-.288),Vector3(0,.161,.024))
			origin=Vector2(205,317)
			density=1462.
			view=Basis(Vector3.RIGHT,.038)*Basis(Vector3.UP,-.055)
		"circuit":
			support=Transform3D(Basis(Vector3.RIGHT,-.286),Vector3(0,.179,.034))
			origin=Vector2(372,321)
			density=1140.
			view=Basis(Vector3.RIGHT,.051)*Basis(Vector3.UP,-.046)
		"fan":
			center=Vector3(.0,.187,.16)
			origin=Vector2(238,257)
			density=916.
			view=Basis(Vector3.RIGHT,.099)*Basis(Vector3.UP,-.085)
	var offset:=Vector3(origin.x-DOM.x*.5,DOM.y*.5-origin.y,0)/density
	frame=Transform3D(view,offset-view*center)
	mouse_filter=MOUSE_FILTER_IGNORE
	expand_mode=EXPAND_IGNORE_SIZE
	size=DOM
	stage=SubViewport.new()
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.size=Vector2i(DOM*1.5)
	stage.msaa_3d=Viewport.MSAA_2X
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(stage)
	texture=stage.get_texture()
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=DOM.y/density
	cam.position=Vector3(0,0,2)
	cam.near=.04
	cam.far=5.
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	var ivory:=id in ["compact","pocket"]
	env.ambient_light_energy=.32 if ivory else .42
	env.ambient_light_color=Color("daefe8")
	cam.environment=env
	_lamp(Vector3(-42,37,0),"ffeccc",.41 if ivory else .58,true)
	_lamp(Vector3(-13,-46,0),"c7dfff",.16 if ivory else .28)
	_lamp(Vector3(-37,-169,0),"ffcc92",.27 if ivory else .51)
	item=MeshInstance3D.new()
	stage.add_child(item)
	item.transform=frame*support.affine_inverse()
	if id=="fan":_split_housing()
	else:item.mesh=mesh
	if id=="compact":_display()

# The clip points and LCD are drawn at their positions on the real mesh.
func project(x:float,y:float,z:float)->Vector2:
	var p:Vector3=frame*Vector3(x,y,z)
	return DOM*.5+Vector2(p.x,-p.y)*density

func _display():
	var screen:=MeshInstance3D.new()
	item.add_child(screen)
	screen.position=Vector3(-.022,.231,.232)
	var quad:=QuadMesh.new()
	quad.size=Vector2(.313,.203)
	screen.mesh=quad
	var shader:=Shader.new()
	shader.code=CRT_SOURCE
	crt=ShaderMaterial.new()
	crt.shader=shader
	screen.material_override=crt
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light:=OmniLight3D.new()
	item.add_child(light)
	light.position=Vector3(-.022,.173,.302)
	light.light_energy=.27
	light.light_color=Color("6ebc94")
	light.omni_range=.237

# Separate only the seven brass vanes. Keep their material, tangent frame,
# vertex colors and UVs unchanged. No mutations touch the garage's resource.
func _split_housing():
	var still:=ArrayMesh.new()
	var moving:=ArrayMesh.new()
	for s in source_mesh.get_surface_count():
		var arrays=source_mesh.surface_get_arrays(s)
		var mat=source_mesh.surface_get_material(s)
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var body:=PackedInt32Array()
		var blades:=PackedInt32Array()
		for i in range(0,indices.size(),3):
			var p:Vector3=(verts[indices[i]]+verts[indices[i+1]]+verts[indices[i+2]])/3.-FAN_CENTER
			var blade:bool=mat.resource_name=="metal" and absf(p.z)<.0048 and Vector2(p.x,p.y).length()<.106
			if blade:
				blades.append(indices[i])
				blades.append(indices[i+1])
				blades.append(indices[i+2])
			else:
				body.append(indices[i])
				body.append(indices[i+1])
				body.append(indices[i+2])
		mesh_count+=indices.size()
		blade_count+=blades.size()
		housing_count+=body.size()
		if not body.is_empty():
			arrays[Mesh.ARRAY_INDEX]=body
			still.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			still.surface_set_material(still.get_surface_count()-1,mat)
		if not blades.is_empty():
			arrays[Mesh.ARRAY_INDEX]=blades
			moving.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			moving.surface_set_material(moving.get_surface_count()-1,mat)
	item.mesh=still
	rotor=Node3D.new()
	item.add_child(rotor)
	rotor.position=FAN_CENTER
	var vent:=MeshInstance3D.new()
	rotor.add_child(vent)
	vent.mesh=moving
	vent.position=-FAN_CENTER

func update_visual(sim,still:bool):
	if crt:
		crt.set_shader_parameter("trim",Vector2(sim.error(0),sim.error(1)))
		crt.set_shader_parameter("still",still)
		crt.set_shader_parameter("clock",sim.age)
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	if rotor:
		rotor.rotation.z=0. if still else -sim.phase
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
