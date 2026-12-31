extends Control
## The shared pull-out keeps the original controls for old workshop fixtures.
## Case files commit through hands-on instruments and deliberate record input.
signal waveform
const Hours=preload("res://ui/meters/after_hours.gd")
const Instruments=preload("res://ui/meters/console.gd")
const Fit=preload("res://bench/service.gd")
const Rules=preload("res://bench/repair.gd")
const Catalog=preload("res://shop/catalog.gd")
const Bindings=preload("res://ui/bindings.gd")
const InputTester=preload("res://ui/input_tester.gd")
const Interface=preload("res://ui/interface.gd")
const PAPER=Color("fff7e6")
const GREEN=Color("146b55")
const INK=Color("133633")
const GOLD=Color("efbb65")
const RUST=Color("a4492b")
const NIGHT=Color("132c2d")
const MINT=Color("88e7c1")
const MIST=Color("e2ebde")
const MUTED=Color("41605a")
const EDGE=Color("cbd7ca")
const ORIGIN=Vector2(940,98)
const SIZE=Vector2(320,498)
const TAB=Rect2(1162,276,118,52)
const DURATION=1.55
const ACT=Rect2(16,393,288,54)
const TOP=Rect2(16,11,288,39)
const SECONDARY=Rect2(16,302,288,48)
const TERTIARY=Rect2(16,359,288,48)
const LAMP=Rect2(16,410,288,43)
const DONE=Rect2(16,407,288,46)
var ui
var bench
var symptom_bonus:=false
var tester:=InputTester.new()
var instruments:=Instruments.new()
var armed:=""
var hover:=""
var focus:=""
var current:=0.
var elapsed:=0.
var last:=""
var phase:=0.
var _help_open:=false
var frozen:=false:
	set(value):
		if value:
			# Another overlay opened from Controls owns a fresh interaction.
			if frozen or not _help_open:cancel()
			hide()
		else:_help_open=false
		frozen=value
var tab_hidden:=false
var styles:Dictionary={}
var regular:Font
var bold:Font
var title:Font
var mono:Font

func _font(names:PackedStringArray,weight:int)->Font:
	var font:=SystemFont.new()
	font.font_names=names
	font.font_weight=weight
	return font

func attach(hud,work):
	ui=hud
	bench=work
	bench.dock_input.connect(activate)
	position=ORIGIN+Vector2(340,0)
	size=Instruments.SIZE if bench.r.has("casefile") else SIZE
	mouse_filter=MOUSE_FILTER_IGNORE
	# The live HUD already owns these faces. Drawing only reads the fonts.
	if hud is Interface and hud.is_node_ready():
		regular=hud.normal
		bold=hud.heavy
		mono=hud.mono
	else:
		# Standalone benches can attach their dock to a plain Control.
		regular=_font(["Segoe UI","Arial"],400)
		bold=_font(["Segoe UI","Arial"],700)
		mono=_font(["Consolas","Courier New"],700)
	title=_font(["Segoe UI Semibold","Segoe UI","Arial"],600)
	tester.attach(self)
	instruments.build(self)
	ui.add_child(self)

func enabled()->bool:
	return is_instance_valid(bench) and bench.is_inside_tree() and bench.is_processing_unhandled_input() and not frozen and bench.view in ["device","table"]

func available(id:String)->bool:
	if not enabled(): return false
	if instruments.active(): return instruments.enabled(id)
	if id in ["tab","close","back"]: return true
	if id=="done": return bench.complete()
	if id=="missing": return false
	return bench.can_check(id)

# Only the controls lookup may retain this ticket's live fixture. Release
# all gestures and timed loads before input transfers to the modal. The
# existing meter keeps settled work until an explicit Record or cancel.
func pause_for_help():
	if not enabled() or not bench.dock_open or not instruments.active():return
	var previous:=focus
	instruments.neutral()
	if instruments.preview:instruments.preview.panning=false
	if previous and previous in targets() and available(previous):focus=previous
	_help_open=true

func duration()->float:
	if bench.testing in Fit.CHECKS: return DURATION
	if bench.testing=="power": return 1.05
	return .62

