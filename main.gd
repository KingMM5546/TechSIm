extends Node

const Shop = preload("res://shop/shop.gd")
const Garage = preload("res://garage/garage.gd")
const Finishes = preload("res://garage/finishes.gd")
const Bench = preload("res://bench/bench.gd")
const UI = preload("res://ui/interface.gd")
const Cues = preload("res://audio/cues.gd")
const STATIONS = {"intake":"Drop-off","pickup":"Pickup","shelf":"Device shelf",
	"bench":"Workbench","sofa":"Couch","phone":"Supply phone"}
const LINES = {
	"Maya":"I dropped this yesterday. It won’t even turn on. Can you take a look?",
	"Eli":"The power light went dark after a fall. Could you check it out?"
}

var shop := Shop.new()
var garage := Garage.new()
var ui := UI.new()
var cues := Cues.new()
var bench
var tester
var drawer_open := -1
var d:Dictionary
var mode := "title"
var started := false
var save_exists := false
var save_error := ""
var back:Callable
var save_timer := 0.0
var base_speed:float
var speed := 1.0
var config := ConfigFile.new()
var active_window := true

func _ready():
	add_child(garage)
	Finishes.apply(garage._materials)
	add_child(ui)
	add_child(cues)
	base_speed = garage.sensitivity
	if OS.has_feature("editor") and "--fixture" in OS.get_cmdline_user_args():
		shop.save_path = "user://m01_test.save"
	else:
		config.load("user://preferences.cfg")
		cues.muted = config.get_value("play","muted",false)
		speed = config.get_value("play","speed",1.0)
	garage.sensitivity = base_speed * speed
	save_exists = FileAccess.file_exists(shop.save_path)
	if save_exists:
		save_error = shop.load_game()
	if not save_exists or save_error:
		shop.begin(false,Bench.new_layout())
	d = shop.data
	sync_world()
	title_page()
	print("TechSim M01 • start screen ready • ",Engine.get_version_info().string)

func _exit_tree():
	if is_instance_valid(garage) and not garage.is_inside_tree():
		garage.free()

func _notification(what):
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and started:
		persist()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		active_window = false
		if mode == "walk":
			pause_page()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		active_window = true

func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_J:
			if mode=="bench" and not bench.drag and not tester.pressed:
				work_order()
			elif mode=="order":
				return_to_bench()
			else:
				return
		KEY_M:
			toggle_mute()
		KEY_ESCAPE:
			if mode == "bench":
				return
			if mode == "walk":
				pause_page()
			elif back.is_valid():
				back.call()
		KEY_E:
			if mode != "walk":
				return
			interact(garage.station())
		_:
			return
	get_viewport().set_input_as_handled()

func _process(delta):
	if mode not in ["walk","bench"] or not active_window:
		return
	var waiting:int = d.pickups.size()
	var closed := shop.closed()
	shop.tick(delta)
	save_timer += delta
	if waiting != d.pickups.size() or shop.closed() != closed:
		if waiting != d.pickups.size():
			ui.toast("Pickup   /   %s returned with #%03d" % [d.pickups.back().name,d.pickups.back().id])
			cues.play("select")
		else:
			ui.toast("Drop-off closed. Finish accepted tickets or sleep on the couch.")
		sync_world()
		persist()
	elif save_timer >= 15.0:
		persist()
	update_hud()

func persist():
	save_timer = 0.0
	save_error = shop.save_game()
	if save_error:
		ui.toast(save_error,false)
	else:
		save_exists = true

func sync_world():
	if not garage.is_inside_tree():
		return
	var bays := ["","","","",""]
	for j in d.jobs:
		if not (j.paid or j.tray or j.id == d.carried):
			bays[j.bay-1] = "#%03d %s" % [j.id,"READY" if j.ready else j.name]
	garage.sync({"queue":d.queue.duplicate(),"pickups":d.pickups.duplicate(true),
		"day":d.day,"bays":bays,"closed":shop.closed()})

func toggle_mute():
	cues.muted = not cues.muted
	settings()
	if mode in ["walk","bench"]:
		ui.toast("Sound off" if cues.muted else "Sound on")
	elif mode == "pause":
		pause_page()
	else:
		ui.toast("Sound off" if cues.muted else "Sound on")

func settings():
	if shop.save_path != "user://shift_v1.save":
		return
	config.set_value("play","muted",cues.muted)
	config.set_value("play","speed",speed)
	config.save("user://preferences.cfg")

