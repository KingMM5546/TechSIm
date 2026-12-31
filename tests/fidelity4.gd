extends "res://tests/live4.gd"
## Frozen misreads, including the original counterexamples. Runs only under the
## protected fixture inherited from live4. Screens and counters are observed
## after viewport input, never manipulated to enable Record.
var historical:=OS.get_cmdline_user_args().has("--baseline")
var probes:=0
var failures:=0
var sessions:=0
var m
var evidence_dir:="res://build/four/fidelity/verified/" if "--verified" in OS.get_cmdline_user_args() else "res://build/four/fidelity/"

func _probe(ok:bool,what:String,value:Variant):
	probes+=1
	if not ok:failures+=1
	print("OBS ",context," ",what," = ",value," ok=",ok)
	if not historical:expect(ok,what)

func _open(kind:String,variant:int,serial:int,reduced:=false):
	await setup(kind,maxi(0,variant),variant<0)
	b.r.casefile.serial=serial
	b.reduced=reduced
	context="%s v%d serial=%d reduced=%s"%[kind,variant,serial,reduced]
	await Route.press(self,"connect")
	if b.wide and variant<0:await Route.press(self,"isolate")
	await Route.press(self,"response")
	m=dock.instruments.meter
	sessions+=1
	expect(not dock.available("record") and m.kind==kind,"fresh instrument")

func _focus(id:String):
	for i in 100:
		if dock.focus==id:break
		await key(KEY_TAB)
	expect(dock.focus==id,"reach "+id+" by keyboard")

func _keys(kind:String,v:int,serial:int):
	await _open(kind,v,serial,serial%2==1)
	if errors:return
	var seq:=["keyA","keyS","spaceL","spaceR"] if kind=="keyboard" else ["tone0","note0","note10","note20"]
	for id in seq:await Route.press(self,id)
	expect(dock.available("record"),"all required controls exercised")
	_probe(false in m._visited_keys.values(),"a response actually failed",m._visited_keys)
	if errors:return
	await snap(kind+str(serial))
	var prior_events:int=m._events
	var prior_keys:Dictionary=m._visited_keys.duplicate()
	var prior_readout:=[m.note,m.selected,m._voice]
	var point:=Route.point(self,seq[-1])
	motion(point)
	mouse(point,true)
	await key(KEY_ESCAPE)
	mouse(point,false)
	expect(m._events==prior_events and m._visited_keys==prior_keys,"aborted key restored")
	expect(prior_readout==[m.note,m.selected,m._voice],"aborted key restored displayed evidence")
	expect(b.r.casefile.before.is_empty(),"no unrecorded ticket changes")

func _radio():
	await _open("radio",-1,12,true)
	if errors:return
	await _focus("tuner")
	var heard:=[]
	for i in 3:
		await key(KEY_ENTER)
		heard.append(m.station)
	_probe(heard==[0,1,2] and m.complete,"each Enter observed a real station",heard)
	if errors:return
	await snap("fm_steps")
	await Route.press(self,"list")
	await Route.press(self,"response")
	var c:=Route.point(self,"tuner")
	var span:=Route.span(self,"tuner").x
	await Route.path(self,[c,c+Vector2(span,0.)])
	_probe(not m.complete,"fling past all stations cannot log them",m.seen)
	if errors:return
	await Route.press(self,"preset0")
	await Route.press(self,"preset1")
	await Route.press(self,"preset2")
	expect(m.complete and m.station==2 and m.peak==1.,"three positive observations")
	await Route.press(self,"record")
	expect(b.r.casefile.after.get("response",true)==false,"recorded clean return")

func _range():
	await _open("router",7,12)
	if errors:return
	var c:=Route.point(self,"range")
	var span:=Vector2(.41*Route.span(self,"range").x,0.)
	await Route.path(self,[c-span,c+span])
	_probe(not m.complete,"unsampled middle requires a visit",m.seen)
	if errors:return
	await Route.press(self,"range")
	expect(m.complete and m.echoes==10,"visit middle restores full trace")
	await snap("range")

func _thermal():
	await _open("pc",4,16,true)
	if errors:return
	await Route.response(self)
	expect(m.complete,"thermal map complete")
	_probe(m._memory_gb[2]==0 and m.note.contains("link"),"no false pass on absent bank",m.note)
	if errors:return
	await snap("ram_bus")
	await _open("gpu",0,12)
	if errors:return
	await Route.settled_sample(self,"render1")
	_probe(is_equal_approx(m._heat,m.temperature),"settled junction matches held reading",[m._heat,m.temperature])
	if errors:return
	await snap("gpu")

func run():
	path=evidence_dir
	DirAccess.make_dir_recursive_absolute(path)
	print("BUILD ",Engine.get_version_info()," historical=",historical," fixed=30 graphics=",RenderingServer.get_video_adapter_name())
	await _keys("keyboard",1,6)
	if errors:return
	await _keys("synth",4,1)
	if errors:return
	await _radio()
	if errors:return
	await _range()
	if errors:return
	await _thermal()
	if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("BASELINE" if historical else "PASS"," fidelity ",count," checks ",sessions," mounts ",probes," criteria ",failures," mismatches ",captures," captures")
	quit()
