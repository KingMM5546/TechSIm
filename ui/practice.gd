extends RefCounted
## A separate case file shares the normal bench, instruments and inputs.
## No credit, calendar, customer traffic or changes to the lease.
const Model=preload("res://ui/practice_model.gd")
const Study=preload("res://ui/study.gd")
const Evidence=preload("res://ui/evidence.gd")
const Catalog=preload("res://shop/catalog.gd")
const Season=preload("res://shop/season.gd")
const Book=preload("res://bench/casebook.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Route=preload("res://shop/route.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const DEVICES=[
	"pad","mouse","keyboard","arcade","handheld","console","pc","mini","laptop","gpu",
	"radio","player","speaker","synth","reader","phone","tablet","camera","tv","router"
]
var g
var ui
var active:=false
var saved:={}
var device:="pad"
var blind:=true
var engineering:=true
var fast:=false
var fault:=0
var stage
var choices:={}
var used:={}
var progress:={}
var summary:=0
var seated:Button
var mode_button:Button
var next_button:Label
var roll:=RandomNumberGenerator.new()
var completed:=false
var elapsed:=0.
var page:=""
var focus_order:Array[Control]=[]
var chosen:Panel
const AX:=65.
const WIDTH:=506.
const LEFT=HORIZONTAL_ALIGNMENT_LEFT

func attach(game):
	g=game
	ui=g.ui
	roll.randomize()

# The same backdrop and typographic hierarchy as Play. Keep the full
# inventory on one screen, with an explicit selection and an isolated model.
func _paper(id:String,title:String,kicker:String,back:Callable):
	page=id
	g.mode="practice"
	g.press=""
	g.back=back
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.front.frame()
	focus_order=[]
	choices={}
	_text(kicker.to_upper(),0,39,WIDTH,23,14,ui.GREEN,ui.tracked)
	var px:=38
	while px>27 and ui.display_font.get_string_size(title,LEFT,-1,px).x>WIDTH:px-=1
	_text(title,0,62,WIDTH,54,px,ui.CREAM,ui.display_font)
	ui.plate(ui.modal,AX,124,WIDTH,1,ui.EDGE,0)
	stage=Model.new()
	stage.setup(g)
	stage.display(device,DEVICES.find(device))

func _text(text:String,x:float,y:float,w:float,h:float,px:int,ink:Color,face:Font)->Label:
	var l:Label=ui.label(ui.modal,"",px,ink,face,LEFT)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.rect(l,AX+x,y,w,h)
	l.text=text
	return l

func _button(text:String,x:float,y:float,w:float,h:float,fn:Callable,primary:=false,px:=17)->Button:
	var b:=Button.new()
	b.text=text
	ui.modal.add_child(b)
	ui.decorate(b,primary,px)
	ui.rect(b,AX+x,y,w,h)
	b.pressed.connect(fn)
	focus_order.append(b)
	return b

func _quiet(b:Button):
	b.add_theme_stylebox_override("normal",ui.style(Color("132c2a50"),7,5))
	b.add_theme_color_override("font_color",ui.SUB)

func _focus(first:Button):
	focus_order.append(stage)
	for i in focus_order.size():
		var b:=focus_order[i]
		b.focus_next=b.get_path_to(focus_order[(i+1)%focus_order.size()])
		b.focus_previous=b.get_path_to(focus_order[posmod(i-1,focus_order.size())])
	ui.first=first
	first.grab_focus()

func browse():
	if active:return
	_paper("browse","Choose a device","Practice     ·     160 cases",g.front.play)
	_text("All tools included. Your campaign stays untouched.",0,127,WIDTH,34,16,ui.SUB,ui.normal)
	for i in 10:
		var y:=168.+i*39.
		for column in 2:
			var id:String=DEVICES[i+column*10]
			var b:=_button(Catalog.DEVICE[id],column*258.,y,248,36,select.bind(id))
			b.alignment=LEFT
			choices[id]=b
	chosen=ui.plate(ui.modal,AX,0,4,22,ui.GREEN,2)
	_mark()
	var blind_button:=_button("Blind case",0,573,248,46,blind_case,true,18)
	var selected_button:=_button("Choose a fault",258,573,248,46,catalogue,false,18)
	for i in 20:
		var b:Button=choices[DEVICES[i]]
		var other:=b.get_path_to(choices[DEVICES[(i+10)%20]])
		b.focus_neighbor_right=other
		b.focus_neighbor_left=other
		b.focus_neighbor_bottom=b.get_path_to(choices[DEVICES[i+1]] if (i%10)<9 else (blind_button if i<10 else selected_button))
		if i%10:b.focus_neighbor_top=b.get_path_to(choices[DEVICES[i-1]])
	var manual:=FileAccess.file_exists(g.notes.manual_path())
	_quiet(_button("Back to title",0,633,248,39,g.navigate(g.title_page),false,16))
	if manual:_quiet(_button("Open field manual",258,633,248,39,g.notes.open_manual,false,16))
	else:_quiet(_button("Back to Play",258,633,248,39,g.navigate(g.back),false,16))
	_focus(choices[device])

