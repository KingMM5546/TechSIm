extends RefCounted
## A compact witness display. Every contact comes from the live surface.
## Values and button availability come from the fixture, never from drawing.
const Hours=preload("res://ui/meters/after_hours.gd")
const BOUNDS:=Rect2(204.,0.,296.,498.)
const TARGETS:={
	"radio":"3 RF locks + audio","router":"10/10 GW replies",
	"camera":"30 fps · all saved","reader":"1 page per input",
	"tv":"Clean color fields","phone":"Power + data",
	"tablet":"Continuous ink","player":"Play   3150 Hz",
	"speaker":"L + R in 3 bands"}
const LINK:=Rect2(204.,65.,296.,318.)
const LINK_CLOSE:=Rect2(444.,75.,40.,40.)
const LINK_ACTION:=Rect2(220.,312.,264.,52.)
const LIST:=Rect2(218.,11.,97.,40.)
const GUIDE:=Rect2(327.,11.,92.,40.)
const CLOSE:=Rect2(444.,11.,40.,40.)
const TYPE:=Rect2(221.,366.,262.,42.)
const RECORD:=Rect2(221.,426.,262.,52.)
const LCD:=Rect2(221.,107.,262.,107.)

func regions(m)->Dictionary:
	if m.mode in ["connect","isolate"]:
		var actions:={"close":LINK_CLOSE}
		actions[m.mode]=LINK_ACTION
		return actions
	var ids:={"list":LIST,"guide":GUIDE,"close":CLOSE,"record":RECORD}
	if m.mode=="response" and m.kind=="keyboard":ids.type=TYPE
	return ids

