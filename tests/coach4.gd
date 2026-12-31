extends "res://tests/build3.gd"
## Accessibility and first-encounter checks use a new career. Drives the
## tester, all four fasteners, the pick, a retest and the actual return.
const Lines4=preload("res://audio/player_lines.gd")
var voice
var mixer

func snap(label:String):
	folder="res://build/four/coach"+str(DisplayServer.window_get_size().x)+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await super(label)

func script_checks():
	var all:Dictionary=Lines4.LINES
	expect(all.size()==171,"171 individual player cues")
	for kind in Catalog.MODEL:
		expect("fix_"+kind in all and "test_"+kind in all,"repair and test guidance "+kind)
	for key0 in all:
		var path:="res://assets/audio/coach/"+str(key0)+".ogg"
		var stream:=load(path) as AudioStreamOggVorbis
		expect(stream and not stream.loop and absf(stream.get_length()-all[key0][1])<.025,"offline duration "+str(key0))
		expect(all[key0][0].length()>8,"transcript "+str(key0))
	expect(not mixer.narrate("none"),"unknown cue")

func layout_checks():
	for key0 in Lines4.LINES:
		if key0.begins_with("scene_") or key0.begins_with("spec"):continue # Separate chapter and contract layouts.
		voice._caption=Lines4.LINES[key0][0]
		voice._position()
		var area:Rect2=voice._region
		expect(Rect2(0,0,1280,720).encloses(area),"captions onscreen "+key0)
		if game.mode=="lesson":
			expect(Rect2(44.,610.,618.,97.).encloses(area),"clear left plate "+key0+" "+str(area))
		elif game.mode=="bench" and game.bench.dock_open:
			expect(area.end.x<=947.,"clear instrument "+key0)
	voice.dismiss(true)

