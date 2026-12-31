extends Control
## First-person hints follow physical context. The speaker has no input or
## state authority. A later action supersedes a pending suggestion.
const Lines=preload("res://audio/player_lines.gd")
const D=preload("res://bench/diagnosis.gd")
const Parts=preload("res://bench/teardown.gd")
const FIX=["","contacts","harness","link","card","two_link","two_card","module"]
var g
const Interface=preload("res://ui/interface.gd")
var ui:Interface
var last:=""
var token:=""
var scope:=""
var waiting:=0.
var remain:=0.
var gap:=0.
var heard:={}
var lab:={}
var session:=-1
var sticky:=""
var sticky_scope:=""
var _tip_task:=""
var seen_guide:=false
var echo:=false
const NARRATED_TOOLS:={"plug":"tweezers","lead":"pick","tool_pick":"pick","tool_driver":"driver","tool_cover":"hand","tight_easy":"driver"}
var _caption:=""
var _shortcut:=""
var _key_space:=0.
var _key_bg:=StyleBoxFlat.new()
var _box:=StyleBoxFlat.new()
var _region:=Rect2()
var _px:=18
var _root_mode:=""
var _elapsed:=0.
var _sent:=false
var _probe:=""
var _probe_value:=""

func attach(game):
	g=game
	ui=g.ui
	name="PlayerVoice"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=180
	ui.add_child(self)
	size=Vector2(1280,720)
	_box=ui.style(Color("061a1bf0"),8,0)
	_key_bg.bg_color=Color("1d3e38")
	_key_bg.set_corner_radius_all(6)
	_key_bg.set_border_width_all(1)
	_key_bg.border_color=Color("9ad0b6")
	_box.shadow_size=4
	_box.shadow_color=Color("0312113d")
	set_process(false)
	hide()

func recall():
	if g.practice.active:return
	var n:int=g.d.seed_value
	if n==session:return
	session=n
	heard={}
	var seed:Variant=g.config.get_value("player","campaign",-1)
	if seed is int and seed==n:
		var prior:Variant=g.config.get_value("player","heard",[])
		if prior is Array:
			for id in prior:
				if id is String and id in Lines.LINES:heard[id]=true

func save():
	if g.fixture or g.practice.active or session<0:return
	g.config.set_value("player","campaign",session)
	g.config.set_value("player","heard",heard.keys())
	g.save_options()

func _log()->Dictionary:
	return lab if g.practice.active else heard

func _last_check(r:Dictionary)->String:
	var stored:Dictionary=r.casefile.after if r.stage=="test" else r.casefile.before
	if stored.is_empty():return ""
	return str(stored.keys().back())

func _fix(r:Dictionary)->String:
	if not r.casefile.diagnosed:return ""
	var v:int=r.casefile.variant
	# A reminder on a double fault should follow the remaining work in
	# either order. Do not send the player back to a completed repair.
	if v==5:
		if Parts.fixed(r,"link") and not Parts.fixed(r,"harness"):
			return "together" if Parts.is_out(r,"td_wire") else "harness"
		if Parts.fixed(r,"harness") and not Parts.fixed(r,"link"):return "link"
	if v==6:
		if Parts.fixed(r,"contacts") and not Parts.fixed(r,"card"):return "card"
		if Parts.fixed(r,"card") and not Parts.fixed(r,"contacts"):return "contacts"
	return ("fix_"+D.kind(r)) if v==0 else FIX[v]

