## Furniture is assembled in metres. Equipment and hands have their own pivots.
## This scene displays the current tier and job. It never advances production.
extends Node3D
const Home=preload("home.gd")
const Club=preload("fix_club.gd")
const Pieces=preload("pieces.gd")
const Finishes=preload("finishes.gd")
const KIT=preload("res://garage/fittings/StudioHome.scn")
const STEREO:=Vector3(1.26,0.,4.04)
const LAB:=Vector3(-1.64,0.,4.04)
const CAFE:=Vector3(3.81,0.,4.04)
const CUP_AT:=Vector3(4.733,1.309,3.948)
const PLANT_AT:={
	"pothos":Vector3(2.724,1.427,3.966),"trailing":Vector3(2.06,2.185,4.19),
	"fern":Vector3(-3.565,2.553,-3.98),"leaf":Vector3(4.78,.529,-.87),
	"phone":Vector3(4.72,.618,-3.56),"porch":Vector3(-4.71,.531,-3.385),
	"window":Vector3(-4.712,.438,3.386)
}
const LOOSE:=8
const CREAM:="ffeac1"
const GREEN:="b6ffe2"
const SERVOS:=[-1.,1.]
var room
var landscape:MeshInstance3D
var tier:=-1
var club:Club
var club_stage:=0
var moving:=true
var active:=false
var playing:=false
var seconds:=0.
var power:=0.
var station:Label3D
var service:Label3D
var service_screen:Label3D
var service_meter:Label3D
var lamps:={}
var parts:={}
var panels:={}
var strips:MultiMesh
var bars:MultiMesh
var scan:MeshInstance3D
var scan_line:MeshInstance3D
var salvage_box:StaticBody3D
var music_peak:=.0
var booths:=[]
var flowers:={}
var instruments:=Node3D.new()
var kitchen:=Node3D.new()
var wall:=Node3D.new()
var _switches:={}
var _started:=false
var _off:=StandardMaterial3D.new()
var _lit_finish:={}
var _aqua:=StandardMaterial3D.new()


func setup(garage):
	room=garage
	name="Secondhand studio"
	_off.albedo_color=Color("594b3a")
	_off.roughness=.63
	_aqua.resource_name="Backlit controls"
	_aqua.vertex_color_use_as_albedo=true
	_aqua.vertex_color_is_srgb=true
	_aqua.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Temporary visibility changes are local to this garage. The materials on
	# the original read-only models can continue to be shared with old saves.
	room._original.get_node("Founders collection").hide()
	room._original.get_node("Espresso and display").hide()
	for o in [instruments,kitchen,wall]:
		add_child(o)
		o.rotation.y=PI
	instruments.name="Cell"
	kitchen.name="Coffee counter"
	wall.name="Stereo"
	instruments.position=LAB
	kitchen.position=CAFE
	wall.position=STEREO
	_coffee_setup()
	_stereo_setup()
	_cell_setup()
	_lighting_setup()
	_family_setup()
	_plants_setup()
	for key in ["Before","NewWall","FutureWall"]:
		_asset(self,key)
	preload("res://garage/opening_finish.gd").plaster(parts.Before)
	salvage_box=_case(parts.Before,Vector3(-.682,1.069,-4.067),Vector3(.395,.296,.453))
	_caption(parts.Before,Vector3(-.67,1.014,-3.848),"LEADS","442e1d",.039,true).rotation.y=.055
	parts.Base.hide()
	# Rear cabinetry never enters the sun's aperture. Its occlusion is baked.
	Finishes.cull_shadow_casters(self)
	_apply_tier(0)
	_animate(0.)


func _asset(parent:Node3D,id:String,at:=Vector3.ZERO,rename:="") -> MeshInstance3D:
	var piece:=Pieces.attach(parent,id,at,KIT)
	if rename: piece.name=rename
	parts[str(piece.name)]=piece
	for i in piece.mesh.get_surface_count():
		var mat:=piece.mesh.surface_get_material(i)
		if not mat: continue
		if mat.resource_name=="aqua":
			piece.set_surface_override_material(i,_aqua)
		if mat.resource_name=="glass":
			var softer:=mat.duplicate() as StandardMaterial3D
			softer.roughness=.76
			softer.metallic_specular=.08
			piece.set_surface_override_material(i,softer)
	return piece


