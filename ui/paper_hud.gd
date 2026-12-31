extends Control
## After Hours. The model and camera own every point except the three
## illustrated shortcuts. During a live test the entire bench HUD withdraws.
const INK:=Color("fff9eb")
const NIGHT:=Color("0d2827e8")
const MINT:=Color("b9edce")
const SOFT:=Color("d0e1d9")
const DEEP:=Color("061a1bf5")
const ACTIVE:=Color("245347f7")
const HOT:={"order":Rect2(40,30,309,72),"rack":Rect2(41,628,236,51),"guide":Rect2(1091,634,151,64)}
var captioning:=false
var pointer:=Vector2.INF
var idle:=0.
var last_action:=""
var info:Dictionary={}
var work:=false
var ui
var hover:=""
var talk_time:=0.
var talk_name:=""
var talk_copy:=""
var talk_point:=Vector2(-1,-1)
var _styles:Dictionary={}
var _cache:Dictionary={}

func setup(source):
	ui=source
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func state(workbench:bool,details:Dictionary):
	if workbench==work and details==info: return
	work=workbench
	info=details
	queue_redraw()

func _show(zone:String)->bool:
	if not work or info.get("tester",false):return false
	if zone in info.get("clear_zones",[]):return false
	return true

func over(p:Vector2)->String:
	if not work or not visible or not is_visible_in_tree():return ""
	for zone in HOT:
		if _show(zone) and HOT[zone].has_point(p):
			if zone=="order" and p.x>40+_order_width():continue
			if zone=="rack" and p.x>41+_tool_width():continue
			return zone
	return ""

func point(p:Vector2):
	pointer=p
	var next:=over(p)
	if hover!=next:
		hover=next
		queue_redraw()

func captions(active:bool):
	if active==captioning:return
	captioning=active
	queue_redraw()

func speak(who:String,copy:String,duration:=6.8):
	talk_name=who
	talk_copy=copy
	talk_time=duration
	queue_redraw()

func pin_talk(screen:Vector2,dt:float):
	if talk_time<=0: return
	talk_time=maxf(0.,talk_time-dt)
	if talk_time==0. or screen.distance_to(talk_point)>.5:
		talk_point=screen
		queue_redraw()

func _style(col:Color,r:int,s:int) -> StyleBoxFlat:
	var tag:=col.to_html()+"-"+str(r)+"-"+str(s)
	if _styles.has(tag): return _styles[tag]
	var design:=StyleBoxFlat.new()
	design.bg_color=col
	if (col==NIGHT or col==ACTIVE) and s>0:
		design.set_border_width_all(1)
		design.border_color=Color("6794868a" if col==ACTIVE else "56786e80")
	design.set_corner_radius_all(r)
	design.shadow_size=s
	design.shadow_offset=Vector2(0,s*.5)
	design.shadow_color=Color("06141242")
	_styles[tag]=design
	return design

func box(x,y,w,h,color,r=12,s=6):
	draw_style_box(_style(color,r,s),Rect2(x,y,w,h))

func label(t:String,x:float,y:float,px:int=16,font:Font=null,col:=INK,limit:=0):
	if not font: font=ui.heavy
	if limit>0:
		var key:=t+"~"+str(px)+"~"+str(limit)+"~"+str(font.get_instance_id())
		if _cache.has(key): px=_cache[key]
		else:
			while px>12 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit-2.:
				px-=1
			if _cache.size()>160: _cache.clear()
			_cache[key]=px
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,limit if limit else -1,px,col)

func rule(x1,y1,x2,y2,col,w=1):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),col,w,true)

func _cap(k:String)->String:
	return preload("res://ui/bindings.gd").cap(k)

