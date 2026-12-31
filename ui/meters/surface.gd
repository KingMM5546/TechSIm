extends RefCounted
## Small reusable finishes shared by the printed case sheet and the dock.
## Tiles are built lazily, once per game, to avoid new resources per frame.
static var _fiber:Texture2D
static var _grain:Texture2D

static func _tile(brushed:bool)->Texture2D:
	var cached:=_grain if brushed else _fiber
	if cached:return cached
	var img:=Image.create(96,96,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=96447 if brushed else 75941
	for y in 96:
		var row:=rng.randf_range(-.009,.009) if brushed else 0.
		for x in 96:
			var noise:=rng.randf_range(-.021,.021)+row if brushed else rng.randf_range(-.015,.018)
			var tint:=Color(1.,.99,.93,absf(noise)) if noise>=0. else Color(.11,.09,.05,absf(noise))
			img.set_pixel(x,y,tint)
	cached=ImageTexture.create_from_image(img)
	if brushed:_grain=cached
	else:_fiber=cached
	return cached

static func paper(h,size:Vector2,paper_color:Color):
	var sheet:=Rect2(Vector2.ZERO,size)
	var back:=sheet.grow(-2.)
	back.position.y+=5.
	h.box(back,Color("d0b28a"),14,5)
	h.box(sheet,paper_color,13,5)
	h.outline(sheet,Color("f0e0c8"),13,1)
	h.outline(sheet.grow(-2.),Color("fffef5"),12,1)
	h.draw_texture_rect(_tile(false),sheet.grow(-5.),true)

static func plate(h,rect:Rect2,base:Color):
	h.box(rect,Color("759187"),11,2)
	var top:=rect
	top.size.y-=3.
	h.box(top,base,10)
	h.outline(top,Color("b7c9bd"),10,1)
	h.outline(top.grow(-1.),Color("ffffff99"),9,1)
	h.draw_texture_rect(_tile(true),top.grow(-4.),true)
	for i in 4:
		var at:=Vector2(rect.position.x+12. if i%2==0 else rect.end.x-12.,rect.position.y+11. if i<2 else rect.end.y-13.)
		screw(h,at,[.7,-.21,1.8,1.1][i])

static func screw(h,p:Vector2,turn:float):
	h.draw_circle(p+Vector2(0.,1.),4.8,Color("ffffffbb"),true,-1.,true)
	h.draw_circle(p,4.7,Color("738883"),true,-1.,true)
	h.draw_circle(p,3.9,Color("abbdb6"),true,-1.,true)
	h.draw_arc(p,3.4,.72*PI,1.75*PI,12,Color("eaf5ee"),1.2,true)
	var v:=Vector2.from_angle(turn)*2.6
	h.draw_line(p-v+Vector2(0,1.),p+v+Vector2(0,1.),Color("dbe6dd"),1.4,true)
	h.draw_line(p-v,p+v,Color("34514c"),1.6,true)

static func glass(h,rect:Rect2):
	h.box(rect,Color("546866"),10)
	var glass_area:=rect.grow(-1.)
	glass_area.size.y-=1.
	h.box(glass_area,Color("102627"),9)
	h.outline(glass_area,Color("081d20"),9,2)
	var interior:=glass_area.grow(-4.)
	h.box(interior,Color("132d2c"),6)
	h.draw_texture_rect(_tile(true),interior.grow(-2.),true)
	var edge:=interior.position+Vector2(3.,0.)
	h.draw_line(edge,edge+Vector2(interior.size.x-6.,0.),Color("e6fff229"),1.1,true)
	for i in range(3,int(interior.size.y)-2,4):
		var p:=interior.position+Vector2(2.,float(i))
		h.draw_line(p,p+Vector2(interior.size.x-4.,0.),Color("030f1414"),1.,false)
	var r:=interior.end
	for i in 2:
		var x:=r.x-(62. if not i else 52.)
		h.draw_line(Vector2(x,interior.position.y+2.),Vector2(x-25.,r.y-2.),Color("f4fffd07"),9. if not i else 2.,true)

static func led(h,p:Vector2,tint:Color,on:bool):
	h.draw_circle(p,5.8,Color("071c1e"),true,-1.,true)
	h.draw_circle(p,4.3,tint,true,-1.,true)
	if on:h.draw_circle(p,8.,Color(tint,.1),true,-1.,true)
	h.draw_circle(p-Vector2(1.1,1.1),1.5,Color("ffffffb4" if on else "ffffff50"),true,-1.,true)

static func edge(h,r:Rect2,light:bool):
	# A crisp upper bevel and stamped bottom edge. Text stays on the flat face.
	var a:=r.position+Vector2(7.,1.5)
	var end:=Vector2(r.size.x-14.,0.)
	var b:=a+Vector2(0.,r.size.y-3.)
	h.draw_line(a,a+end,Color("ffffffaa" if light else "ffffff32"),1.,true)
	h.draw_line(b,b+end,Color("1025262b" if light else "0920205e"),1.,true)


static var _pad_outline:=PackedVector2Array()

static func pad_shell(h):
	if _pad_outline.is_empty():
		# A single continuous shell keeps the grips connected to the bridge.
		var half:=PackedVector2Array([Vector2(250,155)])
		for curve in [
			[Vector2(203,154),Vector2(138,151),Vector2(98,152)],
			[Vector2(64,152),Vector2(46,171),Vector2(39,196)],
			[Vector2(29,226),Vector2(21,295),Vector2(43,316)],
			[Vector2(60,335),Vector2(88,334),Vector2(108,319)],
			[Vector2(125,306),Vector2(139,305),Vector2(166,301)],
			[Vector2(202,296),Vector2(207,282),Vector2(250,282)]]:
			var p:=half[half.size()-1]
			for j in range(1,10):half.append(p.bezier_interpolate(curve[0],curve[1],curve[2],j/9.))
		_pad_outline=half
		for i in range(half.size()-2,0,-1):
			_pad_outline.append(Vector2(500.-half[i].x,half[i].y))
	for i in 2:
		var shoulder:=Rect2(84.+i*241.,146.,91.,32.)
		h.box(shoulder,Color("132d2c"),10,2)
		h.outline(shoulder.grow(-2.),Color("476360"),8)
	for offset in [7.,5.,2.,0.]:
		var c:=Color("1534334c") if offset>5. else Color("7d745e") if offset>2. else Color("d9c4a2") if offset>0. else Color("fff8e5")
		h.draw_set_transform(Vector2(0,offset))
		h.draw_colored_polygon(_pad_outline,c)
		if offset==0.:
			h.draw_polyline(_pad_outline,Color("ecd5b6"),2.4,true)
			h.draw_polyline(_pad_outline,Color("ffffff93"),1.,true)
			h.draw_line(_pad_outline[_pad_outline.size()-1],_pad_outline[0],Color("f2dfbf"),2.,true)
	h.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var c:=Vector2(76.+i*348.,287.)
		for s in 4:
			var a:=c+Vector2(-26.+s*2.,s*6.-7.)
			h.draw_line(a,a+Vector2(44.,0.),Color("e7d9bc"),2.,true)
			h.draw_line(a+Vector2(0.,1.4),a+Vector2(44.,1.4),Color("fffefa"),1.,true)
		var pivot:=Vector2(79.+i*342.,214.)
		h.draw_circle(pivot,46.,Color("ddcfb2"),true,-1.,true)
		h.draw_circle(pivot,44.,Color("eadfc5"),true,-1.,true)
		h.draw_arc(pivot,44.,PI*.08,PI*.81,22,Color("fffef6"),2.,true)

static func control_stick(h,c:Vector2,r:float):
	h.draw_arc(c,r-2.,PI*.92,PI*1.76,38,Color("678483"),2.1,true)
	h.draw_arc(c,r-2.,PI*.02,PI*.75,38,Color("071b1d"),2.1,true)
	h.draw_circle(c,r*.62,Color("0b2021"),true,-1.,true)
	for i in 3:
		h.draw_circle(c,r*(.47+.066*i),Color("2b4847"),false,1.4,true)

