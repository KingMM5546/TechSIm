extends SceneTree
const BufferModel=preload("res://bench/sweep.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Deep=preload("res://bench/teardown.gd")
var checks:=0
var errors:=0
var ready:=0
var roll:=0

func check(test:bool,label:String):
	checks+=1
	if not test:
		errors+=1
		if errors<4:printerr("FAIL ",label)

func _initialize():
	if not "--fixture" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func run():
	for model in Deep.MODULES:
		for variant in 8:
			var a:=BufferModel.new()
			var r:={"kind":model,"casefile":Diagnosis.fresh(variant,true,false,3),"stage":"diagnose","teardown":Deep.fresh(model)}
			var old:=r.duplicate(true)
			a.connect_case(r)
			var label:=str(model)+"/"+str(variant)
			check(a.period>3. and a.period<20. and a.jack==[5,1] and a.scale_v()==1.,label+" defaults")
			var lock:bool=a.locked
			var start:float=a.phase
			if lock:
				ready+=1
				check(absf(a.value(0,a.BLOCK)-a.trigger)<.0001,label+" rising trigger")
			else:roll+=1
			a.sweep(.4)
			check((a.phase==start)==lock,label+" roll")
			a.paused=true
			start=a.phase
			a.sweep(1.)
			check(a.phase==start,label+" freeze")
			a.paused=false
			a.mark(0,-1.)
			a.mark(1,1.28)
			check(a.times()==a.span_ms(),label+" ruler clamps")
			a.mark(0,.1)
			a.mark(1,.1+a.period/a.span_ms())
			check(absf(a.delta(0))<.0001 and absf(a.delta(1))<.0001,label+" consecutive frames")
			a.slope=a.FALL
			a.refresh()
			if a.locked:
				check(a.value(0,a.BLOCK-.00012)>a.value(0,a.BLOCK+.00012),label+" falling trigger")
			a.slope=a.AUTO
			a.refresh()
			check(not a.locked,label+" free")
			a.set_ac(true)
			for j in 6:
				a.adjust_lead(j%2,j)
				var mean:=0.
				for k in 1024:
					mean+=a.value(j%2,a.period*k/1024./a.span_ms())
				check(absf(mean/1024.)<.0001,label+" AC offset")
				var lv:Vector2=a.limits(j%2)
				check(lv.x<=.001 and lv.y>=-.001,label+" AC range")
			for d in 3:
				a.dial(d,1000)
				check(a.position(d)==a.last(d),label+" last notch")
				a.dial(d,-75)
				check(not a.position(d),label+" first notch")
			check(a.level_y(0.)==.5 and a.level_y(a.scale_v())==.375,label+" AC grid")
			a.reset()
			check(a.level_y(0.)==.75 and a.level_y(6.)==0.,label+" DC grid")
			check(old==r,label+" read only")
	# Reproduce a partial repair on a desktop. Demand sag clears when
	# contact resistance drops. The logic trace only clears after exchange.
	for work in [[],["contacts"],["card"],["contacts","card"]]:
		var a:=BufferModel.new()
		var r:={"kind":"pc","casefile":Diagnosis.fresh(6,true,false,3),"stage":"test","applied":true,"teardown":Deep.fresh("pc")}
		r.teardown.work=work
		a.connect_case(r)
		a.adjust_lead(0,2)
		a.adjust_lead(1,4)
		check((a.limits(0).x>4.5)==("contacts" in work),"P1 sag "+str(work))
		check((a.traces[4]==a.traces[10])==("card" in work and "contacts" in work),"C1 corrected "+str(work))
	check(ready+roll==160 and ready>40 and roll>=60,"coverage")
	print(("FAIL" if errors else "PASS")," sweep ",checks," checks, ",ready," locked, ",roll," free, ",errors," discrepancies")
	quit(1 if errors else 0)

