extends RefCounted
## Presentation only. Positions are centimetres on the manufactured face.
## The deck disposes the duplicate meshes, service tools and their viewports.
## A contact always travels back through Fixture before it can affect a display.
const Still=preload("res://bench/live/reference.gd")
const Hub=preload("res://bench/live/hub.gd")
const Return=preload("res://ui/meters/signals.gd").Return
const Pixels=preload("res://bench/live/pixels.gd")
const INK:=Color("0b201e")
const GLASS:=Color("0e2929")
const PALE:=Color("fff9eb")
const SOFT:=Color("bdd5ca")
const MINT:=Color("b9edce")
const RUST:=Color("ffb291")
const GOLD:=Color("ffd074")
const BLUE:=Color("85d8ec")
const BARS:=[Color("d9d9d9"),Color("d9d900"),Color("00d9d9"),Color("00d900"),Color("d900d9"),Color("d90000"),Color("0000d9")]
const RADIO_PIVOT:=Vector3(6.22,0.,2.116)
const TABLET_SIZE:=Vector2(16.86,22.46)
const JACK_Z:=8.03
const TRAVEL:=1.96
const RAIL:=14.8
const REELS:=["supply","takeup"]
const CHANNELS:=["coneL","coneR"]
const TAPE_KEYS:=["rewind","play","forward","stop","pause"]
var d
var m
var g
var h:Hub
var screen:Pixels
var _display:SubViewport
var _last_revision:=-1
var _last_time:=0.
var _dynamic:=false
var _face:Node3D
var _pieces:Dictionary={}
var _sliders:={}
var _antenna:Node3D
var _needle:Node3D
var _pen:Node3D
var _plug:Node3D
var _grip:Node3D
var _grip_mark:Label3D
var _lead:Node3D
var _track:Node3D
var _motor:Node3D
var still:Still
var _known:Texture2D
var _oscillator:AudioStreamPlayer
var _heard:=0
var _voiced:=0
var _blank:=false

func setup(deck):
	d=deck
	m=d.m
	g=d.geo
	h=Hub.new(d)
	_face=d.face
	screen=Pixels.new()
	match d.kind:
		"tv":_tv()
		"camera":_camera()
		"radio":_radio()
		"player":_player()
		"speaker":_speaker()
		"router":_router()
		"reader":_reader()
		"tablet":_tablet()
		"phone":_phone()
	_display=screen.get_parent()

func update(delta:float):
	h.update()
	for id in _sliders:
		var node:Node3D=_sliders[id][0]
		var held:bool=m.pressed==id or (not d.b.reduced and m.selected==id and m.since<.12)
		if d.kind=="player" and id in ["play","rewind","forward","pause"] and m._mode==id:held=true
		node.position.y=_sliders[id][1]-(.087 if held else 0.)
	match d.kind:
		"tv":
			for i in 4:h.glow("p"+str(i),m.caught(i),"ffe9a1" if m._mode=="pattern"+str(i) else "72f4c9")
			_dynamic=m.response_profile in [Return.MODULE,Return.BURST] and m._mode!=""
		"camera":
			if not _known and is_instance_valid(still) and still.picture:
				_known=still.picture
				_last_revision=-1
			_dynamic=m.camera_live() and (m._mode in ["finder","focus"] or m.since<.45)
			h.glow("af",m.focused)
		"radio":_radio_motion(delta)
		"player":_transport_motion()
		"speaker":_speaker_motion()
		"router":_network_motion()
		"reader":_dynamic=m.page_event and m.since<.34
		"tablet":_stylus_motion()
		"phone":_cradle_motion()
	# Static pages and large patterns should cost nothing between gestures.
	# One additional redraw seals the final frame of a short animation.
	var animated:bool=_dynamic and not d.b.reduced
	if _last_revision!=m.signal_revision or animated or _last_time>0.:
		_last_revision=m.signal_revision
		_last_time=1. if animated else 0.
		screen.dimmed=_blank and not m.alive()
		screen.queue_redraw()
		_display.render_target_update_mode=SubViewport.UPDATE_ONCE

func cleanup():
	if is_instance_valid(screen):screen.paint=Callable()
	if is_instance_valid(_oscillator):_oscillator.stop()
	h=null
	d=null
	m=null
	g=null
	_known=null
	still=null
	_pieces.clear()
	_sliders.clear()

func _button(id:String,node:Node3D,at:Vector3,size:Vector2,tip:String):
	d.area(id,at,size,1)
	d.tip(id,tip)
	_sliders[id]=[node,node.position.y]

func _spin(node:Node3D,pivot:Vector3,radians:float):
	var basis:=Basis(Vector3.UP,-radians)
	node.transform=Transform3D(basis,pivot-basis*pivot)

func _brackets(p:Pixels,at:Vector2,size:Vector2,tint:Color,w:=4.,length:=17.):
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var c:Vector2=at+size*Vector2(i,j)*.5
			p.line(c,c-Vector2(i*length,0.),tint,w)
			p.line(c,c-Vector2(0.,j*length),tint,w)

func _tv():
	d.pitch=81.
	screen.attach(d,"Panel",Vector3(0.,.231,-.793),Vector2(48.378,27.116),Vector2i(960,540),_draw_tv)
	_blank=true
	var remote:=h.body(d.root,Vector3(31.4,.088,.35),Vector2(9.1,23.8),"374345",1.33)
	h.legend(remote,Vector3(0.,.043,-9.84),"L U M E N",.897,"ffe7bd")
	for i in 4:
		var z:=-6.49+i*4.49
		var id:="pattern"+str(i)
		var key:="BARS" if i==0 else str(m.PATTERNS[i]).to_upper()
		h.key(remote,id,Vector3(-.43,.039,z),Vector2(5.9,3.28),key,["Internal colour bars","Full white field","Red channel only","Check geometry and lines"][i],"e1d8bd","142d2b",1.21)
		h.lamp(remote,"p"+str(i),Vector3(3.277,.082,z),.32)
	for i in 3:g.box(remote,Vector3(0.,.032,9.57+i*.405),Vector3(4.87,.046,.141),"20272c",.066)

