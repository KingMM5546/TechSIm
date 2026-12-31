extends "res://tests/build3.gd"
## The in-game planner with five occupied bays and keyboard navigation.
## Only queue waits and standing at a station are compressed.
const FaultLibrary=preload("res://ui/field_library.gd")
const Rect=Rect2(-.5,-.5,1281.,721.)
var targets:=0

func sheet(tag:String):
	if errors:return
	await snap(tag)
	var sheet0:Control=game.ui.modal
	for n in sheet0.find_children("*","Button",true,false):
		if not n.is_visible_in_tree():continue
		var hit:Rect2=n.get_global_rect()
		var label:String=n.text
		var font:Font=n.get_theme_font("font")
		var need:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,n.get_theme_font_size("font_size"))
		expect(Rect.encloses(hit),"off screen "+label+" "+str(hit))
		expect(hit.size.x>=need.x+7. and hit.size.y>=need.y,"small button "+label+" "+str(hit.size)+" vs "+str(need))
		if n.disabled:continue
		motion(hit.get_center())
		var receiver:=root.gui_get_hovered_control()
		expect(receiver==n or (receiver and n.is_ancestor_of(receiver)),"button covered "+label+" at "+str(hit)+" by "+str(receiver))
		targets+=1
	for l in sheet0.find_children("*","Label",true,false):
		if not l.is_visible_in_tree() or not l.text or l.clip_text:continue
		expect(Rect.encloses(l.get_global_rect()),"text off screen "+l.text+" "+str(l.get_global_rect()))
		if l.get_parent() is Button:
			expect(l.get_parent().get_global_rect().grow(1.).encloses(l.get_global_rect()),"label detached "+l.text)

func run():
	tech=true
	folder="res://build/four/planner"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE and game.mode=="title","isolated")
	await button("Start Engineering")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await sheet("00-morning")
	await button("Pin a destination")
	await sheet("01-stations")
	await button(game.STATIONS["bench"])
	expect(game.mode=="walk" and game.ui.pinned=="bench","pinned bench with list")
	await key(KEY_TAB)
	await button("Change destination")
	await button("Follow ticket guidance")
	expect(game.mode=="walk" and not game.ui.pinned,"unpinned")
	await interact("door")
	await skip(65.)
	await interact("intake")
	await button("Review everyone")
	await button("Take all")
	await interact("shelf")
	await button("Store the whole")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.d.jobs.size()==5,"rack full")
	await key(KEY_TAB)
	var stable:Dictionary=game.d.duplicate(true)
	await sheet("02-tickets")
	for n in 5:
		await button("%02d"%(n+1))
		var job:Dictionary=game.shop.job(n+1)
		expect(game.mode=="board" and is_instance_valid(game.ui.board) and game.ui.board.is_inside_tree(),"open bay "+str(n+1))
		if not n:await snap("03-maya")
		var visible:=false
		for l in game.ui.modal.find_children("*","Label",true,false):
			if l.text==Catalog.MODEL[job.kind]:visible=true
		expect(visible,"correct model "+job.kind)
		await button("Back to tickets")
		if errors:return
	await button("Home bill")
	await sheet("04-bill")
	await button("Repairs")
	for i in 4:
		await sheet("05-ledger"+str(i))
		if i<3:await button("Next")
	await button("Back to tickets")
	await button("Field notes")
	await sheet("06-faults")
	await button("Module seats")
	await sheet("07-seats")
	await button("Circuits")
	await sheet("08-circuit")
	var index=game.ui.first.get_parent()
	expect(index is FaultLibrary and index.current==4,"filter")
	await click(index.entry_buttons[4].get_global_rect().get_center())
	await snap("09-pair")
	await key(KEY_ESCAPE)
	expect(game.ui.first.get_parent().current==4,"return to page")
	await button("Back to planner")
	expect(is_equal_approx(float(stable.time),float(game.d.time)),"planner paused")
	for k in ["jobs","books","skill","counts","cents"]:
		expect(stable[k]==game.d[k],"no edits "+k)
	if errors:return
	await key(KEY_TAB)
	expect(game.mode=="walk","planner closed")
	await interact("shelf")
	await button("01")
	expect(game.d.carried==1 and game.mode=="walk","carrying first repair")
	await key(KEY_TAB)
	await button("Pin a destination")
	await button(game.STATIONS["radio"])
	expect(game.ui.pinned=="radio" and game.goal()[0]=="radio","follow manual detour")
	await key(KEY_TAB)
	await button("01")
	expect(game.ui.pinned=="radio","opening ticket does not change pin")
	await button("Pin "+game.STATIONS["bench"])
	expect(game.ui.pinned=="bench","ticket pins its own workstation")
	print("Planner verified ",targets," uncovered controls")
	await finish()

