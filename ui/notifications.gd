extends Control
## Small earned receipts. Only show in the room, below the orders rail.
## Profile writes and payment math live in Shop, never on this animation.
const Interface=preload("res://ui/interface.gd")
var g
var ui:Interface
var pending:=[]
var current:={}
var time:=0.
var length:=0.
var delay:=0.
var warning:=""
var frame:=StyleBoxFlat.new()
var art:Texture2D
var detail_size:=15
var last_earned:=""
var shown:=0

func attach(game):
	g=game
	ui=g.ui
	name="Receipts"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=125
	ui.add_child(self)
	frame=ui.style(Color("092522f7"),11)
	frame.set_border_width_all(1)
	frame.border_color=Color("a4d8b557")
	frame.shadow_size=5
	frame.shadow_color=Color("04141346")
	hide()

func reset():
	time=0.
	delay=0.
	pending.clear()
	current={}
	hide()

func collect():
	if g.practice.active:return
	var books=g.shop.achievements
	if books.error and warning!=books.error:
		ui.toast(books.error,false)
	warning=books.error
	for b in g.shop.pop_bonuses():
		pending.append({"badge":"bonus","tag":"BENCH BONUS PAID","name":"+"+g.cash(b.amount)+"    ·    "+b.name,"detail":b.note,"bonus":true,"serial":b.serial})
	var entries:Array=books.pop_unlocks()
	if entries.is_empty():return
	var names:=PackedStringArray()
	for item in entries:names.append(item.name)
	last_earned=entries[0].id
	if entries.size()==1:
		var a:Dictionary=entries[0]
		pending.append({"badge":a.id,"tag":"ACHIEVEMENT EARNED","name":a.name,"detail":a.description,"bonus":false})
	else:
		var detail:="    ·    ".join(names.slice(0,3))
		if names.size()>3:detail+="    + "+str(names.size()-3)+" more"
		pending.append({"badge":entries[0].id,"tag":"ACHIEVEMENTS EARNED","name":"%d new    ·    %d of 50"%[names.size(),books.count()],"detail":detail,"bonus":false})
	if not current:delay=.26

func _next():
	current=pending.pop_front()
	art=load("res://ui/achievements/"+current.badge+".svg")
	time=0.
	length=clampf(2.6+current.detail.length()*.027,3.45,5.5)
	detail_size=16
	var height:=ui.normal.get_multiline_string_size(current.detail,HORIZONTAL_ALIGNMENT_LEFT,272.,detail_size).y
	while height>70. and detail_size>14:
		detail_size-=1
		height=ui.normal.get_multiline_string_size(current.detail,HORIZONTAL_ALIGNMENT_LEFT,272.,detail_size).y
	size=Vector2(382.,ceilf(79.+height))
	if current.bonus:
		# The receipt is still owed, but "payment comes at pickup" is
		# only true while this particular job is on the books.
		if g.d.jobs.any(func(j):return j.serial==current.serial):g.guide_voice.tip("bonus")
	elif not g.cues.speaker.playing:g.cues.play("agreement")
	shown+=1
	queue_redraw()

func advance(dt:float):
	# The microscope leaves an empty upper-right margin. Keep bench
	# receipts in that margin, and fade them out before returning to tools.
	var microscope:bool=g.mode=="bench" and is_instance_valid(g.bench) and g.bench.view=="scope" and not g.bench.dock_open
	if microscope and (g.bench.drag or g.bench.cursor.x>820. and g.bench.cursor.y<230.):microscope=false
	if (g.mode!="walk" and not microscope) or not g.active_window or g.exiting or g.practice.active or not g.started or ui.paper.talk_time>0. or ui.note.visible:
		if g.mode=="bench" and current.get("badge","")=="scope" and time>=1.4:
			current={}
			delay=.3
		hide()
		return
	if not current:
		if pending.is_empty() or microscope and pending[0].badge!="scope":return
		delay-=dt
		if delay>0.:return
		_next()
	time+=dt
	if time>=length:
		current={}
		delay=.3
		hide()
		return
	if not visible:show()
	var t:=1. if g.reduced else minf(smoothstep(0.,.2,time),smoothstep(0.,.25,length-time))
	modulate.a=t
	position=Vector2(1244.-size.x+(1.-t)*19.,84. if not microscope and ui.paper.info.get("line","") else 28.)

func _draw():
	if not current:return
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var center:=Vector2(47.,size.y*.5)
	draw_circle(center,33.,ui.ACTIVE,true,-1.,true)
	if art:draw_texture_rect(art,Rect2(center-Vector2(27,27),Vector2(54,54)),false)
	draw_string(ui.tracked,Vector2(93.,26.),current.tag,HORIZONTAL_ALIGNMENT_LEFT,274.,13,ui.GREEN)
	draw_string(ui.medium,Vector2(93.,54.),current.name,HORIZONTAL_ALIGNMENT_LEFT,274.,21,ui.CREAM)
	draw_multiline_string(ui.normal,Vector2(93.,79.),current.detail,HORIZONTAL_ALIGNMENT_LEFT,272.,detail_size,4,ui.SUB)

