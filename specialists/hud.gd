extends Control
## After Hours palette. Screen space is reserved for the current job slip,
## reversible decisions and transcribed evidence. Every test is on hardware.
const Lens=preload("res://specialists/lens.gd")
const C=preload("res://specialists/catalog.gd")
const N=preload("res://specialists/notes.gd")
const Orders=preload("res://campaign/orders.gd")
const Lab=C.Lab
const K=C.Kit
const DARK:=Color("0d2827f6")
const BLACK:=Color("061719f4")
const HUSH:=Color("183d39")
const WARM:=Color("fff9eb")
const GREEN:=Color("b9edce")
const MUTED:=Color("c2d7cb")
const FADE:=Color("91afa3")
const PINE:=Color("2b534b")
const GOLD:=Color("f4c47d")
const ERROR:=Color("ffb291")
const BLUE:=Color("99dce0")
const X:=989.
const W:=265.
const PAD:=18.
const COPY:=W-PAD*2.
const SIDE:=X+PAD
const HEADER:=27.
var driver
var ui
var s:Dictionary
var p:Lens.P
var model:=""
var mode:=""
var guide:=false
var folded:=false
var help:=false
var hover:=""
var focus:=""
var line:=""
var result:=""
var warning:=false
var talking:=""
var tip_time:=.0
var speech_time:=.0
var areas:={}
var blocks:Array[Rect2]=[]
var spills:Array[String]=[]
var _cache:={}
var _size:={}
var _wrap:={}
var stamp:=""
var fresh:=true
var surface:=Rect2()
var physical:Dictionary={}
var measuring:=false
var thermal:GradientTexture2D
var prior_corrections:Dictionary={}
var inspection_copy:=""

# The same parcel can be refitted after an earlier attempt. Count each
# distinct disagreement and each failed card once, just as settlement does.
func charge_count(state:Dictionary)->int:
	return K.count(state.refused|int(prior_corrections.get("refused",0)))+K.count(state.slips|int(prior_corrections.get("slips",0)))

func fee_label(state:Dictionary)->String:
	var basis:=Orders.quote(state.id,state.roll)
	return Orders.Route.cash(Orders.payment(basis,charge_count(state),state.tech),true)

func setup(host):
	driver=host
	ui=host.game.ui
	p=host.platform
	s=p.s
	model=C.label(s.id)
	if K.tier(s.id)==2:thermal=Lens.heat_field()
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func tick(dt:float):
	var active:=tip_time>0. or speech_time>0.
	tip_time=maxf(.0,tip_time-dt)
	speech_time=maxf(.0,speech_time-dt)
	if tip_time<=0.:result=""
	if speech_time<=0.:talking=""
	if active or driver.capture or p.busy():queue_redraw()

func caption(copy:String,seconds:float):
	talking=copy
	speech_time=seconds
	queue_redraw()

func report(copy:String,bad:=false,seconds:=2.6):
	result=copy
	warning=bad
	tip_time=seconds
	queue_redraw()

func hit(point:Vector2)->String:
	for key in areas:
		if areas[key].has_point(point):return key
	if help:return "block"
	for rect in blocks:
		if rect.has_point(point):return "block"
	return ""

func popup(point:Vector2):
	var next:=hit(point)
	if next!=hover:
		hover=next
		queue_redraw()

func _surface(col:Color,r:int,shadow:bool,stroke:bool)->StyleBoxFlat:
	var key:=col.to_html()+str(r)+str(shadow)+str(stroke)
	if not _cache.has(key):
		var st:=StyleBoxFlat.new()
		st.bg_color=col
		st.set_corner_radius_all(r)
		if shadow:
			st.shadow_size=7
			st.shadow_offset=Vector2(0,4)
			st.shadow_color=Color("06141244")
		if stroke:
			st.set_border_width_all(1)
			st.border_color=Color("517570a1")
		_cache[key]=st
	return _cache[key]

func plate(x:float,y:float,w:float,h:float,c:Color,r:=10,shade:=false,outline:=false):
	if not measuring:draw_style_box(_surface(c,r,shade,outline),Rect2(x,y,w,h))

