extends Node
## The game owns scene transitions and input focus. Season owns every change
## to tickets, orders, time, money and the lease.
const Firm=preload("res://campaign/firm.gd")
const Line=preload("res://campaign/line.gd")
const Transfer=preload("res://service/transfer.gd")
const Shop = preload("res://shop/season.gd")
const Garage = preload("res://garage/garage.gd")
const Bench = preload("res://bench/bench.gd")
const UI = preload("res://ui/interface.gd")
const Cues = preload("res://audio/cues.gd")
const Catalog = preload("res://shop/catalog.gd")
const Lines = preload("res://audio/dialogue.gd")
const Route = preload("res://shop/route.gd")
const Supply = preload("res://shop/supply.gd")
const Bindings = preload("res://ui/bindings.gd")
const DiagnosisSpot=preload("res://bench/spot.gd")
const Growth=preload("res://shop/workshop.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const STATIONS := {"door":"Garage switch","intake":"Drop-off","pickup":"Pickup",
	"shelf":"Device shelf","bench":"Workbench","sofa":"Couch","phone":"Supply phone",
	"delivery":"Kit’s delivery","rent":"Rosa","coffee":"Coffee bar","radio":"Pine FM",
	"upgrades":"Upgrades","club":"Fix Club","career":"Career & travel",
	"specialist":"Specialist bench","automation":"Production line",
	"biscuits":"Rosa’s dog biscuits","lab_photo":"Photo of Pine & Third","sky_map":"Observatory print"}
const TOOL_KEYS := {"driver":KEY_1,"pick":KEY_2,"tweezers":KEY_3,"meter":KEY_4,"hand":KEY_SPACE}
var display_options:=preload("res://ui/video.gd").new()
var career:=preload("res://ui/career.gd").new()
var specialist
var specialist_departing:=false
var production_percent:=-1
var desk:=preload("res://ui/workshop.gd").new()
var counter:=preload("res://ui/front_desk.gd").new()
var parts:=preload("res://ui/pine_street.gd").new()
var house:=preload("res://ui/house.gd").new()
var life:=preload("res://ui/garage_life.gd").new()
var letters:=preload("res://ui/letters.gd").new()
var notebook:=preload("res://ui/working_notes.gd").new()
var notes:=preload("res://ui/field_notes.gd").new()
var renovation:=preload("res://ui/renovate.gd").new()
var radio:=preload("res://ui/radio.gd").new()
var photos:=preload("res://ui/photo.gd").new()
var exam:=preload("res://ui/part_exam.gd").new()
var practice:=preload("res://ui/practice.gd").new()
var portfolio:=preload("res://ui/commission_desk.gd").new()
var bond:=preload("res://ui/bonding.gd").new()
var front:=preload("res://ui/after_hours.gd").new()
var dock
var reduced:=false
var coach:=true
var read_aloud:=true
var subtitles:=true
var receipts:=preload("res://ui/notifications.gd").new()
var guide_voice:=preload("res://ui/coach.gd").new()
var assist:=false
var bindings:Dictionary={}
var foot:=0.
var last_step:=Vector3.ZERO
var hero:Camera3D
var exiting:=false
var conversation:=""
var claim:=false
var shop := Shop.new()
var garage := Garage.new()
var ui := UI.new()
var cues := Cues.new()
var bench
var d:Dictionary
var mode := "title"
var started := false
var save_exists := false
var save_error := ""
var import_preview:Dictionary={}
var last_magnified:=false
var back:Callable
var save_timer := 0.0
var base_speed:float
var speed := 1.0
var config:=preload("res://service/settings.gd").new()
var active_window := true
var minute := -2
var heard_track := -1
var machine_meter:=-1
var fixture:=false
var press:=""
var approach_time:=0.
var voice_label:Label
var beat_left:=0.
var bell_cooldown:=0.
var has_intro:=false
var heard:={}
var exit_return:Callable

func _ready():
	get_tree().auto_accept_quit=false
	fixture=OS.has_feature("editor") and OS.get_cmdline_user_args().has("--fixture")
	add_child(garage)
	add_child(ui)
	add_child(cues)
	base_speed=garage.sensitivity
	if fixture:
		shop.save_path="user://build2_test.save"
	else:
		config.read()
		cues.configure(config)
		speed=clampf(config.get_value("play","speed",1.0),.35,2.)
		reduced=config.get_value("play","reduced",false)
		assist=config.get_value("play","assist",false)
		coach=config.get_value("play","coach",true)
		read_aloud=config.get_value("play","read_aloud",true)==true
		subtitles=config.get_value("play","subtitles",true)==true
		var previous:Variant=config.get_value("play","keys",{})
		if Bindings.valid(previous): bindings=previous
	shop.open_achievements(fixture)
	guide_voice.attach(self)
	receipts.attach(self)
	for menu in [front,career,desk,counter,parts,house,life,notes,renovation,radio,bond,portfolio,display_options,practice,notebook,letters,exam,photos]: menu.attach(self)
	garage.morning_beat.connect(morning_beat)
	garage.morning_finished.connect(morning_finished)
	garage.delivery_arrived.connect(parcel_ready)
	apply_preferences()
	save_exists=shop.available()
	if save_exists:
		save_error=load_current()
		if not save_error:
			# A valid campaign can be one transaction ahead of the local
			# profile if the app closed between the two disk writes.
			shop.achievements.record_saved_career(shop.data)
			shop.achievements.pop_unlocks()
	elif not fixture:import_preview=Transfer.inspect(Transfer.previous_path())
	if not save_exists or save_error: shop.begin(false,Bench.new_layout(),0,true,true)
	d=shop.data
	title_page()
	# Keep the project name stable for profiles. Give the playable window
	# the same name as the title card once the opening screen has retired.
	if not fixture and DisplayServer.get_name()!="headless":
		get_window().title="TechSim - Neighborhood Repairs (Build 4)"
	if get_tree().root.has_meta("workshop_cache"): get_tree().root.remove_meta("workshop_cache")
	print("TechSim Build 4 • home screen ready • ", Engine.get_version_info().string)

func _exit_tree():
	if is_instance_valid(garage) and not garage.is_inside_tree(): garage.free()

