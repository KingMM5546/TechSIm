extends "res://ui/design/ink.gd"
## Pump the plots from the same endpoints used by the saved revision.
## A second run on an unchanged revision is intentionally reproducible.

func _station():
	word("Test bench",881.,122.,203.,23,TEXT,ui.display_font)
	mono(("ARCHIVE" if p.record.submitted else "15 MIN   /   23°C"),1087.,119.,153.,14,MINT,2)
	for i in 3:
		var id:String=Commission.TESTS[i]
		var r:Rect2=areas[id]
		var pt:=r.get_center()
		var active:bool=p.tool==id
		var fg:Color=MINT if active or hot(id) else SUB
		box(r,ACTIVE if hot(id) else FRAME if active else DARK,8)
		if active:box(Rect2(r.position+Vector2(12.,r.size.y-4.),Vector2(r.size.x-24.,2.)),MINT,1)
		icon(6+i,pt+Vector2(-37.,0.),.89,fg)
		word(TEST_NAMES[i],pt.x-21.,pt.y+6.,57.,16,fg)
		if p.known(id):indicator(pt+Vector2(44.,0.),p.passed(id),active)
	if p.conflicts:
		Finish.glass(self,Rect2(879.,211.,367.,173.))
		mono("TEST INTERLOCK",892.,253.,339.,17,HONEY,1)
		icon(4,Vector2(1062.,294.),1.6,HONEY)
		word("Check component fit",895.,348.,335.,20,TEXT,ui.heavy,1)
		para(p.conflicts[0][2],899.,433.,326.,18,HOT,3,1)
		para("Solve the fit issues before starting a workload.",899.,509.,326.,16,SUB,2,1)
		button("run","Review fit",MINT,TEXT)
		return
	_display()
	if p.record.submitted:
		word("Filed results",882.,420.,355.,20,MINT)
		para("Measured on the approved parts list with the same simulated 15-minute workload and 23°C inlet.",882.,455.,350.,17,TEXT,3)
		mono("DESIGN FEE   "+money(Commission.FEES[p.brief_index]),882.,586.,350.,17,MINT)
		return
	match p.tool:
		"heat":_sensor()
		"noise":_microphone()
		"speed":_speed()
	var state:bool=p.known(p.tool)
	var running:bool=p.running
	var text:="Stop run" if running else "Run again" if state else "Start test"
	var valid:bool=p.calibration().is_empty() and not p.stage.rig.out
	var extra:="15 simulated minutes at a 23°C inlet."
	if running:extra="Sampling   /   %02d of 15 minutes"%floori(p.progress*15.) if p.stage.seated() else "Seating parts and sealing the case…"
	elif p.stage.rig.out:
		extra="Attach the CPU probe, then refit the cooler." if p.tool=="heat" and p.probe!=0 and p.stage.rig.out==[5] else p.stage.rig.verb(p.stage.rig.refit())+" before applying power."
	elif state and valid:
		if p.passed(p.tool):extra="Within the requested limit."
		elif p.tool=="noise":extra="Fan, case and power supply all add noise."
		elif p.tool=="speed":extra="Heat above 78°C reduces speed here."
		else:extra="Heat reflects load, airflow and cooler size."
	elif not valid:
		extra={"heat":"Reference point   ·   CPU sensor","noise":"Drag the mic on the stage or the ruler.","speed":"Turn the dial, drag sideways or scroll."}[p.tool]
	word(extra,884.,545.,355.,16,HOT if state and valid and not p.passed(p.tool) and not running else SUB,ui.normal,1)
	button("run",text,HOT if running else MINT if valid else FRAME,TEXT,18)

