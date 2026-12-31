extends "res://campaign/pages.gd"
## The F4 business book shares the calendar with the walkable stations.
## Each view is rebuilt from the saved account. No money lives in controls.
const Lab=preload("res://campaign/manifest.gd")
const LineView=preload("res://campaign/production.gd")
const Survey=preload("res://campaign/survey.gd")
var observatory:=preload("res://campaign/observatory.gd").new()
var after:Callable
var group:=1
var history_index:=0
var current_id:=""
var production:=LineView.new()
var manifest:=Lab.new()
var active_story:=""
var prev_story:Callable

func open(index:=0):
	if g.practice.active or g.d.phase=="ended" or not g.d.has("career"):return
	if g.life.props.held or g.garage.living.busy():
		ui.toast("Finish what you’re doing before opening the book.",false)
		return
	after=g.pause_page if g.mode=="pause" else (g.desk.board if g.mode=="board" else g.walk)
	group=maxi(1,g.d.career.optics)
	history_index=maxi(0,Firm.gallery(g.d.career).size()-1)
	g.cues.play("board")
	goto(index)

func close():
	g.cues.play("back")
	var go:Callable=after if after.is_valid() else g.walk
	reset()
	go.call()

func goto(index:int):
	match index:
		0:overview()
		1:locations()
		2:contracts()
		3:automation()
		4:memories()
		5:observatory.wall(self)

func intro(index:int,previous:=Callable(),hero:=""):
	var leave:Callable=previous if previous.is_valid() else close
	begin(leave,index,hero)
	nav(goto,leave,"Back" if previous.is_valid() else "Close")