func _draw_tv(p:Pixels):
	if not m._mode:
		p.draw_rect(Rect2(0,0,960,540),Color("101d29"))
		for i in 7:p.stripe(Vector2(345.+i*39.,138.),Vector2(36.,66.),BARS[i])
		p.text("PANEL CHECK",0,294,60,PALE,960,true,true)
		p.text("Choose a pattern on the remote",0,364,33,SOFT,960,true)
		return
	match m._mode:
		"pattern0":
			for i in 7:
				var a:=roundf(i*960./7.)
				var b:=roundf((i+1.)*960./7.)
				p.stripe(Vector2(a,0.),Vector2(b-a,371.),BARS[i])
				p.stripe(Vector2(a,371.),Vector2(b-a,59.),BARS[6-i] if i%2==0 else Color("0b0b0b"))
			for i in 10:p.stripe(Vector2(i*96.,430.),Vector2(96.,110.),Color.WHITE.lerp(Color.BLACK,i/9.))
		"pattern1":p.draw_rect(Rect2(0,0,960,540),Color("f5f5f5"))
		"pattern2":p.draw_rect(Rect2(0,0,960,540),Color("e90000"))
		"pattern3":
			for y in 9:
				for x in 16:
					var r:=Rect2(x*60.,y*60.,60.,60.)
					p.draw_rect(r,Color("151a20") if (x+y)%2 else Color("525a64"))
					p.draw_rect(r,Color("d3d9dc"),false,1.9)
			p.ring(Vector2(480,270),235.,Color.WHITE,4.)
			p.ring(Vector2(480,270),56.,Color.WHITE,3.)
			p.line(Vector2(390,270),Vector2(570,270),Color.WHITE,3.)
			p.line(Vector2(480,180),Vector2(480,360),Color.WHITE,3.)
	# Local stripes follow a fixed ribbon channel across unrelated patterns.
	# Intermittent columns modulate gently. No full-screen flashing.
	match m.response_profile:
		Return.LOCAL:
			for y in [111.,286.,310.,412.]:
				p.stripe(Vector2(0.,y),Vector2(960.,16.),Color("09141bdf"))
				p.stripe(Vector2(0.,y+1.),Vector2(960.,3.),Color("53cacf"))
				p.stripe(Vector2(0.,y+17.),Vector2(960.,3.),Color("fc9ba1"))
		Return.MODULE:
			for x in [213.,634.,659.]:
				p.stripe(Vector2(x,0.),Vector2(15.,540.),Color(.047,.078,.13,.65+.2*sin(m.time*4.+x)))
				p.stripe(Vector2(x+4.,0.),Vector2(3.,540.),Color("97b592"))
		Return.BURST,Return.CORRUPT:_pixel_loss(p)

func _pixel_loss(p:Pixels):
	var stable:bool=m.response_profile==Return.CORRUPT
	var seq:=0 if stable else floori(m.time*2.)
	for i in 27:
		var x:=posmod(i*31+seq*9,18)*p.size.x/19.
		var y:=posmod(i*7+seq*3,11)*p.size.y/12.
		p.stripe(Vector2(x,y),Vector2(p.size.x*.092,p.size.y*.09),Color("48153b") if stable and i%2 else Color("06121be3"))
		p.stripe(Vector2(x,y),Vector2(p.size.x*.085,3.),Color("8ae7dd"))

func _camera():
	d.pitch=79.
	_blank=true
	screen.attach(d,"Monitor",Vector3(-1.347,.229,0.),Vector2(8.223,5.786),Vector2i(640,450),_draw_camera)
	if is_instance_valid(still):_known=still.picture
	for i in 2:
		var id:="capture" if i else "focus"
		var at:=Vector3(4.07+i*1.42,.231,-2.19)
		var key:Node3D=g.group(_face,at)
		g.disk(key,Vector3.UP*.02,.407,.194,"d95036" if i else "b6c5be",.38)
		h.legend(key,Vector3.UP*.13,"●" if i else "AF",.345,"fff5d9" if i else "112b2a")
		h.legend(_face,Vector3(at.x-.059,.054,-3.24),"SHOT" if i else "FOCUS",.283)
		_button(id,key,at+Vector3.UP*.11,Vector2(1.21,1.15),"Take a photo" if i else "Check autofocus")
	var center:=Vector3(4.965,.456,.456)
	h.key(_face,"finder",center+Vector3(0.,-.127,-.831),Vector2(1.62,.916),"LIVE","View the sensor feed","425256","ffefcf",.343)
	h.key(_face,"review",center+Vector3(0.,-.127,.831),Vector2(1.762,.916),"SAVED","Play a known good photo","425256","ffefcf",.327)
	h.lamp(_face,"af",Vector3(4.965,.371,.456),.139)

func _draw_camera(p:Pixels):
	var saved:bool=m._mode=="review"
	var shot:bool=m._mode=="capture"
	var video:bool=m.camera_live()
	var bad:bool=m.response_profile in [Return.BURST,Return.CORRUPT]
	p.draw_rect(Rect2(0.,0.,640.,450.),Color("101317"))
	if saved and _known:
		var source:=Vector2(_known.get_size())
		var width:=source.y*640./346.
		p.draw_texture_rect_region(_known,Rect2(0,52,640,346),Rect2((source.x-width)*.5,0.,width,source.y))
	elif saved:
		# The existing focus chart doubles as a static display check until
		# the saved photo is ready. The animated sensor feed stays separate.
		_focus_chart(p,0.)
	elif video:
		var fps:int=m.camera_fps()
		var frame:=int(m.image_frame) if shot else floori(m.time*fps)
		_focus_chart(p,float(frame)/fps)
		if not shot:
			var focus:bool=m._mode=="focus"
			var side:float=192.-(m._camera_check*45. if focus and not d.b.reduced else 45. if focus else 0.)
			_brackets(p,Vector2(320,225),Vector2.ONE*side,Color("0b1516"),10.,29.)
			_brackets(p,Vector2(320,225),Vector2.ONE*side,MINT if m.focused else GOLD if focus else PALE,5.,29.)
		elif not d.b.reduced and m.since<.21:
			var amount:=1.-smoothstep(.03,.21,m.since)
			p.stripe(Vector2(0.,52.),Vector2(640.,173.*amount),Color("121619"))
			p.stripe(Vector2(0.,398.-173.*amount),Vector2(640.,173.*amount),Color("121619"))
	else:
		p.text("No live image",0,239,38,SOFT,640,true,true)
	if bad:_pixel_loss(p)
	var title:="PLAYBACK" if saved else "CAPTURE" if shot else "LIVE"
	var result:="%d fps"%m.camera_fps()
	if saved:result="REFERENCE"
	elif not video:result="NO FRAME"
	elif m.response_profile==Return.CORRUPT:result="DATA ERROR"
	elif shot:result="STORED" if m.frame_written else "WRITE ERROR"
	elif m._mode=="focus":result="AF LOCK" if m.focused else "AF SEARCH"
	p.stripe(Vector2.ZERO,Vector2(640,52),Color("11191f"))
	p.stripe(Vector2(0,398),Vector2(640,52),Color("11191f"))
	p.draw_circle(Vector2(28.,26.),9.,MINT if saved else Color("f79465"))
	p.text(title,52,37,30,PALE)
	p.text(result,367,37,29,MINT if saved or m.focused and not shot or shot and m.frame_written else RUST if not video or shot else PALE,260,true)
	if saved:
		p.text("IMG_0001.JPG" if _known else "TEST CARD",19,436,29,PALE)
		p.text("1 / 1",476,436,29,SOFT)
	else:
		p.text("1/250   F4.0   ISO 200",18,436,28,PALE)
		p.text("%04d"%m.shots,526,436,28,GOLD)

