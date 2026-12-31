extends "res://ui/design/panels.gd"
## The brief and component choices stay legible while the right-hand station
## changes. No numeric results are printed until that instrument has run.
func _draw():
	areas=p.targets(true)
	draw_rect(Rect2(0.,0.,1280.,720.),DARK)
	draw_rect(Rect2(0.,74.,1280.,566.),NIGHT)
	line(Vector2(20.,73.),Vector2(1260.,73.),LINE,1.)
	line(Vector2(20.,641.),Vector2(1260.,641.),LINE,1.)
	_header()
	_ticket()
	_list()
	_stage()
	panel(Rect2(865.,84.,395.,546.))
	match p.tab:
		"parts":_parts()
		"tests":_station()
		"compare":_compare()
	_footer()
	if p.tab=="tests" and p.tool=="heat":_lead()
	if p.held!="lead" and not p.modal:_markers()
	photo.visible=not p.modal
	if p.modal:
		areas=p.targets()
		_dialog()
	if p.focus and p.focus in areas:
		var r:Rect2=areas[p.focus]
		border(r.grow(1.),NIGHT,10,3)
		border(r.grow(2.),MINT,11,2)

func _header():
	var a:=Vector2(50.,30.)
	path(PackedVector2Array([a+Vector2(-19.,0.),a+Vector2(0.,-11.),a+Vector2(19.,0.),a+Vector2(0.,11.),a+Vector2(-19.,0.)]),MINT,2.)
	for off in [7.,14.]:
		path(PackedVector2Array([a+Vector2(-19.,off),a+Vector2(0.,off+11.),a+Vector2(19.,off)]),TEXT if off>8 else MINT,2.)
	word("Design studio",87.,46.,208.,25,TEXT,ui.display_font)
	for i in 3:
		var id:String=p.TABS[i]
		var r:Rect2=areas[id]
		var pos:=r.get_center()
		var text:String=["Parts","Test bench","Compare"][i]
		var active:bool=p.tab==id
		if hot(id) and not active:box(r,FRAME,8)
		word(text,r.position.x,46.,r.size.x,19,MINT if active or hot(id) else SUB,ui.medium,1)
		if active:
			var w:float=ui.medium.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,19).x*.53
			line(Vector2(pos.x-w,61.),Vector2(pos.x+w,61.),MINT,2.)
	word("Paid" if p.record.submitted else "Design fee",832.,46.,131.,17,SUB,ui.normal,2)
	mono(money(Commission.FEES[p.brief_index]),971.,47.,104.,22,MINT,2)
	button("leave","Back",FRAME,TEXT)

func _ticket():
	panel(Rect2(20.,84.,271.,245.))
	dot(Vector2(58.,122.),28.,ACTIVE)
	if not photo.texture or p.modal:word(p.brief.owner.left(1),33.,132.,50.,27,TEXT,ui.display_font,1)
	mono(p.brief.owner.to_upper()+"    ·    "+str(p.brief_index+1)+" OF 3",93.,111.,184.,14,MINT)
	word(p.brief.title,93.,137.,183.,21,TEXT,ui.display_font)
	para("“"+p.brief.work+"”",34.,165.,242.,16,TEXT,2)
	line(Vector2(34.,196.),Vector2(277.,196.),LINE,1.)
	var cost:=Parts.cost(p.record.draft.parts)
	var over:bool=cost>p.brief.budget
	word("Parts",34.,217.,60.,16,TEXT)
	mono(money(cost)+" / "+money(p.brief.budget),91.,217.,185.,16,HOT if over else MINT,2)
	box(Rect2(34.,225.,242.,6.),LINE,3)
	box(Rect2(34.,225.,242.*minf(1.,float(cost)/p.brief.budget),6.),HOT if over else MINT,3)
	for i in 3:
		var id:String=Commission.TESTS[i]
		var y:=251.+i*28.
		var seen:bool=p.known(id)
		word(LABELS[i],34.,y+5.,68.,15,TEXT)
		mono(target(id),103.,y+5.,85.,15,SUB)
		mono(read(id),188.,y+5.,66.,15,MINT if not seen or p.passed(id) else HOT,2)
		if seen:indicator(Vector2(267.,y),p.passed(id))
		else:ring(Vector2(267.,y),6.,LINE,2.)