func change_speed():
	speed = 0.65 if speed > 1.2 else (1.0 if speed < 1.0 else 1.4)
	garage.sensitivity = base_speed * speed
	settings()
	pause_page()

func cash(cents:int)->String:
	return ("−" if cents < 0 else "") + "$%.2f" % (absf(cents) / 100.0)

func number(j:Dictionary)->String:
	return "#%03d  %s" % [j.id,j.name]

func page(label:String,heading:String,side:=1,width:=450):
	mode = "panel"
	garage.set_active(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.page(label,heading,side,width)
	back = walk

func cancel_button():
	ui.action("Back to garage",walk,false)

func title_page():
	page("Garage  01    /    Neighborhood repairs","TechSim",-1,450)
	mode = "title"
	back = Callable()
	ui.line("Two customers. Two dead controllers. Bring them back to life and earn your first powered driver.",19)
	ui.rule()
	if save_exists and save_error.is_empty():
		ui.action("Resume   •   Day %d   /   %s   /   %s" % [d.day,"Tech" if d.tech else "Cozy",cash(d.cents)],walk)
	elif save_error:
		ui.line(save_error,16,ui.RUST)
	ui.action("Start Cozy",new_shift.bind(false))
	ui.line("Guided repairs, click to sort screws, no closing time.",16)
	ui.action("Start Tech",new_shift.bind(true),false)
	ui.line("Manual screw and plug handling. The shop takes drop-offs from 9 AM to 5 PM.",16)
	ui.rule()
	ui.line("WASD  Walk     Mouse  Look     E  Use     Esc  Menu",15,ui.INK,ui.heavy)
	ui.action("Quit",quit_game,false)

func quit_game():
	if started:
		persist()
		if save_error:
			return
	cues.muted = true
	get_tree().quit()

func new_shift(tech:bool):
	if not save_exists:
		start(tech)
		return
	page("New shift","Replace this save?",0)
	ui.line("Starting %s resets the saved tickets, tool layout, equipment and cash." % ("Tech" if tech else "Cozy"))
	back = pause_page if started else title_page
	ui.action("Keep current shift",back)
	ui.action("Replace and start",start.bind(tech),false)

func start(tech:bool):
	var reason := shop.begin(tech,Bench.new_layout())
	if reason:
		ui.toast(reason,false)
		return
	d = shop.data
	if started:
		remove_child(garage)
		garage.queue_free()
		garage = Garage.new()
		add_child(garage)
		Finishes.apply(garage._materials)
		garage.sensitivity = base_speed * speed
	walk()
	persist()

func walk():
	mode = "walk"
	started = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sync_world()
	garage.set_active(true)
	ui.show_hud(false)
	update_hud()

func pause_page():
	page("Day %d    /    %s    /    %s" % [d.day,shop.clock_text(),cash(d.cents)],"Shift paused",0,488)
	mode = "pause"
	persist()
	ui.line("Walk with WASD and look with the mouse. Face a station and press E. At the bench, press Esc to back out one view at a time.")
	ui.action("Continue",walk)
	ui.action("Sound     •     %s    [ M ]" % ("Off" if cues.muted else "On"),toggle_mute,false)
	ui.action("Mouse speed     •     %d%%" % roundi(speed * 100),change_speed,false)
	if d.last:
		ui.action("Last Shop Slip",slip.bind(d.last,true,pause_page),false)
	ui.rule()
	ui.action("New Cozy shift",new_shift.bind(false),false)
	ui.action("New Tech shift",new_shift.bind(true),false)
	ui.action("Save and quit",quit_game,false)

func tray_count()->int:
	return d.jobs.filter(func(j): return j.tray).size()

func goal()->Array:
	var held := shop.job(d.carried)
	var next := {} if d.pickups.is_empty() else Dictionary(d.pickups[0])
	if held:
		if held.ready and next and held.id == next.id:
			return ["pickup","Match " + number(held)]
		if held.repair.tested:
			return ["shelf","Store " + number(held) + (" and notify the owner" if not held.ready else " until pickup")]
		return ["bench","Repair " + number(held)]
	if next:
		return ["shelf","Retrieve " + number(next) + " for pickup"]
	if d.queue:
		return ["intake","Meet %s at drop-off" % d.queue[0]]
	if tray_count():
		return ["shelf","Store the drop-off tray"]
	if d.jobs.size()==2 and d.jobs.all(func(j): return j.paid):
		return ["","Both tickets settled   /   Esc for a new shift"]
	if d.ordered:
		return ["sofa","Sleep for morning delivery"]
	if d.last and not d.powered and d.cents >= Shop.DRIVER_PRICE:
		return ["phone","Order a powered driver"]
	var eta := INF
	for j in d.jobs:
		if j.paid:
			continue
		if not j.ready:
			return ["shelf","Take " + number(j) + " to the bench"]
		eta = minf(eta,j.arrival-d.elapsed)
	if is_finite(eta):
		return ["shelf","Owner returning in %d s" % ceili(eta)]
	if d.jobs.size() < 2:
		return ["sofa","Sleep to reopen drop-off"]
	return ["","Both tickets settled   /   Esc for a new shift"]

func update_hud():
	var held := shop.job(d.carried)
	var identity := number(held) if held else "Tray  %d     /     %s" % [tray_count(),"Power driver" if d.powered else "Manual driver"]
	var timing := "Closed" if shop.closed() else shop.clock_text()
	ui.fit(ui.title,"%s    /    Day %d    /    %s" % ["TECH" if d.tech else "COZY",d.day,timing])
	ui.fit(ui.middle,"%s     •     Pickup  %d%s" % [identity,d.pickups.size(),"   #%03d" % d.pickups[0].id if d.pickups else ""],17)
	ui.fit(ui.right,"Drop-off  %d     /     %s     /     %d REP" % [d.queue.size(),cash(d.cents),d.rep],17)
	if mode == "bench":
		var info:Dictionary = bench.hud()
		var drawer:int = bench.drawer if bench.view=="drawer" else -1
		if drawer != drawer_open:
			cues.play("drawer")
			drawer_open = drawer
		var prompt:String = tester.guide()
		if prompt: info.hint = prompt
		var score := ""
		if held.repair.tested:
			score = "    /    %d%% provisional" % shop.receipt(d.carried).score
		ui.fit(ui.task,info.hint + score,19)
		ui.fit(ui.legend,info.controls + "     J   Job sheet",16)
		ui.fit(ui.hover,"%s    /    %s    /    %s" % [info.view,info.tool,info.hover if info.hover else "Esc   Back"],16)
		return
	var target := goal()
	var here := garage.station()
	var where := "SHIFT COMPLETE"
	if target[0]:
		where = STATIONS[target[0]].to_upper() + "    /    " + garage.guidance(target[0])
	ui.fit(ui.destination,where + "\n" + target[1])
	ui.fit(ui.prompt,("E     " + STATIONS[here] if here else "WASD   Walk     /     Mouse   Look") + "\nM   Sound     /     Esc   Menu")

func interact(place:String):
	match place:
		"intake": intake()
		"pickup": pickup()
		"shelf": shelf()
		"phone": phone()
		"sofa": sofa()
		"bench": open_bench()
		_: ui.toast("Move closer and face a station.",false)

func commit(error:String,after:Callable,message:="",cue:="select"):
	if error:
		ui.toast(error,false)
		cues.play("error")
		return
	sync_world()
	cues.play(cue)
	after.call()
	if message:
		ui.toast(message)
	persist()

func intake():
	page("Counter    /    Drop-off","Intake closed" if shop.closed() else ("No more walk-ins" if not d.queue else d.queue[0]))
	if d.queue:
		ui.line("“%s”" % LINES[d.queue[0]],20,ui.INK)
		ui.rule()
		ui.pair("Wireless controller   /   No power","$35.00")
		ui.line("Notify by 5 PM today. Late work costs 5 reputation." if d.tech else "No clock today. Notify before sleep to avoid losing 5 reputation.")
		ui.line("A Perfect repair earns an extra $8.75.",17,ui.GREEN,ui.heavy)
		ui.action("Issue ticket   #%03d" % (d.jobs.size()+1),issue)
	else:
		ui.line("The counter reopens tomorrow at 9 AM." if shop.closed() and d.jobs.size()<2 else "Use the shelf to manage your two jobs.")
	cancel_button()

func issue():
	commit(shop.accept(Bench.new_repair()),walk,"Ticket issued. Take the next order or store the tray at the device shelf.")

func shelf():
	page("Storage    /    Five bays","Device shelf")
	var held := shop.job(d.carried)
	if tray_count():
		ui.action("Store drop-off tray   ×   %d" % tray_count(),batch)
	if held:
		ui.line("In hand    /    " + number(held),18,ui.INK,ui.heavy)
		if held.repair.tested:
			ui.action("Preview Shop Slip",slip.bind(shop.receipt(held.id),false,shelf),false)
		ui.action("Store and notify owner" if held.repair.tested and not held.ready else "Store device and loose parts",store_device)
	ui.rule()
	for bay in range(1,6):
		var j := shop.job(bay)
		if not j or j.paid or j.tray or j.id == d.carried:
			ui.pair("Bay  %02d" % bay,"Empty")
			continue
		var status := "Pickup" if j.arrived and j.ready else ("Ready" if j.ready else ("New" if j.repair.stage == "diagnose" else "In progress"))
		ui.action("%02d    /    %s    /    %s" % [bay,number(j),status],take.bind(j.id),true,not held)
	ui.rule()
	ui.line("Choose a ticket to carry one controller. Loose parts travel with it.",16)
	cancel_button()

func batch():
	commit(shop.batch(),shelf)

func take(id:int):
	commit(shop.take(id),walk)

func store_device():
	var j := shop.job(d.carried)
	var notify:bool = j.repair.tested and not j.ready
	commit(shop.store_device(),walk,"Owner notified. Watch the pickup line." if notify else "Device stored with its parts.")

func pickup():
	if not d.pickups:
		page("Counter    /    Pickup","No claims waiting",-1)
		ui.line("Store a tested controller on the shelf to notify its owner. They’ll return in 10–30 seconds of play. Close this panel to let time pass.")
	else:
		var first := shop.job(d.pickups[0].id)
		page("Counter    /    Pickup",number(first),-1)
		var held := shop.job(d.carried)
		ui.pair("In hand",number(held) if held else "Empty")
		if not first.ready:
			ui.line("Rework is still open. Retest, then store this controller again.")
		elif held != first:
			ui.line("Retrieve the matching ticket from the device shelf.")
		else:
			var receipt := shop.receipt(first.id)
			ui.pair(receipt.grade," %d%%" % receipt.score)
			ui.pair("Amount due",cash(receipt.total),true)
			ui.line("Handing the device back locks the score and payment.")
			ui.action("Match claim and collect",pay)
	cancel_button()

func pay():
	commit(shop.pay(),func(): slip(d.last,true,walk),"","paid")

func slip(r:Dictionary,paid:bool,return_to:Callable):
	page("Shop Slip    /    %s    /    %s" % [number(r),"Paid" if paid else "Preview"],"Wireless controller",0,490)
	back = return_to
	ui.pair(r.grade,"%d%%" % r.score,true)
	ui.rule()
	ui.pair("Battery connection","%d / 40" % r.connection)
	ui.pair("Reassembly","%d / 30" % r.reassembly)
	ui.pair("Cable care" if r.routed else "Cable left outside guide","%d / 20" % r.care)
	var missing := []
	if not r.checked: missing.append("inputs")
	if not r.led: missing.append("light")
	ui.pair("Verification" if not missing else "Missed " + " and ".join(missing),"%d / 10" % r.verification)
	ui.rule()
	ui.pair("Agreed fee",cash(Shop.QUOTE))
	ui.pair("Quality adjustment",cash(r.adjustment))
	ui.pair("Deadline","Late   −5 REP" if r.late else "On time")
	ui.pair("Tip",cash(r.tip))
	ui.rule()
	ui.pair("Payment settled" if paid else "Projected total",cash(r.total),true)
	ui.line("“%s”" % r.response if paid else "Reopen and retest before pickup to improve this score.",16)
	ui.action("Back",return_to)

func phone():
	page("Yellow line    /    Workshop supply","Powered driver")
	ui.line("One action per screw instead of two. The new motor fits your existing driver.")
	ui.pair("Balance",cash(d.cents),true)
	if d.powered or d.ordered:
		ui.line("Installed and ready to use." if d.powered else "Paid. Arrives when you sleep on the couch.",18,ui.GREEN,ui.heavy)
	else:
		ui.pair("Driver","$25.00")
		ui.pair("Rush delivery","+ $5.00")
		ui.action("Order for tomorrow   /   $25.00",buy.bind(false),true,d.cents>=2500)
		ui.action("Order now   /   $30.00",buy.bind(true),false,d.cents>=3000)
		if d.cents < 2500:
			ui.line("Collect payment at pickup to fund this upgrade.",16,ui.RUST)
	cancel_button()

func buy(rush:bool):
	commit(shop.buy(rush),walk,"Powered driver installed." if rush else "Paid. Sleep on the couch for morning delivery.")

func sofa():
	page("Rest corner    /    Day %d" % d.day,"Turn in for the night?")
	ui.line("Tickets, parts and your personal drawer layout stay here. Owners you notified today will be waiting in the morning.")
	if d.jobs.any(func(j): return not j.ready):
		ui.line("Unfinished tickets will be late tomorrow. Each costs 5 reputation at pickup.",16,ui.RUST)
	if d.ordered:
		ui.line("Morning delivery    /    Powered driver",17,ui.GREEN,ui.heavy)
	ui.action("Sleep until 9 AM",sleep)
	cancel_button()

func sleep():
	var delivery:bool = d.ordered
	commit(shop.sleep_night(),walk,"Powered driver installed." if delivery else "Good morning. Your saved work is here.")

func open_bench():
	if not d.carried:
		ui.toast("Collect a controller from the device shelf first.",false)
		return
	mode = "bench"
	garage.set_active(false)
	remove_child(garage)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_hud(true)
	bench = Bench.new()
	add_child(bench)
	bench.changed.connect(bench_changed)
	bench.feedback.connect(bench_feedback)
	bench.leave.connect(close_bench)
	bench.start(shop.job(d.carried).repair,d.layout,d.tech,d.powered)
	drawer_open = -1
	tester = preload("res://ui/input_tester.gd").new()
	tester.attach(ui,bench)
	update_hud()

func work_order():
	var j := shop.job(d.carried)
	var r:Dictionary = j.repair
	mode = "order"
	back = return_to_bench
	bench.set_process_unhandled_input(false)
	bench.pointer.hide()
	tester.set_process_input(false)
	tester.set_process(false)
	tester.hide()
	ui.page("Service record    /    " + number(j),"ARC R1    /    Wireless",1,486)
	ui.line("“%s”" % LINES[j.name],16)
	ui.pair("Quote   /   " + ("Due 5 PM" if d.tech else "Due before sleep") + "   /   Day %d" % j.day,"$35.00")
	ui.rule()
	ui.pair("Initial power test","No response" if r.stage!="diagnose" else "Pending")
	ui.pair("Rear housing","Off" if r.stage=="inside" else "On")
	ui.line("PH00    /    Original positions, viewed from rear",16,ui.INK,ui.heavy)
	var positions := ["Upper left","Upper right","Lower left","Lower right"]
	for index in 4:
		ui.pair("%d    %s" % [index+1,positions[index]],["In tray","Partway","Seated"][r.turns[index]])
	ui.rule()
	ui.pair("Battery lead","Routed" if r.routed else ("Seated, loose" if r.connected else ("Unplugged" if r.stage=="inside" else "Inspect")))
	ui.pair("Power   /   Input and lamp checks",("Pass" if r.tested else "Pending")+"   /   %d of 5" % r.checks.size())
	if r.tested:
		var estimate := shop.receipt(j.id)
		ui.pair("Provisional   /   %d%%" % estimate.score,cash(estimate.total),true)
	else:
		ui.line("After the power test, check both sticks, the D-pad, face buttons and status light.",15)
	ui.action("Return to bench    [ J ]",return_to_bench)

func return_to_bench():
	ui.show_hud(true)
	mode = "bench"
	bench.set_process_unhandled_input(true)
	bench.pointer.show()
	tester.set_process_input(true)
	tester.set_process(true)
	update_hud()

func bench_changed():
	var repair:Dictionary = shop.job(d.carried).repair
	if not repair.tested:
		repair.erase("samples")
	var error := shop.commit_repair()
	if error:
		ui.toast(error,false)
	else:
		persist()

func bench_feedback(message:String,success:bool):
	ui.toast(message,success)
	if not success:
		cues.play("error")
	elif "Plug seated" in message:
		cues.play("seated")
	elif "drawer" in message.to_lower():
		cues.play("drawer")
	else:
		cues.play("select")

func close_bench():
	if mode != "bench":
		return
	ui.remove_child(tester)
	tester.queue_free()
	remove_child(bench)
	bench.queue_free()
	bench = null
	add_child(garage)
	walk()
	bench_changed()