func _display():
	var id:String=p.tool
	var index:=Commission.TESTS.find(id)
	var tested:bool=p.known(id)
	var live:bool=p.running and p.stage.seated()
	var seen:bool=live or tested
	var phase:float=p.progress if live else 1.
	var amount:float=p.curve(id,phase) if seen else 0.
	var good:bool=tested and p.passed(id)
	var tone:=MINT if live or good else HOT if seen else SUB
	Finish.glass(self,Rect2(879.,209.,367.,175.))
	Finish.led(self,Vector2(899.,230.),tone,seen)
	var legend:="IN PROGRESS" if live else "IN RANGE" if good else "OUTSIDE BRIEF" if seen else "NO SAMPLE"
	mono(legend,913.,235.,192.,14,tone)
	mono("TARGET",1100.,235.,126.,14,SUB,2)
	mono(units(id,amount) if seen else "—",896.,266.,178.,29,tone)
	mono(target(id),1077.,265.,149.,21,HONEY,2)
	var rect:=Rect2(899.,278.,326.,73.)
	var left:=rect.position.x
	var right:=rect.end.x
	var top:=rect.position.y
	var edge:=rect.end.y
	var floor_v:float=[15.,13.,0.][index]
	var cap:float=[125.,66.,180.][index]
	var limit:float=p.value(p.brief,id)
	for i in 5:
		var y:=edge-rect.size.y*i*.25
		line(Vector2(left,y),Vector2(right,y),Color("55847462"),1.)
	for i in 4:
		var x:=left+rect.size.x*i/3.
		line(Vector2(x,top),Vector2(x,edge),Color("55847462"),1.)
		mono(str(i*5)+"m",x-17.,370.,34.,13,SUB,1)
	var threshold:=edge-rect.size.y*clampf(inverse_lerp(floor_v,cap,limit),0.,1.)
	draw_dashed_line(Vector2(left,threshold),Vector2(right,threshold),HONEY,1.6,5.)
	if not seen:return
	var trace:=PackedVector2Array()
	var points:=maxi(1,ceili(phase*135.))
	for i in points+1:
		var t:=phase*float(i)/points
		var sample:float=p.curve(id,t)
		var amt:=clampf(inverse_lerp(floor_v,cap,sample),0.,1.)
		var q:=Vector2(left+t*rect.size.x,edge-amt*rect.size.y)
		if i%2==0:line(q,Vector2(q.x,edge),Color(tone,.09),3.)
		trace.append(q)
	path(trace,Color(tone,.12),6.)
	path(trace,tone,2.2)
	var end:=trace[trace.size()-1]
	dot(end,7.,Color(tone,.19))
	dot(end,3.7,TEXT)
	if live:line(Vector2(end.x,top),Vector2(end.x,edge),Color(tone,.55),1.)

func _sensor():
	var socket:Rect2=p.LEAD
	var hub:=socket.get_center()
	var active:bool=hot("lead")
	var connected:bool=p.probe!=-1 and p.held!="lead"
	var ring_color:Color=MINT if active or connected else STONE
	box(socket,ACTIVE if active else FRAME,9)
	dot(hub,19.,NIGHT)
	ring(hub,16.,ring_color,2.)
	ring(hub,12.,LINE,1.)
	if connected or p.held=="lead":
		dot(hub,9.,ring_color)
		dot(hub,5.,ON)
	else:
		line(hub+Vector2(-10.,10.),hub+Vector2(10.,-10.),TEXT,2.)
		line(hub+Vector2(-4.,4.),hub+Vector2(9.,-9.),MINT,6.)
		line(hub+Vector2(-6.,1.),hub+Vector2(-1.,6.),STONE,2.)
	word("Heat probe",947.,415.,140.,18,TEXT)
	var location:String=SHORT[p.probe].to_upper() if connected else "DETACHED"
	mono(location,1080.,414.,160.,14,(MINT if p.probe==0 else HONEY) if connected else SUB,2)
	var hint:="Drag the lead or choose a source."
	if p.running:hint="Internal sensor locked under load."
	elif p.held=="lead":hint="Release on a part to attach."
	elif p.probe<0 and not p.stage.rig.exposed(0):hint="Lift the cooler to reach the CPU."
	elif p.probe==0 and not p.stage.rig.exposed(0):hint="Internal sensor connected."
	elif connected:hint="Drag to move. Click to disconnect."
	word(hint,947.,440.,292.,16,SUB,ui.normal)
	for i in 3:
		var n:int=[1,0,4][i]
		var on:bool=p.probe==n
		if p.running:
			var pos:=Vector2(879.+i*124.,457.)
			box(Rect2(pos,Vector2(119.,45.)),ACTIVE if on else FRAME)
			word(["Board","CPU","Power"][i],pos.x,pos.y+28.,119.,16,TEXT if on else SUB,ui.heavy,1)
		else:button("sensor"+str(n),["Board","CPU","Power"][i],MINT if on else FRAME,TEXT if on else TEXT,16)