func _focus_chart(p:Pixels,t:float):
	# Calibration target under the camera. A rotating bar shows frame cadence.
	var center:=Vector2(320.,225.)
	p.stripe(Vector2(0.,52.),Vector2(640.,346.),Color("cecabe"))
	for y in 2:
		for i in 9:
			p.stripe(Vector2(97.+50.*i,72.+y*274.),Vector2(47.,31.),[Color("1d434b"),Color("3d8c84"),Color("b0dacc"),Color("f8ecc6"),Color("e39a56"),Color("cc634a"),Color("79374f"),Color("493d58"),Color("282d3d")][i] if not y else Color.WHITE.lerp(Color.BLACK,i/8.))
	for sx in [-1.,1.]:
		for y in 3:
			for i in (4+y*2):
				var gap:=51./(4.+y*2.)
				p.stripe(Vector2(295.+sx*201.+i*gap,131.+y*67.),Vector2(gap*.5,50.),Color("21252a"))
	p.draw_circle(center,105.,Color("faf3df"),true,-1.,true)
	# Resolving the centre spokes is the fine focus check.
	var sharpness:=1. if m.focused and d.b.reduced else (smoothstep(.06,.89,m._camera_check) if m.focused else 0.)
	for i in 24:
		var a:=TAU*i/24.
		p.draw_colored_polygon(PackedVector2Array([center,center+Vector2.from_angle(a)*103.,center+Vector2.from_angle(a+TAU/48.)*103.]),Color("101d27"))
	p.draw_circle(center,78.-52.*sharpness,Color(.44,.465,.45,.85*(1.-sharpness)),true,-1.,true)
	p.draw_circle(center,24.,Color("213b40"),true,-1.,true)
	p.line(center,center+Vector2.from_angle(t*2.)*99.,Color("e56b3e"),8.)
	p.ring(center,106.,Color("413e39"),3.)
	p.draw_circle(center,7.,Color("f7dda4"))

func _reader():
	d.pitch=79.
	_blank=true
	var at:=Vector3(-.321,.201,-.736)
	var size:=Vector2(10.8,15.49)
	screen.attach(d,"LeafPage",at,size,Vector2i(504,724),_draw_page)
	d.area("tap",at,size)
	d.tip("tap","Tap to turn the page")
	_pieces=d.group_face(_page_selector)
	h.legend(_face,Vector3(0.,.144,8.228),"L E A F",.532,"d6ceba")
	for i in 2:
		var key:="next" if i else "previous"
		var center:=Vector3(5.981,.215,-1.36+2.72*i)
		var node:Node3D=_pieces[key]
		g.box(node,center,Vector3(.85,.159,2.1),"ada895",.252)
		h.legend(node,center+Vector3.UP*.09,"›" if i else "‹",.792,"1d3430")
		_button(key,node,center,Vector2(1.35,2.35),"Next page" if i else "Previous page")

func _page_selector(point:Vector3)->String:
	if point.x>5.53 and point.y>.106 and absf(point.z)<2.5:return "next" if point.z>0. else "previous"
	return ""

const STORIES:=[
	["The first frost","Each morning, before the","sun warmed the glass, we","counted the tracks below","the old pear tree.","By Friday the smallest set","led to our door."],
	["A visitor","We put a saucer of water","under the bench. By noon,","a very small dog had made","a bed of our work gloves.","He left one glove outside","for us to find."],
	["Two cups","The kettle clicked, and the","dog came running. We let","him nose the milk jug and","waited for the rain to lift.","Then we set out together","for the orchard."],
	["The ladder","Past the gate we found a","ladder in the tall grass.","A blue ribbon marked the","first rung and the last.","From the top we could see","all the way to the river."]]

func _draw_page(p:Pixels):
	var paper:=Color("e5e3ce")
	var ink:=Color("29332f")
	var story:Array=STORIES[m._pages%STORIES.size()]
	p.draw_rect(Rect2(Vector2.ZERO,p.size),paper)
	p.text("T H E   O R C H A R D",0,54,25,ink,504,true)
	p.line(Vector2(43,75),Vector2(461,75),ink,2.)
	_etching(p,ink,paper)
	p.text(story[0],0,289,41,ink,504,true,true)
	for i in 6:
		var y:=353.+40.*i+(18 if i>=4 else 0)
		p.draw_string(d.m.h.regular,Vector2(43.,y),story[1+i],HORIZONTAL_ALIGNMENT_LEFT,424.,31,ink)
	p.line(Vector2(43,620),Vector2(461,620),ink,2.)
	p.text("PAGE  %02d"%m._pages,0,682,34,ink,504,true)
	# The stalled line still carries ink at its previous baseline.
	if m.ghost_line:
		p.stripe(Vector2(0.,366.),Vector2(504.,36.),Color("c5c6b5ef"))
		p.draw_string(d.m.h.regular,Vector2(43.,393.),STORIES[m.last_page%STORIES.size()][2],HORIZONTAL_ALIGNMENT_LEFT,424.,31,Color("515348"))
	if m.page_event:
		match m.response_profile:
			Return.CORRUPT:
				for i in 11:p.stripe(Vector2(0.,97.+i*57.),Vector2(504.,8.),ink)
		if not d.b.reduced and m.since<.33:
			p.stripe(Vector2(0.,m.since/.33*793.-69.),Vector2(504.,69.),Color("474e473d"))

func _etching(p:Pixels,ink:Color,paper:Color):
	var x:=239.+float(m._pages%4-2)*9.
	p.ring(Vector2(311,163),48.,ink,2.)
	for i in 12:
		var y:=199.+i*2.5
		var start:=156.+i*3.7
		p.line(Vector2(start,y),Vector2(354.-i*3.7,y),ink,1.1)
	for i in 9:
		var root:=Vector2(x,206.)
		var dir:=Vector2.from_angle(-PI*.5+sin(i*4.3)*.746)
		var top:=root+dir*(77.+18.*cos(i*2.))
		p.line(root,top,ink,3.)
		for j in 5:
			var f:=top+Vector2.from_angle(j*TAU/5.)*15.
			p.draw_circle(f,13.,paper,true,-1.,true)
			p.ring(f,12.,ink,2.)
		p.draw_circle(top,7.,ink)