func overview():
	var state:Dictionary=g.d.career
	var shots:=Firm.gallery(state)
	var photo:String=shots.back() if shots else "dusk"
	intro(0,Callable(),photo)
	var number:=Firm.chapter(d)
	var chosen:=Firm.next(d)
	var key:String=chosen[0]
	var idx:int=chosen[1]
	var destination:Callable=contracts
	var extra:Callable
	var heading:=""
	var info:=""
	var action:=""
	var extra_text:=""
	if key in Firm.PRICES:
		var name:String=Firm.COLLECTIONS[key][idx]
		var unmet:=Firm.locks(d,key,idx)
		heading=name
		if key=="deeds" and idx==1 and not d.books.paid:
			info="Return your first repair and put money aside for Sunday. The little computer store on Third is up for sale."
			action="See the store"
		elif unmet:
			info="Next up   ·   "+unmet[0][0]
			if unmet[0][2]>1:info+="   (%d / %d)"%[unmet[0][1],unmet[0][2]]
			info+="\n"+Firm.ABOUT[key][idx]
			action="View requirements"
		else:
			info=Firm.ABOUT[key][idx]
			action="Review "+("purchase" if key=="deeds" else "upgrade")
		destination=review.bind(key,idx,overview)
		if idx==1 and key=="deeds" and not d.home.tier and Growth.level(d)>=2:
			extra=g.renovation.work
			extra_text="Garage upgrades"
		elif c.optics:
			extra=contracts
			extra_text="Find a case"
	elif key=="work":
		group=idx
		heading=Orders.TIERS[idx]
		info="Restore each model at your specialist bench. Still to go\n"+Firm.missing(c,idx)+"."
		action="See available cases"
	elif key=="resume":
		var s:Dictionary=c.active.state
		heading=Instruments.label(s.id)
		info=Instruments.progress(s)+"\n"+Instruments.description(s.id,s.roll)
		action="Open the case file"
		destination=case_file.bind(s.id)
		if c.homecoming:
			extra=sky_survey
			extra_text="Sky survey"
	elif key=="flight":
		heading="One last trial"
		info="Let the crew finish a flight instrument. Set the mail run to Orbital lab and leave the line running during an open shift."
		action="Set the line"
		destination=automation
	elif key=="signal":
		heading="An unmarked parcel"
		info="There’s no customer name, no return address. Three familiar shapes catch the light along the edge of the case."
		action="Inspect the parcel"
		destination=case_file.bind(Orders.LAST)
	elif key=="home":
		heading="Take a moment"
		info="There’s a dog waiting on the couch and a fresh pot of coffee. Go home and tell Bean what happened."
		action="Visit home" if c.site else "Find the couch"
		destination=travel.bind(0) if c.site else g.desk.pin.bind("sofa")
	else:
		var evening:bool=Orders.intake_closed(d) or d.phase=="closed"
		heading="After hours" if evening else ("Open for business" if d.phase=="open" else "Before opening")
		if not c.auto:
			info="The line and reception are paused." if c.counter else "You’re on reception. The line is paused."
		else:
			if d.phase=="open" and not evening:
				info="Staff can take new visits." if c.counter else "You’re on reception. The crew handles mail."
			else:
				info="Staff cover reception and mail next shift." if c.counter else "Next shift, you’ll handle reception and the crew will handle mail."
		if evening:
			info+=" New cases open tomorrow. You can still help the school with its observatory."
		else:
			info+=(" Take an alien case" if d.phase=="open" else " Open to take an alien case")+" or help the school open its observatory."
		if Survey.paid(c):
			var p:=Survey.progress(d)
			info=observatory.overview_note(p)
		elif Survey.count(c):
			var n:=Survey.count(c)
			info="The school has made %d %s so far. Fund another night or visit your collection at Tramworks."%[n,"print" if n==1 else "prints"]
		action="Browse cases"
		extra=sky_survey
		extra_text="Sky survey"
	kicker("Chapter %02d    /    %s"%[number,Album.CHAPTERS[number]],63,188,694)
	head(heading,60,213,580,47)
	text(info,64,300,494,132,20,INK)
	if key in Firm.PRICES:
		var cost:int=Firm.PRICES[key][idx]
		var budget:=maxi(0,d.cents-Firm.reserve(d))
		stats("Beyond rent and parts",dollars(budget)+"  /  "+dollars(cost),64,436,470)
		bar(64,480,470,float(budget)/cost)
	elif key=="work":
		stats("Different models restored","%d / 3"%Orders.breadth(c,idx),64,436,470)
		bar(64,480,470,Orders.breadth(c,idx)/3.)
	var lead:=button(action,destination,64,526,245,50,true)
	if extra.is_valid():button(extra_text,extra,320,526,213,50)
	var ev:Array=Streets.FESTIVALS[Streets.festival(d)]
	var names:=PackedStringArray()
	for id in ev[2]:names.append(Catalog.MODEL[id])
	box(827,417,393,235,Color("071f1df5"),14)
	kicker(Route.weekday(d.day)+"   /   Pine Street",851,437,353)
	head(ev[0],850,462,344,25)
	var reward:="+"+dollars(ev[3])+" per featured device"
	if "pad" in ev[2] and (d.day==1 or d.cursor==0):
		reward="+"+dollars(ev[3])+" each except Maya’s first job"
	text(reward+"\nBy hand   ·   On time   ·   90% or better",851,513,347,66,17,INK)
	rule(851,577,346)
	text("  ·  ".join(names),851,590,345,57,16,GREEN)
	finish_controls(lead)

func locations():
	intro(1)
	title("One business    /    %d of 3 addresses"%(c.deeds+1),"Locations")
	right("Same jobs, shelf and shift at every address",688,153,532,38,17,FADE)
	var first:Button
	for i in 3:
		var x:=60.+393.*i
		var owned:bool=c.deeds>=i
		var here:bool=c.site==i
		var tag:=("Here now" if here else "Owned") if owned else dollars(Firm.SITE_COST[i])
		box(x,225,373,389,SHELL,13)
		picture(SITE_IMAGES[i],x,225,373,208)
		head(Firm.SITES[i],x+18,438,335,25)
		text(Firm.PLACES[i],x+19,486,339,98,17)
		kicker(tag,x+19,574,322,GREEN if owned else GOLD)
		var label:="Current location" if here else ("Travel here" if owned else ("Review purchase" if i==c.deeds+1 else "Buy Pine & Third first"))
		var fn:=travel.bind(i) if owned else review.bind("deeds",i,locations)
		var b:=button(label,fn,x,627,373,46,false,not here and i<=c.deeds+1)
		b.accessibility_name=Firm.SITES[i]+", "+label
		if not first and not b.disabled:first=b
	finish_controls(first)

