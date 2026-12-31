extends "res://tests/exhibits.gd"
## Real pointer and keyboard routes through leisure overlays. Disposable profile only.
const OUT:="res://build/four/leisure/"

func snap(id:String):
	if not capture:return
	await RenderingServer.frame_post_draw
	var label:="after-"+str(root.size.x)+"-"+id
	check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,label)

func inspect(label:String):
	await super.inspect(label)
	var pane=game.ui.modal
	if not is_instance_valid(pane):return
	if is_instance_valid(game.ui.board) and game.ui.board.is_visible_in_tree():
		var height:float=game.ui.body.get_combined_minimum_size().y
		check(height<=600.,label+" no scrolling for core actions ("+str(height)+")")
	for button in pane.find_children("*","Button",true,false):
		if not button.is_visible_in_tree():continue
		var rect:Rect2=button.get_global_rect()
		check(Rect2(-.5,-.5,1281.,721.).encloses(rect),label+" visible "+button.text)
		var font:Font=button.get_theme_font("font")
		var px:int=button.get_theme_font_size("font_size")
		var needed:float=font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		check(needed<=button.size.x-7.,label+" room for "+button.text)

func cabinet_keys(pane,keys:Array):
	var settings=preload("res://ui/bindings.gd")
	var before:Dictionary=game.bindings
	var was_muted:bool=game.cues.muted
	for i in keys.size():
		game.bindings=before.duplicate()
		check(settings.assign(game.bindings,KEY_M,keys[i])=="" and settings.valid(game.bindings),"valid mute remap")
		await key(keys[i])
		if pane.sim.id=="pocket":
			check(pane.sim.last_key==i,"play on handheld "+str(i))
		else:
			check(pane.sim.pending==i,"probe pad "+str(i))
			await key(keys[i])
			check(pane.sim.pending==-1,"lift lead "+str(i))
		check(game.cues.muted==was_muted,"cabinet key takes priority over mute")
	game.bindings=before
	await choose("Reset")

func deliver(pane):
	await cabinet_keys(pane,[KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_Z,KEY_X])
	await super.deliver(pane)

func trace(pane):
	await cabinet_keys(pane,[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5])
	await tap(spot(pane,"pad0"))
	await tap(spot(pane,"pad1"))
	await tap(spot(pane,"link0"))
	check(pane.sim.warn and not pane.sim.patched,"do not bridge a conducting span")
	await slide(spot(pane,"pad2"),spot(pane,"pad3"))
	await snap("link")
	await tap(spot(pane,"link2"))
	check(pane.sim.patched and not pane.sim.done,"fit on the selected joint")
	await choose("Reset")
	await super.trace(pane)

func cool(pane):
	var power_at:=spot(pane,"load")
	await slide(power_at,power_at+Vector2.RIGHT*85.)
	check(not pane.sim.loaded,"release away from the load switch")
	await tap(power_at)
	check(pane.sim.loaded,"power button on the fan")
	await tap(power_at)
	check(not pane.sim.loaded,"switch back to idle")
	await super.cool(pane)

func select_blend():
	game.interact("coffee")
	await frames(3)
	var state:Dictionary=game.d.home
	var sips:int=state.coffee
	await choose("Decaf")
	check(state.coffee==sips and state.blend==2,"the next brew does not replace the current mug")
	var selected:Button=root.gui_get_focus_owner() as Button
	check(selected!=null and selected.text=="Decaf","keep focus on the selected tin")
	await inspect("decaf")
	await choose("House blend")
	await key(KEY_ESCAPE)

