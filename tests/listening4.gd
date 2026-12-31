extends "res://tests/live4_signal_feedback.gd"
## Replay identical physical checks before and after service. No save files.
const Sample=preload("res://ui/meters/sample_log.gd")
const Notes=preload("res://ui/evidence.gd")
var false_passes:=[]

func run():
	capture=DisplayServer.get_name()!="headless"
	path="res://build/four/listening-final-"
	var bus:=AudioServer.get_bus_index(&"Tools")
	var injected:=bus<0
	if injected:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,&"Tools")
	var muted:=AudioServer.is_bus_mute(bus)
	AudioServer.set_bus_mute(bus,true)
	print("ENGINE ",Engine.get_version_info()," graphics=",RenderingServer.get_video_adapter_name()," viewport=",root.size," fixed=30")
	for file in ["ui/meters/signals.gd","bench/live/signals.gd","ui/meters/sample_log.gd","tests/listening4.gd"]:
		print("SOURCE ",file," sha256=",FileAccess.get_sha256("res://"+file))
	var collisions:=[]
	for kind in ["radio","speaker"]:
		var baseline:=await _trial(kind,-1)
		if errors:return
		for variant in 8:
			var result:=await _trial(kind,variant)
			if errors:return
			if result==baseline:collisions.append(context)
	print("COLLISIONS ",collisions)
	expect(collisions.is_empty(),"same as healthy unit "+str(collisions))
	print("NEGATIVE CONTROL legacy thresholds ",false_passes)
	expect(false_passes==["radio/7","speaker/1","speaker/6"],"old counting rule must fail on these three cases")
	if errors:return
	for kind in ["radio","speaker"]:
		await _inputs(kind)
		if errors:return
	AudioServer.set_bus_mute(bus,muted)
	if injected:AudioServer.remove_bus(bus)
	if errors:return
	ui.free()
	b.free()
	await frames()
	print("PASS listening ",count," checks ",captures," captures")
	quit()

func _trial(kind:String,v:int)->String:
	await setup(kind,maxi(v,0),v<0)
	context="%s/%d"%[kind,v]
	b.reduced=true
	await Route.press(self,"connect")
	if b.wide and v<0:await Route.press(self,"isolate")
	await Route.press(self,"response")
	if errors:return ""
	var m=dock.instruments.meter
	var before:Dictionary=b.r.duplicate(true)
	expect(not dock.available("record") and not Sample.take(m),"no early reading")
	await Route.response(self)
	if errors:return ""
	var result:=Sample.take(m)
	var raw:Array=m.fm_samples if kind=="radio" else m.bands_heard
	print("READING ",context," serial=",b.r.casefile.serial," samples=",raw," live=",m.detail," entry=",result)
	expect(before==b.r and dock.available("record"),"ready without a write")
	expect(result.length()>0 and result.length()<=50,"bounded observation")
	_readout(m,kind,v,result)
	if errors:return ""
	if capture and (v in [-1,7] or kind=="speaker" and v in [1,6] or kind=="radio" and v==4):
		await snap(kind+("_ok" if v<0 else "_v"+str(v)))
	await Route.press(self,"record")
	if errors:return ""
	var record:Dictionary=Notes.recorded(b.r).response[int(v<0)]
	expect(record.get("trial","")==result,"notebook matches sample")
	return result

func _lamp(id:String,ink:String):
	var hub=dock.instruments.deck.driver.h
	expect(hub.lit[id].material_override==hub.g.mat(ink),"lamp "+id+" = "+ink)

func _readout(m,kind:String,v:int,result:String):
	var hub=dock.instruments.deck.driver.h
	if kind=="radio":
		var locks:=0
		var steady:=0
		var old:=0
		for i in 3:
			var pair:Vector2=m.fm_samples[i]
			var lock:=pair.x>=.2
			var stable:=lock and pair.y>pair.x*.5
			locks+=int(lock)
			steady+=int(stable)
			old+=int(lock and pair.y>=.2)
			_lamp("preset"+str(i),hub.MINT if stable else hub.ORANGE)
		if v>=0 and old==3:false_passes.append(context)
		expect(result.begins_with("RF lock %d/3 · Steady audio %d/3"%[locks,steady]),"observed locks and steady channels")
		expect(m.detail.begins_with("%d RF"%locks) and m.detail.contains("Steady audio %d/3"%steady),"live counts")
		expect(m.fm_audio()==m.peak,"reduced motion holds the integrated return")
		expect(("cut out" in result)==(v==7),"cutout distinct from silence")
		if v==7:expect("Cuts" in m.note and locks==3 and steady==0,"locks survive audio interruptions")
		if v==4:expect("Silent" in m.note and locks==3 and steady==0,"silent locked receiver")
		if v<0:expect(locks==3 and steady==3 and "Lock" in m.note,"restored receiver")
		return
	var full:=Vector2i.ZERO
	var heard:=0
	for pair in m.bands_heard:
		for side in 2:
			full[side]+=int(pair[side]>=.8)
			heard+=int(pair[side]>.1)
	if v>=0 and heard==6:false_passes.append(context)
	expect(result.begins_with("Full bands L %d/3 R %d/3"%[full.x,full.y]) and m.detail==result,"live bands reflect full returns")
	for side in 2:
		_lamp("coneR" if side else "coneL",hub.MINT if m.output[side]>=.8 else hub.ORANGE)
	expect(m.note=="%d Hz L%d%% R%d%%"%[m.frequency_hz(),roundi(m.output.x*100.),roundi(m.output.y*100.)],"actual last output")
	if v in [1,6]:expect("Dips" in result and full==Vector2i.ZERO,"intermittent sweep")
	if v in [2,3,5]:expect("Silent" in result and full==Vector2i.ZERO,"no return")
	if v==4:expect("Weak" in result and full==Vector2i.ZERO,"weak channels")
	if v==7:expect(full==Vector2i(3,2),"isolated right notch")
	if v<0:expect(full==Vector2i(3,3),"restored speaker")