func _tablet():
	d.pitch=79.
	_blank=true
	var at:=Vector3(0.,.16,0.)
	screen.attach(d,"PenSurface",at,TABLET_SIZE,Vector2i(600,800),_draw_panel)
	d.area("canvas",at,TABLET_SIZE)
	d.tip("canvas","Drag a line through all bands")
	_pen=g.group(_face)
	g.disk(_pen,Vector3(0.,.015,0.),.063,.112,"171e24",.094)
	g.disk(_pen,Vector3(0.,.488,0.),.095,.862,"a4adb2",.28)
	g.disk(_pen,Vector3(0.,2.023,0.),.286,2.237,"363e4a",.318)
	g.disk(_pen,Vector3(0.,3.185,0.),.323,.126,"e2af63")
	g.disk(_pen,Vector3(0.,6.431,0.),.321,6.41,"dedbd2",.29)
	g.disk(_pen,Vector3(0.,9.715,0.),.304,.177,"a96855",.242)
	for i in 7:g.disk(_pen,Vector3(0.,1.418+i*.178,0.),.31,.056,"171f24")
	g.box(_pen,Vector3(.04,4.582,-.28),Vector3(.241,1.18,.127),"4d5054",.09)
	d.include(Vector3(10.67,-.7,0.),Vector2(1.,10.6))

func _stylus_motion():
	if m.pressed=="canvas" and not m._pen.is_empty():
		var uv:Vector2=m.pen_uv(m._pen[-1])
		var pos:Vector2=(uv-Vector2.ONE*.5)*TABLET_SIZE
		_pen.position=Vector3(pos.x,.202,pos.y)
		_pen.quaternion=Quaternion(Vector3.UP,Vector3(.61,.76,-.35).normalized())
	else:
		_pen.position=Vector3(10.62,-1.095,4.6)
		_pen.quaternion=Quaternion(Vector3.UP,Vector3.FORWARD)

func _draw_panel(p:Pixels):
	p.draw_rect(Rect2(Vector2.ZERO,p.size),Color("0e2228"))
	for i in 31:
		var x:=20.*i
		p.line(Vector2(x,0.),Vector2(x,800.),Color("36605f") if not i%5 else Color("233f43"),1.5)
	for i in 41:
		var y:=20.*i
		p.line(Vector2(0.,y),Vector2(600.,y),Color("36605f") if not i%5 else Color("233f43"),1.5)
	for i in 3:
		var x:=94.+206.*i
		var color:=MINT if m.caught(i) else SOFT
		p.stripe(Vector2(x-62.,0.),Vector2(124.,800.),Color(color,.059))
		p.draw_circle(Vector2(x,67.),38.,INK)
		p.ring(Vector2(x,67.),36.,color,3.)
		p.text(["A","B","C"][i],x-36.,80.,39,color,72.,true,true)
		if m.caught(i):p.line(Vector2(x-25.,119.),Vector2(x+25.,119.),MINT,6.)
	if m._pen.is_empty():
		for i in range(0,58,2):
			var a:=53.+8.52*i
			var b:=a+8.52
			p.line(Vector2(a,383.-95.*sin(a*.016)),Vector2(b,383.-95.*sin(b*.016)),Color("a1bdb7"),4.)
		p.draw_circle(Vector2(53,383.-95.*sin(53.*.016)),12.,GOLD)
		p.text("Draw across the grid",0,635,37,PALE,600,true,true)
	else:
		var run:=PackedVector2Array()
		for i in m._pen.size():
			if m.ink_valid[i]:run.append(m.pen_uv(m._pen[i])*p.size)
			if not m.ink_valid[i] or i==m._pen.size()-1:
				if not run.is_empty():
					if run.size()>1:
						p.draw_polyline(run,Color("070f13"),15.,true)
						p.draw_polyline(run,GOLD,8.,true)
					p.draw_circle(run[0],4.,GOLD)
					p.draw_circle(run[-1],4.,GOLD)
					run.clear()
		if m.ink_valid[-1]:
			var end:Vector2=m.pen_uv(m._pen[-1])*p.size
			p.ring(end,14.,PALE,3.)
			_brackets(p,end,Vector2.ONE*54.,PALE,2.,10.)
	p.stripe(Vector2(0.,730.),Vector2(600.,70.),Color("0b1d24d4"))
	p.text(m.note if m.note else "X —    Y —",24,777,30,PALE)
	p.text(m.gap_count(),398,777,31,RUST if m._lost else MINT,185.,true)

func _phone():
	d.pitch=78.
	screen.attach(d,"LinkReport",Vector3(0.,.128,.04),Vector2(8.032,14.66),Vector2i(412,752),_draw_usb)
	# A captive connector inside a test cradle. Only the gold jig grip
	# translates across the slot. The actual contact stays square to its port.
	var frame:Node3D=g.group(_face,Vector3(0.,-.984,JACK_Z+2.46))
	g.box(frame,Vector3.ZERO,Vector3(8.8,.37,4.7),"273039",.48)
	for dir in [-1.,1.]:
		g.box(frame,Vector3(dir*3.84,.27,0.),Vector3(.91,.43,4.45),"405860",.35)
		g.box(frame,Vector3(dir*3.84,.504,0.),Vector3(.144,.06,2.821),"d2bb91",.06)
		for side in [-1.,1.]:
			g.disk(frame,Vector3(dir*3.84,.51,side*1.68),.173,.063,"adb4b6")
			g.box(frame,Vector3(dir*3.84,.546,side*1.68),Vector3(.216,.013,.051),"202c30")
	for i in 3:
		var x:=float(i-1)*1.72
		h.lamp(frame,"travel"+str(i),Vector3(x,.265,.79),.14)
	g.box(frame,Vector3(0.,.205,-.623),Vector3(6.38,.036,.29),"101620",.105)
	g.box(_face,Vector3(0.,-.54,JACK_Z-.025),Vector3(1.465,.479,.179),"6d797d",.075)
	g.box(_face,Vector3(0.,-.54,JACK_Z+.042),Vector3(1.194,.314,.161),"121b20",.069)
	h.legend(frame,Vector3(2.671,.227,1.731),"REF",.442,"eee4c7")
	_plug=g.group(_face)
	g.box(_plug,Vector3(0.,0.,-.216),Vector3(1.028,.261,.714),"adb9b6",.105)
	g.box(_plug,Vector3(0.,0.,.297),Vector3(1.418,.508,.869),"1d2b38",.163)
	g.box(_plug,Vector3(0.,.266,.3),Vector3(.734,.058,.156),"88c8cc",.063)
	_grip=g.group(_face)
	g.box(_grip,Vector3.ZERO,Vector3(2.28,.56,1.54),"d99837",.213)
	g.box(_grip,Vector3(0.,.275,0.),Vector3(2.181,.137,1.393),"f9c767",.203)
	for i in [-1.,1.]:
		for j in 2:g.box(_grip,Vector3(i*(.722+j*.154),.352,0.),Vector3(.059,.046,.854),"bc7734",.027)
	_grip_mark=h.legend(_grip,Vector3.UP*.367,"↑",.757,"142425")
	g.box(_grip,Vector3(0.,0.,.893),Vector3(.829,.483,.615),"26353f",.137)
	_lead=g.rod(_face,Vector3.ZERO,Vector3.UP,.148,"28383f")
	d.include(Vector3(0.,-.5,JACK_Z+2.52),Vector2(9.,5.02))
	d.area("plug",Vector3(0.,-.088,JACK_Z+1.86+TRAVEL),Vector2(3.28,3.2))
	d.tip("plug","Drag the grip along the jig")

