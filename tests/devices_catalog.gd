extends SceneTree
## Standalone geometry and recipe checks, independent of camera and save files.
const Devices = preload("res://shop/new_devices.gd")
const Assembly = preload("res://bench/neighborhood/assembly.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")
const Actions = preload("res://audio/actions.gd")
var failures := 0
var checks := 0

func check(ok:bool,why:String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",why)
		failures += 1

func _init() -> void:
	call_deferred("run")

func bounds(node:Node3D,base:=Transform3D.IDENTITY) -> Array:
	var result := AABB()
	var count := 0
	var calls := 0
	var pose := base*node.transform
	if node is MeshInstance3D:
		result = pose*node.get_aabb()
		calls += node.mesh.get_surface_count()
		for i in node.mesh.get_surface_count():
			var data:Array = node.mesh.surface_get_arrays(i)
			count += int(data[Mesh.ARRAY_INDEX].size()/3.)
			check(not data[Mesh.ARRAY_VERTEX].is_empty(),str(node.name)+" vertices")
	for child in node.get_children():
		if child is Label3D:
			calls += 1
			continue
		var part := bounds(child,pose)
		if part[1]:
			result = result.merge(part[0]) if count else part[0]
			count += part[1]
			calls += part[2]
	return [result,count,calls]

func run() -> void:
	var totals := 0
	for kind:String in Devices.IDS:
		for table:Dictionary in [Devices.MODEL,Devices.NAMES,Devices.QUOTES,Devices.KIT,Devices.FAULT,
				Devices.LINES,Devices.DIAGNOSIS,Devices.TESTER,Devices.EXTENT,Devices.HEIGHT,
				Devices.SCREWS,Devices.TEST_NAMES,Devices.PASS,Devices.GRADE,Devices.INSPECTION,
				Devices.STEPS,Devices.DRAG,Devices.ANCHORS,Devices.SFX,Shell.CASE]:
			check(table.has(kind),kind+" data")
		var used := []
		var seen := {}
		for step:Array in Devices.STEPS[kind]:
			var id:String = step[0]
			check(not seen.has(id),kind+" repeated "+id)
			seen[id] = true
			check(Devices.ANCHORS[kind].has(id),kind+" name "+id)
			if step[1] in ["swab","paste","tape","ribbon"]: used.append(step[1])
			if step[1]!="driver": check(Devices.SFX[kind].has(id),kind+" cue "+id)
		check(used==Devices.KIT[kind],kind+" supplies")
		for id in Devices.DRAG[kind]:
			check(seen.has(id) and Devices.ANCHORS[kind].has(Devices.DRAG[kind][id]),kind+" drag "+id)
		for cue in Devices.SFX[kind].values():
			check(Actions.BENCH.has(cue) or cue in ["connect","remove","align"],kind+" cue "+cue)
		var now := Time.get_ticks_usec()
		var lod := "--lod" in OS.get_cmdline_user_args()
		var prop := Assembly.display_model(kind,lod)
		var elapsed := (Time.get_ticks_usec()-now)*.001
		var result := bounds(prop)
		var world:AABB = result[0]
		totals += result[1]
		check(absf(world.position.y)<.005,kind+" display ground "+str(world.position.y))
		check(world.size.x<35 and world.size.z<26,kind+" shelf fit")
		if lod:
			check(result[1]>60 and result[1]<4500,kind+" street detail")
			check(result[2]<=6,kind+" street calls")
		else:
			check(result[1]>1280,kind+" assembled shape")
		print("%10s  %+6.3f cm   %7d tris   %3d calls  %5.2f ms cold"%[kind,world.position.y,result[1],result[2],elapsed])
		prop.free()
		var base := Node3D.new()
		Assembly.body(base,kind)
		var height:float = bounds(base)[0].position.y
		check(height>=-.006,kind+" below mat by "+str(-height))
		base.free()
	print("Catalog checks %d, %d triangles overall, failures %d"%[checks,totals,failures])
	quit(1 if failures else 0)
