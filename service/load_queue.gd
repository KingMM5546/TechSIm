extends RefCounted
## Load one dependency chain at a time. Reap it on the main thread, then
## request the next one. Only the UI thread mutates progress and the cache.
const SCENE="res://main.tscn"
const ITEMS=[
	"assets/environment/garage.glb","assets/environment/street.glb","assets/plates/lofi.png",
	"assets/device/body.glb","assets/device/power.glb","assets/props/scope.glb","assets/props/plant.glb",
	"assets/props/phone.glb","assets/props/pup.glb","assets/props/gamepad.glb","assets/table/casework.glb",
	"assets/table/mat.glb","assets/table/wide.glb","assets/table/lamp.glb","assets/table/meter.glb",
	"assets/table/loupe.glb","assets/table/solder.glb","assets/table/iron.glb","assets/table/drawer.glb",
	"assets/table/tools.glb","assets/table/supplies.glb","assets/table/stock.glb","assets/plates/dusk.png"
]
const MODE_CARDS=["res://assets/plates/key.png","res://assets/plates/visual.png","res://assets/plates/pack.png"]
# Warm the top-level scenes in dependency order. Loading individual
# leaf scripts before their owners retains shared render caches on exit.
const SCRIPTS=[
	"shop/season","garage/finishes","garage/shopfit","garage/garage","bench/bench",
	"audio/cues","ui/interface","ui/workshop","ui/front_desk","ui/pine_street",
	"ui/house","ui/garage_life","ui/letters","ui/working_notes","ui/field_notes",
	"ui/renovate","ui/radio","ui/photo","ui/part_exam","ui/practice",
	"ui/commission_desk","ui/bonding","ui/after_hours","ui/meters/fixture","ui/meters/console",
	"ui/diagnostics","ui/meters/oscilloscope"
]
var cache:Array[Resource]=[]
var effects:Array[Resource]=[]
var _runner:=Thread.new()
var _launched:=0
var _parallel:=true
var error:=""
var scene:PackedScene
var durations:={}
var list:=PackedStringArray([])
var weights:=PackedFloat32Array([0.])

func _init(split:=true):
	for item in ITEMS:list.append("res://"+item)
	if split:
		for item in SCRIPTS:
			list.append("res://"+item+".gd")
			# Decode the three Play cards on the existing worker while the
			# renderer starts preparing the garage. Retain full resolution.
			if item=="garage/garage":
				for card in MODE_CARDS:list.append(card)
	list.append(SCENE)
	reweigh()

func reweigh():
	# Estimate relative work. Add progress only upon completion of a load.
	weights.resize(1)
	for path in list:
		var weight:=3. if path in MODE_CARDS else 1.
		match path:
			"res://garage/garage.gd","res://bench/bench.gd":weight=11.
			"res://main.tscn","res://ui/meters/console.gd":weight=6.
			"res://shop/season.gd","res://ui/commission_desk.gd","res://audio/cues.gd":weight=4.
			"res://assets/environment/garage.glb","res://assets/environment/street.glb","res://assets/plates/lofi.png":weight=3.
			"res://ui/bonding.gd","res://assets/table/casework.glb":weight=2.
		weights.append(weights[-1]+weight)

func ready(path:String)->bool:
	var index:=list.find(path)
	return index>=0 and cache.size()>index

func amount()->float:
	return weights[cache.size()]/weights[-1]

func _fetch(path:String)->Variant:
	# No access to the scene, display, player state or other in-flight loads.
	var file=ResourceLoader.load(path)
	if file and path=="res://audio/cues.gd":
		var sounds:Array[Resource]=[]
		var library:Dictionary=file.effects()
		for profile in library.values():
			for sound in profile.files:
				var clip:=ResourceLoader.load(sound)
				if not clip:return null
				sounds.append(clip)
		return {"file":file,"clips":sounds}
	return file

func _take(result:Variant):
	var path:=list[cache.size()]
	var resource:Resource
	if result is Dictionary:
		effects=result.clips
		resource=result.file
	else:resource=result
	if not resource:
		error=path
		return
	durations[path]=Time.get_ticks_msec()-_launched
	cache.append(resource)
	if cache.size()==list.size():
		scene=cache.back() as PackedScene
		if not scene:error=path

func pump():
	if error or scene:return
	if _runner.is_started():
		if _runner.is_alive():return
		_take(_runner.wait_to_finish())
		if error or scene:return
	var path:=list[cache.size()]
	_launched=Time.get_ticks_msec()
	if _parallel:
		if _runner.start(_fetch.bind(path))==OK:return
		# A system denying a new thread can still play the game.
		_parallel=false
	_take(_fetch(path))

func running()->bool:
	return _runner.is_alive()

func finish_pending():
	if _runner.is_started():_runner.wait_to_finish()
