extends "res://tests/build3.gd"
const Caddy=preload("res://ui/caddy.gd")
const Help=preload("res://ui/controls.gd")
var checked:=0
var picture_count:=0

func clear_target():
	motion(Vector2(14.,387.))
	await frames()

func check_targets():
	var area:=Rect2(-.5,-.5,1281.,721.)
	for b in game.ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree():continue
		var hit:Rect2=b.get_global_rect()
		expect(area.encloses(hit),"button origin "+b.text+" "+str(hit))
		if b.disabled:continue
		motion(hit.get_center())
		expect(root.gui_get_hovered_control()==b,"click blocked "+b.text)
		for l in b.find_children("*","Label",true,false):
			expect(hit.grow(1.).encloses(l.get_global_rect()),"text overlap "+str(l.text))
		checked+=1
	for l in game.ui.modal.find_children("*","Label",true,false):
		if not l.is_visible_in_tree():continue
		expect(area.encloses(l.get_global_rect()),"off screen "+str(l.text))
		if l.autowrap_mode!=TextServer.AUTOWRAP_OFF:
			expect(l.get_line_count()<=4,"wrapped copy "+str(l.text))

func artwork(p:Caddy):
	if not capture:return
	await frames(5)
	await RenderingServer.frame_post_draw
	var name0:="electric" if game.d.powered else "manual"
	expect(p.atlas.resource_path=="res://ui/tool_art/tools_"+name0+".png","correct driver "+name0)
	var tex:=p.atlas.get_image()
	var canvas:=Vector2i.ZERO
	if not tex or tex.is_empty():
		expect(false,"needs GPU for render")
		return
	canvas=tex.get_size()
	expect(canvas==Caddy.CELL*Vector2i(4,2),"one 8-image sheet")
	for id in Caddy.MODELS:
		var region:Rect2i=Rect2i(p.icons[id].region)
		var pic:=tex.get_region(region)
		var filled:=pic.get_used_rect()
		print("Icon ",id," area ",filled)
		expect(filled.size.x>74 and filled.size.y>24,"model visible "+id)
		expect(filled.position.x>0 and filled.position.y>0 and filled.end.x<pic.get_width() and filled.end.y<pic.get_height(),"model edges inside "+id)
		picture_count+=1

func inventory(title:String):
	if errors:return
	await key(KEY_B)
	expect(game.mode=="caddy" and game.back==game.return_to_bench,"opens caddy")
	var p:Caddy=game.ui.modal.get_child(0) as Caddy
	expect(p and p.items.size()==8,"four tools and four stock items")
	if errors:return
	for id in p.items:
		if id in Catalog.ITEMS:expect(p.items[id].disabled==(game.d.stock[id]==0),"inventory "+id)
		else:expect(not p.items[id].disabled,"working tool")
	check_targets()
	await clear_target()
	if title:
		await artwork(p)
		await snap(title)

func run():
	folder="res://build/four/tools"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"private profile")
	await button("Play")
	await button("Practice")
	await button("Choose a fault")
	await button(Diagnosis.Book.title("pad",0))
	await button("Begin practice")
	if errors:return
	var b=game.bench
	expect(game.mode=="bench" and not b.powered and game.practice.active,"manual session")
	var stable:Dictionary=b.r.duplicate(true)
	var units:Dictionary=game.d.stock.duplicate()
	await key(KEY_F1)
	var modal=game.ui.modal.get_child(0)
	expect(modal is Help and modal.outline.size()==385,"actual closed path")
	await frames(48)
	await snap("00-manual-help")
	check_targets()
	await button("Resume repair")
	await inventory("01-manual")
	if errors:return
	await button("Use electric")
	expect(b.tool=="driver" and game.mode=="bench" and b.powered,"motor")
	await inventory("02-electric")
	await button("Use manual")
	expect(b.tool=="driver" and not b.powered,"hand turning")
	for id in ["pick","driver","tweezers","meter","hand"]:
		await inventory("")
		await key(game.TOOL_KEYS[id])
		expect(b.tool==id and game.mode=="bench","direct "+id)
	for id in Catalog.ITEMS:
		await inventory("")
		if game.d.stock[id]>0:
			await button(Catalog.TITLE[id])
			expect(b.tool==id,"material "+id)
		else:await key(KEY_ESCAPE)
	await inventory("")
	await key(KEY_ESCAPE)
	expect(game.mode=="bench" and b.r==stable and units==game.d.stock,"selection and viewing do not consume anything")
	# The cleaner uses the swab grip. This used to try to load a missing
	# 'cleaner' mesh when the driver type changed while holding it.
	b.equip("cleaner",false)
	await inventory("")
	await button("Use electric")
	expect(b.powered and b.tool=="driver" and b.held.powered,"changed to powered while holding pen")
	await key(KEY_ESCAPE)
	for i in 5:
		if game.mode!="bench":break
		await key(KEY_ESCAPE)
	expect(game.mode=="practice_result","leave")
	await button("Leave practice")
	await key(KEY_ESCAPE)
	expect(game.mode=="play" and not game.practice.active,"practice exited to Play")
	expect(not FileAccess.file_exists(SAVE),"practice left no campaign")
	await button("Start Cozy")
	await key(KEY_ESCAPE)
	await key(KEY_F1)
	expect(game.mode=="controls","garage controls")
	await snap("03-garage-help")
	check_targets()
	await button("Got it")
	expect(game.mode=="walk","return to garage")
	if errors:return
	print("PASS tested ",checked," interactive regions, ",picture_count," rendered tools, keyboard and both help pages")
	await finish()

