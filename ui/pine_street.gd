extends RefCounted
## A phone call owns the draft cart only. Shop validates a single order and
## charges for it on confirmation. Tools are available after collection.
const Catalog=preload("res://shop/catalog.gd")
const Route=preload("res://shop/route.gd")
const Supply=preload("res://shop/supply.gd")
const Sheet=preload("res://ui/counter4.gd")
const SECTIONS:=["Parts","Testers","Tools"]
const STOCK:=[Catalog.ITEMS,["signal","audio","thermal","display"],["driver","lens"]]
const CHAT:=[
	"Tomorrow’s trip is free. I can rush it for five bucks.",
	"Need a loaner? Tell me which ticket you’re on.",
	"If your wrist’s tired, take a look at the electric driver.",
	"How’s Bean? Still running the place?",
	"Everything fits in one box. Just one rush fee.",
	"Another busy weekend? Let’s get that shelf cleared.",
	"Rosa’s coming by. Keep an eye on what’s left after rent."
]
var g
var ui
var shop
var cart:Dictionary={}
var section:=0
var rush:=false

func attach(game):
	g=game
	ui=g.ui
	shop=g.shop

func phone():
	g.say("Kit",g.speech_id("Kit",0),"call")
	rush=false
	section=0
	var held:Dictionary=shop.job(g.d.carried)
	if held and not shop.equipment(held.id).has(Catalog.TESTER[held.kind]):section=1
	shelves()

func count() -> int:
	var n:=0
	for key in cart:n+=cart[key]
	return n

func _page(title:String,mode:String,width:=520):
	g.page("Pine Street Parts    ·    "+g.cash(g.d.cents)+" in cash",title,1,width)
	g.mode=mode
	g.back=shelves
	ui.backdrop("kit",1)
	ui.body.add_theme_constant_override("separation",6)

func shelves(focus_item:=""):
	_page("On the line with Kit","phone",540)
	g.back=g.walk
	var held:Dictionary=shop.job(g.d.carried)
	var kit:=Supply.emergency(g.d,held) if held and held.repair.casefile.diagnosed else {}
	var info:String=CHAT[(g.d.day-1)%7]
	var tester:String=Catalog.TESTER[held.kind] if held else ""
	var needs:bool=held and not shop.equipment(held.id).has(tester)
	if kit:
		info="I can put the missing parts on your tab." if kit.credit else "I can bring tomorrow’s parts early."
	elif needs and section==1:
		if Supply.tester_pending(g.d,held):
			info="Your "+Supply.title(tester).to_lower()+" is on its way to drop-off."
		else:
			info="Yours comes tomorrow. You can borrow one today." if Supply.planned(g.d,tester) else "Borrow the "+Supply.title(tester).to_lower()+" for "+g.cash(Supply.RENTAL)+" or buy your own."
	Sheet.dialogue(ui,"Kit",g.speech("Kit",0),info)
	if kit:
		ui.slim("Rush parts for "+held.name+"    ·    "+("Review tab" if kit.credit else "Review price"),review_kit.bind(kit),true)
	var tabs=ui.row()
	for i in 3:
		Sheet.tab(ui,tabs,SECTIONS[i],choose.bind(i),section==i)
	for k in STOCK[section]:
		var qty:int=cart.get(k,0)
		var owned:bool=g.d.gear.has(k)
		var ordered:=Supply.planned(g.d,k)
		var status:String=g.cash(Supply.cost(k))
		var detail:String=""
		if k in Catalog.ITEMS:
			detail="%d in stock"%g.d.stock[k]
			if ordered:detail+="   ·   %d ordered"%ordered
		elif owned:status="Owned"
		elif ordered:status="Ordered"
		elif k=="driver" and g.d.books.paid==0:detail="After first return"
		elif needs and k==tester:detail="For "+held.name
		if qty:detail="In cart  ×  %d"%qty
		var item:=Sheet.list_action(ui,Supply.title(k),browse.bind(k),43,qty>0 or (needs and k==tester))
		Sheet.select_label(ui,item,status,detail,qty>0 or (needs and k==tester))
		if k==focus_item:item.grab_focus()
	if section==1:
		ui.slim("Borrow for one job    ·    "+g.cash(Supply.RENTAL)+" at pickup",loans)
	elif section==2:
		if g.d.gear.has("driver"):ui.slim("Equip "+("manual" if g.d.powered else "electric")+" driver",swap)
		Sheet.text_row(ui,"Equipped driver","Electric" if g.d.powered else "Manual")
	var has_orders:bool=not g.d.orders.is_empty() or not Supply.manifest(g.d).is_empty()
	if cart:
		var qty_label:="1 item" if count()==1 else "%d items"%count()
		ui.action("Review cart   ·   "+qty_label+"    ·    "+g.cash(Supply.subtotal(cart)),review)
	elif not has_orders:ui.line("Select an item for details and ordering.",15)
	if has_orders:
		var nav=ui.row()
		ui.small_button(nav,"View deliveries",orders)
		Sheet.quiet(ui,ui.small_button(nav,"Hang up",g.navigate(g.walk)))
	else:Sheet.back(g,"Hang up")