func _notification(what):
	if not is_node_ready() or exiting: return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not fixture:
		active_window=false
		press=""
		if mode=="memory":cues.stop_narration(true)
		if mode=="specialist" and is_instance_valid(specialist):
			specialist.lost_focus()
			_leave_specialist()
		if mode=="photo" and is_instance_valid(photos.screen):photos.screen.cancel()
		if mode=="wavebench" and is_instance_valid(ui.modal):ui.modal.lost_focus()
		if mode=="walk":
			_pause_after_focus.call_deferred()
		elif mode=="bench":
			bench.cancel(true)
			dock.cancel()
			_pause_after_focus.call_deferred()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		active_window=true

func key(code:int) -> String:
	return Bindings.label(bindings,code)

func _input(event:InputEvent):
	if not active_window or exiting: return
	if mode in ["memory","specialist"] and event is InputEventKey and event.keycode==KEY_F3 and event.pressed and not event.echo:
		if mode=="memory":career.read_story()
		elif is_instance_valid(specialist):specialist.replay_guide()
		get_viewport().set_input_as_handled()
		return
	if mode in ["walk","bench","lesson","micro","station","working_notes"] and event is InputEventKey and event.keycode==KEY_F3 and event.pressed and not event.echo:
		guide_voice.replay()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11 and mode not in ["remap","exit"]:
		display_options.toggle()
		get_viewport().set_input_as_handled()
		return
	var physical:int=KEY_NONE
	if event is InputEventKey:
		physical=event.physical_keycode if event.physical_keycode else event.keycode
	var k:=Bindings.logical(bindings,physical)
	# Remapped bench shortcuts may use arrows or Space. While a page is
	# open those keys move focus, step through parts or press a button.
	# The caddy explicitly advertises Space as the empty-hand shortcut.
	var empty_hand:=mode=="caddy" and k==KEY_SPACE and physical==KEY_SPACE
	if not empty_hand and mode in ["caddy","order","examine","lesson"] and Bindings.local_control(mode,physical):
		k=KEY_NONE
	if k==KEY_M and mode!="remap" and not Bindings.mute_event(self,event):
		k=KEY_NONE
	if mode=="specialist":
		if event is InputEventKey and event.pressed and not event.echo and k==KEY_M:
			toggle_mute()
			get_viewport().set_input_as_handled()
		return
	if mode=="wavebench":
		if event is InputEventKey and event.pressed and not event.echo:
			if k==KEY_M:toggle_mute()
			else:ui.modal.key(event.keycode,event.shift_pressed)
			get_viewport().set_input_as_handled()
		return
	if mode=="photo":
		if event is InputEventKey and event.pressed and not event.echo:
			if k==KEY_M:toggle_mute()
			else:photos.screen.key(event.keycode)
			get_viewport().set_input_as_handled()
		return
	if mode in ["walk","bench","pause"] and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F8:
		photos.enter()
		get_viewport().set_input_as_handled()
		return
	if mode=="working_notes" and not (event is InputEventKey and event.keycode==KEY_ESCAPE):
		# Printable keys, including mute, belong to the player's note.
		return
	if mode in ["micro","studio"] and not (event is InputEventKey and k in [KEY_M,KEY_ESCAPE]): return
	if mode=="walk" and life.input(event):
		get_viewport().set_input_as_handled()
		return
	if mode=="bench" and (event is InputEventMouseButton or event is InputEventMouseMotion):
		if not bench.drag: ui.paper.point(event.position)
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not bench.drag and not bench.testing:
			if event.pressed:
				press="" if bench.seam_over(event.position) else ui.paper.over(event.position)
				if press: get_viewport().set_input_as_handled()
			elif press:
				var click:=press
				press=""
				get_viewport().set_input_as_handled()
				if click==ui.paper.over(event.position):
					match click:
						"help": desk.controls()
						"rack": desk.caddy()
						"order": counter.work_order()
						"guide": bench.shortcut(KEY_H)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if mode=="remap":
		desk.remap(physical)
	elif mode=="lesson" and k==KEY_G and notes.open_first_tests():
		get_viewport().set_input_as_handled()
		return
	elif mode=="intro":
		if k in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_E]: garage.skip_morning()
		elif k==KEY_M: toggle_mute()
		else: return
	elif mode=="closing" or mode=="exit": return
	elif k==KEY_M:
		toggle_mute()
	elif k==KEY_ESCAPE:
		if mode=="bench": return
		if mode=="walk":
			cues.play("pause")
			pause_page()
		elif back.is_valid():
			cues.play("back")
			back.call()
		else: return
	elif k==KEY_F4 and mode in ["walk","board","pause","career"] and not event.alt_pressed:
		if mode=="career":career.close()
		else:career.open()
	elif k==KEY_TAB and mode in ["walk","board","pause"]:
		if mode in ["walk","pause"]: desk.board()
		else: cues.play("back"); walk()
	elif k==KEY_E and mode=="walk": interact(garage.station())
	elif k in [KEY_F1,KEY_SLASH] and mode in ["walk","bench","controls","pause"]:
		if mode=="controls": back.call()
		elif mode!="bench" or not (bench.drag or bench.testing): desk.controls()
	elif mode=="caddy" and TOOL_KEYS.values().has(k):
		desk.choose(TOOL_KEYS.find_key(k))
	elif k==KEY_I and mode=="caddy" and exam.allowed():
		exam.enter()
	elif k==KEY_I and mode in ["bench","examine"]:
		if mode=="examine":exam.close()
		elif not (bench.drag or bench.testing):exam.enter()
	elif mode=="examine" and physical in [KEY_LEFT,KEY_RIGHT]:
		exam.step(-1 if physical==KEY_LEFT else 1)
	elif k in [KEY_J,KEY_B] and mode in ["bench","caddy","order"]:
		if mode=="bench":
			if bench.drag or bench.testing: return
			if k==KEY_J: counter.work_order()
			else: desk.caddy()
		else:
			cues.play("back")
			return_to_bench()
	else: return
	get_viewport().set_input_as_handled()

# Godot locks the node hierarchy during focus propagation. Input capture
# is already canceled. Build the pause overlay once UI mutations are safe.
func _pause_after_focus():
	if exiting or not is_inside_tree():return
	if mode=="bench":desk.controls()
	elif mode=="walk":pause_page()

