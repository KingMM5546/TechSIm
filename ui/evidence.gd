extends Control
## Side-by-side values for the inert case and the current assembly.
## A missing column stays blank. Never synthesize an unmeasured result.
const Diagnosis=preload("res://bench/diagnosis.gd")
const Catalog=preload("res://shop/catalog.gd")
const INK=Color("0c2524fb")
const PANEL=Color("163633")
const LINE=Color("719689")
const GOLD=Color("ffb291")
const PAPER=Color("fff9eb")
const MINT=Color("b9edce")
const SOFT=Color("bed2c9")
const KEYS=["supply","path","visual","response","load"]
var ui
var data:={}
var bars:={}
var serial:=0
var practice:=false
var nameplate:=""
var focus_id:=-1
var hover:=-1
var elapsed:=0.
var anim:=false
var explain:Callable
var detail:=""
var editing:=false
var row_h:=84.
const TOP:=84.

static func recorded(r:Dictionary)->Dictionary:
	# The office and the practice debrief must agree on what was measured.
	var samples:={}
	var initial:Dictionary=r.duplicate(true)
	initial.stage="diagnose"
	for k in KEYS:
		var first:=Diagnosis.reading(initial,k) if k in r.casefile.before else {}
		var latest:=Diagnosis.reading(r,k) if k in r.casefile.after else {}
		if k=="response" and r.casefile.has("trials"):
			var trials:Dictionary=r.casefile.trials
			if first and "before" in trials:first.trial=trials.before
			if latest and "after" in trials:latest.trial=trials.after
		samples[k]=[first,latest]
	return samples

func setup(game,r:Dictionary,on_item:Callable):
	ui=game.ui
	explain=on_item
	ui.modal.add_child(self)
	editing=game.mode=="working_notes"
	row_h=77. if editing else 84.
	ui.rect(self,45,41 if editing else 56,616,564 if editing else 608)
	accessibility_name="Intake and retest measurements"
	var c:Dictionary=r.casefile
	nameplate=Catalog.MODEL[Diagnosis.kind(r)]
	serial=c.serial
	practice=game.practice.active
	var w:=Diagnosis.watts(r)
	bars={"supply":[4.8,5.2,6.],"path":[0.,.5,5.5],"visual":[0.,0.,2.],
		"response":[95.,100.,100.],"load":[.95*w,1.05*w,w*1.5]}
	if Catalog.TESTER[Diagnosis.kind(r)]=="thermal":bars.load=[40.,70.,105.]
	data=recorded(r)
	focus_id=KEYS.find(c.after.keys().back()) if c.after else (KEYS.find(c.before.keys().back()) if c.before else -1)
	if not game.reduced:
		anim=true
		set_process(true)
	else:
		elapsed=1.
		set_process(false)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_exited.connect(func():hover=-1;queue_redraw())
	set_focus_mode(FOCUS_ALL if focus_id>=0 else FOCUS_NONE)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	if focus_id>=0:select(focus_id)

func _process(dt:float):
	elapsed+=dt
	queue_redraw()
	if elapsed>=.49:
		anim=false
		set_process(false)

func selected(i:int)->bool:
	return i>=0 and i<KEYS.size() and (not data[KEYS[i]][0].is_empty() or not data[KEYS[i]][1].is_empty())

func select(i:int):
	if not selected(i):return
	focus_id=i
	accessibility_description=Diagnosis.IDS[KEYS[i]]+", intake "+spoken_value(data[KEYS[i]][0])+", retest "+spoken_value(data[KEYS[i]][1])
	if explain.is_valid():explain.call(KEYS[i],data[KEYS[i]])
	queue_redraw()

func _gui_input(e):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var n:=floori((e.position.y-TOP)/row_h)
		if e.position.x<11 or e.position.x>size.x-11 or fposmod(e.position.y-TOP,row_h)>row_h-5.:n=-1
		hover=n if selected(n) else -1
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and hover>=0:
			select(hover)
			grab_focus()
			accept_event()
		queue_redraw()
	if e is InputEventKey and e.pressed and e.keycode in [KEY_UP,KEY_DOWN]:
		for j in range(1,6):
			var i:=posmod(focus_id+j*(1 if e.keycode==KEY_DOWN else -1),5)
			if selected(i):
				select(i)
				accept_event()
				break

static func spoken_value(s:Dictionary)->String:
	var label:=value_text(s) if s else "no sample"
	return label+"  "+s.trial if s.has("trial") else label

static func value_text(s:Dictionary)->String:
	if not s:return "—"
	match s.unit:
		"Ω":return "OL" if s.value>=999. else "%.2f Ω"%s.value
		"marks":return "%d mark%s"%[s.value,"" if s.value==1 else "s"]
		"%":return Diagnosis.response_label(s)
		"°C":return "%d °C"%s.value
	return "%.2f %s"%[s.value,s.unit]