func draw(ui):
	if ui.linking():
		_draw_link(ui)
		return
	var h=ui.h
	var m=ui.meter
	var d=ui.deck
	var chosen:String=h.focus if h.focus else h.hover
	_contact(ui,chosen)
	Hours.sheet(h,BOUNDS)
	Hours.rule(h,221.,53.,261.)
	ui._button(LIST,"list","‹  Tests",false)
	ui._button(GUIDE,"guide","Guide",false)
	ui._button(CLOSE,"close","×",false)
	ui.label(ui.heading(m.mode),222.,88.,24,Hours.TEXT,260.)
	h.box(LCD,Hours.WELL,9)
	var value:String=_value(m)
	var wide:bool=m.mode=="response" and m.kind in m.INPUT_DEVICES
	var label:String="LAST INPUT" if m.complete else "LIVE"
	if m.mode=="supply":label="DC   "+m.probe_pair() if m.plugs.red or m.plugs.black else "DC   /   VOLTS"
	if m.mode=="path":label="RESISTANCE"
	if m.mode=="load":label="TARGET   /   %d W"%m.watts
	if m.mode=="visual":label="CUTAWAY"
	ui.mono(label,233.,132.,16,Hours.DETAIL,160.)
	var matrix:bool=wide and m.kind=="keyboard"
	if matrix and (m.missed_count()>0 or m._sticky_space()):
		var legend:="Missed a press" if m.missed_count()>0 else "Stuck down"
		h.draw_circle(Vector2(344.,126.),4.3,Color("ff8743"),true,-1.,true)
		ui.label(legend,356.,132.,16,Hours.ERROR,119.)
	if m.complete and m.mode not in ["response","supply"]:
		ui.mono(m.verdict(),382.,132.,16,Hours.ERROR if m.suspect else Hours.ACCENT,89.,true)
	ui.mono(value,233.,164.,21,Hours.TEXT,240.)
	if wide:
		if m.kind in ["pad","handheld","arcade"]:_contacts(ui)
		else:
			var graph:=Rect2(235.,176.,234.,26.)
			m.grid(graph,12,2)
			m._history_trace(graph,false)
	else:
		var reference:String=m.ref_text().replace("markers","marks")
		var extra:="Ref   "+reference
		if m.mode=="supply":
			var source:="%.2f"%m.rail_samples.input if "input" in m.rail_samples else "—"
			var far:="%.2f"%m.rail_samples.output if "output" in m.rail_samples else "—"
			extra="IN %s   OUT %s"%[source,far]
		elif m.mode=="path":
			var point:={"common":"COM","input":"IN","output":"OUT","":"—"}
			extra="Black %s   Red %s"%[point[m.plugs.black],point[m.plugs.red]]
		elif m.mode=="load":
			extra="Reset breaker" if m.tripped else "No heat rise" if m.complete and not m.has_load() and m.reading.unit=="°C" else "Load sampled" if m.complete else "Load active" if m._load_progress>0. else "Ready"
		elif m.mode=="response" and m.kind in TARGETS:
			extra="Ref  "+TARGETS[m.kind]
		elif m.mode=="response" and m.kind in m.THERMAL_DEVICES:
			match m.kind:
				"laptop":extra="Fans   %d rpm target"%m._target_rpm if m._step_id=="stress" or m._operating_point=="stress" else "8 GB per memory bank"
				"gpu":extra="%d MHz   ·   %d rpm"%[m.live_clock(),roundi(m._speed)] if m._preset>=0 else "Idle   ·   3D   ·   VRAM"
				_:extra="Fan target   %d rpm"%m._target_rpm if m._target_rpm>0. else "Idle before load"
		ui.mono(extra,233.,197.,16,Hours.DETAIL,228.)
	var size:=17
	if matrix:
		while size>15 and h.bold.get_string_size(m.detail,HORIZONTAL_ALIGNMENT_LEFT,-1.,size).x>258.:size-=1
	ui.label(m.detail,222.,244.,size,Hours.TEXT,260. if matrix else 257.)
	h.box(Rect2(222.,256.,260.,4.),Hours.HAIR,2)
	if m.progress>0.:h.box(Rect2(222.,256.,maxf(4.,260.*m.progress),4.),Hours.ACCENT,2)
	var instruction:String=m.sample_text() if m.complete else m.hint
	if m.mode=="response" and m.failed_wake() and m.complete:
		instruction="The receiver has power. Input mapping needs a working link."
	if matrix and ui.keyboard_live and not m.complete:instruction=m.keyboard_prompt(true)
	ui._rows(instruction,Vector2(222.,290.),260.,3,17,Hours.TEXT)
	var hint:String=d.tips.get(chosen,"") if not m.complete else ""
	if m.complete and m.mode in ["response","supply"]:
		# Keep the overall outcome with the interpretation. A healthy final
		# keystroke or source voltage is only one sample in this test.
		var tint:=Hours.ERROR if m.suspect else Hours.ACCENT
		ui.label("Test result",222.,354.,16,Hours.DETAIL,117.)
		ui.mono(m.verdict(),336.,354.,17,tint,143.,true)
	elif not hint and wide:
		match m.kind:
			"pad","arcade","handheld":hint="Idle axes   0%   ·   Travel   ±100%"
			"mouse":hint="One pulse per wheel step"
			"keyboard":hint="Amber stays after a miss" if m.missed_count()>0 else "Reference   0 keys held"
			"synth":hint="Reference tone   440 Hz"
	if hint:ui.label(hint,222.,355.,16,Hours.ACCENT,259.)
	if "type" in regions(m):
		ui._button(TYPE,"type","Stop typing" if ui.keyboard_live else "Use physical keys",false)
	else:
		Hours.rule(h,221.,369.,261.)
		ui.label("Right drag pans   ·   Scroll zooms",222.,389.,16,Hours.DETAIL,260.,false,h.regular)
		ui.label(h.Bindings.label(ui.b.bindings,KEY_R)+"   Fit device",222.,410.,16,Hours.DETAIL,260.,false,h.regular)
	ui._button(RECORD,"record","Record reading")

func _value(m)->String:
	match m.mode:
		"supply","path":return m.note if m.note and m.since<1.25 else m._grade
		"load":
			if m.tripped:return "LIMIT OPEN"
			if m.note and m.since<1.25:return m.note
			if m._load_progress>0.:return m.number(m._simulated,m.reading.unit)
			return "%d W set"%m.setting
		"visual":return m.note if m.note else "Awaiting lens"
		_:return m.note if m.note else "Awaiting input"