func _microphone():
	word("Mic distance",882.,414.,185.,18,TEXT)
	mono("REF 1 m   /   %.1f m"%(p.mic*.1),1040.,413.,201.,17,MINT,2)
	var r:=Rect2(882.,426.,360.,89.)
	box(r,FRAME,8)
	if hot("mic"):border(r,MINT,8,2)
	var x:float=p.MIC_START
	var gap:float=p.MIC_LENGTH/12.
	line(Vector2(x,462.),Vector2(x+12.*gap,462.),SUB,2.)
	for i in 13:
		var pt:=Vector2(x+gap*i,462.)
		line(pt,pt+Vector2(0.,14. if i%4==0 else 7.),MINT if i==8 else SUB,2.4 if i==8 else 1.4)
		if i%4==0:mono("%.1f"%(.2+.1*i),pt.x-22.,496.,44.,14,MINT if i==8 else SUB,1)
	var station:=Vector2(x+gap*8.,462.)
	path(PackedVector2Array([station+Vector2(-5.,13.),station+Vector2(0.,6.),station+Vector2(5.,13.)]),MINT)
	var at:=Vector2(x+gap*(p.mic-2),450.)
	dot(at+Vector2(0.,2.),16.,SUB)
	dot(at,16.,MINT)
	icon(7,at,.81,ON)

func _speed():
	word("Sustained run",882.,414.,212.,18,TEXT)
	mono("REF  15 min",1075.,414.,166.,15,MINT,2)
	ink.knob(p.DIAL,36.,(p.minutes-1)/19.,hot("dial"))
	mono(str(p.minutes),p.DIAL.x-20.,p.DIAL.y+6.,40.,17,TEXT,1)
	mono("%02d minutes"%p.minutes,1040.,451.,199.,20,MINT,1)
	if not p.running:
		button("less","−",FRAME,TEXT,20)
		button("more","+",FRAME,TEXT,20)
	else:mono("RUNNING",1050.,499.,182.,15,SUB,1)

func _lesson()->String:
	var old:Dictionary=p.record.baseline
	if p.record.submitted:return p.brief.owner+" approved this parts list and its recorded performance."
	if not old:return "Pin a tested design to compare it with your next revision."
	if p.preview_pin:return "The model shows your pin. The current draft and its readings stay in the left column."
	var parts:Array=p.record.draft.parts
	if parts==old.parts:
		if p.record.draft.finish!=old.finish:return "Only the finish changed. The parts and the workload are identical."
		return "The pinned design matches this draft. Choose a different part to test a tradeoff."
	if not Commission.full(p.record):return "Measure this revision to compare it with the saved readings on the right."
	var cost:=Parts.cost(parts)-Parts.cost(old.parts)
	var price:="at the same cost" if cost==0 else "for "+money(absi(cost))+(" more" if cost>0 else " less")
	var changes:=0
	var part:=""
	for i in 6:
		if parts[i]!=old.parts[i]:
			changes+=1
			part=Parts.MENU[i][parts[i]].name
	var subject:="The new build" if changes!=1 else "With "+part+", the PC"
	var order:=["noise","heat","speed"] if p.brief_index==0 else ["speed","heat","noise"]
	for id in order:
		var difference:float=p.value(p.readout,id)-p.value(p.old_readout,id)
		if is_zero_approx(difference):continue
		var amount:=units(id,absf(difference))
		if id=="speed":return subject+" scores "+amount+(" higher " if difference>0. else " lower ")+price+"."
		var effect:="cooler" if difference<0. else "hotter"
		if id=="noise":effect="quieter" if difference<0. else "louder"
		return subject+" runs "+amount+" "+effect+" "+price+"."
	return "This version delivers the same readings "+price+"."