func type_size(text:String,face:Font,px:int)->float:
	var id:=text+"@" + str(face.get_instance_id())+"~"+str(px)
	if not _size.has(id):
		if _size.size()>600:_size.clear()
		_size[id]=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x
	return _size[id]

func memo(text:String,x:float,y:float,px:int,font:Font,c:=WARM,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT):
	if not text or measuring:return
	if width>0.:
		while px>14 and type_size(text,font,px)>width:px-=1
		if type_size(text,font,px)>width+1. and not text in spills:spills.append(text)
	draw_string(font,Vector2(x,y),text,align,width,px,c)

func paragraph(text:String,x:float,y:float,width:=COPY,px:=16,c:=MUTED,spacing:=21.)->float:
	if not text:return y
	var key:=text+str(width)+str(px)
	if not _wrap.has(key):
		if _wrap.size()>96:_wrap.clear()
		var current:=""
		var parts:=PackedStringArray()
		for word in text.split(" ",false):
			var guess:=current+" "+word if current else word
			if current and type_size(guess,ui.normal,px)>width-1.:
				parts.append(current)
				current=word
			else:current=guess
		if current:parts.append(current)
		_wrap[key]=parts
	for row:String in _wrap[key]:
		memo(row,x,y,px,ui.normal,c,width)
		y+=spacing
	return y

func command(key:String,rect:Rect2,txt:String,prime:=false,dull:=false):
	if measuring:return
	var selected:bool=key==hover or key==focus
	var bg:=GREEN if prime else HUSH
	var fg:=DARK if prime else MUTED
	if dull:
		bg=Color("173633")
		fg=FADE
	if selected:
		bg=Color("d3ffe6") if prime else PINE
		fg=BLACK if prime else WARM
	areas[key]=rect
	plate(rect.position.x,rect.position.y,rect.size.x,rect.size.y,bg,8,false,not prime and selected)
	if key==focus:draw_style_box(_focus(),rect.grow(3.))
	memo(txt,rect.position.x+7.,rect.position.y+rect.size.y*.5+5.6,16,ui.medium,fg,rect.size.x-14.,HORIZONTAL_ALIGNMENT_CENTER)

func _focus()->StyleBoxFlat:
	var box:=_surface(Color("00000000"),9,false,false)
	box.set_border_width_all(2)
	box.border_color=GOLD
	return box

func segment(y:float,x:=SIDE,w:=COPY):
	if not measuring:draw_line(Vector2(x,y),Vector2(x+w,y),Color("4a706558"),1.)

func _title():
	var label:String=N.TRACK[K.tier(s.id)]+"   /   "+("Engineering" if s.tech else "Cozy")
	var w:=maxf(type_size(model,ui.display_font,21),type_size(label,ui.medium,15))+40.
	var card:=Rect2(26.,HEADER,w,69.)
	blocks.append(card)
	plate(card.position.x,card.position.y,w,69.,DARK,13,true,true)
	memo(label,45.,HEADER+23.,15,ui.medium,GREEN)
	memo(model,45.,HEADER+51.,21,ui.display_font)
	# A rebound key can be a word. Grow the strip toward the mat and keep
	# every painted shortcut inside its own pointer and keyboard target.
	var hint_text:String=driver.key(KEY_H)+"  Guide"
	var log_text:String=driver.key(KEY_J)+"  Log"
	var hint_w:=maxf(95.,ceilf(type_size(hint_text,ui.medium,16))+16.)
	var log_w:=maxf(71.,ceilf(type_size(log_text,ui.medium,16))+16.)
	var back_w:=maxf(91.,ceilf(type_size("Esc  Back",ui.medium,16))+16.)
	var strip:=16.+3.*6.+53.+hint_w+log_w+back_w
	var left:=X+W-strip
	plate(left,HEADER,strip,52.,DARK,13,true,true)
	blocks.append(Rect2(left,HEADER,strip,52.))
	command("keys",Rect2(left+8.,HEADER+7.,53.,38.),"F1")
	var x:=left+67.
	command("hint",Rect2(x,HEADER+7.,hint_w,38.),hint_text,guide)
	x+=hint_w+6.
	command("log",Rect2(x,HEADER+7.,log_w,38.),log_text)
	x+=log_w+6.
	command("exit",Rect2(x,HEADER+7.,back_w,38.),"Esc  Back")

