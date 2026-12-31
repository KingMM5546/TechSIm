extends Control
## Mechanical instruments and a field card sit above the live material view.
## The same geometry drives visual targets and the station's input map.
const Sim=preload("res://bench/micro.gd")
const Finish=preload("res://ui/meters/surface.gd")
const DockInk=preload("res://ui/meters/display.gd")
const Theme4=preload("res://ui/interface.gd")
const PAPER:=Theme4.CREAM
const MINT:=Theme4.GREEN
const GREEN:=Color("1f7259")
const HONEY:=Color("edc48c")
const GOLD:=Color("c78042")
const INK:=Color("102e2c")
const DEEP:=Theme4.DEEP
const BLACK:=Color("041517")
const FOG:=Theme4.SUB
const EDGE:=Theme4.EDGE
const MIST:=Theme4.PALE
const ACTIVE:=Theme4.ACTIVE
const RED:=Color("ae432b")
const HOT:=Theme4.RUST
const WHITE:=Color("fffdf6")
const STEEL:=Color("75918c")
const WOOD:=Color("a46c3a")
const TOOL_NAMES:=["Wick","Tweezers","Flux","Solder","Check"]
const VERIFY:={"pass":"Path closed","open":"Open path","short":"Short detected","intermittent":"Unstable return"}
var p
var ui
var styles:={}
var areas:={}
var ink:=DockInk.new()
var trim:=preload("res://ui/reflow/steel.gd").new()

func attach(parent):
	p=parent
	ui=p.g.ui
	ink.h=self

func box(r:Rect2,tint:Color,corner:=8,shadow:=0):
	var id:=str(tint,corner,"/",shadow)
	if not styles.has(id):
		var face:=StyleBoxFlat.new()
		face.set_corner_radius_all(corner)
		face.bg_color=tint
		face.shadow_color=Color("020c0c68")
		face.shadow_size=shadow
		face.shadow_offset=Vector2(0,shadow*.44)
		styles[id]=face
	draw_style_box(styles[id],r)

func outline(r:Rect2,tint:Color,corner:=8,thick:=1):
	var id:=str("edge",tint,corner,thick)
	if not styles.has(id):
		var face:=StyleBoxFlat.new()
		face.set_corner_radius_all(corner)
		face.bg_color=Color.TRANSPARENT
		face.border_color=tint
		face.set_border_width_all(thick)
		styles[id]=face
	draw_style_box(styles[id],r)

func word(text:String,x:float,y:float,w:float,px:=17,color:=INK,face:Font=null,center:=false):
	if face==null:face=ui.heavy
	while px>12 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(face,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,color)

func mono(text:String,x:float,y:float,w:float,px:=15,color:=INK,center:=false):
	word(text,x,y,w,px,color,ui.mono,center)

func lines(text:String,x:float,y:float,w:float,max_lines:int,px:int,color:Color):
	var rows:=PackedStringArray()
	while px>=12:
		rows.clear()
		var row:=""
		for token in text.split(" ",false):
			var trial:=row+" "+token if row else token
			if row and ui.normal.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
				rows.append(row)
				row=token
			else:row=trial
		if row:rows.append(row)
		if rows.size()<=max_lines or px==12:break
		px-=1
	for i in mini(max_lines,rows.size()):word(rows[i],x,y+i*(px+3.),w,px,color,ui.normal)

func dot(c:Vector2,r:float,color:Color):
	draw_circle(c,r,color,true,-1.,true)

func ring(c:Vector2,r:float,color:Color,width:=1.6):
	draw_circle(c,r,color,false,width,true)

func line(a:Vector2,b:Vector2,color:Color,weight:=1.6):
	draw_line(a,b,color,weight,true)

func shape(points:PackedVector2Array,color:Color):
	draw_colored_polygon(points,color)

func tick(at:Vector2,scale:float,col:Color):
	var pts:=PackedVector2Array([at+scale*Vector2(-.58,-.1),at+scale*Vector2(-.12,.42),at+scale*Vector2(.55,-.49)])
	draw_polyline(pts,col,2.4,true)

