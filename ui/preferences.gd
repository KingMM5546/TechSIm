extends RefCounted
## A single options screen. All changes apply immediately, except unconfirmed
## key swaps which belong to the remapping screen.
const Interface=preload("res://ui/interface.gd")
const TABS=["Sound","Guidance","Controls","Display"]
const MIX={"Music":"Pine FM","Voices":"Customers","Guidance":"Player voice","Tools":"Tools and devices","Interface":"Menus and doorbell","Street":"Street ambience"}
var g
var ui:Interface
var tab:="Sound"
var buttons:={}
var sliders:={}
var last:=""
var now:Label
var status:Label
var dragging:HSlider

func setup(game):
	g=game
	ui=g.ui
	g.config.failure_changed.connect(_status)
	g.get_window().focus_exited.connect(_end_drag)

# Update the live mix continuously. Commit one complete snapshot on release.
# A tab change, focus loss or exit may happen before the mouse button comes up.
func _end_drag(slider:HSlider=null):
	if slider and dragging!=slider:return
	dragging=null
	if g.config.buffered:g.save_options()

func _status():
	if not is_instance_valid(status):return
	status.text="Unsaved  ·  Done retries" if g.config.failed else "Changes save automatically"
	status.add_theme_color_override("font_color",ui.RUST if g.config.failed else ui.SUB)

func _line(x:float,y:float,w:float,h:=1.):
	var bar:=ColorRect.new()
	bar.color=Color("97b8a737")
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.add_child(bar)
	ui.rect(bar,x,y,w,h)

