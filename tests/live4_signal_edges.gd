extends "res://tests/live4.gd"
## Negative and alternate-path probes, independently runnable from the sweep.
const Drive=preload("res://tests/live4_signal_driver.gd")
const INPUTS={
	"phone":["plug","plug","plug"],
	"tablet":["canvas","canvas","canvas"],
	"reader":["next","previous","tap"],
	"router":["range","range","range"],
	"speaker":["tuner","tuner","tuner"],
	"radio":["preset0","preset1","preset2"],
	"camera":["focus","capture","review","finder"],
	"tv":["pattern0","pattern1","pattern2","pattern3"],
	"player":["play","forward","rewind"]}
var m
var calls:=0

func run():
	var bus:=AudioServer.get_bus_index(&"Tools")
	var injected:=bus<0
	if injected:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,&"Tools")
		AudioServer.set_bus_mute(bus,true)
	for kind in INPUTS:
		if errors:return
		await setup(kind,7)
		b.reduced=true
		context=kind+" reduced"
		await Route.press(self,"connect")
		await Route.press(self,"response")
		if errors:return
		m=dock.instruments.meter
		var before:Dictionary=b.r.duplicate(true)
		await _cancel(kind)
		if errors:return
		await _keyboard(kind)
		if errors:return
		expect(dock.available("record"),"keyboard-only ready")
		expect(b.r==before,"unrecorded alternate inputs")
		await Route.press(self,"list")
		await Route.press(self,"response")
		expect(m.seen==0 and not m.complete and m.pressed.is_empty(),"stale inputs cleared")
		await _specific(kind)
		if errors:return
		await Route.press(self,"guide")
		expect(not dock.available("record"),"guide blocks submit")
		await key(KEY_ESCAPE)
		expect(b.r==before,"no hidden mutations")
		await key(KEY_G)
		expect(not b.dock_open and not dock.instruments.operating() and b.device.visible,"G restores workbench")
		print("EDGE ",kind," keyboard+cancel+guide+reset")
		if errors:return
	if ui:ui.free()
	if b:b.free()
	if injected:AudioServer.remove_bus(bus)
	await frames()
	print("PASS edges ",count," checks ",calls," keyboard presses")
	quit()

func _cancel(kind:String):
	var id:String=INPUTS[kind][0]
	var c:=Route.point(self,id)
	var span:=Route.span(self,id)
	m.press("wrong_response",Vector2.ZERO)
	expect(m.pressed=="" and not m.seen,"reject unavailable input")
	var seen:int=m.seen
	var old:=[m._pages,m._mode,m._jack,m._tuned,m._pen.duplicate(),m.usb_samples.duplicate(),m.progress,m.note]
	var start:=c-span*Vector2(.36,.24) if id=="canvas" else c
	motion(start)
	mouse(start,true)
	if id in ["canvas","tuner","range","plug"]:
		var end:=c+span*Vector2(.42,-.63 if id=="plug" else .21)
		motion(end,MOUSE_BUTTON_MASK_LEFT)
	expect(m.pressed==id and not dock.available("record"),"must release")
	var partial:int=m.seen
	await key(KEY_RIGHT)
	expect(m.seen==partial,"competing key ignored")
	await key(KEY_ESCAPE)
	mouse(active_cursor,false)
	expect(m.pressed=="" and m.seen==seen and not m.complete,"restore abandoned gesture")
	expect(old==[m._pages,m._mode,m._jack,m._tuned,m._pen,m.usb_samples,m.progress,m.note],"restore actual state")
	var origin:=Route.point(self,id)
	mouse(Vector2(478.,357.),true,MOUSE_BUTTON_WHEEL_UP)
	mouse(Vector2(478.,357.),false,MOUSE_BUTTON_WHEEL_UP)
	mouse(Vector2(341.,344.),true,MOUSE_BUTTON_RIGHT)
	motion(Vector2(390.,371.),MOUSE_BUTTON_MASK_RIGHT)
	mouse(Vector2(390.,371.),false,MOUSE_BUTTON_RIGHT)
	await key(KEY_R)
	expect(origin.distance_to(Route.point(self,id))<1.,"fit restored target")
	expect(not m.seen,"pan/zoom no sample")

func _keyboard(kind:String):
	for id in INPUTS[kind]:
		for i in 20:
			if dock.focus==id:break
			await key(KEY_TAB)
		expect(dock.focus==id,"keyboard focus "+id)
		if errors:return
		await key(KEY_ENTER)
		calls+=1
		expect(m.pressed.is_empty(),"activation released")