func hot(id:String)->bool:
	return id in areas and (p.focus==id if p.focus else p.hover==id or p.armed==id)

func _draw():
	areas=p.targets()
	_overlay()
	_header()
	_meter()
	_toolbar()
	_note()
	if p.tips:_tips()
	if p.focus and p.focus in areas:
		outline(areas[p.focus].grow(2.),BLACK,9,3)
		outline(areas[p.focus].grow(2.),MINT,9,2)

func _header():
	word("Link station",28,47,208,27,PAPER,ui.display_font)
	mono("PRACTICE" if p.practice else "L1  /  TICKET",224.,46.,99.,14,MINT,true)
	for i in Sim.SETUP.size():
		var id:String=Sim.SETUP[i]
		var r:Rect2=p.FIXED[id]
		var on:bool=p.m[id]
		if hot(id):box(r,ACTIVE,8)
		elif not on:box(r,MIST,8)
		var c:=Vector2(r.position.x+21.,43.)
		var pulse:float=p.switch_pulse[i]
		var tint:=MINT if on else HONEY
		if pulse>0.:ring(c,10.+(1.-pulse)*9.,Color(tint,pulse*.71),1.7)
		Finish.led(self,c,tint,on)
		if on:
			dot(c,7.,MINT)
			tick(c,8.,DEEP)
		word(["ESD mat","Wrist strap","Clamp"][i],r.position.x+38.,40.,r.size.x-43.,17,PAPER,ui.medium)
		mono(["G","S","C"][i]+("   On" if on else "   Off"),r.position.x+38.,59.,r.size.x-43.,14,MINT if on else FOG)
	_button("tips","Hide tips" if p.tips else "",MIST,PAPER)
	if not p.tips:
		word("Tips",808.,49.,39.,18,MINT if hot("tips") else PAPER,ui.medium)
		box(Rect2(853.,30.,24.,26.),DEEP,5)
		mono("T",853.,49.,24.,16,MINT,true)
	if p.practice and Sim.complete(p.m) and not p.tips:_button("restart","New board",MIST,PAPER)
	else:word("Cozy" if p.cozy else "Engineering",900.,49.,142.,17,FOG,ui.medium,true)
	var caption:="Finish practice" if p.practice and Sim.complete(p.m) else "Leave practice" if p.practice else "Return to board"
	_button("leave",caption,MINT if Sim.complete(p.m) else MIST,INK if Sim.complete(p.m) else PAPER)
	line(Vector2(28.,79.),Vector2(1252.,79.),EDGE,1.)

func _button(id:String,text:String,bg:Color,fg:Color,custom:=Rect2()):
	var r:=custom
	if not r.has_area():r=areas.get(id,p.FIXED.get(id,Rect2()))
	var tone:=bg
	if hot(id):tone=Color("d4f7e2") if bg==MINT else ACTIVE
	if p.armed==id:
		r.position.y+=1.
		tone=tone.darkened(.07)
	box(r,tone,8)
	if hot(id) and bg!=MINT:outline(r,Color("a1dcbc80"),8)
	word(text,r.position.x+8.,r.get_center().y+6.,r.size.x-16.,18,MINT if hot(id) and bg!=MINT else fg,ui.medium,true)

func _panel(r:Rect2):
	box(r,DEEP,12,4)
	outline(r,Color("9cd9ba40"),12)

