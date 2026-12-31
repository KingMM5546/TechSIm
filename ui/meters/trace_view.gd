extends "res://ui/meters/scope_plate.gd"
## Oscilloscope glass. The instrument scrolls in simulated time when there
## is no trigger, while a locked pulse stays stable on the graticule.
var revision:=-1
var polylines:=[]
var saturated:=[false,false]
var tick:=0.
var gripped:=-1
var elapsed:=0.
var over_grid:=false

static func units(v:float)->String:
	if absf(v)<1. and not is_zero_approx(v):return "%.0f mV"%(v*1000.)
	return "%.2f V"%v

static func time_unit(v:float)->String:
	if v<1.:return "%.0f µs"%(v*1000.)
	return "%.2f ms"%v

func _compute():
	if revision==electrical.version:return
	revision=electrical.version
	polylines=[]
	saturated=[false,false]
	for i in 4:
		var pts:=PackedVector2Array()
		var channel:=i%2
		for n in int(GRID.size.x)+1:
			var ratio:float=electrical.level_y(electrical.value(channel,n/GRID.size.x,i>1))
			if ratio<0 or ratio>1:
				if i<2:saturated[channel]=true
			pts.append(GRID.position+Vector2(n,GRID.size.y*clampf(ratio,0.,1.)))
		polylines.append(pts)

func _grid():
	draw_rect(GRID,Color("072421"))
	for j in 9:
		var y:float=GRID.position.y+j*GRID.size.y*.125
		var v:float=((4 if electrical.ac else 6)-j)*electrical.scale_v()
		var col:=Color("619587") if is_zero_approx(v) else Color("20534a")
		draw_line(Vector2(GRID.position.x,y),Vector2(GRID.end.x,y),col,1.5 if is_zero_approx(v) else 1.)
		if j%2==0:
			var scale:float=1000. if electrical.scale_v()<.2 else 1.
			var value:=v*scale
			var caption:="%.0f"%value if is_equal_approx(value,roundf(value)) else "%.1f"%value
			mono(caption,42.,y+5,32,FOG,14,HORIZONTAL_ALIGNMENT_RIGHT)
		for n in range(1,5):
			if j==8:break
			var yn:=y+n*GRID.size.y/40.
			draw_line(Vector2(GRID.get_center().x-2,yn),Vector2(GRID.get_center().x+2,yn),Color("507970"),1.)
	for i in 11:
		var x:float=GRID.position.x+i*GRID.size.x*.1
		draw_line(Vector2(x,GRID.position.y),Vector2(x,GRID.end.y),Color("38665f") if i==5 else Color("20534a"),1.)
		var mid:float=GRID.position.y+electrical.level_y(0.)*GRID.size.y
		if i<10:
			for n in range(1,5):
				var xn:=x+n*GRID.size.x*.02
				draw_line(Vector2(xn,mid-2),Vector2(xn,mid+3),Color("73aa97"),1.)
	draw_rect(GRID,Color("396559"),false,1.)
	if electrical.slope:
		var ty:float=electrical.level_y(electrical.trigger)
		if ty>=0. and ty<=1.:
			var y:float=GRID.position.y+ty*GRID.size.y
			draw_colored_polygon(PackedVector2Array([Vector2(GRID.end.x-4,y),Vector2(GRID.end.x+9,y-6),Vector2(GRID.end.x+9,y+6)]),TRIG)
			if hot=="dial2" or grip==2 or focus_control=="dial2":
				draw_dashed_line(Vector2(GRID.position.x,y),Vector2(GRID.end.x,y),TRIG,1.3,7.)
	if electrical.locked:
		var p:Vector2=GRID.position+Vector2(electrical.BLOCK*GRID.size.x,0.)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,6),p+Vector2(-6,-5),p+Vector2(6,-5)]),TRIG)

func _windows():
	if not electrical.rulers:return
	var a:=minf(electrical.cursor[0],electrical.cursor[1])
	var b:=maxf(electrical.cursor[0],electrical.cursor[1])
	draw_rect(Rect2(GRID.position.x+a*GRID.size.x,GRID.position.y,(b-a)*GRID.size.x,GRID.size.y),Color("bfffce12"))
	for i in 2:
		var x:float=GRID.position.x+electrical.cursor[i]*GRID.size.x
		var color:=PALE if i!=gripped else JADE
		draw_line(Vector2(x,GRID.position.y),Vector2(x,GRID.end.y),color,1.2,true)
		var y:=GRID.end.y-14. if i else GRID.position.y+14.
		draw_circle(Vector2(x,y),11,color,true,-1,true)
		center(str(i+1),Vector2(x,y+5.),20.,DARK,14)
		for c in 2:
			var dot:Vector2=polylines[c][roundi(electrical.cursor[i]*GRID.size.x)]
			draw_circle(dot,5,GLASS,true,-1,true)
			draw_circle(dot,4,CHANNELS[c],true,-1,true)

