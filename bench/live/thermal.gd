extends RefCounted
## Board telemetry and memory are read through the device's protected
## service path. The only external air measurement comes from the vane.
const Workload=preload("res://bench/live/workload.gd")
const Hub=preload("res://bench/live/hub.gd")
const Pixels=preload("res://bench/live/pixels.gd")
var d
var g
var h:Hub
var m
var screen:Pixels
var vane:Node3D
var benchmark:Workload
var rotors:Dictionary={}
var panel:Node3D
var t:=0.

func setup(deck):
	d=deck
	g=d.geo
	m=d.m
	h=Hub.new(deck)
	screen=Pixels.new()
	match d.kind:
		"laptop":_notebook()
		"gpu":_graphics()
		_:_air_station()

func cleanup():
	if is_instance_valid(screen):screen.paint=Callable()
	m=null
	h=null
	g=null
	d=null

func _air_station():
	d.pitch=69. if d.kind!="pc" else 73.
	var compact:bool=d.kind=="mini"
	var e:Vector2=d.ext
	var x:=e.x+10.04
	panel=h.body(d.root,Vector3(x,.024,0.),Vector2(11.44,18.893),h.PLASTIC)
	h.legend(panel,Vector3(-.943,.023,-8.058),"FLOW     /     06",.453,h.PRINT,true)
	h.lamp(panel,"power",Vector3(4.167,.061,-8.071))
	var center:=Vector3(0.,.202,-2.672)
	var size:=Vector2(9.866,9.314)
	h.bezel(panel,center,size)
	screen.attach(d,"Thermal",center,size,Vector2i(444,420),_thermal_lcd,panel)
	var keysize:=Vector2(4.25,1.942)
	h.key(panel,"idle",Vector3(-2.479,.035,3.929),keysize,"IDLE","Measure idle baseline",h.PAINT,h.RUBBER,.729)
	h.key(panel,"stress",Vector3(2.479,.035,3.929),keysize,"LOAD","Apply a controlled workload",h.AMBER,h.RUBBER,.729)
	h.lamp(panel,"idle",Vector3(-2.479,.048,5.43))
	h.lamp(panel,"stress",Vector3(2.479,.048,5.43))
	if d.kind=="pc":
		h.key(panel,"dual",Vector3(0.,.021,7.101),Vector2(6.4,1.831),"RAM A+B","Compare both memory banks",h.PAINT,h.RUBBER,.697)
	else:
		h.legend(panel,Vector3(0.,.033,6.634),"SERVICE LINK",.457,h.PAINT,true)
		for i in 16:g.box(panel,Vector3(-3.69+i*.49,.018,7.941),Vector3(.165,.052,1.034),h.RUBBER,.065)
	var base:=Vector3(e.x-4.721,.025,2.972 if compact else 4.169)
	var clip:=h.body(d.face,base,Vector2(9.45,4.89),h.JACKET,.96)
	h.legend(clip,Vector3(0.,.023,-1.433),"SENSOR SELECT",.468,h.PRINT,true)
	h.key(clip,"temp0",Vector3(-2.048,.021,.449),Vector2(3.586,2.17),"RPM","Read fan tachometer",h.PAINT,h.JACKET,.771)
	h.key(clip,"temp1",Vector3(2.048,.021,.449),Vector2(3.586,2.17),"CORE","Read the internal junction",h.PAINT,h.JACKET,.732)
	for i in [-1.,1.]:
		g.box(clip,Vector3(4.929,-1.511,i*1.556),Vector3(.48,2.624,1.08),h.JACKET,.159)
		g.box(clip,Vector3(4.945,-1.203,i*1.556),Vector3(.54,.232,1.112),h.AMBER,.09)
	h.link(clip,Vector3(4.733,-.465,0.),panel,Vector3(-5.72,-.528,-2.307))
	var flow_origin:=Vector3(-e.x*.463,.091,-e.y*.388)
	_air_meter(flow_origin,compact)
	var line_a:Vector3=flow_origin+Vector3(2.29,.59,.072)
	var line_b:=base+Vector3(-1.936,.47,-2.36)
	g.flex(d.face,[line_a,line_a+Vector3(1.35,.53,-.099),Vector3(base.x-2.48,.46,flow_origin.z+.58),line_b+Vector3(.104,.113,-1.099),line_b],.107,"dbab65",6)

