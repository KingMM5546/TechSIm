extends RefCounted
## Pine FM runs on the same dual deck as the room stereo. The playlist stays
## mounted while the music advances so browsing and volume edits keep focus.
const Interface=preload("res://ui/interface.gd")
const PER_PAGE:=5
var g
var ui:Interface
var mix
var page:=0
var sleeve:Texture2D
var deck_sleeve:Control
var display:Control
var queued:=-1
var percent:Label
var vumeter:=Vector2.ZERO
var _title:Label
var _station:Label
var _transport:Button
var _repeat:Button
var _sound:Button
var _count:Label
var _previous:Button
var _more:Button
var _volume:HSlider
var _filters:Array[Button]=[]
var _rows:Array[Button]=[]
var _genre:Array[Label]=[]
var _ids:Array[int]=[]
var _last_state:=""

func attach(game):
	g=game
	ui=g.ui
	mix=g.cues

func _text(text:String,x:float,y:float,w:float,h:float,px:int,col:Color,font:Font,align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var l:=ui.label(ui.modal,text,px,col,font,align)
	ui.rect(l,x,y,w,h)
	return l

func _button(text:String,area:Rect2,call_action:Callable,primary:=false)->Button:
	var b:=Button.new()
	b.text=text
	b.pressed.connect(call_action)
	ui.modal.add_child(b)
	ui.rect(b,area.position.x,area.position.y,area.size.x,area.size.y)
	ui.decorate(b,primary)
	return b

func _line(x:float,y:float,w:float):
	ui.plate(ui.modal,x,y,w,1,Color("adcdb944"),0)

# Balance short genre pages so the last Country track isn't stranded
# on a page by itself. All keeps the familiar five-by-five index.
func _capacity(total:int)->int:
	return ceili(float(total)/ceili(float(total)/PER_PAGE))

func _track_page()->int:
	var library:Array=mix.playlist(mix.channel)
	return floori(float(library.find(mix.track))/_capacity(library.size()))

func open():
	page=_track_page()
	g.cues.play("wall_click")
	g.press=""
	g.garage.set_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.mode="radio"
	g.back=g.walk
	ui.fullscreen()
	# Let the workshop show through behind the record. The opposite side is
	# quieter so all five rows remain legible even in direct afternoon light.
	var shade:=GradientTexture2D.new()
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.,.33,.56,1.])
	shade.gradient.colors=PackedColorArray([Color("071e1ce9"),Color("071916de"),Color("071c1cf9"),Color("091e1efc")])
	shade.width=512
	shade.height=1
	shade.fill_to=Vector2.RIGHT
	var backing:=TextureRect.new()
	backing.texture=shade
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.add_child(backing)
	ui.rect(backing,0,0,1280,720)
	_text("GARAGE STEREO   ·   %d RECORDINGS"%mix.TRACKS.size(),75,36,430,24,14,ui.GREEN,ui.tracked)
	_text("Pine FM",72,58,450,63,42,ui.INK,ui.display_font)
	_button(g.back_label(),Rect2(1010,56,195,44),g.navigate(g.walk))
	_line(75,132,1130)
	deck_sleeve=Control.new()
	ui.modal.add_child(deck_sleeve)
	ui.rect(deck_sleeve,75,158,504,304)
	deck_sleeve.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	deck_sleeve.mouse_filter=Control.MOUSE_FILTER_IGNORE
	deck_sleeve.draw.connect(album)
	_station=_text("",75,481,403,24,14,ui.GREEN,ui.tracked)
	_title=_text("",74,509,514,43,29,ui.INK,ui.display_font)
	display=Control.new()
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.add_child(display)
	ui.rect(display,75,481,506,118)
	display.draw.connect(dial)
	_button("Previous",Rect2(75,616,113,48),step.bind(-1))
	_transport=_button("Pause",Rect2(198,616,117,48),pause,true)
	_button("Next track",Rect2(325,616,122,48),step.bind(1))
	_repeat=_button("Repeat off",Rect2(457,616,124,48),repeat)
	_library()
	_levels()
	_refresh()
	ui.first=_transport
	ui.first.grab_focus()

func _library():
	_filters.clear()
	_rows.clear()
	_genre.clear()
	_ids.clear()
	for i in mix.CHANNELS.size():
		var b:=_button(mix.CHANNELS[i],Rect2(655+i*138,153,136,51),select.bind(i))
		b.add_theme_font_size_override("font_size",19)
		_filters.append(b)
		b.draw.connect(_underline.bind(b,i))
		for key in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(key,ui.style(Color.TRANSPARENT if key=="normal" else ui.PALE,8))
	_line(655,205,550)
	for i in PER_PAGE:
		var b:=_button("",Rect2(655,218+i*57,550,54),_select_row.bind(i))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",18)
		_rows.append(b)
		_ids.append(-1)
		var badge:=ui.label(b,"",15,ui.SUB,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)
		ui.rect(badge,420,0,109,54)
		_genre.append(badge)
	_previous=_button("Earlier",Rect2(655,526,139,44),change.bind(-1))
	_count=_text("",794,526,272,44,16,ui.SUB,ui.medium,HORIZONTAL_ALIGNMENT_CENTER)
	_more=_button("More tracks",Rect2(1066,526,139,44),change.bind(1))
	_line(655,596,550)

