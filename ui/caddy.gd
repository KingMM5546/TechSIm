extends Control
## Tools and stock. These sheets are rendered from the in-game meshes by
## production/tool_art4.gd, so opening the case never builds another 3D world.
const UI=preload("res://ui/interface.gd")
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Tools:=["driver","pick","tweezers","meter"]
const CELL:=Vector2i(352,168)
const MODELS:=["driver","pick","tweezers","meter","swab","paste","ribbon","tape"]
const Titles:=["Manual driver","Nylon pick","Tweezers","Multimeter"]
const Details:=["Loosen or tighten a screw","Trace the seam or guide a wire","Work on plugs and small parts","Measure a point in Parts"]
var g
var ui:UI
var atlas:Texture2D
var icons:={}
var items:={}
var captions:={}
var held:String
var desk
var selected:Button

func _cap(key:int)->String:
	var physical:int=g.bindings.get(key,key)
	if key==KEY_SPACE and physical==key:return g.key(key)
	return "" if g.Bindings.local_control("caddy",physical) else g.key(key)

func _caption(key:int,title:String)->String:
	var cap:=_cap(key)
	return cap+"    /    "+title if cap else title

func setup(game):
	g=game
	ui=g.ui
	desk=g.desk
	var modal:=ui.fullscreen()
	modal.add_child(self)
	ui.rect(self,0.,0.,1280.,720.)
	mouse_filter=MOUSE_FILTER_IGNORE
	var on:bool=g.d.powered
	var j:Dictionary=g.shop.job(g.d.carried)
	var r:Dictionary=j.repair
	var needed:=Supply.needed(j) if r.casefile.diagnosed else []
	held=g.bench.tool
	var title:String="Practice" if g.practice.active else g.number(j)
	_text(self,("Workbench   /   "+title).to_upper(),65.,33.,812.,27.,14,ui.GREEN,ui.tracked)
	_text(self,"Tools and supplies",62.,65.,845.,58.,41,ui.CREAM,ui.display_font)
	var done:=_button("Return to bench",1016.,66.,198.,46.,g.navigate(g.return_to_bench))
	_text(self,"HAND TOOLS",66.,152.,372.,28.,14,ui.GREEN,ui.tracked)
	_text(self,"MATERIALS",658.,152.,373.,28.,14,ui.GREEN,ui.tracked)
	_text(self,"In stock",1056.,151.,149.,30.,16,ui.SUB,ui.medium,true)
	_setup_rack()
	for i in 4:
		var tool:String=Tools[i]
		var material:String=Catalog.ITEMS[i]
		var y:=193.+89.*i
		var name0:String="Electric driver" if on and i==0 else Titles[i]
		var copy0:String="One click turns a screw" if on and i==0 else Details[i]
		var cap:=_cap(g.TOOL_KEYS[tool])
		_row(tool,cap+"     /     "+name0 if cap else name0,name0,copy0,cap,65.,y,true,false)
		var units:int=g.d.stock[material]
		var stock:="× "+str(units) if units else "Out"
		var name1:String=Catalog.TITLE[material]
		_row(material,name1+"    ×    "+str(units),name1,Catalog.USE[material],stock,657.,y,units>0,material in needed)
	for i in 4:
		var a:Button=items[Tools[i]]
		var b:Button=items[Catalog.ITEMS[i]]
		if not b.disabled:
			a.focus_neighbor_right=a.get_path_to(b)
			b.focus_neighbor_left=b.get_path_to(a)
	var hand:=_button(_caption(KEY_SPACE,"Empty hand"),65.,559.,231.,44.,desk.choose.bind("hand"),held=="hand")
	if g.d.gear.has("driver"):
		_button("Use "+("manual" if on else "electric")+" driver",307.,559.,250.,44.,desk.swap)
	if g.exam.allowed():
		_button(_caption(KEY_I,"Inspect parts in 3D"),657.,559.,225.,44.,g.exam.enter)
	if g.bench.parts and g.shop.Parts.lifted(r):
		var station:bool=g.shop.Parts.station_available(r)
		_button("Contact pen",893.,559.,143. if station else 226.,44.,desk.choose.bind("cleaner"),held=="cleaner")
		if station:_button("L1   /   Rework",1047.,559.,166.,44.,g.bond.ticket)
	var note:="Call Kit at the supply phone if you run low. Your progress stays with this ticket."
	if g.practice.active:note="Practice includes tools and supplies. Your shop inventory stays untouched."
	elif not g.d.gear.has("driver"):note="Kit sells supplies and electric drivers at the supply phone. You equip the driver after collection."
	_text(self,note,65.,635.,1154.,40.,17,ui.SUB,ui.normal)
	selected=items.get(held,hand)
	if selected.disabled:selected=hand
	done.focus_neighbor_bottom=done.get_path_to(selected)
	ui.first=selected
	selected.grab_focus()