func _process(delta:float):
	cues.pause_focus=not active_window
	receipts.advance(delta)
	guide_voice.advance(delta)
	match mode:
		"walk","intro","closing","approach": cues.scene="walk"
		"radio": cues.scene="walk"
		"title","achievements","play","credits":
			cues.scene="title" if not started else "pause"
		"bench": cues.scene="scope" if bench.view=="scope" else "bench"
		"wavebench","specialist": cues.scene="scope"
		_: cues.scene="pause"
	if not active_window: return
	# The specialist guide is drawn by the 3D bench's own HUD. Give it
	# the same shift pause as the walk and repair controls pages.
	if mode=="specialist" and (specialist_departing or not is_instance_valid(specialist) or specialist.hud.help):
		return
	if mode=="radio": radio.update()
	var magnified:bool=mode=="bench" and is_instance_valid(bench) and bench.view=="scope"
	if magnified and not last_magnified:milestone("scope")
	last_magnified=magnified
	if garage.is_inside_tree() and cues.track!=heard_track:
		sync_world()
	if mode in ["walk","bench","station","specialist"] and d.has("skill") and d.skill.cell:
		var update:=Growth.advance(d,delta)
		if update:
			persist()
			sync_world()
			if mode=="station": renovation.station()
			var ok:=update.begins_with("Bay ")
			cues.play("line_pass" if ok else "error")
			ui.toast(update,ok)
		elif mode=="station": renovation.update()
		if garage.is_inside_tree() and d.skill.cell:
			var progress:=floori(Growth.percent(d))
			if progress!=machine_meter:
				machine_meter=progress
				garage.update_machine(progress,Growth.label(d))
	bell_cooldown=maxf(0.,bell_cooldown-delta)
	if mode=="closing":
		beat_left-=delta
		if beat_left<=0.: house.summary()
		return
	if mode=="approach":
		approach_time+=delta
		if garage._clients.at_counter(conversation,claim) or approach_time>=6.:
			if claim: counter.pickup(true)
			else: counter.intake(true)
		return
	if mode not in ["walk","bench","specialist"]: return
	if practice.active:
		if mode=="bench":
			if not bench.complete():practice.elapsed+=delta
			update_hud()
		return
	if mode=="walk":
		var here:Vector3=garage.body.position
		var travel:=Vector2(here.x-last_step.x,here.z-last_step.z).length()
		if travel<.73: foot+=travel
		if foot>.893:
			foot=fmod(foot,.893)
			cues.play("step")
		last_step=here
		if ui.paper.talk_time>0:
			ui.paper.pin_talk(garage.visitor_point(ui.paper.talk_name),delta)
	shop.tick(delta)
	production(delta)
	if garage.is_inside_tree():
		if shop.clock_minute()!=minute:
			minute=shop.clock_minute()
			garage.set_clock(minute)
		garage._clients.advance_clock(delta)
	save_timer+=delta
	receive_events()
	if save_timer>=25.: persist()
	if mode!="specialist":update_hud()

func production(delta:float):
	if not d.has("career") or not d.career.auto or not d.career.machines or shop.closed():return
	var changed:=Line.step(d,delta)
	if garage.is_inside_tree() and garage.site:
		var progress:=floori(100.*d.career.load)
		if changed or progress!=production_percent:
			production_percent=progress
			garage.line_progress(d.career)
	if not changed:return
	if changed.has("visit"):
		var name_id:String=changed.visit.name
		for i in range(shop.events.size()-1,-1,-1):
			if shop.events[i].type=="visit" and shop.events[i].name==name_id:shop.events.remove_at(i)
		if ui.paper.talk_name==name_id:ui.paper.talk_time=0.
		if mode=="walk":ui.toast("The crew has "+name_id+"’s drop-off.")
	if changed.has("shipped") and mode=="walk" and not ui.note.visible:
		var row:Dictionary=changed.shipped
		ui.toast("Shipped   ·   "+Line.label(row)+"   +"+cash(row.fee-row.cost))
	if changed.has("visit") or changed.has("shipped"):
		sync_world()
		persist()

func speech_id(who:String,slot:int,serial:=0)->int:
	return Lines.choose(d,who,slot,serial)

func speech(who:String,slot:int,serial:=0)->String:
	return Lines.line(who,speech_id(who,slot,serial))

func say(who:String,slot:int,once:=""):
	# A closed and reopened panel does not restart its greeting.
	if once and heard.has(once): return
	if once: heard[once]=true
	var duration:=cues.speak(who,slot)
	if duration>0. and garage.is_inside_tree(): garage.speak(who,duration)

func ring():
	if bell_cooldown<=0.:
		cues.play("bell")
		bell_cooldown=1.25

func parcel_ready():
	if not started or not Supply.manifest(d): return
	ring()
	if mode=="walk":
		say("Kit",speech_id("Kit",1),"parcel")
		ui.paper.speak("Kit",speech("Kit",1))
		ui.toast("Kit left a parcel by drop-off.")

# The walking prompt covers the next drop-off, including its countdown.
# Keep queue details for competing work, pins and unassisted navigation.
func _intake_focus(destination:String)->bool:
	return (destination=="intake" and coach and not ui.pinned
		and d.queue.size()<=1 and d.pickups.is_empty()
		and shop.slots_free()>0 and shop.tray_count()==0)

func _queue_labels()->Array:
	var labels:=[]
	if d.queue: labels.append("%d drop-off%s"%[d.queue.size(),"" if d.queue.size()==1 else "s"])
	if d.pickups: labels.append("%d pickup%s"%[d.pickups.size(),"" if d.pickups.size()==1 else "s"])
	return labels

func receive_events():
	var events:=shop.pop_events()
	if events.is_empty(): return
	var lines:=[]
	for event in events:
		match event.type:
			"visit":
				if mode!="walk" or events.size()!=1 or not _intake_focus(goal()[0]):
					lines.append(event.name+" is at drop-off.")
				if mode=="walk": ui.paper.speak(event.name,speech(event.name,0))
			"pickup":
				lines.append(event.name+" is here for pickup.")
				if mode=="walk": ui.paper.speak(event.name,speech(event.name,1))
			"hours": lines.append("It’s 5 PM. Finish serving the queue, then close up.")
	if lines.size()>1: ui.toast(" and ".join(_queue_labels())+" waiting.")
	elif lines: ui.toast(lines.front())
	if events.front().type!="hours": ring()
	sync_world()
	persist()

