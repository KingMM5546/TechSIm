extends RefCounted
## A quiet postscript inside the career book. The only cash transaction
## is the second, explicitly priced button on the funding review.
const Survey=preload("res://campaign/survey.gd")
const Firm=preload("res://campaign/firm.gd")
const Plate=preload("res://campaign/sky_plate.gd")
const Orders=preload("res://campaign/orders.gd")
const Lab=preload("res://specialists/catalog.gd")
const Line=preload("res://campaign/line.gd")
const Schools=["","Port recovery","Field station","Orbital lab"]
const SUPPORT=["","a portable receiver","a weather instrument","a flight instrument"]

func _plate(u,which:int,rect:Rect2,done:=false,quality:=0):
	var mount:Panel=u.box(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color("14212c"),11)
	mount.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var plate:=Plate.new()
	mount.add_child(plate)
	u.ui.rect(plate,0,0,rect.size.x,rect.size.y)
	plate.stage(which,done,quality==2)
	return plate

func _summary(u,p:Dictionary):
	u.kicker("Pine Street school   /   After hours",60,114,570)
	u.head("Sky survey",58,137,585,39)
	if Survey.count(u.c)>0:u.button("Print album   ·   "+str(mini(6,Survey.count(u.c)))+" / 6",album.bind(u,int(u.c.survey.wall)),948,129,272,46)
	_plate(u,p.field,Rect2(60,210,646,363))
	u.kicker("Field %02d   /   Tour %02d"%[p.index%6+1,1+floori(p.index/6.)],61,595,480,u.GOLD)
	u.text(Survey.letter(p),61,629,630,79,18,u.INK)

func overview_note(p:Dictionary)->String:
	var hand:=Lab.label(p.id)
	var help:String=Orders.TIERS[p.tier]
	if p.ready:return "The school has two exposures ready to align."
	if p.hand:return "The school has its "+hand+". Finish the "+help+" work for the next print."
	if Survey.supported(p):return "The school has its support equipment. Return the "+hand+" by hand to finish the set."
	return "The school needs the "+hand+" and support from "+help+"."

static func support_hint(d:Dictionary,p:Dictionary)->String:
	var c:Dictionary=d.career
	var route:String=Orders.TIERS[p.tier]
	var active:bool=c.active and c.active.ticket.tier==p.tier
	if active:return "Your current "+route+" case counts. Finish it at the specialist bench."
	if d.phase!="open":return "Open for business to ship "+route+" mail or take a matching case."
	var mail:bool=c.lot and c.lot.owner==""
	var working:bool=mail and c.lot.tier==p.tier
	if working:
		return "A matching parcel is on the line. "+("Keep playing to let the crew finish." if c.auto else "Choose Run line to finish it.")
	var full:bool=c.today+int(mail)>=Line.LIMIT[c.machines]
	var closed:=Orders.intake_closed(d)
	if full and closed:return "Mail is full and intake has closed. Both reopen next shift."
	if full:return "Mail is full. Return a "+route+" case by hand or wait for the next shift."
	if closed:return "Intake has closed. "+("Set mail to "+route+"." if c.auto else "Start the line and choose "+route+" mail.")
	return "Set mail to "+route+" or return one matching case by hand."

func brief(u):
	if not u.g.d.career.homecoming:return
	u.intro(4,u.overview)
	var p:=Survey.progress(u.d)
	_summary(u,p)
	var booked:=Survey.paid(u.c)
	var lead:Button
	if not booked:
		u.kicker("Optional project",754,212,449,u.GREEN)
		u.head("Sponsor a night",752,242,469,31)
		u.text("Fund tonight’s exposure, then return the equipment below. Earlier repairs don’t count.",755,310,455,102,19,u.INK)
		u.stats("By hand",Lab.label(p.id),755,418,465)
		u.stats("Crew or hand bench",Schools[p.tier],755,456,465)
		u.rule(755,502,465)
		u.stats("Telescope time",u.dollars(p.price),755,518,465,true)
		lead=u.button("Review funding",review.bind(u),755,586,465,51,true)
		u.words("No deadline. Rent and parts stay covered.",756,650,462,32,16,u.FADE)
	else:
		u.kicker("Instruments for the school",755,211,457)
		u.stats(Lab.label(p.id),"Back in the lab" if p.hand else "By hand",755,259,464,p.hand)
		u.bar(756,298,460,1. if p.hand else 0.)
		var work:Button=u.button("Returned" if p.hand else "Review case",u.case_file.bind(p.id),755,320,463,45,not p.hand,not p.hand)
		if not p.hand:lead=work
		var handled:=Survey.supported(p)
		u.stats(Schools[p.tier],"Delivered" if handled else "Crew    %d / %d"%[p.sent,p.qty],755,391,465,handled)
		u.bar(755,430,462,1. if p.manual else float(p.sent)/p.qty)
		if not handled:
			u.text(support_hint(u.d,p),755,459,462,74,17,u.INK)
			var resume:bool=u.c.active and u.c.active.ticket.tier==p.tier
			var auto:Button=u.button("Production line",u.automation,755,533,223,45,p.hand and not resume)
			var hand:Button
			if resume:hand=u.button("Resume case",u.case_file.bind(u.c.active.ticket.id),992,533,227,45,p.hand)
			else:hand=u.button("Choose a case",u.show_group.bind(p.tier),992,533,227,45)
			if not lead:lead=hand if resume else auto
		else:
			u.text("The school received "+SUPPORT[p.tier]+(" from your bench." if p.manual else " from the line."),755,461,462,80,18,u.INK)
		var develop:Button=u.button("Align exposures",darkroom.bind(u),755,615,464,49,p.ready,p.ready)
		if p.ready:
			u.text("Both plates are ready in the darkroom.",755,547,462,59,18,u.GREEN)
			lead=develop
	u.finish_controls(lead)

