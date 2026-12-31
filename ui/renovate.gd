extends RefCounted
## The upgrade bench shares the workshop's real costs, unlocks and timers.
## A preview may be reviewed early, but the workshop checks each installation.
const Growth=preload("res://shop/workshop.gd")
const Catalog=preload("res://shop/catalog.gd")
const Book=preload("res://bench/casebook.gd")
const UpgradeView=preload("res://ui/upgrade_view.gd")
const Sheet=preload("res://ui/counter4.gd")
const Library=preload("res://ui/fix_club.gd")
const PERKS=[
	"Use your hand tools and save for a sorting station.",
	"Fresh walls and numbered bays. New arrivals go straight to the shelf.",
	"The carriage removes or seats all four housing screws. You still open the case and do the repair.",
	"Twin arms repeat procedures you’ve mastered. You diagnose the fault and verify the repair."
]
var g
var ui
var time_label:Label
var meter:ProgressBar
var visible_serial:=-1
var last_percent:=-1

func attach(game):
	g=game
	ui=g.ui

func rank(d:Dictionary)->String:
	var level:=Growth.level(d)
	return "Lv %d  ·  %s"%[level,Growth.NAMES[level-1]]

func xp_goal(d:Dictionary)->String:
	var level:=Growth.level(d)
	if level==Growth.LEVELS.size():return "Top level"
	return "%d XP to Lv %d"%[Growth.LEVELS[level]-d.skill.xp,level+1]

func work(focus_sort:=false):
	var d:Dictionary=g.d
	var level:=Growth.level(d)
	var tier:int=d.home.tier
	var next:=tier+1
	g.page("Workshop   ·   "+Growth.Home.TIER[tier]+" garage","Upgrades",-1,543)
	g.mode="upgrades"
	UpgradeView.new().setup(g,next)
	ui.body.add_theme_constant_override("separation",7)
	visible_serial=-1
	var maxed:=level==Growth.LEVELS.size()
	var floor_xp:int=Growth.LEVELS[level-1]
	var target:int=d.skill.xp if maxed else Growth.LEVELS[level]
	Sheet.text_row(ui,rank(d),"%d XP  ·  Max"%d.skill.xp if maxed else xp_goal(d),true)
	Sheet.meter(ui,1. if maxed else float(d.skill.xp-floor_xp)/(target-floor_xp))
	Sheet.space(ui,3)
	var can_renovate:=false
	if tier<3:
		var reason:=Growth.upgrade_error(d,next)
		can_renovate=reason.is_empty()
		Sheet.cash(ui,UpgradeView.NAMES[next],Growth.COST[next],true)
		ui.line(PERKS[next],16,ui.SUB)
		if reason:ui.line(reason+"    ·    "+g.cash(d.cents)+" in the till",16,ui.RUST if level>=Growth.TIER_LEVEL[next] else ui.GREEN,ui.medium)
		else:Sheet.cash(ui,"Cash after installation",d.cents-Growth.COST[next])
		ui.action("Review renovation",review.bind(next),can_renovate)
	else:
		Sheet.text_row(ui,"All upgrades installed",g.cash(d.cents))
		ui.line(PERKS[tier],16)
		var lending:=Growth.Club.state(d)
		var label:="Fix Club    ·    Neighborhood tool library"
		if lending:
			label="Fix Club    ·    "+("%d / 2 returns"%lending.served.size() if Growth.Club.open(d) else "Session %d complete"%lending.sessions)
		ui.slim(label,club)
	ui.rule()
	if tier>=2:
		var cycle:Button=ui.action("Cycle in progress    ·    View station" if d.skill.cell else "Run workshop equipment",station,not can_renovate)
		if d.skill.cell:cycle.grab_focus()
	if tier>0:
		var sort:Button=Sheet.list_action(ui,"Automatic shelf sorting",sorting,41)
		Sheet.select_label(ui,sort,"On" if d.skill.sort else "Off","",d.skill.sort)
		if focus_sort:sort.grab_focus()
	var tools=ui.row()
	ui.small_button(tools,"Microsoldering practice",g.bond.practice.bind(work))
	var custom:String="Custom PCs    ·    "+("%d of 3"%g.portfolio.D.accepted(d) if g.portfolio.D.eligible(d) else "Goals")
	ui.small_button(tools,custom,g.portfolio.offers)
	ui.slim("Experience and unlocks",levels)
	Sheet.back(g)

