extends Control
## A self-contained teaching fixture. Nothing on this card can change,
## reveal, bill or complete an active customer's repair.
const Art=preload("res://ui/artwork.gd")
const D=preload("res://bench/diagnosis.gd")
const Book=preload("res://bench/casebook.gd")
const LABELS=["Source","Harness","Edge","Link","Logic","Output"]
const CODE=["5 V","J1","P1","L1","C1","I/O"]
const POINT=[["output"],["contacts"],["harness"],["link"],["card"],["harness","link"],["contacts","card"],["output"]]
const IDS=["source","harness","contacts","link","card","output"]
const IMAGE={"contacts":"fixtures/p1","harness":"fixtures/j1","link":"fixtures/l1","card":"fixtures/c1"}
const PROBES=["supply","path","visual","response","load"]
const FAULTS=[2,3,1,0,4]
const FOCUS=["supply","path","supply","path","load","supply","path","response"]
const GOOD=Color("b9edce")
const BAD=Color("ffb291")
const DARK=Color("0b2829")
const EDGE=Color("38625e")
var g
var ui
var target:=""
var device:="pad"
var fault:=0
var probe:=""
var part:=0
var healthy:=false
var expanded:=false
var texture:Texture2D
var frame:TextureRect
var toggle:Button
var turn:Button
var seconds:=0.
var reading:Dictionary={}
var card:Control
var sample:=""
var illustration:=""
var zoom:Button
var variant:Button
var show_socket:=false
var clip_in:=false
var previous:Callable
var previous_mode:=""
var compact:=false
var status:=""
var alternate:=""
var part_name:=""
var seat_readout:=""

func setup(game,left:bool,kind:String,v:int,focus:="",in_socket:=false):
	g=game
	ui=g.ui
	device=kind
	fault=v
	clip_in=in_socket
	target=focus
	if target:
		# The guide runs on example fixtures, never the current job.
		device="keyboard" if target=="response" else "pad"
		fault=FAULTS[PROBES.find(target)]
	mouse_filter=MOUSE_FILTER_IGNORE
	compact=left and g.mode=="lesson"
	position=Vector2(45 if left else 614,36 if compact else 46)
	size=Vector2(616,566 if compact else 628)
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ui.modal.add_child(self)
	var plate=ui.style(ui.SURFACE,16)
	plate.set_border_width_all(1)
	plate.border_color=Color("94c9ab4c")
	plate.shadow_size=15
	plate.shadow_color=Color("03121066")
	var bg=ui.plate(self,0,0,size.x,size.y,DARK,16)
	bg.add_theme_stylebox_override("panel",plate)
	bg.show_behind_parent=true
	frame=TextureRect.new()
	add_child(frame)
	if compact:ui.rect(frame,76,49,464,261)
	else:ui.rect(frame,28,53,560,315)
	frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.mouse_filter=MOUSE_FILTER_IGNORE
	zoom=_button("Enlarge",expand,413 if compact else 459,258 if compact else 316,117)
	variant=_button("See socket",swap,88 if compact else 40,258 if compact else 316,163)
	variant.add_theme_stylebox_override("normal",ui.style(Color("0b2524ef"),8,5))
	toggle=_button("Compare healthy reading",switch,28,501 if compact else 562,276)
	turn=_button("Next reading",other,316,501 if compact else 562,272)
	_establish_focus.call_deferred()
	refresh()
	set_process(not g.reduced)

func _establish_focus():
	if not is_inside_tree() or expanded:return
	if not is_instance_valid(get_viewport().gui_get_focus_owner()):
		ui.first=toggle
		toggle.grab_focus()

func _button(copy:String,cb:Callable,x:int,y:int,w:int)->Button:
	var btn:=Button.new()
	btn.text=copy
	btn.pressed.connect(cb)
	add_child(btn)
	ui.decorate(btn,false,16)
	ui.rect(btn,x,y,w,42)
	btn.add_theme_stylebox_override("normal",ui.style(ui.PALE if copy!="Enlarge" else Color("0b2524ef"),8,5))
	return btn

