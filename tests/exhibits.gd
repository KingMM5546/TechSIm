extends "res://tests/home3_input.gd"
## Operate each exercise in the actual game via viewport events. This scene
## only creates a throwaway fixture and never shares the campaign's path.
const Cabinet=preload("res://ui/exhibits.gd")
const Verify=preload("res://tests/exhibits_sim.gd")
const FOLDER:="res://build/three/exhibits/"
const OWN:="user://exhibits-workshop-fixture.save"

func clean():
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(OWN+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(OWN+suffix))

func snap(id:String):
	if capture:
		await RenderingServer.frame_post_draw
		var label:=str(root.size.x)+"-"+id
		check(root.get_texture().get_image().save_png(FOLDER+label+".png")==OK,label)

func spot(pane,zone:String)->Vector2:
	return pane.global_position+pane.ink.zones[zone].get_center()

func slide(start:Vector2,end:Vector2):
	mouse(true,MOUSE_BUTTON_LEFT,start)
	var e:=InputEventMouseMotion.new()
	e.position=end
	e.global_position=end
	e.relative=end-start
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)
	mouse(false,MOUSE_BUTTON_LEFT,end)
	await frames(2)

func tap(point:Vector2):
	mouse(true,MOUSE_BUTTON_LEFT,point)
	mouse(false,MOUSE_BUTTON_LEFT,point)
	await frames(2)

func tune(pane):
	var first:=spot(pane,"dial0")
	var second:=spot(pane,"dial1")
	mouse(true,MOUSE_BUTTON_WHEEL_UP,second)
	mouse(false,MOUSE_BUTTON_WHEEL_UP,second)
	check(pane.sim.dials==[2,14],"wheel trim")
	mouse(true,MOUSE_BUTTON_WHEEL_DOWN,second)
	mouse(false,MOUSE_BUTTON_WHEEL_DOWN,second)
	await slide(first,first+Vector2.UP*96.)
	check(pane.sim.dials==[10,13],"independent line trim")
	await slide(second,second+Vector2.DOWN*84.)
	check(pane.sim.in_sync() and not pane.sim.done,"stable picture begins")
	await frames(44)

func deliver(pane):
	await tap(spot(pane,"key4"))
	check(pane.sim.received==[0,5,11] and not pane.sim.clean_pair,"bounce")
	await inspect("pocket-bounce")
	await tap(spot(pane,"slider")+Vector2.LEFT*15.5)
	await key(KEY_Z)
	check(pane.sim.clean_pair and pane.sim.dials[0]==7,"pair of clean edges")
	await inspect("pocket-pair")
	var route:=Verify.route(pane.sim.courier,pane.sim.destination)
	await tap(spot(pane,"key"+str(route[0])))
	check(pane.sim.moves==1,"physical arrow")
	await tap(spot(pane,"key5"))
	check(pane.sim.moves==0,"physical B")
	for step in route:
		await key([KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN][step])
	check(pane.sim.moves==route.size(),"one step per key")

func trace(pane):
	var a:=spot(pane,"pad0")
	var e:=spot(pane,"pad4")
	await slide(e,a)
	check(not pane.sim.readings.is_empty() and pane.sim.readings[0].ol,"reverse open")
	await choose("Fit link")
	check(not pane.sim.patched and pane.sim.warn,"resist premature link")
	await key(KEY_1)
	await key(KEY_2)
	check(pane.sim.reference,"working span by keyboard")
	await slide(spot(pane,"pad2"),spot(pane,"pad3"))
	await inspect("circuit-isolated")
	await choose("Fit link")
	check(pane.sim.patched and not pane.sim.done,"link needs retest")
	await tap(a)
	await tap(e)