func _caption(parent:Node3D,at:Vector3,copy:String,tint:String,h:float,lit:=false) -> Label3D:
	var caption:=Label3D.new()
	parent.add_child(caption)
	caption.position=at
	caption.font_size=68
	caption.pixel_size=h/68.
	caption.modulate=Color(tint)
	caption.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caption.double_sided=false
	caption.outline_size=0
	caption.shaded=lit
	caption.text=copy
	return caption


func picture(parent:Node3D,at:Vector3,size:Vector2) -> MeshInstance3D:
	var photo:=MeshInstance3D.new()
	var paper:=QuadMesh.new()
	parent.add_child(photo)
	photo.mesh=paper
	paper.size=size
	photo.position=at
	photo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	photo.hide()
	return photo


func picture_load(photo:MeshInstance3D,key:String):
	var path:="res://assets/plates/"+key+".png"
	if not ResourceLoader.exists(path) or not FileAccess.file_exists(path+".import") and OS.has_feature("editor"): return
	var paper:=StandardMaterial3D.new()
	paper.albedo_texture=load(path)
	paper.roughness=.847
	paper.metallic_specular=.074
	paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.emission_enabled=true
	paper.emission=Color.WHITE
	paper.emission_texture=paper.albedo_texture
	paper.emission_energy_multiplier=.117
	photo.material_override=paper
	photo.show()


func _case(parent:Node3D,center:Vector3,size:Vector3,character:=false) -> StaticBody3D:
	# Narrow shelves catch loose props. A separate simple body keeps the
	# walking capsule clear of their open doors and the storage underneath.
	var b:=StaticBody3D.new()
	parent.add_child(b)
	b.collision_layer=1 if character else LOOSE
	b.collision_mask=0
	b.position=center
	var hit:=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=size
	b.add_child(hit)
	return b


func _strip(parent:Node3D,at:Vector3,size:Vector3,tint:String)->MeshInstance3D:
	var block:=MeshInstance3D.new()
	parent.add_child(block)
	var b:=BoxMesh.new()
	b.size=size
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material=m
	block.mesh=b
	block.position=at
	block.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return block


func _meter(parent:Node3D,count:int,size:Vector3,tint:String,alert:int) -> MultiMesh:
	var lights:=MultiMeshInstance3D.new()
	parent.add_child(lights)
	lights.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var screen:=MultiMesh.new()
	screen.transform_format=MultiMesh.TRANSFORM_3D
	screen.use_colors=true
	var beam:=BoxMesh.new()
	beam.size=size
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	beam.material=mat
	screen.mesh=beam
	screen.instance_count=count
	for i in count: screen.set_instance_color(i,Color(tint) if i<alert else Color("f5ad4e"))
	lights.multimesh=screen
	return screen


func _hinge(key:String,part:Node3D,axis:Vector3,degrees:float):
	panels[key]={"part":part,"base":part.transform,"axis":axis,"angle":deg_to_rad(degrees),"u":0.}