func _underline(b:Button,i:int):
	if mix.channel!=i:return
	var span:=ui.medium.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5
	b.draw_line(Vector2(68-span,49),Vector2(68+span,49),ui.GREEN,3.,true)

func _levels():
	_text("Music",655,616,84,48,17,ui.INK,ui.medium)
	_volume=HSlider.new()
	_volume.min_value=0
	_volume.max_value=100
	_volume.step=1
	_volume.value=mix.levels.Music
	_volume.focus_mode=Control.FOCUS_ALL
	_volume.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	ui.modal.add_child(_volume)
	ui.rect(_volume,729,620,264,40)
	for k in ["slider","grabber_area","grabber_area_highlight","focus"]:_volume.add_theme_stylebox_override(k,StyleBoxEmpty.new())
	var blank:=ImageTexture.create_from_image(Image.create_empty(18,18,false,Image.FORMAT_RGBA8))
	_volume.add_theme_icon_override("grabber",blank)
	_volume.add_theme_icon_override("grabber_highlight",blank)
	_volume.draw.connect(_bar)
	_volume.focus_entered.connect(_volume.queue_redraw)
	_volume.focus_exited.connect(_volume.queue_redraw)
	_volume.value_changed.connect(level)
	percent=_text("%d%%"%_volume.value,1004,616,55,48,17,ui.GREEN,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	_sound=_button("",Rect2(1081,618,124,44),unmute)

func _bar():
	var a:=Vector2(9.,20.)
	var b:=Vector2(_volume.size.x-9.,20.)
	var cursor:=a.lerp(b,_volume.ratio)
	_volume.draw_line(a,b,Color("486760"),4.,true)
	_volume.draw_line(a,cursor,ui.GREEN,4.,true)
	if _volume.has_focus() or _volume.get_viewport().gui_get_hovered_control()==_volume:
		_volume.draw_circle(cursor,13.,ui.GREEN,false,1.5,true)
	_volume.draw_circle(cursor,8.,ui.CREAM,true,-1.,true)

func _refresh():
	var library:Array=mix.playlist(mix.channel)
	var capacity:=_capacity(library.size())
	var last:=floori((library.size()-1.)/capacity)
	page=clampi(page,0,last)
	queued=mix.track
	sleeve=ui.Art.artwork(mix.sleeve())
	_title.text=mix.song()
	_count.text="Page %d of %d"%[page+1,last+1]
	_previous.disabled=page==0
	_more.disabled=page==last
	for b in [_previous,_more]:
		b.mouse_default_cursor_shape=Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
		if b.has_focus() and b.disabled:
			(_more if page==0 else _previous).grab_focus()
	for i in _filters.size():
		var b:=_filters[i]
		b.add_theme_color_override("font_color",ui.GREEN if mix.channel==i else ui.INK)
		b.queue_redraw()
	var shown:=mini(capacity,library.size()-page*capacity)
	var interval:=285./shown
	for i in PER_PAGE:
		var b:=_rows[i]
		var index:=page*capacity+i
		b.visible=i<shown
		if not b.visible:
			_ids[i]=-1
			continue
		b.position.y=roundf(216.+(i+.5)*interval-b.size.y*.5)
		var id:int=library[index]
		_ids[i]=id
		var current:bool=id==mix.track
		b.text="%02d     %s"%[id+1,mix.TITLES[id]]
		for key in ["normal","hover","pressed"]:
			var bg:=ui.style((ui.ACTIVE if current else Color.TRANSPARENT) if key=="normal" else (Color("336655") if current else ui.PALE),8)
			bg.content_margin_left=20.
			if current:
				bg.border_color=ui.GREEN
				bg.border_width_left=3
			b.add_theme_stylebox_override(key,bg)
		b.add_theme_color_override("font_color",ui.GREEN if current else ui.INK)
		_genre[i].text=mix.GENRES[id] if mix.channel==0 else ("Up next" if not mix.repeating and index==(library.find(queued)+1)%library.size() else "")
		_genre[i].add_theme_color_override("font_color",ui.GREEN if current else ui.SUB)
	_transport.text="Play" if mix.paused else "Pause"
	_repeat.text="Repeat one" if mix.repeating else "Repeat off"
	_repeat.add_theme_color_override("font_color",ui.GREEN if mix.repeating else ui.INK)
	_last_state=""
	deck_sleeve.queue_redraw()
	_status()
	display.queue_redraw()

func _status():
	var state:="Muted" if mix.muted else "Music off" if not mix.levels.Music else "Paused" if mix.paused else "On air"
	if _last_state==state:return
	_last_state=state
	_station.text="%s   ·   %02d   ·   %s"%[state.to_upper(),mix.track+1,mix.GENRES[mix.track].to_upper()]
	_sound.text="Unmute all" if mix.muted else "Mute all"
	var current:=_ids.find(queued)
	if current>=0:_genre[current].text="Playing" if state=="On air" else state

func _select_row(slot:int):
	if _ids[slot]>=0:play(_ids[slot])

func change(amount:int):
	page+=amount
	g.cues.play("notes")
	_refresh()

func save():
	g.settings()
	g.sync_world()
	_refresh()

func select(station:int):
	if station==mix.channel:return
	g.cues.play("skip")
	var queue:Array=mix.playlist(station)
	if not mix.track in queue:mix.tune(queue.front(),station)
	else:mix.channel=station
	page=_track_page()
	save()

func play(id:int):
	g.cues.play("skip")
	mix.tune(id,mix.channel)
	if mix.track==id:g.milestone("radio",id)
	save()

func step(dir:int):
	g.cues.play("skip")
	mix.next_song(dir)
	g.milestone("radio",mix.track)
	page=_track_page()
	save()

func pause():
	g.cues.play("toggle")
	mix.pause_song()
	save()

func repeat():
	g.cues.play("slot")
	mix.repeating=not mix.repeating
	save()

func unmute():
	g.toggle_mute()
	_status()

func level(value:float):
	percent.text="%d%%"%value
	mix.adjust("Music",roundi(value))
	g.settings()
	_status()

func update():
	if g.mode!="radio" or not is_instance_valid(display):return
	if queued!=mix.track:_refresh()
	_status()
	if not g.reduced and mix.running():
		var bus:=AudioServer.get_bus_index("Music")
		var peak:=Vector2(AudioServer.get_bus_peak_volume_left_db(bus,0),AudioServer.get_bus_peak_volume_right_db(bus,0))
		var reading:=((peak+Vector2(48.,48.))/44.).clamp(Vector2.ZERO,Vector2.ONE)
		vumeter=vumeter.lerp(reading,.23)
	else:vumeter=Vector2.ZERO
	display.queue_redraw()
	if not g.reduced and not mix.paused:deck_sleeve.queue_redraw()

func stamp(t:float)->String:
	var seconds:=floori(maxf(0,t))
	return "%d:%02d"%[floori(seconds/60.),seconds%60]

func dial():
	if g.mode!="radio" or not mix.enabled:return
	var player:AudioStreamPlayer=mix.decks[mix.deck]
	var length:=player.stream.get_length()
	var time:=clampf(player.get_playback_position(),0,length)
	var amount:=time/maxf(.01,length)
	if not g.reduced:
		for k in 2:
			for i in 13:
				var lit:=i<floori(13.*vumeter[k])
				display.draw_rect(Rect2(405+8*i,4+10*k,5.,7.),ui.GREEN if lit else ui.EDGE)
	display.draw_string(ui.mono,Vector2(0,101),stamp(time),HORIZONTAL_ALIGNMENT_LEFT,54,17,ui.SUB)
	display.draw_string(ui.mono,Vector2(451,101),stamp(length),HORIZONTAL_ALIGNMENT_RIGHT,55,17,ui.SUB)
	var a:=Vector2(62,95)
	var b:=Vector2(444,95)
	display.draw_line(a,b,Color("486760"),3.,true)
	display.draw_line(a,a.lerp(b,amount),ui.GREEN,3.,true)

func album():
	if not sleeve or g.mode!="radio" or not mix.enabled:return
	var d:=deck_sleeve
	var p:=Vector2(350,152)
	var a:float=mix.decks[mix.deck].get_playback_position()*.83 if not g.reduced else 0.
	for i in range(5,0,-1):
		d.draw_circle(p+Vector2(0,5),145.+i*2.,Color("03141229"),true,-1.,true)
	d.draw_circle(p,146.,Color("081417"),true,-1.,true)
	d.draw_arc(p,146.,0,TAU,156,Color("748480"),1.5,true)
	for i in range(55,145,3):
		d.draw_arc(p,i,0.,TAU,160,Color("253337") if i%7 else Color("344342"),1.2,true)
	for angle in [a,a+PI]:
		for n in 13:
			var v:=Vector2.from_angle(angle+n*.018)
			d.draw_line(p+v*53,p+v*141,Color(1.,1.,.94,.082-.006*n),3.,true)
	d.draw_circle(p,50.,ui.CREAM,true,-1.,true)
	d.draw_circle(p,47.,[Color("bd7149"),Color("316352"),Color("844331")][mix.track%3],true,-1.,true)
	d.draw_arc(p,35.,0.,TAU,84,Color("fff9ebba"),1.3,true)
	d.draw_circle(p+Vector2.from_angle(a)*28.,4.,ui.CREAM,true,-1.,true)
	d.draw_circle(p,7.,ui.INK,true,-1.,true)
	d.draw_circle(p,4.,ui.DEEP,true,-1.,true)
	var frame:=Rect2(2,2,300,300)
	var paper:=ui.style(Color("ddd0b9"),4)
	paper.shadow_color=Color("03141088")
	paper.shadow_size=17
	d.draw_style_box(paper,frame.grow(2.))
	d.draw_texture_rect(sleeve,frame,false)
	d.draw_line(Vector2(8,2),Vector2(8,302),Color("050b065b"),4,true)
	d.draw_line(Vector2(11,2),Vector2(11,302),Color("fdf5d952"),1,true)