func output(i:int,history:=false)->int:
	var use_current:bool=s.signed and not history
	var samples:int=s.survey
	if use_current:samples=s.proof if N.complete(s) else p.intermediate
	if not samples&(1<<i):return -1
	return N.trial_value(s,i,use_current)

func _trial_table(y:float,history:bool)->float:
	memo("SETTING",SIDE,y,14,ui.heavy,FADE)
	memo("PATH",SIDE+78.,y,14,ui.heavy,FADE)
	memo("REF",SIDE+123.,y,14,ui.heavy,FADE,46.,HORIZONTAL_ALIGNMENT_RIGHT)
	memo("NOW" if not history else "IN",SIDE+180.,y,14,ui.heavy,FADE,47.,HORIZONTAL_ALIGNMENT_RIGHT)
	y+=13.
	for i in 3:
		var reference:=K.standard(s.id,i)
		var observed:=output(i,history)
		var captured:=observed!=-1
		var seen:="—" if not captured else str(observed)
		var live:bool=p.most_recent==i and not s.isolated
		var shade:Color=GREEN if observed==reference else GOLD
		if not captured:shade=FADE
		if live:plate(SIDE-5.,y,COPY+10.,31.,HUSH,6)
		memo(K.mark(s.id,i),SIDE,y+21.,16,ui.medium,WARM,75.)
		memo(K.codes(K.path(s.id,i)).replace(" ",""),SIDE+78.,y+21.,15,ui.mono,MUTED,44.)
		memo(str(reference),SIDE+123.,y+21.,17,ui.mono,MUTED,46.,HORIZONTAL_ALIGNMENT_RIGHT)
		memo(seen,SIDE+180.,y+21.,17,ui.mono,shade,47.,HORIZONTAL_ALIGNMENT_RIGHT)
		y+=32.
	return y

func _output(y:float)->float:
	if mode=="test":
		var complaint:="Intermediate test. Switch off to finish the remaining repairs." if s.signed else C.description(s.id,s.roll)
		y=paragraph(complaint,SIDE,y)+5.
	elif mode=="retest":
		y=paragraph("Check every setting against the reference.",SIDE,y)+5.
	elif mode=="verified":
		var note:="All three outputs match. The service record is ready."
		if s.id=="beacon":note="Three clear replies. The same nine stars as the moving atlas."
		y=paragraph(note,SIDE,y)+5.
	memo("Output   ·   "+K.unit(s.id),SIDE,y,16,ui.medium,GREEN)
	y=_trial_table(y+27.,false)
	segment(y+5.)
	y+=32.
	if mode=="verified":
		var n:=charge_count(s)
		memo("Corrections",SIDE,y,16,ui.medium,MUTED)
		memo(str(n),SIDE+148.,y,17,ui.mono,GOLD if n else GREEN,78.,HORIZONTAL_ALIGNMENT_RIGHT)
		y+=29.
		memo("On return",SIDE,y,16,ui.medium,MUTED)
		memo(fee_label(s),SIDE+97.,y,17,ui.mono,GREEN,COPY-97.,HORIZONTAL_ALIGNMENT_RIGHT)
		command("finish",Rect2(SIDE,y+18.,COPY,42.),"Return to contracts",true)
		return y+63.
	y=paragraph(N.DEVICE[s.id],SIDE,y,COPY,16,WARM)
	if mode=="test" and not s.signed:y=paragraph("A normal result clears every module in that path.",SIDE,y+8.)
	if N.complete(s) and s.proof==0:y=paragraph("Disconnecting resets this check.",SIDE,y+9.)
	return y

