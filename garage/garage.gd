## M01 garage. All geometry is a replaceable, metre-scale blockout.
extends Node3D

const GLASS = "82c6eb"
const OAK = "b36c36"
const DARK = "67402c"
const HONEY = "db9653"
const GOLD = "e9af51"
const SUN = "ffac1c"
const GLOW = "ffde86"
const INK = "232d33"
const GREEN = "204840"
const TEAL = "356257"
const PAPER = "ffedc1"
const CLAY = "a44024"
const SPEED = 3.5
const STATIONS = {
	"intake":Vector2(-4.47,-.94), "pickup":Vector2(-4.47,.94),
	"shelf":Vector2(-2.45,-3.70), "bench":Vector2(.64,-3.39),
	"phone":Vector2(3.07,-3.55), "sofa":Vector2(4.22,1.13)
}

# Half-extents of each usable face, for close-range interaction at either end.
const REACH = {
	"intake":Vector2(0,.85), "pickup":Vector2(0,.85),
	"shelf":Vector2(1.20,0), "bench":Vector2(1.38,0),
	"phone":Vector2(.46,0), "sofa":Vector2(0,1.31)
}

var camera: Camera3D
var body: CharacterBody3D
var sensitivity := 1.0
var _active := false
var _at: Node3D
var _materials := {}
var _shapes := []
var _clients: Node3D
var _bays := []
var _sign: Label3D
var _last := {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 776
	var ball := SphereMesh.new()
	ball.height = 1.0
	ball.radius = 0.5
	ball.radial_segments = 16
	ball.rings = 8
	var tube := CylinderMesh.new()
	tube.height = 1
	tube.top_radius = .5
	tube.bottom_radius = .5
	tube.radial_segments = 16
	var cone := tube.duplicate()
	cone.top_radius = .23
	_shapes = [BoxMesh.new(),ball,tube,cone,PrismMesh.new()]
	_room()
	_street()
	_service()
	_workwall()
	_rest()
	_lighting()
	body = CharacterBody3D.new()
	body.name = "Technician"
	add_child(body)
	body.position = Vector3(-1.2,.002,-1.48)
	body.rotation.y = 1.94
	var hit := CollisionShape3D.new()
	hit.shape = CapsuleShape3D.new()
	hit.shape.radius = .28
	hit.shape.height = 1.8
	body.add_child(hit)
	hit.position.y = .9
	camera = Camera3D.new()
	camera.name = "Garage"
	body.add_child(camera)
	camera.position.y = 1.63
	camera.rotation.x = -.145
	camera.fov = 65
	camera.near = .025
	camera.far = 62
	camera.current = true

func set_active(active: bool) -> void:
	_active = active
	if active:
		camera.current = true

func _can_move() -> bool:
	return _active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _can_move() and event is InputEventMouseMotion:
		body.rotation.y -= event.screen_relative.x * .0024 * sensitivity
		camera.rotation.x = clampf(camera.rotation.x - event.screen_relative.y * .0024 * sensitivity,-1.38,1.28)

func _physics_process(_delta: float) -> void:
	if not _can_move():
		return
	_walk(Vector2(
		float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))))

func _walk(axes: Vector2) -> void:
	body.velocity = body.basis * Vector3(axes.x,0,axes.y).limit_length() * SPEED
	body.velocity.y = -1
	body.move_and_slide()

func _offset(target: String) -> Vector2:
	return STATIONS[target] - Vector2(body.position.x,body.position.z)

func _bearing(offset: Vector2) -> float:
	var fwd := -body.basis.z
	return Vector2(fwd.x,fwd.z).angle_to(offset)

func station() -> String:
	var best := ""
	var score := INF
	for key in STATIONS:
		var offset := _offset(key)
		if offset.length_squared() > 4.0:
			continue
		var reach: Vector2 = REACH[key]
		var closest := offset - offset.clamp(-reach,reach)
		var angle := minf(absf(_bearing(offset)),absf(_bearing(closest)))
		var cost := offset.length() + angle * 1.6
		if angle <= deg_to_rad(50) and cost < score:
			score = cost
			best = key
	return best

func guidance(target: String) -> String:
	if not STATIONS.has(target):
		return ""
	var offset := _offset(target)
	var bearing := _bearing(offset)
	var turn := "Ahead"
	if absf(bearing) > .25:
		turn = "Right" if bearing > 0 else "Left"
	if absf(bearing) > 2.5:
		turn = "Turn around"
	return "%s  ·  %.1f m" % [turn, offset.length()]