func rearrange():
	game.life._furniture("plant")
	await inspect("floor")
	var layout:Dictionary=game.d.home.decor.duplicate(true)
	var map=game.ui.modal.get_node("PlaceFurniture")
	await tap(map.global_position+map.pins.window)
	map=game.ui.modal.get_node("PlaceFurniture")
	check(map.selection=="lamp" and game.d.home.decor==layout,"choose a piece on the map")
	await tap(map.global_position+map.pins.leaf)
	map=game.ui.modal.get_node("PlaceFurniture")
	check(map.selection=="plant","select plant by its place")
	var target_spot:Vector2=map.global_position+map.pins.vinyl
	await slide(target_spot,map.global_position+map.pins.lounge)
	check(game.d.home.decor==layout,"do not drift between pads")
	await tap(target_spot)
	check(game.mode=="walk" and game.d.home.decor.places.plant=="vinyl","move via map")
	game.life._furniture("plant")
	await inspect("undo")
	await choose("Undo last")
	check(game.d.home.decor==layout and game.mode=="walk","map undo")
	await aim(Vector3(3.372,1.632,-.592),room.lounge.pieces.plant.position+Vector3.UP*.689)
	mouse(true,MOUSE_BUTTON_RIGHT)
	mouse(false,MOUSE_BUTTON_RIGHT)
	await inspect("list")
	check(game.mode=="panel","reopen placement from the plant")
	var shelf:="Move to   /   By the record shelf"
	for b in game.ui.modal.find_children("*","Button",true,false):
		if b.text!=shelf:continue
		var move:=InputEventMouseMotion.new()
		move.position=b.get_global_rect().get_center()
		move.global_position=move.position
		move.relative=move.position-Vector2(640,360)
		root.push_input(move,true)
		check(root.gui_get_hovered_control()==b and game.ui.modal.get_node("PlaceFurniture").hot=="vinyl","the matching pad lights up while hovering over the list")
	await choose(shelf)
	check(game.mode=="walk" and game.d.home.decor.places.plant=="vinyl","move via list "+str(game.d.home.decor.places)+" "+game.ui.result.text)
	game.life._furniture()
	await frames(3)
	await choose("Undo last")
	check(game.d.home.decor==layout,"list undo")
	await aim(Vector3(.34,1.63,-2.273),Vector3(.33,1.425,4.004))

func shot_action(id:String):
	var p=game.photos.screen
	await frames(2)
	check(p.areas.has(id),"camera control "+id)
	if p.areas.has(id):await tap(p.areas[id].get_center())

func camera():
	var p=game.photos
	check(p.folder.begins_with("res://build/three/camera/roll-"),"gallery fixture location")
	var at:Transform3D=room.camera.global_transform
	await key(KEY_F8)
	check(game.mode=="photo" and p.view.current,"finder")
	if game.mode!="photo":return
	if capture:
		await key(KEY_TAB)
		check(p.screen.focus=="time","finder keyboard order")
		await key(KEY_ENTER)
		check(p.tint==1,"finder keyboard choice")
		await key(KEY_LEFT)
		var pos:Vector2=p.screen.areas.grid.get_center()
		mouse(true,MOUSE_BUTTON_LEFT,pos)
		mouse(false,MOUSE_BUTTON_RIGHT,pos)
		check(not p.screen.grid and p.screen.pressed=="grid","foreign release ignored")
		p.screen.cancel()
		mouse(false,MOUSE_BUTTON_LEFT,pos)
		check(not p.screen.grid,"focus loss cancels")
		await shot_action("grid")
		await shot_action("time")
	else:
		await key(KEY_G)
		await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await snap("camera")
	await key(KEY_H)
	check(p.screen.clean,"hide finder")
	await key(KEY_ESCAPE)
	check(not p.screen.clean,"unhide finder")
	if capture:
		var count:int=p.images.size()
		var expected:Dictionary=game.d.duplicate(true)
		expected.skill.merits.flags.photo=true
		await shot_action("take")
		for i in 100:
			if not p.saving:break
			await process_frame
		check(p.images.size()==count+1,"one print")
		check(game.d==expected,"only the photo milestone changes")
		await shot_action("roll")
		check(is_instance_valid(p.archive) and p.archive.get_size()==Vector2(2560,1440),"full resolution print")
		if p.archive:
			await shot_action("frame")
			check(p.pinned==p.shot,"framed")
			await snap("album")
			await shot_action("hide")
			await snap("print")
			await key(KEY_ESCAPE)
			await shot_action("frame")
			check(not p.pinned,"restore")
			await shot_action("back")
			await shot_action("take")
			for i in 100:
				if not p.saving:break
				await process_frame
			await shot_action("roll")
			var new_shot:String=p.shot
			var frame_at:Vector2=p.screen.areas.frame.get_center()
			mouse(true,MOUSE_BUTTON_LEFT,frame_at)
			await key(KEY_RIGHT)
			mouse(false,MOUSE_BUTTON_LEFT,frame_at)
			check(p.shot!=new_shot and p.pinned=="","stale frame click discarded")
			await snap("browse")
			await shot_action("prev")
			check(p.shot==new_shot,"previous print")
			await shot_action("next")
			check(p.shot!=new_shot,"next print")
			await shot_action("back")
			check(game.d==expected,"album leaves save state alone")
	if capture:await shot_action("exit")
	else:await key(KEY_F8)
	check(game.mode=="walk" and at.is_equal_approx(room.camera.global_transform),"restore camera")

