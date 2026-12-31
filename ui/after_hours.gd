extends RefCounted
## The front door, including non-destructive import of older local runs.
const Dusk=preload("res://ui/dusk.gd")
const Route=preload("res://shop/route.gd")
var g
const Interface=preload("res://ui/interface.gd")
var ui:Interface
var tab:="Play"
var status:Label
var error:Label
var _menu:={}
var underline:ColorRect
var glide:Tween
var marker:=""
var _return:Callable
var _badge
var _pause:=false
var play_art:Array[Texture2D]=[]

func attach(game):
	g=game
	ui=g.ui
	# The opening worker has already decoded the full-size illustrations.
	# The same menu can be opened again after any number of shifts.
	if g.get_tree().root.has_meta("workshop_cache"):_keep_mode_cards()

func _keep_mode_cards():
	if not play_art.is_empty():return
	for id in ["key","visual","pack"]:play_art.append(ui.Art.artwork(id))

func frame(logo:=false,dim:=true):
	ui.fullscreen()
	var bg:=Dusk.new()
	bg.still=g.reduced
	bg.logo=logo
	bg.subdued=dim
	ui.modal.add_child(bg)
	return bg

func _can_resume()->bool:
	return g.save_exists and g.save_error.is_empty() and g.d.phase!="ended"

func _can_import()->bool:
	return not g.save_exists and not g.import_preview.is_empty() and g.import_preview.error.is_empty()

func _subtitle(which:String)->String:
	var d:Dictionary=g.d
	match which:
		"Continue":
			if _can_resume():
				var last:String=Route.weekday(d.day)+"    ·    Week "+str(Route.week(d.day))+"    ·    "+g.shop.clock_text()+"    ·    "+("Engineering" if d.tech else "Cozy")
				return ("Recovered save    ·    " if g.shop.recovered else "")+last
			if _can_import():return "Build 3 found    ·    Review your run before copying it"
			return "Start a new run with Play"
		"Play":return "New run    ·    Practice bench" if g.save_exists else "Repair the neighborhood’s electronics. Keep your home on Pine Street."
		"Achievements":return "%d of 50 earned on this computer"%g.shop.achievements.count()
		"Options":return "Sound    ·    Display    ·    Controls    ·    Guidance"
		"Credits":return "The people, tools and artwork behind Pine Street"
		"Quit":return "Return to desktop"
	return ""

func _select(which:String):
	if not _menu.has(which) or not is_instance_valid(status):return
	var b:Button=_menu[which]
	if b.disabled:return
	tab=which
	status.text=_subtitle(which)
	if marker!=which and is_instance_valid(underline):
		var length:=ui.medium.get_string_size(which,HORIZONTAL_ALIGNMENT_LEFT,-1.,22).x
		var to_x:=b.position.x+(b.size.x-length)*.5
		if glide and glide.is_valid():glide.kill()
		if marker.is_empty() or g.reduced:
			underline.position.x=to_x
			underline.size.x=length
		else:
			glide=underline.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
			glide.tween_property(underline,"position:x",to_x,.15)
			glide.tween_property(underline,"size:x",length,.14)
		marker=which
	if not b.has_focus():b.grab_focus()

