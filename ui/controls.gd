extends Control
## One-screen controls. The animation follows the lip of the actual device
## using the same evenly spaced points as the pick's hit test.
const Profile=preload("res://bench/seam_profile.gd")
const Catalog=preload("res://shop/catalog.gd")
const UI=preload("res://ui/interface.gd")
var ui:UI
var g
var repair:=false
var t:=0.
var outline:=PackedVector2Array()
var tighten:=false
var ring:=Vector2(159.,212.)
var current:Button
var shortcuts:=[]
var demo:StyleBoxFlat

func setup(game,at_bench:bool):
	g=game
	ui=g.ui
	repair=at_bench
	var modal:=ui.fullscreen()
	modal.add_child(self)
	ui.rect(self,0.,0.,1280.,720.)
	mouse_filter=MOUSE_FILTER_IGNORE
	g.mode="controls"
	g.back=g.desk.controls_return
	var name0:String=Catalog.MODEL[g.bench.kind()] if repair else "Pine Street"
	_label("CONTROLS    /    "+name0.to_upper(),66.,32.,709.,27.,14,ui.GREEN,ui.tracked)
	_label("At the bench" if repair else ("In the store" if g.garage.site else "In the garage"),63.,60.,748.,57.,40,ui.CREAM,ui.display_font)
	_label("F1    ·    Close controls",831.,64.,384.,36.,17,ui.SUB,ui.medium,true)
	demo=ui.style(Color("112f2ceb"),12)
	if repair:_bench()
	else:_garage()
	for i in shortcuts.size():
		var b:Button=shortcuts[i]
		b.focus_neighbor_right=b.get_path_to(shortcuts[(i+1)%shortcuts.size()])
		b.focus_neighbor_left=b.get_path_to(shortcuts[posmod(i-1,shortcuts.size())])
	ui.first=current
	current.grab_focus()
	set_process(repair and not g.reduced)
	t=3.15 if g.reduced else 0.
	queue_redraw()

