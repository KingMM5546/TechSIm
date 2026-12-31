extends Control
## Shared palette and type roles for the three views of the design desk.
const Theme4=preload("res://ui/interface.gd")
const Parts=preload("res://lab/parts.gd")
const Commission=preload("res://lab/commission.gd")
const Finish=preload("res://ui/meters/surface.gd")
const ToolInk=preload("res://ui/meters/display.gd")
const TEXT:=Theme4.CREAM
const ON:=Theme4.ON_ACCENT
const DARK:=Theme4.DEEP
const NIGHT:=Color("061817")
const FIELD:=Color("0e2927")
const PANEL:=Color("12302d")
const FRAME:=Theme4.PALE
const ACTIVE:=Theme4.ACTIVE
const SUB:=Theme4.SUB
const LINE:=Theme4.EDGE
const MINT:=Theme4.GREEN
const BRASS:=Color("aecaad")
const HONEY:=Color("edc48c")
const STONE:=Color("a8c4ba")
const HOT:=Theme4.RUST
const FALL:=Color("392b25")
const SHORT:=["Processor","Mainboard","Memory","Enclosure","Power","CPU cooler"]
const TEST_NAMES:=["Heat","Noise","Speed"]
const LABELS:=["CPU heat","Noise","Speed"]
var p
var ui
var areas:Dictionary={}
var styles:Dictionary={}
var sizing:Dictionary={}
var ink:=ToolInk.new()
var photo:=Sprite2D.new()
var wash:=GradientTexture2D.new()

func attach(host):
	p=host
	ui=p.g.ui
	ink.h=self
	ink.mode="load"
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_IGNORE
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color("447966"),Color("245046"),Color("0d2c2b")])
	gradient.offsets=PackedFloat32Array([0.,.58,1.])
	wash.gradient=gradient
	wash.width=560
	wash.height=560
	wash.fill=GradientTexture2D.FILL_RADIAL
	wash.fill_from=Vector2(.49,.33)
	wash.fill_to=Vector2(.98,.87)
	var src:String="res://garage/portraits/"+p.brief.owner.to_lower()+".png"
	if ResourceLoader.exists(src):
		photo.texture=load(src)
		photo.position=Vector2(31.,95.)
		photo.centered=false
		photo.scale=Vector2(54.,54.)/photo.texture.get_size()
		photo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		photo.material=ui.portrait_mask
	add_child(photo)

func money(cents:int)->String:return "$%.2f"%(cents*.01)

func units(id:String,num:float)->String:
	match id:
		"heat":return "%d°C"%roundi(num)
		"noise":return "%.1f dB"%num
		"speed":return "%d pt"%roundi(num)
	return ""

func target(id:String)->String:
	return ("≥ " if id=="speed" else "≤ ")+units(id,p.value(p.brief,id))

func read(id:String,old:=false)->String:
	if old:return units(id,p.value(p.old_readout,id)) if p.record.baseline else "—"
	return units(id,p.value(p.readout,id)) if p.known(id) else "—"

func box(r:Rect2,tint:Color,corner:=8,shade:=0):
	var key:=str(tint,"/",corner,"/",shade)
	if not styles.has(key):
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(corner)
		style.bg_color=tint
		style.shadow_size=shade
		style.shadow_offset=Vector2(0.,shade*.47)
		style.shadow_color=Color("020d0d88")
		styles[key]=style
	draw_style_box(styles[key],r)

func border(r:Rect2,tint:Color,corner:=8,width:=1):
	var key:=str("edge",tint,corner,"/",width)
	if not styles.has(key):
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(corner)
		style.set_border_width_all(width)
		style.border_color=tint
		style.bg_color=Color.TRANSPARENT
		styles[key]=style
	draw_style_box(styles[key],r)

func outline(r:Rect2,tint:Color,corner:=8,width:=1):border(r,tint,corner,width)

func panel(r:Rect2):
	box(r,FIELD,12)
	border(r,Color("9cd9ba35"),12)

func dot(c:Vector2,r:float,tint:Color):draw_circle(c,r,tint,true,-1.,true)
func ring(c:Vector2,r:float,tint:Color,w:=1.6):draw_circle(c,r,tint,false,w,true)
func line(a:Vector2,b:Vector2,tint:Color,w:=1.6):draw_line(a,b,tint,w,true)
func shape(pts:PackedVector2Array,tint:Color):draw_colored_polygon(pts,tint)
func path(pts:PackedVector2Array,tint:Color,w:=2.):draw_polyline(pts,tint,w,true)

func tick(c:Vector2,w:float,tint:Color):
	path(PackedVector2Array([c+Vector2(-.51,-.06)*w,c+Vector2(-.14,.38)*w,c+Vector2(.53,-.47)*w]),tint,2.)

func word(text:String,x:float,y:float,w:float,px:=17,tint:=TEXT,font:Font=null,side:=0):
	if not font:font=ui.medium
	var key:=str(font.get_instance_id(),"/",text,"/",px,"/",w)
	if not sizing.has(key):
		while px>12 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
		if sizing.size()>2048:sizing.clear()
		sizing[key]=px
	px=sizing[key]
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER if side==1 else HORIZONTAL_ALIGNMENT_RIGHT if side==2 else HORIZONTAL_ALIGNMENT_LEFT,w,px,tint)