func sync_world():
	if not garage.is_inside_tree(): return
	heard_track=cues.track
	var bays:=["","","","",""]
	var tickets:={}
	var serials:={}
	var kinds:={}
	var approaching:=[]
	var drop_eta:=[]
	var ids:=[]
	for v in d.visits:
		kinds[v.name]=v.kind
		if v.at>d.time: drop_eta.append({"name":v.name,"eta":v.at-d.time})
	var jobs:=[]
	for j in d.jobs:
		jobs.append({"id":j.id,"serial":j.serial,"name":j.name,"kind":j.kind})
		if not tickets.has(j.name) or j.arrived or j.arrival>=0:
			kinds[j.name]=j.kind
			tickets[j.name]=j.id
			serials[j.name]=j.serial
		if j.tray: ids.append(j.id)
		if not j.arrived and j.arrival>=0:
			approaching.append({"id":j.id,"name":j.name,"eta":maxf(0,j.arrival-d.time)})
		if not j.tray and j.id!=d.carried:
			bays[j.id-1]="#%02d %s"%[j.serial,"READY" if j.ready else j.name]
	garage.sync({"home":d.home,"career":d.get("career",{}).duplicate(true),"club":Growth.Club.state(d),"postcard":d.skill.get("postcard",{}),"jobs":jobs,"station_name":cues.song(),"sleeve":cues.sleeve(),"playing":cues.running(),
		"machine_percent":Growth.percent(d),"machine_label":Growth.label(d),
		"automation":not d.skill.cell.is_empty() and not d.skill.cell.paused,"queue":d.queue.duplicate(),"pickups":d.pickups.duplicate(true),
		"day":d.day,"clock_minutes":shop.clock_minute(),"bays":bays,"closed":shop.closed(),
		"tickets":tickets,"serials":serials,"approaching":approaching,"carried":d.carried,"kinds":kinds,
		"drop_eta":drop_eta,"tray":0 if ids.is_empty() else ids.back(),"tray_ids":ids,
		"delivery":not Supply.manifest(d).is_empty(),"rent":shop.rent_due() and not shop.closed()})
	if ui.pinned and not garage.station_enabled(ui.pinned): ui.pinned=""

func load_current()->String:
	var issue:=shop.load_game()
	if not issue and shop.data.version!=5:return "This run uses an older format. Its files are still on disk."
	if not issue:Firm.join(shop.data)
	return issue

func import_previous()->String:
	if fixture or started or save_exists or shop.available():
		return "A Build 4 run already exists. The original is safe."
	var issue:=Transfer.transfer(Transfer.previous_path(),shop.save_path,import_preview)
	if issue:
		import_preview=Transfer.inspect(Transfer.previous_path())
		return issue
	save_exists=true
	save_error=load_current()
	if save_error:return save_error
	d=shop.data
	shop.achievements.record_saved_career(d)
	import_preview.clear()
	return ""

func milestone(event:String,detail:int=-1):
	if not started or practice.active or exiting:return
	if shop.milestone(event,detail):persist()

func persist():
	if practice.active or not started: return
	save_timer=0.
	save_error=shop.save_game()
	if not save_error:
		guide_voice.save()
		receipts.collect()
	if save_error:
		ui.toast(save_error,false)
		push_warning(save_error)
	else: save_exists=true

func apply_preferences():
	garage.bindings=bindings
	garage.sensitivity=base_speed*speed
	ui.reduced=reduced
	garage.set_motion(not reduced)
	if is_instance_valid(bench):
		bench.bindings=bindings
		bench.reduced=reduced
		bench.assist=assist
		bench.coach=coach

func settings(sliding:=false):
	apply_preferences()
	if fixture: return
	cues.save_levels(config)
	for k in ["speed","reduced","bindings","assist","coach","read_aloud","subtitles"]:
		config.set_value("play","keys" if k=="bindings" else k,get(k))
	if sliding:config.buffered=true
	else:save_options()

func save_options(warn:=true)->bool:
	if fixture:return true
	var warned:=config.failed
	var ok:=config.flush()
	if not ok and warn and not warned:_warn_options.call_deferred()
	return ok

func _warn_options():
	if config.failed and not exiting:ui.toast(config.error,false)

func toggle_mute():
	cues.muted=not cues.muted
	if not cues.muted: cues.play("unmute")
	settings()
	if mode=="sound": desk.sound_page()
	elif mode=="title":front.sound_status()
	else: ui.toast("Sound off" if cues.muted else "Sound on")

func cash(amount:int) -> String:
	return Route.cash(amount)

func number(j:Dictionary) -> String:
	return "#%02d  %s"%[j.serial,j.name]

func page(kicker:String,heading:String,side:=1,width:=473):
	mode="panel"
	press=""
	garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.page(kicker,heading,side,width)
	back=walk

func navigate(fn:Callable,cue:="back") -> Callable:
	return func():
		cues.play(cue)
		fn.call()

func back_label()->String:
	return "Back to the store" if garage.site else "Back to the garage"

func station_title(id:String)->String:
	return "Store switch" if garage.site and id=="door" else STATIONS.get(id,"")

func cancel_button():
	ui.slim(back_label(),navigate(walk),false)

func return_home():
	persist()
	if save_error:return
	started=false
	ui.pinned=""
	heard.clear()
	garage.set_active(false)
	title_page()

func title_page(restore:=false):
	guide_voice.reset()
	receipts.reset()
	# The full-bleed illustration covers the world. Leave the room resident,
	# and skip submitting its street geometry while the player is in menus.
	garage.hide()
	mode="title"
	back=Callable()
	garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	sync_world()
	if not is_instance_valid(hero):
		hero=Camera3D.new()
		garage.add_child(hero)
		hero.fov=57.
		hero.near=.03
		hero.far=75.
		hero.look_at_from_position(Vector3(1.08,1.53,3.31),Vector3(3.54,1.04,-.36))
	hero.current=true
	front.home(restore)