func cool(pane):
	var hw=pane.hardware
	check(hw.blade_count==924,"seven vanes, index count "+str(hw.blade_count))
	check(hw.blade_count+hw.housing_count==hw.mesh_count,"no missing triangles")
	var angle:float=hw.rotor.rotation.z
	await choose("Apply 9 W")
	check(not is_equal_approx(hw.rotor.rotation.z,angle),"moving rotor")
	await slide(spot(pane,"vent0"),spot(pane,"vent6"))
	check(not pane.sim.filter_mask,"fast drag clears every crossed vent")
	var dial:=spot(pane,"dial0")
	await slide(dial,dial+Vector2.DOWN*24)
	check(pane.sim.speed()==65 and pane.sim.loaded,"adjust cooling at load")
	await frames(26)
	await inspect("fan-heating")
	await frames(58)

func exercise(id:String):
	var target:Vector3=props.things[id].body.position
	var mesh:Mesh=props.things[id].model.mesh
	var facing:=Vector3(3.868 if target.x>3.8 else 3.17,1.632,2.799)
	await aim(facing,target)
	check(props.accessible(id),"doors expose "+id)
	check(room.station()=="thing:"+id,"face "+id+" got "+room.station())
	if room.station()=="thing:"+id:await key(KEY_E)
	else:game.interact("thing:"+id)
	await inspect(id+"-notes")
	var before:Dictionary=game.d.duplicate(true)
	var digest:=FileAccess.get_sha256(OWN)
	await choose(Cabinet.OPEN[id])
	await frames(4)
	var pane=game.ui.modal.get_node_or_null("CabinetExperiment")
	check(game.mode=="exhibits" and is_instance_valid(pane),"entered "+id)
	if not is_instance_valid(pane):
		game.walk()
		return
	check(pane.hardware.source_mesh==mesh,"project original "+id)
	await inspect(id+"-ready")
	check(game.ui.body.get_combined_minimum_size().y<=600.,"fits without scrolling "+id)
	print(id," body ",game.ui.body.get_combined_minimum_size()," viewport ",root.size)
	match id:
		"compact":await tune(pane)
		"pocket":await deliver(pane)
		"circuit":await trace(pane)
		"fan":await cool(pane)
	check(pane.sim.done and not pane.next.disabled,"complete "+id)
	await inspect(id+"-done")
	check(game.ui.body.get_combined_minimum_size().y<=600.,"stable completion layout "+id)
	if pane.sim.done:
		await choose(pane.next.text)
		check(not pane.sim.done and pane.sim.profile==1,"variant "+id)
		await choose("Reset")
		check(pane.sim.profile==1,"reset same profile "+id)
	if id in ["compact","fan"]:
		game.reduced=true
		await choose("Reset")
		await frames(3)
		if id=="compact":check(pane.hardware.crt.get_shader_parameter("still"),"reduced motion still frame")
		else:check(is_zero_approx(pane.hardware.rotor.rotation.z),"reduced motion stopped vanes")
		game.reduced=false
	check(game.d==before and FileAccess.get_sha256(OWN)==digest,"unchanged campaign "+id)
	check(props.things[id].model.mesh==mesh and props.things[id].body.position.is_equal_approx(target),"untouched prop "+id)
	if id=="compact":
		await choose("Back to the garage")
	else:
		if id=="circuit":await choose("Back to the object")
		else:await key(KEY_ESCAPE)
		check(game.mode=="panel","return to notes "+id)
		await key(KEY_ESCAPE)
	check(game.mode=="walk" and not is_instance_valid(pane),"resume and release "+id)
	if game.mode!="walk":game.walk()

func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	clean()
	game=Scene.instantiate()
	if not game.has_method("start") or game.life==null or game.cues==null:
		game.free()
		quit(2)
		return
	root.add_child(game)
	room=game.garage
	life=room.living
	props=life.props
	game.shop.save_path=OWN
	game.start(false)
	await frames(3)
	await key(KEY_ESCAPE)
	await approach(Vector3(3.672,1.632,2.528),Vector3(4.346,.709,3.597),"switch:case_l")
	await frames(20)
	await exercise("compact")
	await exercise("circuit")
	game.interact("switch:case_r")
	await frames(28)
	await exercise("pocket")
	await exercise("fan")
	print("Cabinet viewport ",checks," checks, ",errors," errors")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	clean()
	quit(int(errors>0))