func _inputs(kind:String):
	await setup(kind,7)
	context=kind+" input"
	b.reduced=true
	await Route.press(self,"connect")
	await Route.press(self,"response")
	if errors:return
	var before:Dictionary=b.r.duplicate(true)
	deck=dock.instruments.deck
	if capture:
		lcd=deck.driver.screen.get_parent()
		panel=deck.root.find_child(str(lcd.name).trim_suffix("Pixels"),true,false)
		expect(is_instance_valid(panel),"physical screen")
		if errors:return
		# Reuse the projected LCD and texture probes with static idle controls.
		# Input must change state synchronously and both displays by frame two.
		await _measure(kind)
		if errors:return
		await Route.press(self,"list")
		await Route.press(self,"response")
		deck=dock.instruments.deck
	var m=deck.m
	expect(not m.seen and not m.complete and not Sample.take(m),"clean remount")
	var id:="preset1" if kind=="radio" else "tuner"
	var point:=Route.point(self,id)
	motion(point)
	mouse(point,true)
	if kind=="speaker":motion(point+Vector2(Route.span(self,id).x,0.),MOUSE_BUTTON_MASK_LEFT)
	expect(m.seen!=0 and not dock.available("record"),"held contact is provisional")
	await key(KEY_ESCAPE)
	mouse(active_cursor,false)
	expect(not m.seen and not m.complete and b.r==before,"cancel rolls back")
	expect(m.fm_samples==[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO] and m.bands_heard==m.fm_samples,"no stale evidence")
	if errors:return
	for i in 16:
		if dock.focus=="tuner":break
		await key(KEY_TAB)
	expect(dock.focus=="tuner","dial reachable by keyboard")
	for i in 3:await key(KEY_ENTER)
	expect(dock.available("record"),"keyboard sweep")
	var keyboard:=Sample.take(m)
	var last_burst:WeakRef
	if kind=="radio":
		expect(not m.fm_steady(Vector2(.19,.19)) and m.fm_steady(Vector2(.2,.2)),"RF threshold")
		expect(not m.fm_steady(Vector2(1.,.5)) and m.fm_steady(Vector2(1.,.501)),"audio threshold")
		await Route.press(self,"aerial")
		expect(m.station==2 and m._level<.4 and m.fm_status()=="Cuts" and Sample.take(m)==keyboard,"cuts relative to attenuated carrier")
		await Route.press(self,"aerial")
		b.reduced=false
		var on:=0
		for i in 40:
			await frames(1)
			on+=int(m.fm_audio()>0.)
		print("CYCLE locked FM frames on=",on," off=",40-on," summary=",Sample.take(m))
		expect(on in [10,11,12] and m.station==2 and Sample.take(m)==keyboard,"simulated 27% duty cycle, stable log")
	else:
		expect(m.band_full(.8) and not m.band_full(.799),"full threshold")
		expect(m.band_label(.8)=="80%" and m.band_label(.799)=="<80%","rounding cannot turn a weak label into a pass")
		expect(m.bands_heard[1].y==0.,"middle notch")
		await Route.press(self,"list")
		await Route.press(self,"response")
		m=dock.instruments.meter
		expect(m.tones==0 and m.channel_bands==Vector2i.ZERO,"no old burst or route")
		await Route.press(self,"channel")
		for i in 10:await Route.press(self,"plus")
		expect(m.channel_bands==Vector2i(7,0) and not Sample.take(m),"left alone is insufficient")
		await Route.press(self,"channel")
		var player:AudioStreamPlayer=dock.instruments.deck.driver._oscillator
		expect(player.bus==&"Tools" and player.stream is AudioStreamWAV,"muted reference burst available")
		if errors:return
		var data:PackedByteArray=player.stream.data
		var max_left:=0
		var max_right:=0
		for i in data.size()/4:
			max_left=maxi(max_left,absi(data.decode_s16(4*i)))
			max_right=maxi(max_right,absi(data.decode_s16(4*i+2)))
		expect(max_left==0 and max_right>0 and max_right<=1390,"channel change silences previous burst")
		print("TOOLS route right PCM peaks=",Vector2i(max_left,max_right))
		for i in 10:await Route.press(self,"minus")
		expect(m.bands_heard[1].y==0. and Sample.take(m)==keyboard,"slow isolated sweeps keep the same notch")
		_lamp("coneL","42534c")
		last_burst=weakref(player.stream)
	expect(before==b.r,"no write without Record")
	await Route.press(self,"list")
	expect(not dock.instruments.operating() and b.device.visible,"original restored")
	if last_burst:
		# The audio thread releases stopped streams on its own clock. Bound
		# the fixture shutdown by real time, independent of accelerated ticks.
		var started:=Time.get_ticks_msec()
		while last_burst.get_ref()!=null and Time.get_ticks_msec()-started<500:
			await process_frame
		print("RELEASE last stream ms=",Time.get_ticks_msec()-started)
		expect(last_burst.get_ref()==null,"speaker stream freed on close")
	deck=null
	panel=null
	lcd=null