func club(from_wall:=false,confirm:=false):
	if g.d.home.tier!=3:return
	Library.new().show_page(g,from_wall,confirm)

func levels():
	var d:Dictionary=g.d
	g.page("Workshop   ·   "+rank(d)+"   ·   %d XP"%d.skill.xp,"Experience and unlocks",-1,548)
	g.back=work
	ui.body.add_theme_constant_override("separation",6)
	var current:=Growth.level(d)
	for i in Growth.LEVELS.size():
		var row:HBoxContainer=ui.row()
		var active:bool=current==i+1
		var color:Color=ui.GREEN if active else ui.SUB
		var name:Label=ui.label(row,"Lv %d"%[i+1],16,color,ui.mono,HORIZONTAL_ALIGNMENT_LEFT)
		name.custom_minimum_size.x=50
		ui.text_block(row,Growth.PERKS[i],17,ui.INK if active else ui.SUB,ui.medium if active else ui.normal)
		ui.label(row,("Now   ·   " if active else "")+"%d XP"%Growth.LEVELS[i],16,color,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.rule()
	Sheet.text_row(ui,"Trained procedures","%d / 46"%d.skill.training.size())
	Sheet.text_row(ui,"Machine cycles",str(d.skill.cycles))
	ui.line("Every paid repair earns 3 XP. High scores, complex faults and Engineering earn more. A manual return at 95% trains that procedure.",16)
	ui.slim("How bonuses work",benefits)
	Sheet.back(g,"Back")

func benefits():
	g.page("Workshop   ·   Skill rewards","Earning more",-1,525)
	g.back=levels
	ui.line("After Maya’s first visit, score at least 95% on a manual repair and notify on time. Bonuses pay once, on the first notification.",16,ui.INK)
	var rewards=preload("res://shop/rewards.gd")
	var goals:=["Use one to three intake readings","First try with two tests in unguided Engineering","Open the seam in one pass","Resolve a double fault","Show the fix with meter readings before and after","Record a failed response and a clean retest"]
	for i in rewards.CENTS.size():
		Sheet.cash(ui,goals[i],rewards.CENTS[i],false,true)
	ui.rule()
	ui.line("A new procedure earns 1 extra XP. At 45 REP or more, on-time work at 95% or better for a returning customer earns another 1 XP.",16)
	ui.line("Engineering rewards timely work at 95% or better with up to 2 REP. A missed deadline costs 5 REP.",16)
	Sheet.back(g,"Back")

func sorting():
	if g.d.home.tier==0 or g.d.phase=="ended":return
	g.d.skill.sort=not g.d.skill.sort
	if g.d.skill.sort and g.shop.tray_count():g.shop.batch()
	g.commit("",work.bind(true),"Automatic sorting "+("on." if g.d.skill.sort else "off."),"tray")

func review(tier:int):
	var cost:int=Growth.COST[tier]
	var remaining:int=g.d.cents-cost
	var reason:=Growth.upgrade_error(g.d,tier)
	g.page("Renovation   ·   Level %d"%Growth.TIER_LEVEL[tier],UpgradeView.NAMES[tier],-1,526)
	UpgradeView.new().setup(g,tier)
	g.back=work
	ui.line(PERKS[tier],17,ui.INK)
	ui.rule()
	Sheet.cash(ui,"In the till",g.d.cents)
	Sheet.cash(ui,"Installation",-cost)
	if remaining>=0:
		Sheet.cash(ui,"Cash afterward",remaining,true)
		Sheet.reserve(g,remaining)
	else:Sheet.text_row(ui,"Still needed",g.cash(-remaining),true,true)
	if reason and (remaining>=0 or Growth.level(g.d)<Growth.TIER_LEVEL[tier] or g.d.skill.cell):
		ui.line(reason,16,ui.RUST,ui.medium)
	var build:Button=ui.action("Install for "+g.cash(cost),install.bind(tier),true,reason.is_empty())
	if reason:build.focus_mode=Control.FOCUS_NONE
	Sheet.back(g,"Keep saving")

func install(tier:int):
	var reason:=Growth.renovate(g.d,tier)
	g.commit(reason,g.walk,"Garage upgraded. "+Growth.Home.TIER[tier]+" tools installed.","paid")
	if not reason:
		g.say("Kit",6+tier)
		g.ui.toast("Kit   ·   "+g.Lines.line("Kit",6+tier))

func station():
	var d:Dictionary=g.d
	g.page("Workshop   ·   "+Growth.Home.TIER[d.home.tier],"Service station",-1,527)
	g.mode="station"
	g.back=work
	visible_serial=-1
	var cell:Dictionary=d.skill.cell
	if cell:
		var j:=Growth.find_job(d,cell.serial)
		Sheet.product(ui,j.kind,Catalog.MODEL[j.kind],g.number(j),Growth.MACHINE[cell.task])
		time_label=ui.line("Starting…",17,ui.INK,ui.medium)
		meter=Sheet.meter(ui,0)
		visible_serial=cell.serial
		last_percent=-1
		update()
		ui.line("You can work on another device while the station runs.",16)
		ui.action("Resume cycle" if cell.paused else "Pause cycle",change.bind(cell.serial,false))
		ui.slim("Stop and return parts to bay",change.bind(cell.serial,true))
		ui.slim(g.back_label(),g.navigate(g.walk))
	else:
		var j:Dictionary=g.shop.job(d.carried)
		if j:
			Sheet.product(ui,j.kind,Catalog.MODEL[j.kind],g.number(j),Book.title(j.kind,j.repair.casefile.variant) if j.repair.casefile.diagnosed else "Diagnosis pending")
			ui.line("Stock is used only when the cycle finishes.",16)
		else:
			ui.line("Diagnose a device at the bench, isolate its power and bring it here.",17,ui.INK)
			ui.slim("Find the device shelf",g.desk.pin.bind("shelf"),true)
		var shown:PackedStringArray=[]
		for i in 3:
			var issue:=Growth.task_error(d,j,i)
			var b:Button=ui.slim(Growth.MACHINE[i]+"    ·    %d s"%int(Growth.duration(d,i)),start.bind(j.get("serial",0),i),not issue,not issue)
			if i==2 and not issue:ui.line("Robot repairs skip bench bonuses. Fees, tips and XP still apply.",15)
			if issue:
				b.focus_mode=Control.FOCUS_NONE
				if j and issue not in shown:ui.line(issue,15)
				shown.append(issue)
	Sheet.back(g,"Back to upgrades")

func start(serial:int,task:int):
	var reason:=Growth.start(g.d,serial,task)
	g.commit(reason,station,"Fixture started.","fixture")

func change(serial:int,cancel:bool):
	g.commit(Growth.toggle(g.d,serial,cancel),station,"Parts returned." if cancel else "Cycle updated.","cancel" if cancel else "fixture")

func update():
	if g.mode!="station" or not is_instance_valid(meter) or not g.d.skill.cell:return
	var cell:Dictionary=g.d.skill.cell
	if cell.serial!=visible_serial:return
	var f:float=cell.elapsed/cell.duration
	var progress:=floori(f*100.)
	if progress==last_percent:return
	last_percent=progress
	meter.value=100.*f
	var stages:=["Tray lock","Alignment","Working","Reassembly","Release"]
	var remaining:=ceili(cell.duration-cell.elapsed)
	time_label.text=("Paused" if cell.paused else stages[mini(4,floori(f*5.))])+"    ·    %d%%    ·    %d s left"%[progress,remaining]
