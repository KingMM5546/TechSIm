extends "res://tests/live4.gd"
## Diagnostic returns. Read actual PCM on the muted Tools channel. Trials
## use individual controls only and never record system or microphone audio.
var measured:={}
var tools:int
var owned:bool
var prior_mute:bool
var group:AudioStreamPlayer

func _open(v:int):
	context="Lark "+str(v)
	await setup("synth",maxi(0,v),v<0)
	await Route.press(self,"connect")
	if b.wide and v<0:await Route.press(self,"isolate")
	await Route.press(self,"response")
	if errors:return
	group=dock.instruments.deck.driver._tone
	expect(group.bus==&"Tools" and group.stream==null,"clean setup on the tools bus")

func _probe(id:String,expected:float):
	await Route.press(self,id)
	if errors:return
	if expected<=0.:
		expect(not group.playing and group.stream==null,"silent on "+id)
		return
	var wav:=group.stream as AudioStreamWAV
	expect(wav!=null and not wav.stereo and wav.format==AudioStreamWAV.FORMAT_16_BITS,"single diagnostic channel "+id)
	if errors:return
	var bytes:=wav.data
	var peak:=0
	var edges:=PackedInt32Array()
	var last:=0
	for i in bytes.size()/2:
		var level:=bytes.decode_s16(2*i)
		peak=maxi(peak,absi(level))
		if level>0 and last<=0:edges.append(i)
		last=level
	expect(peak<=2290 and peak>=1950 and last==0 and bytes.decode_s16(0)==0,"bounded, zero ended PCM "+id)
	expect(wav.get_length()<.23 and edges.size()>=21,"short audible return "+id)
	if errors:return
	var hz:=float(wav.mix_rate)*(edges.size()-3)/(edges[-2]-edges[1])
	expect(absf(hz/expected-1.)<.001,"pitch error "+str(hz)+" / "+str(expected))
	measured[id]=hz

func _references()->Array:
	# Let the temporary .values() array leave scope before counting refs.
	var clips:=[]
	for wav in dock.instruments.deck.driver._monitor_samples.values():
		clips.append(weakref(wav))
	return clips

func _close():
	var recent=weakref(group)
	var clips:=_references()
	await Route.press(self,"list")
	group=null
	await frames()
	expect(recent.get_ref()==null,"monitor no longer attached after leaving the test")
	# Account for audio callbacks that retire streams on a real clock.
	var until:=Time.get_ticks_msec()+850
	while clips.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<until:
		await process_frame
		OS.delay_msec(3)
	var pending:int=clips.filter(func(w):return w.get_ref()!=null).size()
	print("MONITOR released ",clips.size()-pending," / ",clips.size()," after ",Time.get_ticks_msec()+850-until," ms")
	expect(not pending,"stopped PCM released")

func run():
	tools=AudioServer.get_bus_index(&"Tools")
	owned=tools<0
	if owned:
		AudioServer.add_bus()
		tools=AudioServer.bus_count-1
		AudioServer.set_bus_name(tools,&"Tools")
	prior_mute=AudioServer.is_bus_mute(tools)
	AudioServer.set_bus_mute(tools,true)
	await _open(7)
	if errors:return
	await _probe("tone0",440.)
	await _probe("note0",130.81278)
	await _probe("note0",0.)
	await _probe("note0",130.81278)
	await _probe("note24",0.)
	await _probe("tone0",440.)
	await _close()
	await _open(0)
	if errors:return
	await _probe("note12",261.62557)
	await _probe("note13",0.)
	await _probe("note24",0.)
	await _probe("tone0",440.)
	await _close()
	await _open(-1)
	if errors:return
	for i in 25:
		await _probe("note"+str(i),130.81278265*pow(2.,i/12.))
		if errors:return
	for i in 8:await _probe("tone"+str(i),440.)
	expect(measured.size()==33 and dock.available("record"),"all physical switches driven")
	expect(dock.instruments.meter._events==25,"reference pads are not note presses")
	await _close()
	if errors:return
	AudioServer.set_bus_mute(tools,prior_mute)
	if owned:AudioServer.remove_bus(tools)
	ui.free()
	b.free()
	await create_timer(.04).timeout
	print("PASS diagnostic returns ",count," checks, all ",measured.size()," controls")
	quit()