func _text(copy:String,x:float,y:float,w:float,px:=17,dim:=false)->Label:
	var t:=ui.label(ui.modal,copy,px,ui.SUB if dim else ui.INK,ui.normal if dim else ui.medium,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(t,x,y,w,32.)
	return t

func _button(id:String,copy:String,rect:Rect2,action:Callable,primary:=false)->Button:
	var b:=Button.new()
	b.text=copy
	b.name=id
	buttons[id]=b
	ui.modal.add_child(b)
	ui.decorate(b,primary)
	ui.rect(b,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	b.pressed.connect(action)
	b.focus_entered.connect(_remember.bind(id))
	return b

func _remember(id:String):
	last=id

func choose(id:String):
	g.cues.play("toggle")
	tab=id
	last=id
	show_page()

func reset():
	last=""
	tab="Sound"
	show_page()

func done():
	g.cues.stop_narration(true)
	dragging=null
	var unsaved:bool=g.config.pending and not g.save_options(false)
	g.desk.settings_return.call()
	if unsaved:ui.toast(g.config.error,false)

func show_page():
	buttons={}
	sliders={}
	var b:Button=g.front.header("Preferences","Options",done)
	b.text="Done"
	buttons.Done=b
	g.mode="display" if tab=="Display" else "sound"
	g.back=done
	for i in TABS.size():
		var id:String=TABS[i]
		var t:=_button(id,id,Rect2(73.,193.+62.*i,236.,49.),choose.bind(id))
		t.alignment=HORIZONTAL_ALIGNMENT_LEFT
		t.add_theme_font_size_override("font_size",21)
		t.add_theme_color_override("font_color",ui.GREEN if tab==id else ui.SUB)
		for state in ["normal","hover","pressed"]:
			var bg:=ui.style((ui.PALE if tab==id else Color.TRANSPARENT) if state=="normal" else ui.ACTIVE,8)
			bg.content_margin_left=19.
			if id==tab:
				bg.border_width_left=4
				bg.border_color=ui.GREEN
			t.add_theme_stylebox_override(state,bg)
	_line(345.,190.,1.,456.)
	match tab:
		"Sound":_sound()
		"Guidance":_guidance()
		"Controls":_controls()
		"Display":_display()
	status=_text("",76.,612.,252.,15,true)
	_status()
	ui.first=buttons.get(last,buttons[tab])
	ui.first.grab_focus()

func _mixer(channel:String,caption:String,y:float):
	var speed:=channel=="speed"
	var t:=_text(caption,397.,y,224.,19)
	var h:=HSlider.new()
	h.min_value=50 if speed else 0
	h.max_value=200 if speed else 100
	h.step=5
	h.value=roundi(g.speed*100.) if speed else (g.cues.guide_level if channel=="Guidance" else g.cues.levels[channel])
	h.name=channel
	h.editable=true
	h.focus_mode=Control.FOCUS_ALL
	h.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	h.scrollable=false
	h.accessibility_name=caption
	ui.modal.add_child(h)
	ui.rect(h,662.,y-4.,438.,40.)
	for k in ["slider","grabber_area","grabber_area_highlight","focus"]:h.add_theme_stylebox_override(k,StyleBoxEmpty.new())
	var img:=Image.create_empty(18,18,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var blank:=ImageTexture.create_from_image(img)
	h.add_theme_icon_override("grabber",blank)
	h.add_theme_icon_override("grabber_highlight",blank)
	h.draw.connect(_bar.bind(h))
	h.focus_entered.connect(h.queue_redraw)
	h.focus_exited.connect(h.queue_redraw)
	h.focus_exited.connect(_end_drag.bind(h))
	h.tree_exiting.connect(_end_drag.bind(h))
	var label:=ui.label(ui.modal,"%d%%"%h.value,18,ui.GREEN,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.rect(label,1117.,y,85.,32.)
	h.value_changed.connect(_adjust.bind(channel,label,h))
	h.drag_started.connect(func():dragging=h)
	h.drag_ended.connect(func(changed:bool):
		if dragging!=h:return
		_end_drag(h)
		if changed and channel=="Guidance":_sample()
		elif changed:g.cues.play("volume"))
	sliders[channel]=h
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _bar(h:HSlider):
	var left:=Vector2(9.,20.)
	var right:=Vector2(h.size.x-9.,20.)
	var p:=left.lerp(right,h.ratio)
	h.draw_line(left,right,Color("486760"),4.,true)
	h.draw_line(left,p,ui.GREEN,4.,true)
	if h.has_focus() or h.get_viewport().gui_get_hovered_control()==h:h.draw_circle(p,13.,ui.GREEN,false,1.5,true)
	h.draw_circle(p,8.,ui.CREAM,true,-1.,true)

func _adjust(value:float,channel:String,label:Label,slider:HSlider):
	label.text="%d%%"%roundi(value)
	if channel=="speed":g.speed=value*.01
	else:g.cues.adjust(channel,roundi(value))
	g.settings(dragging==slider)
	if channel=="Music" and is_instance_valid(now):now.text=_song()

func _sound():
	var n:=0
	for k in MIX:
		_mixer(k,MIX[k],202.+53.*n)
		n+=1
	_line(397.,528.,808.)
	now=_text(_song(),398.,548.,772.,17,true)
	_button("next","Next track",Rect2(397.,599.,164.,46.),_skip)
	_button("hear","Preview voice",Rect2(573.,599.,184.,46.),_sample)
	_button("mute","Unmute" if g.cues.muted else "Mute all",Rect2(1044.,599.,161.,46.),g.toggle_mute,g.cues.muted)

func _sample():
	if g.cues.muted or g.cues.guide_level==0:
		ui.toast("Unmute the game and raise Player voice to hear a sample.")
	elif not g.cues.narrate("pick"):
		ui.toast("Voice preview is busy. Try again in a moment.")

func _song()->String:
	var state:="Paused" if g.cues.paused else ("Muted" if g.cues.muted or g.cues.levels.Music==0 else "On air")
	return state+"    ·    Pine FM    /    "+g.cues.song()

func _skip():
	g.cues.play("skip")
	g.cues.next_song()
	g.settings()
	now.text=_song()

func _toggle(id:String,caption:String,detail:String,y:float):
	_text(caption,397.,y,586.,20)
	_text(detail,398.,y+30.,660.,16,true)
	var on:bool=g.get(id)
	var bar:=_button(id,"On" if on else "Off",Rect2(1073.,y+6.,132.,44.),_change.bind(id),on)
	bar.accessibility_name=caption+(", on" if on else ", off")
	bar.tooltip_text=caption

func _change(id:String):
	g.set(id,not g.get(id))
	g.settings()
	g.cues.play("motion" if id=="reduced" else "access")
	show_page()

func _guidance():
	_toggle("coach","First-time tips","Show lessons and offer guidance the first time a task comes up.",191.)
	_toggle("read_aloud","Spoken guidance","Hear your character think through the repair.",282.)
	_toggle("subtitles","Player captions","Read the same guidance with or without sound.",373.)
	_toggle("assist","Click and keyboard assist","Use clicks or Enter for screws and work along the seam in steps.",464.)
	_line(397.,556.,808.)
	_text("F3    ·    Hear or read a hint for the current step, even with tips off.",397.,588.,807.,18)

func _controls():
	_mixer("speed","Mouse speed",207.)
	_text("Look around the garage at a comfortable pace.",398.,242.,797.,16,true)
	_toggle("reduced","Reduced motion","Limit camera motion and animated transitions.",301.)
	_line(397.,398.,808.)
	_text("Keyboard",397.,428.,615.,20)
	_text("Reassign actions in the garage and at the workbench.",398.,461.,627.,16,true)
	_button("keys","Change keys",Rect2(1024.,439.,181.,45.),g.desk.keys)
	_text("F1    ·    Show controls while playing",397.,569.,800.,17,true)
	_text("F11    ·    Toggle fullscreen",397.,607.,800.,17,true)

func _display():
	var v=g.display_options
	_text("Window mode",397.,193.,415.,20)
	_text("Press F11 at any time to switch.",398.,226.,446.,16,true)
	_button("window","Switch to windowed" if v.fullscreen else "Switch to fullscreen",Rect2(959.,201.,246.,47.),v.toggle)
	_line(397.,282.,808.)
	_text("Edge smoothing",397.,311.,430.,20)
	for i in v.QUALITY.size():
		_button("quality"+str(i),v.QUALITY[i],Rect2(748.+155.*i,309.,147.,46.),v.select.bind(i),v.quality==i)
	_text(["Saves graphics work on slower hardware.","2× multisampling smooths the edges of components.","4× multisampling adds detail to edges on the workbench."][v.quality],398.,372.,800.,16,true)
	_line(397.,425.,808.)
	_text("Frame limit",397.,458.,313.,20)
	for i in v.CAP.size():
		_button("cap"+str(i),str(v.CAP[i])+" fps" if v.CAP[i] else "Off",Rect2(706.+127.*i,454.,118.,46.),v.cap.bind(i),v.limit==i)
	_text("Your display and graphics hardware determine the actual frame rate.",398.,517.,810.,16,true)
	_text("Artwork and field notes stay at full detail on every setting.",397.,602.,810.,17)


func show_keys(group:String):
	var desk=g.desk
	var map=desk.Bindings
	var cancel:Button=g.front.header("Options    /    Controls","Change keys",desk.sound_page)
	cancel.text="Cancel"
	g.mode="keys"
	buttons={}
	var selection:Button
	var i:=0
	for id in map.GROUPS:
		var tab_button:=_button(id,id,Rect2(76.+183.*i,186.,171.,45.),desk.group.bind(id),group==id)
		if group==id:selection=tab_button
		i+=1
	_text("Select an action, then press a key. Assigned keys swap places.",660.,193.,553.,17,true)
	i=0
	var rows:=ceili(map.GROUPS[group].size()*.5)
	for key in map.GROUPS[group]:
		var copy:String=map.TITLES[key]
		var x:=76.+578.*floorf(float(i)/rows)
		var y:=263.+58.*(i%rows)
		var cap:String=map.label(desk.preview_keys,key)
		var b:=_button(str(key),copy,Rect2(x,y,548.,48.),desk.listen.bind(key))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.accessibility_name=copy+", "+cap
		for state in ["normal","hover","pressed"]:
			var style:StyleBoxFlat=b.get_theme_stylebox(state).duplicate()
			style.content_margin_left=17.
			style.bg_color=Color("163331e5") if state=="normal" else ui.ACTIVE
			b.add_theme_stylebox_override(state,style)
		var accent:Color=ui.GREEN if desk.preview_keys.get(key,key)!=g.bindings.get(key,key) else ui.CREAM
		var t:=ui.label(b,cap,18,accent,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
		ui.rect(t,351.,0.,176.,48.)
		if desk.remapping==key:selection=b
		i+=1
	_line(76.,576.,1128.)
	_text("Esc cancels edits. Tools keep the keys shown on their panels.",77.,615.,718.,17,true)
	_button("defaults","Defaults",Rect2(822.,606.,172.,47.),desk.reset_keys)
	_button("apply","Apply",Rect2(1009.,606.,194.,47.),desk.commit_keys,true)
	ui.first=selection
	selection.grab_focus()