func say_line(id:String,label:String):
	if errors:return
	expect(voice.context()==id,"expected "+id+" in "+game.mode+", got "+voice.context())
	if errors:return
	await key(KEY_F3)
	print("Replay ",id," visible=",voice.visible," spoken=",mixer.instruction," playing=",mixer.narration.playing," line=",voice._caption," state=",voice.token," remaining=",voice.remain)
	expect(voice.visible and mixer.instruction==id and mixer.narration.playing and voice._caption==Lines4.LINES[id][0],"caption and replay "+id)
	await snap(label)

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	voice=game.guide_voice
	mixer=game.cues
	mixer.speaker.stop()
	script_checks()
	layout_checks()
	if errors:return
	await say_line("connect","g01_input")
	var replayed:int=mixer.played.get("res://assets/audio/coach/connect.ogg",0)
	voice.dismiss(true)
	await frames(23)
	expect(mixer.played.get("res://assets/audio/coach/connect.ogg",0)==replayed,"no chatter while idle")
	await key(KEY_F3)
	expect(mixer.played.get("res://assets/audio/coach/connect.ogg",0)==replayed+1,"repeat after played")
	expect(mixer.speak("Maya",7)>0.,"customer interrupted")
	expect(not mixer.narration.playing and mixer.speaker.playing,"customer priority")
	voice.advance(.04)
	expect(not voice.visible,"caption idle during dialogue")
	mixer.speaker.stop()
	game.read_aloud=false
	await key(KEY_F3)
	expect(not mixer.narration.playing and voice.visible,"text only")
	game.subtitles=false
	game.read_aloud=true
	await key(KEY_F3)
	expect(mixer.narration.playing and not voice.visible,"voice only")
	mixer.muted=true
	await key(KEY_F3)
	expect(not mixer.narration.playing and voice.visible,"fallback transcript on demand")
	mixer.muted=false
	game.subtitles=true
	game.coach=false
	await Meter.press(self,"connect")
	await frames(15)
	expect(voice.context()=="maya" and not voice.visible,"automatic lessons opt out")
	await say_line("maya","g02_maya")
	game.coach=true
	await Meter.press(self,"supply")
	await frames(10)
	expect(voice.context()=="supply","supply cue")
	await say_line("supply","g03_supply")
	await Meter.press(self,"feed")
	await Meter.path(self,[Meter.point(self,"black"),Meter.point(self,"input")])
	expect(voice.context()=="polarity","recover from wrong reference")
	await Meter.path(self,[Meter.point(self,"black"),Meter.point(self,"common")])
	await Meter.path(self,[Meter.point(self,"red"),Meter.point(self,"input")])
	expect(voice.context()=="far_check","input reading asks for output")
	await say_line("far_check","g03b_input")
	await Meter.path(self,[Meter.point(self,"red"),Meter.point(self,"output")])
	expect(game.dock.available("record"),"both rails")
	await Meter.press(self,"record")
	await say_line("maya_supply","g04_five_volts")
	await Meter.press(self,"response")
	expect(not game.ui.note.visible or game.ui.result.text!=game.bench.last_reading_note,"previous meter result cleared")
	await say_line("unplugged","g05_power_off")
	await Meter.measure(self,"response")
	await Meter.press(self,"record")
	await Meter.test(self,"visual")
	await Meter.diagnose(self,0)
	await frames(5)
	if game.mode!="lesson" and game.bench.wide:await Meter.press(self,"isolate")
	expect(game.mode=="lesson","first evidence lesson")
	if errors:return
	layout_checks()
	await say_line("fix_pad","g06_finding")
	await button("Back to the repair")
	if game.bench.r.stage=="isolate":await Meter.press(self,"isolate")
	await frames(3)
	expect(game.bench.r.stage=="loosen","power off")
	await key(KEY_X)
	await key(KEY_1)
	await say_line("driver","g07_circle")
	for i in 4:await turn("screw"+str(i))
	expect(game.bench.r.turns==[0,0,0,0],"screws parked")
	await say_line("tool_pick","g08_pick_up")
	await key(KEY_2)
	await say_line("pick","g09_rim")
	var b=game.bench
	var curve:PackedVector2Array=b.seam_path()
	motion(curve[0])
	mouse(curve[0],true)
	for i in range(1,32):motion(curve[i],MOUSE_BUTTON_MASK_LEFT)
	await snap("g10_along")
	motion(curve[93],MOUSE_BUTTON_MASK_LEFT)
	expect(b.seam_active() and b.pick_motion.slipped,"rejected shortcut")
	await say_line("pick_lost","g11_lost")
	mouse(active_cursor,false)
	await frames()
	await say_line("resume_pick","g12_resume")
	expect(preload("res://tests/seam4_input.gd").trace(b),"manual recovery")
	await frames(52)
	print("Natural guide ",voice.token," / ",voice._shortcut," / ",voice.remain)
	expect(voice.visible and voice._shortcut=="3","natural prompt gives bound tweezers key")
	await snap("g13a_key")
	await say_line("plug","g13_plug")
	expect(voice._shortcut=="","a requested replay is uncluttered")
	await key(KEY_SPACE)
	motion(target("plug"))
	await key(KEY_C)
	await key(KEY_3)
	await click(target("plug"),target("socket"))
	expect(b.r.connected,"plug connected")
	await say_line("lead","g14_wire")
	await key(KEY_2)
	await click(target("lead"))
	await key(KEY_ESCAPE)
	await key(KEY_T)
	await key(KEY_SPACE)
	await say_line("cover","g15_cover")
	await click(target("cover"))
	await key(KEY_X)
	await key(KEY_1)
	await say_line("loose","g16_match")
	for i in 4:
		await click(target("slot"+str(Fasteners.owner(b.r,i))))
		expect(game.ui.paper.info.tool.begins_with(Fasteners.code(b.r,b.selected)),"held fastener decoded")
		if not i:await say_line("screw_in","g17_tighten")
		await turn("screw"+str(i))
	await say_line("retest","g18_retest")
	await verify("g19_verified")
	if errors:return
	await interact("shelf")
	await button("Store and notify")
	await collect("g20_return")
	if errors:return
	mixer.speaker.stop()
	await frames(15)
	await say_line("earned","g21_paid")
	expect(game.shop.achievements.count()>0,"achievement paid")
	game.ui.note.hide()
	game.ui.paper.talk_time=0.
	await frames(14)
	var q=game.receipts
	expect(q.visible and q.current and not q.current.bonus,"profile receipt in room")
	await snap("g22_earned")
	var shown:int=q.shown
	var queued:Array=q.pending.duplicate(true)
	print("Earned ",q.current," waiting ",queued)
	game.persist()
	game.persist()
	expect(q.pending==queued and q.shown==shown,"no new receipts from repeated saving")
	for i in queued.size():
		q.advance(6.)
		q.advance(.6)
		expect(q.visible and q.current==queued[i],"next unlock in order")
		await snap("g22_more"+str(i))
	q.advance(6.)
	q.advance(.6)
	expect(not q.visible and shown+queued.size()==q.shown,"only original distinct receipts shown")
	await key(KEY_ESCAPE)
	expect(not voice.visible and not q.visible,"no narration behind pause")
	await button("Achievements")
	var journal=game.front._badge
	expect(journal.recent and journal.subset[journal.selection].earned,"most recent achievement after payment")
	await button(journal.categories[(journal.index+1)%journal.categories.size()])
	await button("Latest earned")
	expect(journal.subset[journal.selection].id==journal.recent.id,"jump back to newest")
	# When the window reacquires the OS pointer, a stationary cursor can
	# enter a different tile. Only real motion should take over navigation.
	var other:int=(journal.selection+3)%journal.grid.size()
	var still:=InputEventMouseMotion.new()
	still.position=journal.grid[other].get_global_rect().get_center()
	still.global_position=still.position
	root.push_input(still,true)
	await frames(1)
	expect(journal.subset[journal.selection].id==journal.recent.id,"parked pointer keeps the latest badge")
	motion(still.position+Vector2(3.,0.))
	await frames(1)
	expect(journal.selection==other,"real motion updates the badge")
	await button("Latest earned")
	expect(journal.subset[journal.selection].id==journal.recent.id,"latest after genuine hover")
	await snap("g23_progress")
	await key(KEY_ESCAPE)
	expect(game.mode=="pause","return from achievements")
	var paid_plays:int=mixer.played.get("res://assets/audio/coach/earned.ogg",0)
	await button("Save and return to title")
	expect(not game.started and not q.pending and not q.visible,"cleared on title")
	await button("Continue")
	await frames(16)
	expect("earned" in voice.heard and paid_plays>0 and mixer.played.get("res://assets/audio/coach/earned.ogg",0)==paid_plays,"no repeated payment cue on resume")
	if voice.visible:expect(voice.last!="earned","any current hint covers another action")
	await finish()