func _meter():
	_panel(Rect2(887,88,365,472))
	var live:bool=p.holding>=0
	var recently:bool=p.flash>0. or live
	var window:=Sim.window(p.cozy)
	var energy:float=p.heat_display
	var flowing:bool=energy>=window.x and energy<=window.y
	var tone:=HOT if energy>window.y else MINT if flowing else HONEY if live else FOG
	Finish.glass(self,Rect2(903,103,333,145))
	Finish.led(self,Vector2(924,126),tone,live or recently)
	var name_pad:="PAD A" if p.last_pad==0 else "PAD B"
	mono("HEAT   ·   "+(name_pad if recently and p.last_pad>=0 else "FIXTURE"),940.,132.,277.,15,FOG)
	mono("%02d"%roundi(energy),916.,184.,101.,43,tone)
	mono("FLOW BAND",1044.,158.,169.,14,FOG,true)
	mono("%d – %d"%[window.x,window.y],1044.,184.,169.,23,MINT,true)
	var bar:=Rect2(921,205,296,16)
	box(bar,BLACK,4)
	box(Rect2(bar.position.x+2.96*window.x,bar.position.y,2.96*(window.y-window.x),16.),GREEN,3)
	box(Rect2(1185,205,32,16),Color("753f32"),3)
	for i in 21:
		var x:=921.+i*14.8
		line(Vector2(x,226.),Vector2(x,230.+(3. if i%5==0 else 0.)),STEEL,1.25)
	if energy>.3:draw_rect(Rect2(921.,210.,2.96*energy,6.),tone)
	var pin:=921.+energy*2.96
	line(Vector2(pin,201.),Vector2(pin,223.),MINT if flowing else PAPER,2.6)
	shape(PackedVector2Array([Vector2(pin-5,195.),Vector2(pin,201.),Vector2(pin+5,195.)]),MINT if flowing else PAPER)
	ink.mode="load"
	ink.knob(p.DIAL,52.,(p.drive-1)/8.,hot("dial"))
	mono(str(p.drive),947.,334.,38.,26,PAPER,true)
	mono("1",900.,386.,22.,14,FOG,true)
	mono("9",1011.,386.,22.,14,FOG,true)
	word("Heating rate",1046.,282.,181.,19,PAPER,ui.medium,true)
	word("Turn or scroll",1046.,307.,181.,16,FOG,ui.normal,true)
	_button("minus","−",MIST,PAPER)
	_button("plus","+",MIST,PAPER)
	line(Vector2(907.,397.),Vector2(1232.,397.),EDGE,1.5)
	mono("PAD",913.,422.,58.,14,FOG)
	mono("SURFACE",981.,422.,124.,14,FOG)
	mono("CYCLES",1127.,422.,94.,14,FOG,true)
	for i in 2:
		var y:=450.+i*38.
		var state:int=p.m.joints[i]
		var text:String=["Clear","Bonded","Dull","Smooth","Spill"][state]
		if p.m.flux[i]:text="Coated"
		var row:=Rect2(905.,y-19.,328.,34.)
		var bad:=state in [Sim.COLD,Sim.BRIDGE]
		var damaged:bool=p.m.burns[i]>0 or p.m.fatigue[i]>0
		var active:bool=(p.last_pad==i and recently) or hot("a" if i==0 else "b")
		if active:box(row,ACTIVE,6)
		elif i==0:box(row,MIST,6)
		if damaged:box(Rect2(905.,y-15.,3.,26.),HOT,2)
		mono("A" if i==0 else "B",921.,y+5.,30.,17,PAPER)
		word(text,979.,y+5.,135.,17,HOT if bad else MINT if state==Sim.SOUND or p.m.flux[i] else PAPER,ui.medium)
		mono(str(p.m.wear[i]),1127.,y+5.,94.,18,HOT if damaged else PAPER,true)
	var summary:="Simulated heat scale" if not p.m.damage else "Wear marks    ·    %d"%p.m.damage
	word(summary,910.,539.,318.,16,FOG if not p.m.damage else HOT,ui.normal,true)

func _note():
	var good:=Sim.complete(p.m)
	var color:=HOT if not p.tips and p.warning and p.note_left>0. else MINT
	var title:="Fixture ready"
	if p.tips:title="Heating rate"
	elif not Sim.grounded(p.m):title="Prepare the board"
	elif good:title="Link verified"
	elif p.holding>=0:title="Flow window"
	elif p.outcome:title="Fixture check"
	elif p.drag or p.carried:title="Move the link"
	else:title=TOOL_NAMES[p.TOOLS.find(p.tool)]+"    ·    L1"
	_panel(Rect2(887,576,365,120))
	word(title,905.,604.,321.,19,color,ui.medium)
	var message:String="Lower the dial to give yourself more time in the flow band. Each pad heats at its own rate." if p.tips else p.hint()
	lines(message,905.,630.,332.,3,17,PAPER)

