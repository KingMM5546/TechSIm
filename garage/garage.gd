## Street Garage. Coordinates in metres. -X faces the service opening.
extends Node3D

const Finishes = preload("res://garage/finishes.gd")
const Visitors = preload("res://garage/visitors.gd")
const Staging = preload("res://garage/device_staging.gd")
const Contacts = preload("res://garage/contacts.gd")
const WallClock = preload("res://garage/wall_clock.gd")
const Lounge = preload("res://garage/lounge.gd")
const Ambience = preload("res://garage/ambience.gd")
const Street = preload("res://garage/street.gd")
const Morning = preload("res://garage/morning.gd")
const Opener = preload("res://garage/opener.gd")
const ShopFit = preload("res://garage/shopfit.gd")
const Living = preload("res://garage/living.gd")
const Locations = preload("res://locations/manager.gd")

signal morning_beat(action: String)
signal morning_finished
signal delivery_arrived

const SPEED = 3.5
const STATIONS = {
	"career":Locations.Passage.HOME_XZ,
	"door":Vector2(Opener.CENTER.x,Opener.CENTER.z), "delivery":Vector2(-4.50,-2.32), "rent":Vector2(-4.50,-2.32),
	"intake":Vector2(-4.47,-.94), "pickup":Vector2(-4.47,.94),
	"shelf":Vector2(-2.45,-3.70), "bench":Vector2(.64,-3.39),
	"phone":Vector2(3.07,-3.55), "sofa":Vector2(4.22,1.13),
	"radio":Vector2(1.26,3.64), "upgrades":Vector2(-1.64,3.64), "coffee":Vector2(4.47,3.64),
	"design":Vector2(8.7,-3.55), "cell":Vector2(12.4,-.25), "shipping":Vector2(8.7,3.55)
}

# Half-extents of each usable face, for close-range interaction at either end.
const REACH = {
	"door":Vector2(0,.08), "delivery":Vector2(0,.34), "rent":Vector2(0,.34),
	"intake":Vector2(0,.85), "pickup":Vector2(0,.85),
	"shelf":Vector2(1.20,0), "bench":Vector2(1.38,0),
	"phone":Vector2(.46,0), "sofa":Vector2(0,1.31),
	"radio":Vector2(.89,0), "upgrades":Vector2(1.22,0), "coffee":Vector2(1.12,0),
	"design":Vector2(1.22,0), "cell":Vector2(0,1.10), "shipping":Vector2(1.14,0)
}

const LINK := Vector2(5.50,-2.30)
const ANNEX := ["design", "cell", "shipping"]
var expanded := false
var site:=0
var locations:=Locations.new()
var bindings: Dictionary = {}
var camera: Camera3D
var body: CharacterBody3D
var sensitivity := 1.0
var _active := false
var _contacts := Contacts.new()
var _clock := WallClock.new()
var daylight:=preload("res://garage/daylight.gd").new()
var _clients: Node3D
var _bays := []
var _sign: Label3D
var _last := {}
var _staging := Staging.new()
var carried_anchor: Node3D
var tray_anchor: Node3D
var _dog: Node3D
var _breath := 0.
var lounge := Lounge.new()
var _original: Node3D
var _ambience := Ambience.new()
var _motion_enabled := true
var _street := Street.new()
var _morning := Morning.new()
var opener:=Opener.new()
var fit:=ShopFit.new()
var living:=Living.new()
var bench_lamp:Node3D
var floor_pots:Array[Node3D]=[]


func _ready() -> void:
	var frontage:Node3D
	for model in ["garage", "street"]:
		var scene: PackedScene = load("res://assets/environment/" + model + ".glb")
		var region := scene.instantiate()
		add_child(region)
		Finishes.apply(region)
		if model == "garage": _original=region
		if model == "street":
			frontage=region
			add_child(_ambience)
			_ambience.setup(region)
			add_child(_street)
			_street.setup(_original,region)
			_street.delivery_arrived.connect(func(): delivery_arrived.emit())
	add_child(_contacts)
	add_child(_clock)
	_collision()
	_counter()
	var tools:=_workwall()
	_rest()
	add_child(opener)
	_contacts.setup()
	daylight.setup(self,Finishes.lighting(self),tools)
	body = CharacterBody3D.new()
	body.collision_layer=16
	body.collision_mask=17
	body.name = "Technician"
	add_child(body)
	body.position = Vector3(-1.22,.002,.39)
	body.rotation.y = 1.22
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
	camera.fov = 62
	camera.near = .025
	camera.far = 62
	camera.current = true
	add_child(_staging)
	_staging.setup(body,camera,_clients,_bays)
	carried_anchor = _staging.carried_anchor
	tray_anchor = _staging.tray_anchor
	add_child(_morning)
	_morning.setup(body,camera,lounge)
	add_child(fit)
	fit.setup(self)
	add_child(living)
	living.setup(self,fit)
	locations.home(self,frontage)
	_morning.beat.connect(func(action): morning_beat.emit(action))
	_morning.finished.connect(func(): morning_finished.emit())
	set_motion(_motion_enabled)