func _cap_width(k:String)->float:
	return maxf(31.,ceilf(ui.medium.get_string_size(_cap(k),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+14.)

func key(x,y,k,w=30.):
	k=_cap(k)
	var bg:=_style(DEEP,6,0)
	bg.set_border_width_all(1)
	bg.border_color=Color("87aea494")
	draw_style_box(bg,Rect2(x,y,w,28.))
	draw_string(ui.medium,Vector2(x,y+20),k,HORIZONTAL_ALIGNMENT_CENTER,w,16 if k.length()<4 else 14,INK)

func _order_width()->float:
	var a:float=ui.display_font.get_string_size(str(info.get("name","")),HORIZONTAL_ALIGNMENT_LEFT,-1.,18).x
	var b:float=ui.normal.get_string_size(str(info.get("device","")),HORIZONTAL_ALIGNMENT_LEFT,-1.,16).x
	return clampf(maxf(a,b)+36.,180.,309.)

func _tool_width()->float:
	var w:float=ui.medium.get_string_size(str(info.get("tool","")),HORIZONTAL_ALIGNMENT_LEFT,-1.,16).x
	return clampf(w+86.+(28. if str(info.get("tool_key","")).length()>3 else 0.),138.,236.)

# The selected fastener is physical inventory, not another shortcut.
# Its silhouette mirrors the shank and pitch codes on the tray.
func _fastener(code:String):
	var pitch:=3.05 if code.ends_with("F") else 4.74
	var span:=13. if code.begins_with("S") else (17. if code.begins_with("M") else 21.)
	var y:=656.-span*.5
	var metal:=Color("f4cd88")
	box(58.,y-6.,15.,6.,metal,2,0)
	rule(63.,y-6.,68.,y-6.,NIGHT,2.)
	rule(65.5,y-.5,65.5,y+span,MINT,4.5)
	var k:=1.7
	while k<span-.7:
		rule(60.5,y+k+1.3,70.5,y+k-1.3,metal,1.58)
		k+=pitch

func _bench():
	if info.get("tester",false):return
	if _show("order"):
		var w:=_order_width()
		box(40,30,w,72,ACTIVE if hover=="order" else NIGHT,10,3)
		label(info.name,57,59,18,ui.display_font,INK,int(w-30))
		var txt:String=info.device if hover!="order" else info.get("order_hint","J   Open work order")
		label(txt,57,84,16,ui.normal,SOFT if hover!="order" else MINT,int(w-32))
	if _show("rack"):
		var span:=_tool_width()
		var k:String=info.tool_key if hover!="rack" else info.get("rack_key","B")
		var cap:=_cap_width(k)
		box(41,634,span,44,ACTIVE if hover=="rack" else NIGHT,9,3)
		if hover!="rack" and info.get("thread",""):
			_fastener(info.thread)
			label(info.tool,83.,662,17,ui.medium,MINT,int(span-52.))
		else:
			key(52,642,k,cap)
			label(info.tool if hover!="rack" else "Tools",63+cap,662,17,ui.medium,MINT,int(span-cap-31))
	if _show("guide"):
		var on:bool=info.get("guided",false)
		var which:String=info.get("guide_key","H")
		var cap:=_cap_width(which)
		var left:=minf(1103.,maxf(1092.,1142.-cap))
		box(left,634,1242.-left,44,ACTIVE if hover=="guide" else NIGHT,9,3)
		key(left+8.,642,which,cap)
		label("Hide guide" if on else "Guide",left+15.+cap,662,16,ui.medium,MINT if on else INK,int(1221.-left-cap))
	if captioning or "caption" in info.get("clear_zones",[]):return
	var words:=""
	var accent:=false
	if info.done:
		words=info.get("done_text","Verified   ·   Return to the shelf")
		accent=true
	elif info.get("guided",false):
		var action:=str(info.action)
		words=info.task
		if action and action.length()<=5 and not words.begins_with(action+" "):words=action+"   ·   "+words
	elif info.get("needs_gear",false):
		words="Kit is delivering the tester to drop-off." if info.get("tester_ordered",false) else "This job needs a tester. Borrow one at the phone."
	elif info.get("parts_tip",false):words=info.task
	elif info.hover:words=info.hover
	elif info.get("seam_active",false):
		words="Clips released   ·   %d%%"%info.get("seam_pct",0)
	if words:
		var w:=clampf(ui.medium.get_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,-1.,17).x+40.,106.,691.)
		var multi:bool=ui.medium.get_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,-1.,17).x>w-35.
		var y:=611. if multi else 622.
		var tx:=(1280.-w)*.5
		box(tx,y,w,68 if multi else 45,DEEP,8,4)
		draw_multiline_string(ui.medium,Vector2(tx+15.,y+28.),words,HORIZONTAL_ALIGNMENT_CENTER,w-30.,17,2,MINT if accent else INK)

