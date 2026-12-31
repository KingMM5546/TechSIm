extends "res://tests/build2.gd"
## Genuine mouse and keyboard navigation over the active scene.
var visible_count:=0

# Store only IDs. Holding these textures in the test would conceal a reload.
func mode_card_ids()->Dictionary:
	var ids:={}
	for item in game.ui.modal.find_children("*","TextureRect",true,false):
		if not item.is_visible_in_tree() or not item.texture:continue
		var path:String=item.texture.resource_path
		if path in ["res://assets/plates/key.png","res://assets/plates/visual.png","res://assets/plates/pack.png"]:
			ids[path]=item.texture.get_instance_id()
	return ids

func snap(label:String):
	await super(label)
	if errors or not is_instance_valid(game.ui.modal):return
	for b in game.ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree():continue
		var area:Rect2=b.get_global_rect()
		expect(Rect2(-.5,-.5,1281.,721.).encloses(area),"button outside "+b.text+" "+str(area))
		if b.text and b.get_theme_color("font_color").a>0.1:
			var face:Font=b.get_theme_font("font")
			var px:int=b.get_theme_font_size("font_size")
			var need:Vector2=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px)
			expect(need.x<=area.size.x and need.y<=area.size.y,"text too large "+b.text+" "+str(need)+"/"+str(area.size))
		if not b.disabled:
			expect(area.size.x>=27. and area.size.y>=27.,"small target "+b.text+" "+str(area))
			visible_count+=1

# Muted players arriving from Options must have an actionable prompt.
# Keyboard focus keeps arrows and Space on title, even when rebound.
func muted_title():
	for binding in [KEY_SPACE,KEY_RIGHT,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_Z,KEY_M]:
		game.bindings={}
		expect(Bindings.assign(game.bindings,KEY_M,binding)=="" and Bindings.valid(game.bindings),"mute shortcut")
		await button("Options")
		await button("Mute all")
		await button("Done")
		var tip:String=game.ui.result.text
		expect(game.mode=="title" and game.cues.muted and game.ui.note.visible and tip.begins_with("Sound off"),"muted at title")
		expect(game.ui.note.position.x>860. and game.ui.note.get_rect().end.x<=1256.1,"toast clears the wordmark")
		if binding in [KEY_Z,KEY_M]:
			expect(tip.ends_with(game.key(KEY_M)+" to unmute"),"free shortcut advertised")
			await key(binding)
		else:
			expect(tip.ends_with("Options → Sound → Unmute"),"explicit sound page for focus key")
			if errors:return
			if binding==KEY_SPACE:await snap("13-muted")
			game.front._menu.Options.grab_focus()
			await key(binding)
			expect(game.cues.muted,"navigation never toggles audio")
			if binding==KEY_SPACE:expect(game.mode=="sound","Space activates Options")
			else:
				expect(game.mode=="title","arrow stays in title")
				await button("Options")
			await button("Unmute")
			await button("Done")
		expect(game.mode=="title" and not game.cues.muted,"sound restored from menu")
		if errors:return
	game.bindings={}