func _ink(copy:String,x:float,y:float,w:float,px:int,c:Color,font:Font,end:=false):
	draw_string(font,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_RIGHT if end else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func _band(p:Vector2,k:String,s:Dictionary,i:int):
	var band:Array=bars[k]
	var track:=Vector2(165,4)
	var lo:float=track.x*float(band[0])/band[2]
	var hi:float=track.x*float(band[1])/band[2]
	if not s:return
	draw_rect(Rect2(p,track),Color("42635b"))
	draw_rect(Rect2(p+Vector2(lo,-2),Vector2(maxf(5.,hi-lo),9)),Color("558f6e"))
	for j in 11:
		var a:=p+Vector2(track.x*j*.1,7)
		draw_line(a,a+Vector2(0,4 if j%5==0 else 2),LINE)
	var amount:=clampf(float(s.value)/band[2],0.,1.)
	# No numeric grade is exposed for a physical response. Show one of
	# the same three discrete states the instrument actually reported.
	if s.unit=="%":amount=0. if is_zero_approx(float(s.value)) else .5 if s.suspect else 1.
	var t:=smoothstep(0.,.3,elapsed-float(i)*.04)
	var x:=p+Vector2(t*amount*track.x,2.5)
	var color:=GOLD if s.suspect else MINT
	draw_line(p+Vector2(0,2.5),x,color,2.2,true)
	draw_circle(x,6.1,INK,true,-1,true)
	if s.suspect:
		draw_colored_polygon(PackedVector2Array([x+Vector2.UP*7.,x+Vector2(6.,4),x+Vector2(-6.,4)]),color)
	else:
		draw_circle(x,4.6,color,true,-1,true)

func _draw():
	var plate=ui.style(INK,15)
	plate.set_border_width_all(1)
	plate.border_color=Color("94c9ab4c")
	draw_style_box(plate,Rect2(Vector2.ZERO,size))
	_ink("MEASUREMENTS    ·    "+nameplate.to_upper(),23.,32.,433,14,MINT,ui.tracked)
	_ink("PRACTICE" if practice else "#%03d"%serial,452.,32.,141,16,SOFT,ui.mono,true)
	_ink("Test",24.,70.,176.,18,PAPER,ui.medium)
	_ink("Intake",224.,70.,159.,18,PAPER,ui.medium)
	_ink("Retest",419.,70.,168.,18,PAPER,ui.medium)
	for i in 5:
		var k:String=KEYS[i]
		var pair:Array=data[k]
		var y:=TOP+row_h*i
		var lit:=i==focus_id
		var block=ui.style(ui.ACTIVE if lit else (PANEL if selected(i) else Color("112e2b")),8)
		if hover==i or (lit and has_focus()):
			block.set_border_width_all(2)
			block.border_color=PAPER if hover==i else MINT
		draw_style_box(block,Rect2(11,y,594,row_h-5))
		if lit:draw_style_box(ui.style(MINT,2),Rect2(11,y+13,4,row_h-31))
		_ink(Diagnosis.IDS[k],25,y+31.,187.,18,PAPER if selected(i) else SOFT,ui.medium)
		var first:Dictionary=pair[0] if pair[0] else pair[1]
		_ink("Ref  "+first.reference if first else "No sample",25.,y+55.,187.,15,SOFT,ui.mono)
		for j in 2:
			var v:Dictionary=pair[j]
			var col:=224.+195.*j
			_ink(value_text(v),col,y+(34. if v else 45.),170.,21,(GOLD if v.suspect else MINT) if v else LINE,ui.mono)
			_band(Vector2(col,y+49.),k,v,i)
	var y:=TOP+5.*row_h+21.
	draw_circle(Vector2(29.,y-5.),4.8,MINT,true,-1,true)
	_ink("In range",43.,y,92,15,MINT,ui.medium)
	draw_colored_polygon(PackedVector2Array([Vector2(140,y-12),Vector2(146,y-1),Vector2(134,y-1)]),GOLD)
	_ink("Outside range",155.,y,137,15,GOLD,ui.medium)
	_ink("Shaded band = reference range",300.,y,291,15,SOFT,ui.normal,true)
	draw_line(Vector2(24.,y+13.),Vector2(592.,y+13.),ui.EDGE)
	var prompt:="Record a test at the bench to compare your readings here." if focus_id<0 else "Select a test for details. Each row has its own scale."
	if editing:prompt=detail if detail else "Only recorded tests count as evidence. Your notes stay private."
	draw_multiline_string(ui.normal,Vector2(24.,y+38.),prompt,HORIZONTAL_ALIGNMENT_LEFT,565,16,2,PAPER if detail else SOFT)