func _overlay():
	var m:Dictionary=p.m
	var board:Rect2=p.BOARD
	outline(board,Color("9cd9ba5b"),4,1)
	for i in 2:
		var x:=38. if i==0 else 840.
		var lever:=20. if m.fixture else 0.
		var clamp_x:=x+(1. if i==0 else -1.)*lever
		box(Rect2(clamp_x-9.,263.,23.,123.),STEEL,5,4)
		box(Rect2(clamp_x-7.,265.,19.,119.),INK,4)
		for j in 11:line(Vector2(clamp_x-4.,274.+j*10.),Vector2(clamp_x+8.,274.+j*10.),STEEL,2.)
		box(Rect2(x-9.,291.,25.,66.),Color("c9b993") if m.fixture else Color("897959"),5,3)
		Finish.screw(self,Vector2(x+3.,308.),1.62*i)
		Finish.screw(self,Vector2(x+3.,340.),.53*i)
	box(Rect2(48,106,182,37),Color("061f20e6"),8)
	Finish.led(self,Vector2(67.,124.),MINT if Sim.grounded(m) else HONEY,Sim.grounded(m))
	mono("READY" if Sim.grounded(m) else "INTERLOCK",83.,130.,133.,16,MINT if Sim.grounded(m) else HONEY)
	mono("12×  OPTIC",689,132,92,15,PAPER)
	for i in 6:
		var x:=782.+i*11.
		line(Vector2(x,123.),Vector2(x,129.+(5. if i in [0,5] else 0.)),PAPER,1.5)
	line(Vector2(782.,129.),Vector2(837.,129.),PAPER,1.5)
	# The two pad faces are separate targets. Only the narrow center can
	# be gripped with the tweezers while a link is present.
	for i in 2:
		var id:String=p.KEYS[i]
		var c:Vector2=p.PADS[i]
		var at:=c+Vector2(0.,-114.)
		var active:bool=hot(id) or p.holding==i
		var light:=MINT if active else PAPER
		dot(at,19.,Color("0c2221df"))
		ring(at,18.,light,1.7)
		mono("A" if not i else "B",at.x-15.,at.y+6.,30.,20,light,true)
		line(at+Vector2(0.,20.),at+Vector2(0.,34.),light,1.5)
		if active or p.cozy and p.tool in ["wick","flux","solder","check"] and _viable(i):
			_brackets(p.FIXED[id].grow(3.),light if active else MINT)
		if p.last_pad==i and p.flash>0. and not p.reduced:
			ring(c,54.+(.42-p.flash)*43.,Color(HONEY,p.flash),3.)
		if p.tool=="check" and p.probes&(1<<i):
			var plug:=c+Vector2(-4. if i==0 else 4.,2.)
			var handle:=plug+Vector2(-97. if not i else 97.,101.)
			var tone:=Color("1d2e36") if not i else Color("b94325")
			ink.wire(Vector2(84. if not i else 602.,549.),handle,tone,17.,6.)
			_probe(plug,handle,tone)
	var off:bool=m.link=="empty" or p.drag=="board" or p.carried=="board"
	if off:
		outline(Rect2(375,282,148,84),MINT if hot("board") else Color("acc8aa95"),8,2)
		mono("L1",385.,332.,128.,22,PAPER,true)
	else:
		mono("L1",406.,332.,90.,23,Color("dcd5bc"),true)
		if m.link=="new":
			line(Vector2(395.,297.),Vector2(395.,351.),HONEY,3.5)
	if p.tool=="tweezers" and (hot("board") or p.drag or p.cozy and Sim.loose(m)):
		_brackets(p.FIXED.board,HONEY)
	_tray()
	_readout()
	if p.holding>=0:
		var i:int=p.holding
		var pt:Vector2=p.PADS[i]+Vector2(17.*(-1. if not i else 1.),9.)
		var ang:=.79 if not i else PI-.79
		var other:=PI-ang
		if p.tool=="wick":
			_tool("wick",pt-Vector2.from_angle(ang)*81.,2.05,ang)
			_tool("solder",pt-Vector2.from_angle(other)*79.,1.87,other)
		else:
			var direction:=-1. if i==0 else 1.
			var wire_start:=pt+Vector2(-direction*125.,-74.)
			ink.wire(wire_start,pt,FOG,13.,6.)
			_tool("solder",pt-Vector2.from_angle(ang)*81.,2.05,ang)
		_heat_arc(i,pt)
	elif p.drag or p.carried:
		var pos:Vector2=p.pointer.clamp(Vector2(102.,145.),Vector2(806.,490.))
		if p.carried:pos=Vector2(457.,416.)
		var k:=.47+.37*(1.-smoothstep(20.,375.,pos.distance_to(board.get_center())))
		_link(pos,k,p.m.link=="original")
		_tool("tweezers",pos+Vector2(19.,-81.),1.9,1.78)
	elif not p.tips and (p.hover in ["a","b","board"] or p.hover=="tray" and p.tool=="tweezers"):
		if p.tool=="check" and p.probes:return
		if p.hover=="board" and p.tool!="tweezers":return
		var ang:=.74 if p.pointer.x<448. else PI-.74
		_tool(p.tool,p.pointer-Vector2.from_angle(ang)*68.,1.7,ang)

