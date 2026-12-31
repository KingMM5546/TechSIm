extends SceneTree
## Mathematical pass over every station from widely separated legal positions.
## The walking integration test also checks the actual capsule and slopes.
const Plan=preload("res://locations/plan.gd")
var paths:=0
var errors:=0
var checks:=0

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,note:String):
	checks+=1
	if ok:return
	if errors<18:printerr("FAIL ",note)
	errors+=1

func walk(plan:Plan,origin:Vector2,key:String):
	var pos:=origin
	var target:Dictionary=plan.anchors[key]
	var total:=0.
	for i in 84:
		var waypoint:=plan.route(Vector3(pos.x,.002,pos.y+plan.shift.y),key)-plan.shift
		var distance:=pos.distance_to(waypoint)
		if waypoint.is_equal_approx(target.at):
			if pos.distance_to(target.at)<1.55:
				paths+=1
				return
			distance-=1.24
		var step:=minf(.607,distance)
		if step<.001:break
		var next:=pos.move_toward(waypoint,step)
		if not plan.open(next) or not plan._clear(pos,next):break
		total+=step
		pos=next
	check(false,str("route ",plan.index," ",key," from ",origin," stopped at ",pos," after ",total))

func run():
	for site in [1,2]:
		var then:=Time.get_ticks_usec()
		var plan:=Plan.new(site)
		print("plan ",site," points ",plan.portals.size()," construct ",.001*(Time.get_ticks_usec()-then)," ms")
		check(plan.map.bounds.has_point(plan.shift),"map")
		for key in plan.anchors:
			check(plan.open(plan.anchors[key].approach),str(key," walkable approach"))
			check(plan.map.bounds.has_point(plan.map.stations[key]),key+" in map")
		for i in 19:
			for j in 13:
				var pos:=plan.bounds.position+Vector2((i+.5)/19.,(j+.5)/13.)*plan.bounds.size
				if not plan.open(pos):continue
				for key in plan.anchors:walk(plan,pos,key)
		for dest in plan.anchors:
			for key in plan.anchors:walk(plan,plan.anchors[dest].approach,key)
	print("PASS" if errors==0 else "FAIL"," routes ",paths," checks ",checks," errors ",errors)
	quit(int(errors>0))
