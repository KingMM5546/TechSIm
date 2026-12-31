extends RefCounted
## Common typography and focus rules for the business, travel and story pages.
const Firm=preload("res://campaign/firm.gd")
const Album=preload("res://campaign/album.gd")
const Orders=preload("res://campaign/orders.gd")
const Instruments=preload("res://specialists/catalog.gd")
const Crew=preload("res://campaign/line.gd")
const Streets=preload("res://campaign/streets.gd")
const Route=preload("res://shop/route.gd")
const Growth=preload("res://shop/workshop.gd")
const Catalog=preload("res://shop/catalog.gd")
const UI=preload("res://ui/interface.gd")
const GAP=Color("294945")
const GREEN=Color("b8edcd")
const FADE=Color("a9c6ba")
const BG=Color("081c1b")
const INK=Color("fffaed")
const GOLD=Color("f4d995")
const SHELL=Color("12312ff7")
const CHAPTER_ROOT="res://assets/chapters/"
const TABS=["Overview","Locations","Contracts","Automation","Memories"]
const SITE_IMAGES=["dusk","corner","works"]
var g
var ui:UI
var panel:Control
var d:Dictionary
var c:Dictionary
var pane:=0
var from_pause:=false
var focus:Button
var buttons:=[]
var money:Label
var last_left:=0.

func attach(game):
	g=game
	ui=g.ui

func dollars(amount:int)->String:
	return Route.cash(amount,true)

func box(x:float,y:float,w:float,h:float,tint:Color,radius:=10)->Panel:
	return ui.plate(panel,x,y,w,h,tint,radius)

func rule(x:float,y:float,w:float):
	box(x,y,w,1.,GAP,0)

func words(copy:String,x:float,y:float,w:float,h:float,px:=18,color:=INK,font:Font=null,align:=HORIZONTAL_ALIGNMENT_LEFT,wrap:=false)->Label:
	var line:=ui.label(panel,"",px,color,font if font else ui.medium,align)
	if wrap:
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		line.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		line.add_theme_constant_override("line_spacing",3)
	ui.rect(line,x,y,w,h)
	line.text=copy
	line.set_meta("bounds",Rect2(x,y,w,h))
	return line

func text(copy:String,x:float,y:float,w:float,h:float,px:=18,tint:=FADE)->Label:
	return words(copy,x,y,w,h,px,tint,ui.normal,HORIZONTAL_ALIGNMENT_LEFT,true)

func head(copy:String,x:float,y:float,w:float,px:=37)->Label:
	while px>22 and ui.display_font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	return words(copy,x,y,w,px+21,px,INK,ui.display_font)

func kicker(copy:String,x:float,y:float,w:float,color:=GREEN)->Label:
	return words(copy.to_upper(),x,y,w,24,14,color,ui.tracked)

func right(copy:String,x:float,y:float,w:float,h:float,px:=17,color:=INK)->Label:
	return words(copy,x,y,w,h,px,color,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)