func _list():
	panel(Rect2(20.,338.,271.,292.))
	mono("COMPONENTS",35.,363.,150.,15,MINT)
	mono("1 – 6",210.,363.,65.,13,SUB,2)
	for i in 6:
		var id:="slot"+str(i)
		var rect:Rect2=areas[id]
		var center:=rect.get_center()
		var selected:bool=p.tab=="parts" and p.slot==i
		var bad:=false
		for issue in p.conflicts:
			if i==issue[0] or i==issue[1]:bad=true
		var loose:bool=i in p.stage.rig.out
		var text_color:=HONEY if loose else MINT if selected or hot(id) else TEXT
		if selected or hot(id):box(rect,ACTIVE if hot(id) else FRAME,7)
		if selected:box(Rect2(rect.position+Vector2(0.,6.),Vector2(3.,rect.size.y-12.)),MINT,2)
		if areas.has("site"+str(i)) or loose:
			dot(Vector2(47.,center.y),11.,HONEY if loose else MINT if selected else NIGHT)
			mono(str(i+1),35.,center.y+4.,24.,14,ON if selected or loose else TEXT,1)
		else:icon(i,Vector2(47.,center.y),.82,HOT if bad else text_color)
		word(SHORT[i],64.,center.y+5.,84.,16,text_color)
		var part:Dictionary=Parts.MENU[i][p.record.draft.parts[i]]
		mono(part.name,149.,center.y+5.,95. if bad else 121.,15,HOT if bad else MINT if hot(id) or selected else SUB,2)
		if bad:indicator(Vector2(261.,center.y),false)

func _stage():
	var frame:=Rect2(303.,84.,550.,546.)
	box(frame,NIGHT,13,5)
	draw_texture_rect(wash,Rect2(304.,93.,548.,467.),false)
	box(Rect2(304.,85.,548.,55.),DARK,12)
	draw_rect(Rect2(304.,120.,548.,20.),DARK)
	word(p.brief.model,321.,121.,120.,23,TEXT,ui.display_font)
	for i in 3:
		var caption:String=["Closed","Cutaway" if p.running else "Open","Service"][i]
		button(p.VIEWS[i],caption,MINT if i==p.stage.mode else FRAME,STONE if p.running and i==2 else TEXT,16)
	for j in 17:
		var y:=157.+22.*j
		for x in [315.,841.]:
			line(Vector2(x,y),Vector2(x+(12. if j%4==0 else 5.)*(1. if x<400. else -1.),y),Color("abd2bc57"),1.3)
	for i in 3:
		var r:=125.+i*36.
		draw_arc(Vector2(578.,342.),r,0.,TAU,162,Color("c0ead713"),1.,true)
	# Shadow under the product stage, separate from the live panel shadow.
	draw_set_transform(Vector2(577.,489.),0.,Vector2(1.,.21))
	for i in 10:dot(Vector2(0.,0.),159.+i*4.,Color("0017150d"))
	draw_set_transform(Vector2.ZERO)
	var listening:bool=p.tab=="tests" and p.tool=="noise" and not p.conflicts
	var mic_pos:Vector2=p.stage.VIEW.position+p.stage.Acoustic.at(p.mic)
	if listening:
		draw_set_transform(mic_pos+Vector2(0.,103.),0.,Vector2(1.,.28))
		for i in 6:dot(Vector2.ZERO,20.+i*3.,Color("00171533"))
		draw_set_transform(Vector2.ZERO)
	if p.stage.mode==2 or p.stage.moving>=0:_wells()
	var image:Texture2D=p.stage.texture()
	if image:draw_texture_rect(image,p.stage.VIEW,false)
	if listening:
		var accent:=HONEY if hot("micbody") else MINT
		if p.running and p.stage.seated():
			for i in 3:
				var phase:=fposmod(i/3.+p.progress*4.,1.) if not p.g.reduced else float(i)/3.
				draw_arc(mic_pos,29.+phase*28.,-.58,.58,26,Color(accent,1.-phase*.7),2.5,true)
		var tag:=Rect2(mic_pos.x-37.,mic_pos.y+115.,74.,29.)
		box(tag,DARK,8)
		border(tag,accent)
		mono("%.1f m"%(p.mic*.1),tag.position.x+2.,tag.position.y+19.,70.,15,accent,1)
	if p.preview_pin:
		box(Rect2(316.,153.,179.,32.),HONEY,6)
		mono("PINNED VERSION",325.,175.,161.,15,ON,1)
	elif p.running:
		box(Rect2(316.,153.,157.,32.),DARK,6)
		var seated:bool=p.stage.seated()
		Finish.led(self,Vector2(332.,169.),MINT if seated else HONEY,true)
		mono("UNDER LOAD" if seated else "SEATING",347.,175.,111.,15,MINT if seated else HONEY)
	if p.held=="lead":_markers()
	if p.picked>=0 and p.hover=="model" and not p.running and not p.held:
		var name0:String=Parts.MENU[p.picked][p.visible_draft().parts[p.picked]].name
		var c:Vector2=p.pointer+Vector2(0.,36.)
		c=c.clamp(Vector2(414.,170.),Vector2(742.,521.))
		box(Rect2(c-Vector2(103.,17.),Vector2(206.,34.)),DARK,8,4)
		border(Rect2(c-Vector2(103.,17.),Vector2(206.,34.)),STONE)
		word(SHORT[p.picked]+"   /   "+name0,c.x-94.,c.y+5.,188.,15,TEXT,ui.heavy,1)
	box(Rect2(304.,540.,548.,89.),DARK,12)
	draw_rect(Rect2(304.,540.,548.,24.),DARK)
	line(Vector2(304.,540.),Vector2(852.,540.),LINE,1.)
	if areas.has("handle"):
		var next:int=p.service_action()
		var fitting:bool=next in p.stage.rig.out
		word("Drag  ·  Scroll to zoom",316.,568.,181.,15,SUB,ui.normal)
		button("handle",p.stage.rig.verb(next),MINT if fitting or p.stage.mode==2 else FRAME,TEXT,16)
	else:word("Drag to turn    ·    Scroll to zoom",320.,568.,349.,16,SUB,ui.normal)
	for i in 3:button(["smaller","larger","home"][i],["−","+","Fit"][i],FRAME,TEXT,16)
	mono("FINISH",320.,608.,104.,16,SUB)
	var current:int=p.visible_draft().finish
	if not areas.has("paint0"):
		var state:="Pinned" if p.preview_pin else "Approved" if p.record.submitted else "Under test"
		dot(Vector2(456.5,603.),16.,NIGHT)
		dot(Vector2(456.5,603.),14.,Color(Parts.FINISHES[current]))
		word(Parts.PAINT[current],483.,609.,164.,17,TEXT,ui.medium)
		word(state,648.,609.,181.,16,SUB,ui.normal,2)
		border(frame,Color("9cd9ba35"),13)
		return
	for i in 5:
		var id:="paint"+str(i)
		var pt:=Vector2(456.5+i*48.,603.)
		var col:=Color(Parts.FINISHES[i])
		dot(pt,17.,NIGHT)
		dot(pt,15.,col)
		draw_arc(pt,13.,PI*1.13,PI*1.8,27,Color("ffffff88"),1.6,true)
		if hot(id) or current==i:ring(pt,18.,MINT if hot(id) else TEXT,2.)
		if current==i:tick(pt,12.,ON if i==3 else TEXT)
	word(Parts.PAINT[current],691.,609.,138.,17,TEXT,ui.heavy,2)
	border(frame,Color("9cd9ba35"),13)

