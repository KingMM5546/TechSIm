extends "res://tests/practice3.gd"
## Exercise staging and supported keyboard and pointer input, without any
## change to the real user's run. Includes negative layout and focus probes.
const Post=preload("res://shop/letters.gd")
const Study=preload("res://ui/study.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Route=preload("res://shop/route.gd")

func fits(b:Button)->bool:
	var f:Font=b.get_theme_font("font")
	var width:=f.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
	var padding:=b.get_theme_stylebox("normal").get_minimum_size().x
	if b.icon:width+=b.get_theme_constant("icon_max_width")+b.get_theme_constant("h_separation")
	return width+padding<=b.size.x+1 and Rect2(-1,-1,1282,722).encloses(b.get_global_rect())

func focused(node:Control)->bool:
	var owner:=root.gui_get_focus_owner()
	return owner!=null and owner.is_visible_in_tree() and node.is_ancestor_of(owner) and owner.focus_mode!=Control.FOCUS_NONE and not (owner is Button and owner.disabled)

func contrast(ink:Color,ground:Color)->float:
	var text:=ink.srgb_to_linear().get_luminance()+.05
	var paper:=ground.srgb_to_linear().get_luminance()+.05
	return maxf(text,paper)/minf(text,paper)

func inspect_screen(name_id:String):
	await frames(3)
	var ui=game.ui
	var labels:=0
	expect(focused(ui.modal),name_id+" focus inside view")
	for b in ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree():continue
		expect(fits(b),name_id+" button fits "+b.text+" "+str(b.get_global_rect()))
		labels+=1
		buttons_seen+=1
	if is_instance_valid(ui.scroll) and ui.scroll.is_inside_tree():
		expect(not ui.scroll.get_v_scroll_bar().visible,name_id+" no scrolling")
	expect(labels>0,name_id+" visible actions")
	print("PASS layout ",name_id," ",labels," actions, focused ",root.gui_get_focus_owner())

func practice_route():
	await button("Practice")
	var room=game.practice
	await inspect_screen("device list")
	expect(room.choices.size()==20,"all twenty models")
	if FileAccess.file_exists(game.notes.manual_path()):
		await button("Open field manual")
		expect(game.mode=="practice","manual remains optional")
		room.choices.pad.grab_focus()
	var moved:Button=room.choices.pad
	var pos:=moved.position
	moved.position=Vector2(-2,1)
	expect(not fits(moved),"reject clipped control")
	moved.position=pos
	moved.release_focus()
	expect(not focused(game.ui.modal),"reject missing focus")
	moved.grab_focus()
	var settings:bool=room.fast
	room.change_driver()
	room.begin()
	expect(game.mode=="practice" and not room.active and room.fast==settings,"out-of-context play ignored")
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	expect(room.device=="mouse","select with keyboard")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	expect(room.device=="player","cross list by row")
	room.stage.grab_focus()
	var angle:float=room.stage.yaw
	await key(KEY_RIGHT)
	expect(room.stage.yaw>angle,"turn by keyboard")
	await key(KEY_ENTER)
	expect(room.stage.upside,"keyboard flip")
	await key(KEY_EQUAL)
	expect(room.stage.scale_factor>1.,"keyboard zoom")
	await key(KEY_HOME)
	expect(room.stage.scale_factor==1. and not room.stage.upside,"keyboard fit")
	var at:=Vector2(912,336)
	mouse(at,true,MOUSE_BUTTON_WHEEL_UP)
	mouse(at,false,MOUSE_BUTTON_WHEEL_UP)
	expect(room.stage.scale_factor==1.125,"wheel steps once")
	motion(at)
	mouse(at,true,MOUSE_BUTTON_RIGHT)
	motion(at+Vector2(-50,80),MOUSE_BUTTON_MASK_RIGHT)
	mouse(active_cursor,false,MOUSE_BUTTON_RIGHT)
	expect(room.stage.offset2.length()>70. and not room.stage.upside,"pan and flip are distinct")
	for k in Cases.DEVICES:
		await button(Catalog.DEVICE[k])
		if errors:return
		expect(room.device==k,"chosen "+k)
		expect(room.choices[k].get_global_rect().encloses(room.chosen.get_global_rect()),"selection marker on "+k)
		var model=room.stage
		expect(model.which==k and model.mesh.is_inside_tree(),"show model "+k)
		var projected:Vector3=(Transform3D(model.mount.basis,Vector3.ZERO)*model.bounds3).size
		expect(projected.y<model.camera.size and projected.x<model.camera.size*1080./744.,"framing "+k)
		var note:String=Catalog.TESTER_NAME[Catalog.TESTER[k]]
		expect(note in model.status.text,"correct supplied tool "+k)
		for variant in 8:
			var text:String=Dispatch.complaint({"kind":k,"variant":variant},Route.complaint(k))
			var normal:Font=game.ui.normal
			var medium:Font=game.ui.medium
			expect(medium.get_multiline_string_size("“"+text+"”",HORIZONTAL_ALIGNMENT_LEFT,506.,17).y<=98.,"plan quote fits")
			expect(normal.get_multiline_string_size(Cases.Book.lesson(k,variant),HORIZONTAL_ALIGNMENT_LEFT,506.,18).y<=103.,"lesson fits")
			expect(medium.get_string_size(Cases.Book.title(k,variant),HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<300.,"category clear")
		if capture:await snap("model_"+k)
	await button("Choose a fault")
	await inspect_screen("case catalogue")
	await button("Double   /   "+Cases.Book.title("router",5))
	await inspect_screen("known plan")
	expect(root.gui_get_focus_owner().text=="Begin practice","ready to play")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(root.gui_get_focus_owner()==room.choices.router,"selection restored")
	await button("Blind case")
	await inspect_screen("blind plan")
	expect(room.blind and room.engineering,"engineering surprise")
	for l in game.ui.modal.find_children("*","Label",true,false):
		expect(Cases.Book.title(room.device,room.fault) not in l.text,"no answer in blind plan")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="play","back one level to play")
	await key(KEY_ESCAPE)
	expect(game.mode=="title","title")
	check_data()

func mail():
	await button("Continue")
	var book=game.letters
	await key(KEY_TAB)
	await button("Letters")
	await inspect_screen("letters")
	expect(root.gui_get_focus_owner()==book.ready[book.who],"sender focused")
	var who:String=book.who
	var page:int=book.index
	book.turn(1)
	book.choose("unavailable")
	expect(book.who==who and book.index==page,"ignore unavailable cards")
	await button("Rosa")
	await button("Earlier card")
	expect(book.earlier.disabled and book.later.has_focus(),"oldest card boundary")
	await button("Later card")
	expect(book.later.disabled and book.earlier.has_focus(),"newest card boundary")
	var ratio:=contrast(book.from.get_theme_color("font_color"),game.ui.CREAM)
	print("Signature sRGB contrast %.2f to 1"%ratio)
	expect(ratio>=7.,"visible signature")
	expect(contrast(game.ui.GREEN,game.ui.CREAM)<2.,"reject previous signature ink")
	await key(KEY_ESCAPE)
	var d:Dictionary=game.d
	var original:Dictionary=d.duplicate(true)
	d.skill.visits.clear()
	d.home.tier=0
	d.paid_through=0
	book.enter()
	await inspect_screen("first letters")
	expect(book.ready.size()==2 and book.who=="Rosa" and book.index==0,"no unearned card")
	await key(KEY_ESCAPE)
	for neighbor in Catalog.NEIGHBORS:d.skill.visits[neighbor]=3
	d.home.tier=3
	d.paid_through=21
	book.enter()
	await inspect_screen("full album")
	var all:=0
	for sender in Post.LETTERS:
		await button(sender)
		if errors:return
		for i in range(Post.count(d,sender)-1,-1,-1):
			expect(book.who==sender and book.index==i,"right letter "+sender)
			expect(book.body.size.y<=147. and book.card_title.size.x<=396.,"card geometry")
			expect(book.body.text==Post.LETTERS[sender][i][1] and book.from.text==sender,"verbatim message and sender")
			expect(is_instance_valid(book.photo.texture) and is_instance_valid(book.sender.texture),"both approved images")
			all+=1
			if i:await button("Earlier card")
	expect(all==53,"all 53 letters")
	d.skill.visits=original.skill.visits
	d.home.tier=original.home.tier
	d.paid_through=original.paid_through
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	expect(game.mode=="walk","return home")

func worksheet():
	game.life.interact("local:pencil")
	await inspect_screen("working notes")
	var pad=game.notebook
	var data:Dictionary=game.shop.job(game.d.carried).repair.duplicate(true)
	var notes:Dictionary=pad.chart.data
	expect(notes["supply"][0].suspect and notes["response"][0].suspect,"use existing readings")
	var focus:int=pad.chart.focus_id
	await click(pad.chart.global_position+Vector2(122,203))
	expect(pad.chart.focus_id==focus,"blank rows ignored")
	await click(pad.chart.global_position+Vector2(114,111))
	expect(pad.chart.focus_id==0,"supply selected")
	await key(KEY_DOWN)
	expect(pad.chart.focus_id==3,"recorded rows only")
	for i in 8:
		await click(pad.buttons[i].get_global_rect().get_center())
		expect(pad.choice[i]==1,"mark likely")
		await click(pad.buttons[i].get_global_rect().get_center())
		expect(pad.choice[i]==2,"mark unlikely")
		await click(pad.buttons[i].get_global_rect().get_center())
		expect(pad.choice[i]==0,"reset theory")
	pad.line.grab_focus()
	pad.line.insert_text_at_caret("a".repeat(Diagnosis.MAX_MEMO+2))
	expect(pad.line.text.length()==Diagnosis.MAX_MEMO,"memo capped")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.shop.job(game.d.carried).repair==data,"cancel discards changes")