func _heat_arc(i:int,tip:Vector2):
	var pad:Vector2=p.PADS[i]
	var lo:=.16*PI
	var arc:=.68*PI
	var window:=Sim.window(p.cozy)
	var a:=lo+arc*window.x*.01
	var b:=lo+arc*window.y*.01
	draw_arc(pad,89.,lo,lo+arc,55,BLACK,12.,true)
	draw_arc(pad,89.,lo,a,32,GOLD,5.,true)
	draw_arc(pad,89.,a,b,22,MINT,7.,true)
	draw_arc(pad,89.,b,lo+arc,21,HOT,5.,true)
	var pin:=Vector2.from_angle(lo+arc*p.energy*.01)
	line(pad+pin*78.,pad+pin*101.,DEEP,5.)
	line(pad+pin*78.,pad+pin*101.,PAPER,2.4)
	dot(pad+pin*89.,4.5,WHITE)
	# A plain language cue at the cursor carries the same information as
	# the mint band, for players who cannot rely on color or station audio.
	var early:bool=p.energy<window.x
	var late:bool=p.energy>window.y
	var label:="HEATING" if early else "TOO HOT" if late else "TAP NOW" if p.assist else "RELEASE"
	var bg:=DEEP if early else HOT if late else MINT
	var status:=Rect2(pad.x-51.,pad.y+106.,102.,30.)
	box(status,bg,7,3)
	outline(status,HONEY if early else WHITE,7)
	mono(label,pad.x-46.,pad.y+126.,92.,16,HONEY if early else DEEP,true)
	if p.energy>36.:
		var factor:float=smoothstep(36.,85.,p.energy)
		dot(tip,15.,Color(HONEY,factor*.34))
		dot(tip,5.,Color(WHITE,.65))
		if not p.reduced:
			for n in 3:
				var age:=fposmod(p.clock*1.4+n/3.,1.)
				var offset:=Vector2(sin(age*4.+n*2.)*13.-5.,-age*79.)
				ring(tip+offset,3.+age*9.,Color(PAPER,factor*.22*(1.-age)),2.)

func _viable(i:int)->bool:
	if not Sim.grounded(p.m) or p.tips:return false
	if p.tool=="flux":return p.m.link=="new" and p.m.joints[i]==Sim.BARE and not p.m.flux[i]
	if p.tool=="check":return Sim.joined(p.m) and not p.probes&(1<<i)
	return Sim.accepts(p.m,p.tool,i)

