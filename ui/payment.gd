extends Control
## The left column explains the score. Only the right column reconciles to
## the customer payment. Skill bonuses belong to the earlier shelf event.
const Growth=preload("res://shop/workshop.gd")
const Book=preload("res://bench/casebook.gd")
const Fees=preload("res://shop/pricing.gd")
const Fit=preload("res://bench/service.gd")
var g
var ui
var slip:Dictionary
var paid:=false
var score_lines:=[]
var costs:=[]
var awards:PackedStringArray=[]
var t:=0.
var height:=0.
var kit_balance:=0
var problems:=[]

func setup(game,r:Dictionary,money_received:bool):
	g=game
	ui=g.ui
	slip=r
	paid=money_received
	mouse_filter=MOUSE_FILTER_IGNORE
	var care:="Board care"
	if not r.variant:
		if r.kind=="pad":care="Cable care" if r.routed else "Cable outside guide"
		else:care=Fit.GRADE[r.kind][1]
	var missed:=[]
	if not r.checked:missed.append("inputs" if r.kind=="pad" else "load")
	if not r.led:missed.append("light" if r.kind=="pad" else "signal")
	var checks:="Missed "+" + ".join(missed) if missed else "Verification"
	score_lines=[[Book.title(r.kind,r.variant),r.connection,40],["Reassembly",r.reassembly,30],[care,r.care,20],[checks,r.verification,10]]
	costs=[["Quoted fee",r.quote]]
	if r.adjustment:costs.append(["60–79%   ·   Half fee" if r.score>=60 and r.score<80 else "Quality adjustment",r.adjustment])
	var tip:="Tip  ·  25%" if r.score>=99 else ("Tip  ·  10%" if r.tip>0 else "Tip")
	costs.append([tip,r.tip])
	if r.get("sponsor",0):costs.append(["Local sponsor",r.sponsor])
	if r.materials:costs.append(["Replacement parts",-r.materials])
	if r.hire:costs.append(["Tester hire",-r.hire])
	if r.repaid:
		costs.append(["Paid to Kit",-r.repaid])
		# The remaining debt is informational. It is not a second charge.
		kit_balance=maxi(0,game.Supply.tab(g.d)-(0 if paid else int(r.repaid)))
	# Freeze display strings without adding a second copy of the bonus to costs.
	if r.get("bonus",0):
		for line in r.get("bonus_lines",[]):
			awards.append(line.name+"  +"+g.cash(line.amount).trim_suffix(".00"))
		if not awards:awards.append(r.bonus_note)
	height=maxf(180.+(22. if r.mistakes else 0.),43.+costs.size()*23.+(26. if g.d.tech else 0.)+(23. if kit_balance else 0.))
	var h:=height+48.+(48. if paid else 0.)
	if awards:h+=29.+20.*ceili(awards.size()/3.)
	custom_minimum_size=Vector2(500.,h)
	t=1. if g.reduced else 0.
	set_process(t<1.)
	queue_redraw()

func _process(dt:float):
	t=minf(1.,t+dt*1.85)
	queue_redraw()
	if t>=1.:set_process(false)

func write(s:String,x:float,y:float,w:float,color:Color,px:=16,font:Font=null,align:=HORIZONTAL_ALIGNMENT_LEFT):
	var f:Font=font if font else ui.normal
	while px>14 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	if f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w+1 and s not in problems:problems.append(s)
	draw_string(f,Vector2(x,y),s,align,w,px,color)

func progress(x:float,y:float,w:float,ratio:float,col:Color,start:=0.):
	draw_style_box(ui.style(ui.EDGE,3),Rect2(x,y,w,5.))
	var fill:float=clampf(lerpf(start,ratio,1.-pow(1.-t,3.)),0.,1.)
	if fill>0.:draw_style_box(ui.style(col,3),Rect2(x,y,maxf(4.,w*fill),5.))