func guides():
	await key(KEY_TAB)
	await button("Field notes")
	await button("Instrument guide")
	await inspect_screen("instrument reference")
	for page in 5:
		var card=null
		for c in game.ui.modal.get_children():
			if c is Study:card=c
		expect(card!=null and card.target==Study.PROBES[page],"right page")
		await button("Enlarge")
		expect(card.expanded and game.mode=="reading","fullscreen reference")
		await inspect_screen("viewer")
		await key(KEY_EQUAL)
		var where:Vector2=card.card.offset
		await key(KEY_DOWN)
		expect(card.card.level>1. and card.card.offset.y<where.y,"keyboard pan")
		for i in 5:
			await key(KEY_TAB)
			expect(focused(card.card),"trap focus inside picture")
		await key(KEY_0)
		expect(card.card.level==1. and card.card.offset==Vector2.ZERO,"restore image")
		await key(KEY_ESCAPE)
		expect(game.mode=="board" and not card.expanded and card.zoom.has_focus(),"return to enlarge")
		await button("Compare healthy")
		expect(not card.reading.suspect,"healthy comparison")
		if page<4:await button("Next")
		if errors:return
	await button("Back")
	game.mode="lesson"
	game.ui.page("Fixture","Caption clearance",1,538)
	var lesson=Study.new()
	lesson.setup(game,true,"laptop",7)
	await inspect_screen("lesson")
	expect(lesson.get_global_rect().end.y<611.,"lesson ends before captions")
	await button("Enlarge")
	await key(KEY_ESCAPE)
	expect(game.mode=="lesson" and lesson.zoom.has_focus(),"back to the first-time lesson")
	game.walk()

func run():
	tech=true
	folder="res://build/four/lab4/navigation/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"fixture")
	before=game.d.duplicate(true)
	files=signatures()
	await practice_route()
	if not errors:await mail()
	if not errors:await worksheet()
	if not errors:await guides()
	if not errors:await finish()
