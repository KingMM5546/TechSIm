extends RefCounted
## Conversation and list controls shared by the garage stations. The title,
## pointer/focus behavior and palette stay with the main interface.
const Route=preload("res://shop/route.gd")
const Catalog=preload("res://shop/catalog.gd")

static func space(ui,px:=4):
	var gap:=Control.new()
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.y=px
	ui.body.add_child(gap)

static func stack(parent:Node,gap:=2)->VBoxContainer:
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",gap)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)
	return column

static func text_row(ui,left:String,right:String,strong:=false,warning:=false)->HBoxContainer:
	var row:HBoxContainer=ui.row()
	var px:=19 if strong else 16
	ui.text_block(row,left,px,ui.INK if strong else ui.SUB,ui.medium if strong else ui.normal)
	ui.label(row,right,px+1 if strong else px,ui.RUST if warning else (ui.GREEN if strong else ui.INK),ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	return row

static func cash(ui,left:String,cents:int,strong:=false,signed:=false):
	var value:=("+" if signed and cents>0 else "")+Route.cash(cents)
	text_row(ui,left,value,strong,cents<0)

static func reserve(g,remaining:int):
	if g.d.paid_through>=g.d.day:return
	var after:=remaining-Route.BILL
	var due:="today" if g.shop.rent_due() else "Sunday"
	if after<0:text_row(g.ui,"Still needed for "+due+"’s bill",Route.cash(-after),false,true)
	else:cash(g.ui,"After "+due+"’s bill",after)

static func dialogue(ui,actor:String,words:String,note:="",compact:=false):
	# Preserve the spoken line as a caption, including when audio is muted.
	var row:HBoxContainer=ui.row()
	row.add_theme_constant_override("separation",14)
	var path:="res://garage/portraits/"+actor.to_lower()+".png"
	if actor.is_valid_identifier() and ResourceLoader.exists(path):
		var portrait:=TextureRect.new()
		portrait.texture=load(path)
		portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.material=ui.portrait_mask
		portrait.custom_minimum_size=Vector2(48,48) if compact else Vector2(62,62)
		portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(portrait)
	var lines:=stack(row)
	ui.text_block(lines,"“"+words+"”",16 if compact else 17,ui.INK,ui.normal)
	if note:ui.text_block(lines,note,15 if compact else 16,ui.SUB,ui.normal)

static func product(ui,kind:String,title:String,detail:String,extra:="",w:=132):
	var row:HBoxContainer=ui.row()
	row.add_theme_constant_override("separation",16)
	ui.picture(row,kind,w,roundi(w*.61))
	var info:=stack(row)
	ui.text_block(info,title,20,ui.INK,ui.medium)
	ui.text_block(info,detail,16,ui.SUB,ui.normal)
	if extra:ui.text_block(info,extra,15,ui.GREEN,ui.medium)

static func quiet(ui,b:Button,selected:=false,tab:=false):
	# A visible underline identifies the current section separately from
	# the native focus outline, which follows keyboard navigation.
	for state in ["normal","disabled","hover","pressed"]:
		var hover:bool=state in ["hover","pressed"]
		var bg:Color=ui.ACTIVE if hover else Color.TRANSPARENT
		var box:StyleBoxFlat=ui.style(bg,6 if hover else 0,4)
		if tab:
			box.border_width_bottom=3 if selected else 1
			box.border_color=ui.GREEN if selected else ui.EDGE
		b.add_theme_stylebox_override(state,box)
	for state in ["font_color","font_focus_color"]:
		b.add_theme_color_override(state,ui.GREEN if selected else (ui.INK if tab else ui.SUB))
	if b.disabled:b.focus_mode=Control.FOCUS_NONE

static func back(g,label:="",destination:=Callable())->Button:
	var target:Callable=destination if destination.is_valid() else g.back
	var b:Button=g.ui.slim(label if label else g.back_label(),g.navigate(target))
	quiet(g.ui,b)
	return b

static func tab(ui,bar:HBoxContainer,label:String,callback:Callable,selected:bool)->Button:
	var b:Button=ui.small_button(bar,label,callback)
	quiet(ui,b,selected,true)
	if selected:b.grab_focus()
	return b

static func list_action(ui,title:String,callback:Callable,height:=46,selected:=false,enabled:=true)->Button:
	var b:Button=ui.slim(title,callback,false,enabled)
	b.custom_minimum_size.y=height
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","disabled","hover","pressed"]:
		var hover:bool=state in ["hover","pressed"]
		var bg:Color=ui.ACTIVE if hover else (ui.PALE if selected else Color.TRANSPARENT)
		var box:StyleBoxFlat=ui.style(bg,7 if hover or selected else 0,4)
		box.content_margin_left=12.
		box.border_width_bottom=0 if selected or hover else 1
		box.border_width_left=3 if selected else 0
		box.border_color=ui.GREEN if selected else ui.EDGE
		b.add_theme_stylebox_override(state,box)
	if not enabled:b.focus_mode=Control.FOCUS_NONE
	return b

static func row_content(b:Button,left:=62,right:=12)->HBoxContainer:
	var row:=HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left=left
	row.offset_right=-right
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",12)
	return row

static func select_label(ui,b:Button,text:String,detail:="",accent:=false):
	var row:=row_content(b,6)
	row.alignment=BoxContainer.ALIGNMENT_END
	if detail:ui.label(row,detail,15,ui.SUB,ui.normal)
	var amount:Label=ui.label(row,text,16,ui.GREEN if accent else ui.INK,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	amount.custom_minimum_size.x=68.
	ui.label(row,"›",22,ui.GREEN if accent else ui.SUB,ui.medium)

static func meter(ui,current:float)->ProgressBar:
	var bar:=ProgressBar.new()
	bar.custom_minimum_size.y=8
	bar.show_percentage=false
	bar.max_value=100.
	bar.step=.1
	bar.value=100.*clampf(current,0.,1.)
	bar.add_theme_stylebox_override("background",ui.style(ui.PALE,4))
	bar.add_theme_stylebox_override("fill",ui.style(ui.GREEN,4))
	ui.body.add_child(bar)
	return bar