func _coffee_setup():
	_asset(kitchen,"Kitchen")
	# Tall broad walking collision, but three actual shelves for the props.
	var guard:=_case(kitchen,Vector3(0,.584,0),Vector3(2.706,1.168,.841))
	guard.collision_layer=16
	for h in [.169,.631,1.131]:
		_case(kitchen,Vector3(0,h,0),Vector3(2.698,.074 if h>1. else .037,.799 if h>1. else .701))
	for x in [-1.26,0.,1.26]:
		_case(kitchen,Vector3(x,.625,0),Vector3(.074,1.026,.713))
	_case(kitchen,Vector3(0,.623,-.325),Vector3(2.603,1.034,.041))
	for left in [true,false]:
		var dir:=-1. if left else 1.
		var id:="case_l" if left else "case_r"
		var door:=_asset(kitchen,("GlassR" if left else "GlassL"),Vector3(1.223*dir,.173,.403))
		# The doors slide aside before any exhibit can be lifted.
		_hinge(id,door,Vector3.LEFT*dir,0.)
		_case(door,Vector3(-.607*dir,.46,.01),Vector3(1.212,.916,.026))
	_asset(kitchen,"Brewer",Vector3(-.881,1.169,-.073)).rotation.y=-.06
	_case(kitchen,Vector3(-.881,1.236,-.073),Vector3(.449,.133,.457))
	_case(kitchen,Vector3(-.881,1.462,-.172),Vector3(.433,.486,.236))
	_case(kitchen,Vector3(-.881,1.629,.021),Vector3(.466,.166,.309))
	_asset(kitchen,"Amber",Vector3(.455,1.17,.052))
	_case(kitchen,Vector3(.455,1.321,.052),Vector3(.22,.295,.223))
	_asset(kitchen,"Trailing",Vector3(1.086,1.17,.074),"CounterPlant")
	_case(kitchen,Vector3(1.086,1.308,.074),Vector3(.32,.276,.322))
	var poster:=_asset(kitchen,"Poster",Vector3(.102,2.352,-.393))
	var original:=room._original.get_node("Espresso and display") as MeshInstance3D
	for i in original.mesh.get_surface_count():
		var mat:=original.mesh.surface_get_material(i)
		if not mat or mat.resource_name!="Blue Ridge print": continue
		for j in poster.mesh.get_surface_count():
			var candidate:=poster.mesh.surface_get_material(j)
			if candidate and candidate.resource_name=="mountain":
				poster.set_surface_override_material(j,mat)
	_hinge("frame",poster,Vector3.BACK,7.)
	_caption(kitchen,Vector3(-.863,1.13,.428),"COFFEE","473723",.051,true)
	_panels_sign()


func _panels_sign():
	# This small service plate stays legible against the warm edge of the counter.
	var pane:Node3D=panels.case_l.part
	_strip(pane,Vector3(.37,.837,.027),Vector3(.319,.053,.011),"29433b")
	_caption(pane,Vector3(.37,.835,.035),"1984  /  8 BIT",CREAM,.028)


func _stereo_setup():
	_asset(wall,"Stereo")
	_asset(wall,"Sleeves")
	_case(wall,Vector3(0,.508,0),Vector3(2.224,1.016,.815),true)
	_case(wall,Vector3(0,1.915,-.185),Vector3(2.137,.051,.43))
	_case(wall,Vector3(-.297,2.013,-.176),Vector3(.624,.145,.402))
	_case(wall,Vector3(0,1.214,.01),Vector3(.729,.402,.391))
	for s in [-1.,1.]:
		_case(wall,Vector3(s*.76,1.352,-.033),Vector3(.442,.651,.347))
	_asset(wall,"Trailing",Vector3(-.803,1.944,-.089),"RadioPlant")
	_case(wall,Vector3(-.803,2.072,-.089),Vector3(.329,.257,.329))
	for left in [true,false]:
		var d:=-1. if left else 1.
		var id:="record_l" if left else "record_r"
		var face:=_asset(wall,"RecordDrawer",Vector3(d*.235,.564,.212),id)
		_hinge(id,face,Vector3.BACK,0.)
		_case(face,Vector3(0,.144,-.014),Vector3(.447,.314,.332))
	_caption(wall,Vector3(0,2.663,-.274),"TechSim",CREAM,.241,true)
	_caption(wall,Vector3(0,.914,.413),"PINE    /    CHANNELS","dfb36e",.031)
	station=_caption(wall,Vector3(0,1.647,-.271),"Stereo",GREEN,.052)
	_strip(wall,Vector3(0,1.288,.231),Vector3(.271,.041,.002),"263a32")
	bars=_meter(wall,18,Vector3(.009,.028,.002),"8aeec5",14)


