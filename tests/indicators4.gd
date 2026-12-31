extends "res://tests/live4.gd"
## Capture is distinct from health. In particular a thermal reading can
## complete at room temperature even though the board took no load.

func probe(k:String,v:int,mode:String,verdict:String,connected:=false,reverse:=false):
	context="%s %d %s"%[k,v,mode]
	await setup(k,maxi(0,v),v<0)
	await Route.press(self,"connect")
	if v<0 and b.wide:await Route.press(self,"isolate")
	await Route.press(self,mode)
	var meter=dock.instruments.meter
	expect(not meter.complete and meter.verdict().is_empty(),"unobserved status hidden")
	if reverse:
		await Route.press(self,"feed")
		for point in ["common","output","input"]:
			await Route.path(self,[Route.point(self,"black" if point=="common" else "red"),Route.point(self,point)])
			if point=="output":expect(not meter.complete and meter.verdict().is_empty(),"unpaired evidence")
		expect(meter.plugs.red=="input" and meter.rail_samples.output<.2 and meter._grade.begins_with("5."),"show actual live source without losing drop")
	else:
		await Route.measure(self,mode)
	if errors:return
	expect(meter.complete and dock.available("record"),"valid observation")
	expect(meter.verdict()==verdict and meter.suspect==(verdict!="In range"),"observed "+meter.verdict()+" expected "+verdict)
	expect(dock.mono.get_string_size(meter.verdict(),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=89.,"fits")
	expect(meter.has_load()==connected,"load illumination")
	if verdict=="No load" and k=="pc":expect(meter._simulated==22.,"unpowered sensor settled at ambient")
	var file:="%s-%d-%s"%[k,v,mode]+("-reverse" if reverse else "")
	await snap(file)
	await Route.press(self,"record")
	var phase:Dictionary=b.r.casefile.after if v<0 else b.r.casefile.before
	expect(phase.get(mode)==(verdict!="In range"),"record retains actual result")
	print("Measured ",file," ",verdict)

func progress():
	var console=preload("res://ui/meters/console.gd")
	for tech in [false,true]:
		var record:={"stage":"diagnose","casefile":Diagnosis.fresh(0,tech,true)}
		expect(console.progress_label(record)=="Diagnostics","zero readings")
		record.casefile.before.supply=true
		expect(console.progress_label(record)=="1 reading","singular intake")
		record.casefile.before.path=false
		expect(console.progress_label(record)=="2 readings","optional intake")
		record.stage="test"
		record.casefile.after={"path":false,"supply":true}
		var expected:=3 if tech else 2
		expect(console.progress_label(record)=="Retest    0 / "+str(expected),"optional and failed are not passed")
		for id in Diagnosis.requirements(record):record.casefile.after[id]=false
		expect(console.progress_label(record)=="Retest    %d / %d"%[expected,expected],"passed all, no extras")

func run():
	progress()
	path="res://build/four/meters%d/"%DisplayServer.window_get_size().x
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	for row in [["pad",0,"supply","OUT low"],["pad",0,"supply","OUT low",false,true],
	["pad",0,"visual","Marked"],["pad",0,"load","No load"],["pad",-1,"supply","In range"],
	["pc",0,"load","Hot",true],["pc",2,"load","No load"],["pc",3,"load","No load"],
	["pc",-1,"load","In range",true],["mouse",1,"path","High"],["mouse",3,"path","Open"],
	["phone",1,"load","Low",true],["phone",4,"load","High",true]]:
		await probe.callv(row)
		if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS meters ",count," checks, ",captures," screens")
	quit()