func stats(title:String,value:String,x:float,y:float,w:float,strong:=false,shortfall:=false):
	var val:=right(value,x,y,w,30,18,GOLD if shortfall else (GREEN if strong else INK))
	var vw:=ui.medium.get_string_size(val.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	words(title,x,y,w-vw-14,30,17,INK if strong else FADE)

func bar(x:float,y:float,w:float,progress:float,high:=5.,fill:=GREEN)->Panel:
	box(x,y,w,high,Color("ffffff21"),3)
	var measure:=box(x,y,w*clampf(progress,0.,1.),high,fill,3)
	measure.visible=progress>0.
	return measure

func button(copy:String,fn:Callable,x:float,y:float,w:float,h:=45.,primary:=false,enabled:=true,px:=17,quiet:=false)->Button:
	var b:=Button.new()
	panel.add_child(b)
	b.text=copy
	b.disabled=not enabled
	b.focus_mode=Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	ui.decorate(b,primary,px)
	if quiet:
		for design in ["normal","hover","pressed","disabled"]:
			b.add_theme_stylebox_override(design,ui.style(Color.TRANSPARENT if design in ["normal","disabled"] else Color("163833cc"),8))
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.rect(b,x,y,w,h)
	b.set_meta("bounds",Rect2(x,y,w,h))
	if fn.is_valid():b.pressed.connect(_call.bind(b,fn))
	buttons.append(b)
	if enabled and primary and not is_instance_valid(focus):focus=b
	return b

func _call(b:Button,fn:Callable):
	if b.is_inside_tree() and not b.disabled and g.mode in ["career","memory"]:
		g.cues.play("notes")
		fn.call()

func finish_controls(default_button:Button=null):
	if default_button and not default_button.disabled:focus=default_button
	if not is_instance_valid(focus) or focus.disabled:
		for b in buttons:
			if not b.disabled:focus=b;break
	if focus:
		ui.first=focus
		focus.grab_focus()

func color_wash(x:float,y:float,w:float,h:float,stops:Array,colors:Array,vertical:=false):
	var fade:=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array(stops)
	fade.gradient.colors=PackedColorArray(colors)
	fade.width=2 if vertical else 512
	fade.height=512 if vertical else 2
	fade.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	var shade:=TextureRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.texture=fade
	panel.add_child(shade)
	ui.rect(shade,x,y,w,h)

func picture(id:String,x:float,y:float,w:float,h:float,hero:=false,rounding:=10)->TextureRect:
	var path:=CHAPTER_ROOT+(id+".png" if hero else "cards/"+id+".webp")
	var base:Control=panel
	if rounding>0:
		base=box(x,y,w,h,BG,rounding)
		base.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var pic:=TextureRect.new()
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if id.begins_with("instruments/"):pic.texture=load(CHAPTER_ROOT+id+".png")
	else:pic.texture=load(path) if id in Firm.PICTURES else ui.Art.artwork(id)
	base.add_child(pic)
	ui.rect(pic,0 if rounding>0 else x,0 if rounding>0 else y,w,h)
	return pic

func side_art(id:String,banner:=false):
	picture(id,0,0,1280,720,true,0)
	color_wash(0,0,1280,720,[0.,.3,.54,.81],[Color("031714fd"),Color("061d1ae9"),Color("04161591"),Color("071c1b0c")])
	if banner:color_wash(0,0,1280,145,[0.,.6,1.],[Color("071c1bf8"),Color("071c1bdd"),Color("071c1b00")],true)

func begin(previous:Callable,screen:=0,hero:="",story:=false):
	d=g.d
	c=d.career
	pane=screen
	g.back=previous
	g.mode="memory" if story else "career"
	g.press=""
	g.garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel=ui.fullscreen()
	panel.name="Business"
	focus=null
	buttons.clear()
	if hero:side_art(hero,not story)
	else:
		box(0,0,1280,720,BG,0)
		color_wash(0,0,1280,536,[0.,1.],[Color("14332d80"),Color("071c1b00")],true)

func nav(select:Callable,previous:Callable,label:="Back"):
	head("Career",57,20,192,32)
	var x:=223.
	for i in TABS.size():
		var w:float=[118.,122.,125.,146.,131.][i]
		var tab:=button(TABS[i],select.bind(i),x,29,w,42,false,true,17,true)
		tab.add_theme_color_override("font_color",GREEN if i==pane else INK)
		if i==pane:box(x+14,76,w-28,3,GREEN,1)
		x+=w+1.
	money=right(dollars(d.cents),879,29,201,42,19,GREEN)
	button(label,previous,1104,28,116,43,false,true)
	rule(58,91,1162)

func title(tag:String,heading:String):
	kicker(tag,60,117,823)
	head(heading,58,139,886,38)

func reject(reason:String)->bool:
	if reason:
		g.cues.play("error")
		ui.toast(reason,false)
	return not reason.is_empty()

func reset():
	buttons.clear()
	focus=null
	panel=null
	money=null
	d={}
	c={}
