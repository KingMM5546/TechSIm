extends Control
## The same full-bleed plate and wordmark carry the loader into the menu.
## The house is an original still. Ambient motes are separate geometry.
const PLATE:Texture2D=preload("res://assets/plates/dusk.png")
const IVORY:=Color("fff9eb")
const MINT:=Color("b9edce")
const AIR:=Color("dcecdc")
var brand:=FontVariation.new()
var tracking:=FontVariation.new()
var family:=SystemFont.new()
var face:=SystemFont.new()
var wash:=GradientTexture2D.new()
var time:=0.
var still:=false
var logo:=true
var subdued:=false

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	family.font_names=["Rockwell Extra Bold","Rockwell","Georgia","Cambria"]
	family.font_weight=900
	brand.base_font=family
	brand.spacing_glyph=-3
	face.font_names=["Segoe UI","Arial"]
	face.font_weight=650
	tracking.base_font=face
	tracking.spacing_glyph=4
	wash.gradient=Gradient.new()
	wash.gradient.offsets=PackedFloat32Array([0.,.22,.43,.59,.78,.95,1.])
	wash.gradient.colors=PackedColorArray([Color("0b201efc"),Color("0b201e99"),Color("0b201e00"),Color("06141400"),Color("061414bc"),Color("061414fa"),Color("061414ff")])
	wash.width=1
	wash.height=720
	wash.fill_from=Vector2.ZERO
	wash.fill_to=Vector2.DOWN
	set_process(not still and not subdued)

func _process(delta):
	time+=minf(.065,delta)
	queue_redraw()

func _draw():
	var full:=Rect2(0.,0.,1280.,720.)
	draw_texture_rect(PLATE,full,false)
	draw_texture_rect(wash,full,false)
	if subdued:
		draw_rect(full,Color("061817c8"))
		return
	if not still:
		for i in 22:
			var y:=fposmod(153.4*i-time*(3.7+float(i%4)),278.)
			var w:=smoothstep(0.,60.,y)*(1.-smoothstep(197.,278.,y))
			var p:=Vector2(110.+fmod(614.73*i,1080.)+sin(i+time*.21)*21.,y+238.)
			var r:=.68+.25*(i%4)
			var a:=w*(.47+.44*sin(time*(.55+.041*i)+1.52*i))
			draw_circle(p,r*4.9,Color("fff7a10d")*Color(1,1,1,a),true,-1,true)
			draw_circle(p,r*2.,Color(1.,.92,.51,.12*a),true,-1,true)
			draw_circle(p,r,Color(1.,.89,.56,.8*a),true,-1,true)
	if not logo:return
	draw_string(brand,Vector2(0.,119.),"TechSim",HORIZONTAL_ALIGNMENT_CENTER,1280.,83,Color("011310bd"))
	draw_string(brand,Vector2(0.,115.),"TechSim",HORIZONTAL_ALIGNMENT_CENTER,1280.,83,IVORY)
	var tag:="NEIGHBORHOOD REPAIRS"
	var extent:=tracking.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1.,15).x*.5+14.
	draw_string(tracking,Vector2(0,157),tag,HORIZONTAL_ALIGNMENT_CENTER,1280.,15,AIR)
	for side in [-1.,1.]:
		draw_line(Vector2(640.+extent*side,151.),Vector2(640.+(extent+32.)*side,151.),AIR,1.5,true)