func _draw():
	if not is_instance_valid(g) or slip.is_empty():return
	var r:=slip
	var half:=floorf((size.x-34.)*.5)
	if half<100.:return
	var col:=size.x-half
	var strong:Color=ui.GREEN if r.score>=95 else ui.RUST
	draw_line(Vector2(0,1),Vector2(size.x,1),ui.EDGE)
	draw_line(Vector2(size.x*.5,13),Vector2(size.x*.5,height-10),ui.EDGE)
	write(r.grade,0,27,half-70,strong,20,ui.medium)
	write("%d%%"%r.score,half-70,27,70,strong,21,ui.heavy,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		var line:Array=score_lines[i]
		var y:=51.+33.*i
		var color:Color=ui.GREEN if line[1]==line[2] else ui.RUST
		write(line[0],0,y,half-66,ui.INK,16)
		write("%d / %d"%[line[1],line[2]],half-66,y,66,color,15,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
		progress(0,y+7,half,line[1]/float(line[2]),color)
	if r.mistakes:
		write("%d service mistake%s   ·   −%d pts"%[r.mistakes,"s" if r.mistakes>1 else "",40-r.connection],0.,186.,half,ui.RUST,15,ui.medium)
	write("AT PICKUP",col,26,half,ui.SUB,14,ui.tracked)
	for i in costs.size():
		var line:Array=costs[i]
		var y:=51.+i*23.
		write(line[0],col,y,half-84,ui.INK,16)
		write(("+" if i>0 and line[1]>0 else "")+g.cash(line[1]),col+half-84,y,84,ui.RUST if line[1]<0 else ui.GREEN,16,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	if kit_balance:
		var balance_y:=51.+costs.size()*23.
		write("Kit balance now" if paid else "Kit balance after",col,balance_y,half-84,ui.SUB,15)
		write(g.cash(kit_balance),col+half-84,balance_y,84,ui.RUST,15,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	if g.d.tech:
		var timing:="Late   ·   −5 REP" if r.late else ("On time   ·   +%d REP"%r.reputation if r.reputation>0 else "On time")
		write(timing,col,height-14.,half,ui.RUST if r.late else ui.SUB,15,ui.medium)
	draw_style_box(ui.style(ui.PALE,8),Rect2(0,height,size.x,45.))
	write("Received at pickup" if paid else "Estimated at pickup",14,height+29.,size.x*.61,ui.INK,19,ui.medium)
	write(g.cash(Fees.collected(r)),size.x*.65,height+30.,size.x*.35-14.,ui.GREEN,23,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	var base:=height+48.
	if awards:
		var earned:String="Bonus already paid on notification" if r.bonus_paid else "Bonus on Store and notify"
		write(earned,0,base+20.,size.x-108.,ui.INK,16,ui.medium)
		write("+"+g.cash(r.bonus),size.x-108.,base+20.,108.,ui.GREEN,17,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
		var width:float=floorf(size.x/mini(3,awards.size()))
		for i in awards.size():
			write(awards[i],width*(i%3),base+41.+floori(i/3.)*20.,width-4.,ui.SUB,15)
		base+=29.+20.*ceili(awards.size()/3.)
	if not paid:return
	var level:=Growth.level(g.d)
	var maxed:=level>=Growth.LEVELS.size()
	var xp:int=g.d.skill.xp
	var low:int=Growth.LEVELS[level-1]
	var high:int=Growth.LEVELS[level] if not maxed else xp
	var fraction:=1. if maxed else float(xp-low)/(high-low)
	var start:=1. if maxed else float(maxi(0,xp-low-r.xp))/(high-low)
	var label:String=g.renovation.rank(g.d)
	var next:String=g.renovation.xp_goal(g.d)
	var bonus:="  (1 regular)" if r.get("regular",false) else ""
	write(label,0,base+23.,size.x*.39,ui.INK,16,ui.medium)
	write("+%d XP"%r.xp+bonus,size.x*.39,base+23.,size.x*.35,ui.GREEN,15,ui.mono,HORIZONTAL_ALIGNMENT_CENTER)
	write(next,size.x*.74,base+23.,size.x*.26,ui.SUB,15,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	progress(0,base+33.,size.x,fraction,ui.GREEN,start)
