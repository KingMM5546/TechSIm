extends Control
## Ten emblems per discipline. Use the tab row or the arrow keys to browse.
var g
const Interface=preload("res://ui/interface.gd")
var ui:Interface
var all:=[]
var categories:=[]
var index:=0
var tab_buttons:=[]
var grid:=[]
var subset:=[]
var selection:=-1
var detail:=Control.new()
var back_button:Button
var icons:={}
var _return:Callable
var recent:={}

func open(host,game,destination:Callable):
	g=game
	ui=g.ui
	_return=destination
	all=g.shop.achievements.rows()
	categories=g.shop.achievements.categories()
	back_button=host.header("Local collection","Achievements",destination)
	g.mode="achievements"
	ui.modal.add_child(self)
	ui.rect(self,0.,0.,1280.,720.)
	mouse_filter=MOUSE_FILTER_IGNORE
	var n:int=g.shop.achievements.count()
	var score:=ui.label(self,"%d  /  %d earned"%[n,all.size()],18,ui.MINT,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.rect(score,771.,73.,302.,38.)
	ui.plate(self,857,119,216,4,ui.EDGE,2)
	if n:ui.plate(self,857,119,float(n)/all.size()*216.,4,ui.GREEN,2)
	for i in categories.size():
		var cat:String=categories[i]
		var total:=all.filter(func(t):return t.category==cat and t.earned).size()
		var t:=Button.new()
		t.text=cat+"    "+str(total)+"/10"
		t.name="Chapter"+str(i+1)
		add_child(t)
		ui.rect(t,75.+228.*i,173.,218.,47.)
		t.pressed.connect(browse.bind(i))
		tab_buttons.append(t)
	for i in 10:
		var b:=Button.new()
		add_child(b)
		ui.rect(b,75.+(i%5)*146.,250.+floorf(float(i)/5.)*173.,135.,161.)
		b.name="Emblem"+str(i+1)
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		for which in ["normal","hover","pressed","disabled","focus"]:
			b.add_theme_stylebox_override(which,StyleBoxEmpty.new())
		b.draw.connect(_tile.bind(i))
		b.gui_input.connect(_hover.bind(i))
		b.focus_entered.connect(_select.bind(i))
		b.pressed.connect(_select.bind(i))
		grid.append(b)
	add_child(detail)
	ui.rect(detail,839.,251.,366.,332.)
	detail.mouse_filter=MOUSE_FILTER_IGNORE
	detail.draw.connect(_inspect)
	var msg:String=g.shop.achievements.error
	var issue:=not msg.is_empty()
	if not issue:
		msg="Your best progress in a single run is saved on this computer. Practice does not count."
		if g.shop.achievements.recovered:msg="Achievement history recovered from the last verified backup."
	var note:=ui.label(self,msg,16,ui.RUST if issue else ui.SUB,ui.normal,HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for item in all:
		if not item.earned:continue
		if recent.is_empty() or item.earned_at>recent.earned_at or (item.earned_at==recent.earned_at and item.id==g.receipts.last_earned):
			recent=item
	ui.rect(note,75.,612.,891. if recent else 1120.,58.)
	if recent:
		var latest:=Button.new()
		latest.text="Latest earned"
		latest.accessibility_description=recent.name
		latest.tooltip_text=recent.name
		ui.decorate(latest,false,17)
		add_child(latest)
		ui.rect(latest,995.,620.,210.,43.)
		latest.pressed.connect(_recent)
		_recent(true)
	else:browse(0,true)

func _recent(quiet:=false):
	if not recent:return
	browse(categories.find(recent.category),quiet)
	for i in subset.size():
		if subset[i].id==recent.id:
			grid[i].grab_focus()
			_select(i)
			return

func browse(n:int,quiet:=false):
	if not quiet:g.cues.play("notes")
	index=n
	selection=-1
	subset=all.filter(func(t):return t.category==categories[n])
	for i in tab_buttons.size():
		var t:Button=tab_buttons[i]
		ui.decorate(t,index==i,16)
		t.focus_neighbor_bottom=t.get_path_to(grid[i])
		t.focus_neighbor_top=t.get_path_to(back_button)
	for i in grid.size():
		var b:Button=grid[i]
		var row:Dictionary=subset[i]
		b.accessibility_name=row.name
		b.accessibility_description=row.description
		if not icons.has(row.id):
			icons[row.id]=load("res://ui/achievements/"+row.id+".svg")
		b.focus_neighbor_top=b.get_path_to(tab_buttons[i] if i<5 else grid[i-5])
		b.focus_neighbor_bottom=b.get_path_to(grid[i+5] if i<5 else tab_buttons[i-5])
		b.queue_redraw()
	var first:=0
	for i in subset.size():
		if subset[i].earned_at>subset[first].earned_at:first=i
	grid[first].grab_focus()
	_select(first)

func _hover(event:InputEvent,n:int):
	# Re-entering the window or rebuilding focus can put a tile below a
	# stationary pointer. Keep the keyboard or Latest earned selection.
	if event is InputEventMouseMotion and event.relative.length_squared()>.01:
		if n<grid.size() and is_visible_in_tree() and not grid[n].has_focus():grid[n].grab_focus()

func _select(n:int):
	if n==selection:return
	var old:=selection
	selection=n
	if old>=0:grid[old].queue_redraw()
	grid[selection].queue_redraw()
	detail.queue_redraw()

func _fraction(row:Dictionary)->float:
	return clampf(float(row.progress)/maxf(1.,row.goal),0.,1.)

func _tile(n:int):
	if n>=subset.size():return
	var b:Button=grid[n]
	var row:Dictionary=subset[n]
	var lit:bool=n==selection
	var earned:bool=row.earned
	var bg=ui.style(ui.ACTIVE if lit else Color("102a29e6"),11)
	bg.border_color=ui.GREEN if lit else Color("c3e7d31e")
	bg.set_border_width_all(2 if lit else 1)
	b.draw_style_box(bg,Rect2(Vector2.ZERO,b.size))
	var fg:Color=ui.GREEN if earned else (ui.CREAM if lit else Color("a5bcb6"))
	b.draw_texture_rect(icons[row.id],Rect2(42.,20.,51.,51.),false,fg)
	if earned:
		b.draw_circle(Vector2(112.,20.),10.,ui.GREEN,true,-1,true)
		b.draw_polyline(PackedVector2Array([Vector2(107.,20.),Vector2(111.,24.),Vector2(117.,16.)]),ui.ON_ACCENT,2.2,true)
	else:
		b.draw_arc(Vector2(112.,19.),4.,PI,TAU,16,ui.DIM,1.8,true)
		b.draw_rect(Rect2(106.,19.,12.,9.),ui.DIM)
	var text_color:Color=ui.CREAM if lit or earned else ui.SUB
	var f:int=16
	while f>13 and ui.medium.get_multiline_string_size(row.name,HORIZONTAL_ALIGNMENT_CENTER,119.,f).y>60:f-=1
	b.draw_multiline_string(ui.medium,Vector2(8.,97.),row.name,HORIZONTAL_ALIGNMENT_CENTER,119.,f,-1,text_color)
	if row.goal>1:
		b.draw_rect(Rect2(17.,145.,101.,3.),ui.EDGE)
		if row.progress:b.draw_rect(Rect2(17.,145.,101.*_fraction(row),3.),ui.GREEN)

func _inspect():
	if selection<0 or selection>=subset.size():return
	var row:Dictionary=subset[selection]
	var w:=detail.size.x
	var fg:Color=ui.GREEN if row.earned else ui.SUB
	detail.draw_line(Vector2(0.,2.),Vector2(0.,330.),Color("a4bfb854"),1.)
	detail.draw_texture_rect(icons[row.id],Rect2(30.,0.,72.,72.),false,fg)
	detail.draw_string(ui.tracked,Vector2(120.,41.),"EARNED" if row.earned else "LOCKED",HORIZONTAL_ALIGNMENT_LEFT,w-120.,14,fg)
	detail.draw_multiline_string(ui.medium,Vector2(32.,116.),row.name,HORIZONTAL_ALIGNMENT_LEFT,w-36.,25,2,ui.CREAM)
	detail.draw_multiline_string(ui.normal,Vector2(32.,186.),row.description,HORIZONTAL_ALIGNMENT_LEFT,w-36.,18,4,ui.SUB)
	var left:String="Earned "+row.date if row.earned else ("%s / %s"%[row.progress,row.goal] if row.goal>1 else "Not yet earned")
	detail.draw_string(ui.medium,Vector2(32.,302.),left,HORIZONTAL_ALIGNMENT_LEFT,w-34.,17,fg)
	detail.draw_rect(Rect2(32.,319.,w-34.,4.),ui.EDGE)
	if row.progress:detail.draw_rect(Rect2(32.,319.,(w-34.)*_fraction(row),4.),ui.GREEN)