func travel(site:int,pin:=""):
	if reject(Firm.visit(g.d,site)):return
	g.ui.pinned=""
	g.persist()
	g.cues.play("door_open")
	g.walk()
	if pin and g.garage.station_enabled(pin):
		g.ui.pinned=pin
		g.update_hud()
	g.ui.toast(Firm.SITES[site]+"    ·    "+Route.weekday(g.d.day))
	reset()

func review(key:String,n:int,previous:Callable):
	var id:=Firm.plate(key,n)
	if not id:id=SITE_IMAGES[Crew.SITES[n]]
	intro({"deeds":1,"machines":3,"optics":2}[key],previous)
	var price:int=Firm.PRICES[key][n]
	var name:String=Firm.COLLECTIONS[key][n]
	var owner:bool=n<=c[key]
	var about:String=Firm.ABOUT[key][n]
	picture(id,60,135,570,321)
	kicker({"deeds":"Commercial property","machines":"Production floor","optics":"Specialist equipment"}[key],670,137,542)
	head(name,669,167,549,36)
	text(about,671,233,536,102,19,INK)
	kicker("Requirements",670,347,542)
	var h:=386.
	for need in Firm.prerequisites(d,key,n):
		var met:bool=need[1]>=need[2]
		var verb:String="Ready" if met else ("Needed" if need[2]==1 else "%d / %d"%[need[1],need[2]])
		words(need[0],670,h,420,27,17,INK)
		right(verb,1098,h,121,27,17,GREEN if met else GOLD)
		h+=31.
	stats("In the till",dollars(d.cents),60,480,570)
	stats("Reserved for rent and Kit",dollars(Firm.reserve(d)),60,515,570)
	stats("Purchase price",dollars(price),60,550,570)
	rule(60,592,570)
	var reason:=Firm.error(d,key,n)
	var reserve:=Firm.reserve(d)
	var available:int=d.cents-reserve
	var need:int=price-available
	if owner:
		stats("Available beyond reserve",dollars(maxi(0,available)),60,608,570,true)
	elif need>0:
		stats("Still needed",dollars(need),60,608,570,true,true)
		text("Keep "+dollars(reserve)+" in the till for rent and pending orders.",670,560,543,53,17,FADE)
	else:
		stats("Left in the till",dollars(d.cents-price),60,608,570,true)
		text("House reserve protected. You keep all existing equipment.",670,560,543,53,17,FADE)
	# A second press of Enter after Review must never spend money.
	var cancel:Button=buttons.back()
	button("Already owned" if owner else ("Buy for " if key=="deeds" else "Install for ")+dollars(price),purchase.bind(key,n,previous),670,618,549,49,true,reason.is_empty())
	finish_controls(cancel)

func purchase(key:String,n:int,previous:Callable):
	if reject(Firm.buy(d,key,n)):return
	g.cues.play("paid")
	g.persist()
	g.sync_world()
	var plate:=Firm.plate(key,n)
	if key=="optics":group=n
	if plate:
		var on_done:Callable=locations if key=="deeds" else contracts
		story(plate,on_done)
	else:
		automation()
		ui.toast(Firm.COLLECTIONS[key][n]+" installed.")

func contracts():
	manifest.draw(self,group)

func show_group(n:int):
	group=n
	contracts()

func case_file(id:String):
	current_id=id
	manifest.case_page(self,id)

