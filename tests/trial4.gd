extends "res://tests/live4.gd"
## Capture the live detector, then compare it to the printed notebook entry.
const Sample=preload("res://ui/meters/sample_log.gd")
const Notes=preload("res://ui/evidence.gd")
var devices:=0
var samples:={}

func trial(k:String,v:int):
	context="%s station %d"%[k,v]
	await setup(k,maxi(0,v),v==-1)
	expect(Sample.COMPARE.has(k) and Sample.COMPARE[k].length()<=170,"field prompt for this model")
	expect(dock.regular.get_multiline_string_size(Sample.COMPARE[k],HORIZONTAL_ALIGNMENT_LEFT,443.,16).y<=4.1*dock.regular.get_height(16),"prompt fits")
	await Route.press(self,"connect")
	if v==-1 and b.wide:await Route.press(self,"isolate")
	await Route.press(self,"response")
	var m=dock.instruments.meter
	expect(not Sample.take(m),"never copy a partial reading")
	await Route.measure(self,"response")
	if errors:return
	var sample:=Sample.take(m)
	expect(not sample.is_empty() and sample.length()<=72,"bounded log "+sample)
	if v>=0:samples[v]=sample
	else:
		for fault in samples:
			expect(samples[fault]!=sample,"this operator observed a different return than after service (%s / %s) "%[k,fault]+sample)
		samples.clear()
	var r:Dictionary=b.r
	expect(not r.casefile.has("trials"),"waiting for Record")
	await Route.press(self,"record")
	var stage:="after" if v==-1 else "before"
	expect(r.casefile.get("trials",{}).get(stage,"")==sample,"live observation kept "+sample)
	var witnessed:Dictionary=Notes.recorded(r).response[int(v==-1)]
	expect(witnessed.get("trial","")==sample,"notebook has measured data")
	var copy:Dictionary=bytes_to_var(var_to_bytes(r))
	expect(copy==r,"save round trip")
	var other_stage:="before" if v==-1 else "after"
	expect(not copy.casefile.trials.has(other_stage),"absent log stays absent")
	# The pre-diagnosis tickets are real, post mounts are minimal test rigs.
	if v>=0:
		expect(Diagnosis.valid(copy),"trial accepted in real intake")
		for bad in [null,false,12,"","broken\nrow","x".repeat(73)]:
			copy.casefile.trials.before=bad
			expect(not Diagnosis.valid(copy),"invalid trial excluded")
		copy.casefile.trials={"after":"stale"}
		expect(not Diagnosis.valid(copy),"no record without corresponding test")
	else:
		Diagnosis.invalidate(copy)
		expect(not copy.casefile.has("trials"),"reopening removes stale retest")
	if k=="router" and v==7:expect("Mid 10   Far 3" in sample,"radio module matches actual receiver")
	if k=="router" and v==0:expect(not "Mid 10" in sample and sample.ends_with("Far 0"),"coax pair loses more replies")
	if k=="laptop" and v==7:expect("/370 rpm" in sample,"right fan captured")
	if k=="laptop" and v==1:expect("link errors" in sample or "2418/2391" not in sample,"link disturbance observed")
	if k=="gpu" and v==7:expect("stripes" in sample,"cold frame artifacts captured")
	if k=="reader" and v==7:expect("old ink" in sample,"stale line captured")
	if k=="camera":expect("saved" in sample,"counts actual shutter")
	if k=="mouse":expect("Wheel " in sample,"counts actual pulses")
	if k=="pad" and v==7:expect("R 21%" in sample,"motor sample matches bench")
	print("READING ",k," / ",v,"   ",sample)
	devices+=1

func run():
	for k in Catalog.MODEL:
		for v in ([0,1,2,3,4,5,6,7,-1] if full else [0,7,-1]):
			await trial(k,v)
			if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS ",devices," live response records, ",count," checks")
	quit()