func review(u):
	if Survey.paid(u.c):brief(u);return
	u.intro(4,brief.bind(u))
	var go_back:Button=u.buttons.back()
	var p:=Survey.plan(u.d)
	u.title("Pine Street school    /    Sky survey","Book the telescope")
	_plate(u,p.field,Rect2(60,210,576,324))
	u.text("The school keeps this contribution. Your crew can keep working on other jobs between observations.",61,570,543,90,18,u.INK)
	u.kicker("What the school needs",693,207,519)
	u.text("After funding, do both in either order.\n• Return the "+Lab.label(p.id)+" by hand.\n• Ship %d %s jobs on the line or return one by hand."%[p.qty,Orders.TIERS[p.tier]],693,247,518,129,19,u.INK)
	var reserve:=Firm.reserve(u.d)
	u.stats("In the till",u.dollars(u.d.cents),693,385,521)
	u.stats("Rent and supplier reserve",u.dollars(reserve),693,421,521)
	u.stats("Telescope time",u.dollars(p.price),693,457,521)
	u.rule(693,503,521)
	var need:int=reserve+p.price-u.d.cents
	u.stats("Still needed" if need>0 else "Left beyond reserve",u.dollars(absi(need)),693,526,521,true,need>0)
	u.button("Fund for "+u.dollars(p.price),fund.bind(u,p.index),693,602,521,53,true,Survey.error(u.d,p.index).is_empty())
	u.finish_controls(go_back)

func fund(u,index:int):
	if u.reject(Survey.fund(u.d,index)):return
	u.g.persist()
	u.g.cues.play("paid")
	brief(u)
	u.ui.toast("The school has booked the telescope.")

func darkroom(u):
	var p:=Survey.progress(u.d)
	if not p.ready:brief(u);return
	u.intro(4,brief.bind(u))
	u.title("Sky survey    /    Registration","Align the two exposures")
	u.right("Field %02d    /    %s"%[p.index%6+1,"Engineering" if u.d.tech else "Cozy"],857,137,360,56,17,u.GREEN)
	var plate:Plate=_plate(u,p.field,Rect2(60,208,738,415))
	u.words("Drag the image or use arrow keys. Hold Shift for ten pixels.",60,638,731,34,17,u.FADE)
	u.kicker("Moving plate",842,211,372)
	u.text("Move each gold cross into its blue ring. Rotate with the wheel or bracket keys.",842,245,375,85,17,u.INK)
	var shift:Label=u.words("",842,340,373,32,17,u.GREEN)
	u.button("Turn left",plate.step.bind(0,0,-1),842,389,178,43)
	u.button("Turn right",plate.step.bind(0,0,1),1032,389,185,43)
	var status:Label=u.words("",843,459,372,33,18,u.INK)
	var comment:Label=u.text("",843,502,370,84,17,u.FADE)
	var reset:Button=u.button("Reset",plate.clear,843,591,111,49)
	var expose:Button=u.button("Make print",print_field.bind(u,p.index,plate),965,591,252,49,true)
	plate.adjusted.connect(_read.bind(u,status,shift,comment,expose,reset))
	plate.settled.connect(_settle.bind(u.g,u.d.career,p.index))
	plate.registration(u.d)
	u.finish_controls(expose if not expose.disabled else u.buttons[-4])

func _settle(game,record:Dictionary,index:int):
	if not is_instance_valid(game) or not game.is_inside_tree() or game.exiting:return
	if not game.d.has("career") or not is_same(game.d.career,record):return
	if Survey.paid(record) and Survey.count(record)==index:game.persist()