func _contact(ui,id:String):
	if not id or not id in ui.deck.areas or ui.deck.panning:return
	var h=ui.h
	var r:Rect2=ui.deck.targets(h.position)[id]
	if id in ["left","right","joystick"] and ui.meter.pressed==id:
		_gate_ring(ui,id,r)
		return
	# The plated jacks have short legends just above their target. Keep
	# focus around the ring, inside the hit area, clear of the printed name.
	if ui.meter.mode in ["supply","path"] and id in ui.meter.TEST_POINTS:
		r=r.grow(-1.5)
	else:r=r.grow(3.)
	var color:Color=Hours.ACCENT if h.armed==id else Hours.TEXT
	if r.size.x>165. or r.size.y>164.:
		var len:=15.
		for a in [-1.,1.]:
			for b in [-1.,1.]:
				var corner:=r.get_center()+Vector2(a,b)*r.size*.5
				ui.line(corner,corner-Vector2(a*len,0.),color,2.)
				ui.line(corner,corner-Vector2(0.,b*len),color,2.)
	else:
		var radius:=7 if ui.meter.kind in ["keyboard","synth"] else roundi(minf(r.size.x,r.size.y)*.4)
		h.outline(r.grow(1.5),Hours.WELL,radius,4)
		h.outline(r,color,radius,2)

func _contacts(ui):
	var h=ui.h
	var m=ui.meter
	var bands:=[]
	if m.kind=="arcade":
		bands=[["Gates",m._banks.joystick,8],["Keys",m.seen,2]]
	else:
		bands=[["L",m._banks.left,4],["R",m._banks.right,4],["D",m._banks.dpad,4],["F",m._banks.face,4]]
	var x:=235.
	for band in bands:
		var label:String=band[0]
		var count:int=band[2]
		var width:float=(47. if label.length()>1 else 14.)
		ui.mono(label,x,196.,16,Hours.DETAIL,width)
		x+=width
		for i in count:
			var active:bool=bool(band[1]&(1<<i))
			var good:=_registered(m,label,i,count) if active else false
			h.box(Rect2(x,184.,7.,12.),Hours.ACCENT if good else Hours.ERROR if active else Hours.HAIR,2)
			x+=9.
		x+=9.

func _draw_link(ui):
	var h=ui.h
	var lead=ui.lead
	var stage:String=ui.meter.mode
	_contact(ui,h.focus if h.focus else h.hover)
	Hours.sheet(h,LINK)
	ui._button(LINK_CLOSE,"close","×",false)
	ui.label(ui.Catalog.MODEL[ui.b.kind()],222.,103.,19,Hours.ACCENT,207.)
	Hours.rule(h,221.,119.,261.)
	var title:String=ui.b.tester_name()
	var action:="Connect lead"
	var message:="Slide the plug left into the socket. Choose a test to check the complaint."
	if lead.removing():
		title="Isolate the device"
		action="Disconnect lead"
		message="Pull the plug to the right to disconnect the supply before opening the case."
	elif lead.restoring():
		title="Restore power"
		action="Restore power"
		message="Switch the hub on to check the repair under power."
	elif ui.b.r.stage=="test":
		message="Slide the plug left into the socket. Repeat the checks for this repair."
	ui.label(title,221.,158.,23,Hours.TEXT,260.)
	ui._rows(message,Vector2(222.,195.),257.,4,18,Hours.DETAIL)
	if lead._drag:
		h.box(Rect2(221.,287.,260.,5.),Hours.HAIR,2)
		h.box(Rect2(221.,287.,maxf(3.,260.*lead._progress),5.),Hours.ACCENT,2)
	ui._button(LINK_ACTION,stage,action)


func _gate_ring(ui,id:String,r:Rect2):
	var m=ui.meter
	var count:=8 if id=="joystick" else 4
	var center:=r.get_center()
	for i in count:
		var dir:=Vector2.from_angle(TAU*i/count)
		var at:=center+dir*(minf(r.size.x,r.size.y)*.5+4.)
		var recorded:bool=bool(m._banks[id]&(1<<i))
		var reached:bool=m._attempts.get(id+"_gate_"+str(i),false)
		var ink:=Hours.ACCENT if recorded and reached else Hours.ERROR if recorded else Hours.DETAIL
		ui.dot(at,7.,Hours.WELL)
		if recorded:ui.dot(at,4.5,ink)
		else:ui.ring(at,4.5,ink)

func _registered(m,label:String,i:int,_count:int)->bool:
	if label in ["L","R","Gates"]:
		var name:String={"L":"left","R":"right","Gates":"joystick"}[label]
		return m._attempts.get(name+"_gate_"+str(i),false)
	var id:="fire" if i==0 else "jump"
	if label=="D":id="dpad"+str(i)
	if label=="F":id="face"+str(i)
	return m._attempts.get(id,false)