func _row(id:String,prompt:String,title:String,detail:String,tag:String,x:float,y:float,available:bool,required:bool):
	var b:=_button(prompt,x,y,556.,80.,desk.choose.bind(id),false,not available)
	items[id]=b
	b.accessibility_name=title+", "+tag if tag else title
	b.accessibility_description=detail+(". Needed on this job." if required else "")
	for style in ["normal","pressed","hover","disabled"]:
		var panel:StyleBoxFlat=b.get_theme_stylebox(style)
		if style=="normal":panel.bg_color=ui.ACTIVE if id==held else Color("143532")
		if style=="hover":panel.bg_color=Color("315a50")
		if not available:panel.bg_color=Color("0d2625")
		if required or id==held:
			panel.set_border_width_all(1)
			panel.border_color=ui.GREEN if available else ui.RUST
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_disabled_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,Color.TRANSPARENT)
	var fg:=ui.CREAM if available else ui.SUB
	var sub:=ui.SUB if available else ui.DIM
	var primary:=_text(b,title,155.,9.,270.,31.,19,fg,ui.medium)
	captions[id]=primary
	_text(b,detail,155.,40.,357.,29.,16,sub,ui.normal)
	_text(b,tag,440.,12.,96.,29.,18,ui.GREEN if available else ui.RUST,ui.mono,true)
	if id==held or required:
		_text(b,"Held" if id==held else "Needed",444.,40.,92.,29.,15,ui.GREEN if available else ui.RUST,ui.medium,true)
	var sprite:=TextureRect.new()
	b.add_child(sprite)
	sprite.mouse_filter=MOUSE_FILTER_IGNORE
	sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.texture=icons[id]
	if not available:sprite.modulate=Color("dae7df9d")
	ui.rect(sprite,9.,8.,135.,64.)

func _button(label:String,x:float,y:float,w:float,h:float,action:Callable,high:=false,off:=false)->Button:
	var b:=Button.new()
	add_child(b)
	b.text=label
	b.disabled=off
	ui.decorate(b,high,17)
	ui.rect(b,x,y,w,h)
	b.pressed.connect(action)
	return b

func _text(parent:Control,copy:String,x:float,y:float,w:float,h:float,px:int,color:Color,font:Font,right:=false)->Label:
	var l:=ui.label(parent,copy,px,color,font,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(l,x,y,w,h)
	return l

func _draw():
	draw_rect(Rect2(0.,0.,1280.,720.),Color("061a19ed"))
	draw_line(Vector2(65.,136.),Vector2(1213.,136.),Color("8cafa641"),1.)
	draw_line(Vector2(65.,622.),Vector2(1213.,622.),Color("8cafa641"),1.)

func _setup_rack():
	atlas=preload("res://ui/tool_art/tools_electric.png") if g.d.powered else preload("res://ui/tool_art/tools_manual.png")
	for i in MODELS.size():
		var tile:=Vector2i(i%4,floori(i/4.))*CELL
		var icon:=AtlasTexture.new()
		icon.atlas=atlas
		icon.region=Rect2(Vector2(tile),Vector2(CELL))
		icons[MODELS[i]]=icon