func run():
	folder="res://build/four/menu"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE and game.mode=="title","fixture menu")
	expect(game.ui.modal.find_children("*","Button",true,false).size()==6,"six entry points")
	expect(game.front._menu.Continue.disabled,"no empty continue")
	await snap("00-title")
	await key(KEY_LEFT)
	expect(game.front._menu.Quit.has_focus(),"left wraps past unavailable Continue")
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	expect(game.front._menu.Achievements.has_focus(),"right from Play")
	await key(KEY_ENTER)
	expect(game.mode=="achievements","50 achievements menu")
	await snap("10-badges")
	var page=game.front._badge
	expect(page.all.size()==50 and page.categories.size()==5,"fifty entries and five groups")
	var ids:={}
	for c in 5:
		await button(page.categories[c])
		for i in 10:
			var b:Button=page.grid[i]
			motion(b.get_global_rect().get_center())
			await frames(1)
			expect(page.selection==i,"tile hover")
			var item:Dictionary=page.subset[i]
			expect(item.id not in ids and page.icons[item.id] is Texture2D,"distinct illustrated "+item.id)
			var u=game.ui
			expect(u.medium.get_multiline_string_size(item.name,HORIZONTAL_ALIGNMENT_LEFT,330.,25).y<67.,"detail heading "+item.name)
			expect(u.normal.get_multiline_string_size(item.description,HORIZONTAL_ALIGNMENT_LEFT,330.,18).y<107.,"detail instructions "+item.id)
			expect(u.medium.get_multiline_string_size(item.name,HORIZONTAL_ALIGNMENT_CENTER,119.,13).y<=59.,"compact card "+item.id)
			ids[item.id]=1
		await snap("11-"+str(c))
	await key(KEY_ESCAPE)
	expect(game.mode=="title","back to title from collection")
	await button("Credits")
	await snap("12-credits")
	await button("Back")
	await button("Options")
	expect(game.mode=="sound","options")
	await snap("13-options")
	var prefs=game.desk.prefs
	expect(prefs.sliders.size()==6,"six independent sliders")
	var ch:HSlider=prefs.sliders.Voices
	await click(ch.get_global_rect().position+Vector2(4.,16.))
	expect(game.cues.levels.Voices==0 and game.cues.guide_level==85,"muted customer only")
	await button("Preview voice")
	expect(game.cues.narration.playing and game.cues.narration.bus=="Workshop" and game.cues.instruction=="pick","hear player independently")
	var mix:=ConfigFile.new()
	game.cues.save_levels(mix)
	game.cues.adjust("Guidance",0)
	expect(not game.cues.narration.playing,"quiet player only")
	game.cues.configure(mix)
	expect(game.cues.guide_level==85 and game.cues.levels.Voices==0,"mix round trip")
	game.cues.adjust("Voices",100)
	await button("Mute all")
	expect(game.cues.muted,"master muted")
	await button("Unmute")
	expect(not game.cues.muted,"master restored")
	await button("Guidance")
	await snap("13-guidance")
	for k in ["read_aloud","subtitles","coach","assist"]:
		var original:bool=game.get(k)
		await click(prefs.buttons[k].get_global_rect().get_center())
		expect(game.get(k)!=original and prefs.buttons[k].has_focus(),"flip "+k)
		await key(KEY_ENTER)
		expect(game.get(k)==original,"restore "+k)
	await button("Controls")
	await snap("13-controls")
	await button("Change keys")
	await snap("13-change")
	await button("Forward")
	await key(KEY_UP)
	expect(game.key(KEY_W)=="W" and game.desk.preview_keys[KEY_W]==KEY_UP,"pending binding is isolated")
	expect(Bindings.hints(game.desk.preview_keys,"WASD to walk")=="Up / A / S / D to walk","multi-letter movement hints")
	await button("Bench")
	await button("Nylon pick")
	await key(KEY_1)
	expect(game.desk.preview_keys[KEY_1]==KEY_2 and game.desk.preview_keys[KEY_2]==KEY_1,"swap occupied bindings")
	await button("Views")
	await button("Tests")
	await key(KEY_RIGHT)
	await snap("13-views")
	await button("Apply")
	expect(game.key(KEY_G)=="Right" and game.key(KEY_W)=="Up" and game.key(KEY_1)=="2","apply views")
	await button("Change keys")
	await button("Defaults")
	await key(KEY_ESCAPE)
	expect(game.key(KEY_G)=="Right","discard pending defaults")
	await button("Change keys")
	await button("Defaults")
	await button("Apply")
	expect(game.bindings.is_empty(),"restore defaults")
	await button("Change keys")
	await key(KEY_ESCAPE)
	expect(prefs.tab=="Controls" and game.mode=="sound","return from bindings")
	await button("Display")
	await button("Fine")
	await button("30 fps")
	await key(KEY_F11)
	expect(game.display_options.fullscreen and game.display_options.limit==0 and game.display_options.quality==2,"display and f11")
	await snap("13-display")
	await button("Switch to windowed")
	await button("Sound")
	await button("Preview voice")
	await key(KEY_ESCAPE)
	expect(not game.cues.narration.playing,"no preview over title")
	expect(game.mode=="title","options return home")
	await muted_title()
	if errors:return
	await button("Play")
	expect(game.mode=="play","pick mode")
	await snap("14-play")
	var cards:=mode_card_ids()
	expect(cards.size()==3,"three mode illustrations")
	if errors:return
	for node in game.ui.modal.find_children("*","Label",true,false):
		if node.get_parent() is Panel:
			expect(node.get_parent().get_global_rect().grow(1.).encloses(node.get_global_rect()),"play choice overflow "+node.text)
			if node.text.length()>68:expect(node.get_line_count()>1,"description wraps "+node.text)
	await button("Practice")
	expect(game.mode=="practice","practice")
	await snap("15-practice")
	await key(KEY_ESCAPE)
	expect(game.mode=="play","back to choice")
	await button("Start Engineering")
	expect(game.mode=="intro","play loads actual scene")
	await snap("16-started")
	await key(KEY_ESCAPE)
	expect(game.started and game.mode=="walk","walk after intro")
	await snap("17-in-shop")
	await key(KEY_ESCAPE)
	expect(game.mode=="pause","paused")
	await snap("18-pause")
	await button("Achievements")
	await key(KEY_ESCAPE)
	expect(game.mode=="pause","paused after viewing badges")
	await button("Save and return to title")
	expect(game.mode=="title" and not game.started,"returned to title")
	await snap("19-continue")
	expect(not game.front._menu.Continue.disabled,"continue enabled")
	var saved:=FileAccess.get_sha256(SAVE)
	for visit in 3:
		await button("Play")
		expect(game.mode=="play" and mode_card_ids()==cards,"reuse the same three mode illustrations after save "+str(visit))
		if errors:return
		await key(KEY_ESCAPE)
		await frames(6)
		expect(game.mode=="title" and not game.front._menu.Continue.disabled,"save remains available after preview")
		expect(FileAccess.get_sha256(SAVE)==saved,"opening Play never replaces the saved campaign")
	await button("Play")
	await button("Start Cozy")
	await snap("20-confirm")
	await button("Keep current")
	expect(game.mode=="play" and game.d.tech,"run preserved")
	await key(KEY_ESCAPE)
	expect(game.mode=="title","play back to title")
	await button("Continue")
	expect(game.mode=="walk" and game.d.tech,"resume existing")
	print("PASS After Hours through UI • ",count," checks • ",visible_count," visible controls • scrolling panels ",tall)
	game.finish_quit()