func _hatch(y:float)->float:
	var total:=C.lock_count(s.id)
	var n:=K.count(s.locks)
	var closing:=N.complete(s)
	memo("Secured" if closing else "Released",SIDE,y,16,ui.medium,GREEN)
	memo(str(total-n if closing else n)+" / "+str(total),SIDE+129.,y,18,ui.mono,WARM,95.,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in total:
		var step:=COPY/total
		var held:=bool(s.locks&(1<<i))!=closing
		plate(SIDE+i*step,y+13.,step-3.,6.,GREEN if held else PINE,3)
	y+=52.
	y=paragraph(N.next_step(s,p.pane,p.glass,guide),SIDE,y,COPY,16,WARM)
	if not N.complete(s):
		y=paragraph("A loose keeper points left. Tighten clockwise to seal the cover.",SIDE,y+8.)
	if driver.game.assist:y=paragraph("You can also hold a keeper or the centre grip.",SIDE,y+8.)
	return y

func _modules(y:float)->float:
	var done:=N.complete(s)
	if not s.signed:
		memo("Arrival   ·   "+K.unit(s.id),SIDE,y,16,ui.medium,GREEN)
		y=_trial_table(y+25.,true)+21.
	memo("MODULE",SIDE,y,14,ui.heavy,FADE)
	memo("REF",SIDE+128.,y,14,ui.heavy,FADE,45.,HORIZONTAL_ALIGNMENT_RIGHT)
	memo("IN" if s.signed else "READ",SIDE+178.,y,14,ui.heavy,FADE,47.,HORIZONTAL_ALIGNMENT_RIGHT)
	y+=9.
	for i in 3:
		var marked:=bool(s.marked&(1<<i))
		var fixed:=bool(s.fixed&(1<<i))
		var scanned:=bool(s.scans&(1<<i))
		var r:=Rect2(SIDE-5.,y,COPY+10.,42.)
		var key:="mark"+str(i)
		var bg:=PINE if marked else HUSH
		if not s.signed and not measuring:
			areas[key]=r
			if key==focus:draw_style_box(_focus(),r.grow(2.))
			if key==hover:bg=Color("41685a")
		plate(r.position.x,y,r.size.x,42.,bg,7)
		if marked:
			plate(SIDE,y+9.,24.,24.,GREEN if fixed else GOLD,5)
			memo("✓" if fixed else K.CODES[i],SIDE,y+26.,16,ui.heavy,BLACK,24.,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			plate(SIDE,y+9.,24.,24.,BLACK,5,false,true)
			memo(K.CODES[i],SIDE,y+26.,16,ui.heavy,MUTED,24.,HORIZONTAL_ALIGNMENT_CENTER)
		memo(K.module(s.id,i),SIDE+30.,y+26.,16,ui.medium,WARM,94.)
		memo(str(K.standard_scan(s.id,s.roll,i)),SIDE+128.,y+26.,16,ui.mono,MUTED,45.,HORIZONTAL_ALIGNMENT_RIGHT)
		memo(str(N.scan_value(s,i,false)) if scanned else "—",SIDE+178.,y+26.,16,ui.mono,WARM,47.,HORIZONTAL_ALIGNMENT_RIGHT)
		y+=47.
	var t:=K.tier(s.id)
	memo("%s    ±%d %s"%[K.QUANTITIES[t],K.BANDS[t],K.OBS_UNITS[t]],SIDE,y+19.,15,ui.medium,MUTED)
	y+=50.
	if s.signed:
		y=paragraph("All modules returned. Lower the cover." if done else "Pull a marked catch towards you. The card turns over in the service well.",SIDE,y,COPY,16,WARM)
		return y
	var issue:=C.next_evidence(s)
	var rejected:=N.posted(s)
	var text:=issue if issue else N.conclusion(s)
	if rejected:text=N.review(s)
	elif not issue and not s.tech and guide:text=N.next_step(s,p.pane,p.glass,true)
	if not measuring:inspection_copy=text
	y=paragraph(text,SIDE,y,COPY,16,WARM)
	var active:bool=not issue and s.marked!=0 and not rejected
	command("sign",Rect2(SIDE,y+4.,COPY,41.),"Check your selection" if rejected else "Record diagnosis",active,not active)
	return y+48.

func _scanner(y:float)->float:
	var grade:=K.tier(s.id)
	var i:=p.pane
	plate(SIDE-4.,y-19.,COPY+8.,38.,HUSH,7)
	memo("Module "+K.CODES[i]+"   ·   "+K.module(s.id,i),SIDE+8.,y+6.,17,ui.heavy,WARM,COPY-16.)
	y+=49.
	y=paragraph(N.SCAN[grade],SIDE,y,COPY,16,WARM)+14.
	var mark:=K.standard_scan(s.id,s.roll,i)
	memo("Reference",SIDE,y,16,ui.medium,MUTED)
	memo("%d ±%d %s"%[mark,K.BANDS[grade],K.OBS_UNITS[grade]],SIDE+81.,y,17,ui.mono,WARM,COPY-81.,HORIZONTAL_ALIGNMENT_RIGHT)
	segment(y+14.)
	y+=46.
	memo(K.QUANTITIES[grade],SIDE,y,16,ui.medium,MUTED)
	memo(p.glass if p.glass else "—",SIDE+88.,y,20,ui.mono,WARM,COPY-88.,HORIZONTAL_ALIGNMENT_RIGHT)
	y+=37.
	var info:String=N.PRINCIPLE[grade]
	if s.signed:
		info="Tune again for the current reading. The log keeps the arrival value."
		if p.glass:info="The display shows the current reading. The log keeps the arrival value."
	y=paragraph(info,SIDE,y)
	command("retract",Rect2(SIDE,y+9.,COPY,42.),"Return to board",p.glass!="")
	return y+56.

func _well(y:float)->float:
	var i:int=s.tray
	var active:=N.active_tools(s)
	var kind:=K.repair(s.id,i)
	memo("Module "+K.CODES[i]+"   ·   "+Lab.TITLES[kind],SIDE,y,16,ui.medium,GREEN,COPY)
	y=paragraph(N.controls(s),SIDE,y+32.,COPY,16,WARM)+11.
	if active and kind in ["weave","bridge"]:
		memo("PATH",SIDE,y,14,ui.heavy,FADE)
		y+=15.
		var route:=Lab.sequence(s,i)
		for n in route.size():
			var spacing:=COPY/route.size()
			var done:bool=n<s.work[i]
			plate(SIDE+n*spacing,y,spacing-4.,34.,GREEN if done else HUSH,6)
			memo(str(route[n]+1),SIDE+n*spacing,y+23.,18,ui.mono,BLACK if done else WARM,spacing-4.,HORIZONTAL_ALIGNMENT_CENTER)
		y+=64.
	if active:
		segment(y-11.)
		var rule:="A missed point or failed SET counts once per card." if kind in ["weave","bridge"] else "A failed check counts once per card."
		y=paragraph("Use SET to verify, then FIT to return the part. "+rule,SIDE,y+14.)
	else:
		segment(y-7.)
		y=paragraph("The other modules stay in the instrument.",SIDE,y+21.)
	if s.signed and charge_count(s)>0:
		memo("Current fee    "+fee_label(s),SIDE,y+11.,16,ui.heavy,WARM,COPY)
		y+=26.
	return y

func _contents(start:float)->float:
	match mode:
		"reader":return _scanner(start)
		"well":return _well(start)
		"hatch":return _hatch(start)
		"test","retest","verified":return _output(start)
		"modules":return _modules(start)
	return start

func _panel():
	if folded and mode!="verified":return
	var y:=107.
	measuring=true
	var h:=ceilf(_contents(y+73.)-y+17.)
	measuring=false
	surface=Rect2(X,y,W,h)
	blocks.append(surface)
	plate(X,y,W,h,DARK,14,true,true)
	memo(N.title(s,p.pane),SIDE,y+36.,21,ui.display_font,WARM,COPY)
	segment(y+49.)
	var bottom:=_contents(y+73.)
	if bottom>y+h-2. or y+h>697.:
		var overrun:="height "+mode+" "+str(int(y+h))
		if overrun not in spills:spills.append(overrun)

func _guidance():
	var live:Dictionary=driver.hovered
	var held=driver.capture
	if p.busy() or s.proof==7:return
	for spot in driver.reach.hits:
		var selected:bool=live and live.key==spot.key
		if held:selected=held.hit.key==spot.key
		if not guide and not selected:continue
		if held and not selected:continue
		var pt:Vector2=spot.point
		if held and selected:pt=held.hit.point
		if hit(pt)!="":continue
		var r:float=clampf(spot.radius+5.,17.,69.)
		var c:=GREEN if selected else GOLD
		if selected or guide:
			for i in 4:
				var a:float=i*PI*.5+.25
				draw_arc(pt,r,a,a+1.04,14,BLACK,5.,true)
				draw_arc(pt,r,a,a+1.04,14,c,2.3 if selected else 1.8,true)
			if spot.feel in ["clockwise","counter"]:
				var d:float=1. if spot.feel=="clockwise" else -1.
				draw_line(pt+Vector2(-6*d,-r-5),pt+Vector2(6*d,-r),c,2.4,true)
				draw_line(pt+Vector2(-6*d,-r+5),pt+Vector2(6*d,-r),c,2.4,true)
			if held and held.hit.feel not in held.CLICK:
				draw_arc(pt,r+6.,-PI*.5,-PI*.5+TAU*held.amount,36,GREEN if held.ready else GOLD,3.3,true)
		if selected and not driver.focus and not held and not result and not talking:
			var w:=clampf(type_size(spot.verb,ui.medium,15)+29.,90.,233.)
			plate(27.,108.,w,32.,BLACK,9,true)
			memo(spot.verb,35.,130.,15,ui.medium,WARM,w-16.,HORIZONTAL_ALIGNMENT_CENTER)

func _bottom():
	if s.proof==7 and talking=="":return
	var lead:="" if help else result
	var caution:=warning
	if driver.capture and (driver.capture.keyboard or not driver.capture.ready):
		lead=driver.capture.message()
		caution=false
	if not lead and not talking and driver.focus:
		lead=driver.focus_hint()
		caution=false
	if not lead and not talking and not p.busy():
		if mode=="modules" and not s.signed or (mode=="test" and s.survey):
			lead=N.next_step(s,p.pane,p.glass,guide)
			caution=false
		if folded and mode not in ["verified"]:
			lead=N.next_step(s,p.pane,p.glass,guide)
			caution=false
	if talking:lead=talking
	elif lead==inspection_copy:return
	if not lead:return
	var max_w:=915.
	var w:=minf(max_w,type_size(lead,ui.medium,16)+39.)
	var y:=644.
	var x:=32.
	var speech:=talking!=""
	plate(x,y,w,48.,BLACK if speech else DARK,11,true,true)
	memo(lead,x+17.,y+30.,16,ui.medium,WARM if speech else (ERROR if caution else MUTED),w-34.)

func _instructions():
	areas.clear()
	blocks.clear()
	draw_rect(Rect2(.0,.0,1280.,720.),Color("03121282"))
	plate(306.,87.,667.,548.,DARK,16,true,true)
	memo("At the service bench",343.,141.,28,ui.display_font)
	memo("Shift paused    ·    Use the controls on the instrument itself.",343.,179.,17,ui.medium,GREEN)
	var rows:=[
		["Drag with the left button","Turn, slide or lift a part"],
		["Right-drag   ·   Wheel","Pan towards an edge or zoom"],
		[driver.key(KEY_R)+"   ·   "+driver.key(KEY_H)+"   ·   "+driver.key(KEY_J),"Reset view, toggle guide or fold the log"],
		["Tab   ·   Shift + Tab","Select a control or button"],
		["Arrow keys   ·   Enter","Arrows adjust. Enter presses or confirms."],
		["F3","Open the log and hear or read a hint"],
		["Esc","Cancel a move, back out or leave the bench"]
	]
	var y:=217.
	for row in rows:
		memo(row[0],343.,y,16,ui.heavy,WARM,236.)
		memo(row[1],592.,y,16,ui.normal,MUTED,351.)
		segment(y+15.,343.,590.)
		y+=38.
	memo("A failed reading implicates at least one module on its path.",343.,497.,16,ui.medium,WARM)
	var tip:="Record your diagnosis before changing any part." if s.tech else "The guide can reveal suspects once your evidence is conclusive."
	memo(tip,343.,523.,16,ui.medium,WARM,590.)
	command("keys",Rect2(343.,557.,590.,42.),"Return to bench",true)

func _draw():
	if not is_instance_valid(driver) or not p or not s:return
	mode=N.mode(s,p.pane)
	inspection_copy=""
	areas.clear()
	blocks.clear()
	Lens.plate(self,p,thermal)
	_title()
	_panel()
	_guidance()
	if help:_instructions()
	if not help or talking:_bottom()