func _wells():
	# Each loose model is rendered once by the stage, with the same mesh
	# used in the assembled tower. These marks sit underneath the part.
	for i in p.Service.BAYS:
		var id:="well"+str(i)
		var area:Rect2=p.stage.well(i)
		var center:=area.get_center()
		var loose:bool=i in p.stage.rig.out
		var tag:=center-Vector2(31.,0.)
		box(area,ACTIVE if hot(id) else Color("173f39") if loose else Color("082727b5"),9,3)
		border(area,HONEY if hot(id) else MINT if loose else Color("668579"),9,2 if hot(id) else 1)
		if loose or p.stage.moving==i:
			dot(tag,11.,HONEY if hot(id) else MINT)
			mono(str(i+1),tag.x-10.,tag.y+5.,20.,14,ON,1)
			continue
		ring(tag,10.,LINE,1.2)
		mono(str(i+1),tag.x-10.,tag.y+5.,20.,14,SUB,1)
		var names:=["CPU","Board","RAM","","Power","Cooler"]
		word(names[i],tag.x+12.,tag.y+5.,62.,14,SUB,ui.medium,1)
		for side in [-1.,1.]:
			var start:=center+Vector2(13.,side*20.)
			line(start-Vector2(15.,0.),start+Vector2(15.,0.),LINE,1.4)

func _markers():
	for i in 6:
		var id:="site"+str(i)
		if not areas.has(id):continue
		var anchor:Vector2=p.stage.anchor(i)
		var cap:Vector2=areas[id].get_center()
		var active:bool=hot(id) or p.tab=="parts" and p.slot==i or p.tab=="tests" and p.held!="lead" and p.probe==i
		var tone:=MINT if active else TEXT
		line(anchor,cap,NIGHT,3.4)
		line(anchor,cap,tone,1.45)
		dot(anchor,3.5,NIGHT)
		dot(anchor,2.2,tone)
		dot(cap,14.,NIGHT)
		dot(cap,11.5,tone if active else DARK)
		ring(cap,12.,tone,1.6)
		mono(str(i+1),cap.x-11.,cap.y+5.,22.,16,ON if active else TEXT,1)

