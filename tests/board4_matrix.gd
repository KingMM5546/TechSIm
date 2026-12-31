extends "res://tests/board4.gd"
## Project the physical mat while the moved models travel. All housing work,
## retainer changes, camera movement, meter reads and release gestures are
## viewport input. No cursor event teleports the camera.
var parts_seen:=0
var snapshots_seen:=0
var points_seen:=0
var projection_error:=0.
var focus_error:=0.
var peak_zoom_error:=0.

func projected(id:String):
	var b=game.bench
	var mesh:Node3D=b.model.models[id]
	var hits:=0
	# A fitted lead or U-shaped carrier has no solid surface at its
	# geometric centre. Check every mesh proxy against that same mesh,
	# then verify a reachable target through the actual pointer path.
	for entry in b.model.targets:
		if entry[1]!=id or not mesh.is_ancestor_of(entry[0]):continue
		var subject:Node3D=entry[0] if entry.size()>3 else mesh
		var bounds:AABB=subject.get_aabb() if subject is MeshInstance3D else Pieces.bounds(subject)
		var geometry:Vector2=b.camera.unproject_position(subject.to_global(bounds.get_center()))
		var marker:Vector2=b.camera.unproject_position(entry[0].to_global(entry[2].get_center()))
		var mismatch:=geometry.distance_to(marker)
		projection_error=maxf(mismatch,projection_error)
		note(mismatch<1.,"model and hit volume agree on "+id)
		hits+=1
	note(hits>0,"moving targets owned by "+id)
	var marker:Vector2=b.target_at(id)
	note(marker.is_finite() and b.at(marker)==id,"reachable "+id+" at "+str(marker))
	parts_seen+=1

func exposed_now():
	var b=game.bench
	for id in Deep.visible_ids(b.r):
		var p:Vector2=b.target_at(id)
		note(p.is_finite(),"exposed "+id)
		if p.is_finite():note(b.pick_at(p)==id,"pointer identifies "+id)
	if b.kind()=="pad" and not Deep.lifted(b.r):
		for id in ["battery","motor_l","motor_r"]:
			note(b.target_at(id).is_finite(),"pad module "+id)
	snapshots_seen+=1

func contacts():
	var b=game.bench
	for i in range(-6,7):
		var p:=copper(.504*i,0.)
		pointer(p)
		note(b.hover=="td_edge" and b.at(p)=="td_edge","contact %d"%i)
		points_seen+=1

func lens_check():
	var b=game.bench
	var board:Node3D=b.model.models.td_main
	# Aim on the bare substrate, away from the duplicate printed REFIT button.
	var pt:=Vector3(0.,.24,-4.79)
	var p:Vector2=b.camera.unproject_position(board.to_global(pt))
	pointer(p)
	note(b.hover=="td_main","board surface")
	key(KEY_C)
	note(b.view=="scope","lens entered")
	board=b.model.models.td_main
	var image:Vector2=b.camera.unproject_position(board.to_global(pt))
	var err:=image.distance_to(root.get_visible_rect().get_center())
	focus_error=maxf(focus_error,err)
	note(err<6.,"lens follows location "+str(err))
	note(b.at(image)=="td_main","lens ray returns substrate")
	if capture:await shot("lens_"+case_id)
	key(KEY_ESCAPE)
	note(b.view=="device","return from scope")

func orbit_check():
	var b=game.bench
	var state:Dictionary=b.r.duplicate(true)
	var p:=copper(0.,0.)
	raw(p,true)
	pointer(p+Vector2(-105.,72.),MOUSE_BUTTON_MASK_LEFT)
	raw(cursor,false)
	note(absf(b.spin)>.48 and b.tilt>.31,"orbit")
	p=copper(0.,0.)
	for i in 11:aux(p,MOUSE_BUTTON_WHEEL_UP)
	var err:=p.distance_to(copper(0.,0.))
	peak_zoom_error=maxf(peak_zoom_error,err)
	note(err<2. and b.zoom>3.44,"zoom at P1 "+str(err))
	var d:=Vector2(68.,-51.)
	aux(p,MOUSE_BUTTON_RIGHT)
	pointer(p+d,MOUSE_BUTTON_MASK_RIGHT)
	aux(p+d,MOUSE_BUTTON_RIGHT,false)
	note(copper(0.,0.).distance_to(p-d)<2.,"pan in rotated camera plane")
	note(b.pick_at(copper(0.,0.))=="td_edge","contact after pan")
	if capture:await shot("pan_"+case_id)
	key(KEY_R)
	note(b.r==state and b.offset==Vector3.ZERO and b.zoom==1. and not b.drag,"camera never mutates board")