func _readout():
	var status:="L1    /    LINKS"
	if p.outcome:status=VERIFY.get(p.outcome,"CHECK")
	elif p.tool=="check":status="PROBE    /    "+("1 OF 2" if p.probes else "0 OF 2")
	elif p.m.link=="empty":status="L1    /    OPEN"
	elif p.m.link=="new":status="L1    /    SPARE"
	else:status="L1    /    ORIGINAL"
	box(Rect2(49.,469.,238.,67.),Color("071c1eea"),9,3)
	mono(status,66.,494.,204.,17,MINT if Sim.complete(p.m) else HOT if p.outcome else PAPER)
	var light:=MINT if Sim.complete(p.m) else HOT if p.outcome else FOG
	var a:=Vector2(74.,516.)
	var b:=Vector2(263.,516.)
	ring(a,5.,light)
	ring(b,5.,light)
	if p.outcome=="intermittent" or p.outcome=="short":
		var pts:=PackedVector2Array()
		for i in 78:
			var t:=float(i)/77.
			var wave:=cos(34.*t-p.clock*4.)*sin(t*9.42478)*7.
			pts.append(a.lerp(b,t)+Vector2(0.,wave))
		draw_polyline(pts,light,1.8,true)
	elif Sim.complete(p.m):
		line(a+Vector2(5.,0.),b-Vector2(5.,0.),light,2.4)
		if p.probe_time>0. and not p.reduced:
			var pulse:=a.lerp(b,1.-p.probe_time/.6)
			dot(pulse,9.,Color(MINT,.24))
			dot(pulse,4.,PAPER)
		dot(Vector2(168.,516.),11.,GREEN)
		tick(Vector2(168.,516.),10.,MINT)
	else:
		line(a+Vector2(5.,0.),Vector2(154.,516.),light,1.8)
		line(Vector2(180.,516.),b-Vector2(5.,0.),light,1.8)
		line(Vector2(154.,516.),Vector2(171.,505.),light,1.8)

func _brackets(r:Rect2,tint:Color):
	for side in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var pt:Vector2=r.get_center()+r.size*.5*side
		line(pt,pt-Vector2(side.x*17.,0.),tint,2.6)
		line(pt,pt-Vector2(0.,side.y*17.),tint,2.6)

func _link(pos:Vector2,scale_link:float,crack:bool):
	draw_set_transform(pos,0.,Vector2.ONE*scale_link)
	box(Rect2(-128,-37,256,74),STEEL,6,9)
	box(Rect2(-125,-35,250,67),Color("d1d3c6"),6)
	box(Rect2(-93,-37,186,73),Color("111c1e"),3)
	outline(Rect2(-91,-35,182,69),Color("3d4d48"),3,2)
	mono("L1",-37.,10.,74.,29,PAPER,true)
	if crack:
		line(Vector2(-42.,-35.),Vector2(-27.,5.),BLACK,6.)
		line(Vector2(-27.,5.),Vector2(-47.,35.),BLACK,6.)
	else:line(Vector2(-80.,-33.),Vector2(-80.,32.),HONEY,6.)
	draw_set_transform(Vector2.ZERO)

func _tray():
	var r:Rect2=p.FIXED.tray
	var center:=r.get_center()
	box(r,Color("061817"),11,5)
	r.size.y-=3.
	box(r,Color("27433e"),10)
	outline(r,Color("678a7c"),10)
	mono("PARTS TRAY",r.position.x+10,472.,r.size.x-20.,15,FOG,true)
	var bin_r:=Rect2(646,480,188,46)
	box(bin_r,BLACK,7)
	box(bin_r.grow(-2.),Color("102a28"),6)
	if p.m.link=="new" or p.drag=="tray" or p.carried=="tray":mono("EMPTY",655,509,171.,15,FOG,true)
	elif p.drag=="board" or p.carried=="board":mono("SET DOWN",655,509,171.,15,MINT,true)
	else:
		_link(center+Vector2(-35,10.),.36,false)
		mono("SPARE",757,508,72.,15,MINT,true)
	if p.tool=="tweezers" and (hot("tray") or p.drag or p.cozy):
		outline(r.grow(2.),MINT,12,2)