func _walking()->String:
	var d:Dictionary=g.d
	var j:Dictionary=g.shop.job(d.carried) if d.carried else {}
	if j and g.Supply.tester_pending(d,j):return "tester_delivery"
	# The parcel waypoint takes precedence over routine shelf directions.
	if g.Supply.manifest(d):return ""
	if d.phase=="morning":
		if d.day==1:return "switch"
		if g.shop.rent_due():return "rent"
		return ""
	if d.phase!="open":return ""
	if j:
		if j.repair.tested:return g.verified_route(j).voice
		if not g.shop.equipment(j.id).has(g.Catalog.TESTER[j.kind]):
			return "gear" if g.held_goal(j)[0]=="phone" else ""
		if j.kind=="pad" and j.repair.stage=="diagnose" and g.held_goal(j)[0]=="bench":return "carry"
	elif d.pickups:return "fetch"
	elif d.books.paid==1 and d.day==1 and (not _log().has("earned") or (last=="earned" and remain>0.)):return "earned"
	elif g.shop.tray_count()>0:return "tray"
	elif d.queue and d.queue.front()=="Maya" and d.day==1:return "arrive"
	elif not g.garage.site and d.visits.is_empty() and d.queue.is_empty() and not is_finite(g.shop.next_eta()) and not g.shop.rent_due() and not g.ui.pinned and g.goal()[0]=="door":return "close"
	return ""

func _verified()->String:
	if g.practice.active:return ""
	var ticket:Dictionary=g.shop.job(g.d.carried)
	if not ticket:return ""
	return g.verified_route(ticket).voice if ticket.ready or ticket.arrived else "notification"

func _equipment(b)->String:
	return "tester_delivery" if b.tester_ordered else "gear"

func _tests(b,r:Dictionary,c:Dictionary,kind:String,maya:bool)->String:
	var instruments=g.dock.instruments
	var test:String=instruments.now()
	if test=="missing":return _equipment(b)
	if test=="connect":
		if r.stage=="test":return "retest"
		if kind=="pad":return "connect"
		return "bench" if not b.dock_open else ""
	if test=="isolate":return "retest" if r.stage=="test" else "isolate"
	if test=="response":
		if r.stage=="diagnose" and c.before.get("supply",false) and D.reading(r,"supply").value<=.01:return "unplugged"
		if maya and r.stage=="test" and r.connected:return "first_pass"
		return "test_"+kind
	if test=="load":
		if instruments.meter.tripped:return "breaker"
		if instruments.meter.note=="Hold for a full sample":return "wait_load"
	if test=="supply":
		var m=instruments.meter
		if m._feed=="feed" and not m.complete:
			if m.plugs.red=="common" or (m.plugs.black and m.plugs.black!="common"):return "polarity"
			if "input" in m.rail_samples:return "far_check"
			if "output" in m.rail_samples:return "source_check"
	if test in D.PROBES:return test
	if test=="done":return _verified()
	if test not in ["report","list"]:return ""
	if r.stage=="test":
		if true in c.after.values():return "bad_return"
		if c.after:return "check_back" if c.before.get(_last_check(r),false) else "healthy"
		return "retest"
	if c.before.is_empty():return "maya" if maya else ("practice" if g.practice.active else "")
	var facts:=D.evidence(r)
	# A rejected guess can still match every recorded observation. Refer to
	# the actual notes even after the player closes Tests or reloads the job.
	if c.locked>c.before.size() and c.rejected:
		var rejected:int=c.rejected.back()
		if rejected in facts.conflict:return "wrong"
		if facts.fits.size()==2:return "shared_fault"
		return "prove" if c.before.size()==1 else "spec_more"
	if test=="report":
		if facts.remaining.size()==2:return "shared_fault"
		if facts.remaining.size()>2 or not D.ready(r):return "prove" if c.before.size()==1 else "spec_more"
		return "report"
	var probe:=_last_check(r)
	if maya and probe=="supply":return "maya_supply"
	if probe=="path" and D.reading(r,probe).value>900.:return "isolated"
	if facts.remaining.size()==2 and c.before.size()>=2:return "shared_fault"
	if not c.before.get(probe,true):return "healthy"
	if probe=="response" and D.reading(r,probe).value==0.:return "no_power"
	if facts.remaining.size()==1 and D.ready(r):return "report"
	return "prove" if c.before.size()==1 else "spec_more"