func _wave(c:int):
	var pts:PackedVector2Array=polylines[c]
	var color:Color=CHANNELS[c]
	if electrical.ghost:
		var ref:PackedVector2Array=polylines[2+c]
		# Measure dashes along the entire trace, including a fast edge.
		draw_polyline(ref,Color(color,.23),1.,true)
		var run:=PackedVector2Array([ref[0]])
		var remaining:=7.
		var visible_dash:=true
		var prev:=ref[0]
		for k in range(1,ref.size()):
			var pt:=ref[k]
			var advance:=prev.distance_to(pt)
			while advance>=remaining:
				prev=prev.lerp(pt,remaining/advance)
				if visible_dash:
					run.append(prev)
					draw_polyline(run,Color(color,.58),1.75,true)
				else:run=PackedVector2Array([prev])
				visible_dash=not visible_dash
				advance-=remaining
				remaining=7. if visible_dash else 5.
			if visible_dash and advance>0.:run.append(pt)
			remaining-=advance
			prev=pt
		if visible_dash and run.size()>1:draw_polyline(run,Color(color,.58),1.75,true)
	draw_polyline(pts,Color(color,.11),7.,true)
	draw_polyline(pts,Color(color,.16),4.,true)
	draw_polyline(pts,color,2.15,true)
	if not (electrical.paused or g.reduced):
		var n:=int(tick*GRID.size.x)
		draw_polyline(pts.slice(maxi(0,n-26),n+2),Color(color.lightened(.45),.8),2.4,true)
		draw_circle(pts[n],3.7,Color(color,.78),true,-1,true)

func _bottom_screen():
	var a:int=electrical.jack[0]
	var b:int=electrical.jack[1]
	if electrical.rulers:
		var dt:float=electrical.times()
		var freq:="—" if dt<.001 else "%.1f Hz"%(1000./dt)
		mono("Δt  "+time_unit(dt),62,463,144,PALE)
		mono("1/Δt  "+freq,218,463,183,FOG)
		mono("ΔA  "+units(electrical.delta(0)),413,463,192,BRASS)
		mono("ΔB  "+units(electrical.delta(1)),620,463,194,JADE)
	elif over_grid:
		var t:=clampf((draw_pos.x-GRID.position.x)/GRID.size.x,0.,1.)
		draw_dashed_line(Vector2(draw_pos.x,GRID.position.y),Vector2(draw_pos.x,GRID.end.y),Color("d1f5d3bb"),1.,4.)
		mono("AT   "+time_unit(t*electrical.span_ms()),62,462,172,PALE)
		for c in 2:
			mono("AB"[c]+"    "+units(electrical.value(c,t)),235+c*287,462,133,CHANNELS[c])
			if electrical.ghost:mono("REF "+units(electrical.value(c,t,true)),371+c*287,462,133,FOG,15)
	elif true in saturated:
		mono("OUT OF VIEW    /    Widen V per division or change the coupling.",61,463,726,TRIG)
	else:
		var suffix:="  /  dashed refs" if electrical.ghost else ""
		mono("A  "+electrical.NAMES[a],63,463,172,BRASS)
		mono("B  "+electrical.NAMES[b],240,463,172,JADE)
		mono("10 × 8 div    /    "+time_unit(electrical.span_ms())+suffix,411,463,402,FOG,15,HORIZONTAL_ALIGNMENT_RIGHT)

func glass():
	_compute()
	bar(26,76,825,420,Color("020f0d"),18)
	bar(26,73,825,418,Color("37564f"),18)
	bar(28,76,821,417,Color("263b37"),17)
	bar(34,82,809,403,Color("0b1f1b"),16)
	bar(36,85,805,397,GLASS,15)
	var showing:="HELD" if electrical.paused else "RUN"
	var shade:=BRASS if electrical.paused else JADE
	led(Vector2(59,105),shade)
	mono(showing,76,111,52,shade,16)
	var voltage:="%.0f mV"%(electrical.scale_v()*1000.) if electrical.scale_v()<1 else "%.0f V"%electrical.scale_v()
	mono(("AC" if electrical.ac else "DC")+"  "+voltage+"/div",142,111,187,PALE)
	mono(time_unit(electrical.span_ms()*.1)+"/div",351,111,174,JADE,16)
	var mode:="TRIG   /   A " + ("↑" if electrical.slope==1 else "↓") if electrical.locked else "WAIT   /   A" if electrical.slope else "FREE RUN"
	if electrical.slope:mode+="   "+units(electrical.trigger)
	mono(mode,528,111,289,TRIG if not electrical.locked and electrical.slope else FOG,16,HORIZONTAL_ALIGNMENT_RIGHT)
	_grid()
	_wave(1-electrical.active)
	_wave(electrical.active)
	_windows()
	_bottom_screen()

