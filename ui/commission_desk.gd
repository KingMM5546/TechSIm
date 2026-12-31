extends RefCounted
## An optional trade after the first profitable week.
const D=preload("res://shop/designs.gd")
const C=D.Commission
const Studio=preload("res://ui/design_studio.gd")
const Table=preload("res://ui/turntable.gd")
const THANKS=[
	"The mic isn’t picking up the fan anymore. I can leave the computer right in the booth.",
	"Everyone can use this one, and we still have room for the printer. Thanks for keeping it in budget.",
	"It finished the whole export in one pass. I’m keeping those specs on file."
]
var ui
var g
var panel
var table
var index:=0

func attach(game):
	g=game
	ui=g.ui

func _page(tag:String,title:String,back_to:Callable):
	g.mode="designs"
	g.back=back_to
	g.press=""
	g.garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.front.frame()
	_text(ui.modal,tag.to_upper(),Rect2(63,52,518,24),14,ui.GREEN,ui.tracked)
	_text(ui.modal,title,Rect2(60,74,520,63),42,ui.CREAM,ui.display_font)

func _text(parent:Control,copy:String,area:Rect2,px:int,tint:Color,font:Font,right:=false)->Label:
	var caption:Label=ui.label(parent,"",px,tint,font,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.rect(caption,area.position.x,area.position.y,area.size.x,area.size.y)
	caption.text=copy
	return caption

func _portrait(parent:Control,who:String,x:int,y:int):
	var photo:=TextureRect.new()
	photo.texture=load("res://garage/portraits/"+who.to_lower()+".png")
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	photo.material=ui.portrait_mask
	parent.add_child(photo)
	ui.rect(photo,x,y,61,61)

func _button(text:String,area:Rect2,fn:Callable,primary:=false)->Button:
	var button:=Button.new()
	ui.modal.add_child(button)
	button.text=text
	ui.decorate(button,primary)
	button.pressed.connect(fn)
	ui.rect(button,area.position.x,area.position.y,area.size.x,area.size.y)
	return button

func _table(buttons:Array,initial:Button):
	table=Table.new()
	table.setup(g,index)
	ui.first=initial
	for n in buttons.size():
		var button:Button=buttons[n]
		var next:Control=buttons[n+1] if n+1<buttons.size() and buttons[n+1].position.y==button.position.y else table
		button.focus_neighbor_right=button.get_path_to(next)
	table.focus_next=table.get_path_to(buttons.front())
	initial.grab_focus()

func offers():
	var total:=C.BRIEFS.size()
	var count:=D.accepted(g.d)
	_page("Client briefs    /    %d of %d delivered"%[count,total],"Custom PCs",g.renovation.work)
	var reason:=D.blocked(g.d)
	var choices:=[]
	if reason:
		_locked(reason)
	else:
		var help:="Your clients cover the parts. Meet all three targets within budget to collect your design fee."
		if count==total:help="Every design is on file. Open a build to inspect its parts and review the readings."
		_text(ui.modal,help,Rect2(63,135,502,57),18,ui.SUB,ui.normal)
		for i in total:choices.append(_brief(i))
	var back_to:Button=_button("Back to upgrades",Rect2(62,603,192,48),g.navigate(g.renovation.work))
	choices.append(back_to)
	_table(choices,back_to if reason else choices[index])

func _brief(i:int)->Button:
	var brief:Dictionary=C.BRIEFS[i]
	var approved:bool=g.d.designs.projects[i].submitted
	var owner:String=brief.owner
	var title:String=brief.model+"    /    "+brief.title
	var fee:String="Approved" if approved else "+"+g.cash(C.FEES[i])
	var row:=_button(title,Rect2(62,209+i*124,503,110),open.bind(i))
	row.alignment=HORIZONTAL_ALIGNMENT_LEFT
	row.accessibility_name=title+", "+owner+", "+fee
	row.accessibility_description=brief.work
	row.add_theme_font_override("font",ui.heavy)
	row.add_theme_font_size_override("font_size",19)
	for key in ["normal","hover","pressed"]:
		var color:Color={"normal":Color("14312ef5"),"hover":ui.ACTIVE,"pressed":Color("1a3f38")}[key]
		var box:StyleBoxFlat=ui.style(color,10)
		box.content_margin_left=91.
		box.content_margin_top=11.
		box.content_margin_right=110.
		box.content_margin_bottom=69.
		row.add_theme_stylebox_override(key,box)
	_portrait(row,owner,15,23)
	_text(row,fee,Rect2(383,12,102,27),17,ui.GREEN,ui.medium,true)
	_text(row,owner+"   “"+brief.work+"”",Rect2(91,41,390,54),16,ui.SUB,ui.normal)
	row.mouse_entered.connect(row.grab_focus)
	row.focus_entered.connect(preview.bind(i))
	return row

func _quote(who:String,copy:String):
	var card=ui.plate(ui.modal,62,155,503,113,Color("163530f8"),10)
	_portrait(card,who,15,26)
	_text(card,who,Rect2(91,11,395,25),17,ui.GREEN,ui.medium)
	_text(card,copy,Rect2(91,35,395,69),16,ui.CREAM,ui.normal)

func _line(y:int,name:String,value:String,color:Color):
	_text(ui.modal,name,Rect2(66,y,307,34),18,ui.CREAM,ui.normal)
	_text(ui.modal,value,Rect2(350,y,212,34),18,color,ui.medium,true)

func _locked(reason:String):
	_quote("Kit","I know three people looking for a custom PC. They need a design that fits their space and budget.")
	var goals:={
		"Reach level 5":D.Growth.level(g.d)>=5,
		"Finish a profitable week":g.d.designs.week>0,
		"Install a precision station":g.d.home.tier>=2,
		"Own a thermal probe":g.d.gear.has("thermal")
	}
	var y:=288
	for step in goals:
		_line(y,step,"Done" if goals[step] else "Pending",ui.GREEN if goals[step] else ui.RUST)
		y+=39
	ui.plate(ui.modal,64,452,500,1,ui.EDGE,0)
	_text(ui.modal,reason,Rect2(65,462,505,50),17,ui.RUST,ui.medium)
	_text(ui.modal,"Profit includes the house bill. Kit’s credit doesn’t count as earnings. Borrowed testers stay with customer tickets.",Rect2(65,510,502,72),16,ui.SUB,ui.normal)

func preview(i:int):
	if g.mode!="designs":return
	index=i
	if is_instance_valid(table):table.for_item(i)

func open(i:int):
	if is_instance_valid(panel) or g.mode!="designs" or D.blocked(g.d):return
	g.cues.play("lab_enter")
	index=i
	ui.clear()
	g.mode="studio"
	g.back=close
	panel=Studio.new()
	ui.add_child(panel)
	panel.changed.connect(edited)
	panel.close_requested.connect(close)
	panel.submit_requested.connect(submit)
	panel.setup(g,g.d.designs.projects[index],index)

func edited():
	if g.mode=="studio" and is_instance_valid(panel):g.persist()

func clear_panel():
	if not is_instance_valid(panel):return
	ui.remove_child(panel)
	panel.queue_free()
	panel=null

func close():
	if g.mode!="studio":return
	edited()
	clear_panel()
	offers()

func submit():
	if g.mode!="studio" or not is_instance_valid(panel):return
	var reason:=D.submit(g.d,index)
	if reason:
		g.cues.play("error")
		ui.toast(reason,false)
		return
	g.persist()
	clear_panel()
	g.cues.play("paid")
	var b:Dictionary=C.BRIEFS[index]
	var r:Dictionary=g.d.designs.projects[index]
	var test:=C.Parts.measure(r.draft.parts)
	_page("Accepted    /    "+b.title,b.model+" delivered",offers)
	_quote(b.owner,THANKS[index])
	_line(285,"Parts   /   client budget",g.cash(C.Parts.cost(r.draft.parts))+" / "+g.cash(b.budget),ui.GREEN)
	_line(321,"Final noise","%.1f dB"%(test.noise*.1),ui.GREEN)
	_line(357,"CPU temperature","%d °C"%test.temp,ui.GREEN)
	_line(393,"Sustained speed","%d pts"%test.pace,ui.GREEN)
	ui.plate(ui.modal,64,445,500,1,ui.EDGE,0)
	_text(ui.modal,"DESIGN FEE PAID",Rect2(65,461,246,26),14,ui.GREEN,ui.tracked)
	_text(ui.modal,"CASH NOW",Rect2(320,461,242,26),14,ui.SUB,ui.tracked,true)
	var paid:=_text(ui.modal,"+"+g.cash(C.FEES[index]),Rect2(63,486,245,46),31,ui.GREEN,ui.display_font)
	_text(ui.modal,g.cash(g.d.cents),Rect2(311,486,251,46),24,ui.CREAM,ui.medium,true)
	if not g.reduced:
		paid.pivot_offset=Vector2(0.,23.)
		paid.scale=Vector2(.89,.89)
		paid.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(paid,"scale",Vector2.ONE,.23)
	if g.save_error:
		_text(ui.modal,"Save failed. Keep the game open and retry from the garage.",Rect2(65,539,500,49),16,ui.RUST,ui.medium)
	var again:=_button("Return to custom PCs",Rect2(62,603,260,48),g.navigate(offers),true)
	var leave:=_button(g.back_label(),Rect2(334,603,231,48),g.navigate(g.walk))
	_table([again,leave],again)
