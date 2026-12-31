extends "res://tests/home3_view.gd"
## Runs the launch scene and real viewport input. The save and its rotating
## backup have a private path distinct from both releases and other fixtures.
const Scene=preload("res://main.tscn")
const Journal=preload("res://shop/journal.gd")
const PATH="user://home3-activities-fixture.save"
var game
var life
var props

func clean():
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(PATH+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+suffix))


func key(k:int):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await frames(2)


func mouse(down:bool,index:int,p:=Vector2(640,360)):
	var e:=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=index
	e.pressed=down
	root.push_input(e,true)


func choose(line:String):
	var ui=game.ui
	if not is_instance_valid(ui.modal): check(false,"No dialog for "+line); return
	for b in ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or not b.text.begins_with(line): continue
		var point:Vector2=b.get_global_rect().get_center()
		mouse(true,MOUSE_BUTTON_LEFT,point)
		mouse(false,MOUSE_BUTTON_LEFT,point)
		await frames(2)
		return
	check(false,"No button "+line)


func inspect(label:String):
	await frames(2)
	check(game.save_error.is_empty() and Journal.valid(game.d),"valid save after "+label)
	if is_instance_valid(game.ui.board) and game.ui.board.is_visible_in_tree():
		var shape:Rect2=game.ui.board.get_global_rect()
		check(Rect2(-.9,-.9,1281.8,721.8).encloses(shape),label+" page bounds "+str(shape))
		for b in game.ui.modal.find_children("*","Button",true,false):
			if not b.is_visible_in_tree(): continue
			var face:Font=b.get_theme_font("font")
			var size:int=b.get_theme_font_size("font_size")
			var width:float=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			check(width<=b.size.x-7.,"overflow "+b.text+" (%s in %s)"%[width,b.size.x])
	await snap(label)


func approach(at:Vector3,target:Vector3,id:String):
	await aim(at,target)
	check(room.station()==id,"wanted "+id+", aimed "+room.station()+" at "+str(target))
	if room.station()!=id: return
	await key(KEY_E)


func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	clean()
	game=Scene.instantiate()
	if not game.has_method("start"):
		game.free()
		quit(2)
		return
	root.add_child(game)
	room=game.garage
	life=room.living
	props=life.props
	game.shop.save_path=PATH
	game.start(false)
	await frames(3)
	await key(KEY_ESCAPE)
	check(room.station()=="door","morning switch")
	await approach(Vector3(3.57,1.632,1.18),Vector3(4.429,.805,.713),"local:bean")
	await frames(27)
	await inspect("pet")
	await frames(47)
	await approach(Vector3(3.622,1.632,2.202),props.things.mug.body.position,"thing:mug")
	await frames(19)
	await inspect("drink")
	check(game.d.home.sips==1 and game.d.home.coffee==0,"last sip")
	await frames(33)
	await approach(Vector3(3.861,1.632,2.555),Vector3(4.701,1.498,4.04),"coffee")
	await inspect("bar")
	await choose("Decaf")
	check(game.d.home.blend==2,"blend")
	await choose("Brew")
	await frames(29)
	await inspect("brew")
	check(game.d.home.brews==1 and game.d.home.coffee==3,"brew pot")
	await frames(46)
	await approach(Vector3(3.732,1.632,-1.447),room.fit.PLANT_AT.leaf,"flower:leaf")
	await frames(26)
	await inspect("water")
	check(game.d.home.watered.get("leaf")==1,"watered")
	await frames(29)
	await key(KEY_E)
	await inspect("rounds")
	await key(KEY_ESCAPE)
	await approach(Vector3(.914,1.632,2.144),Vector3(2.066,2.199,4.113),"flower:trailing")
	await frames(26)
	await inspect("vine")
	await frames(31)
	await approach(Vector3(3.672,1.632,2.528),Vector3(4.346,.709,3.597),"switch:case_l")
	await frames(13)
	await inspect("open_case")
	check(props.accessible("compact"),"exhibit accessible")
	var original:Transform3D=props.things.compact.body.transform
	await aim(Vector3(3.868,1.632,2.799),original.origin)
	check(room.station()=="thing:compact","lift accessible "+room.station())
	mouse(true,MOUSE_BUTTON_RIGHT)
	await frames(3)
	check(props.held=="compact","carry")
	mouse(true,MOUSE_BUTTON_WHEEL_UP)
	await frames(1)
	await aim(Vector3(.238,1.632,-.296),Vector3(-2.69,1.12,-2.99))
	await inspect("carry")
	await key(KEY_ESCAPE)
	check(not props.held and props.things.compact.body.transform.is_equal_approx(original),"cancel")
	mouse(false,MOUSE_BUTTON_RIGHT)
	await aim(Vector3(3.868,1.632,2.799),original.origin)
	mouse(true,MOUSE_BUTTON_RIGHT)
	await frames(2)
	await aim(Vector3(.32,1.632,.912),Vector3(.336,.17,-.312))
	mouse(false,MOUSE_BUTTON_RIGHT)
	await frames(65)
	await inspect("drop")
	check(game.d.home.places.has("compact"),"dropped")
	var reload:=Journal.load_good(PATH)
	check(not reload.is_empty() and reload.data.home.places.has("compact"),"placed prop persisted")
	check(not reload.is_empty() and reload.data.home.coffee==3 and reload.data.home.watered.size()==2,"drink and water persisted")
	await approach(Vector3(-2.413,1.632,1.477),Vector3(-2.52,.703,2.95),"local:cart")
	await inspect("cart")
	await choose("Return individual")
	await inspect("lost")
	await choose("1984")
	check(not game.d.home.places.has("compact"),"returned")
	check(game.mode=="walk","walking again")
	for target in ["local:toolkit","local:stock","local:drawings","local:printer","local:register","local:orders","local:library","thing:guide","thing:can","switch:rug","switch:light","switch:ceiling"]:
		game.interact(target)
		await inspect(target.replace(":","_"))
		if game.mode!="walk": game.walk()
	await aim(Vector3(3.372,1.632,-.592),room.lounge.pieces.plant.position+Vector3.UP*.689)
	mouse(true,MOUSE_BUTTON_RIGHT)
	mouse(false,MOUSE_BUTTON_RIGHT)
	await inspect("rearrange")
	await choose("Move to   /   By the record shelf")
	check(game.d.home.decor.places.plant=="vinyl","moved floor plant")
	check(room.fit.flowers.leaf.position.is_equal_approx(room.lounge.pieces.plant.position+Vector3.UP*.529),"leaf follows plant")
	game.life._furniture()
	await frames(3)
	await choose("Undo last")
	check(game.d.home.decor.places.plant=="leaf","undo floor plant")
	game.garage.set_motion(false)
	game.life.interact("flower:phone")
	check(not life.busy() and game.d.home.watered.size()==3,"still interaction")
	print(checks," walk input checks, ",errors," errors")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(3)
	clean()
	quit(int(errors>0))
