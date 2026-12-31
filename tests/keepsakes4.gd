extends "res://tests/business4.gd"
## Play the two memories through world colliders, one real save and travel.
## The starting snapshot is post-story with both shops owned.
var room
func aim_at_station(id:String):
	var plan=room.locations.current.plan
	var mark:Dictionary=plan.anchors[id]
	var target:Vector2=mark.at+plan.shift
	var feet:Vector2=mark.approach+plan.shift
	room.body.position=Vector3(feet.x,.002,feet.y)
	room.body.rotation.y=atan2(feet.x-target.x,feet.y-target.y)
	room.camera.rotation.x=-.297 if id=="biscuits" else .023
	room.body.velocity=Vector3.ZERO
	room.body.reset_physics_interpolation()
	await frames(4)
	expect(room.station()==id and game.life.label(id,game.STATIONS[id])!="","Aim at "+id+" got "+room.station())

func visit(site:int):
	if room.site==site:return
	await key(KEY_F4)
	await button("Locations")
	if errors:return
	expect(game.mode=="career" and game.d.career.deeds>=site,"Book open")
	var name:String=Firm.SITES[site]+", Travel here"
	for b in game.ui.modal.find_children("*","Button",true,false):
		if b.accessibility_name==name and not b.disabled:
			await click(b.get_global_rect().get_center())
			await frames(7)
			expect(room.site==site and game.mode=="walk","Arrive at "+name)
			return
	expect(false,"Missing deed "+name)

func run():
	folder="res://build/four/treat"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):state_root=arg.trim_prefix("--routes-at=")+"/"
	game=Scene.instantiate()
	root.add_child(game)
	await frames(5)
	expect(game.fixture,"Test-only user:// profile")
	room=game.garage
	room.show()
	await restore_game("endless")
	if errors:return
	var c:Dictionary=game.d.career
	var cash:int=game.d.cents
	var produced:int=c.income-c.expenses
	await visit(1)
	expect(game.guide_voice._walking()!="close","Garage closing voice must stay at home")
	expect(game.back_label()=="Back to the store" and game.station_title("door")=="Store switch","Store labels")
	await aim_at_station("biscuits")
	await snap("01-jar")
	await key(KEY_E)
	expect(Firm.biscuit(game.d) and c.treat.packed==game.d.day,"One in pocket")
	var remembered:Dictionary=c.treat.duplicate()
	await key(KEY_E)
	expect(c.treat==remembered,"No duplicate")
	check_data()
	var check=game.Shop.new()
	check.save_path=game.shop.save_path
	expect(not check.load_game() and Firm.biscuit(check.data),"Pocket survives reload")
	await visit(2)
	await aim_at_station("lab_photo")
	await snap("02-framed")
	await key(KEY_E)
	expect(game.mode=="memory" and game.career.active_story=="corner","The first address on the wall")
	await snap("03-pine")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and room.site==2,"Leave memory in lab")
	if errors:return
	await visit(0)
	var pt:=Vector3(3.57,.002,1.18)
	var to:=Vector3(4.429,.805,.713)
	room.body.position=pt
	room.body.rotation.y=atan2(pt.x-to.x,pt.z-to.z)
	room.camera.rotation.x=asin((to-(pt+Vector3.UP*1.63)).normalized().y)
	room.body.velocity=Vector3.ZERO
	room.body.reset_physics_interpolation()
	await frames(6)
	expect(room.station()=="local:bean","Aiming at Bean")
	expect(game.life.label(room.station(),"")=="Give Bean a biscuit","Offer")
	await snap("04-prompt")
	await key(KEY_E)
	var action=room.living.activity
	expect(not Firm.biscuit(game.d) and c.treat.given==game.d.day,"Accepted once")
	expect(action.action=="treat","Distinct animation")
	await frames(11)
	await snap("05-in-hand")
	await frames(13)
	expect(action.biscuit.is_visible_in_tree(),"Approach muzzle")
	await snap("06-offer")
	await frames(12)
	expect(not action.biscuit.visible,"Takes biscuit")
	await snap("07-wag")
	await frames(35)
	expect(not action.action and not action.palm.visible and not action.biscuit.visible,"No floating hand or biscuit")
	await key(KEY_E)
	expect(action.action=="pet","Back to scratch")
	await frames(81)
	await visit(1)
	await aim_at_station("biscuits")
	await key(KEY_E)
	expect(not Firm.biscuit(game.d) and "a day" in game.ui.result.text,"One biscuit a day")
	var net:int=c.income-c.expenses
	expect(game.d.cents==cash+net-produced,"No charge for taking a biscuit")
	check_data()
	if not errors:await finish()