func _compare():
	var has_pin:bool=not p.record.baseline.is_empty()
	var done:bool=Commission.full(p.record)
	var file:bool=p.record.submitted
	word("Archive" if file else "Compare",881.,120.,214.,24,TEXT,ui.display_font)
	mono("APPROVED" if file else "TESTED  %d / 3"%p.record.measured.size(),1070.,118.,171.,14,MINT,2)
	para(_lesson(),881.,149.,360.,16,SUB)
	var draft0:Dictionary=p.record.draft
	var old:Dictionary=p.record.baseline
	var header:=Rect2(878.,186.,369.,33.)
	box(header,DARK,6)
	mono("VERSION",892.,208.,90.,14,SUB)
	mono("FILED" if file else "CURRENT",989.,208.,119.,14,MINT,2)
	mono("PINNED",1119.,208.,113.,14,SUB,2)
	for i in 4:
		var y:=240.+i*26.
		var name0:String="Cost" if i==3 else LABELS[i]
		var id:String="" if i==3 else Commission.TESTS[i]
		var current:String=money(Parts.cost(draft0.parts)) if i==3 else read(id)
		var prior:String=(money(Parts.cost(old.parts)) if has_pin else "—") if i==3 else read(id,true)
		var good:bool=Parts.cost(draft0.parts)<=p.brief.budget if i==3 else p.known(id) and p.passed(id)
		var known0:bool=i==3 or p.known(id)
		if i%2==0:box(Rect2(878.,y-18.,369.,25.),FRAME,4)
		word(name0,891.,y,93.,15,TEXT)
		mono(current,995.,y,112.,16,MINT if good else HOT if known0 else SUB,2)
		mono(prior,1118.,y,114.,16,SUB,2)
	line(Vector2(882.,332.),Vector2(1242.,332.),LINE,1.6)
	for i in 6:
		var y:=353.+i*24.
		var part:Dictionary=Parts.MENU[i][draft0.parts[i]]
		var name0:String=Parts.MENU[i][old.parts[i]].name if has_pin else "—"
		var changed:bool=has_pin and name0!=part.name
		if changed:box(Rect2(878.,y-17.,369.,23.),ACTIVE,5)
		word(SHORT[i],891.,y,96.,15,TEXT)
		mono(part.name,989.,y,118.,15,MINT if changed else TEXT,2)
		mono(name0,1118.,y,114.,15,SUB,2)
	var color0:String=Parts.PAINT[draft0.finish]
	word("Finish",891.,497.,96.,15,TEXT)
	mono(color0,989.,497.,118.,15,TEXT,2)
	mono(Parts.PAINT[old.finish] if has_pin else "—",1118.,497.,114.,15,SUB,2)
	if has_pin:button("preview","Show current model" if p.preview_pin else "Preview pinned model",FRAME,MINT,16)
	else:mono("NO PINNED DESIGN",887.,539.,349.,15,SUB,1)
	if file:
		mono("PAID   "+money(Commission.FEES[p.brief_index]),889.,595.,345.,17,MINT,1)
	else:
		button("pin","Replace pin" if has_pin else "Pin current",MINT if done else FRAME,TEXT if done else SUB,16)
		button("restore","Swap builds" if done and has_pin else "Restore pin",MINT if has_pin else FRAME,TEXT if has_pin else SUB,16)