func fraction()->float:
	return clampf(current/duration(),0.,1.)

func _position_slide():
	var open:=smoothstep(0.,1.,phase)
	position=Vector2(1280.-(size.x+20.)*open,ORIGIN.y)
	var shift:=open*(1.58 if instruments.active() else 1.)
	if not is_equal_approx(bench.dock_shift,shift):
		bench.dock_shift=shift
		bench.pose()

func _process(dt:float):
	if frozen and _help_open:return
	if not enabled():
		if visible: hide()
		cancel()
		phase=0.
		if is_instance_valid(bench) and bench.is_inside_tree() and bench.view not in ["device","table"]:
			_position_slide()
		return
	if not visible: show()
	var target:=1. if bench.dock_open else 0.
	var moving:=phase!=target
	phase=target if bench.reduced else move_toward(phase,target,dt*6.)
	_position_slide()
	var interactive:=instruments.active()
	if interactive: instruments.update(dt)
	else:
		if instruments.deck or instruments.preview: instruments.reset()
		if instruments.reference: instruments.release_picture()
	if not bench.dock_open:
		var blocked:bool="tests" in bench.Lesson.zone_overlap(bench)
		if blocked!=tab_hidden:
			tab_hidden=blocked
			queue_redraw()
		if armed!="tab" and (armed or tester.pressed or bench.testing): cancel()
		focus=""
		if moving: queue_redraw()
		return
	if interactive:
		queue_redraw()
		return
	elapsed+=dt
	if bench.testing and not bench.drag:
		current+=dt
		if current>=duration():
			var id:String=bench.testing
			bench.testing=""
			current=0.
			if bench.verify(id): last=id
			if not bench.dock_open and bench.reduced:
				phase=0.
				_position_slide()
			focus=""
	queue_redraw()

func cancel():
	_help_open=false
	if is_instance_valid(bench): bench.testing=""
	armed=""
	hover=""
	focus=""
	tester.cancel()
	instruments.reset()
	current=0.

func _notification(event):
	if event==NOTIFICATION_APPLICATION_FOCUS_OUT or event==NOTIFICATION_EXIT_TREE: cancel()
	if event==NOTIFICATION_EXIT_TREE: instruments.release_picture()

func targets()->Dictionary:
	var regions:={"tab":Rect2(-118,178,118,52)}
	if not bench.dock_open and "tests" in bench.Lesson.zone_overlap(bench): return {}
	if not bench.dock_open:
		if instruments.active():regions.tab=Rect2(TAB.position-position,TAB.size)
		return regions
	if instruments.active(): return instruments.regions()
	regions.close=TOP
	var next:String=bench.next_check()
	if next in ["","missing"]:
		regions.back=ACT if not next else Rect2(16,419,288,45)
		return regions
	if next=="done":
		regions.done=DONE
		return regions
	if next in ["connect","isolate","power"]:
		regions[next]=ACT
	elif bench.wide:
		regions.load=SECONDARY
		regions.signal=TERTIARY
	else:
		regions.merge(InputTester.CELLS)
		regions.led=LAMP
	return regions

func at(pos:Vector2)->String:
	if instruments.operating() and not instruments._guide:return instruments.live_at(pos)
	var areas:=targets()
	for id in areas:
		if areas[id].has_point(pos-position): return id
	return ""