func screen_edge():
	var b=game.bench
	var start:Dictionary=b.r.duplicate(true)
	if b.tool!="meter":key(KEY_4)
	# Move the entire contact group under the right tab, then up beneath
	# the upper edge. Mouse events are sent through the normal camera path.
	for i in 11:aux(center("td_edge"),MOUSE_BUTTON_WHEEL_UP)
	for goal in [Bench.Jig.TAB.get_center(),Vector2(650.,8.)]:
		var id:="td_edge" if goal.x>1100. else "td_link"
		var p:=center(id)
		var d:Vector2=p-goal
		var anchor:=root.get_visible_rect().get_center()-d*.5
		aux(anchor,MOUSE_BUTTON_RIGHT)
		pointer(anchor+d,MOUSE_BUTTON_MASK_RIGHT)
		aux(anchor+d,MOUSE_BUTTON_RIGHT,false)
		var err:float=goal.distance_to(center(id))
		note(err<2.,"pan reaches edge "+str(goal)+" offset "+str(err))
		pointer(goal)
		note(b.hover==id and b.at(goal)==id,id+" retains right of way")
		if goal.x>1100.:note(not b.has_parts_tab(),"button yields to the component")
		click(goal)
		var measure:=Deep.probe(b.r,id)
		note(b.reading==str(measure[0])+" "+str(measure[1]) and b.parts,"edge probe records "+id)
		if errors:return
	key(KEY_R)
	key(KEY_SPACE)
	note(b.r==start and b.has_parts_tab(),"no hidden ticket changes")

func module_check(id:String):
	var b=game.bench
	note(b.jig.fitted.out(id),"board access left "+id+" in its well")
	await Helper.use(self,id,"hand")
	if errors:return
	await tick(14)
	await Helper.use(self,id,"hand")
	if errors:return
	note(b.jig.fitted.out(id),"module lifted "+id)
	for i in 14:
		await tick()
		projected(id)
	await Helper.use(self,id,"hand")
	if errors:return
	note(not Deep.is_out(b.r,id) and id not in b.r.removed,"module refit "+id)
	for i in 14:
		await tick()
		projected(id)
	if b.kind()=="pad":return
	await Helper._studs(self,id)
	note(Deep.pending(b.r,id,2)=="","retained "+id)

func scene_for(k:String):
	context="physical mat"
	await fresh(k,6,true,false,device_count%2==1)
	if errors:return
	var b=game.bench
	var start:Dictionary=b.r.duplicate(true)
	for tick_id in 10:
		await tick()
		contacts()
		if tick_id in [0,4,9]:exposed_now()
		if errors:return
	await lens_check()
	if errors:return
	await orbit_check()
	if errors:return
	screen_edge()
	if errors:return
	for id in ["td_edge","td_card","td_link","td_new_link","td_new_card"]:
		var r:=Deep.probe(b.r,id)
		_probe(id,str(r[0])+" "+str(r[1]))
	if errors:return
	note(b.r==start,"uninterrupted isolated readings")
	await Helper.use(self,"td_main","hand")
	note(not Deep.lifted(b.r),"restored board")
	for tick_id in 10:
		await tick()
		projected("td_main")
		if tick_id in [0,4,9]:exposed_now()
		if errors:return
	await Helper._studs(self,"td_main")
	# Abandoned wire gestures must leave no history or partial seat.
	if b.tool!="tweezers":key(KEY_3)
	var pre:Dictionary=b.r.duplicate(true)
	raw(target("td_wire"),true)
	pointer(target("td_socket"),MOUSE_BUTTON_MASK_LEFT)
	key(KEY_ESCAPE)
	raw(cursor,false)
	note(b.r==pre and not b.drag,"abandoned harness")
	await Helper.use(self,"td_wire","tweezers","td_socket")
	note(not Deep.is_out(b.r,"td_wire"),"fully seated harness")
	var ids:Array=["motor_r","motor_l","battery"] if k=="pad" else Deep.refit_order(b.r)
	for id in ids:
		await module_check(id)
		if errors:return
	note(Deep.closed(b.r) and Deep.valid(b.r),"reclosed mat")
	note(not b.r.teardown.damage and Deep.cost(b.r)==0,"no false charges or damage")
	exposed_now()
	if capture:await shot("refit_"+case_id)
	if b.tool!="hand":key(KEY_SPACE)
	key(KEY_V)
	note(not b.parts,"removed tray")
	device_count+=1

func mat_suite():
	var args:=OS.get_cmdline_user_args()
	if "--fixture" not in args:quit(2);return
	capture="--capture" in args
	before_run="--baseline" in args
	folder_name=OUTPUT+("matrixBefore" if before_run else "matrix")+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder_name))
	var ids:Array=Catalog.MODEL.keys()
	if "--review" in args:ids=["pad","pc","mouse"]
	await tick()
	for k in ids:
		await scene_for(k)
		await dispose()
		if errors:break
	print("BOARD MATRIX models=",device_count," assertions=",checks," poses=",snapshots_seen," pads=",points_seen," tracked=",parts_seen," max discrepancy=",projection_error," max lens error=",focus_error," max zoom error=",peak_zoom_error," deviations=",defects," failures=",errors)


func run():
	await mat_suite()
	quit(1 if errors else 0)