func choose(idx:int):
	if idx==section:return
	g.cues.play("catalog")
	section=idx
	shelves()

func browse(k:String):
	g.cues.play("review")
	_page(Supply.title(k),"product",493)
	g.back=shelves.bind(k)
	ui.line(Supply.use(k).trim_suffix(".")+".",18,ui.INK)
	Sheet.space(ui)
	Sheet.cash(ui,"Unit price",Supply.cost(k),true)
	if k in Catalog.ITEMS:Sheet.text_row(ui,"In your caddy","%d / %d"%[g.d.stock[k],Catalog.CAP[k]])
	var planned:=Supply.planned(g.d,k)
	if planned:Sheet.text_row(ui,"Already ordered",str(planned))
	if cart.has(k):Sheet.text_row(ui,"In your cart",str(cart[k]))
	ui.rule()
	if k=="driver" and g.d.books.paid==0:
		ui.line("Collect your first repair payment to unlock this driver.",16,ui.RUST,ui.medium)
	elif g.d.gear.has(k):
		ui.line("Already in your workshop.",16,ui.GREEN,ui.medium)
		if k=="driver":ui.action("Equip "+("manual" if g.d.powered else "electric")+" driver",swap)
	else:
		var space:=Supply.capacity(g.d,k)-int(cart.get(k,0))
		if space>0:
			var ticket_total:int=Supply.subtotal(cart)+Supply.cost(k)
			if ticket_total>g.d.cents:
				ui.line("You’d need "+g.cash(ticket_total-g.d.cents)+" more for this cart.",16,ui.RUST)
			else:Sheet.cash(ui,"After this cart, before delivery",g.d.cents-ticket_total)
			ui.action("Add to cart    ·    "+g.cash(Supply.cost(k)),add.bind(k))
		elif k in Catalog.ITEMS:ui.line("No more space in the caddy after your orders.",16,ui.RUST)
		else:ui.line("In your cart." if cart.has(k) else "Already on the way.",16,ui.GREEN)
		if k in Catalog.TESTER_NAME:ui.slim("Look at loaners    ·    "+g.cash(Supply.RENTAL)+" per job",loans)
	if cart:ui.slim("Review cart",review)
	Sheet.back(g,"Back to Kit")

func add(k:String):
	if g.mode!="product":return
	if Supply.capacity(g.d,k)<=int(cart.get(k,0)):
		ui.toast("No space for another one.",false)
		return
	cart[k]=int(cart.get(k,0))+1
	g.cues.play("cart_add")
	shelves(k)

func subtract(k:String):
	if not cart.has(k):return
	cart[k]-=1
	if cart[k]==0:cart.erase(k)
	g.cues.play("cart_remove")
	if cart:review(false)
	else:shelves(k)

func _basket()->VBoxContainer:
	if cart.size()<=4:return ui.body
	# Scrolling applies only to the long item list. The charge, delivery
	# choice and cancellation never move out of sight.
	var list:=ScrollContainer.new()
	list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list.follow_focus=true
	list.custom_minimum_size.y=162.
	ui.body.add_child(list)
	for key in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
		var bar=ui.scroll.get_v_scroll_bar().get_theme_stylebox(key)
		list.get_v_scroll_bar().add_theme_stylebox_override(key,bar)
	return Sheet.stack(list,2)