func _group(x,y,z,yaw=0.0,parent=null) -> Node3D:
	var node := Node3D.new()
	if parent:
		parent.add_child(node)
	else:
		add_child(node)
	node.position = Vector3(x,y,z)
	node.rotation.y = yaw
	return node

func _b(x,y,z,w,h,d,color,shape=0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .72
		if color in [GOLD,SUN]:
			mat.metallic = .24
			mat.roughness = .36
		if color == GLASS:
			mat.emission_enabled = true
			mat.emission = Color("87c7e5")
			mat.emission_energy_multiplier = .51
		if color == GLOW:
			mat.emission_enabled = true
			mat.emission = Color(GLOW)
			mat.emission_energy_multiplier = 2.3
		_materials[color] = mat
	mesh.mesh = _shapes[shape]
	mesh.material_override = _materials[color]
	_at.add_child(mesh)
	mesh.position = Vector3(x,y,z)
	mesh.scale = Vector3(w,h,d)
	return mesh

func _solid(x,z,w,d,height=2.5,y=0.0) -> void:
	var block := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(w,height,d)
	_at.add_child(block)
	block.add_child(hit)
	block.position = Vector3(x,y+height*.5,z)

func _text(x,y,z,size_px,caption,color=PAPER) -> Label3D:
	var lbl := Label3D.new()
	_at.add_child(lbl)
	lbl.position = Vector3(x,y,z)
	lbl.text = caption
	lbl.font_size = 72
	lbl.pixel_size = size_px / 72.0
	lbl.modulate = Color(color)
	lbl.outline_size = 1
	lbl.outline_modulate = Color(color)
	lbl.double_sided = false
	return lbl

func _plaque(x,y,z,w,h,caption,bg=GREEN,fg=PAPER):
	_b(x,y,z,w,h,.055,GOLD)
	_b(x,y,z+.015,w-.036,h-.036,.046,bg)
	for i in [-1,1]:
		for j in [-1,1]:
			_b(x+i*(w*.5-.05),y+j*(h*.5-.05),z+.04,.023,.023,.013,GOLD,1)
	return _text(x,y,z+.042,minf((w-.19)/(caption.length()*.72),h*.63),caption,fg)

func _light(x,y,z,radius,energy,color="ffdb95"):
	var lamp := OmniLight3D.new()
	_at.add_child(lamp)
	lamp.position = Vector3(x,y,z)
	lamp.light_color = Color(color)
	lamp.light_energy = energy * .385
	lamp.omni_range = radius
	lamp.omni_attenuation = .92
	return lamp

func _lighting():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color("5194ca")
	gradient.sky_horizon_color = Color("acd7ef")
	gradient.ground_horizon_color = gradient.sky_horizon_color
	gradient.sun_angle_max = 2
	sky.sky_material = gradient
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8cee7")
	env.ambient_light_energy = .42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .79
	env.fog_enabled = true
	env.fog_density = .0039
	env.fog_light_color = Color("dbeaff")
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.light_color = Color("ffdab0")
	sun.light_energy = .82
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 31
	sun.look_at(Vector3(1,-.47,-.48))
	_at = self
	_light(.3,2.97,-.75,5.9,2.51).shadow_enabled = true
	_light(3.75,2.45,-2.95,3.7,1.46)
	_light(-3.3,2.6,-2.3,4.6,1.65)
	_light(-3.4,2.35,1.56,4.6,1.5).shadow_enabled = true
	_light(-4.0,2.33,-.19,4,1.14,"ffeddc")
	_light(-6.81,2.92,0,6.3,1.72,"9dcef1")
	_light(-4.86,1.79,-1.26,2.22,1.02,"ffd4a9")
	_window(-4.24,4.441,PI,1.76)
	_window(5.431,-2.43,-PI*.5,2.56)

func _room():
	_at = self
	_b(0,-.105,0,11,.2,9,"706455")
	_solid(0,0,11,9,.22,-.22)
	for x in range(-5,6):
		for z in range(-4,5):
			_b(x,-.04,z,.996,.08,.996,["a09381","9e9080","998c7a"][_rng.randi_range(0,2)])
	for side in [-1,1]:
		_at = _group(0,0,4.55*side,PI if side>0 else 0)
		_b(0,1.85,0,11,3.7,.1,"efd5ae")
		_solid(0,0,11,.1,3.7)
		_b(0,.62,.072,11,1.24,.055,GREEN)
		_b(0,1.25,.1,11,.06,.078,DARK)
		_b(0,.07,.1,11,.14,.078,DARK)
	_at = self
	_solid(5.55,0,.10,9,3.7)
	_b(5.55,1.85,0,.10,3.7,9,GREEN)
	_b(5.46,.07,0,.08,.14,9,DARK)
	_b(0,3.75,0,11,.10,9,"8b5a38")
	for i in range(-5,6):
		_b(i,3.58,0,.18,.24,9,DARK)
	for z in [-3,0,3]:
		_b(0,3.43,z,11,.2,.17,DARK)
	for i in [-1,1]:
		_b(-5.56,1.8,i*3.9,.12,3.6,1.2,"934f39")
		_b(-5.39,1.6,i*3.24,.26,3.2,.20,DARK)
		_b(-3.64,3.16,i*3.15,3.72,.074,.10,INK)
		_b(-3.76,3.2,i*1.53,3.5,.085,3.12,"b5946b")
	_solid(-5.55,0,.10,9,3.7)
	for x in [-5.4,-4.5,-3.6,-2.7,-1.99]:
		_b(x,3.115,0,.12,.08,6.24,"705842")
	for x in [-3.1,1.4]:
		for z in [-1.6,1.6]:
			_b(x,3.17,z,.027,.60,.027,INK,2)
			_b(x,2.91,z,.42,.18,.42,GREEN,3)
			_b(x,2.815,z,.4,.02,.4,GOLD,2)
			_b(x,2.76,z,.145,.17,.145,GLOW,1)
	_rug(-3.2,0,1.83,3.74)
	_rug(3.08,1.13,1.94,3.42)

func _rug(x,z,w,d):
	for i in range(5):
		_b(x,.002+i*.002,z,w-.093*i,.003,d-.093*i,[DARK,HONEY,"7c3229",GOLD,"903b2c"][i])
	for k in range(-2,3):
		_b(x,.013,z+.55*k,.34,.003,.34,"aa5c3c").rotation.y = PI*.25
		_b(x,.015,z+.55*k,.22,.003,.22,"6f3123").rotation.y = PI*.25

func _street():
	_at = _group(-5.5,0,0,PI*.5)
	_b(0,-.18,-17,60,.3,34,"85a556")
	_b(0,-.065,-3.7,6.6,.11,7.4,"cab596")
	_b(0,-.060,-10,55,.08,6,"69696b")
	for i in [-1,1]:
		_b(i*3.2,-.025,-3.4,.15,.05,6.8,PAPER)
		_b(0,-.035,-10+i*3.52,50,.07,1.2,"cabab0")
		_b(i*4.1,.4,-3.1,1.3,.91,6.2,"4d703b")
		for j in range(16):
			var xn: float = _rng.randf_range(3.29,3.62)*i
			var zn := -3.-j*.19
			_b(xn,.642,zn,.831,.959,.859,["63753b","819949","4c7641"][j%3],1)
			_b(xn-.135*i,1.038,zn,.159,.129,.14,[CLAY,SUN,PAPER,"f16e65"][j%4],1)
	for i in range(-2,3):
		var x := i*8
		_b(x,1.74,-17.5,6,3.5,6,["e9c69b","8ea8a5","dec292"][absi(i)])
		_b(x,4.018,-17.495,5.99,1.269,5.976,"e3ceb0",4)
		for side in [-1,1]:
			_b(x+side*1.555,4.011,-17.42,3.719,.223,6.85,"794335").rotation.z = -side*.42
			_b(x+side*1.554,3.857,-17.43,3.716,.137,6.86,PAPER).rotation.z = -side*.42
		_b(x,3.769,-14.41,.592,.575,.125,INK)
		_b(x+1.6,4.409,-18,.66,1.632,.74,CLAY)
		_b(x,1.19,-14.41,1.31,2.45,.21,GREEN)
		_b(x,1.8,-14.29,.84,.73,.04,GLASS)
		_b(x,.01,-13.52,1.62,.06,2,"ccc1b5")
		for sign_i in [-1,1]:
			var wx: float = x+sign_i*1.85
			_b(wx,1.85,-14.463,2.261,1.78,.18,GREEN)
			_b(wx,1.85,-14.42,1.76,1.8,.2,PAPER)
			_b(wx,1.85,-14.29,1.56,1.62,.10,"496d87")
			_b(wx,1.85,-14.21,.08,1.62,.11,PAPER)
			_b(wx,1.85,-14.21,1.56,.09,.11,PAPER)
			_b(wx,.4,-13.85,1.91,1.1,1.16,"71833b",1)
	for x in [-12,-7,-3.25,3.76,9,14]:
		var z := -13.0 if absf(x)>4 else -5.8
		_b(x,2.3,z,.46,4.7,.48,DARK,3)
		for i in range(9):
			_b(x+sin(i*2.)*1.75,5.76+cos(i*3.12)*.77,z+cos(i*2.)*1.75,3.1,3.1,3.3,["78933c","a0ad4a","54723b"][i%3],1)


func _service():
	_at = _group(-4.945,0,0,PI*.5)
	_solid(0,0,3.72,.95)
	_b(0,.49,0,3.63,.95,.84,GREEN)
	_occlusion(0,.007,0,4.32,1.42)
	_b(0,.075,0,3.66,.15,.9,INK)
	_b(0,.98,0,3.74,.105,.96,OAK)
	_b(0,1.031,0,3.68,.02,.91,HONEY)
	for i in [-1,1]:
		_b(i*.91,.55,.423,1.72,.68,.05,TEAL)
		_occlusion(i*.91,1.044,0,1.42,.69)
		_b(i*.91,1.049,0,1.06,.013,.58,GREEN)
		_b(i*.91,1.057,0,1.011,.006,.539,INK)
	for x in [-1.76,0,1.76]:
		_b(x,.47,.44,.08,.89,.052,DARK)
		for y in [.09,.85]:
			_b(x,y,.47,.12,.16,.03,GOLD)
			_b(x,y,.49,.027,.027,.012,DARK,1)
	_plaque(-.91,.565,.46,1.46,.407,"PICKUP",PAPER,GREEN)
	_plaque(.91,.565,.46,1.46,.407,"DROP-OFF",PAPER,CLAY)
	# Register, ticket printer, pen pot and brass bell.
	_occlusion(-1.51,1.047,0,.83,.701)
	_occlusion(-.18,1.047,0,.42,.562)
	_occlusion(.286,1.047,.26,.384,.268)
	_b(-1.51,1.12,0,.55,.15,.51,GREEN)
	_b(-1.51,1.294,0,.47,.26,.32,INK)
	_sign = _plaque(-1.51,1.301,.176,.522,.225,"OPEN",GREEN,"cbff9c")
	_sign.pixel_size = .091/72.
	_b(-.18,1.122,0,.29,.163,.32,PAPER)
	_b(-.18,1.206,.022,.23,.025,.049,INK)
	_b(-.18,1.265,-.017,.18,.15,.005,"fffbe8").rotation.x = -.38
	_b(.092,1.151,-.022,.135,.22,.135,GOLD,2)
	for i in range(5):
		_b(.09+.019*(i-2),1.29,-.018,.014,.244,.012,[CLAY,INK,SUN][i%3],2).rotation.z = (2-i)*.15
	_b(.286,1.076,.26,.237,.061,.237,INK,2)
	_b(.286,1.112,.26,.21,.145,.21,GOLD,1)
	_b(.286,1.197,.26,.043,.039,.043,INK,2)
	_b(.286,1.220,.26,.075,.022,.075,GOLD,2)
	_clients = _group(-5.79,0,0,PI*.5)
	_plant(-4.64,-3.32)
	_plant(-4.71,3.39)

func _plant(x,z):
	_at = _group(x,0,z)
	_solid(0,0,.85,.85)
	_occlusion(0,.006,0,1.024,1.024)
	_b(0,.325,0,.64,.63,.64,"b05931",2)
	_b(0,.57,0,.70,.13,.70,"d67f48",2)
	_b(0,.633,0,.571,.03,.57,DARK,2)
	for i in range(15):
		var a := i*2.4
		var h := .9+.12*(i%6)
		_b(.27*cos(a),h,.27*sin(a),.38,.95,.145,["43703b","6c8d3f","90a345"][i%3],1).rotation = Vector3(0,-a,-.83+.091*(i%6))
		if i == 0:
			_b(0,.872,0,.039,.499,.039,"6b792e",2)

func _controller(color):
	_b(0,0,0,.183,.066,.049,color,1)
	for s in [-1,1]:
		_b(s*.077,-.023,0,.055,.106,.061,color,1).rotation.z = s*.37
		_b(s*.046,.003,.026,.021,.021,.011,INK,1)
	_b(0,.002,.023,.038,.021,.009,INK)

const PEOPLE = {
	"Maya":["d45b39","ac643e","39231d"],
	"Eli":["427faa","d49261","502e1f"],
	"Jo":["eeab2b","85452d","261918"],
	"Sam":["697b62","f0b884","864931"],
	"Nina":["97578a","985031","302423"]
}

func _visitor(who: String,index: int,claim: int):
	var colors: Array = PEOPLE.get(who,PEOPLE.Maya)
	var jersey: String = colors[0]
	var skin: String = colors[1]
	var hair: String = colors[2]
	var side := 1 if claim < 0 else -1
	_at = _group(side*(.94+index*.43),0,-index*1.16,0,_clients)
	_at.name = who
	_b(0,.004,0,.65,.009,.39,"715f4d",2)
	for s in [-1,1]:
		_b(s*.109,.472,0,.193,.822,.222,INK,2)
		_b(s*.115,.08,.045,.195,.15,.322,DARK,1)
		_b(s*.115,.037,.045,.197,.039,.325,PAPER,2)
		_b(s*.263,1.156,.024,.166,.372,.187,jersey,1).rotation.x = -.37
		_b(s*.212,1.066,.19,.137,.348,.136,skin,1).rotation = Vector3(1.29,0,s*.36)
		_b(s*.119,1.134,.298,.102,.12,.116,skin,1)
	_b(0,1.082,0,.485,.536,.306,jersey,2)
	_b(0,1.312,0,.564,.184,.329,jersey,1)
	_b(0,1.39,0,.184,.203,.186,skin,2)
	_b(0,1.6,0,.406,.444,.371,skin,1)
	_b(0,1.689,-.051,.441,.386,.376,hair,1)
	_b(0,1.789,.048,.411,.179,.286,hair,1)
	for s in [-1,1]:
		_b(s*.201,1.58,0,.068,.087,.062,skin,1)
		_b(s*.079,1.607,.173,.031,.052,.021,hair,1)
		_b(s*.079-.005,1.615,.183,.007,.009,.005,PAPER,1)
		_b(s*.081,1.671,.165,.067,.012,.016,hair,1).rotation.z = s*-.13
		_b(s*.021,1.511,.171,.049,.009,.007,DARK,1).rotation.z = s*.27
	_b(0,1.561,.182,.038,.04,.032,skin,1)
	if who == "Maya" or who == "Sam":
		var cap := "204944" if who=="Maya" else CLAY
		_b(0,1.798,-.01,.461,.252,.461,cap,1)
		_b(0,1.734,.154,.446,.043,.338,cap,1)
		_b(0,1.81,.219,.072,.071,.01,GOLD,1)
	if who == "Jo" or who == "Nina":
		_b(0,1.87,-.154,.246,.24,.25,hair,1)
	if who == "Eli" or who == "Nina":
		for s in [-1,1]:
			for y in [1.56,1.66]:
				_b(s*.082,y,.199,.14,.013,.013,INK)
			for x in [.014,.15]:
				_b(s*x,1.61,.199,.013,.111,.013,INK)
		_b(0,1.621,.194,.033,.017,.022,INK)
	if claim >= 0:
		_b(0,1.158,.335,.234,.141,.013,PAPER)
		_text(0,1.158,.345,.06,"#%03d"%claim,INK)
	else:
		_at = _group(0,1.16,.337,0,_at)
		_controller(PAPER)

func sync(data: Dictionary) -> void:
	if data == _last:
		return
	if data.get("queue",[]) != _last.get("queue",null) or data.get("pickups",[]) != _last.get("pickups",null) or data.get("closed",false) != _last.get("closed",false):
		for child in _clients.get_children():
			child.free()
		_sign.text = "CLOSED" if data.get("closed",false) else "OPEN"
		if not data.get("closed",false):
			var queue: Array = data.get("queue",[])
			for i in range(queue.size()):
				_visitor(queue[i],i,-1)
		var pickups: Array = data.get("pickups",[])
		for i in range(pickups.size()):
			_visitor(pickups[i].name,i,int(pickups[i].id))
	var bays: Array = data.get("bays",[])
	for i in range(_bays.size()):
		var caption: String = bays[i] if i < bays.size() else ""
		_bays[i].label.text = "BAY 0%d"%(i+1) if caption.is_empty() else caption
		_bays[i].part.visible = not caption.is_empty()
	_last = data.duplicate(true)


func _cabinet(width,depth,height,color):
	_solid(0,0,width,depth)
	_occlusion(0,.007,0,width*1.25,depth*1.91)
	_b(0,height*.5-.01,0,width-.11,height-.04,depth-.08,color)
	_b(0,.065,.02,width-.073,.13,depth-.055,INK)
	_b(0,height,0,width,.081,depth,OAK)
	_b(0,height+.04,0,width-.025,.021,depth-.01,HONEY)
	for i in [-1,1]:
		_b(i*(width*.5-.101),height*.5,depth*.5-.025,.051,height-.1,.065,DARK)
	for i in range(3):
		var y: float = .12+(height-.19)*(i+.5)/3.0
		_b(0,y,depth*.5-.018,width-.28,(height-.19)/3.0-.016,.072,color)
		var handle_width: float = minf(.38,width*.21)
		_b(0,y,depth*.5+.025,handle_width+.045,.081,.032,DARK)
		_b(0,y,depth*.5+.051,handle_width,.053,.045,GOLD)

func _workwall():
	_at = _group(-2.45,0,-4.075)
	var shelf := _at
	_solid(0,0,2.59,.75)
	_occlusion(0,.008,0,3.27,1.47)
	_plaque(0,2.63,-.289,2.16,.37,"DEVICE SHELF")
	for i in [-1,1]:
		for j in [-1,1]:
			_b(1.22*i,1.18,.282*j,.072,2.36,.072,INK)
			_b(1.22*i,.065,.282*j,.087,.13,.087,GOLD)
	for i in range(5):
		var y := .16+i*.53
		_b(0,y,0,2.57,.072,.72,OAK)
		_b(0,y+.031,0,2.595,.021,.744,HONEY)
	for i in range(5):
		var x := (i%3-1)*.765
		var y := 1.295 if i<3 else .765
		_at = shelf
		_b(x,y,0,.68,.068,.545,INK)
		_b(x,y+.08,-.21,.65,.135,.036,TEAL)
		var label: Label3D = _plaque(x,y+.053,.299,.707,.189,"BAY 0%d"%(i+1),PAPER,GREEN)
		# Keep ticket names legible when replacing the short bay label.
		label.pixel_size = .08/72.
		_at = _group(x,y+.241,.066,0,shelf)
		_controller(PAPER)
		_b(0,-.129,0,.159,.159,.086,GOLD)
		_bays.append({"label":label,"part":_at})
		_at.visible = false
	_at = shelf
	for x in [-.8,0,.8]:
		for y in [.356,1.971]:
			var color := GREEN if x != 0 else DARK
			_b(x,y,0,.66,.298,.54,color)
			_b(x,y+.142,0,.69,.062,.56,color)
			_b(x,y,.279,.241,.109,.027,GOLD)
			_b(x,y,.295,.201,.071,.014,PAPER)
	for i in range(6):
		_b(.482+.106*i,.905,0,.10,.33+(i%3)*.054,.42,[CLAY,GREEN,INK][i%3])
		_b(.482+.106*i,.912,.221,.083,.044,.02,GOLD)

	_at = _group(.64,0,-3.9)
	_cabinet(3.15,1.015,.87,GREEN)
	_plaque(0,2.648,-.47,2.02,.369,"WORKBENCH")
	_b(0,1.836,-.47,2.95,1.142,.088,DARK)
	_b(0,1.834,-.423,2.863,1.045,.033,"a96a38")
	for i in range(16):
		var x := -.95+i*.148
		_b(x,2.092,-.366,.019,.38,.02,INK,2)
		_b(x,2.197,-.366,.069,.201,.072,[SUN,GREEN,CLAY,GREEN][i%4],2)
		_b(x,2.097,-.366,.072,.035,.07,GOLD,2)
	for i in range(9):
		_b(1.04,1.516,-.359,.201+.011*i,.028,.171,GREEN if i%2 else INK,2).position.y += .031*i
	for i in range(2):
		var x := -.83+i*.455
		_b(x,1.617,-.376,.395,.441,.012,PAPER).rotation.z = .035-i*.1
		_b(x,1.808,-.353,.073,.051,.024,GOLD)
		for j in range(4):
			_b(x,1.517+j*.056,-.356,.23+.024*(j%2),.006,.011,DARK)
	# Mat, empty staging tray, shelf hardware, meter and task lamp.
	_occlusion(0,.927,.043,2.161,.84)
	_occlusion(-1.297,.927,0,.514,.474)
	_occlusion(-.954,.927,.032,.38,.249)
	_occlusion(.79,.944,-.157,.51,.42)
	_occlusion(1.232,.927,.061,.473,.391)
	_b(0,.926,.083,1.65,.012,.76,GREEN)
	_b(0,.934,.083,1.548,.006,.695,TEAL)
	for i in range(4):
		_b(-.31+i*.125,.95,-.165,.117,.026,.10,PAPER)
		_b(-.31+i*.125,.964,-.165,.099,.008,.089,"998873")
	_b(-1.297,.971,0,.316,.098,.321,SUN,2)
	_b(-1.393,1.252,-.029,.045,.573,.045,SUN,2).rotation.z = .33
	_b(-1.206,1.652,-.028,.045,.664,.045,SUN,2).rotation.z = -1.081
	_b(-1.484,1.506,-.024,.091,.091,.09,INK,1)
	_b(-.879,1.656,-.016,.395,.258,.373,SUN,3).rotation.z = .43
	_b(-.821,1.53,-.016,.357,.025,.347,GLOW,2).rotation.z = .43
	_light(-.821,1.412,.012,1.54,1.19)
	_b(-.975,1.102,.074,.194,.364,.11,SUN).rotation.x = -.22
	_b(-.975,1.162,.126,.151,.114,.02,INK).rotation.x = -.22
	_b(-.975,1.022,.154,.114,.11,.028,INK,1)
	_b(.814,.942,-.157,.359,.046,.361,INK)
	_b(.822,1.168,-.225,.074,.482,.086,PAPER,2)
	_b(.82,1.399,-.148,.127,.101,.294,PAPER)
	_b(.82,1.413,-.001,.131,.24,.136,PAPER,2)
	_b(.82,1.597,.029,.091,.214,.091,INK,2).rotation.x = .365
	_b(.82,1.289,-.009,.079,.137,.084,INK,2)
	_b(1.252,.984,0,.299,.125,.262,INK)
	_b(1.279,1.165,.02,.094,.418,.106,DARK,2).rotation.z = -.52
	_b(1.342,1.261,.021,.085,.246,.087,OAK,2).rotation.z = -.52

	_at = _group(3.07,0,-3.982)
	_cabinet(1.24,.854,.775,CLAY)
	_plaque(0,1.922,-.395,1.14,.36,"SUPPLY",CLAY)
	_occlusion(0,.831,.071,.771,.641)
	_b(0,.918,.071,.493,.179,.421,SUN)
	_b(0,1.032,-.039,.542,.093,.133,GOLD,2)
	_b(0,1.079,-.034,.56,.081,.103,SUN)
	for i in [-1,1]:
		_b(i*.241,1.067,-.033,.136,.161,.194,SUN,1)
	for i in range(12):
		_b((i%3-1)*.068,1.012,.063+floori(i/3.)*.057,.055,.022,.038,INK)
	for i in range(15):
		_b(-.31+cos(i*.57)*.038,.746+absf(i-7)*.043,.158+(i-7)*.029,.047,.066,.047,SUN,1)
	_plant(4.72,-3.56)

func _rest():
	_at = _group(4.86,0,1.13,-PI*.5)
	_solid(0,0,2.991,1.28)
	_occlusion(0,.008,0,3.84,1.92)
	_occlusion(-.45,.605,.103,1.093,.817)
	_b(0,.223,0,2.955,.366,1.18,"8c3720")
	for side in [-1,1]:
		_b(side*.627,.467,.031,1.239,.263,1.037,"cd6231")
		_b(side*1.349,.537,0,.269,.591,1.184,"b74b26")
		_b(side*1.349,.826,0,.266,.166,1.164,"c5582a",1)
		_b(side*.62,.895,-.386,1.22,.714,.377,"be5026").rotation.x = -.173
		_b(side*1.345,.072,.432,.116,.144,.117,DARK)
	_b(.838,.887,-.027,.584,.548,.222,GOLD).rotation = Vector3(-.11,0,.31)
	# One placeholder puppy. A mug stays on the coffee cabinet.
	_b(-.473,.762,-.021,.707,.36,.396,HONEY,1)
	for i in [-1,1]:
		_b(-.457+i*.111,.665,.34,.123,.112,.211,PAPER,1)
		_b(-.457+i*.172,.829,.199,.123,.279,.152,DARK,1).rotation.z = i*.284
	_b(-.457,.843,.183,.395,.386,.331,HONEY,1)
	for i in [-1,1]:
		_b(-.457+i*.081,.865,.338,.066,.016,.025,INK,1)
	_b(-.457,.798,.324,.226,.148,.141,PAPER,1)
	_b(-.457,.839,.393,.083,.058,.048,INK,1)
	_b(0,2.174,-.481,.053,.398,.073,GOLD,2)
	_b(0,2.04,-.299,.51,.241,.509,GOLD,3)
	_b(0,1.919,-.299,.133,.155,.148,GLOW,1)
	_light(0,1.77,-.012,2.4,1.94)
	_plant(4.71,-1.165)
	_at = _group(3.81,0,4.04,PI)
	_cabinet(2.706,.826,1.168,GREEN)
	_plaque(0,2.161,-.312,1.68,.334,"COFFEE")
	_b(.668,1.521,0,.603,.608,.539,INK)
	_b(.668,1.691,.289,.576,.161,.119,GOLD)
	_b(.668,1.411,.381,.127,.168,.126,PAPER,2)
	_b(-.541,1.315,.153,.166,.188,.162,PAPER,2)
	_b(-.412,1.773,-.148,.272,.125,.271,GOLD,3)
	_b(-.412,1.617,-.148,.171,.294,.171,GLOW,1)
	_light(-.43,1.8,.193,2.731,1.5)
	_at = _group(-.524,0,4.04,PI)
	_cabinet(5.4,.811,1.168,GREEN)
	_plaque(0,2.24,-.333,2.444,.55,"TechSim")
	for x in [-1.921,-1.38,1.31,1.916]:
		_b(x,1.47,0,.53,.418,.57,PAPER)
		_b(x,1.257,0,.524,.085,.552,DARK)
		_b(x,1.492,.292,.44,.309,.083,INK)
		_b(x,1.492,.334,.383,.242,.026,GREEN)
		_b(x,1.322,.309,.054,.013,.032,GLOW)
	_b(0,1.39,0,.992,.332,.571,DARK)
	_b(0,1.514,0,1.004,.079,.591,OAK)
	for i in range(6):
		_b(-.355+.142*i,1.377,.296,.072,.061,.081,GOLD,2).rotation.x = PI*.5
	_light(0,2.462,.726,4,1.96)

# Soft contact for the Compatibility renderer, shared by all stationary props.
var _contact: ShaderMaterial
func _occlusion(x,y,z,w,d):
	if not _contact:
		_contact = ShaderMaterial.new()
		_contact.shader = Shader.new()
		_contact.shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
void fragment(){
	vec2 delta = abs(UV * 2.0 - 1.0);
	float dist = length(pow(delta,vec2(3.0)));
	ALBEDO = vec3(0.012,0.009,0.006);
	ALPHA = 0.45 * (1.0 - smoothstep(0.01, 1.0, dist));
}
"""
	var shade := MeshInstance3D.new()
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.mesh = PlaneMesh.new()
	shade.material_override = _contact
	_at.add_child(shade)
	shade.position = Vector3(x,y,z)
	shade.scale = Vector3(w*.5,1,d*.5)

func _window(x,z,yaw,w):
	_at = _group(x,2.322,z,yaw)
	_b(0,0,0,w,1.27,.091,DARK)
	_b(0,0,.052,w-.114,1.156,.016,GLASS)
	for i in range(4):
		_b(w*(i-1.5)*.25,-.331,.068,w*.212,.378,.019,"80b3bb")
	for i in range(-1,2):
		_b(w*i*.25,0,.071,.041,1.179,.053,DARK)
	_b(0,0,.073,w,.039,.054,DARK)
	_b(0,-.635,.08,w+.162,.093,.214,OAK)
	_light(0,0,.379,4.12,1.83,"94c9ff")