func visit_location(address:int,data:Dictionary) -> void:
	locations.choose(self,address,data)


func location_floor() -> Dictionary:
	return locations.floor_data()


func line_progress(career:Dictionary) -> void:
	if site:locations.current.line_progress(career)


func begin_morning() -> void:
	if site:visit_location(0,_last)
	living.before_intro()
	_morning.begin(_motion_enabled)


func skip_morning() -> void:
	_morning.skip()


func pet_bean() -> void:
	lounge.pet()
	living.scratch()


func delivery_ready() -> bool:
	return _street.delivery_ready()


func speak(who: String, seconds: float) -> void:
	if not _motion_enabled: return
	_clients.speak(who,seconds)
	_street.visits.speak(who,seconds)


func visitor_point(who: String) -> Vector2:
	var head := _street.visitor(who)
	if not head.is_finite():
		head = _clients.visitor(who)
	if not head.is_finite() or not camera.is_position_in_frustum(head):
		return Vector2(-1,-1)
	return camera.unproject_position(head)


func set_motion(enabled: bool) -> void:
	_motion_enabled = enabled
	if not _dog:
		return
	_ambience.set_motion(enabled)
	daylight.set_motion(enabled)
	fit.set_motion(enabled)
	living.set_motion(enabled)
	_staging.set_motion(enabled)
	_clients.set_motion(enabled)
	_street.set_motion(enabled)
	if site:locations.current.set_motion(enabled)
	if not enabled:
		skip_morning()
	lounge.set_motion(enabled)
	set_process(enabled)
	if not enabled:
		_dog.scale.y = 1.065


func update_machine(percent:float,label:String) -> void:
	fit.update_machine(percent,label)


func set_clock(minutes: float) -> void:
	if _clock.is_inside_tree():
		_clock.show_time(minutes)
		daylight.clock(minutes)
		if site==2:locations.current.furnishings.clock(minutes)


func _process(delta: float) -> void:
	if not _dog: return
	if not (_active or _morning.active):
		if lounge.petting(): lounge.update(delta)
		_street.visits.idle(delta)
		return
	daylight.advance(delta)
	opener.tick(delta)
	if site:
		locations.portal.update(self)
		locations.current.advance(delta)
	else:fit.advance(delta)
	_street.advance(delta)
	_morning.advance(delta)
	lounge.update(delta)
	_breath += delta * 1.47
	_dog.scale.y = 1.065 + .012*sin(_breath) + .0013*sin(2.*_breath)


func set_active(active: bool) -> void:
	_active = active
	living.activate(active and not site)
	carried_anchor.visible = active
	if active:
		camera.current = true

func watch_shutter():
	if not _motion_enabled: return
	# A cut on the switch click avoids an imposed 160-degree spin. Do not
	# change the walker's position or lock subsequent camera input.
	body.rotation.y=atan2(body.position.x+5.45,body.position.z-(locations.current.position.z if site else 0.))
	camera.rotation.x=-.092

func _can_move() -> bool:
	return _active and not _morning.active and not living.busy() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _can_move() and event is InputEventMouseMotion:
		body.rotation.y -= event.screen_relative.x * .0024 * sensitivity
		camera.rotation.x = clampf(camera.rotation.x - event.screen_relative.y * .0024 * sensitivity,-1.38,1.28)

func _held(key: int) -> float:
	return float(Input.is_physical_key_pressed(bindings.get(key,key)))

func _physics_process(_delta: float) -> void:
	if not _can_move():
		return
	_walk(Vector2(
		_held(KEY_D)-_held(KEY_A), _held(KEY_S)-_held(KEY_W)))

func _walk(axes: Vector2) -> void:
	body.velocity = body.basis * Vector3(axes.x,0,axes.y).limit_length() * SPEED
	body.velocity.y = -1
	body.move_and_slide()

func _offset(target: String) -> Vector2:
	return waypoint(target) - Vector2(body.position.x,body.position.z)

func _bearing(offset: Vector2) -> float:
	var fwd := -body.basis.z
	return Vector2(fwd.x,fwd.z).angle_to(offset)