func review(audible:=true):
	if audible:g.cues.play("review")
	_page("Check your order","checkout",539)
	var contents:=_basket()
	for k in cart:
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		contents.add_child(row)
		ui.text_block(row,"%d  ×  %s"%[cart[k],Supply.title(k)],16,ui.INK,ui.medium)
		ui.label(row,g.cash(cart[k]*Supply.cost(k)),16,ui.INK,ui.mono)
		var remove:Button=ui.small_button(row,"Remove one" if cart[k]>1 else "Remove",subtract.bind(k))
		remove.size_flags_horizontal=Control.SIZE_SHRINK_END
		remove.custom_minimum_size.x=110.
	ui.rule()
	var tabs=ui.row()
	Sheet.tab(ui,tabs,"Tomorrow    ·    Free",choose_time.bind(false),not rush)
	Sheet.tab(ui,tabs,"Rush now    ·    "+g.cash(Supply.RUSH),choose_time.bind(true),rush)
	var total:int=Supply.subtotal(cart)+(Supply.RUSH if rush else 0)
	var remaining:int=g.d.cents-total
	Sheet.cash(ui,"Pay today",total,true)
	if remaining>=0:
		Sheet.cash(ui,"Cash left after payment",remaining)
		Sheet.reserve(g,remaining)
	else:Sheet.text_row(ui,"Still needed to buy",g.cash(-remaining),false,true)
	var error:=Supply.check(g.d,cart,rush)
	if error:ui.line(error,16,ui.RUST,ui.medium)
	else:
		ui.line("Collect the box by drop-off "+("when Kit arrives." if rush else "tomorrow morning."),16)
		if cart.has("driver"):ui.line("Your manual driver stays equipped until you switch.",15,ui.SUB)
	var buy_button:Button=ui.action("Buy for "+g.cash(total),buy,true,not error)
	if error:buy_button.focus_mode=Control.FOCUS_NONE
	Sheet.back(g,"Keep shopping")

func choose_time(now:bool):
	if rush==now:return
	rush=now
	review()

func buy():
	if g.mode!="checkout" or not cart:return
	var driver:=cart.has("driver")
	var err:String=shop.order(cart,rush)
	if not err:
		cart.clear()
		g.say("Kit",6)
	g.commit(err,g.walk,"Kit’s bringing your order over." if rush else "Paid. Kit will stop by tomorrow morning.","driver_order" if driver else "supply")

func review_kit(terms:Dictionary):
	var held:Dictionary=shop.job(g.d.carried)
	if not held:return
	g.cues.play("review")
	_page("Rush the missing parts","emergency")
	ui.line(g.number(held)+"    ·    "+Catalog.MODEL[held.kind],17,ui.INK,ui.medium)
	for key in terms.items:
		var amount:int=terms.buy.get(key,0)*Supply.cost(key)
		Sheet.text_row(ui,Supply.title(key),g.cash(amount) if amount else "Already paid")
	Sheet.cash(ui,"Rush delivery",Supply.RUSH)
	ui.rule()
	Sheet.cash(ui,"Pay now",0 if terms.credit else terms.total,true)
	if terms.credit:
		var prior:int=terms.get("prior",0)
		if prior:Sheet.cash(ui,"Already on your tab",prior)
		Sheet.cash(ui,"Total owed to Kit",terms.total+prior,true)
		Sheet.dialogue(ui,"Kit","I’ll set those parts aside for bay %02d. I’ll take what I can from your next return. No interest."%held.bay)
	else:
		Sheet.reserve(g,g.d.cents-terms.total)
		ui.line("Kit will move the parts you’ve paid for out of tomorrow’s order.")
	ui.action("Put it on my tab" if terms.credit else "Pay and rush",rush_kit.bind(terms))
	Sheet.back(g,"Back to Kit")

func rush_kit(terms:Dictionary):
	if g.mode!="emergency":return
	var err:String=shop.emergency_order(terms)
	if not err:
		for key in terms.items:cart.erase(key)
	g.commit(err,g.walk,"Kit’s bringing the missing parts to drop-off.","agreement" if terms.credit else "supply")

func loans():
	g.cues.play("directory")
	_page("Borrow a tester","loans",531)
	var complete:=Catalog.TESTER_NAME.keys().all(func(k):return g.d.gear.has(k))
	var offer:String="Pick a ticket. I’ll bring the tester right over. You pay "+g.cash(Supply.RENTAL)+" out of that repair."
	if complete:offer="You own all five testers. Want to try one of my reference units? I’ll take "+g.cash(Supply.RENTAL)+" from that ticket at pickup."
	Sheet.dialogue(ui,"Kit",offer)
	var choices:=0
	for j in g.d.jobs:
		var test:String=Catalog.TESTER[j.kind]
		var reference:=Supply.reference_available(g.d,j)
		if (g.d.gear.has(test) and not reference) or Supply.manifest(g.d).has(test) or j.loan:continue
		choices+=1
		var held:bool=j.id==g.d.carried
		var b:=Sheet.list_action(ui,g.number(j)+"    ·    "+Catalog.MODEL[j.kind],loan_confirm.bind(j.id),48,held)
		Sheet.select_label(ui,b,Supply.title(test),"",held)
		if held:b.grab_focus()
	if not choices:
		ui.line("Choose a new job before you record any readings." if complete else "Every current repair has a tester or a parcel on the way.")
	Sheet.back(g,"Back to Kit")