func music():
	game.interact("radio")
	await inspect("stereo")
	check(game.mode=="radio","radio")
	await choose("Hip-hop")
	await inspect("hip")
	check(game.cues.track==12 and game.cues.channel==2,"genre activation")
	await choose("Pause")
	check(game.cues.paused,"pause music")
	await choose("Play")
	await choose("Country")
	await choose("More tracks")
	await inspect("country")
	await choose("25")
	check(game.cues.track==24,"last record")
	await choose("Next track")
	await key(KEY_M)
	await inspect("muted")
	check(game.radio._sound.text=="Unmute all" and game.cues.muted,"keyboard mute visible")
	await key(KEY_M)
	await playlist()
	await key(KEY_ESCAPE)
	check(game.mode=="walk","leave radio")

func playlist():
	var r=game.radio
	check(game.cues.track==19,"country wraps")
	await choose("All")
	for i in 3:await choose("Earlier")
	await choose("01")
	check(game.cues.track==0 and game.cues.song()=="Sunpatch","back to first song")
	for i in 2:await choose("Next track")
	check(game.d.skill.merits.tracks.size()==5,"five manual choices credited")
	var tracks:Dictionary=game.d.skill.merits.tracks.duplicate()
	await choose("More tracks")
	r._more.grab_focus()
	game.cues.next_song(1,true)
	await frames(2)
	check(r._more.has_focus() and r.page==1 and r.queued==3,"track changes preserve browsing")
	check(game.d.skill.merits.tracks==tracks,"automatic song earns no credit")
	await choose("Repeat off")
	check(game.cues.repeating,"repeat on")
	await choose("Repeat one")
	check(not game.cues.repeating,"repeat off")
	var bar:Rect2=r._volume.get_global_rect()
	await tap(bar.position+Vector2(9,20))
	check(game.cues.levels.Music==0 and r.percent.text=="0%","minimum level")
	await tap(bar.get_center())
	check(game.cues.levels.Music==50,"slider midpoint")
	await key(KEY_RIGHT)
	check(game.cues.levels.Music==51,"keyboard volume")
	await choose("Mute all")
	check(game.cues.muted,"mute master")
	await choose("Unmute")
	check(not game.cues.muted,"unmute master")
	await snap("levels")
	var channels:Array=game.cues.CHANNELS
	for channel in channels.size():
		await choose(channels[channel])
		for _i in 5:
			if not r.page:break
			await choose("Earlier")
		var visible_ids:=[]
		for _i in 5:
			var entries:=0
			for i in r._rows.size():
				var b:Button=r._rows[i]
				if not b.visible:continue
				var id:int=r._ids[i]
				check(b.text.begins_with("%02d"%[id+1]) and b.text.ends_with(game.cues.TITLES[id]),"track label "+str(id))
				visible_ids.append(id)
				entries+=1
			check(entries>=3 and entries<=5,"balanced "+str(channels[channel])+" page")
			if r._more.disabled:break
			await choose("More tracks")
		check(visible_ids==game.cues.playlist(channel),"playlist coverage "+str(channels[channel]))
		if channel==1:await snap("lofi")
	check(game.d.skill.merits.tracks==tracks,"a genre selection is not a manual request")
	await choose("All")
	await choose("Previous")
	await choose("Back to the garage")
	check(game.mode=="walk","stereo button exits")
	game.interact("radio")
	await frames(2)
	check(root.gui_get_focus_owner()==r._transport,"new session starts on the playback control")

func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	clean()
	game=Scene.instantiate()
	root.add_child(game)
	room=game.garage
	life=room.living
	props=life.props
	game.shop.save_path=OWN
	game.start(false)
	await frames(3)
	await key(KEY_ESCAPE)
	check(room.station()=="door","morning switch")
	await aim(Vector3(.34,1.63,-2.273),Vector3(.33,1.425,4.004))
	for id in ["coffee","thing:can","local:cart","local:stock","local:toolkit"]:
		game.interact(id)
		await inspect(id.replace(":","-"))
		if game.mode!="walk":await key(KEY_ESCAPE)
	await select_blend()
	await rearrange()
	await music()
	await camera()
	await approach(Vector3(3.672,1.632,2.528),Vector3(4.346,.709,3.597),"switch:case_l")
	await frames(20)
	await exercise("compact")
	await exercise("circuit")
	game.interact("switch:case_r")
	await frames(28)
	await exercise("pocket")
	await exercise("fan")
	print("Leisure overlays ",checks," checks, ",errors," errors")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	clean()
	quit(int(errors>0))