func _cradle_motion():
	var rise:float=clampf((m._jack.y-235.)/61.,0.,1.)
	var side:float=clampf((m._jack.x-162.)/64.,-1.,1.)
	_grip_mark.text="↔" if m.plugged() else "↑"
	_plug.position=Vector3(0.,-.539,JACK_Z+rise*TRAVEL)
	_grip.position=Vector3(side*1.64,-.386,_plug.position.z+1.86)
	if not m.pressed:d.areas.plug[1]=_grip.position+Vector3.UP*.357
	for i in 3:h.glow("travel"+str(i),m.caught([2,0,1][i]))
	var a:=_plug.position+Vector3.BACK*.613
	var b:=_grip.position-Vector3.BACK*.431
	_lead.position=a.lerp(b,.5)
	_lead.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	_lead.scale.y=a.distance_to(b)

func _draw_usb(p:Pixels):
	p.draw_rect(Rect2(Vector2.ZERO,p.size),GLASS)
	p.stripe(Vector2(115.,0.),Vector2(182.,40.),Color("091317"))
	p.draw_circle(Vector2(267,15),9.,Color("2b3c53"))
	p.text("USB LINK",0,111,43,PALE,412,true,true)
	var col:=MINT if m.charge else SOFT
	p.draw_rect(Rect2(114.,154.,174.,86.),col,false,6.)
	p.stripe(Vector2(293.,178.),Vector2(13.,36.),col)
	p.stripe(Vector2(124.,164.),Vector2(70.,66.),col)
	if m.charge:
		p.draw_colored_polygon(PackedVector2Array([Vector2(237,166),Vector2(208,202),Vector2(229,202),Vector2(219,229),Vector2(256,193),Vector2(235,193)]),GOLD)
	p.text("42%   "+("Charging" if m.charge else "On battery"),0,296,34,col,412,true,true)
	p.stripe(Vector2(27.,343.),Vector2(358.,83.),INK)
	var linked:bool=m.data_link
	p.text("Data active" if linked else "Data offline" if m.plugged() else "Awaiting plug",28,398,38,MINT if linked else RUST if m.plugged() else SOFT,356,true,true)
	p.text("LINK HISTORY",0,497,27,SOFT,412,true)
	for i in 3:
		var x:=190.+79.*i
		p.text(["L","C","R"][i],x-28.,550,31,PALE,56.,true)
		var sample:int=m.usb_samples[[2,0,1][i]]
		for j in 2:
			var y:=598.+72.*j
			if i==0:p.text("Data" if j else "Power",26,y+11.,29,PALE)
			if sample<0:p.line(Vector2(x-10.,y),Vector2(x+10.,y),SOFT,4.)
			elif sample&(1<<j):
				p.line(Vector2(x-17.,y),Vector2(x-6.,y+11.),MINT,6.)
				p.line(Vector2(x-6.,y+11.),Vector2(x+17.,y-14.),MINT,6.)
			else:
				p.line(Vector2(x-12.,y-12.),Vector2(x+12.,y+12.),RUST,6.)
				p.line(Vector2(x-12.,y+12.),Vector2(x+12.,y-12.),RUST,6.)
	p.stripe(Vector2(139.,725.),Vector2(134.,6.),SOFT)

func _radio():
	d.pitch=76.
	_blank=true
	_pieces=d.group_face(_tuner_selector)
	h.legend(_face,Vector3(-4.38,.649,3.329),"FINCH  FM",.481,"ffde9f")
	d.area("tuner",RADIO_PIVOT+Vector3.UP*.836,Vector2(4.227,4.06))
	d.tip("tuner","Turn, drag or scroll to tune")
	screen.attach(d,"DialGlass",Vector3(4.822,.537,-2.412),Vector2(7.68,3.265),Vector2i(610,260),_draw_scale)
	_needle=g.box(_face,Vector3(4.822,.566,-2.476),Vector3(.075,.041,.92),"e55733",.027)
	for i in 3:
		var id:="preset"+str(i)
		var name:="%d"%m.STATIONS[i]
		h.key(_face,id,Vector3(2.23+2.46*i,.215,4.959),Vector2(2.034,.931),name,name+" MHz preset","744630","fdeac6",.513)
		h.lamp(_face,id,Vector3(3.402+i*2.46,.303,4.951),.086)
	for i in 2:
		var id:="plus" if i else "minus"
		h.key(_face,id,Vector3(1.71+1.101*i,.716,2.434),Vector2(.866,1.25),"+" if i else "−","Raise frequency" if i else "Lower frequency","6b4535","ffefcb",.63)
	var base:=Vector3(-8.47,-.241,-6.1)
	g.box(_face,base,Vector3(1.054,.723,.87),"4a3c33",.18)
	g.disk(_face,base+Vector3.UP*.411,.478,.352,"92938b")
	g.disk(_face,base+Vector3.UP*.602,.349,.067,"4c433b")
	g.box(_face,base+Vector3.UP*.642,Vector3(.461,.034,.07),"c2c6b9")
	_antenna=g.group(_face,base+Vector3.UP*.193)
	for i in 4:
		var a:=Vector3(i*3.75,.09*i,-.39*i)
		var end:=Vector3((i+1)*3.75,.09*(i+1),-.39*(i+1))
		g.rod(_antenna,a,end,.186-i*.029,"d0d3d4")
		g.rod(_antenna,end-Vector3.RIGHT*.22,end,.21-i*.025,"817a72")
	g.rod(_antenna,Vector3(15.,.36,-1.56),Vector3(15.67,.36,-1.628),.209,"453833")
	d.area("aerial",base+Vector3(.145,.649,-.055),Vector2(1.62,1.45))
	d.include(base+Vector3(8.,.5,-1.452),Vector2(16.,1.02))
	d.tip("aerial","Extend or retract the aerial")