func loan_confirm(id:int):
	var j:Dictionary=shop.job(id)
	if not j:return
	_page(Supply.title(Catalog.TESTER[j.kind]),"loans",485)
	g.back=loans
	Sheet.product(ui,j.kind,g.number(j),Catalog.MODEL[j.kind]+"    ·    One repair only")
	var reference:=Supply.reference_available(g.d,j)
	if reference:
		ui.line("You own this tester. You can use yours for free or hire Kit’s reference unit for this ticket only.",16,ui.INK)
	elif Supply.planned(g.d,Catalog.TESTER[j.kind]):ui.line("Your own tester arrives tomorrow. This loan covers today’s job.",16,ui.RUST)
	ui.rule()
	Sheet.cash(ui,"Pay now",0)
	Sheet.cash(ui,"Deduct at pickup",Supply.RENTAL,true)
	ui.line("Collect this tester at the parcel table before you begin.")
	if reference:
		ui.action("Keep using mine for free",g.navigate(g.walk))
		ui.slim("Borrow reference   ·   "+g.cash(Supply.RENTAL),borrow.bind(id,true))
	else:ui.action("Borrow for "+j.name,borrow.bind(id,false))
	Sheet.back(g,"Back")

func borrow(id:int,reference:=false):
	g.commit(shop.rent_tester(id,reference),g.walk,"Kit’s bringing the loaner to drop-off.","agreement")

func manifest(ready:bool):
	var pack:=Supply.manifest(g.d,ready)
	for k in pack:
		if str(k).begins_with("loan:"):
			var j:Dictionary=shop.job(str(k).get_slice(":",1).to_int())
			Sheet.text_row(ui,Supply.title(Catalog.TESTER[j.kind]),"Loan  ·  "+g.number(j))
		else:Sheet.text_row(ui,Supply.title(k),"×  %d"%pack[k])

func orders():
	_page("Your deliveries","phone",495)
	if Supply.manifest(g.d):
		ui.line("Today",18,ui.INK,ui.medium)
		manifest(true)
	if Supply.manifest(g.d,false):
		ui.line("Tomorrow morning",18,ui.INK,ui.medium)
		manifest(false)
	ui.action("Back to Kit",g.navigate(shelves))

func delivery():
	if not Supply.manifest(g.d):ui.toast("Nothing waiting for you.");return
	if not g.garage.delivery_ready():
		ui.toast("Kit is pulling up. The parcel will be here in a moment.")
		return
	g.cues.play("knock")
	g.page("Pine Street Parts   ·   Delivery","A box from Kit",g.counter._side("Kit",1),478)
	g.mode="delivery"
	g.say("Kit",g.speech_id("Kit",1),"parcel")
	Sheet.dialogue(ui,"Kit",g.speech("Kit",1))
	ui.rule()
	manifest(true)
	ui.action("Collect the order",collect)
	Sheet.back(g)

func collect():
	if g.mode!="delivery":return
	var contains_driver:=Supply.manifest(g.d).has("driver")
	var err:String=shop.collect()
	g.commit(err,driver_choice if contains_driver else g.walk,"","parcel")
	if not err:
		g.heard.erase("parcel")
		g.say("Kit",g.speech_id("Kit",2))
		ui.toast("Kit    ·    "+g.speech("Kit",2))

func driver_choice():
	g.page("Toolbox   ·   Delivered","Electric screwdriver",1,464)
	ui.line("Place it on a screw and the motor does the turning. You can switch back at the yellow phone.")
	ui.action("Equip the electric driver",swap)
	Sheet.back(g,"Keep using the manual driver")

func swap():
	if g.mode not in ["phone","product","panel"]:return
	var now:bool=not g.d.powered
	g.commit(shop.equip_driver(now),g.walk,"Electric driver equipped." if now else "Manual driver equipped.","swap")