func _label(copy:String,x:float,y:float,w:float,h:float,px:int,color:Color,font:Font,right:=false)->Label:
	var l:=ui.label(self,copy,px,color,font,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(l,x,y,w,h)
	return l

func _paragraph(copy:String,x:float,y:float,w:float,h:float,color:Color,px:=17):
	var l:=_label("",x,y,w,h,px,color,ui.normal)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	l.text=copy
	return l

func _action(copy:String,x:float,y:float,w:float,fn:Callable,primary:=false):
	var b:=Button.new()
	b.text=copy
	add_child(b)
	ui.decorate(b,primary,18)
	ui.rect(b,x,y,w,47.)
	b.pressed.connect(fn)
	shortcuts.append(b)
	if primary:current=b

func _pair(row:int,what:String,key:String):
	var x:=671. if repair else 65.
	var w:=540. if repair else 474.
	var y:=145.+row*(42. if repair else 40.)
	_label(what,x,y,w-100.,33.,17,ui.CREAM,ui.normal)
	_label(key,x+w-256.,y,256.,33.,17,ui.GREEN,ui.medium,true)
	var line:=ColorRect.new()
	line.color=Color("aac8c227")
	line.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(line)
	ui.rect(line,x,y+37.,w,1.)

func _bench():
	var mode:String="Electric" if g.d.powered else "Manual"
	var hint:="Hold the left button on a screw. Circle counterclockwise to loosen and clockwise to tighten."
	if g.d.powered:hint="Click a screw once to turn it. You can switch back to the manual driver in Tools and supplies."
	elif g.assist:hint="Click the screw or press Enter for a half turn. The target guide shows where to begin."
	_label(g.key(KEY_1)+"     "+mode+" driver",256.,151.,382.,30.,21,ui.CREAM,ui.medium)
	_paragraph(hint,256.,190.,365.,108.,ui.SUB)
	_label(g.key(KEY_2)+"     Nylon pick",256.,309.,382.,30.,21,ui.CREAM,ui.medium)
	var pick:="With all screws out, hold the rim and slide the pick all the way around. Resume at either gold end."
	if g.assist:pick="With all screws out, click along the rim. You can also press Enter in steps to complete the circuit."
	_paragraph(pick,256.,349.,362.,111.,ui.SUB)
	var profile:=Profile.new(g.bench.kind())
	var bounds:=Rect2(profile.rim[0],Vector2.ZERO)
	for p in profile.rim:bounds=bounds.expand(p)
	var span:=minf(137./bounds.size.x,105./bounds.size.y)
	for p in profile.rim:outline.append(Vector2(159.,374.)+(p-bounds.get_center())*span)
	outline.append(outline[0])
	tighten=g.bench.r.stage=="tighten"
	_label("CAMERA",67.,466.,448.,28.,14,ui.GREEN,ui.tracked)
	_paragraph("Right-drag to pan at any zoom. Scroll to zoom, or drag the empty mat with the left button to orbit.",67.,506.,524.,76.,ui.CREAM,18)
	_pair(0,"Tests",g.key(KEY_G))
	_pair(1,"Ticket and measurements",g.key(KEY_J))
	_pair(2,"Target guide  /  Repeat hint",g.key(KEY_H)+"    /    F3")
	_pair(3,"Tweezers  /  Probes  /  Empty hand",g.key(KEY_3)+"    /    "+g.key(KEY_4)+"    /    "+g.key(KEY_SPACE))
	_pair(4,"Parts  /  Inspect",g.key(KEY_V)+"    /    "+g.key(KEY_I))
	_pair(5,"Magnify  /  Light",g.key(KEY_C)+"    /    "+g.key(KEY_L))
	_pair(6,"Focus device  /  Whole table",g.key(KEY_X)+"    /    "+g.key(KEY_T))
	_pair(7,"Open drawer  /  Arrange",g.key(KEY_D)+"    /    "+g.key(KEY_A))
	_pair(8,"Reopen device",g.key(KEY_U))
	_pair(9,"Reset view  /  Photo at mat",g.key(KEY_R)+"    /    F8")
	_pair(10,"Tools and supplies  /  Back",g.key(KEY_B)+"    /    Esc")
	_action("Leave workbench",65.,621.,203.,g.desk.exit_bench)
	if not g.bench.drag and not g.bench.testing:
		_action("Tools and supplies",277.,621.,209.,g.desk.caddy)
	_action("Resume repair",990.,621.,224.,g.navigate(g.back,"resume"),true)

func _garage():
	_pair(0,"Move"," / ".join([g.key(KEY_W),g.key(KEY_A),g.key(KEY_S),g.key(KEY_D)]))
	_pair(1,"Look around","Mouse")
	_pair(2,"Interact",g.key(KEY_E))
	_pair(3,"Planner   /   Career and travel","Tab    /    F4")
	_pair(4,"Pause","Esc")
	_pair(5,"Repeat hint  /  Photo","F3    /    F8")
	_pair(6,"Mute  /  Fullscreen",g.key(KEY_M)+"    /    F11")
	_label("AROUND THE ROOM",66.,453.,414.,26.,14,ui.GREEN,ui.tracked)
	_paragraph("Face a station and press "+g.key(KEY_E)+". Right-drag a loose object to move it, turn with the wheel and release to drop. Esc cancels.",66.,492.,468.,97.,ui.CREAM,18)
	g.desk.draw_map(Vector2(575.,139.))
	_action("Got it",65.,621.,182.,g.navigate(g.back),true)
	_action("Planner and map",256.,621.,199.,g.desk.board)
	var next:String=g.goal()[1]
	_paragraph(next,577.,635.,636.,71.,ui.SUB)

func _process(dt:float):
	t=fmod(t+minf(dt,.05),24.)
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,1280,720),Color("051919ef"))
	draw_line(Vector2(66,127),Vector2(1214,127),Color("abc9c644"),1.,true)
	if not repair:return
	for y in [136,293]:
		draw_style_box(demo,Rect2(65.,y,570.,145.))
	var direction:=1. if tighten else -1.
	var theta:=(-PI*.5)+direction*(t*PI)
	var a:=ring
	draw_circle(a,31.,Color("52716a"),true,-1.,true)
	draw_circle(a,27.,ui.DEEP,true,-1.,true)
	for n in 2:
		var d:=Vector2.from_angle(theta+n*PI*.5)
		draw_line(a-d*15.,a+d*15.,ui.CREAM,6.,true)
	draw_arc(a,49.,theta-direction*4.58,theta,56,ui.GREEN,3.5,true)
	var norm:=Vector2.from_angle(theta)
	var v:=Vector2(-norm.y,norm.x)*direction
	var e:=a+norm*49.
	draw_colored_polygon(PackedVector2Array([e+v*9.,e-v*5.+norm*6.,e-v*5.-norm*6.]),ui.GREEN)
	if outline.is_empty():return
	draw_colored_polygon(outline.slice(0,outline.size()-1),ui.DEEP)
	draw_polyline(outline,ui.EDGE,4.5,true)
	var ratio:=clampf(fmod(t,4.)/3.6,0.,1.)
	var stop:=roundi((outline.size()-1)*ratio)
	if stop>0:draw_polyline(outline.slice(0,stop+1),ui.GREEN,3.,true)
	var center:=Vector2(159.,374.)
	var p:=outline[stop]
	var out:=(p-center).normalized()
	var side:=Vector2(-out.y,out.x)
	draw_colored_polygon(PackedVector2Array([p,p+out*20.+side*9.,p+out*20.-side*9.]),ui.RUST)
	draw_circle(p,3.5,ui.CREAM,true,-1.,true)