func mono(text:String,x:float,y:float,w:float,px:=15,tint:=TEXT,side:=0):
	word(text,x,y,w,px,tint,ui.mono,side)

func para(text:String,x:float,y:float,w:float,px:int,tint:Color,max_lines:=2,side:=0):
	var rows:=PackedStringArray()
	while px>=12:
		rows.clear()
		var row:=""
		for piece in text.split(" ",false):
			var option:=row+" "+piece if row else piece
			if row and ui.normal.get_string_size(option,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
				rows.append(row)
				row=piece
			else:row=option
		if row:rows.append(row)
		if rows.size()<=max_lines or px==12:break
		px-=1
	for i in mini(max_lines,rows.size()):word(rows[i],x,y+i*(px+3.),w,px,tint,ui.normal,side)

func hot(id:String)->bool:
	return id in areas and (p.focus==id if p.focus else p.hover==id or p.held==id)

func button(id:String,text:String,bg:=FRAME,fg:=TEXT,font_size:=17):
	if not areas.has(id):return
	var r:Rect2=areas[id]
	var primary:=bg in [MINT,TEXT,HONEY]
	var danger:=bg==HOT
	var tone:=MINT if primary else HOT if danger else bg
	if hot(id):tone=Color("d4f7e2") if primary else Color("ffccb5") if danger else ACTIVE
	if p.held==id:
		r.position.y+=1.
		tone=tone.darkened(.08)
	box(r,tone,8)
	if hot(id) and not primary and not danger:border(r,Color("9cd9ba88"),8)
	word(text,r.position.x+6.,r.get_center().y+font_size*.34,r.size.x-12.,font_size,ON if primary or danger else MINT if hot(id) else fg,ui.medium,1)

func indicator(at:Vector2,good:bool,_dark:=false):
	var tone:=MINT if good else HOT
	dot(at,8.5,tone)
	if good:tick(at,8.,ON)
	else:mono("!",at.x-8.,at.y+5.,16.,15,ON,1)

func icon(i:int,at:Vector2,sz:float,tint:Color):
	draw_set_transform(at,0.,Vector2.ONE*sz)
	match i:
		0:
			border(Rect2(-8,-8,16,16),tint,2,2)
			box(Rect2(-4,-4,8,8),tint,1)
			for j in [-4.,0.,4.]:
				for d in [-1.,1.]:
					line(Vector2(j,d*7),Vector2(j,d*11),tint)
					line(Vector2(d*7,j),Vector2(d*11,j),tint)
		1:
			border(Rect2(-9,-10,18,20),tint,2,2)
			box(Rect2(-5,-6,6,7),tint,1)
			line(Vector2(4,-6),Vector2(4,1),tint,2.)
			line(Vector2(-5,5),Vector2(5,5),tint,2.)
		2:
			border(Rect2(-11,-7,22,13),tint,2,2)
			for x in [-6.,0.,6.]:
				box(Rect2(x-2,-3,4,6),tint,1)
				line(Vector2(x,5.),Vector2(x,8.),tint,2.)
		3:
			border(Rect2(-8,-11,16,22),tint,3,2)
			for j in 3:line(Vector2(-4.,-7.+3.*j),Vector2(4.,-7.+3.*j),tint,1.5)
			dot(Vector2(3,6),1.6,tint)
		4:
			path(PackedVector2Array([Vector2(-6,-4),Vector2(-6,2),Vector2(0,6),Vector2(6,2),Vector2(6,-4),Vector2(-6,-4)]),tint,2.)
			for x in [-3.,3.]:line(Vector2(x,-4),Vector2(x,-10),tint,2.)
			line(Vector2(0,5),Vector2(0,11),tint,2.)
		5:
			ring(Vector2.ZERO,10.,tint,2.)
			dot(Vector2.ZERO,2.,tint)
			for j in 4:
				var d:=Vector2.from_angle(PI*.5*j)
				shape(PackedVector2Array([d*2.,d*7.+d.orthogonal()*.8,d*4.+d.orthogonal()*5.]),tint)
		6:
			dot(Vector2(0.,6.),5.,tint)
			border(Rect2(-3,-11,6,18),tint,3,2)
			line(Vector2.ZERO,Vector2(0.,5.),tint)
			for j in 3:line(Vector2(5.,-8.+j*4.),Vector2(8.,-8.+j*4.),tint)
		7:
			border(Rect2(-4,-11,8,14),tint,4,2)
			draw_arc(Vector2(0.,-1.),7.,0.,PI,18,tint,2.,true)
			line(Vector2(0,6),Vector2(0,10),tint,2.)
			line(Vector2(-4,10),Vector2(4,10),tint,2.)
		8:
			draw_arc(Vector2(0,3),10.,-PI,0.,27,tint,2.,true)
			line(Vector2(-10,3),Vector2(10,3),tint,2.)
			line(Vector2(0,3),Vector2(6,-4),tint,2.)
			line(Vector2(-6,7),Vector2(6,7),tint,2.)
	draw_set_transform(Vector2.ZERO)