func expand():
	if not texture or expanded:return
	g.cues.play("focus")
	expanded=true
	previous=g.back
	previous_mode=g.mode
	if previous_mode=="lesson":g.guide_voice.dismiss()
	g.mode="reading"
	g.back=collapse
	card=preload("res://ui/loupe.gd").new()
	var label:String=D.IDS[target] if target else Book.title(device,fault)
	card.open(self,"FIELD NOTES    ·    "+label.to_upper())

func collapse():
	if not expanded:return
	expanded=false
	g.cues.play("back")
	card.hide()
	card.queue_free()
	g.back=previous
	g.mode=previous_mode
	zoom.grab_focus()

func swap():
	if expanded or target or not variant.visible:return
	var subject:String=POINT[fault][part%POINT[fault].size()]
	if subject=="link":clip_in=not clip_in
	elif subject=="card":show_socket=not show_socket
	g.cues.play("slide")
	refresh()

func switch():
	if expanded:return
	healthy=not healthy
	g.cues.play("toggle")
	refresh()

func other():
	if expanded:return
	g.cues.play("notes")
	if POINT[fault].size()>1 or target:
		part=1-part
		if target:probe="" if part==0 else ["path","supply","load","visual","response"][PROBES.find(target)]
	else:
		probe=PROBES[(PROBES.find(sample)+1)%PROBES.size()]
	refresh()

func refresh():
	var point:String=POINT[fault][part%POINT[fault].size()]
	sample=target if target else FOCUS[fault]
	if not fault:sample="response" if device!="pad" else "supply"
	if probe:sample=probe
	if not target and fault in [5,6]:
		sample=["supply","path"][part] if fault==5 else ["path","load"][part]
	illustration=target if target else IMAGE.get(point,"pack" if device=="pad" else "models/"+device)
	if target=="response":illustration="models/keyboard"
	elif fault==7:illustration="seats/"+device
	elif not target and point in IMAGE:
		if point=="link" and clip_in:illustration+="_clip"
		if point=="card":
			if show_socket:illustration+="_lift"
		elif healthy:illustration+="_ok"
	variant.visible=not target and point in ["link","card"]
	if point=="link":variant.text="See soldered" if clip_in else "See clip-in"
	elif point=="card":variant.text="Show fitted" if show_socket else "Lift card"
	texture=Art.artwork(illustration)
	if not texture and fault==7:texture=Art.artwork("pack" if device=="pad" else "models/"+device)
	if not texture:texture=Art.artwork("visual")
	frame.texture=texture
	toggle.text="Show fault reading" if healthy else "Compare healthy reading"
	if target:turn.text="Original reading" if part else "Cross-check"
	elif fault in [5,6]:turn.text="First fault" if part else "Second fault"
	else:turn.text="Next reading"
	var test:={"stage":"diagnose","kind":device,"casefile":{"variant":-1 if healthy else fault,"serial":12}}
	reading=D.reading(test,sample)
	if fault==7:
		var local:=Book.Modules.get_part(device)
		var measured:=D.Parts.seat_sample(healthy)
		part_name="Right motor" if device=="pad" else D.Parts.part_label(test,local)
		seat_readout=measured[0]+" "+measured[1]
	status="IN RANGE" if not reading.suspect else "OUTSIDE RANGE"
	alternate="REFERENCE" if healthy else "FAULT SAMPLE"
	queue_redraw()

func _process(dt):
	if not expanded and not g.reduced:
		seconds=fmod(seconds+dt*1.12,2400.)
		queue_redraw()

func text_at(x:int,y:int,copy:String,pixels:int,font:Font,color:Color,wide:=-1):
	draw_string(font,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_LEFT,wide,pixels,color)

