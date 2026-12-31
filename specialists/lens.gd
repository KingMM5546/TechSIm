extends RefCounted
## Overlays the installed card and reader hardware. Pose and radius come
## from the same optical mount the player adjusts in the 3D viewport.
const P=preload("res://specialists/platform.gd")
const K=P.Kit
const GREEN:=Color("adf7da")
const WHITE:=Color("fffbec")
const AMBER:=Color("ffbd6e")
const BLUE:=Color("83d2ff")
const FRAME:=Color("0b1b21")
const BLACK:=Color("081719")
const PINK:=Color("fba5d6")

static func _hair(canvas:Control,a:Vector2,b:Vector2,c:Color,w:float):
	canvas.draw_line(a,b,Color(FRAME,.87),w+2.,true)
	canvas.draw_line(a,b,c,w,true)

static func _bar(canvas:Control,c:Vector2,r:float,theta:float,at:float,col:Color,w:float):
	var v:=Vector2(cos(theta),sin(theta))
	var center:=c+v*at*r
	var across:=v.orthogonal()*sqrt(maxf(0.,1.-at*at))*r
	_hair(canvas,center-across,center+across,col,w)

static func _wave(c:Vector2,r:float,displacement:float)->PackedVector2Array:
	var line:=PackedVector2Array()
	for j in 97:
		var t:float=j/48.-1.
		line.append(c+Vector2(t*.877,sin(t*TAU*1.84+displacement*PI*.786)*.373)*r)
	return line

static func heat_field()->GradientTexture2D:
	var palette:=Gradient.new()
	palette.offsets=PackedFloat32Array([.0,.102,.221,.373,.494,.618,.789,1.])
	palette.colors=PackedColorArray([Color("fffbd2"),Color("fff065"),Color("ffb047"),Color("fe572e"),
		Color("c32875d8"),Color("762dc2c4"),Color("3361c87a"),Color("13508400")])
	var t:=GradientTexture2D.new()
	t.width=224
	t.height=224
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(1.,.5)
	t.fill=GradientTexture2D.FILL_RADIAL
	t.gradient=palette
	return t

static func _heat(canvas:Control,tex:Texture2D,c:Vector2,r:Vector2,strength:float):
	canvas.draw_texture_rect(tex,Rect2(c-r,r*2.),false,Color(1.,1.,1.,strength))

