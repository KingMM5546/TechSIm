extends SceneTree
## A short offline mix check through the actual in-game buses. Music and
## workshop ambience are the existing local files. Use real time, no fixed fps.
const Mixer=preload("res://audio/cues.gd")
var cues
var recorder:=AudioEffectRecord.new()
var start:int

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func beat(cue:String,delay:float):
	if cue:
		print("Cue ",cue," ",(Time.get_ticks_msec()-start)*.001)
		cues.play(cue)
	await create_timer(delay).timeout

func talk(who:String,id:int):
	var seconds:float=cues.speak(who,id)
	print("Voice ",who," ",id," at ", (Time.get_ticks_msec()-start)*.001," dur ",seconds)
	await create_timer(seconds+.34).timeout

func run():
	cues=Mixer.new()
	root.add_child(cues)
	cues.rng.seed=225
	cues.scene="walk"
	recorder.format=AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0,recorder)
	await create_timer(1.9).timeout
	recorder.set_recording_active(true)
	start=Time.get_ticks_msec()
	await beat("",.32)
	await beat("bell",1.08)
	cues.scene="pause"
	await beat("intake",.06)
	await talk("Maya",0)
	await beat("ticket",.89)
	cues.scene="bench"
	await beat("bench_in",.55)
	await beat("driver",.43)
	await beat("turn_park1",.57)
	await beat("tweezers",.55)
	await beat("connect",.65)
	cues.scene="pause"
	await beat("pickup_counter",.12)
	await talk("Maya",1)
	await beat("paid",.22)
	await talk("Maya",2)
	await beat("phone",.15)
	await talk("Kit",0)
	await beat("supply",.84)
	await beat("driver_order",.86)
	await beat("door_close",1.78)
	await talk("Rosa",1)
	await beat("rent",.32)
	await talk("Rosa",2)
	await beat("",.78)
	recorder.set_recording_active(false)
	var wav:=recorder.get_recording()
	AudioServer.remove_bus_effect(0,0)
	print("Length ",wav.get_length())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/two"))
	var result:=wav.save_to_wav("res://build/two/Counter-Mix.wav")
	cues.shutdown()
	await create_timer(.25).timeout
	cues.queue_free()
	await process_frame
	await process_frame
	quit(result)
