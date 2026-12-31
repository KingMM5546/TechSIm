extends "res://tests/live4.gd"
## Fault-specific observables in the mounted physical tests. Set --thermal
## or --common to choose a batch. --pick followed by IDs narrows the batch.
const ACTUATORS=["pad","handheld","arcade","keyboard","synth","mouse"]
const SYSTEMS=["pc","mini","console","gpu","laptop"]
var suite:=OS.get_cmdline_user_args()
var total_mounts:=0

func run():
	var list:Array=SYSTEMS if "--thermal" in suite else ACTUATORS
	var modes:=["response"]
	if "--common" in suite:
		list=["pad","mini","tv"]
		modes=["supply","path","visual","load"]
	for kind in list:
		if "--pick" in suite and not kind in suite:continue
		for variant in [0,1,2,3,4,5,6,7,-1]:
			if errors:return
			await setup(kind,maxi(0,variant),variant<0)
			b.reduced=variant in [1,4,7]
			b.assist=variant in [3,6,-1]
			b.equipment.erase(b.tester_key())
			await frames()
			expect(b.next_check()=="missing" and not b.tester_connected,"withheld equipment")
			dock.activate("connect")
			expect(not b.tester_connected,"cannot bypass missing tester")
			b.equipment[b.tester_key()]=true
			await frames()
			await Route.press(self,"connect")
			if b.wide and variant<0:await Route.press(self,"isolate")
			for mode in modes:
				if errors:return
				context="%s v%d   %s"%[kind,variant,mode]
				var before:Dictionary=b.r.duplicate(true)
				await Route.press(self,mode)
				expect(dock.instruments.operating() and not dock.available("record"),"head ready")
				if errors:return
				total_mounts+=1
				var meter=dock.instruments.meter
				var truth:=Diagnosis.reading(b.r,mode)
				expect(meter.reading==truth,"authority")
				await Route.measure(self,mode)
				if errors:return
				expect(dock.available("record"),"sample captured")
				expect(before==b.r,"no early commit")
				if mode=="response":observables(meter,variant)
				elif mode=="visual":
					expect(meter._visible_defect()==(-1 if not truth.suspect else 2 if variant==5 else variant),"visible evidence only")
				elif mode in ["supply","path"]:
					expect(meter._grade==meter.measure_name(),"physical meter value")
				elif mode=="load":
					expect(is_equal_approx(meter._simulated,truth.value),"end of load")
					if kind=="pad" and variant==0:
						expect(truth.value==0. and truth.unit=="W" and "controller" in truth.detail and "receiver" not in truth.detail,"load reports the unpowered controller")
					elif kind=="pad" and variant==-1:
						expect(truth.value>0. and not truth.suspect,"repaired pad draws power")
				if errors:return
				await Route.press(self,"record")
				var rows:Dictionary=b.r.casefile.before if variant>=0 else b.r.casefile.after
				expect(rows.has(mode) and rows[mode]==truth.suspect,"ledger holds correct return")
				expect(b.device.visible and not b.has_node("LiveTest"),"fixture removed")
				if errors:return
		print("Measured ",kind," local, shared, paired, module and repaired")
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS matrix ",count," checks ",total_mounts," mounts ",errors," errors")
	quit()

func observables(m,v:int):
	expect(m.suspect==(v>=0),"fault contrast")
	var no_link:bool=v in [2,3,5] or (m.kind=="pad" and v==0)
	expect(m.alive()!=no_link,"silent channel")
	if no_link:
		if m.kind in SYSTEMS:expect(not m.fan and not m._fps and not m._second_fan,"power loss reflected in sensors")
		elif m.kind=="mouse":expect(not m._returned_ticks and not m._attempts.track,"no encoder returns")
		elif m.kind in ["keyboard","synth"]:expect(not true in m._visited_keys.values(),"no note or key returns")
		else:expect(not true in m._attempts.values(),"no digital returns")
		return
	if v not in [-1,0,7]:return
	var local:=v==0
	var extra:=v==7
	match m.kind:
		"pad":
			expect(m._attempts.left and m._attempts.right and m._attempts.rumble0,"unrelated controls intact")
			expect(m._attempts.rumble1!=extra,"right motor")
		"handheld":
			expect(m._stick_return("left",Vector2.RIGHT).x>.99,"left end stop")
			expect((m._stick_return("right",Vector2.ZERO).x>.23)==local,"return to center")
			expect((m._stick_return("right",Vector2.RIGHT).x<.4)==extra,"clipped right end")
		"arcade":
			expect((m._stick_return("joystick",Vector2.ZERO).x<-.9)==local,"spring return")
			expect((m._stick_return("joystick",Vector2(.7,-.7)).y==0.)==extra,"corner gate")
		"keyboard":
			expect((not m._visited_keys.spaceL)==extra and (not m._visited_keys.spaceR)==extra,"shared losses")
			expect(m.detail.ends_with("1 held")==local,"sticking stabilizer")
		"synth":
			expect(m._visited_keys.note0 and m._visited_keys.note12 and m._tone_serial==1,"tone and low register independent")
			expect((not m._visited_keys.note6)==extra,"second voice")
			expect((not m._visited_keys.note24)==local,"high register")
		"mouse":
			expect((m._returned_ticks<m._wheel_pulses)==local,"lost encoder pulses")
			expect(m._attempts.track!=extra,"motion error independent of clicks")
			expect(m._attempts.mouseL and m._attempts.mouseR,"digital contacts")
		"laptop":
			expect((m._memory_gb[2]==8)==local,"paired memory sum")
			expect((m._second_fan<m.fan*.35)==extra,"split fan speeds")
		"gpu":
			expect(m._vram_error==extra,"frame corruption")
			expect((m._clock_mhz<1000)==local and (m._junction>78.)==local,"thermal throttling")
		"pc":
			expect((m._memory_errors>0)==extra,"paired RAM errors")
			expect((m._junction>84.)==local,"junction heat")
			expect(m._cold_rpm<m.fan,"fan speeds increase")
		"console":
			expect((m._air<1.)==m.suspect,"airflow loss")
			expect((m.fan<800.)==extra,"low fan vs obstructed fins")
		"mini":
			expect((m.fan<300.)==m.suspect,"speed at load")
			expect((m._cold_rpm<400.)==local,"cold speed differentiates module")
