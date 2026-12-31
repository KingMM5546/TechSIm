extends RefCounted
## Project previews from the actual rack transforms. Only a confirmed release
## changes a slot, so backing out never has to reconstruct the previous layout.
const Layout=preload("res://bench/organizer.gd")
const Bindings=preload("res://ui/bindings.gd")
const INK=Color("112e2b")
const CREAM=Color("fff6df")
const HONEY=Color("ffcb72")
const MINT=Color("81edbd")
const RUST=Color("ffad79")
const BUTTONS={
	"reset0":Rect2(151,543,119,41),
	"reset1":Rect2(1009,543,119,41),
	"no":Rect2(405,410,222,47),
	"yes":Rect2(653,410,222,47)
}
var confirm:=-1
var armed:=""
var font:=SystemFont.new()

func _init():
	font.font_names=PackedStringArray(["Segoe UI","Arial"])
	font.font_weight=650

func clear():
	armed=""
	confirm=-1

func at(pos:Vector2)->String:
	for id in (["yes","no"] if confirm>=0 else ["reset0","reset1"]):
		if BUTTONS[id].has_point(pos): return id
	return ""

func _rect(canvas:Control,box:Rect2,color:Color,border:Color=Color.TRANSPARENT):
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(9)
	if border.a>0:
		style.set_border_width_all(2)
		style.border_color=border
	canvas.draw_style_box(style,box)

func _slot(bench,index:int,color:Color):
	if not bench.racks.cells.has(index): return
	var anchor:Node3D=bench.racks.cells[index]
	var width:=1.78 if index>=8 else 3.14
	var start:Vector2=bench.camera.unproject_position(anchor.to_global(Vector3(-width,.463,-6.23)))
	var end:Vector2=bench.camera.unproject_position(anchor.to_global(Vector3(width,.463,6.23)))
	var box:=Rect2(start,end-start)
	_rect(bench.pointer,box.grow(1.),Color.TRANSPARENT,INK)
	_rect(bench.pointer,box,Color(color,.119),color)

func _write(canvas:Control,pos:Vector2,width:float,copy:String,size:int,color:Color):
	while size>13 and font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	canvas.draw_string(font,pos,copy,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func _button(bench,id:String,copy:String):
	var active:=at(bench.cursor)==id
	var box:Rect2=BUTTONS[id]
	_rect(bench.pointer,box,HONEY if active else INK,INK if active else HONEY)
	_write(bench.pointer,box.position+Vector2(0,box.size.y*.5+6),box.size.x,copy,17,INK if active else CREAM)

func draw(bench):
	var canvas:Control=bench.pointer
	var places:=Layout.locations(bench.slots)
	if confirm>=0:
		canvas.draw_rect(Rect2(0,65,1280,541),Color("081514b5"))
		_rect(canvas,Rect2(374,216,532,270),CREAM)
		_write(canvas,Vector2(392,266),496,"Reset drawer 0%d?"%(confirm+1),28,INK)
		_write(canvas,Vector2(392,308),496,"Its original tools and inserts will return here.",18,INK)
		_write(canvas,Vector2(392,336),496,"Other items will move into empty homes.",18,INK)
		var proposal:=Layout.defaults_for(bench.slots,confirm)
		var count:=0
		for id in places:
			if places[id]!=proposal.get(id,-1): count+=1
		_write(canvas,Vector2(392,377),496,"%d items will move. Your repair stays intact."%count,17,Color("326d56"))
		_button(bench,"no","Esc    Keep layout")
		_button(bench,"yes","Enter    Reset")
		return
	_button(bench,"reset0","Reset 01")
	_button(bench,"reset1","Reset 02")
	var active:String=bench.arranged
	if not active: active=bench.drag.get("id","")
	var index:=Layout.destination_id(places,bench.hover)
	if places.has(active):
		var src:int=places[active]
		var reason:=Layout.reason(places,active,index)
		_slot(bench,src,HONEY)
		if index>=0 and index!=src: _slot(bench,index,RUST if reason else MINT)
		var next:=reason if reason else "Place in "+Layout.name_of(index)
		if index==src or index<0: next="Choose a vacant drawer slot." if active in Layout.DIVIDERS else "Choose an empty home."
		_rect(canvas,Rect2(819,142,406,88),INK)
		_write(canvas,Vector2(833,177),378,Layout.item_name(active),20,HONEY)
		_write(canvas,Vector2(833,207),378,next,17,RUST if reason and index>=0 and index!=src else MINT)
	elif index>=0:
		_slot(bench,index,HONEY)
	if bench.wide and "UP40" not in bench.upgrades:
		_rect(canvas,Rect2(75,208,346,65),INK)
		_write(canvas,Vector2(84,235),328,"Wide device on the mat",17,HONEY)
		_write(canvas,Vector2(84,258),328,"Staged tools move to free drawer slots.",15,CREAM)
