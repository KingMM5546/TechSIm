extends RefCounted
## ARC R1 input fixture. Work in tester-local coordinates, independent of the
## workbench camera. Each completed direction belongs to this repair only.
const BANKS=["left","right","dpad","buttons"]
const LABELS=["Left stick","Right stick","D-pad","Face keys"]
const DIRECTIONS=["R","D","L","U"]
const KEYS=["B","A","X","Y"]
const CELLS={
	"left":Rect2(16,202,139,96), "right":Rect2(165,202,139,96),
	"dpad":Rect2(16,305,139,96), "buttons":Rect2(165,305,139,96)
}
const THROW=22.
var panel
var pressed:=""
var start:=Vector2.ZERO
var travel:=Vector2.ZERO
var seen:=0
var last:="left"

func attach(dock):
	panel=dock

func active()->bool:
	var b=panel.bench
	return not b.wide and b.r.tested and b.tester_connected and b.dock_open and b.tech and not b.assist

func cancel():
	pressed=""
	travel=Vector2.ZERO
	seen=0

func mask(id:String)->int:
	var r:Dictionary=panel.bench.r
	if id in r.checks: return 15
	return r.get("samples",{}).get(id,0)

func center(id:String)->Vector2:
	return CELLS[id].get_center()+Vector2(0,11.)

func sector(v:Vector2)->int:
	return posmod(roundi(v.angle()/(PI*.5)),4)

func press(id:String,point:Vector2):
	if not active() or id not in BANKS or not panel.bench.can_check(id): return
	pressed=id
	last=id
	start=point
	seen=mask(id)

func sample(point:Vector2):
	if not pressed or pressed not in ["left","right"]: return
	travel=((point-start)/THROW).limit_length()
	if absf(travel.x)>=.84 or absf(travel.y)>=.84:
		seen|=1<<sector(travel)

func release(point:Vector2):
	if not pressed: return
	var id:=pressed
	sample(point)
	var local:=point-center(id)
	if point.distance_to(start)<=10. and local.length()>=14. and local.length()<=34.:
		seen|=1<<sector(local)
	var bits:=seen
	cancel()
	if not panel.bench.record_sample(id,bits):
		var reminder:="Drag the stick to each edge." if id in ["left","right"] else "Press a direction you haven’t checked."
		panel.bench.feedback.emit(reminder,false)

func guide()->String:
	if not active(): return ""
	var id:String=pressed if pressed else panel.bench.next_check()
	if id in ["left","right"]: return "Drag each stick to all four edges."
	if id=="buttons": return "Press all four face keys."
	if id=="dpad": return "Press every arm of the D-pad."
	return ""

func draw():
	var b=panel.bench
	for i in BANKS.size():
		var id:String=BANKS[i]
		var rect:Rect2=CELLS[id]
		var center_at:=center(id)
		var complete:bool=id in b.r.checks
		var active_key:bool=id==panel.hover or id==panel.focus or id==pressed
		var state:=seen if pressed==id else mask(id)
		panel.box(rect,panel.MIST,8)
		if active_key and not complete: panel.outline(rect,panel.GREEN,8,2)
		panel.label(LABELS[i],rect.position.x,rect.position.y+19.,14,panel.bold,panel.GREEN if complete else panel.INK,rect.size.x,true)
		if complete:
			panel.checkmark(center_at,panel.GREEN,15.)
			continue
		var unit:Color=panel.NIGHT
		panel.draw_circle(center_at,30.,unit,true,-1,true)
		var symbols:=KEYS if id=="buttons" else DIRECTIONS
		for k in 4:
			var tested:=state&(1<<k)
			var p:=center_at+Vector2.from_angle(k*PI*.5)*THROW
			var col:Color=panel.MINT if tested else panel.PAPER
			if tested: panel.draw_circle(p,8.8,col,true,-1,true)
			panel.label(symbols[k],p.x-8.,p.y+4.7,13,panel.mono,panel.INK if tested else col,16.,true)
		if id in ["left","right"]:
			var knob:=center_at+travel*17. if id==pressed else center_at
			panel.draw_circle(knob,10.,panel.GOLD,true,-1,true)
			panel.draw_circle(knob,6.,panel.INK,true,-1,true)
		else:
			panel.draw_circle(center_at,3.,panel.PAPER,true,-1,true)
		if b.testing==id:
			panel.draw_rect(Rect2(rect.position+Vector2(5,rect.size.y-5),Vector2((rect.size.x-10.)*panel.fraction(),3)),panel.GREEN)