func _key(event:InputEventKey):
	if not event.pressed or event.echo: return
	var code:=Bindings.logical(bench.bindings,event.physical_keycode if event.physical_keycode else event.keycode)
	if code==KEY_G or (code==KEY_ESCAPE and bench.dock_open):
		if tester.pressed or bench.testing:
			cancel()
			bench.sound.emit("cancel")
		else: activate("tab")
	elif not bench.dock_open: return
	elif code in [KEY_DOWN,KEY_UP,KEY_TAB]:
		var list:=[]
		for key in targets():
			if key not in ["close","tab"] and available(key): list.append(key)
		if list:
			var n:=list.find(focus)
			var back:=code==KEY_UP or event.shift_pressed
			focus=list[posmod(n+(-1 if back else 1),list.size())] if n>=0 else list.back() if back else list.front()
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if not tester.pressed: activate(focus if focus else bench.next_check())
	else: return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _input(event):
	if not enabled() or bench.drag: return
	if instruments.active():
		if instruments.input(event): get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_key(event)
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		tester.cancel()
		armed=""
		return
	var old:=hover
	hover=at(event.position)
	if old!=hover: queue_redraw()
	var over:bool=hover!="" or (bench.dock_open and Rect2(position,SIZE).has_point(event.position))
	if not over and not armed and not tester.pressed: return
	if over:
		bench.cursor=Vector2(-200,-200)
		bench.hover=""
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		if tester.pressed:
			tester.sample(event.position-position)
			queue_redraw()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	if event.pressed:
		armed=hover
		focus=""
		if hover in InputTester.BANKS: tester.press(hover,event.position-position)
		return
	var id:=armed
	armed=""
	if tester.pressed:
		tester.release(event.position-position)
	elif id and id==hover: activate(id)
	queue_redraw()

func activate(id:String):
	if not enabled() or bench.drag: return
	if instruments.active():
		instruments.activate(id)
		return
	if id in ["tab","close","back"]:
		if bench.testing:
			cancel()
			bench.sound.emit("cancel")
		else:
			cancel()
			bench.toggle_dock()
			if bench.reduced:
				phase=1. if bench.dock_open else 0.
				_position_slide()
		queue_redraw()
		return
	if not bench.dock_open or not id or bench.testing: return
	if id=="missing":
		bench.feedback.emit("Collect the tester at drop-off." if bench.tester_ordered else "Borrow or buy the tester at the yellow phone.",false)
		return
	if not available(id): return
	focus=""
	if id=="connect":
		if bench.connect_tester(): last=""
	elif id=="isolate":
		if bench.verify(id): last=id
		if not bench.dock_open and bench.reduced:
			phase=0.
			_position_slide()
	elif id=="done":
		bench.toggle_dock()
	elif id in InputTester.BANKS and tester.active():
		bench.feedback.emit(tester.guide(),true)
	else:
		current=0.
		bench.testing=id
		bench.sound.emit("start_"+id if id in Fit.CHECKS else "observe" if id=="power" else "sample")
	queue_redraw()

func box(rect:Rect2,tint:Color,radius:=8,shadow:=0):
	var key:=str(tint,radius,".",shadow)
	if not styles.has(key):
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.bg_color=tint
		style.shadow_size=shadow
		style.shadow_color=Color("06141242")
		style.shadow_offset=Vector2(0,shadow*.5)
		styles[key]=style
	draw_style_box(styles[key],rect)

func outline(rect:Rect2,tint:Color,radius:=8,thickness:=1):
	var key:=str("border",tint,radius,".",thickness)
	if not styles.has(key):
		var style:=StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.bg_color=Color.TRANSPARENT
		style.border_color=tint
		style.set_border_width_all(thickness)
		styles[key]=style
	draw_style_box(styles[key],rect)

func label(copy:String,x:float,y:float,px:int,font:Font,tint:Color,width:float,centered:=false):
	while px>12 and font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	draw_string(font,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT,width,px,tint)

func paragraph(copy:String,x:float,y:float,width:float,lines:=2):
	draw_multiline_string(regular,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_LEFT,width,16,lines,MUTED,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)

func checkmark(point:Vector2,tint:Color,r:float):
	draw_circle(point,r,tint,true,-1,true)
	draw_polyline(PackedVector2Array([point+r*Vector2(-.52,0),point+r*Vector2(-.17,.33),point+r*Vector2(.52,-.39)]),PAPER,2.4,true)

