extends "res://tests/instruments_lesson.gd"
## Shipping input and local test measurements. A controls lookup can never
## record a sample. A ticket, focus loss or exit must still discard it.
const Lines=preload("res://audio/player_lines.gd")
var dock
var box
var voice
var drawn:=-1

func trace(label:String):
	print("CONTEXT ",label," frame=",Engine.get_process_frames()," mode=",game.mode,
		" test=",box.now()," sample=",box.meter.detail," record=",dock.available("record"),
		" stage=",game.bench.r.stage," expected=",voice.context()," caption=",voice._caption)

func lookup(resume_button:=false):
	var screen:String=box.now()
	var reading:String=box.meter.detail
	var settled:bool=not box.meter.pressed and box.meter._held_keys.is_empty()
	var book:Dictionary=game.bench.r.casefile.duplicate(true)
	var mount=box.deck
	var frame:=Engine.get_process_frames()
	await key(KEY_F1)
	expect(game.mode=="controls" and dock.frozen and not dock.visible,"F1 hides dock")
	expect(not dock.available("record") and not dock.armed and not box.keyboard_live,"no input behind help")
	expect(not box.meter.pressed and not box.meter.latched and box.meter._held_keys.is_empty(),"release held inputs")
	await frames(34)
	if resume_button:await button("Resume repair")
	else:await key(KEY_F1)
	trace("resume")
	expect(game.mode=="bench" and dock.visible and not dock.frozen,"resume bench")
	expect(box.now()==screen and box.deck==mount,"resume same instrument")
	if settled:expect(box.meter.detail==reading,"resume same reading")
	expect(game.bench.r.casefile==book,"help made no case changes")
	print("HELP lookup duration in process frames ",Engine.get_process_frames()-frame)

func readings():
	await Driver.press(self,"connect")
	await Driver.press(self,"response")
	await Driver.press(self,"face0")
	expect(box.meter.progress>0. and not dock.available("record"),"partial controller sample")
	await lookup(true)
	if errors:return
	await frames(25)
	expect(voice.visible and voice.last=="test_pad" and not voice.echo,"live automatic input guidance")
	await Driver.response(self)
	expect(box.meter.detail.begins_with("20 / 20") and dock.available("record"),"completed sample held")
	expect(not voice.visible and not voice.remain,"automatic directions end at capture")
	await snap("ready")
	await replay("test_pad")
	expect(voice.visible and dock.available("record"),"held reading still supports requested instructions")
	var record:=Driver.point(self,"record")
	mouse(record,true)
	expect(dock.armed=="record","real pending click")
	await lookup()
	if errors:return
	mouse(record,false)
	await frames(3)
	expect(dock.available("record") and game.bench.r.casefile.before.is_empty(),"late release cannot record")
	await Driver.press(self,"guide")
	expect(box._guide and voice.visible and voice.last=="test_pad","guide remains available after capture")
	await key(KEY_ESCAPE)
	expect(dock.available("record"),"guide preserved the sample")
	await lookup(true)
	await key(KEY_TAB)
	var focused:String=dock.focus
	await key(KEY_SLASH)
	expect(game.mode=="controls","alternate help key works on the dock")
	await key(KEY_ENTER)
	expect(game.mode=="bench" and focused and dock.focus==focused and dock.available("record"),"resume preserves keyboard focus")
	await snap("resumed")
	await Driver.press(self,"record")
	expect(game.bench.r.casefile.before=={"response":true},"exactly one explicit record")
	await Driver.press(self,"load")
	await Driver.press(self,"plus")
	await Driver.press(self,"plus")
	var p:=Driver.point(self,"apply")
	mouse(p,true)
	await frames(4)
	expect(box.meter.latched and box.meter.progress>0.,"load in progress")
	await lookup()
	mouse(p,false)
	await frames(34)
	expect(not box.meter.complete and box.meter.progress==0.,"help disarmed the load")
	expect(Bindings.assign(game.bindings,KEY_J,KEY_RIGHT)=="","bind ticket to arrow")
	game.apply_preferences()
	await key(KEY_RIGHT)
	expect(game.mode=="bench" and box.meter.setting==3,"meter arrow still adjusts load")
	expect(Bindings.assign(game.bindings,KEY_J,KEY_N)=="","rebind work order")
	game.apply_preferences()
	await key(KEY_J)
	expect(game.mode=="bench","old shortcut inactive")
	await key(KEY_N)
	expect(game.mode=="order" and dock.frozen,"remapped work order opens")
	await key(KEY_ESCAPE)
	await Driver.settle(self)
	expect(box.now()=="list" and not box.deck,"ticket cancels live measurement")
	await Driver.press(self,"response")
	await Driver.press(self,"face0")
	await key(KEY_F1)
	dock.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await key(KEY_ESCAPE)
	await Driver.settle(self)
	expect(box.now()=="list" and not box.deck,"focus loss during help resets the instrument")
	for id in ["supply","path","visual","load"]:await Driver.test(self,id)
	if errors:return
	await Driver.diagnose(self,2)
	expect(box.failures and Fault4.ready(game.bench.r),"wrong answer with all five readings")
	await replay("report")
	await snap("five")
	await Driver.press(self,"fault0")
	await Driver.press(self,"submit")
	await frames(4)
	expect(game.mode=="lesson","retry from existing evidence")
	await button("Back to the repair")