func quit_game():
	if exiting: return
	if started and not practice.active:
		persist()
		if save_error:
			save_problem()
			return
	var issues:=PackedStringArray()
	if not shop.achievements.flush_pending():issues.append(shop.achievements.error)
	if not fixture and config.pending and not config.flush():issues.append(config.error)
	if issues.size():
		save_problem(" ".join(issues))
		return
	finish_quit()

func save_problem(profile_issue:=""):
	if mode=="specialist":clear_specialist()
	if mode=="studio":portfolio.clear_panel()
	if mode=="micro":bond.close()
	if mode!="save_problem":
		if is_instance_valid(bench):
			bench.cancel()
			dock.cancel()
			overlay("save_problem")
			exit_return=return_to_bench
		elif not started:
			exit_return=title_page
		else:
			if mode=="intro": garage.skip_morning()
			garage.set_active(false)
			exit_return=house.game_over if d.phase=="ended" else (house.summary if d.phase=="closed" else walk)
	mode="save_problem"
	back=exit_return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.page("This computer    /    Save failed","Unsaved changes" if profile_issue else "Your work isn’t saved",0,526)
	if not garage.visible and not is_instance_valid(bench):ui.backdrop("dusk")
	ui.line(profile_issue if profile_issue else save_error,17,ui.RUST)
	if profile_issue:
		var copy:="Unsaved profile changes may be lost if you quit."
		if save_exists and not save_error:copy="Your run is safe. "+copy
		ui.line(copy)
	else:ui.line("If you quit now, changes since the last successful save will be lost.")
	ui.action("Retry save and quit",quit_game)
	ui.slim("Keep playing" if started or practice.active else "Back to title",navigate(exit_return))
	ui.slim("Quit anyway" if profile_issue else "Quit without saving",finish_quit)

func finish_quit():
	if exiting: return
	exiting=true
	mode="exit"
	get_viewport().set_disable_input(true)
	cues.shutdown()
	# Do not leave Ogg and voice playbacks alive when the mixer stops.
	var until:=Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<until: await get_tree().process_frame
	get_tree().quit()

func new_shift(tech:bool):
	if not save_exists:
		start(tech)
		return
	var previous:Callable=front.play if mode=="play" else (title_page if mode=="title" else pause_page)
	cues.play("replace")
	page("New run    /    "+("Engineering" if tech else "Cozy"),"Start over?",0,493)
	if not garage.visible:ui.backdrop("dusk")
	back=previous
	var profile:="Achievements carry over." if not shop.achievements.error else "Your achievement file needs attention."
	ui.line("This replaces the current run, including tickets, money and upgrades. "+profile+" Your Build 3 files stay separate.")
	ui.action("Keep current run",navigate(previous))
	ui.action("Replace and start "+("Engineering" if tech else "Cozy"),start.bind(tech),false)

func start(tech:bool):
	# Keep the campaign that proves the last earned badges until their
	# profile write succeeds, including a restart after surrender.
	if save_exists and not shop.achievements.flush_pending():
		ui.toast("Your run is safe. Save achievements before starting over. Check disk space and retry.",false)
		return
	var error:=shop.begin(tech,Bench.new_layout(),0,true,true)
	if error:
		ui.toast(error,false)
		return
	d=shop.data
	parts.cart.clear()
	guide_voice.reset()
	guide_voice.recall()
	ui.pinned=""
	started=true
	cues.play("tech" if tech else "cozy")
	persist()
	morning()

func resume_run():
	started=true
	if d.phase=="ended": house.game_over()
	elif not d.story: morning()
	else: walk()

func release_hero():
	garage.show()
	if is_instance_valid(hero):
		hero.queue_free()
		hero=null

