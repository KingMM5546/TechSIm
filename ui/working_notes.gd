extends RefCounted
## A player's suggestions are not diagnostic data. Only real tests move a job.
const Evidence=preload("res://ui/evidence.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Book=preload("res://bench/casebook.gd")
const Catalog=preload("res://shop/catalog.gd")
const Route=preload("res://shop/route.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const TAGS=["Open","Likely","Unlikely"]
var g
var ui
var buttons:={}
var line:LineEdit
var choice:Array=[]
var serial:=0
var chart
var explanation:Label
var badge:Label
var return_to:Callable

func attach(game):
	g=game
	ui=g.ui

func open():
	if not g.d.carried or g.mode not in ["order","walk"]:
		if g.mode=="walk":g.desk.board()
		return
	var job:Dictionary=g.shop.job(g.d.carried)
	var c:Dictionary=job.repair.casefile
	var draft:Dictionary=c.get("ideas",{})
	serial=job.serial
	choice=draft.get("tags",[0,0,0,0,0,0,0,0]).duplicate()
	buttons={}
	g.cues.play("notes")
	return_to=g.counter.work_order if g.mode=="order" else g.walk
	g.page(("Practice" if g.practice.active else "Ticket %02d"%serial)+"    /    "+Catalog.MODEL[job.kind],"Working notes",1,542)
	g.mode="working_notes"
	g.back=return_to
	ui.body.add_theme_constant_override("separation",5)
	var wash=ui.plate(ui.modal,0,0,1280,720,Color("061b19af"),0)
	ui.modal.move_child(wash,1)
	ui.line("“"+Dispatch.complaint(job,Route.complaint(job.kind))+"”",17,ui.INK,ui.medium)
	ui.rule()
	var bar=ui.row()
	explanation=ui.text_block(bar,"Select a cause to change your hunch.",16,ui.SUB,ui.normal)
	badge=ui.label(bar,"",15,ui.GREEN,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 8:
		var b:Button=ui.slim(Book.title(job.kind,i),toggle.bind(i))
		b.custom_minimum_size.y=36
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.draw.connect(_tag.bind(i))
		buttons[i]=b
		render(i)
	ui.rule()
	line=LineEdit.new()
	line.max_length=Diagnosis.MAX_MEMO
	line.placeholder_text="What would you check next?"
	line.accessibility_name="Private note, up to %d characters"%Diagnosis.MAX_MEMO
	line.text_changed.connect(_count)
	line.custom_minimum_size.y=42
	line.text=draft.get("memo","")
	line.add_theme_font_override("font",ui.normal)
	line.add_theme_font_size_override("font_size",17)
	line.add_theme_color_override("font_color",ui.INK)
	line.add_theme_color_override("font_placeholder_color",ui.SUB)
	line.add_theme_color_override("caret_color",ui.GREEN)
	line.add_theme_stylebox_override("normal",ui.style(ui.PALE,7,8))
	var frame=ui.style(ui.ACTIVE,7,8)
	frame.set_border_width_all(2)
	frame.border_color=ui.GREEN
	line.add_theme_stylebox_override("focus",frame)
	line.text_submitted.connect(func(_t):save())
	ui.body.add_child(line)
	_count(line.text)
	var actions=ui.row()
	ui.small_button(actions,"Save notes",save,true)
	ui.small_button(actions,"Cancel",g.navigate(return_to))
	buttons[0].grab_focus()
	chart=Evidence.new()
	chart.setup(g,job.repair,highlight)

func _count(value:String):
	var left:=Diagnosis.MAX_MEMO-value.length()
	badge.text="%d left"%left if left<26 else ""
	badge.add_theme_color_override("font_color",ui.GREEN if left else ui.RUST)

func highlight(id:String,pair:Array):
	# Preserve the complaint alongside the player's own theory.
	if not is_instance_valid(chart) or not is_instance_valid(explanation):return
	var value:Dictionary=pair[1] if pair[1] else pair[0]
	chart.detail=Diagnosis.IDS[id]+"   ·   "+value.detail

func _tag(i:int):
	var b:Button=buttons[i]
	var n:int=choice[i]
	var amber:Color=ui.RUST if n==2 else ui.GREEN
	var color:Color=amber if n else ui.SUB
	var text:String=TAGS[n]
	var x:=b.size.x-116.
	if n:
		var area:=Rect2(x,4.,106.,b.size.y-8.)
		b.draw_style_box(ui.style(Color("412e27") if n==2 else Color("17483d"),6),area)
		var pos:=area.position+Vector2(14.,area.size.y*.5)
		if n==1:
			b.draw_polyline(PackedVector2Array([pos+Vector2(-4.,0),pos+Vector2(-1.,3.),pos+Vector2(5.,-4.)]),color,2.,true)
		else:b.draw_line(pos+Vector2(-4.,0),pos+Vector2(5.,0),color,2.,true)
	b.draw_string(ui.medium,Vector2(x+26.,b.size.y*.5+5.),text,HORIZONTAL_ALIGNMENT_CENTER if n else HORIZONTAL_ALIGNMENT_RIGHT,75,16,color)

func render(i:int):
	var b:Button=buttons[i]
	var n:int=choice[i]
	b.accessibility_name=b.text+", "+TAGS[n]
	b.accessibility_description="Mark "+TAGS[(n+1)%3].to_lower()
	for key in ["normal","hover","pressed"]:
		var box=ui.style(ui.PALE if key=="normal" else ui.ACTIVE,6,4)
		if key=="normal" and not n:box.bg_color=Color("16353184")
		box.content_margin_left=13
		box.content_margin_right=122
		b.add_theme_stylebox_override(key,box)
	b.queue_redraw()

func toggle(i:int):
	if g.mode!="working_notes" or not buttons.has(i) or not is_instance_valid(buttons[i]):return
	choice[i]=(choice[i]+1)%3
	render(i)
	g.cues.play("notes")

func save():
	if g.mode!="working_notes" or not is_instance_valid(line):return
	var job:Dictionary=g.shop.job(g.d.carried)
	if not job or job.serial!=serial:
		ui.toast("This ticket is no longer here.",false)
		return
	var edit:={"tags":choice.duplicate(),"memo":line.text.strip_edges()}
	if not Diagnosis.valid_ideas(edit):
		ui.toast("Use one line of text up to %d characters."%Diagnosis.MAX_MEMO,false)
		return
	var c:Dictionary=job.repair.casefile
	if not edit.memo and edit.tags.count(0)==8:c.erase("ideas")
	else:c.ideas=edit
	g.cues.play("notes")
	return_to.call()
	g.persist()
	if not g.save_error:ui.toast("Notes last for this practice case." if g.practice.active else "Notes on ticket %02d."%serial)