func _probe(point:Vector2,handle:Vector2,tint:Color):
	var axis:=point.direction_to(handle)
	var n:=axis.orthogonal()
	line(point,handle,Color("0216168a"),8.)
	line(point,handle,WHITE,3.)
	line(point.lerp(handle,.35),handle,BLACK,16.)
	line(point.lerp(handle,.35),handle,tint,12.)
	line(point.lerp(handle,.37)+n*3.,handle+n*3.,Color("ffffff46"),2.)
	var c:=point.lerp(handle,.43)
	line(c-n*13.,c+n*13.,tint,6.)
	dot(point,4.,HONEY)

func _toolbar():
	var tray:=Rect2(28.,576.,842.,120.)
	_panel(tray)
	for i in p.TOOLS.size():
		var id:String=p.TOOLS[i]
		var r:=Rect2(28.+i*170.,576.,161.,120.)
		var chosen:bool=p.tool==id
		var hovered:=hot(id)
		if p.armed==id:r.position.y+=2.
		if chosen or hovered:box(r.grow(-3.),ACTIVE if hovered else MIST,8)
		if chosen:box(Rect2(r.position.x+26.,r.end.y-6.,r.size.x-52.,3.),MINT,2)
		var at:=r.position+Vector2(23.,22.)
		box(Rect2(at-Vector2(12.,12.),Vector2(24.,24.)),MINT if chosen else BLACK,6)
		mono(str(i+1),at.x-10.,at.y+5.,20.,15,INK if chosen else FOG,true)
		_tool(id,r.get_center()+Vector2(0.,-7.),1.16,-.39)
		word(TOOL_NAMES[i],r.position.x+8.,r.position.y+99.,r.size.x-16.,18,MINT if chosen or hovered else PAPER,ui.medium,true)