func _cell_setup():
	for key in ["Scavenged","Restored","Base"]: _asset(instruments,key)
	_case(instruments,Vector3(0,.508,0),Vector3(3.047,1.016,.83),true)
	var clip:=_caption(parts.Scavenged,Vector3(.02,1.335,.094),"UPGRADES","462c12",.055,true)
	clip.rotation.x=-.631
	_caption(parts.Scavenged,Vector3(-.185,2.362,-.218),"PROJECT   /   WORKSHOP",CREAM,.048)
	_caption(parts.Restored,Vector3(.417,2.137,-.221),"UPGRADES",CREAM,.116)
	var crt:=_caption(parts.Restored,Vector3(-.043,1.437,.114),"PINE   01\n>   READY_",GREEN,.056)
	crt.rotation.x=-.114
	service=_caption(parts.Base,Vector3(0,2.512,.086),"BENCH   /   PRECISION",GREEN,.081)
	service_screen=_caption(parts.Base,Vector3(0,2.078,-.169),"STANDBY",CREAM,.085)
	service_meter=_caption(parts.Base,Vector3(0,1.759,-.17),"MANUAL   /   01","acefd3",.041)
	strips=_meter(parts.Base,33,Vector3(.022,.027,.006),"6ae5cd",26)
	_asset(parts.Base,"Pallet",Vector3(0,1.084,.116))
	_asset(parts.Base,"Bridge",Vector3(0,1.66,.031))
	_asset(parts.Bridge,"Reader")
	scan_line=_strip(parts.Reader,Vector3.ZERO,Vector3(.008,.002,.285),"87fcdf")
	scan=_strip(parts.Reader,Vector3.ZERO,Vector3(.009,1.,.11),"a8fce5")
	var light:=scan.mesh.material as StandardMaterial3D
	light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color=Color("71e8d34b")
	scan.hide()
	scan_line.hide()
	for sign_x in SERVOS:
		var shoulder:=_asset(parts.Base,"Servo",Vector3(1.013*sign_x,1.015,-.024),"Port" if sign_x<0 else "Starboard")
		var arm:={"base":shoulder, "side":sign_x}
		for piece in ["Upper","Lower","Gripper"]: arm[piece]=_asset(shoulder,piece)
		booths.append(arm)
	lamps.lab=Finishes.light(self,Vector3(-1.609,1.769,3.574),"91dfce",2.029,1.)
	lamps.desk=Finishes.light(self,Vector3(-1.644,2.084,3.527),"ffcf80",1.897,.645)
	const Detail=preload("res://garage/cell_detail.gd")
	parts.Detail=Detail.new()


func _lighting_setup():
	lamps.restored=Finishes.light(self,Vector3(-.37,2.756,-2.079),"ffdfb1",2.475,.493)
	lamps.stereo=Finishes.light(self,Vector3(1.146,1.693,3.575),"ffc975",1.74,.492)
	lamps.overhead=Finishes.light(self,Vector3(.566,2.289,-3.271),"b8f6e9",2.78,.743)
	lamps.counter=Finishes.light(self,Vector3(3.351,1.49,3.794),"ffb65d",1.414,.841)
	lamps.lamp=room.lounge._lamp
	lamps.sconce=room.get_node("Reading lamp")
	for light in room.get_children():
		if light is OmniLight3D:
			if light.position.is_equal_approx(Vector3(-.077,1.429,-3.824)): lamps.light=light
			if light.position.is_equal_approx(Vector3(3.4,1.45,3.568)): lamps.case=light
			if light.position.is_equal_approx(Vector3(-2.45,1.322,-3.627)): lamps.bay=light
			if light.position.is_equal_approx(Vector3(3.713,2.134,-1.18)): lamps.ceiling=light
			if light.position.is_equal_approx(Vector3(-5.03,2.21,-3.791)): lamps.porch=light
			if light.position.is_equal_approx(Vector3(-5.03,2.21,3.791)): lamps.porch2=light
	lamps.standby=Finishes.light(self,Vector3(-1.676,2.57,3.735),"ffb05d",1.304,.886)


func _family_setup():
	var family:=_asset(self,"Family")
	landscape=picture(family,Vector3(5.3943,2.076,-1.761),Vector2(1.482,.835))
	landscape.rotation.y=-PI/2.
	picture_load(landscape,"dusk")
	var title:=_caption(family,Vector3(5.335,2.373,-3.504),"LIGHTS","393128",.027,true)
	title.rotation.y=-PI/2.
	for i in 2:
		var title_at:=Vector3(5.365,1.899,.362+i*1.546)
		_caption(family,title_at,"BEAN" if i==0 else "HOME",CREAM,.022,true).rotation.y=-PI/2.
	# Wall grazing above the keys, kept local to the house fittings.
	var lamp:=SpotLight3D.new()
	lamps.picture=lamp
	add_child(lamp)
	lamp.position=Vector3(5.233,2.639,-1.761)
	lamp.light_color=Color("ffd99d")
	lamp.light_energy=.493
	lamp.spot_range=1.71
	lamp.spot_angle=63.
	lamp.spot_angle_attenuation=.65
	lamp.spot_attenuation=.786
	lamp.look_at(Vector3(5.43,1.802,-1.761))
	lamps.books=Finishes.light(self,Vector3(4.241,1.536,-2.031),"ffe5ba",2.112,.567)