func button(rect:Rect2,id:String,copy:String):
	var done:bool=id in bench.r.checks
	var hot:bool=hover==id or focus==id
	var busy:bool=bench.testing==id
	var can:=available(id)
	var bg:Color=GOLD if can and hot else GREEN if can else MIST
	var ink:Color=PAPER if bg==GREEN else INK if can or done else MUTED
	box(rect,bg,9)
	if can and focus==id: outline(rect.grow(2),GREEN,11,2)
	if busy:
		copy="Running    "+str(floori(fraction()*100.))+"%"
		draw_rect(Rect2(rect.position+Vector2(6.,rect.size.y-6.),Vector2((rect.size.x-12.)*fraction(),3.)),GREEN)
	if done:
		checkmark(rect.position+Vector2(24,rect.size.y*.5),GREEN,11.)
		label(copy,rect.position.x+46,rect.get_center().y+6.,17,bold,GREEN,rect.size.x-58.)
	else:
		label(copy,rect.position.x+9,rect.get_center().y+6.,17,bold,ink,rect.size.x-18.,true)

func cable(connected:bool):
	var center:=Vector2(160,273)
	var gap:=0. if connected else 14.
	var left:=center-Vector2(gap,0)
	var right:=center+Vector2(gap,0)
	draw_line(left-Vector2(81,0),left-Vector2(22,0),INK,7.,true)
	draw_line(right+Vector2(25,0),right+Vector2(79,0),INK,7.,true)
	box(Rect2(left-Vector2(38,13),Vector2(38,26)),GREEN,5)
	box(Rect2(left-Vector2(9,12),Vector2(9,24)),INK,3)
	for i in 3:
		var y:float=-7.+7.*i
		draw_line(left+Vector2(0,y),left+Vector2(13,y),GOLD,4.,true)
	box(Rect2(right-Vector2(0,16),Vector2(35,32)),INK,6)
	for i in 3:
		var x:=float(i)*5.
		draw_line(right+Vector2(x+10,-8),right+Vector2(x+10,8),MUTED,2.,true)
	if connected: checkmark(center+Vector2(0,-3),GREEN,12.)
	else:
		for i in 3:
			var t:=Vector2.from_angle(-PI*.75+i*PI*.25)
			draw_line(center+t*19.,center+t*27.,RUST,2.5,true)

func _trace(x:float,y:float,width:float,live:bool,bad:bool):
	for i in 4:
		draw_line(Vector2(x,y+8.*i),Vector2(x+width,y+8.*i),Color("2b4642"))
	var points:=PackedVector2Array()
	var key:String=bench.tester_key()
	var time:=0. if bench.reduced else elapsed
	if live and key=="display" and bench.testing in Fit.CHECKS:
		var bars:=[Color("fff8de"),GOLD,Color("76ded9"),MINT,Color("d493bb"),Color("e28167"),Color("7298d8")]
		var cell:=width/bars.size()
		for i in bars.size():
			var color:Color=bars[i]
			var level:=1. if bench.reduced else .44+.56*smoothstep(.0,.14,fraction()-float(i)*.113)
			draw_rect(Rect2(x+cell*i,y+2,cell-2.,20.),color*Color(level,level,level,1.))
		return
	for i in 100:
		var u:=i/99.
		var t:=u*PI*5.+time*2.1
		var v:=.5
		if live:
			match key:
				"thermal": v=.18+(.72 if bad else .38)*smoothstep(.08,.82,u)+.038*sin(t*2.)
				"display": v=.23 if fmod(t,4.)<2. else .78
				"signal": v=.51+.37*signf(sin(t))+.026*sin(t*4.)
				"audio": v=.50+.38*sin(t*2.)*cos(t*.35)+.09*sin(t*5.)
				_: v=.36+.49*maxf(0.,sin(t*1.39))**6.
			if bad: v+=.08*sin(t*8.)
		points.append(Vector2(x+u*width,y+25.-v*24.))
	draw_polyline(points,GOLD if bad or not live else MINT,1.9,true)