func _tuner_selector(v:Vector3)->String:
	if v.y>.358 and v.z>-.05 and Vector2(v.x-RADIO_PIVOT.x,v.z-RADIO_PIVOT.z).length()<2.177:return "tuner"
	return ""

func _radio_motion(dt:float):
	_spin(_pieces.tuner,RADIO_PIVOT,m._tuned*PI*1.5-PI*.75+.51)
	_needle.position.x=1.431+6.782*m._tuned
	var extent:=1. if m.extended else .257
	_antenna.scale.x=extent if d.b.reduced else move_toward(_antenna.scale.x,extent,dt*3.51)
	_antenna.scale.z=_antenna.scale.x
	var length:=15.94*_antenna.scale.x
	d.areas.aerial[1]=_antenna.position+Vector3(length*.5-.31,.28,-length*.053)
	d.areas.aerial[2]=Vector2(length+1.04,length*.106+1.11)
	for i in 3:
		var pair:Vector2=m.fm_samples[i]
		h.glow("preset"+str(i),m.caught(i),h.MINT if m.fm_steady(pair) else h.ORANGE)
	_dynamic=m.fm_cutout()

func _draw_scale(p:Pixels):
	var face:=Color("302a23")
	var amber:=Color("ffce82")
	p.draw_rect(Rect2(Vector2.ZERO,p.size),face)
	p.text("FM",22,56,39,amber)
	p.text("%.1f MHz"%m.fm_mhz(),91,57,44,PALE)
	var status:String=m.fm_status().to_upper()
	var label:="LOCK / "+status if status in ["CUTS","SILENT"] else status
	p.text(label,337,55,32,MINT if status=="LOCK" else RUST if m.station>=0 else amber,264.,true)
	for i in 41:
		var x:=36.+13.45*i
		p.line(Vector2(x,147.),Vector2(x,117. if i%8 else 104.),amber if i%2==0 else Color("a19177"),3.)
		if i%8==0:p.text(str(88+i/2),x-35.,101.,29,PALE,70.,true)
	for i in 3:
		var x:float=36.+(m.STATIONS[i]-88.)*26.9
		p.draw_colored_polygon(PackedVector2Array([Vector2(x-9.,163.),Vector2(x+9.,163.),Vector2(x,150.)]),MINT)
	for i in 2:
		var y:=176.+41.*i
		var level:float=m.fm_audio() if i else m._level
		p.text("AUDIO" if i else "SIGNAL",24,y+26.,28,amber)
		for j in 14:
			var tint:=MINT if j<11 else amber
			p.stripe(Vector2(161.+30.*j,y+2.),Vector2(24.,22.),tint if level*14.>j else Color("5c5141"))

func _speaker():
	d.pitch=72.
	_pieces=d.group_face(_cone_selector)
	for i in 3:
		var id:String=["plus","channel","minus"][i]
		var center:=Vector3(0.,.477,-2.071+i*2.071)
		if i==1:
			g.disk(_pieces[id],center,.654,.095,"e8b767")
			h.legend(_pieces[id],center+Vector3.UP*.056,"L/R",.471,"24363e")
		_button(id,_pieces[id],center,Vector2(1.696,1.73),["Raise frequency","Stereo, left or right","Lower frequency"][i])
	for i in 2:
		var x:float=-5.631+i*11.262
		h.legend(_face,Vector3(x,.233,4.628),"R" if i else "L",.656)
		h.lamp(_face,CHANNELS[i],Vector3(x-.684,.224,4.627),.145)
	var lid:=h.body(d.root,Vector3(21.58,.081,.216),Vector2(11.66,15.342),"b8c6bb",1.483)
	h.link(_face,Vector3(11.866,-2.108,0.),lid,Vector3(-5.748,-.756,1.41))
	h.legend(lid,Vector3(0.,.049,-6.884),"REFERENCE   /   SWEEP",.605,"1c3634")
	var at:=Vector3(0.,.19,-2.763)
	h.bezel(lid,at,Vector2(10.,6.398))
	screen.attach(d,"ToneMeter",at,Vector2(10.,6.398),Vector2i(490,314),_draw_sweep,lid)
	var center:=Vector3(0.,.093,3.971)
	g.disk(lid,center,2.645,.266,"212c2c")
	_needle=g.group(lid,center)
	g.disk(_needle,Vector3.UP*.566,2.42,1.068,"465252",2.21)
	g.disk(_needle,Vector3.UP*1.109,2.17,.116,"243338",2.006)
	g.box(_needle,Vector3(0.,1.187,-1.453),Vector3(.165,.069,1.013),"efb15f",.066)
	for i in 27:
		var cap:Node3D=g.group(_needle)
		cap.rotation.y=i*TAU/27.
		g.box(cap,Vector3(0.,.601,-2.302),Vector3(.178,.581,.112),"243138",.046)
	for i in 13:
		var stroke:Node3D=g.group(lid,center)
		stroke.rotation.y=(i-6)*PI/8.
		g.box(stroke,Vector3(0.,.016,-2.932),Vector3(.09,.057,.365 if not i%3 else .204),"314c45")
	h.legend(lid,Vector3(-3.794,.072,5.89),"63",.738,"1d332f")
	h.legend(lid,Vector3(3.794,.072,5.89),"8k",.738,"1d332f")
	d.area("tuner",center+Vector3.UP*1.13,Vector2(5.176,5.176),1,lid)
	d.tip("tuner","Drag or scroll to sweep")
	_oscillator=AudioStreamPlayer.new()
	_oscillator.bus=&"Tools"
	d.root.add_child(_oscillator)

func _cone_selector(v:Vector3)->String:
	if absf(v.x)<.879 and v.y>.208:
		if v.z< -1.:return "plus"
		return "minus" if v.z>1. else "channel"
	if v.y>.311 and Vector2(absf(v.x)-5.631,v.z).length()<3.549:
		return "coneL" if v.x<0. else "coneR"
	return ""