static func plate(canvas:Control,p:P,thermal:GradientTexture2D):
	if p.pane==-1 or p.busy():return
	var optic:=p.scanner
	var loc:=optic.body.to_global(P.Reader.CENTER)
	var c:=p.frame(loc)
	var r:=p.frame(loc+Vector3.RIGHT*P.Reader.RADIUS).distance_to(c)
	var scale:=r/198.
	var value:=K.pole(p.s.id,p.s.roll,p.pane)
	var delta:=clampf((p.focus-value)/7.,-1.,1.)
	var matched:=roundi(p.focus)==value
	var lock_color:=GREEN if matched else AMBER
	canvas.draw_circle(c,r,Color(BLACK,.3),true,-1,true)
	canvas.draw_arc(c,r,.0,TAU,96,Color(WHITE,.456),scale*2.,true)
	match optic.grade:
		1:
			var center:=c+Vector2(.0,r*.12)
			var width:=r*.816
			var color:Color=[Color("ff805f"),Color("86f39c"),Color("78bdff")][p.pane]
			canvas.draw_rect(Rect2(center-Vector2(r*.923,r*.186),Vector2(r*1.846,r*.372)),Color(BLACK,.824))
			for i in 48:
				var from:=float(i)/48.
				var t:=.697*(1.-from)
				var x:=center.x+(from*2.-1.)*width
				var a:=Color.from_hsv(t,.84,.93,.54)
				canvas.draw_rect(Rect2(x,center.y-r*.119,width*.042,r*.238),a)
			var offset:=Vector2(delta*width,0.)
			var line:=PackedVector2Array()
			for n in 85:
				var pos:=n/42.-1.
				var t:=pos-delta
				var power:=.034*pow(cos(pos*15.2),2.)+.5*exp(-.59*t*t/.0043)+.047*exp(-t*t/.026)
				line.append(center+Vector2(pos*width,(.276-power)*r))
			canvas.draw_polyline(line,Color(FRAME,.642),4.2*scale,true)
			canvas.draw_polyline(line,Color(WHITE,.891),1.7*scale,true)
			var w:=Vector2.ONE*scale
			canvas.draw_line(center+offset-Vector2(0.,r*.379),center+offset+Vector2(0.,r*.379),Color(color,.314),14.*w.x,true)
			_hair(canvas,center+offset-Vector2(0.,r*.384),center+offset+Vector2(0.,r*.384),color,3.*scale)
			for side:int in [-1,1]:
				var at:=c+Vector2(side*7.*scale,0.)
				_hair(canvas,at-Vector2(0,r*.381),at+Vector2(0.,r*.622),lock_color,1.61*scale)
		2:
			var hot:=c+Vector2(.121,.146*(value-4))*r
			canvas.draw_circle(c,r,Color("1327667a"))
			var spread:float=[1.11,.97,1.044][p.pane]
			for j in 4:
				var shift:=Vector2(-.282+j*.137,.118*sin(j*2.415+p.pane))
				_heat(canvas,thermal,hot+shift*r,Vector2(.143,.327)*r,.296)
			_heat(canvas,thermal,hot+Vector2(.054,.014)*r,Vector2(.58,.322)*r,.528)
			_heat(canvas,thermal,hot,Vector2(.404,.358)*r*spread,.922)
			var target:=c+Vector2(.121,.146*(p.focus-4))*r
			_bar(canvas,c,r,PI*.5,(target.y-c.y)/r,lock_color,2.*scale)
			_hair(canvas,target-Vector2(0,r*.112),target+Vector2(0,r*.112),WHITE,2.*scale)
			canvas.draw_arc(target,r*.088,0.,TAU,32,WHITE,2.*scale,true)
		3:
			var defects:=K.faults(p.s.id,p.s.roll)&~int(p.s.fixed)
			var stray:=K.reading(p.s.id,p.s.roll,p.pane,defects)
			var sharp:=clampf(1.-absf(delta)*2.,.0,1.)
			for k in stray:
				var phi:=float(k)*2.417+p.pane*.912
				var distance:=r*(.158+.616*sqrt(float(k+.5)/stray))
				var at:=c+Vector2.from_angle(phi)*distance
				canvas.draw_circle(at,scale*(8.336-5.827*sharp),Color(BLUE,.183+.178*sharp),true,-1,true)
				canvas.draw_circle(at,scale*(4.893-3.371*sharp),Color(WHITE,.216+.742*sharp),true,-1,true)
			var radii:=[.54,.54+delta*.373]
			for j in 2:
				var rr:float=radii[j]*r
				canvas.draw_arc(c,rr,0.,TAU,72,Color(FRAME,.69),7.*scale,true)
				canvas.draw_arc(c,rr,0.,TAU,72,lock_color if j else BLUE,2.5*scale,true)
				for k in 12:
					var point:=c+Vector2.from_angle(k*TAU/12.)*rr
					canvas.draw_circle(point,4.2*scale,lock_color if j else BLUE,true,-1,true)
			canvas.draw_arc(c,r*.096,.0,TAU,36,WHITE,1.619*scale,true)
		4:
			canvas.draw_circle(c,r,Color("191d3850"))
			for k in range(-2,3):
				_bar(canvas,c,r,PI*.5,.207*k,Color(WHITE,.19),1.*scale)
			for j in 2:
				var wave:=_wave(c,r,.0 if j==0 else delta*2.)
				canvas.draw_polyline(wave,Color(FRAME,.846),6.*scale,true)
				canvas.draw_polyline(wave,PINK if j==0 else (GREEN if matched else BLUE),2.5*scale,true)
	if matched:
		canvas.draw_arc(c,r*.975,.0,TAU,72,Color(GREEN,.874),3.25*scale,true)