func _mark():
	for k in choices:
		var b:Button=choices[k]
		var on:bool=k==device
		if on:chosen.position=b.position+Vector2(0,7)
		b.accessibility_name=b.text+(" selected" if on else "")
		for key in ["normal","hover","pressed"]:
			var fill:Color=ui.ACTIVE if on else (Color("102b2a94") if key=="normal" else ui.PALE)
			var shape=ui.style(fill,7,4)
			shape.content_margin_left=16.
			b.add_theme_stylebox_override(key,shape)
		b.add_theme_color_override("font_color",ui.GREEN if on else ui.INK)

func select(k:String):
	if active or page!="browse" or not k in DEVICES or g.mode!="practice" or k==device:return
	device=k
	g.cues.play("notes")
	_mark()
	stage.display(device,DEVICES.find(device))

func catalogue():
	if active:return
	g.cues.play("notes")
	_paper("fault","Choose a fault","Practice     ·     "+Catalog.MODEL[device],browse)
	_text("Pick a repair. You’ll still test the device and verify the fix.",0,133,WIDTH,44,17,ui.SUB,ui.normal)
	var order:=[0,7,1,2,3,4,5,6]
	var first:Button
	for i in order.size():
		var v:int=order[i]
		var y:=194.+i*51.
		var prefix:="Double   /   " if v in [5,6] else ""
		var b:=_button(prefix+Book.title(device,v),0,y,WIDTH,45,select_case.bind(v))
		b.alignment=LEFT
		if i==0:first=b
		for key in ["normal","hover","pressed"]:
			var shape=ui.style(Color("123331d7") if key=="normal" else ui.ACTIVE,7,5)
			shape.content_margin_left=16.
			b.add_theme_stylebox_override(key,shape)
		var group:String=["Local repair","Module seat","P1","J1","L1","C1","J1 + L1","P1 + C1"][i]
		var l:=_text(group,WIDTH-167.,y,150,45,15,ui.MINT,ui.medium)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_quiet(_button("Back to devices",0,626,WIDTH,43,g.navigate(browse)))
	_focus(first)

func blind_case():
	if active:return
	blind=true
	engineering=true
	# Every fault appears once before this device draws a fresh set.
	if not used.get(device,[]):used[device]=range(8)
	var remaining:Array=used[device]
	fault=remaining[roll.randi_range(0,remaining.size()-1)]
	open_case()

func select_case(v:int):
	if active or page!="fault" or g.mode!="practice" or v<0 or v>=8:return
	blind=false
	fault=v
	open_case()

func open_case():
	if active:return
	g.cues.play("order")
	_paper("plan","Blind diagnosis" if blind else Book.title(device,fault),"Practice     ·     "+Catalog.MODEL[device],browse if blind else catalogue)
	var text:=Dispatch.complaint({"kind":device,"variant":fault},Route.complaint(device))
	_text("CUSTOMER REPORT",0,154,WIDTH,23,14,ui.GREEN,ui.tracked)
	var quote:="“"+text+"”"
	var pixels:=22
	while pixels>17 and ui.medium.get_multiline_string_size(quote,LEFT,WIDTH,pixels).y>94:pixels-=1
	var message:=_text(quote,0,185,WIDTH,98,pixels,ui.CREAM,ui.medium)
	message.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var goal:="Compare readings, rule out competing causes and make your call. The case report opens when you leave the bench." if blind else Book.lesson(device,fault)
	var lesson:=_text(goal,0,285,WIDTH,103,18,ui.SUB,ui.normal)
	lesson.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	ui.plate(ui.modal,AX,398,WIDTH,1,ui.EDGE,0)
	mode_button=_button("",0,418,248,46,change_mode)
	seated=_button("",258,418,248,46,change_driver)
	next_button=_text("",0,467,WIDTH,40,17,ui.MINT,ui.medium)
	_options()
	_text(g.key(KEY_G)+"  Tests       "+g.key(KEY_B)+"  Tools       "+g.key(KEY_H)+"  Guide       "+g.key(KEY_C)+"  Magnify",0,510,WIDTH,43,16,ui.SUB,ui.medium)
	var start:=_button("Begin practice",0,573,WIDTH,46,begin,true,18)
	_quiet(_button("Back to devices" if blind else "Back to faults",0,633,WIDTH,39,g.navigate(g.back)))
	_focus(start)

func _options():
	mode_button.text="Mode    ·    "+("Engineering" if engineering else "Cozy")
	seated.text="Driver    ·    "+("Electric" if fast else "Manual")
	mode_button.tooltip_text="Switch to Cozy for guided placement." if engineering else "Switch to Engineering for stricter testing."
	seated.tooltip_text="Switch to the hand driver to turn each screw." if fast else "Switch to the electric driver for one-press turns."
	next_button.text="Prove the cause and verify the repair." if engineering else "Follow placement hints with simpler checks."