func _plants_setup():
	for pot in room.floor_pots:
		Pieces.attach(pot,"DripTray",Vector3(-.017,.0,.002),KIT)
	var tray:=Pieces.attach(room.lounge.pieces.plant,"DripTray",Vector3(.0,.0,-.017),KIT)
	tray.scale=Vector3.ONE*1.083
	for id in PLANT_AT:
		var b:=Node3D.new()
		add_child(b)
		b.position=PLANT_AT[id]
		b.name="Fresh_"+id
		flowers[id]=b
		# A fresh, pale-green shoot appears after watering. Two articulated
		# leaves give the player a persistent, quiet cue through the day.
		var palette:=["c1d569","a9bf4a","95b642"]
		for i in 3:
			var leaf:=MeshInstance3D.new()
			var mesh:=SphereMesh.new()
			mesh.radial_segments=9
			mesh.rings=5
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color(palette[i])
			m.roughness=.58
			mesh.material=m
			leaf.mesh=mesh
			leaf.scale=Vector3(.092,.254,.022)
			leaf.rotation=Vector3(.29+.202*i,i*2.39,.959-.211*i)
			b.add_child(leaf)
			leaf.position=leaf.basis.y*.401
		b.hide()


func _apply_tier(level:int):
	tier=level
	parts.Scavenged.visible=tier==0
	parts.Before.visible=tier==0
	salvage_box.collision_layer=LOOSE if tier==0 else 0
	lamps.restored.visible=tier>0 and _switches.get("ceiling",true)
	parts.Restored.visible=tier==1
	parts.NewWall.visible=tier==1 or tier==2
	parts.Base.visible=tier>=2
	parts.Bridge.visible=tier==2
	parts.FutureWall.visible=tier==3
	for arm in booths: arm.base.visible=tier==3
	lamps.lab.visible=tier>=2
	lamps.standby.visible=tier==0
	lamps.desk.visible=tier==1
	lamps.overhead.visible=tier>=2 and _switches.get("ceiling",true)
	service.text="TWIN   /   ASSEMBLY" if tier==3 else "BENCH   /   PRECISION"
	# Wear tint is instance-local. Never modify shared materials on the pack.
	for item in ["Repair bench","Tagged storage","Supply","Intake and pickup","Plaster and joinery","Slab and runner"]:
		var mesh:=room._original.get_node(item) as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var material:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if not material or not material.resource_name in ["enamel","oak","grain","brass","floor","plaster"]: continue
			if tier in [1,2]:
				mesh.set_surface_override_material(i,null)
				continue
			var tinted:=material.duplicate() as StandardMaterial3D
			if tier==0:
				tinted.albedo_color=Color("b69b86") if material.resource_name in ["enamel","brass"] else Color("d8c6ae")
				tinted.roughness=.919
			elif tier==3:
				tinted.albedo_color=Color("accbd7") if material.resource_name in ["enamel","brass"] else Color("cbdee1")
				tinted.roughness=.445
			mesh.set_surface_override_material(i,tinted)
	var sun:=room.get_node("West sun") as DirectionalLight3D
	sun.light_color=Color("e3ebe8") if tier==3 else Color("ffdeb0")


func _lamp(mesh:Node3D,id:String,key:String,lit:bool):
	if mesh is MeshInstance3D:
		var m:=mesh as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat:=m.mesh.surface_get_material(i)
			if mat and mat.resource_name==key:
				# Preserve room-only exposure overrides on the approved bench lamp.
				var key_id:="%s.%d.%d"%[id,m.get_instance_id(),i]
				if not _lit_finish.has(key_id):
					_lit_finish[key_id]=m.get_surface_override_material(i)
				m.set_surface_override_material(i,_lit_finish[key_id] if lit else _off)
	for child in mesh.get_children():
		if child is Node3D: _lamp(child,id,key,lit)