func _speaker_motion():
	_needle.rotation.y=PI*.75-m._tuned*PI*1.5
	for i in 2:
		var id:String=CHANNELS[i]
		var level:float=m.output[i]
		h.glow(id,m.tones>0 and m.routing!=2-i,h.MINT if m.band_full(level) else h.ORANGE)
		if d.b.reduced:
			_pieces[id].position.y=0.
			continue
		# Stroboscopic viewing of the excursion, not the audio oscillator.
		var shift:float=.146*level*(1.-.86*m._tuned)*sin(m.time*TAU*(3.+1.82*m._tuned))
		_pieces[id].position.y=shift
	# Coalesce fast mouse updates to the most recent return at the end
	# of the current envelope. Never queue stale sweeps.
	# A muted channel cannot keep playing the previous stereo burst.
	var active:=int(m.output.x>0.)+2*int(m.output.y>0.)
	if m.tones<_heard or active!=_voiced:
		if _oscillator.playing:_oscillator.stop()
		_voiced=active
		if m.tones<_heard:_heard=m.tones
	if m.tones!=_heard and not _oscillator.playing:
		_heard=m.tones
		if AudioServer.get_bus_index(&"Tools")>=0 and m._level>.03:
			_tone(m.frequency_hz(),m.output)

func _tone(hz:int,levels:Vector2):
	# Nonmusical stereo reference burst. Limit to one short, zero-ended tone
	# at a time. No notes, music bus changes or dependencies on actual hardware.
	var sound:=AudioStreamWAV.new()
	sound.mix_rate=24000
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.stereo=true
	var samples:=PackedByteArray()
	samples.resize(2400*4)
	var amplitude:=1390.*(1.-.54*smoothstep(400.,2700.,hz))
	for i in 2400:
		var envelope:=smoothstep(0.,230.,i)*(1.-smoothstep(1570.,2399.,i))
		var value:=sin(i*TAU*hz/24000.)*envelope*amplitude
		samples.encode_s16(4*i,roundi(value*levels.x))
		samples.encode_s16(4*i+2,roundi(value*levels.y))
	sound.data=samples
	_oscillator.stream=sound
	_oscillator.play()

func _draw_sweep(p:Pixels):
	p.text("%d Hz"%m.frequency_hz(),18,54,37,PALE)
	p.text(m.band_label(m.FULL_BAND)+"+",184,54,31,SOFT,105,true)
	p.text(m.ROUTES[m.routing],293,54,34,MINT,178,true,true)
	for i in 9:
		var x:=34.+52.68*i
		p.line(Vector2(x,88.),Vector2(x,211.),Pixels.LINE,2.)
	for i in 3:p.line(Vector2(34.,92.+59.*i),Vector2(456.,92.+59.*i),Pixels.LINE,2.)
	for j in 2:
		var col:=BLUE if j else GOLD
		var v:float=m.output[j]
		var y:=254.+j*43.
		p.text("R" if j else "L",17,y,34,col)
		var active:bool=m.routing!=2-j
		var weak:bool=m.tones>0 and active and not m.band_full(v)
		p.bar(Vector2(68.,y-23.),Vector2(267.,21.),v,RUST if weak else col)
		var ref_x:float=68.+267.*m.FULL_BAND
		p.line(Vector2(ref_x,y-27.),Vector2(ref_x,y+2.),PALE,3.)
		p.text(m.band_label(v) if active else "OFF",350.,y,32,RUST if weak else PALE,125.,true)
		for i in range(1,m.sweep.size()):
			if m.sweep[i-1][j]<0. or m.sweep[i][j]<0.:continue
			var dx:float=422./(m.BAND_STEPS-1)
			p.line(Vector2(34.+dx*(i-1),209.-m.sweep[i-1][j]*115.),Vector2(34.+dx*i,209.-m.sweep[i][j]*115.),col,4.)
	var pos:float=34.+422.*m._tuned
	p.line(Vector2(pos,75.),Vector2(pos,215.),PALE,3.)

func _player():
	d.pitch=76.
	_pieces=d.group_face(_transport_selector)
	var film:="593c31"
	# The supply pack is fuller than the take-up pack. Follow both
	# tangents over the guide rollers and past the playback head.
	for i in 2:
		var x:float=-2.337+i*4.674
		var radius:=1.62 if not i else 1.23
		var edge:float=x+(-radius if not i else radius)
		g.disk(_face,Vector3(x,.267,-1.453),1.698,.009,"696f69")
		g.disk(_face,Vector3(x,.282,-1.453),radius,.024,film)
		g.rod(_face,Vector3(edge,.282,-1.453),Vector3(edge,.282,.437),.036,film)
		g.disk(_face,Vector3(edge,.282,.438),.172,.111,"303337")
		g.disk(_face,Vector3(edge,.344,.438),.113,.047,"b0b6ae")
	g.rod(_face,Vector3(-3.957,.286,.595),Vector3(3.567,.286,.595),.039,film)
	g.box(_face,Vector3(0.,.288,.728),Vector3(1.229,.227,.352),"aab1ac",.075)
	for i in 2:
		var pivot:=Vector3(-2.337+i*4.674,.371,-1.453)
		var node:Node3D=_pieces[REELS[i]]
		g.box(node,pivot+Vector3(.911,0.,0.),Vector3(.332,.043,.151),"c9753e" if i else "758992",.049)
		g.disk(node,pivot,.222,.04,"bcbfb2")
		g.box(node,pivot+Vector3.UP*.023,Vector3(.292,.019,.057),"2d3534")
		g.ring(_face,Vector3(pivot.x,.245,pivot.z),1.749,"9d8066")
	for i in 5:
		var center:=Vector3(-3.811+i*1.898,.349,4.827)
		var id:String=TAPE_KEYS[i]
		var button:Node3D=_pieces[id]
		_button(id,button,center,Vector2(1.788,2.109),["Rewind","Play reference tape","Fast-forward","Stop","Pause or resume"][i])
		var fill:=Color("1c3036")
		if i<=2:
			for j in (1 if i==1 else 2):
				var dir:=-1. if i==0 else 1.
				var x:=0. if i==1 else -.276+.552*j
				var w:=.324 if i==1 else .238
				var triangle:=PackedVector2Array([Vector2(-w*dir,-.351),Vector2(w*dir,0.),Vector2(-w*dir,.351)])
				if dir<0.:triangle.reverse()
				g.show_mesh(button,center+Vector3(x,.0,0.),g.extrude(triangle,.021,.002),fill.to_html(false))
		elif i==3:g.box(button,center,Vector3(.58,.028,.58),"1c3036",.046)
		else:
			for x in [-.179,.179]:g.box(button,center+Vector3(x,0.,0.),Vector3(.177,.032,.699),"1c3036",.028)
		h.lamp(_face,id,Vector3(center.x,.151,3.277),.123)
	_motor=g.group(_face,Vector3(3.859,.257,1.752))
	g.disk(_motor,Vector3.ZERO,.627,.133,"404747")
	g.disk(_motor,Vector3.UP*.092,.502,.128,"889697")
	g.box(_motor,Vector3(.28,.172,0.),Vector3(.354,.058,.117),"212936")
	g.disk(_motor,Vector3.UP*.213,.183,.114,"d69039")
	h.legend(_face,Vector3(-3.835,.26,1.72),"A",.624,"f3aa4e")
	h.legend(_face,Vector3(-.926,.259,1.728),"L O O P   K 7",.476,"faeac7")
	h.legend(_face,Vector3(2.36,.259,1.728),"MTR",.331,"c2d0c4")
	screen.attach(d,"TapeMeter",Vector3(0.,.277,-4.753),Vector2(8.643,1.675),Vector2i(600,116),_draw_tape)

