extends RefCounted
## Written correspondence. Select a neighbor or browse earlier returns.
const Post=preload("res://shop/letters.gd")
var g
var ui
var view
var who:="Rosa"
var index:=0
var pencil:=SystemFont.new()
var ready:={}
var header:Label
var stamp:Label
var card_title:Label
var body:Label
var from:Label
var description:Label
var photo:TextureRect
var sender:TextureRect
var earlier:Button
var later:Button
var pin:Button
var paper:Panel
var returning:Callable
var settle:Tween
var exit:Button

func attach(game):
	pencil.font_names=["Segoe Print","Bradley Hand","Georgia"]
	pencil.font_weight=550
	g=game
	ui=g.ui

func _text(parent:Node,x:float,y:float,w:float,h:float,copy:String,px:int,ink:Color,font:Font)->Label:
	var l:Label=ui.label(parent,copy,px,ink,font,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(l,x,y,w,h)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func _image(parent:Node,x:float,y:float,w:float,h:float)->TextureRect:
	var img:=TextureRect.new()
	parent.add_child(img)
	ui.rect(img,x,y,w,h)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return img

func enter(prefer_pin:=false):
	g.cues.play("notes")
	returning=g.walk if g.mode=="walk" else g.desk.board
	var d:Dictionary=g.d
	var saved:Dictionary=d.skill.get("postcard",{})
	if saved and prefer_pin and Post.valid(d,saved):
		who=saved.who
		index=saved.index
	else:
		who=d.last.name if d.last else ("Rosa" if d.paid_through>0 or d.home.tier==0 else "Kit")
		if Post.count(d,who)==0:who="Rosa"
		index=Post.count(d,who)-1
	g.page("Pine Street    /    %d of 53 cards"%Post.total(d),"Letters from home",-1,520)
	g.mode="letters"
	g.back=returning
	var shade=ui.plate(ui.modal,0,0,1280,720,Color("071c1bae"),0)
	ui.modal.move_child(shade,1)
	ui.body.add_theme_constant_override("separation",5)
	ui.line("Neighbors write after pickups. Kit writes after renovations and Rosa after rent day.",16)
	ui.rule()
	ready={}
	for i in 9:
		var row=ui.row()
		for j in 2:
			var n:=i*2+j
			if n>=Post.LETTERS.size():
				var filler:=Control.new()
				filler.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				row.add_child(filler)
				continue
			var id:String=Post.LETTERS.keys()[n]
			var available:=Post.count(d,id)
			var b:Button=ui.small_button(row,id,choose.bind(id),false,available>0)
			b.custom_minimum_size.y=41
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.icon=load("res://garage/portraits/"+id.to_lower()+".png")
			b.add_theme_constant_override("icon_max_width",31)
			b.add_theme_constant_override("h_separation",12)
			b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.draw.connect(_amount.bind(b,id,available))
			b.accessibility_name=id+", "+str(available)+" of "+str(Post.LETTERS[id].size())+" cards"
			if available:ready[id]=b
			else:
				b.focus_mode=Control.FOCUS_NONE
				b.add_theme_stylebox_override("disabled",ui.style(Color("112d2a94"),7,5))
				b.add_theme_color_override("icon_disabled_color",Color("acc0b573"))
				b.add_theme_color_override("font_disabled_color",ui.DIM)
	_art()
	earlier=_nav("Earlier card",25,185,turn.bind(-1))
	later=_nav("Later card",219,185,turn.bind(1))
	pin=_nav("Pin card",413,199,pin_current,true)
	exit=ui.slim(g.back_label() if returning==g.walk else "Back to planner",g.navigate(returning))
	display()
	ui.first=ready[who]
	ui.first.grab_focus()

func _nav(copy:String,x:float,w:float,cb:Callable,primary:=false)->Button:
	var b:Button=ui.slim(copy,cb,primary)
	b.reparent(view,false)
	ui.rect(b,x,575,w,42)
	return b

func _amount(b:Button,id:String,amount:int):
	var at:=Vector2(b.size.x-64.,b.size.y*.5+5.)
	var tone:Color=ui.MINT if amount else ui.DIM
	var text:="%d / %d"%[amount,Post.LETTERS[id].size()]
	b.draw_string(ui.mono,at,text,HORIZONTAL_ALIGNMENT_RIGHT,52.,15,tone)
	if amount>0 and id==who:
		b.draw_style_box(ui.style(ui.GREEN,2),Rect2(0.,8.,4.,b.size.y-16.))

func _art():
	view=ui.plate(ui.modal,599,30,638,660,ui.SURFACE,16)
	header=_text(view,26,8,332,32,"",14,ui.GREEN,ui.tracked)
	stamp=_text(view,361,9,251,34,"",15,ui.MINT,ui.mono)
	stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	paper=ui.plate(view,26,45,586,514,ui.CREAM,6)
	paper.pivot_offset=Vector2(291,260)
	photo=_image(paper,12,12,562,205)
	var mat=ui.plate(paper,452,150,108,120,Color("fffbec"),3)
	mat.rotation=.045
	var tint=ui.plate(mat,5,5,98,98,Color("1e534b"),1)
	sender=_image(tint,0,0,98,98)
	var pinhole=ui.plate(mat,43,108,22,4,Color("ce863d"),2)
	pinhole.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card_title=_text(paper,29,229,395,42,"",27,ui.ON_ACCENT,ui.display_font)
	body=_text(paper,30,278,525,146,"",18,ui.ON_ACCENT,pencil)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	for i in 3:
		ui.plate(paper,30,437.+i*8.,238.,1.,Color("abafa1"),0)
	from=_text(paper,295,420,256,78,"",29,Color("225446"),pencil)
	from.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var dot=ui.plate(paper,5,489,573,8,Color("deb574"),2)
	dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	description=_text(view,25,619,586,31,"",15,ui.SUB,ui.normal)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func choose(id:String):
	if g.mode!="letters" or not ready.has(id) or Post.count(g.d,id)<1:return
	who=id
	index=Post.count(g.d,id)-1
	g.cues.play("notes")
	display()

func turn(n:int):
	if g.mode!="letters" or n not in [-1,1] or index+n<0 or index+n>=Post.count(g.d,who):return
	index+=n
	g.cues.play("notes")
	display()
	if n<0 and earlier.disabled:later.grab_focus()
	elif n>0 and later.disabled:earlier.grab_focus()

func display():
	for id in ready:
		var b:Button=ready[id]
		b.add_theme_stylebox_override("normal",ui.style(ui.ACTIVE if id==who else ui.PALE,7,5))
		b.add_theme_color_override("font_color",ui.GREEN if id==who else ui.INK)
		b.queue_redraw()
	var entry:Array=Post.LETTERS[who][index]
	var amount:=Post.count(g.d,who)
	var pinned:bool=g.d.skill.get("postcard",{})=={"who":who,"index":index}
	header.text=("ON YOUR WALL   ·   " if pinned else "FROM   ")+who.to_upper()
	stamp.text="CARD   %02d / %02d"%[index+1,amount]
	card_title.text=entry[0]
	card_title.add_theme_font_size_override("font_size",27 if ui.display_font.get_string_size(entry[0],HORIZONTAL_ALIGNMENT_LEFT,-1,27).x<=395 else 22)
	body.text=entry[1]
	from.text=who
	photo.texture=ui.Art.artwork(entry[2])
	sender.texture=load("res://garage/portraits/"+who.to_lower()+".png")
	earlier.disabled=index==0
	later.disabled=index==amount-1
	pin.text="Unpin" if pinned else "Pin card"
	description.text="Hanging next to the house keys by the couch." if pinned else "Pin this card by your keys." if not g.d.skill.get("postcard") else "Pin this card to replace the one by your keys."
	for b in [earlier,later]:b.focus_mode=Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	var ring:Array=ready.values()
	if not earlier.disabled:ring.append(earlier)
	if not later.disabled:ring.append(later)
	ring.append(pin)
	ring.append(exit)
	for i in ring.size():
		var b:Button=ring[i]
		b.focus_next=b.get_path_to(ring[(i+1)%ring.size()])
		b.focus_previous=b.get_path_to(ring[posmod(i-1,ring.size())])
	if settle and settle.is_valid():settle.kill()
	if not g.reduced:
		paper.rotation=.021
		settle=paper.create_tween()
		settle.tween_property(paper,"rotation",-.005,.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func pin_current():
	var card:={"who":who,"index":index}
	if not Post.valid(g.d,card) or g.mode!="letters":return
	if g.d.skill.get("postcard",{})==card:g.d.skill.erase("postcard")
	else:g.d.skill.postcard=card
	g.sync_world()
	g.persist()
	g.cues.play("notes")
	display()