func change_mode():
	if active or page!="plan" or g.mode!="practice":return
	engineering=not engineering
	g.cues.play("notes")
	_options()

func change_driver():
	if active or page!="plan" or g.mode!="practice":return
	fast=not fast
	g.cues.play("notes")
	_options()

func begin():
	if active or page!="plan" or g.mode!="practice":return
	var demo:=Season.new()
	var error:=demo.begin(engineering,g.d.layout,roll.randi_range(1,999999),true)
	if error:
		ui.toast(error,false)
		return
	var d:Dictionary=demo.data
	d.skill.seen=progress.duplicate()
	d.skill.seen["start"]=true
	d.serial=roll.randi_range(201,999)
	d.gear={"driver":true,"lens":true}
	for tester in Catalog.TESTER_NAME:d.gear[tester]=true
	d.stock=Catalog.CAP.duplicate()
	d.powered=fast
	d.story=true
	demo._issue({"kind":device,"variant":fault,"name":"Kit","group":2,"same":false})
	if demo.take(1)!="":return
	demo.job(1).repair.casefile.guided=not engineering
	if blind and used.has(device):used[device].erase(fault)
	active=true
	completed=false
	elapsed=0.
	saved={"campaign":g.d,"events":g.shop.events,"started":g.started,"timer":g.save_timer}
	g.started=false
	g.shop.events=[]
	g.shop.data=d
	g.d=d
	g.open_bench()

func review():
	if not active or not is_instance_valid(g.bench):return
	var r:Dictionary=g.bench.r
	g.overlay("practice_result","notes")
	if not r.tested:
		ui.page("Practice   /   "+Catalog.MODEL[device],"Leave this case?",0,522)
		ui.line("Your campaign is safe. This practice repair will be cleared when you leave.",17)
		var evidence:Dictionary=r.casefile.before
		ui.pair("Readings",str(evidence.size()))
		ui.pair("Diagnosis","Confirmed" if r.casefile.diagnosed else "Open")
		ui.action("Keep working",g.navigate(g.return_to_bench,"resume"))
		ui.slim("Restart case",finish.bind("retry"))
		ui.slim("Leave practice",finish.bind("browse"))
		return
	var slip:Dictionary=g.shop.receipt(1)
	if not completed:
		completed=true
		summary+=1
	ui.page(("Blind case" if blind else "Practice")+"    /    "+Catalog.MODEL[device]+"    /    Repair "+str(summary),"%d%%   ·   %s"%[slip.score,slip.grade],1,536)
	Study.new().setup(g,true,device,fault)
	ui.line(Book.title(device,fault),20,ui.GREEN,ui.heavy)
	ui.line(Book.lesson(device,fault),17)
	ui.rule()
	var samples:=Evidence.recorded(r)
	var recovered:=0
	for key in Evidence.KEYS:
		var pair:Array=samples[key]
		if pair[0] and pair[1] and pair[0].suspect and not pair[1].suspect:
			recovered+=1
			ui.pair(Diagnosis.IDS[key],Evidence.value_text(pair[0])+"   →   "+Evidence.value_text(pair[1]))
			if recovered==2:break
	ui.pair("Tests","%d intake   ·   %d retest"%[r.casefile.before.size(),r.casefile.after.size()])
	ui.pair("Work time","%02d:%02d"%[int(elapsed)/60,int(elapsed)%60])
	ui.pair("Mistakes",str(slip.mistakes))
	if slip.mistakes and r.casefile.strikes:ui.line(r.casefile.strikes.back(),16,ui.RUST,ui.heavy)
	elif not slip.routed:ui.line("Check cable routing before closing next time.",16,ui.RUST,ui.heavy)
	elif not slip.checked or not slip.led:ui.line("Retest the full device for a stronger verification score.",16,ui.RUST,ui.heavy)
	else:ui.line("All required readings are back in range.",16,ui.GREEN,ui.heavy)
	var row=ui.row()
	ui.small_button(row,"New blind case",finish.bind("blind"),true)
	ui.small_button(row,"Repeat case",finish.bind("retry"))
	ui.slim("Choose another device",finish.bind("browse"))
	ui.slim("Back to title",finish.bind("title"))

func finish(next:String):
	if not active or g.mode!="practice_result" or next not in ["retry","blind","title","browse"]:return
	progress=g.d.skill.seen.duplicate()
	g.clear_bench()
	g.shop.data=saved.campaign
	g.shop.events=saved.events
	g.d=g.shop.data
	g.started=saved.started
	g.save_timer=saved.timer
	saved={}
	active=false
	if next=="retry":open_case()
	elif next=="blind":blind_case()
	elif next=="title":g.title_page()
	else:browse()