func _dialog():
	draw_rect(Rect2(0.,0.,1280.,720.),Color("031818c9"))
	if p.modal=="fit":
		_diagnostics()
		return
	panel(Rect2(347.,152.,586.,415.))
	mono(p.brief.owner.to_upper()+"   /   "+p.brief.model.to_upper(),376.,194.,526.,16,MINT)
	var title_text:String={
		"pack":"Put away the test rig?",
		"submit":"Submit this design?",
		"restore":"Swap the revisions?" if Commission.full(p.record) else "Restore pinned design?",
		"pin":"Replace the pin?",
		"reset":"Reset the draft?",
	}[p.modal]
	word(title_text,375.,241.,530.,29,TEXT,ui.display_font)
	var body_text:String={
		"pack":"Your part choices and finished readings stay on file. The next session opens with the draft assembled. Cancel to continue refitting the parts by hand.",
		"submit":"The customer covers the parts. Your shop earns a design fee of "+money(Commission.FEES[p.brief_index])+". Approval files this revision permanently.",
		"restore":"Your current design and all three readings will become the new pin." if Commission.full(p.record) else "Replace this unfinished draft with the pinned parts, finish and readings. The unfinished draft will be lost.",
		"pin":"Save the current parts, finish and results in place of your previous comparison. The draft stays editable.",
		"reset":"Return to the starter parts and clear active readings. Your pinned design stays in the file.",
	}[p.modal]
	para(body_text,376.,279.,520.,19,TEXT,4)
	line(Vector2(375.,361.),Vector2(906.,361.),LINE,1.5)
	var restore:bool=p.modal=="restore"
	var row:Dictionary=p.record.baseline if restore else p.record.draft
	mono("PINNED PARTS" if restore else "CURRENT PARTS",376.,392.,249.,16,SUB)
	mono(money(Parts.cost(row.parts)),646.,392.,257.,19,TEXT,2)
	for i in 3:
		var id:String=Commission.TESTS[i]
		var x:=376.+i*178.
		box(Rect2(x,411.,170.,52.),FRAME,6)
		word(LABELS[i],x+8.,431.,154.,14,SUB,ui.heavy,1)
		mono(read(id,restore),x+5.,453.,160.,17,MINT,1)
	button("cancel","Cancel",FRAME,TEXT)
	var yes:String={"pack":"Save and leave","submit":"Send to "+p.brief.owner,"pin":"Replace pin","reset":"Reset draft","restore":"Restore pinned design"}[p.modal]
	button("confirm",yes,MINT,TEXT)

func _diagnostics():
	panel(Rect2(320.,90.,640.,550.))
	var parts:Array=p.record.draft.parts
	var issues:Array=p.conflicts
	var count:=issues.size()
	mono("DESIGN CHECK   /   "+p.brief.model.to_upper(),344.,128.,570.,15,MINT)
	word("All parts fit" if not count else "Resolve %d fit issue%s"%[count,"s" if count!=1 else ""],343.,168.,591.,26,TEXT,ui.display_font)
	para("Select an issue to inspect the related component. You can change either side of a mismatch." if issues else "This is a compatibility check. A working configuration can still miss the customer’s workload targets.",344.,195.,589.,16,SUB)
	if issues:
		for i in count:
			var id:="conflict"+str(i)
			var rect:Rect2=areas[id]
			var y:=rect.get_center().y
			box(rect,ACTIVE if hot(id) else FALL,7)
			indicator(Vector2(363.,y),false)
			word(issues[i][2],384.,y+6.,434.,16,TEXT)
			mono(SHORT[issues[i][1]]+" ›",821.,y+5.,102.,14,HOT,2)
	else:
		var board:Dictionary=Parts.BOARDS[parts[1]]
		var shell:Dictionary=Parts.CASES[parts[3]]
		var psu:Dictionary=Parts.SUPPLIES[parts[4]]
		var fan:Dictionary=Parts.COOLERS[parts[5]]
		var labels:=["CPU socket","Memory","Board width","Power plug","Supply format","Cooler height","Power reserve"]
		var specs:=[
			"Socket "+board.socket,
			"DDR%d"%board.ram,
			"%d cm  /  %d cm max"%[board.size,shell.size],
			"%d-pin board  /  %s supply"%[board.pin,"4+4" if psu.pin==8 else "4-pin"],
			psu.psu,
			"%d mm  /  %d mm max"%[fan.height,shell.height],
			"%d W min  /  %d W fitted"%[Parts.minimum_watts(parts),psu.capacity]]
		for i in labels.size():
			var y:=254.+i*44.
			box(Rect2(344.,y-19.,592.,39.),FRAME if i%2==0 else PANEL,6)
			indicator(Vector2(365.,y),true)
			word(labels[i],385.,y+6.,213.,17,TEXT)
			mono(str(specs[i]),585.,y+6.,332.,16,MINT,2)
	button("cancel","Back to the design",MINT,TEXT)


