extends SceneTree
## Regression: a user tilted the ARC S2 into the mat and could not reach a screw near the top.
const Bench:=preload("res://bench/bench.gd")
var fails:=0

func _initialize():
	run.call_deferred()

func check(valid:bool,reason:String):
	if not valid:
		fails+=1
		print("FAIL ",reason)

func min_height(model:Node3D)->float:
	var height:=INF
	for node in model.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree(): continue
		var bounds:AABB=node.global_transform * node.get_aabb()
		height=minf(height,bounds.position.y)
	return height

func button(at:Vector2,down:bool,key:=MOUSE_BUTTON_LEFT):
	var event:=InputEventMouseButton.new()
	event.position=at
	event.button_index=key
	event.pressed=down
	root.push_input(event,true)

func move(at:Vector2,delta:Vector2,mask:=MOUSE_BUTTON_MASK_LEFT):
	var event:=InputEventMouseMotion.new()
	event.button_mask=mask
	event.position=at
	event.relative=delta
	root.push_input(event,true)

func run():
	root.size=Vector2i(1280,720)
	await process_frame
	var b=Bench.new()
	root.add_child(b)
	var r=Bench.Fit.fresh("console")
	r.stage="loosen"
	b.start(r,Bench.new_layout(),true,false)
	b.rear=true
	b.switch("device")
	b.equip("driver")
	for angle in [0.,.25,.5,-.25]:
		b.tilt=angle
		b.orient()
		b.pose()
		var height:=min_height(b.model.pad)
		check(height>=-.01,"ARC S2 tilt %s, min y=%.3f penetrates mat"%[angle,height])
	b.reset_pose()
	b.rear=true
	for amount in [1.,.65,.75,1.3,1.45,1.52,1.56,1.58,1.61]:
		b.zoom=amount
		b.orient()
		b.pose()
		var point:=Vector2.ZERO
		for part in b.model.targets:
			if part[1]=="screw0": point=b.camera.unproject_position(part[0].to_global(part[2].get_center()))
		var hit:String=b.at(point)
		button(point,true)
		var captured:bool=not b.drag.is_empty()
		button(point,false)
		print("Zoom ",amount," screw0 ",point," picked ",hit," press ",captured)
		if point.y>=0 and point.y<=65: check(captured,"visible screw at y=%.1f not responding"%point.y)
	b.zoom=1.0
	b.pose()
	var initial:Vector2=b.target_at("screw0")
	var drag:=Vector2(74,-40)
	button(initial,true,MOUSE_BUTTON_RIGHT)
	move(initial+drag,drag,MOUSE_BUTTON_MASK_RIGHT)
	button(initial+drag,false,MOUSE_BUTTON_RIGHT)
	var delta:Vector2=b.target_at("screw0")-initial
	check(delta.x<-.1 and delta.y>.1 and b.tool=="driver","pan moved target by %s, tool %s"%[delta,b.tool])
	b.free()
	print("Orbit failures ",fails)
	quit(1 if fails else 0)
