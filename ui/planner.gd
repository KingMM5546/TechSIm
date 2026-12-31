extends Control
## One open ledger. Time stays still while the player plans the next stop.
const UI=preload("res://ui/interface.gd")
const Route=preload("res://shop/route.gd")
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Post=preload("res://shop/letters.gd")
var g
var ui:UI
var shop
var tabs:=[]
var focus:Button
var paper:Control

func draw(game,section:=0):
	g=game
	ui=g.ui
	shop=g.shop
	g.mode="board"
	g.press=""
	g.garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.back=g.walk if section==0 else g.desk.board
	# Keep the listener for per-ticket buttons alive for this page only.
	var modal:=ui.fullscreen()
	modal.add_child(self)
	paper=self
	ui.rect(self,0.,0.,1280.,720.)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg:=ColorRect.new()
	bg.color=Color("061919ef")
	paper.add_child(bg)
	ui.rect(bg,0.,0.,1280.,720.)
	_text("WEEK "+str(Route.week(g.d.day))+"   ·   "+Route.weekday(g.d.day).to_upper(),54.,35.,515.,14,ui.GREEN,ui.tracked)
	var headline:=_text("Planner",51.,76.,492.,41,ui.CREAM,ui.display_font)
	headline.size.y=49.
	_text(shop.clock_text()+"    ·    "+g.cash(g.d.cents),631.,68.,350.,19,ui.CREAM,ui.medium,true)
	if g.d.has("career"):_button("Career and travel   [ F4 ]",315.,60.,237.,45.,g.career.open)
	var back_button:=_button("Back to store   [ Tab ]" if g.garage.site else "Back to the garage   [ Tab ]",1001.,60.,224.,45.,g.navigate(g.walk))
	_rule(54.,134.,1172.)
	var desk=g.desk
	var names:=["Tickets","Home bill","Repairs"]
	var actions:=[desk.board,desk.accounts,desk.collection]
	for i in names.size():
		var b:=_button(names[i],54.+169.*i,160.,160.,41.,actions[i],section==i)
		tabs.append(b)
		if section==i or (section==3 and not i):focus=b
	match section:
		0:_tickets()
		1:_accounts()
		2:_repairs()
		3:_destinations()
	desk.draw_map(Vector2(585.,160.))
	if section==0:
		var label:="Pin a destination" if not ui.pinned else "Change destination"
		var pin:=_button(label,585.,651.,201.,40.,desk.directions)
		var goal:=_text("",803.,646.,422.,16,ui.SUB,ui.medium)
		goal.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		goal.size=Vector2(422.,50.)
		goal.text=g.goal()[1]
		if ui.pinned:pin.tooltip_text=g.station_title(ui.pinned)
	else:
		_button("Back to tickets",585.,651.,195.,40.,g.navigate(desk.board))
		if section==3:_button("Follow ticket guidance",788.,651.,232.,40.,desk.pin.bind(""))
	back_button.focus_neighbor_bottom=back_button.get_path_to(focus)
	ui.first=focus
	focus.grab_focus()

func _rule(x:float,y:float,w:float):
	var bar:=ColorRect.new()
	bar.color=Color("9ebfa732")
	paper.add_child(bar)
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.rect(bar,x,y,w,1.)