# Completing the repair and putting the device back together are
# separate steps. A reconnected controller can still have a loose lead.
func _reassembly(r:Dictionary,kind:String,tool:String)->String:
	if Parts.alternate(r):
		for work in Parts.required(r):
			if not Parts.fixed(r,work):return ""
	elif kind!="pad" and not D.case_fixed(r):return ""
	if not Parts.closed(r) or r.get("removed",[]):return "together"
	if kind=="pad":
		if not r.connected:return "plug"
		if not r.routed:return "lead"
	return "cover" if tool=="hand" else "tool_cover"

func _bench()->String:
	var b=g.bench
	var r:Dictionary=b.r
	if not D.has(r):return ""
	var c:Dictionary=r.casefile
	var kind:=D.kind(r)
	var maya:bool=kind=="pad" and c.variant==0 and c.guided and not g.practice.active and c.serial==1
	if g.mode=="lesson":return _fix(r) if c.diagnosed else ("practice" if g.practice.active else "bench")
	if g.mode=="micro":return "micro"
	if g.mode=="working_notes":return "notes"
	if b.dock_open and is_instance_valid(g.dock):
		# Filtering all eight fault candidates is meaningful only on a new
		# reading or state. The live device needs the rest of that frame.
		var box=g.dock.instruments
		var test:String=box.now()
		if test in ["load","supply","missing","done"]:return _tests(b,r,c,kind,maya)
		var stamp:=str(kind,"/",r.get("stage",""),"/",c.engineering,"/",c.get("baseline",false),"/",c.serial,"/",c.variant,"/",c.guided,"/",test,"/",c.before,"/",c.after,"/",c.mistakes,"/",c.locked,"/",c.rejected,"/",box.failures,"/",r.connected,"/",g.practice.active)
		if stamp!=_probe:
			_probe=stamp
			_probe_value=_tests(b,r,c,kind,maya)
		return _probe_value
	if b.complete():return _verified()
	match r.stage:
		"diagnose":return "bench" if b.has_tester() else _equipment(b)
		"isolate":return "isolate"
		"loosen":
			if r.turns.count(0)==4:
				if b.tool!="pick":return "tool_pick"
				if b.seam_active() and b.pick_motion.slipped:return "pick_lost"
				if g.assist:return "access_pick"
				if r.has("seam") and not b.seam_active():return "resume_pick"
				return "pick" if maya else "clip_ready"
			if b.tool!="driver":return "tool_driver" if r.turns.count(2)==4 else "reminder"
			return "electric" if b.powered else ("assist" if g.assist else "driver")
		"inside":
			if c.automation:return "automate"
			if b.parts and b.tool=="cleaner" and Parts.lifted(r) and not Parts.fixed(r,"contacts"):return "pen_stroke"
			if b.parts and b.tool=="meter":return "proof" if c.get("spots",{}) else "meter"
			if b.seam_active():return ""
			if kind!="pad" and r.get("step",0)==0 and c.variant==0 and not r.reopens and not g.practice.active and "opened" not in _log() and b.tool=="pick":return "opened"
			var finish:=_reassembly(r,kind,b.tool)
			if finish:return finish
			return _fix(r)
		"tighten":
			if b.tech and b.selected<0 and 0 in r.turns and 1 not in r.turns:return "loose"
			if b.powered:return "electric"
			if g.assist:return "assist"
			return "screw_in" if b.tech else "tight_easy"
		"test":return "bad_return" if true in c.after.values() else "retest"
	return ""

func context()->String:
	if not g.active_window or g.exiting:return ""
	if g.mode=="walk":return _walking()
	if g.mode=="micro" and is_instance_valid(g.bond.panel):return "" if g.bond.panel.tips else "micro"
	if g.mode in ["bench","lesson","micro","working_notes"] and is_instance_valid(g.bench):return _bench()
	if g.mode=="station" and g.d.skill.cell:return "automate"
	return ""

func dismiss(immediate:=false):
	g.cues.stop_narration(immediate)
	ui.paper.captions(false)
	_caption=""
	remain=0.
	_sent=false
	hide()