func station_enabled(key: String) -> bool:
	if site:return locations.current.plan.enabled(key,_last)
	if key=="delivery": return _last.get("delivery",false)
	if key=="rent": return _last.get("rent",false) and not _last.get("delivery",false)
	return STATIONS.has(key) and (expanded or key not in ANNEX)

func waypoint(target: String) -> Vector2:
	if not station_enabled(target): return Vector2.ZERO
	if site:return locations.current.plan.guide(body.position,target)
	if expanded:
		var pos:=Vector2(body.position.x,body.position.z)
		var towards_east:=target in ANNEX
		var sense:=1. if towards_east else -1.
		var dx: float=(pos.x-LINK.x)*sense
		if dx < -.38 and absf(pos.y-LINK.y)>.37: return LINK-Vector2(sense*1.72,0)
		if dx < 1.19: return LINK+Vector2(sense*1.65,0)
	return STATIONS[target]

func station() -> String:
	if site:return locations.current.plan.pick(body,_last)
	var direct:=living.aim()
	if direct: return direct
	var best := ""
	var score := INF
	for key in STATIONS:
		if not station_enabled(key): continue
		var offset := _offset(key)
		if key=="career":
			if offset.length()<2.484 and absf(_bearing(offset))<.289 and camera.rotation.x>-.138:
				return key
			continue
		if key=="door":
			# The couch sits under the wall plate. Aiming up at the plate
			# always wins over the closer sofa, looking down still pets Bean.
			if offset.length()<2.38 and absf(_bearing(offset))<.425 and camera.rotation.x>-.39:
				return "door"
			continue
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
	if not station_enabled(target):
		return ""
	var offset := waypoint(target) - Vector2(body.position.x,body.position.z)
	var bearing := _bearing(offset)
	var turn := "Ahead"
	if absf(bearing) > .25:
		turn = "Right" if bearing > 0 else "Left"
	if absf(bearing) > 2.5:
		turn = "Turn around"
	return "%s  ·  %.1f m" % [turn, offset.length()]


func _solid(x: float, z: float, w: float, d: float, height := 2.5, y := 0.,layer:=1) -> void:
	var block := StaticBody3D.new()
	block.collision_layer=layer
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(w,height,d)
	add_child(block)
	block.add_child(hit)
	block.position = Vector3(x,y+height*.5,z)


func _collision() -> void:
	_solid(0,0,11,9,.22,-.22)
	for s in [-1,1]:
		_solid(0,4.55*s,11,.1,3.71)
		_solid(5.55*s,0,.1,9,3.71)
	_solid(-4.945,0,.95,3.72,1.05)
	_solid(-4.956,-2.319,.75,.74,.94)
	_solid(-2.45,-4.075,2.59,.75,2.43)
	_solid(.64,-3.9,3.15,1.015,.92)
	_solid(3.07,-3.982,1.24,.854,.83)
	_solid(4.86,1.13,1.28,2.991,1.1,0.,16)
	# Keep the walker's footprint simple, but let small belongings rest on
	# the cushion and tray instead of hovering at the top of a collision box.
	_solid(4.86,1.13,1.253,2.958,.586,0.,8)
	_solid(5.279,1.13,.391,2.901,.601,.586,8)
	for z in [-.207,2.467]: _solid(4.837,z,1.162,.301,.333,.586,8)
	_solid(4.706,.641,.603,.39,.275,.586,8)
	# Compact three-station wall and shelves have separate physical bodies.


func _model(path: String, at: Vector3, yaw := 0., factor := 1., pitch := 0.) -> Node3D:
	var scene := load("res://assets/" + path + ".glb") as PackedScene
	var inst := scene.instantiate() as Node3D
	add_child(inst)
	inst.position = at
	inst.scale = Vector3.ONE * factor
	inst.rotation = Vector3(pitch, yaw, 0.)
	return inst


func _plant(x: float, z: float, yaw: float, size: float) -> void:
	floor_pots.append(_model("props/plant", Vector3(x,.001,z), yaw, size))
	_solid(x,z,.63*size,.63*size,1.)
	_contacts.contact(x,.002,z,.77*size,.77*size,.75,1.23)
	_contacts.contact(x,.0025,z,.488*size,.488*size,.763,1.48)


