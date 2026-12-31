extends RefCounted
## The shop clock, including time skipped at the counter, drives both the
## driveway and the room. The workbench camera has independent color and light.
const Glow=preload("res://garage/window_light.gdshader")
const Styles=["Cedar","Rowan","Willow","Honey"]
const SPACING=[2.427,2.626,2.357,2.635]
const CLOUDS=[.0,.18,.70,.15,.0,.43,.08]
var sky:ShaderMaterial
var sun:DirectionalLight3D
var env:Environment
var ambient:OmniLight3D
var outdoor:Array[StandardMaterial3D]=[]
var panes:=[]
var day:=1
var tier:=0
var minute:=540.
var desired:=540.
var motion:=true
var elapsed:=0.
var ticks:=0.
var _seen:=false

# These immovable tools are fine enough to see at arm’s length. Keep their
# colour pass untouched. Only draw their shadow if a ray from some part of
# their bounds can fit through the 3.12 m door. No people or carried props.
var _tools:Array[MeshInstance3D]=[]
var _corners:=PackedVector3Array()

func _cache_desk(roots:Array[Node3D]):
	for holder in roots:
		var children:=holder.find_children("*","MeshInstance3D",true,false)
		if holder is MeshInstance3D:children.append(holder)
		for tool:MeshInstance3D in children:
			if tool.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:continue
			var bounds:AABB=tool.global_transform*tool.get_aabb()
			if bounds.position.x<=-5.5:continue
			_tools.append(tool)
			_corners.append(bounds.position+Vector3(5.5,0.,0.))

func _desk_shadows(descent:float,cross:float):
	for i in _tools.size():
		var lo:=_corners[i]
		# Lower bounds of the projection at x = -5.5. Leave at least
		# 16 cm extra for filtering and the directional shadow bias.
		var covered:=lo.y+lo.x*descent>3.28 or lo.z+lo.x*cross>3.32
		var mode:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if covered else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if _tools[i].cast_shadow!=mode:_tools[i].cast_shadow=mode

func setup(room,environment:Environment,tools:Array[Node3D]=[]):
	_cache_desk(tools)
	var block=room._street.block
	sky=block.dome.mesh.material
	sun=room.get_node("West sun")
	env=environment
	for lamp in room.get_children():
		if lamp is OmniLight3D and lamp.position.is_equal_approx(Vector3(-3.68,2.37,-.295)):
			ambient=lamp
	# These meshes already include a daytime bake. Create local material
	# instances so dusk can reach them without tinting another viewport.
	var adjusted:={}
	for item in block._parts:
		for i in item.mesh.get_surface_count():
			var original=item.get_active_material(i)
			if not original is StandardMaterial3D or original.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:continue
			if not adjusted.has(original):
				var local:StandardMaterial3D=original.duplicate()
				adjusted[original]=local
				outdoor.append(local)
			item.set_surface_override_material(i,adjusted[original])
	for i in block.houses.size():
		var house=block.houses[i]
		var style:int=Styles.find(house.get_meta("facade",""))
		if style<0:continue
		for side in [-1,1]:
			var pane:=MeshInstance3D.new()
			var face:=QuadMesh.new()
			face.size=Vector2(1.636 if style in [0,1] else 1.097,1.476)
			pane.mesh=face
			pane.name="LamplightLeft" if side<0 else "LamplightRight"
			pane.position=Vector3(side*SPACING[style],2.188,.165)
			pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var material:=ShaderMaterial.new()
			material.shader=Glow
			material.set_shader_parameter("arrangement",float((i*7+side*3+12)%11)/10.)
			pane.material_override=material
			house.add_child(pane)
			panes.append([pane,material,i*2+(1 if side>0 else 0)])
	_paint()

func set_motion(active:bool):
	motion=active
	if not active and env:
		minute=desired
		_paint()

func zone(today:int,upgrade:int):
	if today!=day:
		day=today
		elapsed=0.
		_seen=false
	tier=upgrade
	if env:_paint()

func clock(at:float):
	desired=clampf(at,525.,1080.)
	if not env:return
	if not _seen or not motion or desired<minute:
		minute=desired
		if not _seen:sky.set_shader_parameter("travel",float((day-1)%9)*3.57)
		_seen=true
		_paint()

func advance(dt:float):
	if not env or not motion:return
	elapsed+=dt
	ticks+=dt
	if ticks>.066:
		ticks=0.
		sky.set_shader_parameter("travel",fmod(float((day-1)%9)*3.57+elapsed*.016,8192.))
	if minute==desired:return
	var rate:=maxf(.48,absf(desired-minute)*2.58)
	minute=move_toward(minute,desired,dt*rate)
	if absf(minute-desired)<.018:minute=desired
	_paint()

func _paint():
	var bright:=smoothstep(549.,731.,minute)
	var amber:=smoothstep(781.,991.,minute)
	var blue:=smoothstep(929.,1080.,minute)
	var veil:float=CLOUDS[(day-1)%7]
	var early:=Color("ffdeb0") if tier<3 else Color("e3ebe8")
	var white:=Color("fff0d8") if tier<3 else Color("f4f8fa")
	var tone:=early.lerp(white,bright).lerp(Color("ffb065"),amber).lerp(Color("ff9b69"),blue)
	sun.light_color=tone.lerp(Color("f1f3f8"),veil*.4)
	sun.light_energy=.648*(1.+.112*bright-.114*amber-.555*blue)*(1.-veil*.35)
	var descent:=.423+.257*bright-.376*amber-.097*blue
	var cross:=.506-.205*bright-.133*amber
	sun.basis=Basis.looking_at(Vector3(1.,-descent,-cross))
	_desk_shadows(descent,cross)
	env.ambient_light_color=Color("f2dfcb").lerp(Color("efeddf"),bright).lerp(Color("ebd3c9"),amber).lerp(Color("adc2ef"),blue)
	env.ambient_light_energy=.516+.027*bright-.054*amber-.083*blue+.044*veil
	env.fog_density=.0034+.0033*blue+.002*veil
	env.fog_light_color=Color("fff1e0").lerp(Color("e4f3ff"),bright).lerp(Color("ffcc99"),amber).lerp(Color("e3b1b5"),blue)
	if ambient:
		ambient.light_color=Color("ffe3b3").lerp(Color("f6f0d4"),bright).lerp(Color("ffcc8c"),amber).lerp(Color("ffbf82"),blue)
		ambient.light_energy=.825+.06*bright-.094*blue
	sky.set_shader_parameter("source",Vector3(-cross,descent,-1.))
	sky.set_shader_parameter("noon",bright)
	sky.set_shader_parameter("late",amber)
	sky.set_shader_parameter("dusk",blue)
	sky.set_shader_parameter("haze",veil)
	var tint:=Color.WHITE.lerp(Color("f5fbff"),bright).lerp(Color("f5d1ad"),amber).lerp(Color("8794ba"),blue)
	tint=tint.lerp(Color("dbdfeb"),veil*.52)
	for mat in outdoor:mat.albedo_color=Color(tint,mat.albedo_color.a)
	for window in panes:
		# Lights come on at different times and on different sides each day.
		var i:int=window[2]
		var start:=926.+float((i*41+day*27)%127)
		var gain:=smoothstep(start,start+24.,minute)
		window[0].visible=gain>.001
		window[1].set_shader_parameter("warmth",gain*(.65+.26*blue))
