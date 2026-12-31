extends "res://tests/build3.gd"
## Capture and exercise the in-game map, book, comparison and full-screen viewer.
const Dispatch=preload("res://shop/dispatch.gd")
const Book=preload("res://bench/casebook.gd")
const Routes=preload("res://shop/route.gd")
const Study=preload("res://ui/study.gd")
const Library=preload("res://ui/field_library.gd")
var all:=OS.get_cmdline_user_args().has("--all")

func panel():
	for c in game.ui.modal.get_children():
		if c is Study:return c
	return null

func run():
	folder="res://build/three/study/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	expect(game.shop.save_path==SAVE,"private fixture")
	await button("Settings")
	await snap("00_settings")
	await button("Display")
	await snap("00_video")
	await button("Fine")
	await button("30 fps")
	await key(KEY_F11)
	expect(game.display_options.fullscreen and game.display_options.limit==0 and game.display_options.quality==2,"display settings")
	await button("Switch to windowed")
	await button("Done")
	await button("Start Cozy")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await snap("00_plan")
	var map=game.desk.map
	for id in map.areas:
		expect(map.target(map.areas[id].get_center())==id,"map selects "+id)
		expect(not map.areas[id].grow(16.).has_point(map.person),"marker clears "+id)
		for j in map.areas:
			if id!=j:expect(not map.areas[id].intersects(map.areas[j]),"map label overlap "+id+" "+j)
	var aim:Vector2=map.global_position+map.areas["bench"].get_center()
	motion(aim)
	expect(map.hot=="bench","map hover "+map.hot+" at "+str(aim)+" over "+str(root.gui_get_hovered_control()))
	await snap("01_hover")
	await click(aim)
	expect(game.mode=="walk" and game.ui.pinned=="bench","map sets waypoint")
	await key(KEY_TAB)
	await button("Field notes")
	await button("Instrument guide")
	for i in 5:
		if errors:return
		await snap("02_guide"+str(i))
		var panel0=panel()
		expect(panel0 and is_instance_valid(panel0.texture),"loaded plate")
		if i==3:expect(panel0.illustration=="models/keyboard","Response guide uses a keyboard")
		await button("Compare healthy")
		expect(panel0.healthy and not panel0.reading.suspect,"example comparison")
		if not i:await snap("03_compare")
		await button("Cross-check")
		expect(panel0.part==1,"other measurement")
		await button("Show fault")
		expect(not panel0.healthy,"restore")
		if i==1:
			await button("Enlarge")
			await snap("04_zoom")
			expect(panel0.expanded,"image fills screen")
			var lens=panel0.card
			mouse(Vector2(950,258),true,MOUSE_BUTTON_WHEEL_UP)
			mouse(Vector2(950,258),false,MOUSE_BUTTON_WHEEL_UP)
			await frames()
			expect(lens.level==1.25 and lens.offset.x<0.,"zoom into the illustration")
			var original:Vector2=lens.offset
			await click(Vector2(620,315),Vector2(673,333))
			expect(lens.offset.x>original.x and lens.offset.y>original.y,"pan zoomed illustration")
			await snap("04_zoom_detail")
			await button("Fit image")
			expect(lens.offset==Vector2.ZERO and lens.level==1.,"restore framing "+str(lens.offset)+" "+str(lens.level)+" at "+str(active_cursor)+" hovered "+str(root.gui_get_hovered_control()))
			await key(KEY_ESCAPE)
			expect(not panel0.expanded and game.mode=="board","return to notes")
		if i<4:await button("Next")
	await button("Back")
	var samples:={}
	for i in Library.PAGES:
		if errors:return
		await snap("05_index"+str(i))
		var library:Library=game.ui.first.get_parent() as Library
		expect(library and library.current==i,"index page "+str(i))
		if errors:return
		for idx in library.items.size():
			library.entry_buttons[idx].grab_focus()
			var lesson:Array=library.items[idx]
			var code:=Book.lesson_key(lesson[0],lesson[1])
			expect(not samples.has(code) and library.painted==idx,"unique preview "+code)
			expect(is_instance_valid(library.chart.texture) and library.heading.text==Book.title(lesson[0],lesson[1]),"preview artwork "+code)
			samples[code]=true
		if i==4:
			library.entry_buttons[2].grab_focus()
			await key(KEY_ENTER)
			expect(is_instance_valid(panel()),"opened by keyboard")
			await button("Back")
			library=game.ui.first.get_parent() as Library
			expect(library and library.current==i and library.entry_buttons[2].has_focus(),"return retains position")
		if i+1<Library.PAGES:await button("Next")
	expect(samples.size()==46,"every topic in index")
	for k in Routes.FIRST_PASS:
		for v in 8:
			if errors:return
			if v in range(1,7) and k!="pad":continue
			if not all and k not in ["pad","radio"]:continue
			game.notes._detail(k,v,false,game.notes.index)
			await snap("06_"+k+str(v))
			var sheet=panel()
			if v==7:expect(sheet.seat_readout=="2.64 Ω","visible faulty seat")
			if v in range(1,7):
				var info:String=["","p1","j1","l1","c1","j1","p1"][v]
				expect(sheet.texture.resource_path.ends_with("/fixtures/"+info+".png"),"Fixture matches example "+info)
				if v in [3,4]:
					var old:Dictionary=sheet.reading.duplicate(true)
					await button("See clip-in" if v==3 else "Lift card")
					expect(sheet.texture.resource_path.ends_with("l1_clip.png" if v==3 else "c1_lift.png"),"Mount and gate views")
					expect(sheet.reading==old,"Example view cannot change the reading")
					await snap("06_pose"+str(v))
			if all and v in [0,7]:expect(sheet.texture.resource_path.contains(("seats/"+k) if v==7 else ("pack" if k=="pad" else "models/"+k)),"correct model "+k)
			if v in [5,6]:
				await button("Second fault")
				expect(sheet.part==1 and sheet.reading.suspect,"second fault")
			await button("Compare healthy")
			expect(sheet.healthy and not sheet.reading.suspect,"healthy "+k)
			if v==7:expect(sheet.seat_readout=="0.14 Ω","normal seat")
			if v in [1,2,3,5]:
				expect(sheet.texture.resource_path.ends_with("_ok.png"),"Clean comparison fixture")
				await snap("06_reference"+str(v))
			await button("Back")
	expect(game.notes._count()==0,"study never completes a real ticket")
	await finish()