func reset():
	dismiss(true)
	last=""
	token=""
	scope=""
	_probe=""
	_probe_value=""
	sticky=""
	seen_guide=false
	_root_mode=""
	_elapsed=0.

func _speak(id:String,force:=false):
	if id not in Lines.LINES:return
	# Customer dialogue owns the mix, including a greeting in progress.
	if (g.cues.speaker.playing and g.cues.levels.Voices>0):
		waiting=.4
		return
	var spoken:bool=g.read_aloud and g.cues.narrate(id)
	var show_text:bool=g.subtitles or (force and not spoken)
	if not show_text and not spoken:return
	last=id
	_sent=true
	_log()[id]=true
	var row:Array=Lines.LINES[id]
	_caption=row[0] if show_text else ""
	remain=maxf(float(row[1])+.12,_caption.length()*.046+.27) if show_text else float(row[1])
	gap=.24
	echo=force
	if show_text:
		show()
		ui.paper.captions(true)
		_position()
		queue_redraw()

func _current_line()->String:
	var task:=context()
	# A recent correction can be repeated while the same task is active.
	# Never repeat it over a different tool or the next repair step.
	if sticky_scope!=g.mode or _elapsed<=0. or task!=_tip_task:sticky=""
	return sticky if sticky else task

func replay():
	if (g.cues.speaker.playing and g.cues.levels.Voices>0):
		ui.toast("Let the customer finish speaking first.")
		return
	var id:=_current_line()
	if not id and _root_mode==g.mode and g.mode=="walk" and remain>0.:id=last
	if not id:
		ui.toast("No repair guidance here. F1 opens the controls.")
		return
	dismiss(true)
	token=id
	waiting=0.
	_root_mode=g.mode
	_speak(id,true)

func tip(id:String):
	if not id in Lines.LINES or not g.coach or _log().has(id) or g.mode not in ["bench","walk"]:return
	var task:=context()
	# A queued receipt can arrive during the next handover. Let F3 and
	# the first spoken hint stay with the device the player is handling.
	if id=="bonus" and task:return
	sticky=id
	sticky_scope=g.mode
	_tip_task=task
	_elapsed=Lines.LINES[id][1]+.95

func advance(dt:float):
	if g.exiting or not g.active_window or g.mode not in ["walk","lesson","bench","micro","working_notes","station"]:
		if remain>0. or visible:dismiss(not g.active_window)
		token=""
		seen_guide=false
		sticky=""
		return
	recall()
	gap=maxf(0.,gap-dt)
	_elapsed=maxf(0.,_elapsed-dt)
	var id:=_current_line()
	var at_dock:bool=g.mode=="bench" and is_instance_valid(g.dock) and g.dock.instruments.operating()
	var debug_help:bool=at_dock and g.dock.instruments._guide
	# A captured sample can be repeated, so F3 and Guide still explain the
	# controls. Stop automatic directions once Record is available.
	if at_dock and (id in D.PROBES or id.begins_with("test_")) and g.dock.available("record"):
		if not (echo and remain>0. and last==id):id=""
	var requested:bool=debug_help and not seen_guide
	seen_guide=debug_help
	var same_view:bool=_root_mode==g.mode
	var updated:bool=not same_view or token!=id
	if updated:
		_root_mode=g.mode
		token=id
		waiting=.55 if g.mode=="walk" else (.4 if g.mode=="lesson" else .56)
		scope=g.mode
		_sent=false
		# Several repair tasks share the same camera. Withdraw an obsolete
		# caption now and fade its voice. Leave a quiet beat before another
		# automatic line so rapid actions don't produce speech fragments.
		var changed_task:bool=same_view and g.mode=="bench"
		if remain>0. and id!=last and (changed_task or not same_view or (g.mode=="walk" and remain>1.25) or (g.mode=="micro" and not id) or (not g.coach and echo)):
			gap=clampf(remain,.52,1.25) if changed_task else .25
			dismiss()
	if requested and id and (not remain or id!=last):
		dismiss(true)
		_speak(id,true)
	if remain>0.:
		remain-=dt
		if remain<=0. or (g.cues.speaker.playing and g.cues.levels.Voices>0):
			dismiss()
			gap=.52
		elif visible:_position()
		return
	if _sent or not id or _log().has(id) or not g.coach:return
	if g.d.get("skill",{}).get("skipped",false) and not g.practice.active and g.d.day==1 and g.d.books.paid==0:return
	if not g.read_aloud and not g.subtitles:return
	if g.mode=="bench" and g.bench.drag and id not in ["pick","clip_ready","access_pick","pick_lost"]:return
	waiting-=dt
	if waiting<=0. and gap<=0.:
		_speak(id)