func _transport_selector(v:Vector3)->String:
	if v.z>3.725 and v.y>.117:
		return TAPE_KEYS[clampi(roundi((v.x+3.811)/1.898),0,4)]
	if v.y>.259 and absf(v.z+1.453)<1.735:
		return "supply" if v.x<0. else "takeup"
	return ""

func _transport_motion():
	for i in 2:
		var pivot:=Vector3(-2.337+4.674*i,0.,-1.453)
		_spin(_pieces[REELS[i]],pivot,m.reel_angles[i])
	_motor.rotation.y=m.motor_angle
	for id in TAPE_KEYS:h.glow(id,m.alive() and m._mode==id,"ffe9a1" if id=="pause" else "72f4c9")
	_dynamic=m._mode in ["rewind","play","forward"] and m.response_profile in [Return.BURST,Return.MODULE]

func _draw_tape(p:Pixels):
	p.text("REF 3150 Hz",14,42,34,SOFT)
	var status:="PLAY" if m._mode=="play" else "REW" if m._mode=="rewind" else "FWD" if m._mode=="forward" else "HOLD" if m._mode=="pause" else "STOP"
	p.text(status,350,43,35,GOLD,207,true,true)
	p.text("%d rpm"%m.motor_rpm,14,99,37,PALE)
	var rate:="%d Hz"%m.tape_hz if m._mode=="play" else "%.1f cm/s"%m.tape_rate
	p.text(rate,289,99,37,MINT if m.tape_hz==3150 or m._mode!="play" else RUST,299,true)

func _router():
	d.pitch=73.
	# The fixture attenuator models distance. The handheld receiver slides
	# over marked positions. No radio, Wi-Fi or gateway outside the game.
	var base:=h.body(d.root,Vector3(0.,.078,10.986),Vector2(25.08,7.152),"516165",.575)
	g.box(base,Vector3(0.,.053,-.725),Vector3(22.693,.154,1.129),"293332",.337)
	g.box(base,Vector3(0.,.124,-.725),Vector3(22.083,.101,.254),"899993",.095)
	for i in 3:
		var x:float=RAIL*(i-1)*.5
		_pieces["mark"+str(i)]=h.legend(base,Vector3(x,.079,2.603),["NEAR","MID","FAR"][i],.719,"fff3d7")
		h.lamp(base,"step"+str(i),Vector3(x-2.58,.111,2.606),.199)
		g.box(base,Vector3(x,.061,1.598),Vector3(.132,.084,.637),"ffba6a")
	_track=g.group(base,Vector3(0.,.217,-.702))
	g.box(_track,Vector3(0.,.364,0.),Vector3(9.242,.919,4.73),"272d32",.61)
	g.box(_track,Vector3(0.,.762,0.),Vector3(9.12,.44,4.61),"c4cdbd",.483)
	for j in [-1.,1.]:
		for i in 5:g.box(_track,Vector3(4.27*j,.958,-1.184+i*.576),Vector3(.279,.116,.182),"4b5859",.058)
	screen.attach(d,"Receiver",Vector3(0.,1.003,0.),Vector2(7.921,4.029),Vector2i(452,230),_draw_replies,_track)
	var width:float=RAIL*m.controls.range.size.x/293.
	d.area("range",Vector3(0.,1.225,.085),Vector2(width,7.36),0,base)
	d.tip("range","Slide or scroll to set distance")
	for i in 7:
		var x:float=-6.79+i*2.255
		_pieces["led"+str(i)]=g.box(_face,Vector3(x,.206,4.681),Vector3(.871,.052,.457),"46504e",.182)
		h.legend(_face,Vector3(x,.188,5.374),["PWR","GW","RF","1","2","3","4"][i],.404)
	for x in [-8.61,8.61]:
		var foot:=Vector3(x,-.641,-7.147)
		g.box(_face,foot,Vector3(1.281,.971,1.111),"35404a",.238)
		var end:=foot+Vector3(signf(x)*1.3,3.828,-1.732)
		g.rod(_face,foot,end,.367,"303941")
		g.rod(_face,end,end+Vector3(signf(x)*.172,.671,-.218),.291,"596357")
		d.include(end,Vector2(1.1,1.324))

func _network_motion():
	_track.position.x=(m._tuned-.5)*RAIL
	for i in 3:
		var stamp:String=["NEAR","MID","FAR"][i]
		if m.caught(i):stamp+="  %d"%m.range_replies[i]
		var marker:Label3D=_pieces["mark"+str(i)]
		if marker.text!=stamp:marker.text=stamp
		h.glow("step"+str(i),m.caught(i),h.MINT if m.range_replies[i]==m.PROBE_COUNT else h.ORANGE)
	for i in 7:
		var on:bool=m.alive() and (i==0 or i==1 and m.echoes>0 or i==2 and m._level>.08 or i>2 and m._level>(i-3)*.223+.062)
		_pieces["led"+str(i)].material_override=g.mat("72f4c9" if on else "414745")

func _draw_replies(p:Pixels):
	var col:=MINT if m.echoes==m.PROBE_COUNT else RUST
	p.text("%.1f m"%(1.+14.*m._tuned),19,51,39,PALE)
	p.text("%d dBm"%m.rssi if m.alive() else "NO RF",184,51,39,BLUE,254,true)
	p.text("GW %d/10"%m.echoes,19,111,37,col)
	p.text("%d ms"%m.gateway_ms if m.echoes else "— ms",260,111,34,PALE)
	for i in m.PROBE_COUNT:
		var x:float=17.+42.*i
		if (7*i+3)%10<m.echoes:p.stripe(Vector2(x,133.),Vector2(35.,19.),MINT)
		else:p.line(Vector2(x,144.),Vector2(x+35.,144.),RUST,5.)
	p.text("%d%% packet loss"%((10-m.echoes)*10),0,207,35,col,452,true,true)