func _switch(s:Dictionary,id:String,force:=false):
	var value:=Home.enabled(s,id)
	if not force and _switches.get(id)==value: return
	_switches[id]=value
	if lamps.has(id): lamps[id].visible=value
	match id:
		"lamp": _lamp(room.lounge.pieces.lamp,id,"bulb",value)
		"sconce":
			_lamp(room.lounge._model.get_node("Reading corner"),id,"bulb",value)
			_lamp(parts.Family,id,"bulb",value)
			lamps.picture.visible=value
		"light":
			if room.bench_lamp:
				_lamp(room.bench_lamp,id,"Opal 2700 K",value)
				_lamp(room.bench_lamp,id,"Warm enamel",value)
		"counter":
			_lamp(parts.Amber,id,"bulb",value)
			lamps.case.visible=value
		"porch":
			lamps.porch2.visible=value
			for node in ["Cage lamp 1","Cage lamp -1"]:
				_lamp(room._original.get_node(node),id,"bulb",value)
		"ceiling":
			_lamp(room._original.get_node("Fir ceiling"),id,"bulb",value)
			_lamp(room._street._shutter.get_node("Rails"),id,"bulb",value)
			_lamp(parts.Before,id,"bulb",value)
			_lamp(parts.NewWall,id,"bulb",value)
			_lamp(parts.FutureWall,id,"aqua",value)
			lamps.overhead.visible=tier>=2 and value
			lamps.restored.visible=tier>0 and value
			lamps.books.visible=value
		"rug":
			var mesh:=room._original.get_node("Slab and runner") as MeshInstance3D
			for i in mesh.mesh.get_surface_count():
				var m:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if not m or m.resource_name!="Burgundy kilim": continue
				if value: mesh.set_surface_override_material(i,null)
				else:
					var rolled:=m.duplicate() as StandardMaterial3D
					rolled.albedo_color=Color("61c69a")
					mesh.set_surface_override_material(i,rolled)


func update_machine(percent:float,label:String):
	if not service_screen: return
	var line:=label.left(14)
	var current:=clampi(floori(percent),0,100) if is_finite(percent) else 0
	if not line: line="IN SERVICE" if active else "STANDBY"
	var detail:="READY   /   UPGRADES" if line=="STANDBY" else "PROGRESS   /   %d%%"%current
	if service_screen.text!=line: service_screen.text=line
	if service_meter.text!=detail: service_meter.text=detail


func sync(data:Dictionary):
	var state:Dictionary=data.get("home",Home.fresh())
	var level:int=state.get("tier",0)
	if level!=tier: _apply_tier(level)
	var next:=Club.stage_for(data.get("club")) if tier==3 else 0
	if next!=club_stage:
		if club: club.free()
		club_stage=next
		club=Club.new() if next else null
		if club:
			add_child(club)
			club.install(self,next)
	if club: club.show_session(data.club)
	for id in Home.SWITCH: _switch(state,id)
	var day:int=data.get("day",1)
	for id in flowers: flowers[id].visible=state.watered.get(id,-1)==day
	active=data.get("automation",false)
	playing=data.get("playing",true)
	station.text=str(data.get("station_name","Sunpatch")).left(21) if playing else "RADIO OFF"
	station.pixel_size=(.052 if station.text.length()<17 else .042)/68.
	update_machine(data.get("machine_percent",0.),data.get("machine_label",""))
	parts.Detail.show_job(self,data)
	if not _started:
		for id in panels:
			panels[id].u=float(_switches.get(id,false))
	_started=true
	_animate(0.)


func advance(dt:float):
	if moving: _animate(dt)


func set_motion(enabled:bool):
	moving=enabled
	if not _started:
		for id in panels:
			panels[id].u=float(_switches.get(id,false))
	_started=true
	_animate(0.)