func replay(id:String):
	var start:=Engine.get_process_frames()
	drawn=-1
	if capture:
		voice.draw.connect(func():drawn=Engine.get_process_frames(),CONNECT_ONE_SHOT)
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_F3
	event.keycode=KEY_F3
	event.pressed=true
	root.push_input(event,true)
	expect(voice.context()==id and voice.last==id and voice._caption==Lines.LINES[id][0],"current transcript "+id)
	expect(game.cues.instruction==id and game.cues.narration.playing,"current recording "+id)
	var state:=Engine.get_process_frames()
	event.pressed=false
	root.push_input(event,true)
	if capture:
		await RenderingServer.frame_post_draw
		expect(drawn>=start and drawn<=start+1,"caption drawn on the first rendering pass")
	print("REPLAY ",id," event frame=",start," state frame=",state," caption draw frame=",drawn)
	await frames()

func repair():
	await key(KEY_X)
	await key(KEY_1)
	game.assist=false
	game.apply_preferences()
	await turn("screw0",true)
	await frames(40)
	expect(voice.visible and voice.last=="way" and game.bench.r.turns.count(2)==4,"wrong direction offers a correction")
	await key(KEY_SPACE)
	expect(not voice.sticky and not voice.visible,"putting down the driver clears the correction")
	await replay("tool_driver")
	game.assist=true
	game.apply_preferences()
	await key(KEY_1)
	for i in 8:await key(KEY_ENTER)
	await key(KEY_2)
	await frames(39)
	expect(voice.visible and voice.last=="access_pick" and not voice.echo,"automatic assisted pick cue")
	var steps:=0
	while game.bench.r.stage=="loosen" and steps<60:
		await key(KEY_ENTER)
		steps+=1
		if game.bench.r.stage=="loosen":expect(voice.context()=="access_pick","assisted steps are continuous")
	trace("opened")
	expect(game.bench.r.stage=="inside" and voice.context()=="plug","plug is next")
	expect(not voice.visible and not voice._caption and not voice.remain,"seam cue withdrawn within two frames")
	await frames(6)
	expect(not game.cues.narration.playing and not voice.visible,"fade completes before the next automatic cue")
	await snap("opened")
	await key(KEY_SPACE)
	await click(target("motor_l"))
	expect(game.bench.r.removed==["motor_l"],"real module in tray")
	await replay("together")
	await snap("loose_motor")
	await key(KEY_T)
	await click(target("motor_l"))
	expect(game.bench.r.removed.is_empty() and not voice.visible,"module cue withdrawn")
	await replay("plug")
	await key(KEY_C)
	await key(KEY_3)
	await key(KEY_ENTER)
	expect(game.bench.r.connected and not voice.visible and voice.context()=="lead","no plug cue over routing")
	await replay("lead")
	await key(KEY_2)
	await key(KEY_ENTER)
	expect(game.bench.r.routed and not voice.visible and voice.context()=="tool_cover","no lead cue over cover")
	await key(KEY_T)
	await key(KEY_SPACE)
	await key(KEY_ENTER)
	await key(KEY_1)
	expect(voice.context()=="loose","empty holes need a screw")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	expect(1 in game.bench.r.turns and game.bench.selected<0,"partly seated screw")
	await replay("assist")
	for i in 16:
		if game.bench.r.stage!="tighten":break
		await key(KEY_ENTER)
	trace("retest")
	expect(game.bench.r.stage=="test" and voice.context()=="retest" and not voice.visible,"clean retest prompt")
	expect(Journal.valid(game.d),"valid after assistance")

func keyboard():
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	await button("Practice")
	await button(Catalog.DEVICE.keyboard)
	await button("Choose a fault")
	await button(Fault4.Book.title("keyboard",0))
	await button("Begin practice")
	await frames(6)
	dock=game.dock
	box=dock.instruments
	voice=game.guide_voice
	await key(KEY_G)
	await Driver.press(self,"connect")
	await Driver.press(self,"response")
	await Driver.press(self,"type")
	await key(KEY_J)
	await key(KEY_SLASH)
	expect(box.keyboard_live and box.meter._visited_keys.has("keyJ") and box.meter._visited_keys.has("key/"),"typing owns J and slash in the keyboard test")
	var held:=InputEventKey.new()
	held.keycode=KEY_F
	held.physical_keycode=KEY_F
	held.pressed=true
	root.push_input(held,true)
	expect(box.meter._held_keys.has("keyF"),"F down")
	await lookup()
	held.pressed=false
	root.push_input(held,true)
	expect(not box.meter._held_keys and not box.meter._visited_keys.has("keyF"),"released key cannot finish a canceled press")
	await key(KEY_J)
	expect(game.mode=="order" and game.practice.active,"ticket available outside typing in practice")

func run():
	capture=false
	await first_lesson()
	if errors:return
	capture=DisplayServer.get_name()!="headless"
	folder="res://build/four/help/"+str(OS.get_process_id())+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game.assist=true
	game.apply_preferences()
	game.cues.adjust("Voices",0)
	dock=game.dock
	box=dock.instruments
	voice=game.guide_voice
	print("HELP run ",folder," seed ",game.d.seed_value)
	await readings()
	if errors:return
	await repair()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	clean()
	await keyboard()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS bench context ",count," failures ",errors)
	quit(1 if errors else 0)
