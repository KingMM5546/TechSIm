extends Control
## The same reference illustrations and fault IDs as the lesson viewer.
## Browsing a sample never marks that fault as solved on the current ticket.
const Art=preload("res://ui/artwork.gd")
const Catalog=preload("res://shop/catalog.gd")
const Book=preload("res://bench/casebook.gd")
const Route=preload("res://shop/route.gd")
const Study=preload("res://ui/study.gd")
const PAGES:=9
var g
var ui
var current:int
var chart:TextureRect
var status:Label
var heading:Label
var info:Label
var entry_buttons:Array[Button]=[]
var bookmark:=0
var items:=[]
var painted:=-1

func setup(game,page:int,line:int):
	g=game
	ui=g.ui
	current=clampi(page,0,PAGES-1)
	g.mode="board"
	g.press=""
	g.garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var back:Button=g.front.header("Field notes    /    %d of 46 studied"%g.notes._count(),"Fault library",g.desk.board)
	back.text="Back to planner"
	ui.rect(back,1031.,70.,175.,43.)
	ui.modal.add_child(self)
	ui.rect(self,0.,0.,1280.,720.)
	mouse_filter=MOUSE_FILTER_IGNORE
	var family:=0 if current<4 else (1 if current==4 else 2)
	var origin:=[0,4,5]
	var groups:=["Device faults","Circuits","Module seats"]
	for i in 3:
		_button(groups[i],75.+168.*i,172.,159.,41.,g.notes.index.bind(origin[i],0),family==i)
	if family==1:
		for v in range(1,7):items.append(["pad",v])
	else:
		var offset:int=(current-origin[family])*5
		for k in Route.FIRST_PASS.slice(offset,offset+5):
			items.append([k,0 if family==0 else 7])
	chart=TextureRect.new()
	chart.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	chart.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chart.mouse_filter=MOUSE_FILTER_IGNORE
	chart.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mount:=_button("",610.,172.,595.,341.,_open_preview)
	mount.accessibility_name="View the illustrated lesson"
	mount.add_child(chart)
	ui.rect(chart,5.,5.,585.,331.)
	status=_text("",612.,528.,595.,25.,14,ui.GREEN,ui.tracked)
	heading=_text("",611.,555.,595.,46.,29,ui.CREAM,ui.display_font)
	info=_text("",611.,602.,595.,32.,17,ui.SUB,ui.medium)
	_button("Instrument guide",610.,647.,224.,43.,_basics,true)
	if FileAccess.file_exists(g.notes.manual_path()):
		var manual:=_button("Open field manual",844.,647.,218.,43.,g.notes.open_manual)
		manual.tooltip_text="Opens the illustrated offline guide in your browser."
	for n in items.size():
		var k:String=items[n][0]
		var v:int=items[n][1]
		var id:=Book.lesson_key(k,v)
		var learned:bool=g.d.skill.seen.has(id) or g.d.skill.completed.has(id)
		var model:String=Catalog.MODEL[k] if v in [0,7] else "Circuit   %02d"%v
		var title:=Book.title(k,v)
		var dy:=55. if family==1 else 66.
		var y:=233.+n*dy
		var b:=_button(model,75.,y,495.,dy-7.,_open.bind(n))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		for st in ["normal","hover","pressed"]:
			b.get_theme_stylebox(st).content_margin_left=16.
		b.accessibility_name=model+", "+title+(", studied" if learned else "")
		_text(title,282.,y,247.,dy-7.,17,ui.SUB,ui.medium)
		_text("✓" if learned else "›",536.,y-1.,25.,dy-7.,23,ui.GREEN,ui.medium)
		b.mouse_entered.connect(_preview.bind(n))
		b.focus_entered.connect(_preview.bind(n))
		entry_buttons.append(b)
	var before:=_button("Previous",75.,582.,146.,42.,g.notes.index.bind(current-1,0),false,current==0)
	var after:=_button("Next",424.,582.,146.,42.,g.notes.index.bind(current+1,0),false,current==PAGES-1)
	var page_num:=_text("Page %d of %d"%[current+1,PAGES],223.,582.,199.,42.,17,ui.SUB,ui.medium)
	page_num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_text("Open an entry to compare readings and inspect the part.",75.,648.,508.,39.,16,ui.SUB,ui.normal)
	for i in entry_buttons.size():
		var row:=entry_buttons[i]
		row.focus_neighbor_right=row.get_path_to(mount)
		if i+1<entry_buttons.size():row.focus_neighbor_bottom=row.get_path_to(entry_buttons[i+1])
		else:row.focus_neighbor_bottom=row.get_path_to(before if after.disabled else after)
		if i>0:row.focus_neighbor_top=row.get_path_to(entry_buttons[i-1])
	var initial:Button=entry_buttons[clampi(line,0,items.size()-1)]
	ui.first=initial
	initial.grab_focus()

func _basics():
	g.notes.basics(0,g.notes.index.bind(current,bookmark))

func _button(copy:String,x:float,y:float,w:float,h:float,fn:Callable,primary:=false,disabled:=false)->Button:
	var b:=Button.new()
	add_child(b)
	b.text=copy
	b.disabled=disabled
	ui.decorate(b,primary,17)
	ui.rect(b,x,y,w,h)
	b.pressed.connect(fn)
	return b

func _text(copy:String,x:float,y:float,w:float,h:float,px:int,tint:Color,font:Font)->Label:
	var label:Label=ui.label(self,copy,px,tint,font,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(label,x,y,w,h)
	return label

func _open_preview():
	_open(bookmark)

func _open(n:int):
	var row:Array=items[n]
	g.notes._detail(row[0],row[1],false,g.notes.index.bind(current,n))

func _preview(n:int):
	if n==painted:return
	painted=n
	bookmark=n
	var k:String=items[n][0]
	var v:int=items[n][1]
	var id:String="pack" if k=="pad" else "models/"+k
	if v==7:id="seats/"+k
	elif v>0:id=Study.IMAGE.get(Study.POINT[v][0],id)
	chart.texture=Art.artwork(id)
	var model:String=Catalog.MODEL[k] if v in [0,7] else "Shared circuit"
	status.text=model.to_upper()
	heading.text=Book.title(k,v)
	info.text=Book.LOCAL[k][2] if v==0 else ("Compare individual seats with the inspection fixture." if v==7 else ("Follow both symptoms across the board." if v>4 else "Follow the reading along the circuit."))
	for i in entry_buttons.size():
		var row:=entry_buttons[i]
		row.get_theme_stylebox("normal").bg_color=ui.ACTIVE if n==i else ui.PALE
	chart.get_parent().focus_neighbor_left=chart.get_parent().get_path_to(entry_buttons[n])