func morning():
	Growth.Home.morning(d.home)
	release_hero()
	mode="intro"
	back=Callable()
	ui.pinned=""
	ui.clear()
	ui.paper.talk_time=0
	garage.set_active(false)
	sync_world()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.modal=Control.new()
	ui.add_child(ui.modal)
	ui.rect(ui.modal,0,0,1280,720)
	var shade:=ui.plate(ui.modal,28,577,584,111,Color("112e2bf5"),15)
	var day_label:=ui.label(shade,"%s     /     DAY %d"%[Route.weekday(d.day).to_upper(),d.day],16,ui.HONEY,ui.mono,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(day_label,23,10,540,29)
	voice_label=ui.label(shade,"",20,ui.CREAM,ui.heavy,HORIZONTAL_ALIGNMENT_LEFT)
	voice_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.rect(voice_label,23,38,540,64)
	var skip:=ui.plate(ui.modal,1098,22,158,40,ui.DEEP)
	var skip_text:=ui.label(skip,"Esc    Skip",16,ui.CREAM,ui.mono)
	ui.rect(skip_text,0,0,158,40)
	garage.begin_morning()

func morning_beat(beat:String):
	if mode!="intro" or not is_instance_valid(voice_label): return
	var line:=""
	match beat:
		"coffee":
			line="Morning, Bean. We’ve got seven days to make rent." if d.day==1 else house.morning_line()
		"sip":
			cues.play("sip")
		"set_down":
			cues.play("cup")
			line="Let’s keep this place, you and me." if d.day==1 else "Same bench. Fresh pot of coffee."
		"stand":
			cues.play("rise")
	if line: voice_label.text=line

func morning_finished():
	if mode!="intro": return
	d.story=true
	heard.clear()
	walk()
	persist()
	if shop.rent_due(): ui.toast("Rosa’s coming by for the house bill today.")

func walk():
	release_hero()
	mode="walk"
	back=Callable()
	press=""
	started=true
	last_step=garage.body.position
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	sync_world()
	garage.set_active(true)
	ui.show_hud(false)
	update_hud()

func pause_page():
	mode="pause"
	press=""
	garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	back=walk
	ui.fullscreen()
	persist()
	preload("res://ui/break_menu.gd").new().setup(self)

func commit(error:String,after:Callable,message:String,cue:String):
	if error:
		ui.toast(error,false)
		cues.play("error")
		return
	sync_world()
	if cue: cues.play(cue)
	after.call()
	if message: ui.toast(message)
	persist()

func await_counter(who:String,collecting:bool) -> bool:
	if garage._clients.at_counter(who,collecting): return true
	conversation=who
	claim=collecting
	approach_time=0.
	mode="approach"
	garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	back=walk
	ui.show_hud(false)
	ui.compass.hide()
	ui.marker.hide()
	ui.toast(who+" is walking up.   Esc   Back")
	return false

func interact(place:String):
	if place: ui.pinned=""
	if life.interact(place): return
	match place:
		"biscuits":
			var reason:=Firm.take_biscuit(d)
			if reason:
				ui.toast(reason)
			else:
				cues.play("pickup")
				persist()
				sync_world()
				ui.toast("A biscuit for Bean. Take it home to the couch.")
		"sky_map":
			if garage.site==2:career.open(5)
		"lab_photo":
			if garage.site==2:
				cues.play("notes")
				career.story("corner",walk)
		"career": career.open()
		"specialist": career.open(2)
		"automation": career.open(3)
		"radio": radio.open()
		"upgrades": renovation.work()
		"club": renovation.club(true)
		"intake": counter.intake()
		"pickup": counter.pickup()
		"shelf": cues.play("shelf"); counter.shelf()
		"phone": cues.play("phone"); parts.phone()
		"sofa": cues.play("sofa"); house.sofa()
		"door": house.door()
		"delivery": parts.delivery()
		"rent": house.rent()
		"bench": open_bench()
		_:
			cues.play("error")
			ui.toast("Move closer and face a station.",false)

# A successful retest still needs sign-off at the shelf. Revisiting the
# bench without reopening an already signed ticket keeps its appointment.
func verified_route(held:Dictionary)->Dictionary:
	if not held.ready:
		return {"station":"shelf","task":"Store the device and notify "+held.name+".","voice":"shelf"}
	if not d.pickups:
		return {"station":"shelf","task":"Keep this safe on the shelf until pickup.","voice":"early"}
	var next:Dictionary=d.pickups.front()
	if next.id==held.id:
		return {"station":"pickup","task":"Give "+held.name+" back the "+Catalog.MODEL[held.kind]+".","voice":"handover" if d.books.paid==0 else "pickup"}
	return {"station":"shelf","task":"Switch to "+next.name+"’s device in bay %02d."%next.id,"voice":"swap" if held.name!=next.name else "fetch"}

# Ticket navigation is specific to the device in hand. A pinned detour
# and an arriving delivery can change the walk prompt, never its ticket.
func held_goal(held:Dictionary)->Array:
	if held.repair.tested:
		var route:=verified_route(held)
		return [route.station,route.task]
	var guard:=shop.kit_guard(held.id) if held.repair.casefile.diagnosed else ""
	if guard: return ["shelf",guard]
	var meter:String=Catalog.TESTER[held.kind]
	if not shop.equipment(held.id).has(meter):
		if Supply.tester_pending(d,held):
			return ["delivery","Collect your tester by drop-off." if garage.delivery_ready() else "Kit is bringing the tester."]
		if Supply.planned(d,meter)>0: return ["phone","Tester due tomorrow. Borrow one to work today."]
		return ["phone","Buy or borrow the "+Supply.title(meter).to_lower()+"."]
	var lack:=shop.shortage(held.id)
	if lack and held.repair.casefile.diagnosed:
		if Supply.emergency(d,held): return ["phone","Ask Kit to bring the missing parts today."]
		if Supply.planned(d,lack[0]): return ["shelf","Store this one until your order arrives."]
		return ["phone","Pick up "+Supply.title(lack[0]).to_lower()+" for "+held.name+"."]
	return ["bench","Work on "+held.name+"’s "+Catalog.MODEL[held.kind]+"."]

func goal() -> Array:
	if ui.pinned and garage.station_enabled(ui.pinned):
		return [ui.pinned,"Face "+station_title(ui.pinned)+" and press "+key(KEY_E)+"."]
	var held:=shop.job(d.carried)
	var next:Dictionary={} if d.pickups.is_empty() else d.pickups.front()
	if Supply.manifest(d):
		return ["delivery","Collect your parcel from Kit." if garage.delivery_ready() else "Kit is on the way with your order."]
	if d.phase=="morning": return ["door","Use the storefront switch to open." if garage.site else "Use the switch by the couch to open."]
	if held:return held_goal(held)
	if next: return ["shelf","Get "+next.name+"’s device from bay %d."%next.id]
	if d.phase=="closed": return ["door","Review the day and start tomorrow."]
	if d.queue and shop.slots_free()>0: return ["intake","Meet "+d.queue.front()+" at drop-off."]
	if shop.tray_count(): return ["shelf","Choose a repair from the tray."]
	if d.queue: return ["intake","All bays are full. Talk to the next visitor."]
	if shop.rent_due() and not shop.rent_remaining(): return ["rent","Pay Rosa for this week."]
	var candidate:=shop.bench_candidate()
	if candidate:return ["shelf","Take "+candidate.name+"’s "+Catalog.MODEL[candidate.kind]+" to the bench."]
	# A missing instrument is a job for Kit. It is still possible to
	# borrow one when the till is empty and the intake tray is sorted.
	for j in d.jobs:
		if j.ready or Growth.busy(d,j) or shop.kit_guard(j.id):continue
		if not shop.equipment(j.id).has(Catalog.TESTER[j.kind]):
			return ["shelf","Take "+j.name+"’s ticket to Kit for a tester."]
		var missing:=shop.shortage(j.id)
		if missing and (not Supply.planned(d,missing[0]) or (shop.rent_due() and Supply.express_quote(d,j))):
			return ["shelf","Take "+j.name+"’s ticket to Kit for supplies."]
	if d.skill.cell: return ["upgrades","Check the service station."]
	if d.has("career"):
		var company:Dictionary=d.career
		if company.active:
			if Firm.Orders.bench_error(d):return ["career","Visit your store to finish the specialist case."]
			return ["specialist","Resume the "+Firm.Devices.label(company.active.ticket.id)+"."]
		if not company.homecoming and company.done.has("beacon"):
			return ["career","Travel home and sit with Bean."] if garage.site else ["sofa","Take a moment with Bean."]
	var arrival:=shop.next_arrival()
	if is_finite(arrival.eta):
		var where:="Next drop-off" if arrival.station=="intake" else "Pickup"
		return [arrival.station,where+" in %d s. Skip the wait at the counter."%ceili(maxf(0.,arrival.eta))]
	if shop.rent_due(): return ["rent","You still need "+cash(shop.rent_remaining())+" for Rosa."]
	return ["door","Everyone’s been by. Close at the wall switch."]

func update_hud():
	var held:=shop.job(d.carried)
	if mode=="bench":
		var info:Dictionary=bench.hud()
		if ui.note.visible:
			# Keep notices from sitting on the top row when highly zoomed.
			ui.note.position.y=(512.-ui.note.size.y if "notice" in info.get("clear_zones",[]) else 21.)
			if held.kind=="pad" and held.repair.stage=="tighten" and bench.view=="device" and not bench.wide and is_equal_approx(bench.zoom,1.) and is_zero_approx(bench.tilt) and is_zero_approx(bench.spin) and bench.offset.is_zero_approx() and ui.note.size.y<=48.:
				ui.note.position.y=218.
		var direction:=0
		if bench.tool=="driver":
			if held.repair.stage=="loosen": direction=1
			elif held.repair.stage=="tighten": direction=-1
		var hand_key:int=TOOL_KEYS.get(bench.tool,KEY_B)
		var held_label:String=info.tool
		var thread:=""
		if bench.selected in [0,1,2,3] and held.repair.stage=="tighten":
			var fastener=preload("res://bench/fasteners.gd")
			thread=fastener.code(held.repair,bench.selected)
			held_label=thread+"   "+fastener.describe(held.repair,bench.selected).trim_suffix(" thread")
		var detail:String=info.get("detail","") if coach else ""
		var task:String=info.get("task",info.get("hint",""))
		var stage:String=info.get("stage",str(held.repair.stage).capitalize())
		if bench.dock_open and is_instance_valid(dock) and dock.instruments.active():
			var pane:String=dock.instruments.now()
			if pane=="missing" and ui.note.visible:notes.tests_opened()
			if pane=="report":
				task="Choose the cause that fits the evidence." if Growth.Diagnosis.ready(held.repair) else "Gather evidence to rule out another cause."
			elif dock.instruments.enabled("record"):
				task="Compare the value with the reference, then record it."
			elif pane=="list" and held.repair.stage=="diagnose" and Growth.Diagnosis.ready(held.repair):
				task="Open your results to identify the fault."
		elif practice.active and bench.complete():
			task="Leave the bench with Esc to see your practice report."
		var done_text:=""
		if bench.complete():
			var score:int=shop.receipt(held.id).score
			stage="Verified    /    %d%%"%score
			done_text="Verified   ·   Esc for practice results"
			if not practice.active:
				var route:=verified_route(held)
				done_text="Verified   ·   %d%%   ·   %s"%[score,route.task]
				if bench.view=="table" and not bench.dock_open:task=route.task
		var tag:String="LAB" if practice.active else "#%02d"%held.serial
		var when:String=("Eng." if d.tech else "Cozy") if practice.active else (shop.clock_text() if d.tech else "Day %d"%d.day)
		ui.paper.state(true,{"when":when,
			"tester":bench.dock_open or not bench.testing.is_empty(),
			"needs_gear":not bench.has_tester(),"tester_ordered":bench.tester_ordered,"guided":bench.lesson.showing(bench),
			"guide_key":key(KEY_H),"order_hint":key(KEY_J)+"   Open work order","rack_key":key(KEY_B),
			"seam_active":bench.seam_active(),"seam_pct":roundi(bench.seam_progress()*100.),
			"parts_tip":bench.parts and bench.lesson.showing(bench),
			"done_text":done_text,
			"line":("Blind case" if practice.blind else "Practice") if practice.active else "%d pickup%s"%[d.pickups.size(),"" if d.pickups.size()==1 else "s"],
			"number":tag,"cash":"%02d:%02d"%[int(practice.elapsed)/60,int(practice.elapsed)%60] if practice.active else cash(d.cents),
			"name":Catalog.DEVICE[held.kind] if practice.active else held.name+"’s "+("controller" if held.kind=="pad" else Catalog.DEVICE[held.kind].to_lower()),
			"device":Catalog.MODEL[held.kind]+"   /   "+Dispatch.symptom(held),
			"stage":stage,"task":task,"action":str(info.get("action","")),
			"step":info.get("step",0),"total":info.get("total",0),"turn":info.get("turn",-direction),
			"clear_zones":info.get("clear_zones",[]),
			"manual":info.get("manual",not bench.powered and not assist),"done":bench.complete(),
			"thread":thread,"tool_id":bench.tool,"tool":held_label,"tool_key":info.get("tool_key",key(hand_key)),"hover":info.hover,"detail":detail})
		return
	var here:=garage.station()
	var target:=goal()
	var label:String=station_title(target[0])
	var action: String=life.label(here,station_title(here))
	var intake_focus:=_intake_focus(target[0])
	var how:=garage.guidance(target[0])
	var status:=[]
	if held: status.append(number(held)+"   /   "+Catalog.MODEL[held.kind])
	elif shop.tray_count(): status.append("Tray   ×   "+str(shop.tray_count()))
	if intake_focus:
		# A nearby action or subtitle takes the place of the walking
		# prompt. Keep the destination available while facing the wall.
		if here=="intake":
			if d.queue: action="Meet "+d.queue.front()
		elif action or ui.paper.captioning:
			status.append((d.queue.front() if d.queue else "Next stop")+"   ·   "+label)
	elif d.queue or d.pickups: status.append_array(_queue_labels())
	var rent_label:="Rent paid" if d.paid_through>=d.day else ("Rent due today" if shop.rent_due() else "Rent on Sunday")
	ui.paper.state(false,{"weekday":Route.weekday(d.day),
		"navigate":coach or not ui.pinned.is_empty(),"due":shop.rent_due(),
		"planner":coach and d.day==1 and d.books.paid==0,"calendar":"WEEK %d / DAY %d"%[Route.week(d.day),d.day],
		"mode":"ENG" if d.tech else "COZY","when":shop.clock_text(),"cash":cash(d.cents),
		"reputation":"Lv %d · %d REP · %d/5"%[Growth.level(d),d.rep,d.jobs.size()],
		"rent":rent_label,"balance":"Keys safe this week" if d.paid_through>=d.day else (cash(shop.rent_remaining())+" to go" if shop.rent_remaining() else "Rent covered"),
		"line":"    •    ".join(status),"waypoint":label.to_upper()+"    /    "+how,
		"task":target[1],"home_hint":life.hint(here),"here":action,"key":key(KEY_E),"move":Bindings.hints(bindings,"WASD   Walk     /     Mouse   Look")})
	ui.point_to(garage,target[0] if coach or ui.pinned else "",here,"" if intake_focus else label)

func open_bench():
	if not d.carried:
		if d.has("career") and d.career.active and garage.site:
			career.open(2)
			return
		cues.play("error")
		ui.toast("Take a device from the shelf first.",false)
		return
	mode="bench"
	garage.set_active(false)
	remove_child(garage)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.show_hud(true)
	bench=Bench.new()
	bench.supply_guard=shop.kit_guard.bind(d.carried)
	add_child(bench)
	bench.changed.connect(bench_changed)
	bench.feedback.connect(bench_feedback)
	bench.leave.connect(close_bench)
	bench.sound.connect(cues.play)
	bench.caddy.connect(desk.caddy)
	bench.rework.connect(bond.ticket)
	bench.measured.connect(measure_component)
	bench.bindings=bindings
	bench.coach=coach
	bench.assist=assist
	bench.equipment=shop.equipment(d.carried)
	var ticket:=shop.job(d.carried)
	bench.tester_ordered=Supply.tester_pending(d,ticket)
	bench.optics=int(d.gear.has("lens"))
	bench.start(shop.job(d.carried).repair,d.layout,d.tech,d.powered,d.stock,reduced)
	cues.play("bench_in")
	dock=preload("res://ui/diagnostics.gd").new()
	dock.symptom_bonus=not practice.active and ticket.get("group",1)>1 and ticket.get("bonus_mask",0)==-1 and not shop.late(ticket)
	dock.attach(ui,bench)
	dock.waveform.connect(open_wavebench)
	update_hud()
	notes.entered()

func open_wavebench():
	if mode=="bench" and is_instance_valid(bench) and bench.can_check("observe"):
		preload("res://ui/meters/oscilloscope.gd").new().open(self)

func overlay(next:String,cue:=""):
	if cue: cues.play(cue)
	mode=next
	back=return_to_bench
	press=""
	bench.set_active(false)
	dock.frozen=true
	dock.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func return_to_bench():
	ui.show_hud(true)
	mode="bench"
	back=Callable()
	bench.set_active(true)
	dock.frozen=false
	update_hud()

func measure_component(id:String,n:String):
	if mode!="bench" or not bench.parts:return
	if DiagnosisSpot.note(bench.r,id):bench_changed()
	bench.meter_face.open(bench,ui,id,n)

func bench_changed():
	var repair:Dictionary=shop.job(d.carried).repair
	if not repair.tested: repair.erase("samples")
	var err:=shop.commit_repair()
	if err: ui.toast(err,false)
	else:
		persist()
		notes.changed()

func bench_feedback(message:String,success:bool):
	if success and mode=="bench" and is_instance_valid(bench) and message==bench.tool_name():
		# The tool chip already shows the selection. A fast tool swap
		# should also clear the previous screw’s status over the device.
		if ui.note.visible and ui.result.text.ends_with("In tray"):ui.note.hide()
		return
	if message: ui.toast(message,success)
	if not success:
		cues.play("error")
		if "incorrect screw" in message.to_lower() or "thread" in message.to_lower():guide_voice.tip("wrong_fit")
		elif "clockwise" in message.to_lower():guide_voice.tip("way")

func close_bench():
	if mode!="bench": return
	if practice.active:
		practice.review()
		return
	clear_bench()
	walk()

func clear_bench():
	cues.play("bench_out")
	bench_changed()
	dock.cancel()
	ui.remove_child(dock)
	dock.queue_free()
	remove_child(bench)
	bench.queue_free()
	bench=null
	add_child(garage)

# Specialist work has its own physical scene. Keep the room, tray, visitors
# and subscriptions alive just as we do when moving to the hand bench.
func special_say(id:String,repeat:=false):
	if mode!="specialist" or specialist_departing or not is_instance_valid(specialist) or not active_window or exiting:return
	if id not in Firm.INSTRUCTIONS or not d.has("career"):return
	var heard:Dictionary=d.career.heard
	if not repeat and (not coach or id in heard):return
	var entry:Array=preload("res://audio/player_lines.gd").LINES[id]
	var spoken:bool=read_aloud and cues.narrate(id)
	var show_text:bool=subtitles or (repeat and not spoken)
	if not spoken and not show_text:return
	if show_text:specialist.caption(entry[0],maxf(float(entry[1])+.22,entry[0].length()*.05+.26))
	if id not in heard:
		heard[id]=true
		persist()

func special_cancel():
	if cues.instruction in Firm.INSTRUCTIONS:cues.stop_narration()

func open_specialist():
	if mode!="career" or is_instance_valid(specialist):return
	var reason:=Firm.Orders.bench_error(d)
	if reason:
		ui.toast(reason,false)
		return
	var station:Script=load("res://specialists/bench.gd")
	if not station or not station.can_instantiate():
		ui.toast("The specialist bench couldn’t open. Your case is saved.",false)
		return
	garage.set_active(false)
	remove_child(garage)
	back=Callable()
	guide_voice.dismiss(true)
	mode="specialist"
	press=""
	ui.clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	specialist_departing=false
	specialist=station.new()
	add_child(specialist)
	specialist.changed.connect(_specialist_changed)
	specialist.leave.connect(_leave_specialist)
	cues.play("bench_in")
	specialist.hud.prior_corrections=Firm.Orders.history(d.career,d.career.active.ticket)
	specialist.setup(self,d.career.active.state)

func _specialist_changed():
	if mode=="specialist":persist()

func _leave_specialist():
	if mode!="specialist" or specialist_departing:return
	specialist_departing=true
	special_cancel()
	_return_case.call_deferred()

func clear_specialist():
	special_cancel()
	if is_instance_valid(specialist):
		remove_child(specialist)
		specialist.queue_free()
	specialist=null
	specialist_departing=false
	if not garage.is_inside_tree():add_child(garage)
	garage.camera.current=true

func _return_case():
	if mode!="specialist" or exiting:return
	persist()
	clear_specialist()
	cues.play("bench_out")
	sync_world()
	career.back_to_case()