func _specific(kind:String):
	match kind:
		"phone":
			var p:=Route.point(self,"plug")
			var s:=Route.span(self,"plug")
			await Route.path(self,[p,p+Vector2(s.x*.6,0.)])
			expect(m.seen==0 and not m.plugged(),"cannot sweep unseated")
			await Route.path(self,[p,p-Vector2(0.,s.y*.61)])
			var grip:=Route.point(self,"plug")
			expect(grip.y<p.y-10. and m.plugged(),"re-grab seated position")
			await Route.path(self,[grip,grip+Vector2(s.x*.42,0.),grip-Vector2(s.x*.42,0.)])
			expect(m.complete and m.usb_samples==[3,1,1],"separate re-grab sweep")
		"tablet":
			var p:=Route.point(self,"canvas")
			var s:=Route.span(self,"canvas")
			await Route.path(self,[p-Vector2(.44*s.x,0.),p+Vector2(.44*s.x,0.)])
			expect(not m.complete,"horizontal misses Y")
			for i in 3:
				var a:=p+s*Vector2(-.42+i*.42,-.13+i*.15)
				await Route.path(self,[a,a+Vector2(0.,30.)])
			expect(not m.complete,"separate marks cannot combine")
			await Drive.response(self)
			expect(m.complete,"continuous path accepted")
			motion(p)
			mouse(p,true)
			for i in 29:motion(p+Vector2(.43*s.x*(-1. if i%2 else 1.),s.y*.184),MOUSE_BUTTON_MASK_LEFT)
			mouse(active_cursor,false)
			expect(m._pen.size()==800 and m.ink_valid.size()==800,"bounded long stroke")
		"tv":
			for i in 4:await Route.press(self,"pattern1")
			expect(not m.complete and m.seen==2,"duplicate pattern does not count")
		"reader":
			await Route.press(self,"next")
			expect(m._pages==36 and m.page_event,"refresh defect registers next")
			await Route.press(self,"tap")
			expect(m._pages==37 and m.last_page==36,"old strip source retained")
		"camera":
			await Route.press(self,"focus")
			expect(m.focused and not m.complete,"AF only")
			await Route.press(self,"capture")
			expect(not m.frame_written,"first write fails")
			await Route.press(self,"capture")
			expect(m.frame_written and m.shots==2 and not m.complete,"second write differs, incomplete")
		"radio":
			var p:=Route.point(self,"tuner")
			var span:=Route.span(self,"tuner").x
			await Route.path(self,[p,p+Vector2(.15*span*108./123.,0.)])
			expect(m.station==0 and m._level>.9,"tune first station")
			await Route.press(self,"aerial")
			expect(m._level<.4 and not m.extended,"aerial attenuates")
			await Route.press(self,"aerial")
			await Route.path(self,[p,p+Vector2(span,0.)])
			expect(not m.complete and m.seen==1 and m.station<0 and m._level==0.,"fling leaves unmeasured carriers open")
			await Route.press(self,"preset1")
			await Route.press(self,"preset2")
			expect(m.complete and m.station==2,"three observed carriers")
		"router":
			var p:=Route.point(self,"range")
			var s:=Route.span(self,"range")
			await Route.path(self,[p-Vector2(s.x*.416,0.),p])
			expect(m.echoes==10 and not m.complete,"middle acknowledgement")
			await Route.path(self,[p,p+Vector2(s.x*.416,0.)])
			expect(m.echoes==3 and m.complete,"weak far link")
			expect(m.range_replies==[10,10,3],"retain replies at each rail mark")
		"player":
			await Route.press(self,"play")
			expect(m.tape_rate>0. and m.tape_hz<3150,"slipping test tape")
			await Route.press(self,"pause")
			expect(m.tape_rate==0. and m.motor_rpm==0,"pause")
			await Route.press(self,"pause")
			expect(m.tape_rate>0.,"resume")
			await Route.press(self,"stop")
			expect(m.tape_rate==0. and not m.complete,"stop cannot substitute")
		"speaker":
			await Route.press(self,"channel")
			expect(m.output.x>0. and m.output.y==0.,"left only")
			var tone:AudioStreamPlayer=dock.instruments.deck.driver._oscillator
			expect(tone.bus==&"Tools" and tone.stream is AudioStreamWAV,"tools oscillator on muted bus")
			if errors:return
			var waveform:PackedByteArray=tone.stream.data
			var peak:=0
			for i in waveform.size()/4:
				peak=maxi(peak,absi(waveform.decode_s16(i*4)))
				if waveform.decode_s16(i*4+2)!=0:expect(false,"no right signal")
			expect(peak>0 and peak<=1390 and waveform.decode_s16(0)==0 and waveform.decode_s16(waveform.size()-4)==0,"bounded oscillator and zero ends")
			print("TONE samples ",waveform.size()/4," peak ",peak," muted channel zero")
			await Drive.response(self)
			expect(not m.complete and m.channel_bands==Vector2i(7,0) and m.sweep[24].y<0.,"muted right cannot qualify")
			await Route.press(self,"channel")
			expect(m.output.x==0. and m.output.y>0.,"right only")
			await Drive.response(self)
			expect(m.complete and m.channel_bands==Vector2i(7,7),"both channels tested")
			await Route.press(self,"channel")
			expect(m.output.x>0. and m.output.y>0.,"stereo")