func _parts():
	var s:int=p.slot
	mono("PART   /   %02d"%[s+1],1102.,118.,133.,15,MINT,2)
	word(Parts.CATEGORIES[s],881.,122.,213.,23,TEXT,ui.display_font)
	para(Parts.LESSONS[s],881.,150.,356.,17,SUB)
	for i in 4:
		var id:="pick"+str(i)
		var r:Rect2=areas[id]
		var current:bool=p.record.draft.parts[s]==i
		var c:=r.get_center()
		var item:Dictionary=Parts.MENU[s][i]
		var trial:Array=p.record.draft.parts.duplicate()
		trial[s]=i
		var bad:=false
		for problem in Parts.conflicts(trial):
			if problem[0]==s or problem[1]==s:bad=true
		var bg:=ACTIVE if hot(id) else FRAME if current else PANEL
		box(r,bg,8,1)
		if current or hot(id):border(r,MINT if current else BRASS,8,2 if current else 1)
		var x:=r.position.x+16.
		if current:indicator(Vector2(x+4.,c.y-10.),true)
		else:ring(Vector2(x+4.,c.y-10.),7.,SUB)
		word(item.name,x+22.,c.y-4.,190.,18,MINT if current else TEXT)
		var expensive:bool=Parts.cost(trial)>p.brief.budget
		mono(money(item.cost),x+206.,c.y-4.,129.,17,HOT if expensive else MINT,2)
		var info:=Parts.info(s,i).replace("   /   "," · ")
		if s==3:
			info="%d cm · %s · %d mm lid · %s"%[item.size,item.psu,item.height,["Quiet","Standard","Vented","Open"][i]]
		elif s==4:
			info+=" · "+("±0 dB" if item.noise==0 else "%+.1f dB"%(item.noise*.1))
		mono(info,x,c.y+20.,313. if bad else 337.,15,SUB)
		if bad:indicator(Vector2(x+326.,c.y+15.),false)
	_fit_strip()

func _fit_strip():
	var r:Rect2=areas.fit
	box(r,DARK if not hot("fit") else FRAME,9)
	border(r,MINT if hot("fit") else LINE,9)
	var load_w:=Parts.load_watts(p.record.draft.parts)
	var minimum:=Parts.minimum_watts(p.record.draft.parts)
	var available:int=Parts.SUPPLIES[p.record.draft.parts[4]].capacity
	var clear:bool=not p.conflicts
	indicator(Vector2(899.,525.),clear,true)
	word("Parts compatible" if clear else "%d fit issue%s"%[p.conflicts.size(),"s" if p.conflicts.size()>1 else ""],916.,531.,201.,17,TEXT)
	mono("DETAILS  ›",1113.,530.,118.,15,MINT,2)
	if clear:
		mono("LOAD  %d W"%load_w,893.,558.,153.,15,SUB)
		mono("SUPPLY  %d W"%available,1059.,558.,172.,15,SUB,2)
		box(Rect2(893.,568.,338.,8.),LINE,3)
		box(Rect2(893.,568.,338.*load_w/available,8.),MINT,3)
		var needle:=893.+338.*minimum/available
		line(Vector2(needle,564.),Vector2(needle,580.),HONEY,2.4)
		mono("%d W minimum with 25%% reserve"%minimum,892.,600.,341.,15,SUB)
	else:
		para(p.conflicts[0][2],894.,559.,336.,16,TEXT)
		mono("Inspect both parts before testing",894.,600.,335.,14,HONEY)

func _footer():
	if p.running:
		mono("LIVE    /    "+p.tool.to_upper(),33.,685.,188.,16,MINT)
		para(p.status(),263.,676.,749.,17,TEXT)
		mono("Esc    Stop run",1030.,685.,213.,16,SUB,2)
		return
	var bad:bool=not p.conflicts.is_empty()
	button("review","Check fit" if not bad else "Review fit  ·  "+str(p.conflicts.size()),HOT if bad else FRAME,TEXT)
	var tone:=HOT if p.warning and p.note_time>0. or bad and p.note_time<=0. else TEXT
	para(p.status(),263.,676.,626. if not p.record.submitted else 773.,17,tone)
	if p.record.submitted:
		button("done","Close archive",TEXT,TEXT)
	else:
		button("reset","Reset draft",FRAME,TEXT,16)
		if not areas.has("submit"):
			mono("TESTS    %d / 3"%p.record.measured.size(),1084.,675.,153.,15,SUB,1)
			for n in 3:
				box(Rect2(1088.+n*51.,687.,45.,4.),MINT if p.known(Commission.TESTS[n]) else LINE,2)
			return
		var ready:bool=not p._reason
		var caption:String="Submit design" if ready else "Review results" if Commission.full(p.record) else "Test bench   %d/3"%p.record.measured.size()
		if p.tab=="tests" and not Commission.full(p.record):
			for i in 3:
				if not p.known(Commission.TESTS[i]):
					caption="Next    ·    "+TEST_NAMES[i]
					break
		button("submit",caption,MINT if ready or p.tab=="parts" and not bad else FRAME,TEXT)