func _read(v:Vector3i,u,status:Label,shift:Label,hint:Label,expose:Button,reset:Button):
	var radius:=Survey.drift(u.d,v)
	var limit:=Survey.tolerance(u.d)
	var hit:=radius<=limit
	u.c.survey.job.shift=v
	shift.text="X  %+d     Y  %+d     Turn  %+d°"%[v.x,v.y,v.z]
	status.text="Edge drift   %.1f px    /    %.0f px limit"%[radius,limit]
	status.add_theme_color_override("font_color",u.GREEN if hit else u.GOLD)
	if is_zero_approx(radius):hint.text="Exact registration. The school will stamp this print in gold."
	elif hit:hint.text="Ready to print. Reach zero drift for a gold stamp."
	elif radius<6.:hint.text="Nearly there. Tap the arrow keys for a single pixel at a time."
	else:hint.text="If the outer stars trail in different directions, adjust the angle."
	var available:bool=not expose.disabled
	expose.disabled=not hit
	reset.disabled=v==Vector3i.ZERO
	if hit and not available and u.g.active_window:u.g.cues.play("pickup")
	if not hit and expose.has_focus():u.buttons[-4].grab_focus()

func print_field(u,index:int,plate:Plate):
	if plate.held:return
	if u.reject(Survey.develop(u.d,index,plate.change)):return
	u.g.persist()
	u.g.cues.play("paid")
	u.g.sync_world()
	album(u,u.c.survey.wall)

func album(u,which:int):
	if not u.c.has("survey") or not u.c.survey.quality[which]:brief(u);return
	u.intro(4,brief.bind(u))
	var s:Dictionary=u.c.survey
	u.title("Pine Street school    /    Print album",Survey.TITLE[which])
	var total:=mini(6,s.prints)
	u.right("%d of 6 discovered    ·    %d gold"%[total,s.quality.count(2)],801,139,412,44,17,u.GREEN)
	_plate(u,which,Rect2(60,208,673,379),true,s.quality[which])
	u.text(Survey.STORY[which],61,614,649,86,19,u.INK)
	u.kicker("School collection",780,208,431)
	var focus:Button
	for i in Survey.COUNT:
		var available:bool=s.quality[i]>0
		var copy:String=Survey.TITLE[i] if available else "Undeveloped"
		if s.quality[i]==2:copy+="    ·    Gold"
		var b:Button=u.button("%02d      %s"%[i+1,copy],album.bind(u,i),779,241+i*47.,438,41,which==i,available,17,which!=i)
		if i==which:focus=b
	var on_wall:bool=s.wall==which
	u.button("Hanging at Tramworks" if on_wall else "Hang at Tramworks",hang.bind(u,which),779,545,438,46,false,not on_wall)
	u.button("View print",enlarge.bind(u,which),779,612,196,48,true)
	u.button("Sky survey",brief.bind(u),987,612,230,48)
	u.finish_controls(focus)

func hang(u,which:int):
	if u.reject(Survey.hang(u.d,which)):return
	u.g.persist()
	u.g.sync_world()
	u.g.cues.play("notes")
	album(u,which)

func enlarge(u,which:int):
	var back:=album.bind(u,which)
	u.begin(back,4)
	var plate:Plate=_plate(u,which,Rect2(0,0,1280,720),true,u.c.survey.quality[which])
	u.color_wash(0,578,1280,142,[.0,1.],[Color("03122300"),Color("031523f4")],true)
	u.head(Survey.TITLE[which],58,616,630,36)
	var toggle:Button=u.button("Hide lines",Callable(),865,627,191,46)
	toggle.pressed.connect(_trace.bind(plate,toggle))
	u.finish_controls(u.button("Back",back,1069,627,150,46))

func _trace(plate:Plate,b:Button):
	plate.trace(not plate.traced)
	b.text="Hide lines" if plate.traced else "Show lines"

func wall(u):
	u.begin(u.close,4)
	var mounted:int=u.c.get("survey",{}).get("wall",-1)
	var number:=mounted if mounted>=0 else 3
	var quality:int=u.c.survey.quality[mounted] if mounted>=0 else 0
	_plate(u,number,Rect2(0,0,1280,720),mounted>=0,quality)
	u.color_wash(0,373,1280,347,[.0,.73,1.],[Color("04161c00"),Color("061621ee"),Color("04161bfc")],true)
	u.kicker("Pine Street school   /   Tramworks",59,483,648)
	u.head(Survey.TITLE[mounted] if mounted>=0 else "A window on the sky",57,517,690,39)
	var description:="I fixed the switch on the school telescope. They sent this over as a thank-you. One day I’d like to help them build a new one."
	if mounted>=0:description=Survey.STORY[mounted]
	elif u.c.homecoming:description="The science teacher phoned. The kids want to photograph the lights that appeared over our street. They need a little help."
	u.text(description,59,586,673,115,20,u.INK)
	if u.c.homecoming:
		var show:Callable=album.bind(u,mounted) if mounted>=0 else brief.bind(u)
		u.button("Print album" if mounted>=0 else "Sky survey",show,871,524,342,51,true)
	u.finish_controls(u.button("Back to lab",u.close,871,590,342,51,not u.c.homecoming))