func _measurement()->String:
	var u:=fraction()
	var action:String=bench.testing
	if action=="power": return "Checking startup     %d%%"%floori(u*100.)
	if not bench.wide: return Rules.NAMES[action]+"     %d%%"%floori(u*100.)
	var k:String=bench.r.kind
	var load_test:=action=="load"
	if k in ["console","pc","gpu"] and load_test or k in ["mini","laptop"] and not load_test:
		var limit:float={"console":64.,"pc":61.,"gpu":76.,"mini":59.,"laptop":62.}[k]
		return "Temperature     %d °C"%roundi(lerpf(34.,limit,smoothstep(.04,.92,u)))
	if k=="mini" and load_test: return "Fan speed     %d rpm"%roundi(1100.*smoothstep(.16,.89,u))
	if k=="router" and not load_test: return "%d / 200 packets"%floori(u*200.)
	if k=="synth" and load_test: return "%d / 25 keys"%floori(u*25.)
	if k=="radio" and load_test: return "%d stations found"%floori(u*12.)
	if k=="mouse" and load_test: return "Wheel pulses     %d / 24"%floori(u*24.)
	if k=="reader" and load_test: return "Page turns     %d / 10"%floori(u*10.)
	if k=="arcade" and not load_test: return "Directions     %d / 8"%floori(u*8.)
	return Fit.anchor_name(k,action)+"     %d%%"%floori(u*100.)

func _display():
	var r:Dictionary=bench.r
	var missing:bool=not bench.has_tester()
	var fault:bool=r.stage=="isolate"
	var live:bool=bench.tester_connected or bench.complete()
	var status:="UNPLUGGED"
	if missing: status="ORDERED" if bench.tester_ordered else "NEEDED"
	elif bench.complete(): status="VERIFIED"
	elif r.stage not in ["diagnose","isolate","test"]: status="CASE OPEN" if r.stage=="inside" else "ISOLATED"
	elif live:
		status="READY"
		if fault: status="FAULT"
		if r.stage=="test" and bench.wide and not r.applied: status="FEED OFF"
		if r.tested: status="POWER OK"
		if bench.testing: status="TESTING"
	box(Rect2(16,101,288,91),NIGHT,9)
	var tint:=MINT if live and not fault else GOLD
	draw_circle(Vector2(33,120),4.,tint,true,-1,true)
	label(status,44,125,15,mono,tint,120)
	var name_id:String=Catalog.MODEL[bench.kind()]
	label(name_id,170,125,14,mono,PAPER,123,true)
	_trace(29.,132.,262.,live and (fault or r.tested or bench.testing),fault)
	var reading:="Connect the test lead"
	if missing: reading="Collect at drop-off" if bench.tester_ordered else "Available at the yellow phone"
	elif bench.complete(): reading="All checks recorded"
	elif r.stage not in ["diagnose","isolate","test"]: reading="Return after reassembly"
	elif live:
		reading="Connected"
		if bench.wide and r.stage=="test" and not r.applied: reading="0.00 V     /     Feed isolated"
		if r.tested: reading="Power restored"
		if fault:
			reading="96 °C     /     Overheating" if r.kind=="pc" else "89 °C     /     Airflow blocked" if r.kind=="console" else Catalog.FAULT[r.kind]
		elif bench.testing: reading=_measurement()
		elif r.tested and bench.wide and last in Fit.CHECKS: reading=Fit.PASS[r.kind][Fit.CHECKS.find(last)]
		elif r.tested and not bench.wide:
			reading=tester.guide() if tester.guide() else "Select a control to test"
	label(reading,29,179,15,bold,PAPER,262)