func _text(copy:String,x:float,y:float,w:float,px:int,color:Color,font:Font,right:=false)->Label:
	var t:=ui.label(paper,copy,px,color,font,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(t,x,y,w,31.)
	return t

func _button(copy:String,x:float,y:float,w:float,h:float,action:Callable,primary:=false,disabled:=false)->Button:
	var b:=Button.new()
	paper.add_child(b)
	b.text=copy
	b.disabled=disabled
	ui.decorate(b,primary,17)
	ui.rect(b,x,y,w,h)
	b.pressed.connect(action)
	return b

func _tickets():
	var jobs:int=g.d.jobs.size()
	_text("SHELF    "+str(jobs)+" / 5",54.,219.,241.,14,ui.GREEN,ui.tracked)
	_text("Status",407.,219.,145.,16,ui.SUB,ui.medium,true)
	for i in 5:
		var y:=258.+51.*i
		var j:Dictionary=shop.job(i+1)
		if not j:
			_rule(54.,y,498.)
			_text("%02d"%(i+1),62.,y+9.,48.,18,ui.DIM,ui.mono)
			_text("Available",117.,y+9.,408.,17,ui.SUB,ui.normal)
			continue
		var b:=_button("%02d"%j.id,54.,y,498.,46.,_job.bind(j.id))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color",ui.GREEN)
		for mode in ["normal","hover","pressed"]:
			var box:StyleBoxFlat=b.get_theme_stylebox(mode).duplicate()
			box.content_margin_left=10.
			b.add_theme_stylebox_override(mode,box)
		var status:String=g.counter.status(j)
		b.accessibility_name="Bay "+str(i+1)+", "+j.name+", "+Catalog.MODEL[j.kind]+", "+status
		var who:=_text(j.name+"    ·    "+Catalog.MODEL[j.kind],117.,y+7.,261.,17,ui.INK,ui.medium)
		who.clip_text=true
		_text(status,376.,y+7.,163.,16,ui.RUST if not j.ready and shop.late(j) else ui.GREEN,ui.medium,true)
	_rule(54.,519.,498.)
	var when:="Closed" if shop.closed() else "No more arrivals expected"
	var arrival:Dictionary=shop.next_arrival()
	if not shop.closed() and is_finite(arrival.eta):
		var label:="Next pickup" if arrival.station=="pickup" else "Next drop-off"
		when=label+" in %d s    ·    Skip the wait at the counter"%ceili(maxf(0.,arrival.eta))
	_text("Drop-offs left   %d          Waiting for pickup   %d"%[g.d.visits.size(),g.d.pickups.size()],54.,535.,499.,17,ui.CREAM,ui.medium)
	_text(when,54.,570.,499.,16,ui.SUB,ui.normal)
	_button("Field notes    %d / 46"%g.notes._count(),54.,622.,243.,47.,g.notes.index)
	_button("Letters    %d / 53"%Post.total(g.d),308.,622.,244.,47.,g.letters.enter)

func _job(id:int):
	var j:Dictionary=shop.job(id)
	if not j:g.desk.board();return
	g.page("Bay %02d    /    "%id+g.counter.status(j),g.number(j),-1,504)
	g.mode="board"
	g.back=g.desk.board
	ui.device(j.kind,Catalog.MODEL[j.kind],Catalog.DEVICE[j.kind])
	ui.quote(j.name,Dispatch.complaint(j,Route.complaint(j.kind)))
	ui.pair("Tester",Supply.title(Catalog.TESTER[j.kind]))
	if not j.ready and g.d.tech:
		ui.pair("Notify by","5 PM "+("today" if j.due==g.d.day else Route.weekday(j.due)))
		if shop.late(j):ui.line("Past due. You can still finish the job.",16,ui.RUST)
	if j.ready:ui.pair("Status","Verified and notified")
	elif j.repair.tested:ui.pair("Status","Ready to notify")
	else:
		var c:Dictionary=j.repair.casefile
		ui.pair("Intake readings",str(c.before.size())+" / 5")
		if c.diagnosed:ui.pair("Finding",preload("res://bench/casebook.gd").title(j.kind,c.variant))
	var station:String="shelf" if g.d.carried!=id else g.held_goal(j)[0]
	if g.STATIONS.has(station) and g.garage.station_enabled(station):
		ui.action("Pin "+g.station_title(station),g.desk.pin.bind(station))
	ui.slim("Back to tickets",g.navigate(g.back))
	g.desk.draw_map()

func _destinations():
	_text("PIN A DESTINATION",54.,217.,279.,14,ui.GREEN,ui.tracked)
	_text("Direction and distance",312.,217.,241.,16,ui.SUB,ui.medium,true)
	var index:=0
	var target:String=g.goal()[0]
	for id in g.desk.STATIONS:
		if not g.garage.station_enabled(id):continue
		var b:=_button(g.station_title(id),54.,249.+index*35.,498.,33.,g.desk.pin.bind(id),target==id)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",16)
		for state in ["normal","hover","pressed"]:
			var style:StyleBoxFlat=b.get_theme_stylebox(state).duplicate()
			style.content_margin_left=13.
			style.content_margin_top=2.
			style.content_margin_bottom=2.
			b.add_theme_stylebox_override(state,style)
		b.size.y=33.
		var where:String=g.garage.guidance(id)
		var text:=ui.label(b,where,16,ui.ON_ACCENT if target==id else ui.SUB,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)
		ui.rect(text,190.,0.,293.,33.)
		b.accessibility_name=g.station_title(id)+", "+where
		if target==id:focus=b
		index+=1

func _accounts():
	var week:Dictionary=shop.weekly()
	var paid:bool=g.d.paid_through==g.d.day
	_text("HOUSE BILL",54.,222.,312.,14,ui.GREEN,ui.tracked)
	_text("Paid" if paid else "Due Sunday",295.,222.,257.,17,ui.GREEN,ui.medium,true)
	var balance:int=g.d.cents-Route.BILL
	var tag:="Remaining after the bill" if balance>=0 else "Still needed"
	var total:String=g.cash(abs(balance))
	if paid:
		tag="Paid to Rosa"
		total=g.cash(Route.BILL)
	_text(tag,54.,263.,310.,21,ui.CREAM,ui.medium)
	_text(total,362.,263.,190.,23,ui.GREEN if balance>=0 or paid else ui.RUST,ui.mono,true)
	ui.plate(paper,54.,308.,498.,6.,ui.PALE,3)
	var ratio:=1. if paid else clampf(float(g.d.cents)/Route.BILL,0.,1.)
	if ratio>0.:ui.plate(paper,54.,308.,ratio*498.,6.,ui.GREEN,3)
	_text("Rosa    ·    $165 rent + $15 power   =   $180",54.,326.,497.,17,ui.SUB,ui.normal)
	var rows:=[
		["Week opening",week.start],
		["Repairs and tips",week.service+week.tips-week.get("bonus",0)],
		["Bench bonuses",week.get("bonus",0)],
		["Design commissions",week.design],
		["Tools, supplies and rentals",-week.gear-week.stock-week.rush-week.hire],
		["Garage improvements",-week.renovation],
		["Replacement parts",-week.bench],
		["Kit’s tab, net",week.credit-week.repaid],
		["Rent and power",-int(week.bills)],
		["Cash now",g.d.cents]]
	if week.get("special",0) or week.get("capital",0) or week.get("volume",0) or week.get("sponsor",0):
		rows=[
			["Week opening",week.start],
			["Repairs, tips and bonuses",week.service+week.tips+week.sponsor],
			["Design and specialist fees",week.design+week.special],
			["Production after costs",week.volume-week.inputs],
			["Tools, parts and rentals",-week.gear-week.stock-week.rush-week.hire-week.bench],
			["Shop investments",-week.renovation-week.capital],
			["Kit’s tab, net",week.credit-week.repaid],
			["Rent and power",-int(week.bills)],
			["Cash now",g.d.cents]]
	var n:=0
	for i in rows.size():
		var t:Array=rows[i]
		if i in [3,5,6,7,8] and i!=rows.size()-1 and not t[1]:continue
		var y:=367.+28.*n
		var final:=i==rows.size()-1
		if final:_rule(54.,y-1.,498.)
		_text(t[0],54.,y,330.,17,ui.CREAM if final else ui.SUB,ui.medium if final else ui.normal)
		_text(g.cash(t[1]),354.,y,198.,17,ui.GREEN if t[1]>=0 else ui.RUST,ui.mono,true)
		n+=1
	var tab:int=Supply.tab(g.d)
	if tab:_text("Outstanding with Kit    "+g.cash(tab),54.,657.,498.,16,ui.RUST,ui.medium)

func _repairs():
	var page:int=g.desk.book_page
	_text("SERVICE HISTORY",54.,216.,239.,14,ui.GREEN,ui.tracked)
	_text(str(g.d.counts.size())+" of 20 models",326.,216.,226.,17,ui.SUB,ui.medium,true)
	for i in 5:
		var k:String=Route.FIRST_PASS[page*5+i]
		var y:=255.+70.*i
		_rule(54.,y,498.)
		var img=ui.picture(paper,k,91,55)
		ui.rect(img,55.,y+7.,91.,55.)
		_text(Catalog.MODEL[k]+"   ·   "+Catalog.DEVICE[k],156.,y+3.,370.,17,ui.CREAM,ui.medium)
		_text(Supply.title(Catalog.TESTER[k])+"   ·   8 possible faults",156.,y+31.,333.,15,ui.SUB,ui.normal)
		_text("× "+str(g.d.counts.get(k,0)),469.,y+19.,81.,17,ui.GREEN,ui.mono,true)
	_button("Previous",54.,627.,150.,43.,g.desk.collection.bind(page-1),false,page==0)
	_button("Next",402.,627.,150.,43.,g.desk.collection.bind(page+1),false,page==3)
	var mark:=_text("Page %d of 4"%(page+1),213.,633.,180.,17,ui.SUB,ui.normal)
	mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