func _nav(text:String,w:float,x:float,fn:Callable,enabled:bool)->Button:
	var b:=Button.new()
	b.text=text
	b.name=text
	ui.modal.add_child(b)
	ui.rect(b,x,577.,w,58.)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	b.disabled=not enabled
	b.focus_mode=Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	b.add_theme_font_override("font",ui.medium)
	b.add_theme_font_size_override("font_size",22)
	for key in ["font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(key,Dusk.MINT)
	b.add_theme_color_override("font_color",Dusk.IVORY)
	b.add_theme_color_override("font_disabled_color",Color("90a49c"))
	for key in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	b.pressed.connect(fn)
	b.mouse_entered.connect(_select.bind(text))
	b.focus_entered.connect(_select.bind(text))
	_menu[text]=b
	return b

func home(restore:=false):
	frame(true,false)
	var previous:=tab
	_menu={}
	marker=""
	underline=ColorRect.new()
	underline.color=Dusk.MINT
	underline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.modal.add_child(underline)
	ui.rect(underline,0.,628.,0.,2.5)
	var can:bool=_can_resume() or _can_import()
	var requested:=previous if restore and (previous!="Continue" or can) else ("Continue" if can else "Play")
	var actions:={
		"Continue":g.navigate(g.resume_run if _can_resume() else preview_import,"resume"),
		"Play":g.navigate(play,"notes"),
		"Achievements":g.navigate(awards,"notes"),
		"Options":g.navigate(g.desk.sound_page,"settings"),
		"Credits":g.navigate(credits,"notes"),
		"Quit":g.quit_game
	}
	status=ui.label(ui.modal,"",16,Color("e2ece5"),ui.normal)
	ui.rect(status,106.,657.,1068.,32.)
	var version:=ui.label(ui.modal,"v"+str(ProjectSettings.get_setting("application/config/version")),14,Color("d1ded7"),ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.rect(version,1117.,657.,103.,32.)
	var width:=0.
	var lengths:={}
	for key in actions:
		var w:=ui.medium.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1.,22).x+48.
		width+=w
		lengths[key]=w
	var x:=(1280.-width)*.5
	for key in actions:
		_nav(key,lengths[key],x,actions[key],key!="Continue" or can)
		x+=lengths[key]
	var active:=_menu.values().filter(func(v):return not v.disabled)
	for i in active.size():
		active[i].focus_neighbor_left=active[i].get_path_to(active[posmod(i-1,active.size())])
		active[i].focus_neighbor_right=active[i].get_path_to(active[(i+1)%active.size()])
	var reason:String=g.save_error
	if not reason and g.shop.achievements.error:reason=g.shop.achievements.error
	if not reason and g.config.error:reason=g.config.error
	if not reason and g.import_preview:reason=g.import_preview.error
	if not reason and g.d.phase=="ended":reason="The lease ended. Choose Play for a fresh start."
	if reason:
		var alert:=ui.label(ui.modal,reason,16,ui.RUST,ui.medium)
		ui.rect(alert,90.,534.,1100.,35.)
	ui.first=_menu.get(requested,_menu.Play)
	_select(ui.first.text)
	if g.cues.muted:sound_status()

func sound_status():
	var copy:="Sound on"
	if g.cues.muted:
		var mute_key:int=g.bindings.get(KEY_M,KEY_M)
		var hint:String="Options → Sound → Unmute" if g.Bindings.local_control(g.mode,mute_key) else g.key(KEY_M)+" to unmute"
		copy="Sound off   ·   "+hint
	ui.toast(copy)
	# Keep the centered wordmark unobstructed, including on return from Options.
	ui.note.position.x=1256.-ui.note.size.x

func again():
	g.title_page(true)

func header(kicker:String,title:String,back_to:Callable):
	frame()
	g.back=back_to
	var tag:=ui.label(ui.modal,kicker.to_upper(),14,ui.GREEN,ui.tracked,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(tag,75.,45.,915.,26.)
	var h:=ui.label(ui.modal,title,42,ui.CREAM,ui.display_font,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(h,72.,74.,1080.,66.)
	var b:=Button.new()
	b.text="Back"
	b.name="Back"
	b.shortcut_in_tooltip=false
	b.pressed.connect(g.navigate(back_to))
	ui.modal.add_child(b)
	ui.rect(b,1098.,70.,108.,43.)
	ui.decorate(b)
	var line:=ColorRect.new()
	line.color=Color("adcdb944")
	ui.modal.add_child(line)
	ui.rect(line,75.,150.,1130.,1.)
	return b

func play():
	header("Pine Street","Play",again)
	g.mode="play"
	_keep_mode_cards()
	var specs:=[
		["Start Cozy",play_art[0],"Cozy","Take your time with guided repairs. Learn from your first customer and build up the garage.",g.new_shift.bind(false)],
		["Start Engineering",play_art[1],"Engineering","Prove the fault with measurements. Match threads and finish on time to protect your pay.",g.new_shift.bind(true)],
		["Practice",play_art[2],"Practice","Try any of 20 local models at a stocked bench. Choose your fault or work blind. Your run stays safe.",g.navigate(g.practice.browse,"notes")]
	]
	for i in specs.size():
		var entry:Array=specs[i]
		var x:=75.+382.*i
		var plate:Panel=ui.plate(ui.modal,x,188.,366.,386.,Color("0b2323ed"),13)
		plate.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
		var pic:=TextureRect.new()
		plate.add_child(pic)
		pic.texture=entry[1]
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ui.rect(pic,0.,0.,366.,179.)
		var h:=ui.label(plate,entry[2],27,ui.INK,ui.display_font,HORIZONTAL_ALIGNMENT_LEFT)
		ui.rect(h,21.,193.,325.,42.)
		var desc:=ui.label(plate,"",17,ui.SUB,ui.normal,HORIZONTAL_ALIGNMENT_LEFT)
		desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		desc.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		ui.rect(desc,22.,242.,326.,120.)
		desc.text=entry[3]
		var choose:=Button.new()
		choose.text=entry[0]
		choose.name=entry[2]
		ui.modal.add_child(choose)
		ui.rect(choose,x,188.,366.,386.)
		choose.alignment=HORIZONTAL_ALIGNMENT_CENTER
		choose.pressed.connect(entry[4])
		choose.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for color in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:choose.add_theme_color_override(color,Color.TRANSPARENT)
		for key in ["normal","hover","focus","pressed"]:
			var frame_bg=ui.style(Color("b9edce10") if key=="pressed" else Color.TRANSPARENT,12)
			frame_bg.set_border_width_all(2 if key!="normal" else 1)
			frame_bg.border_color=ui.GREEN if key in ["focus","pressed"] else Color("b9edce27")
			choose.add_theme_stylebox_override(key,frame_bg)
		choose.focus_entered.connect(func():h.add_theme_color_override("font_color",ui.GREEN))
		choose.focus_exited.connect(func():h.add_theme_color_override("font_color",ui.CREAM))
		choose.mouse_entered.connect(choose.grab_focus)
		if not i:
			choose.grab_focus()
			ui.first=choose
	var msg:="Both careers start in the garage. Earn the keys to two stores and take on work from beyond Earth."
	if g.save_exists:
		msg="Starting a new run will ask before replacing your save. Your achievements carry over."
		if g.shop.achievements.error:msg=g.shop.achievements.error
	var help:=ui.label(ui.modal,msg,16,ui.MINT,ui.normal)
	ui.rect(help,100.,611.,1080.,43.)

func preview_import():
	if not _can_import():again();return
	var part:Dictionary=g.import_preview
	g.page("Local save   /   Build 3","Bring your shop along?",0,534)
	ui.backdrop("dusk")
	g.back=again
	ui.line("We'll copy your shop into Build 4 and leave the original files in place.")
	ui.pair("Campaign","Engineering" if part.tech else "Cozy")
	ui.pair("Date",Route.weekday(part.day)+"  ·  Day "+str(part.day))
	ui.pair("Cash",g.cash(part.cents))
	ui.pair("Open tickets",str(part.tickets))
	ui.pair("Completed returns",str(part.paid))
	if part.backup:ui.line("A verified backup is available.",16,ui.GREEN)
	ui.action("Copy and continue",_transfer)
	ui.slim("Back",g.navigate(again))

func _transfer():
	var issue:String=g.import_previous()
	if issue:
		again()
		ui.toast(issue,false)
		return
	g.cues.play("resume")
	g.resume_run()

func credits():
	var b=header("Neighborhood Repairs","Credits",again)
	g.mode="credits"
	var left:=[
		["ORIGINAL CONCEPT","Neighborhood Repairs","Pine Street, Bean and the repair shop"],
		["WORKSHOP","TechSim","Game design, engineering and production with Codex"],
		["ENGINE","Godot 4.7.2","Windows  ·  Open source engine under the MIT license"]
	]
	var right:=[
		["ART & CHARACTERS","Pine Street cast","Original scenery, Runway illustrations and character assets"],
		["SOUND","Pine FM","25 tracks, neighborhood voices and player narration"],
		["LICENSES & ATTRIBUTION","Included with the game","See Asset-notices.txt and Godot-notices.txt for full details."]
	]
	for i in 2:
		for n in 3:
			var lines:Array=[left,right][i][n]
			var x:=76.+i*572.
			var y:=197.+n*151.
			var tag:=ui.label(ui.modal,lines[0],14,ui.GREEN,ui.tracked,HORIZONTAL_ALIGNMENT_LEFT)
			ui.rect(tag,x,y,520.,24.)
			var head:=ui.label(ui.modal,lines[1],25,ui.INK,ui.medium,HORIZONTAL_ALIGNMENT_LEFT)
			ui.rect(head,x,y+28.,530.,42.)
			var desc:=ui.label(ui.modal,"",17,ui.SUB,ui.normal,HORIZONTAL_ALIGNMENT_LEFT)
			desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			ui.rect(desc,x,y+67.,495.,66.)
			desc.text=lines[2]
	b.grab_focus()

func awards():
	_pause=g.mode=="pause"
	_return=g.pause_page if _pause else again
	_badge=preload("res://ui/awards.gd").new()
	_badge.open(self,g,_return)