func _air_meter(at:Vector3,compact:bool):
	var rig:Node3D=g.group(d.face,at)
	var r:=2.36 if compact else 3.31
	g.disk(rig,Vector3.UP*.16,r,.311,h.JACKET)
	g.disk(rig,Vector3.UP*.304,r*.893,.17,h.RUBBER)
	vane=g.group(rig,Vector3.UP*.44)
	for i in 9:
		var spoke:Node3D=g.group(vane)
		spoke.rotation.y=i*TAU/9.
		var blade:MeshInstance3D=g.box(spoke,Vector3(r*.502,.003,0.),Vector3(r*.617,.152,r*.229),"517778",.083)
		blade.rotation.y=.35
		blade.rotation.x=.41
	g.disk(vane,Vector3.UP*.031,r*.27,.35,h.AMBER)
	g.disk(vane,Vector3.UP*.209,r*.148,.052,h.JACKET)
	for i in 7:
		var spoke:Node3D=g.group(rig)
		spoke.rotation.y=TAU*i/7.
		g.box(spoke,Vector3(.594*r,.877,0.),Vector3(.741*r,.114,.111),h.JACKET,.043)
	for scale in [1.,.68]:
		var grill:MeshInstance3D=g.ring(rig,Vector3.UP*.89,r*scale,h.JACKET)
		grill.scale.y=.65
	var latch:Node3D=g.group(rig,Vector3(0.,.819,r+.148))
	g.box(latch,Vector3.ZERO,Vector3(3.615,.284,1.41),h.AMBER,.147)
	h.legend(latch,Vector3.UP*.162,"AIR",.653,h.RUBBER)
	d.area("temp2",at+Vector3(0.,.86,.572),Vector2(2.*r,2.*r+1.051))
	d.tip("temp2","Read the exhaust vane")

func _notebook():
	d.pitch=50.
	# Use the original manufactured lid on the outside of the raised panel.
	var hinge:Node3D=g.group(d.face,Vector3(0.,.463,-10.505))
	hinge.rotation.x=deg_to_rad(65.)
	d.front.reparent(hinge)
	d.front.transform=Transform3D(Basis(Vector3.RIGHT,PI),Vector3(0.,-.379,-10.391))
	# Cache the pressed shell, passive keys and printed legends as two
	# manufactured parts. The four test switches stay independent.
	const Grove=preload("res://bench/neighborhood/grove.gd")
	var stock:=Grove.new()
	stock.part(hinge,"grove_display",stock.draw_screen)
	stock.part(d.face,"grove_keyboard",stock.draw_keyboard)
	_keys()
	var pixel_center:=Vector3(0.,.159,-11.086)
	screen.attach(d,"Memory",pixel_center,Vector2(31.112,17.81),Vector2i(768,440),_memory_lcd,hinge)
	d.include(Vector3(0.,0.,-10.505),Vector2(33.26,22.43),hinge)

func _keys():
	for i in 4:
		var id:String=["bankA","bankB","dual","stress"][i]
		var tip:String=["Scan memory A","Scan memory B","Test both banks","Compare cooling fans"][i]
		var point:=Vector3(-4.728+3.152*i,.229,-7.992)
		h.key(d.face,id,point,Vector2(2.891,1.481),"F"+str(i+5),tip,h.PAINT,h.JACKET,.803)

func _graphics():
	d.pitch=69.
	rotors=d.group_face(_gpu_part)
	benchmark=Workload.new()
	benchmark.setup(d.root)
	# A dedicated PCIe service cradle and cabled monitor keep the test off
	# the player's HUD. The fans and returned frames are independent signals.
	var front:float=d.face.position.y
	var e:Vector2=d.ext
	var at:=Vector3(0.,maxf(.6,front*.49),e.y+.756)
	g.box(d.root,at,Vector3(22.465,.85,1.6),h.RUBBER,.273)
	for i in 49:
		g.box(d.root,at+Vector3(-9.66+i*.403,.436,.126),Vector3(.192,.053,.662),"b59759",.027)
	for i in [-1.,1.]:
		g.box(d.root,at+Vector3(i*11.586,.049,0.),Vector3(.892,1.18,1.359),h.PAINT,.187)
	d.include(at,Vector2(24.714,1.667),d.root)
	panel=h.body(d.root,Vector3(e.x+13.056,.052,.12),Vector2(17.89,16.94),h.PLASTIC)
	h.link(d.root,Vector3(e.x,front*.5,-.082),panel,Vector3(-8.95,-.575,-.087))
	h.lamp(panel,"power",Vector3(-7.574,.035,3.746))
	var center:=Vector3(0.,.199,-2.394)
	var size:=Vector2(16.253,10.681)
	h.bezel(panel,center,size)
	screen.attach(d,"Graphics",center,size,Vector2i(608,400),_graphics_lcd,panel)
	h.legend(panel,Vector3(.27,.039,3.754),"PCIe     /     FRAME TEST",.479,h.PRINT,true)
	for i in 3:
		var id:="render"+str(i)
		var point:=Vector3((i-1)*5.384,.026,6.078)
		var names:=["IDLE","3D","VRAM"]
		h.key(panel,id,point,Vector2(4.779,2.229),names[i],["Idle frames","Run a 3D workload","Check texture memory"][i],h.AMBER if i==1 else h.PAINT,h.JACKET,.836)
		h.lamp(panel,id,point+Vector3.BACK*1.513)