func _body():
	var r:Dictionary=bench.r
	var next:String=bench.next_check()
	match next:
		"":
			cable(false)
			label("Finish the repair first",19,335,21,title,INK,282)
			paragraph("The fixture stays unplugged until every screw is seated.",19,363,282)
			button(ACT,"back","Back to the repair")
		"missing":
			cable(false)
			label("Equipment ordered" if bench.tester_ordered else "Equipment needed",19,328,21,title,RUST,282)
			var tip:="Borrow or buy this tester at the yellow phone, then collect it at drop-off."
			if bench.tester_ordered: tip="Kit has your order. Pick up the tester at drop-off when it arrives."
			paragraph(tip,19,355,282,3)
			button(Rect2(16,419,288,45),"back","Back to the bench")
		"done":
			if bench.wide:
				checkmark(Vector2(35,226),GREEN,14.)
				label("All checks passed",61,234,21,title,INK,242)
				for i in 2:
					var y:=269.+i*61.
					label(Fit.TEST_NAMES[r.kind][i].to_upper(),20,y,14,mono,GREEN,280)
					label(Fit.PASS[r.kind][i],20,y+23.,16,regular,INK,280)
			else:
				checkmark(Vector2(160,263),GREEN,35.)
				label("All checks passed",18,332,22,title,INK,284,true)
				label("Review the results on the ticket.",18,362,16,regular,MUTED,284,true)
			button(DONE,"done","Finish testing")
		"connect":
			cable(false)
			label("Connect the lead",18,326,21,title,INK,284)
			paragraph("Plug this device into the tester to check the reported fault." if r.stage=="diagnose" else "Plug the reassembled device back into its tester.",18,352,284,2)
			button(ACT,"connect","Connect "+bench.tester_name().to_lower())
		"isolate":
			if r.stage=="isolate":
				label("Symptom confirmed",18,237,21,title,RUST,284)
				paragraph(Fit.FAULT[r.kind],18,267,284,3)
				paragraph("Cut power before opening the case.",18,343,284,2)
				button(ACT,"isolate","Disconnect power")
			else:
				cable(true)
				label("Ready to switch on",18,326,21,title,INK,284)
				paragraph("Restore the feed before checking the repair.",18,352,284,2)
				button(ACT,"isolate","Restore power")
		"power":
			cable(true)
			label("Confirm the symptom" if r.stage=="diagnose" else "Verify the repair",18,326,21,title,INK,284)
			paragraph("Check the fault before you open the case." if r.stage=="diagnose" else "Check startup before running each test.",18,352,284,2)
			button(ACT,"power","Run power check")
		_:
			if bench.wide:
				label("Verification",18,235,21,title,INK,284)
				paragraph("Run both checks to verify the repair.",18,265,284,2)
				button(SECONDARY,"load",Fit.TEST_NAMES[r.kind][0])
				button(TERTIARY,"signal",Fit.TEST_NAMES[r.kind][1])
			else:
				tester.draw()
				button(LAMP,"led","Check status light")
	var footer:="Esc    Close tests"
	if bench.testing: footer="Esc    Cancel check"
	elif r.tested: footer="%d of %d checks recorded"%[r.checks.size(),2 if bench.wide else 5]
	label(footer,16,481,14,mono,MUTED,288,true)

func _draw():
	if not enabled(): return
	if not bench.dock_open and "tests" in bench.Lesson.zone_overlap(bench): return
	if instruments.active():
		if bench.dock_open:
			instruments.draw()
		else:
			# Keep the tab at the screen edge while the lens returns. The
			# disappearing sheet never crosses a fastener's hit area.
			draw_set_transform(Vector2(1280.-position.x,0.))
			_tab()
			draw_set_transform(Vector2.ZERO)
		return
	_legacy_draw()

func _tab():
	var hot:=hover=="tab" or focus=="tab"
	var tone:=Hours.ACCENT if hot else Hours.TEXT
	var area:=Rect2(-109.,182.,121.,44.)
	box(area,Hours.RAISED if hot else Hours.PANEL,8,3)
	outline(area,Hours.ACCENT if hot else Hours.HAIR,8)
	var key:String=Bindings.cap(Bindings.label(bench.bindings,KEY_G))
	var cap:=49. if key.length()>1 else 27.
	box(Rect2(-97.,192.,cap,25.),Hours.WELL,4)
	outline(Rect2(-97.,192.,cap,25.),Hours.HAIR,4)
	label(key,-97.,210.,13 if key.length()>3 else 16,mono,tone,cap,true)
	label("Tests",-87.+cap,210.,17,bold,tone,57.)

func _legacy_draw():
	_tab()
	if phase<=0.: return
	box(Rect2(Vector2.ZERO,SIZE),PAPER,13,6)
	label("BENCH TESTS",18,37,15,mono,RUST,218)
	box(Rect2(269,13,33,32),GOLD if hover=="close" else MIST,7)
	for delta in [Vector2(5,5),Vector2(5,-5)]:
		draw_line(Vector2(285.5,29)-delta,Vector2(285.5,29)+delta,INK,2.2,true)
	draw_line(Vector2(17,55),Vector2(303,55),EDGE,1.5)
	label(bench.tester_name(),18,84,23,title,INK,284)
	_display()
	_body()