func _text(at: Vector3, color: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.position = at
	label.font_size = 72
	label.pixel_size = height / 72.0
	label.modulate = Color(color)
	label.outline_size = 1
	label.outline_modulate = Color(color)
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
	return label


func _counter() -> void:
	preload("res://garage/counter_trim.gd").new().install(self,_original)
	var offset := Basis(Vector3.UP,.052) * Vector3(0,.012,.102)
	var anchor := Vector3(-1.537,1.347,.24) + offset
	_sign = _text(Vector3(-4.945,0,0) + Basis(Vector3.UP,PI*.5) * anchor, "bbff96", .086)
	_sign.rotation = Vector3(-.08, PI*.5+.052, 0.)
	_sign.text = "OPEN"
	_clients = Visitors.new()
	add_child(_clients)
	_clients.position = Vector3(-5.79,0,0)
	_clients.rotation.y = PI*.5
	_street.neighbors.line = _clients
	_plant(-4.71, -3.385, .53, 1.14)
	_plant(-4.712, 3.386, 1.92, .92)


func _workwall() -> Array[Node3D]:
	var tools:Array[Node3D]=[_model("props/phone",Vector3(3.027,.831,-3.907),-.125,1.54)]
	_contacts.contact(3.027,.832,-3.907,.548,.521)
	# Share the bench artist's real instrument models in room view.
	var desk := Vector3(.64, .9274, -3.778)
	var props := {
		"mat": Vector3.ZERO, "lamp": Vector3(-36.8,-.28,-7.15),
		"supplies": Vector3(14.327,-.28,-19.726),
		"meter": Vector3(-19.,-.28,-18.9), "loupe": Vector3(-7.,-.28,-18.7),
		"solder": Vector3(2.6,-.28,-18.3), "iron": Vector3(35.8,-.28,-2.35)
	}
	for key in props:
		var table_prop := _model("table/" + key, desk + props[key]*.026, 0., .026)
		if key == "lamp":
			bench_lamp=table_prop
			table_prop.rotation.y = .637
		else:tools.append(table_prop)
		Finishes.apply(table_prop)
	tools.append(_model("props/scope",desk + Vector3(23.9,0,-10.6)*.026,0.,1.04))
	# Warm shelf-edge practicals light the labels and dark electronics.
	var shelf_light:=Finishes.light(self,Vector3(-2.45,1.322,-3.627),"ffdfad",1.668,.32)
	shelf_light.omni_attenuation=.5
	shelf_light.light_specular=.23
	for i in range(5):
		var x := -2.45 + float(i%3-1)*.758
		var y := 1.258 if i<3 else .729
		var tag := _text(Vector3(x,y+.072,-3.731), "2b4639", .069)
		var part := Node3D.new()
		add_child(part)
		part.position = Vector3(x,y+.098,-4.058)
		part.visible = false
		var lamp := MeshInstance3D.new()
		var lens := SphereMesh.new()
		lens.radius = .013
		lens.height = .026
		lens.radial_segments = 12
		lens.rings = 6
		lens.material = StandardMaterial3D.new()
		lamp.mesh = lens
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(x+.32,y+.079,-3.739)
		lamp.scale.z = .546
		add_child(lamp)
		_bays.append({"label":tag,"part":part,"indicator":lens.material,"lens":lamp})
	_plant(4.72,-3.56,-.42,1.39)
	return tools


func _rest() -> void:
	_dog = _model("props/pup",Vector3(4.784,.568,.639),-1.372,1.065)
	add_child(lounge)
	lounge.setup(self,_original,_dog)


func sync(data: Dictionary) -> void:
	var target:int=int(data.career.get("site",0)) if data.has("career") else 0
	if site!=target:visit_location(target,data)
	if data == _last:
		return
	if site:locations.current.sync(data,_motion_enabled)
	lounge.sync(data)
	fit.sync(data)
	living.sync(data)
	_street.sync(data)
	opener.state(data.get("closed",false),_motion_enabled)
	_staging.begin_return(_last,data)
	_clients.sync(data)
	daylight.zone(int(data.get("day",1)),fit.tier)
	if data.has("clock_minutes"):
		set_clock(float(data.clock_minutes))
	_sign.text = "CLOSED" if data.get("closed",false) else "OPEN"
	_sign.modulate = Color("ffb468") if data.get("closed",false) else Color("bbff96")
	var bays: Array = data.get("bays",[])
	for i in range(_bays.size()):
		var caption: String = bays[i] if i < bays.size() else ""
		_bays[i].label.text = "BAY 0%d"%(i+1) if caption.is_empty() else caption
		var indicator: StandardMaterial3D = _bays[i].indicator
		indicator.albedo_color = Color("4d523c") if caption.is_empty() else Color("bf832c")
		indicator.emission_enabled = not caption.is_empty()
		indicator.emission = Color("54e7a1") if caption.ends_with("READY") else Color("ffb33c")
		indicator.emission_energy_multiplier = .89
	_staging.sync(data)
	_last = data.duplicate(true)