# The hotkey belongs to the one-time spoken tool change. It disappears
# as soon as the tool is in hand. Later repairs and manual replays stay clean.
func _next_key()->String:
	if not last in NARRATED_TOOLS or echo or g.mode!="bench":return ""
	var b=g.bench
	if b.dock_open or not b.lesson.showing(b):return ""
	if b.tech and not D.guided(b.r):return ""
	var wanted:String=NARRATED_TOOLS[last]
	if b.tool==wanted or wanted not in b.Lesson.TOOL_KEYS:return ""
	if b.view not in ["device","scope","table"]:return ""
	return preload("res://ui/bindings.gd").cap(g.key(b.Lesson.TOOL_KEYS[wanted]))

func _position():
	var side:bool=g.mode in ["lesson","working_notes"]
	var micro:bool=g.mode=="micro"
	var live:bool=g.mode=="bench" and g.bench.dock_open
	var wide:float=615. if side else (823. if live else 748.)
	var cx:float=353. if side else (485. if live else 640.)
	var bottom:float=706. if side else (709. if live else (600. if g.mode=="walk" else 661.))
	_px=18
	if micro:
		wide=442.
		cx=460.
		bottom=185.
		_px=17
	if not side and not live and g.mode=="bench":
		if "caption" in ui.paper.info.get("clear_zones",[]) or ui.paper.pointer.y>570. and ui.paper.pointer.x>236. and ui.paper.pointer.x<1040.:
			bottom=192.
	var shortcut:=_next_key()
	if _shortcut!=shortcut:
		_shortcut=shortcut
		_key_space=maxf(32.,ui.medium.get_string_size(shortcut,HORIZONTAL_ALIGNMENT_LEFT,-1.,15).x+16.)+12. if shortcut else 0.
		queue_redraw()
	if g.mode=="bench" and not live:wide=minf(wide,711.)
	wide=clampf(ui.medium.get_string_size(_caption,HORIZONTAL_ALIGNMENT_CENTER,-1.,_px).x+46.+_key_space,142.,wide)
	var height:=ui.medium.get_multiline_string_size(_caption,HORIZONTAL_ALIGNMENT_CENTER,wide-38.-_key_space,_px).y+22.
	if _shortcut:height=maxf(height,46.)
	if side or micro:
		while height>(88. if micro else 95.) and _px>15:
			_px-=1
			height=ui.medium.get_multiline_string_size(_caption,HORIZONTAL_ALIGNMENT_CENTER,wide-38.,_px).y+22.
	var area:=Rect2(roundf(cx-wide*.5),roundf(bottom-height),ceilf(wide),ceilf(height))
	if area!=_region:
		_region=area
		queue_redraw()

func _draw():
	if not _caption or not _region.has_area():return
	draw_style_box(_box,_region)
	var y:=_region.position.y+10.+ui.medium.get_ascent(_px)
	if _shortcut:
		var rect:=Rect2(_region.position.x+13.,_region.get_center().y-14.,_key_space-12.,28.)
		draw_style_box(_key_bg,rect)
		draw_string(ui.medium,rect.position+Vector2(0.,19.),_shortcut,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,15,Color("cff1d8"))
	draw_multiline_string(ui.medium,Vector2(_region.position.x+19.+_key_space,y),_caption,HORIZONTAL_ALIGNMENT_CENTER,_region.size.x-38.-_key_space,_px,4,ui.CREAM)