func cancel_case(id:String,roll:int):
	if reject(Orders.give_back(d,id,roll)):return
	g.persist()
	contracts()
	ui.toast("Beacon repacked. The lab can wait." if id==Orders.LAST else "Case returned. No charge.")

func new_case(id:String,roll:int):
	if reject(Orders.sign(d,id,roll)):return
	g.persist()
	g.cues.play("pickup")
	run_case()

func run_case():
	if reject(Orders.bench_error(g.d)):return
	g.open_specialist()

func back_to_case():
	begin(contracts,2)
	var a:Dictionary=g.d.career.active
	if a and Instruments.solved(a.state):settle()
	elif a:case_file(a.ticket.id)
	else:contracts()

func settle():
	if reject(Orders.settle(d)):return
	g.persist()
	g.cues.play("paid")
	var slip:Dictionary=c.slips.front()
	group=slip.tier
	manifest.receipt(self,slip)

func automation():
	production.draw(self)

func sky_survey():
	observatory.brief(self)

func memories():
	intro(4)
	var photos:=Firm.gallery(c)
	title("From the shoebox","Memories")
	if c.homecoming:button("Sky survey",sky_survey,961,133,256,47)
	if not photos:
		picture("key",60,224,630,353)
		head("Room to grow",749,284,403,32)
		text("Your first photograph goes here when you pick up the keys to Pine & Third.",750,357,426,110,20,INK)
		finish_controls(button("See the corner shop",review.bind("deeds",1,memories),750,485,312,47,true))
		return
	var focus_photo:Button
	history_index=clampi(history_index,0,photos.size()-1)
	var id:String=photos[history_index]
	var story_data:Array=Album.STORIES[id]
	picture(id,60,208,687,387)
	head(story_data[1],60,606,639,30)
	right("%d / %d"%[history_index+1,photos.size()],626,616,121,34)
	for i in photos.size():
		var row:=button("%02d     %s"%[i+1,Album.STORIES[photos[i]][1]],pick_memory.bind(i),788,207+i*49,430,44,i==history_index,true,17,i!=history_index)
		if i==history_index:focus_photo=row
	button("Read the story",story.bind(id,memories),788,616,430,47)
	finish_controls(focus_photo)

func pick_memory(i:int):
	history_index=i
	memories()

func story(id:String,previous:Callable,play_line:=true):
	if id not in Firm.gallery(g.d.career):return
	g.guide_voice.dismiss(true)
	active_story=id
	prev_story=previous
	begin(leave_story,4,id,true)
	var copy:=Album.story(g.d,id)
	kicker(copy[0],70,136,554)
	head(copy[1],67,166,556,44)
	text(copy[2],71,250,465,156,21,INK)
	text(copy[3],71,410,465,125,20,Color("d3e4dd"))
	var continue_b:=button("Keep playing" if id=="home" else "Continue",leave_story,70,576,210,50,true)
	button("View picture",photo_only,294,576,213,50)
	if id=="home":text(Album.ENDLINE,70,644,578,68,16,GREEN)
	if g.read_aloud:button("F3    Replay",read_story,69,526,158,39,false,true,16,true)
	finish_controls(continue_b)
	if play_line:read_story()

func read_story():
	if g.mode=="memory" and g.active_window and g.read_aloud and active_story in Album.STORIES:
		g.cues.narrate("scene_"+active_story,Album.narration_start(g.d,active_story))

func leave_story():
	g.cues.stop_narration()
	active_story=""
	var go:=prev_story
	prev_story=Callable()
	if go.is_valid():go.call()
	else:g.walk()

func photo_only():
	g.cues.stop_narration()
	var fallback:=story.bind(active_story,prev_story,false)
	begin(fallback,4,"",true)
	picture(active_story,0,0,1280,720,true,0)
	finish_controls(button("Back",fallback,1108,633,126,47))

func homecoming():
	if reject(Firm.finish(g.d)):return
	after=g.walk
	g.persist()
	g.cues.play("bean")
	story("home",g.walk)