func _gpu_part(v:Vector3)->String:
	if v.y<.046:return ""
	var x:=absf(v.x)-6.554
	if Vector2(x,v.z).length()>5.572:return ""
	return "left" if v.x<0. else "right"

func update(delta:float):
	h.update()
	if not d.b.reduced:t+=delta
	h.glow("power",true)
	if vane and not d.b.reduced:vane.rotation.y=fposmod(vane.rotation.y+m._air*delta*6.2,TAU)
	if d.kind=="gpu":
		benchmark.update(delta,m._preset,m.live_fps(),d.b.reduced)
		for i in 2:
			var id:="left" if i==0 else "right"
			var pivot:=Vector3(-6.554 if i==0 else 6.554,0.,0.)
			var rotation:=Basis(Vector3.UP,m._rotor if i==0 else m._right_rotor)
			rotors[id].transform=Transform3D(rotation,pivot-rotation*pivot)
		for i in 3:h.glow("render"+str(i),i==m._preset)
	else:
		for id in ["idle","stress"]:h.glow(id,id==m._step_id or not m._step_id and id==m._operating_point)
	screen.dimmed=d.kind=="laptop" and not m.alive()
	screen.queue_redraw()

func _runbar(s):
	if m._step_id:
		s.bar(Vector2(17.,s.size.y-15.),Vector2(s.size.x-34.,7.),m._step_time/m._step_limit,s.TRACE)
	else:s.bar(Vector2(17.,s.size.y-15.),Vector2(s.size.x-34.,7.),m.progress)

func _thermal_lcd(s):
	var label:="CPU  +  AIR"
	if d.kind=="console":label="APU  +  AIR"
	s.text(label,20.,48.,31,s.LIT,-1.,false,true)
	var point:String=m._step_id if m._step_id else m._operating_point
	s.text(point.to_upper() if point else "READY",290.,48.,29,s.TRACE)
	s.line(Vector2(16.,69.),Vector2(426.,69.))
	var run:bool=m._target_rpm>0. and m.alive()
	s.text("FAN rpm",19.,112.,29,s.MUTED)
	s.text("%d / %d"%[roundi(m._speed),roundi(m._target_rpm)] if run else "— / —",187.,112.,34,s.LIT)
	s.bar(Vector2(20.,132.),Vector2(399.,10.),m._speed/maxf(m._target_rpm,1.),s.GOOD if m._speed>.85*m._target_rpm else s.WARN)
	s.text("CORE",19.,196.,29,s.MUTED)
	s.text("%d °C"%roundi(m._heat) if run else "—",187.,196.,35,s.LIT)
	s.bar(Vector2(20.,216.),Vector2(399.,10.),(m._heat-22.)/82. if run else 0.,s.WARN if m._heat>75. else s.GOOD)
	s.text("AIR m/s",19.,281.,29,s.MUTED)
	s.text("%.1f    %d °C"%[m._air,m._exhaust] if run else "—",187.,281.,31,s.LIT)
	s.line(Vector2(16.,305.),Vector2(426.,305.))
	if d.kind=="pc" and m.caught(5):
		var memory:String="A PASS    B %d ERR"%m._memory_errors if m._memory_errors else "A PASS    B PASS"
		if m._bus_errors:memory="%d/16 GB   LINK ERR"%m._memory_gb[2]
		s.text(memory if run else "NO MEMORY LINK",23.,364.,31,s.WARN if m._bus_errors or m._memory_errors or not run else s.GOOD)
	elif m.caught(0) and run:
		s.text("IDLE   %d rpm   %d °C"%[m._cold_rpm,m._cold_junction],18.,361.,28,s.MUTED)
	else:s.text("NO RETURN" if m._target_rpm>0. and not run else "SELECT IDLE / LOAD",18.,361.,28,s.MUTED)
	_runbar(s)