func _lead():
	# Track an exposed tip directly. A fitted cooler hides the sensor.
	# The internal ring shares its exact projected grip in the idle view.
	if p.record.submitted or p.conflicts:return
	var attached:bool=p.probe>=0 and p.stage.mode>0
	var dragging:bool=p.held=="lead"
	if not dragging and not attached:return
	var start:Vector2=p.LEAD.get_center()
	var end:Vector2=p.pointer if dragging else p.stage.anchor(p.probe)
	if not dragging and not p.stage.VIEW.grow(-10.).has_point(end):return
	var i:int=p.lead_target() if dragging else p.probe
	var tone:Color=(MINT if i>=0 else STONE) if dragging else (MINT if i==0 else HONEY)
	if not dragging and p.stage.probe_hidden(i):
		var target:=end
		var axis:=target.direction_to(start)
		var tag:=Vector2.ZERO
		if p.running:
			# Take the short depth leader away from the fan hub. Leave the
			# sensor at the CPU's projected position, including while turning.
			var side:=-1. if target.x<p.stage.anchor(5).x else 1.
			if target.x<424.:side=1.
			if target.x>731.:side=-1.
			tag=target+Vector2(58.*side,-38. if target.y>242. else 38.)
			axis=target.direction_to(tag)
		end+=axis*43.
		for n in 5:
			var tip:=target+axis*(11.+n*6.4)
			line(tip,tip+axis*3.3,NIGHT,4.)
			line(tip,tip+axis*3.3,tone,1.8)
		ring(target,8.,NIGHT,4.)
		ring(target,8.,tone,1.85)
		ring(target,3.,tone,1.)
		if hot("lead_tip"):ring(target,12.,TEXT,2.)
		if p.running:
			var badge:=Rect2(tag-Vector2(26.,12.),Vector2(52.,24.))
			box(badge,DARK,8)
			border(badge,tone,8)
			mono("CPU",tag.x-25.,tag.y+5.,50.,14,tone,1)
			return
		line(end,start,NIGHT,4.5)
		line(end,start,tone,1.8)
		dot(end,3.8,tone)
		return
	var reach:=clampf(start.distance_to(end)*.35,20.,155.)
	var a:=start+Vector2(-reach,10.)
	var b:=end+Vector2(reach*.69,reach*.43)
	var curve:=PackedVector2Array()
	for n in 25:curve.append(start.bezier_interpolate(a,b,end,n/24.))
	path(curve,Color("04211df2"),6.)
	path(curve,tone,2.5)
	dot(start,4.,tone)
	var axis:=(b-end).normalized()
	line(end,end+axis*21.,NIGHT,5.5)
	line(end,end+axis*21.,TEXT,2.)
	line(end+axis*16.,end+axis*39.,NIGHT,10.)
	line(end+axis*16.,end+axis*39.,tone,6.)
	for d in [32.,35.,38.]:
		var u:Vector2=end+d*axis
		line(u-axis.orthogonal()*2.7,u+axis.orthogonal()*2.7,ACTIVE,1.3)
	dot(end,5.,NIGHT)
	dot(end,3.,tone)
	if not dragging:
		ring(end,7.,tone,1.6)
		if hot("lead_tip"):ring(end,12.,TEXT,2.)
		return
	if i<0:return
	var pt:Vector2=end-Vector2(0.,39.)
	pt=pt.clamp(Vector2(400.,165.),Vector2(755.,516.))
	var name_box:=Rect2(pt-Vector2(92.,18.),Vector2(184.,36.))
	box(name_box,DARK,8,4)
	border(name_box,tone)
	icon(i,pt-Vector2(68.,0.),.81,tone)
	word(SHORT[i],pt.x-47.,pt.y+6.,127.,16,TEXT,ui.medium,1)