func _draw():
	if not is_instance_valid(frame):return
	var label:="INSTRUMENTS" if target else "SERVICE"
	if variant.visible:
		if POINT[fault][part%POINT[fault].size()]=="link":label="L1   /   "+("CLIP-IN" if clip_in else "SOLDERED")
		else:label="C1   /   "+("LIFTED" if show_socket else "FITTED")
	text_at(28,33,"EXAMPLE    ·    "+label,14,ui.tracked,ui.GREEN,365)
	var cap:String=D.IDS[sample]
	if fault in [5,6]:cap="Fault %d of 2"%(1+part)
	draw_string(ui.medium,Vector2(401,33),cap,HORIZONTAL_ALIGNMENT_RIGHT,187,16,ui.SUB)
	draw_rect(Rect2(frame.position-Vector2.ONE,frame.size+Vector2.ONE*2.),ui.EDGE,false,1.)
	if compact:draw_set_transform(Vector2(0,-58.),0.,Vector2.ONE)
	for i in 29:
		var x:=28+20*i
		draw_line(Vector2(x,390),Vector2(x,486),Color("7892831d"),1.)
	for i in 6:
		draw_line(Vector2(28,390+19*i),Vector2(588,390+19*i),Color("7892831d"),1.)
	if fault==7:_seat()
	else:_circuit()
	var value:=preload("res://ui/evidence.gd").value_text(reading)
	var tone:Color=BAD if reading.suspect else GOOD
	text_at(28,497,alternate+"   ·   "+D.IDS[sample].to_upper(),14,ui.tracked,ui.MINT)
	text_at(28,532,value,25,ui.heavy,tone)
	text_at(164,530,status,15,ui.mono,tone)
	draw_string(ui.mono,Vector2(344,531),"Ref   "+str(reading.reference),HORIZONTAL_ALIGNMENT_RIGHT,242,15,ui.CREAM)


func _battery_path():
	# The service adapter compares a regulated input and output. These
	# ports are independent of the 3.72 V measurement at the battery.
	var ink:Color=GOOD if healthy else BAD
	var bg:StyleBoxFlat=ui.style(DARK,8)
	draw_style_box(bg,Rect2(27,392,163,85))
	draw_string(ui.tracked,Vector2(40,411),"5 V FIXTURE",HORIZONTAL_ALIGNMENT_LEFT,144,13,ui.MINT)
	draw_string(ui.mono,Vector2(40,439),"IN    5.00 V",HORIZONTAL_ALIGNMENT_LEFT,141,16,GOOD)
	draw_string(ui.mono,Vector2(40,462),"OUT   "+("5.00 V" if healthy else "0.00 V"),HORIZONTAL_ALIGNMENT_LEFT,141,16,ink)
	draw_line(Vector2(205,395),Vector2(205,476),EDGE,1.6)
	var base:=Vector2(226,419)
	var box:StyleBoxFlat=ui.style(Color("173f38"),5)
	box.border_color=GOOD
	box.set_border_width_all(1)
	draw_style_box(box,Rect2(base,Vector2(100,42)))
	draw_rect(Rect2(326,430,5,19),GOOD)
	draw_string(ui.medium,Vector2(227,408),"Battery",HORIZONTAL_ALIGNMENT_LEFT,103,16,GOOD)
	draw_string(ui.mono,Vector2(238,446),"3.72 V",HORIZONTAL_ALIGNMENT_CENTER,75,17,GOOD)
	var joined:float=1. if healthy else (.0 if g.reduced else .21+.19*sin(seconds*4.))
	var face:=397.+36.*joined
	for i in 2:
		var y:=432.+i*15.
		draw_line(Vector2(331,y),Vector2(face,y),Color("ef8961") if not i else Color("081411"),5.,true)
		draw_line(Vector2(434,y),Vector2(450,y),ui.HONEY,3.5,true)
	draw_style_box(ui.style(Color("f6f1dc"),3),Rect2(face-19.,423,36,33))
	draw_rect(Rect2(face-12.,426.,5.,27.),Color("b3b4ac"))
	draw_style_box(ui.style(Color("608375"),4),Rect2(450,418,35,43))
	draw_rect(Rect2(459,424,6,30),Color("173228"))
	draw_string(ui.medium,Vector2(339,408),"Pack plug",HORIZONTAL_ALIGNMENT_CENTER,133,16,ink)
	draw_string(ui.medium,Vector2(476,444),"Seated" if healthy else "Loose",HORIZONTAL_ALIGNMENT_CENTER,112,18,ink)
	if not healthy:
		draw_line(Vector2(face+17.,466.),Vector2(449.,466.),ink,2.,true)
		draw_colored_polygon(PackedVector2Array([Vector2(443,460),Vector2(452,466),Vector2(443,472)]),ink)

