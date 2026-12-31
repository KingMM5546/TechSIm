extends Control
## 4K title plate and ambient air. The background is a still. Particles, the
## playhead, highlights, and all lettering are drawn at native viewport size.
const ROOT="res://assets/plates/"
var ui
var picture:Texture2D
var seconds:=0.
var dust:=false
var position_mode:=0
var cast:=Color("ffd797")

static func artwork(id:String)->Texture2D:
	var path:=ROOT+id+".png"
	if ResourceLoader.exists(path): return load(path)
	var web:=ROOT+id+".webp"
	if ResourceLoader.exists(web): return load(web)
	return null

func attach(host,kind:String,mode:=0):
	ui=host
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.add_child(self)
	ui.modal.move_child(self,0)
	ui.rect(self,0,0,1280,720)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture=artwork(kind)
	dust=kind=="key" or kind=="dusk"
	position_mode=mode
	if kind=="dusk": cast=Color("ffed89")
	set_process(dust)
	queue_redraw()

func _process(delta):
	if not is_instance_valid(ui) or ui.reduced: return
	seconds+=minf(.1,delta)
	queue_redraw()

func _draw():
	if not picture: return
	draw_texture_rect(picture,Rect2(Vector2.ZERO,size),false)
	if position_mode!=0:
		for x in 80:
			var t:=float(x)/79.
			if position_mode<0:t=1.-t
			var s:=Color("0e211e")
			s.a=.48*smoothstep(.32,1.,t)
			draw_rect(Rect2(x*16.,0,16,720),s)
	if dust and not ui.reduced and is_processing():
		var night:bool=position_mode==1
		for i in 34:
			var ox:=sin(2.7*i)*9.+17.*sin(seconds*.15+i*.571)
			var y:=fposmod(i*169.36-seconds*(4.+posmod(i,6)),680.)+20.
			var p:=Vector2((35. if night else 389.)+fmod(i*95.7,737.)+ox,y)
			var a:float=sin(i*.73+seconds*(.32+.11*(i%4)))*.5+.5
			var r:float=.57+.36*(i%3)
			a*=smoothstep(0.,90.,y)*(1.-smoothstep(550.,720.,y))
			if night: a*=smoothstep(240.,430.,y)
			draw_circle(p,r*3.,Color(cast,.09*a),true,-1,true)
			draw_circle(p,r,Color(cast,.68*a),true,-1,true)