func _animate(dt:float):
	seconds+=dt
	power=move_toward(power,1. if active else 0.,dt*1.9) if moving else float(active)
	for key in panels:
		var record:Dictionary=panels[key]
		var wanted:=1. if _switches.get(key,false) else 0.
		if moving and key.begins_with("case_") and wanted>0.:
			var other:Dictionary=panels.case_l if key=="case_r" else panels.case_r
			if other.u>.001: wanted=0.
		record.u=move_toward(record.u,wanted,dt*2.9) if moving else wanted
		var u:=smoothstep(0.,1.,record.u)
		var x:Transform3D=record.base
		if key=="frame": x.basis=Basis(record.axis,record.angle*u)
		elif key.begins_with("record_"): x.origin+=record.axis*u*.347
		else:
			x.origin+=Vector3.BACK*.072*smoothstep(0.,.17,u)
			x.origin+=record.axis*1.216*smoothstep(.17,1.,u)
		record.part.transform=x
	# Sample the independent music bus, without changing playback or volume.
	var music:=AudioServer.get_bus_index("Music")
	var level:=.0
	if playing:
		level=.42
		if music>=0:
			var db:=maxf(AudioServer.get_bus_peak_volume_left_db(music,0),AudioServer.get_bus_peak_volume_right_db(music,0))
			level=smoothstep(-55.,-12.,db)
	music_peak=move_toward(music_peak,level,dt*(7.4 if level>music_peak else 2.9)) if moving else level
	for i in bars.instance_count:
		var f:=.079+music_peak*(.371+.534*absf(sin(i*.951+seconds*5.326)))
		var p:=Vector3((i-8.5)*.014,1.272+f*.014,.234)
		bars.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1.,f,1.)),p))
	if tier<2: return
	var loop:=seconds*1.83
	for i in strips.instance_count:
		var t:=float(i)/strips.instance_count
		var a:=sin(10.37*t+loop*1.976)*.6+sin(23.6*t+loop*2.76)*.324
		var b:=sin(13.94*t+seconds*.976)*.42
		var value:=lerpf(b,a,power)
		var at:=Vector3(-.56+i*.035,1.91+value*.031,-.169)
		var band:=Basis.from_scale(Vector3(1.,.458+absf(value)*3.379,1.))
		strips.set_instance_transform(i,Transform3D(band,at))
	parts.Pallet.position.x=.31*power*sin(loop+1.4)
	if tier==2:
		parts.Reader.position.x=parts.Pallet.position.x+lerpf(.746,.241*sin(loop*2.081),power)
		parts.Bridge.position.y=lerpf(1.677,1.556+.073*cos(loop*1.99),power)
		# Keep the optical head above the tallest capacitor throughout a pass.
		scan.visible=active and moving and power>.994
		scan_line.visible=scan.visible
		var span:float=parts.Bridge.position.y-.295-1.159
		scan.position=Vector3(.0,-.295-span*.5,.116)
		scan.scale.y=span
		scan_line.position=Vector3(0.,-.295-span,.116)
	elif tier==3:
		for arm in booths: _joint(arm,loop)
	parts.Detail.advance(self,dt)


func _joint(arm:Dictionary,phase:float):
	# Two equal-length links driven by an elbow-out solution in the panel plane.
	# Only wrists approach the work area. The actuator never extends through it.
	var base:Vector3=arm.base.position
	var side:float=arm.side
	var wave:=phase+side*PI*.5
	var y:=.408+.087*(1.+sin(wave*2.))
	var parked:=Vector3(-.236*side,.519,.156)
	var tip:=Vector3(parts.Pallet.position.x+.19*side-base.x,y,.142)
	var wrist:=parked.lerp(tip,power)
	var shoulder:=Vector3(0,.252,0)
	var outward:=wrist-shoulder
	var r:=outward.length()
	var norm:=outward/r
	var along:float=(r*r+.65*.65-.644*.644)/(2*r)
	var h:=sqrt(maxf(0.,.65*.65-along*along))
	# Fold outward in the panel plane. Projecting straight up here sent
	# the elbow backwards through the controls when the wrist returned.
	var lift:=Vector3.FORWARD.cross(norm).normalized()*side
	var elbow:=shoulder+norm*along+lift*h
	var q1:Basis=Basis(Quaternion(Vector3.UP,(elbow-shoulder).normalized()))
	var q2:Basis=Basis(Quaternion(Vector3.UP,(wrist-elbow).normalized()))
	arm.Upper.transform=Transform3D(q1,shoulder)
	arm.Lower.transform=Transform3D(q2,elbow)
	arm.Gripper.position=wrist
	arm.Gripper.rotation.y=side*sin(wave)*.24

