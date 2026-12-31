extends SceneTree
## A ray from every sampled room position through any edge of either
## opening must keep any intersected bounds visible behind that opening.
const Portal=preload("res://locations/portal.gd")
var checked:=0
var errors:=0
var culled:=0
var rnd:=RandomNumberGenerator.new()

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	rnd.seed=822603
	for site in [1,2]:
		var depot:bool=site==2
		for i in 684:
			var p:=Vector3(rnd.randf_range(-7.09,7.09) if depot else rnd.randf_range(-3.808,3.808),
				rnd.randf_range(1.525,4.917),rnd.randf_range(.571,22.17 if depot else 9.149))
			for edge in 15:
				var width:=7.372 if depot else 2.953
				var across:=width*(edge/7.-1.)
				var spot:=Vector3(across,rnd.randf_range(.894,5.161),Portal.FRONT)
				sample(p,spot,depot)
				if not depot:sample(p,Vector3(Portal.END,1.451,.312+1.933*edge/14.),depot)
			for j in 48:
				var a:=Vector3(rnd.randf_range(-32.,32.),0.,rnd.randf_range(-27.,1.068))
				var b:=AABB(a,Vector3(2.341,4.942,1.722))
				if not Portal.visible_at(p,b,depot):culled+=1
	if culled<5000:errors+=1
	print("PASS" if not errors else "FAIL"," window visibility ",checked," samples ",culled," bounds culled ",errors," errors")
	quit(int(errors>0))

func sample(eye:Vector3,spot:Vector3,large:bool):
	for depth in [.001,.073,2.,11.,24.,43.]:
		var at:Vector3=spot+eye.direction_to(spot)*depth
		var size:=Vector3(rnd.randf_range(.026,4.78),2.14,rnd.randf_range(.031,6.39))
		var box:=AABB(at-size*Vector3(rnd.randf(),.353,rnd.randf()),size)
		checked+=1
		if not Portal.visible_at(eye,box,large):
			if errors<10:printerr("FAIL opening ",eye," via ",spot," to ",box)
			errors+=1