func _circuit():
	if fault==0 and device=="pad":
		_battery_path()
		return
	var blocked:=9
	if not healthy:
		if fault in [2,5]: blocked=1
		elif fault==3: blocked=3
	for i in 5:
		var p:=Vector2(74+94*i,438)
		var q:=p+Vector2(94,0)
		var lit:=i<blocked
		var ink:Color=GOOD if lit else EDGE
		draw_line(p+Vector2(0.,-3.),q+Vector2(0.,-3.),ink,1.5,true)
		draw_line(p+Vector2(0.,3.),q+Vector2(0.,3.),ink,1.5,true)
		if lit:
			var pct:float=.5 if g.reduced else fmod(seconds*.82,1.)
			draw_circle(p.lerp(q,.30+.4*pct),2.8,ui.HONEY,true,-1.,true)
	for i in 6:
		var x:=74+94*i
		var p:=Vector2(x,438)
		var defect:bool=not healthy and IDS[i] in POINT[fault]
		var ink:Color=BAD if defect else (GOOD if i<=blocked else Color("8ba69a"))
		draw_string(ui.heavy,Vector2(x-46,408),LABELS[i],HORIZONTAL_ALIGNMENT_CENTER,92,15,ink)
		var tile=ui.style(Color("613522") if defect else DARK,7)
		tile.border_color=ink
		tile.set_border_width_all(2 if defect else 1)
		draw_style_box(tile,Rect2(x-30,419,60,38))
		draw_string(ui.mono,Vector2(x-27,444),CODE[i],HORIZONTAL_ALIGNMENT_CENTER,54,16,ink)
		draw_circle(p-Vector2(30,0),2.65,ink,true,-1.,true)
		draw_circle(p+Vector2(30,0),2.65,ink,true,-1.,true)
		if defect:
			draw_line(Vector2(x-13,465),Vector2(x+13,465),BAD,2.,true)

func _seat():
	# Side elevation of the metal fingers above their socket. The offset is
	# exaggerated so the difference remains clear in a small window.
	var angle:float=0. if healthy else -.074
	var tone:Color=GOOD if healthy else BAD
	var origin:=Vector2(49.,417.)
	var pivot:=Vector2(18,0)
	var copper:=Color("d8a950")
	var background:=Color("0d2727")
	draw_style_box(ui.style(background,8),Rect2(28,388,560,88))
	var y:=454
	for x in [61,108,155,202,249,296]:
		draw_line(Vector2(x,y),Vector2(x,y+9),copper,4.)
		draw_rect(Rect2(x-10,y-2,20,4),copper)
		draw_line(Vector2(x-9,y+4),Vector2(x+9,y+4),Color("577769"),1.)
	draw_rect(Rect2(39,461,286,7),Color("327761"))
	draw_line(Vector2(39,461),Vector2(325,461),GOOD,1.)
	draw_set_transform(origin+pivot,angle,Vector2.ONE)
	draw_style_box(ui.style(Color("3c7f6b"),4),Rect2(-18,1,265,22))
	draw_rect(Rect2(-18,17,265,5),Color("1c4d43"))
	for i in 6:
		var x:=-6+47*i
		draw_rect(Rect2(x-7,12,14,24),Color("986136"))
		draw_rect(Rect2(x-7,11,14,23),copper)
		draw_line(Vector2(x-5,11),Vector2(x-5,32),Color("ffe8a7"),1.)
		if i<5:
			draw_rect(Rect2(x+13,4,21,6),Color("b8b5a7"))
			draw_rect(Rect2(x+17,4,13,6),Color("413933"))
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	if not healthy:
		var alpha:=1. if g.reduced else .83+.17*sin(seconds*4.1)
		var ink:=Color(tone,alpha)
		draw_line(Vector2(318,434),Vector2(318,453),ink,1.8,true)
		for h in [434.,453.]:draw_line(Vector2(307,h),Vector2(324,h),ink,1.5,true)
		draw_line(Vector2(297,437),Vector2(297,450),ink,1.5,true)
		for i in 3:draw_circle(Vector2(297,437+5*i),1.7,ink)
	var px:=16
	while px>13 and ui.medium.get_string_size(part_name,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>233:px-=1
	text_at(347,410,part_name,px,ui.medium,ui.CREAM,233)
	text_at(347,437,seat_readout,22,ui.mono,tone)
	text_at(347,460,"Seat   /   0–0.5 Ω",14,ui.mono,ui.MINT)