func _tool(id:String,at:Vector2,k:float,angle:float):
	draw_set_transform(at,angle,Vector2(k,k))
	if k>1.64:trim.shadow(self,id,angle)
	match id:
		"wick":
			line(Vector2(-18.,3.),Vector2(40.,3.),BLACK,13.)
			line(Vector2(-18.,0.),Vector2(40.,0.),Color("c67035"),12.)
			for i in 10:
				var x:=-8.+i*5.
				line(Vector2(x-3.,-5.),Vector2(x+2.,5.),HONEY,1.5)
				line(Vector2(x+1.,-5.),Vector2(x-4.,5.),WOOD,1.)
			dot(Vector2(-18.,1.),23.,BLACK)
			dot(Vector2(-18.,-1.),21.,Color("d88947"))
			for i in 4:ring(Vector2(-18.,-1.),10.+i*3.,Color("a1502b"),1.)
			dot(Vector2(-18.,-1.),9.,INK)
			ring(Vector2(-18.,-1.),8.,HONEY)
		"tweezers":
			for side in [-1.,1.]:
				var y:float=side*10.
				var pts:=PackedVector2Array([Vector2(-39.,0.),Vector2(-32.,y*.44),Vector2(11.,y),Vector2(28.,y*.7),Vector2(42.,y*.3)])
				draw_polyline(pts,BLACK,8.,true)
				draw_polyline(pts,STEEL,6.,true)
				draw_polyline(pts,Color("f7efe1"),2.6,true)
			box(Rect2(-40.,-7.,26.,14.),INK,3)
			for i in 4:line(Vector2(-35.+5.*i,-4.),Vector2(-35.+5.*i,4.),STEEL)
		"flux":
			box(Rect2(-39,-9,63,19),BLACK,4,2)
			box(Rect2(-31,-8,51,15),Color("f1c165"),4)
			box(Rect2(-28,-6,42,11),Color("bf742a"),3)
			box(Rect2(-28,-5,40,3),Color("fff1bd"),2)
			for i in 5:line(Vector2(-22.+i*7.,2.),Vector2(-22.+i*7.,6.),WHITE,1.)
			box(Rect2(15.,-8.,12.,17.),GREEN,3)
			shape(PackedVector2Array([Vector2(27,-5),Vector2(36,-1),Vector2(36,1),Vector2(27,5)]),FOG)
			line(Vector2(34,0),Vector2(41,0),PAPER,2.)
			dot(Vector2(41,1),2.5,HONEY)
		"solder":
			line(Vector2(-48,0),Vector2(-27,0),BLACK,6.)
			box(Rect2(-40,-10,50,20),BLACK,4,2)
			box(Rect2(-39,-10,48,17),GREEN,4)
			for i in 7:line(Vector2(-34.+i*4.,-8.),Vector2(-34.+i*4.,5.),Color("0d4a3f"),2.)
			box(Rect2(-9,-11,14,21),Color("d69857"),3)
			box(Rect2(5,-6,15,12),STEEL,2)
			line(Vector2(7,-4),Vector2(20,-4),WHITE,1.5)
			shape(PackedVector2Array([Vector2(20,-5),Vector2(33,-3),Vector2(43,2),Vector2(20,5)]),FOG)
			line(Vector2(20,2),Vector2(41,2),STEEL,1.6)
		"check":
			for i in 2:
				var y:=-9.+i*18.
				var tone:=RED if i else INK
				box(Rect2(-39.,y-6.,55.,12.),BLACK,5,2)
				box(Rect2(-38.,y-6.,54.,10.),tone,4)
				box(Rect2(6.,y-9.,5.,18.),tone,3)
				line(Vector2(14,y),Vector2(40,y),STEEL,4.)
				line(Vector2(16,y-1.),Vector2(40,y-1.),WHITE,1.4)
				line(Vector2(-34,y-3.),Vector2(-7,y-3.),Color("ffffff55"))
	if k>1.64 or (id=="check" and k>1.):trim.finish(self,id,angle,k>1.64)
	if id=="solder" and p.holding>=0 and p.tool=="solder" and k>1.7:
		dot(Vector2(42,2),3.5,Color(HOT,clampf(p.energy*.016,0.,1.)))
	draw_set_transform(Vector2.ZERO)

func _tips():
	draw_rect(p.BOARD,Color("031719ba"))
	_panel(Rect2(60,113,779,426))
	word("Working on L1",87,156,533.,25,PAPER,ui.display_font)
	mono("SIMULATION ONLY",589.,155.,219.,15,MINT,true)
	lines("Switch on the mat, strap and clamp. The mat and strap model static protection. The clamp holds the board in place.",87,189,715.,2,17,FOG)
	var tips_text:=[
		"Tap a metal end to heat. Tap again in the flow band to clear the bond." if p.assist else "Clear each bond. Hold on the metal end and release inside the flow band.",
		"Tap the link and then the tray. Tap the tray and then L1 to fit the spare." if p.assist else "Drag the free link to the parts tray. Bring the spare to the center of L1.",
		"Coat each pad. Missing a coat leaves a dull, unstable joint in this fixture.",
		"A and B warm at different rates. Repeated cycles and excess heat leave wear.",
		"Touch both ends. A failed joint can be cleared and tried again."]
	for i in 5:
		var y:=242.+40.*i
		_tool(p.TOOLS[i],Vector2(112.,y),.54,-.29)
		word(TOOL_NAMES[i],151.,y+5.,91.,17,MINT,ui.medium)
		lines(tips_text[i],250.,y-1.,560.,2,16,PAPER)
	mono("1–5  Tools     A / B  Pads     ← →  Rate     Space  Tweezers     T  Tips",89.,437.,714.,15,FOG,true)
	_button("resume","Return to the fixture",MINT,INK,p.targets().resume)

