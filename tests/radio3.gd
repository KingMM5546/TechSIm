extends SceneTree
## Exercise every local deck and transcript without reading personal settings.
const Mix=preload("res://audio/cues.gd")
const Lines=preload("res://audio/dialogue.gd")
var errors:=0
var checks:=0
var seconds:=0.

func _initialize():
	if not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	run.call_deferred()

func expect(ok:bool,detail:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<12:printerr("FAIL ",detail)

func run():
	var m:=Mix.new()
	root.add_child(m)
	await process_frame
	expect(m.song()=="Sunpatch" and m.channel==0 and m.running(),"original opening")
	var names:Dictionary={}
	for i in 4:
		var ids:=m.playlist(i)
		expect(ids.size()==[25,12,7,6][i],"genre count")
		for index in ids:
			m.tune(index,i)
			var deck:AudioStreamPlayer=m.decks[m.deck]
			expect(deck.playing and deck.stream.get_length()>24.,"song "+str(index))
			expect(deck.stream.resource_path==Mix.DIRECTORY+Mix.TRACKS[index]+".ogg","correct audio")
			expect(m.song()==Mix.TITLES[index] and m.channel==i and m.track==index,"correct tune")
			m._process(.5)
			expect(deck.volume_db>-30 and not m.decks[1-m.deck].playing,"other deck fades")
			if not i:
				expect(not m.song() in names,"unique song names")
				names[m.song()]=index
				seconds+=deck.stream.get_length()
			await process_frame
		m.next_song(1,true)
		expect(m.track==ids[0],"station wraps")
		m.next_song(-1)
		expect(m.track==ids.back(),"back wraps")
	expect(names.size()==25 and seconds>3050,"full duration")
	m.tune(6,1)
	m.repeating=true
	m.next_song(1,true)
	expect(m.track==6,"automatic repeat")
	m.next_song()
	expect(m.track==7,"manual skip during repeat")
	m.pause_song()
	m.adjust("Music",39)
	m.muted=true
	var cfg:=ConfigFile.new()
	m.save_levels(cfg)
	m.pause_song()
	m.tune(24,3)
	m.repeating=false
	m.adjust("Music",100)
	m.muted=false
	m.configure(cfg)
	expect(m.track==7 and m.channel==1 and m.paused and m.muted and m.repeating,"config restored")
	expect(m.levels.Music==39 and m.decks[m.deck].stream_paused and not m.running(),"saved volume and pause")
	m.muted=false
	m.pause_song()
	expect(m.running(),"resume")
	m.tune(19,1)
	expect(m.track==7 and m.channel==1,"wrong genre refused")
	m.adjust("Music",0)
	expect(not m.running() and AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"mute music only")
	var speech:=0
	for actor in Lines.LINES:
		for i in 3+Lines.Alt.LINES[actor].size():
			var path:=Lines.path(actor,i)
			var clip:=load(path) as AudioStreamWAV
			expect(clip and clip.get_length()>.12 and clip.get_length()<9.,"recording "+path)
			expect(Lines.line(actor,i).length()>1,"subtitle "+path)
			speech+=1
			if i==3:
				expect(m.speak(actor,i)>0.,"new voice audible")
				expect(m.current_line==path,"matched voice")
				expect(m.speak(actor,i)==0.,"avoid repeated greetings")
		await process_frame
	m.adjust("Voices",0)
	expect(m.speak("Rosa",5)==0.,"separate voice volume")
	expect(speech==128,"dialogue count")
	m.play("bell")
	expect(m.voices.bell[0].stream.resource_path.ends_with("/arrival.wav") and m.voices.bell[0].pitch_scale==1.,"approved chrome bell")
	for id in m.voices:
		for player in m.voices[id]:expect(player.stream.get_length()>.008,"valid cue "+id)
	print("Radio ",names.size()," tracks / ",seconds," s. ",speech," lines / ",m.voices.size()," action cues")
	print("Mix ",checks," checks, ",errors," errors.")
	m.shutdown()
	OS.delay_msec(180)
	m.queue_free()
	await process_frame
	quit(1 if errors else 0)