func _memory_lcd(s):
	s.text("Grove   /   Service setup",24.,52.,35,s.LIT,-1.,false,true)
	s.text("LINK ERR" if m._bus_errors else "RAM    DDR",548.,51.,28,s.WARN if m._bus_errors else s.MUTED)
	s.line(Vector2(23.,75.),Vector2(741.,75.))
	for i in 3:
		var id:String=["bankA","bankB","dual"][i]
		var at:=Vector2(21.+i*243.,99.)
		s.stripe(at,Vector2(235.,145.),s.WELL)
		var title:String=["F5    BANK A","F6    BANK B","F7    PAIRED"][i]
		s.text(title,at.x+12.,at.y+41.,28,s.TRACE if m._step_id==id else s.MUTED)
		var value:String="—"
		if m.caught(i):value="%d GB"%m._memory_gb[i]
		if m._step_id==id:value="Scan…"
		var mismatch:bool=m.caught(i) and (m._bus_errors>0 or m._memory_gb[i]!=[8,8,16][i])
		s.text(value,at.x+13.,at.y+115.,45,s.WARN if mismatch else s.LIT)
	s.text("F8    COOLING",24.,296.,29,s.TRACE if m._step_id=="stress" else s.MUTED)
	s.text("Target   %d rpm"%m._target_rpm if m._target_rpm>0. else "Target   —",436.,296.,29,s.MUTED)
	for i in 2:
		var x:=24.+i*370.
		var rate:float=m._speed if i==0 else m._second_fan
		var label:String="L" if i==0 else "R"
		s.text(label+"   %d rpm"%roundi(rate) if m._target_rpm>0. else label+"   —",x,354.,38,s.LIT)
		s.bar(Vector2(x,376.),Vector2(332.,11.),rate/maxf(1.,m._target_rpm),s.WARN if rate<m._target_rpm*.83 else s.GOOD)
	_runbar(s)

func _graphics_lcd(s):
	s.text("FRAME TEST",18.,43.,31,s.LIT,-1.,false,true)
	s.text(["IDLE","3D","VRAM"][m._preset] if m._preset>=0 else "READY",428.,45.,30,s.TRACE)
	s.line(Vector2(17.,64.),Vector2(587.,64.))
	s.stripe(Vector2(19.,83.),Vector2(279.,266.),s.WELL)
	if m._preset>=0 and m.alive():
		if m._preset==0:_test_cube(s)
		else:s.draw_texture_rect(benchmark.surface.get_texture(),Rect2(19.,83.,279.,266.),false)
		if m._vram_error:
			for i in 9:
				var y:float=fposmod(i*57.+floorf(t*5.)*11.,240.)
				s.stripe(Vector2(41.+(i%3)*23.,92.+y),Vector2(111.+(i%4)*18.,6.),[s.WARN,s.GOOD,s.TRACE][i%3])
		s.text("%d fps"%m.live_fps(),329.,145.,44,s.LIT)
		s.text("%d MHz"%m.live_clock(),329.,213.,35,s.LIT)
		s.text("%d °C"%roundi(m._heat),329.,280.,40,s.WARN if m._heat>80. else s.LIT)
		s.text("%d rpm"%roundi(m._speed),329.,331.,28,s.MUTED)
	else:
		s.text("NO LINK" if m._preset>=0 else "STANDBY",44.,221.,32,s.MUTED)
		s.text("Select a test",321.,216.,30,s.MUTED)
	_runbar(s)

func _test_cube(s):
	var pts:=PackedVector2Array()
	var step:=maxf(1.,m._fps)
	var phase:float=floorf(t*step)/step
	var basis:=Basis(Vector3.RIGHT,-.58)*Basis(Vector3.UP,phase*(.3 if m._preset==0 else .97)+.63)
	for i in 8:
		var v:=Vector3(-1. if i%2==0 else 1.,-1. if i&2==0 else 1.,-1. if i&4==0 else 1.)
		v=basis*v
		pts.append(Vector2(157.,213.)+Vector2(v.x,v.y)*68.*4.2/(4.2-v.z))
	for i in 8:
		for bit in [1,2,4]:
			if i&bit:continue
			s.line(pts[i],pts[i+bit],s.GOOD if i<4 else s.TRACE,4.)
			if m._preset==2 and bit==1:s.line(pts[i],pts[(i+1)^2],s.TRACE,2.)