func _walk():
	# One calendar and balance. A line appears only while carrying work
	# or while neighbors are waiting. The complete ledger lives in Tab.
	var clock:String=info.weekday+"   ·   "+info.when
	var cw:=clampf(ui.medium.get_string_size(clock,HORIZONTAL_ALIGNMENT_LEFT,-1.,17).x+30.,145.,242.)
	var money:=clampf(ui.medium.get_string_size(info.cash,HORIZONTAL_ALIGNMENT_LEFT,-1.,17).x+35.,79.,178.)
	box(36.,28.,cw+money,45.,NIGHT,10,4)
	label(clock,51.,57.,17,ui.medium,INK,int(cw-21))
	rule(36.+cw,39.,36.+cw,62.,Color("88aea164"))
	label(info.cash,51.+cw,57.,17,ui.medium,MINT,int(money-24))
	if info.get("due",false):
		var text0:String="Rent today    ·    "+info.balance
		var w:=clampf(ui.medium.get_string_size(text0,HORIZONTAL_ALIGNMENT_LEFT,-1.,16).x+32.,157.,361.)
		box(36.,80.,w,39.,NIGHT,9,4)
		label(text0,52.,105.,16,ui.medium,MINT,int(w-29))
	var status_left:=1244.
	if info.line:
		var span:=clampf(ui.medium.get_string_size(info.line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38.,106.,548.)
		status_left-=span
		box(status_left,28.,span,45.,NIGHT,10,4)
		label(info.line,status_left+18.,57.,16,ui.medium,INK,int(span-30))
	# At the counter the speech bubble can reach y=89. Fit a short
	# arrival notice between the clock and queue, clear of the quote.
	if talk_time>0. and ui.note.visible and ui.note.size.y<=53.:
		var lo:=48.+cw+money
		var hi:float=status_left-12.-ui.note.size.x
		if lo<=hi:
			ui.note.position=Vector2(clampf((1280.-ui.note.size.x)*.5,lo,hi),28.)
	if info.here:
		var how:String=info.here
		var extra:String=info.get("home_hint","")
		var cap:=_cap_width(info.key)
		var w:=clampf(maxf(ui.heavy.get_string_size(how,HORIZONTAL_ALIGNMENT_LEFT,-1.,18).x+53.+cap,ui.normal.get_string_size(extra,HORIZONTAL_ALIGNMENT_LEFT,-1.,15).x+35.),150.,433.)
		var left:=(1280.-w)*.5
		var top:=611. if extra else 633.
		box(left,top,w,75 if extra else 50,NIGHT,11,3)
		var text_width:=minf(w-51.-cap,ui.medium.get_string_size(how,HORIZONTAL_ALIGNMENT_LEFT,-1.,18).x)
		var center:=640.-(text_width+cap+15.)*.5
		key(center,top+11.,info.key,cap)
		label(how,center+14.+cap,top+32.,18,ui.medium,INK,int(w-44.-cap))
		if extra:draw_string(ui.normal,Vector2(left+12,top+61.),extra,HORIZONTAL_ALIGNMENT_CENTER,w-24.,15,MINT)
	elif info.get("navigate",true) and not captioning:
		var words:String=info.task
		if words:
			var w:=clampf(ui.medium.get_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,-1.,17).x+40.,224.,682.)
			box(640.-w*.5,634.,w,47.,NIGHT,10,4)
			label(words,660.-w*.5,664.,17,ui.medium,INK,int(w-34))
	if info.get("planner",false) and not captioning:
		box(1094.,642.,149.,42.,NIGHT,9,3)
		key(1104.,649.,"Tab",46.)
		label("Planner",1160.,669.,16,ui.medium,SOFT,76)
	if talk_time>0 and talk_point.x>0 and talk_point.y>122 and talk_point.x<1280:
		bubble(talk_point,talk_copy)

func bubble(p:Vector2,content:String):
	var span:=clampf(ui.medium.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1.,16).x+44.,174.,410.)
	var line_h:float=ui.medium.get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,span-36.,16).y
	var height:=clampf(line_h+30.,52.,134.)
	var tx:=clampf(p.x-span/2.,18.,1260.-span)
	var ty:=clampf(p.y-height-29.,89.,563.-height)
	box(tx,ty,span,height,NIGHT,12,5)
	var tip:=clampf(p.x,tx+25.,tx+span-25.)
	draw_colored_polygon(PackedVector2Array([Vector2(tip-7.,ty+height-1.),Vector2(tip+7.,ty+height-1.),Vector2(tip,ty+height+9.)]),NIGHT)
	draw_multiline_string(ui.medium,Vector2(tx+18.,ty+30.),content,HORIZONTAL_ALIGNMENT_LEFT,span-36.,16,4,INK)

func _draw():
	if info.is_empty(): return
	if work: _bench()
	else: _walk()
