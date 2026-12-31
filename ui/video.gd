extends RefCounted
## Changes stay local and independent of the current career.
const QUALITY=["Light","Balanced","Fine"]
const SMOOTH=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X]
const CAP=[30,60,120,0]
var g
var ui
var fullscreen:=false
var quality:=1
var limit:=1

func attach(game):
	g=game
	ui=g.ui
	if g.fixture:return
	fullscreen=g.config.get_value("video","fullscreen",false)==true
	quality=clampi(int(g.config.get_value("video","quality",1)),0,QUALITY.size()-1)
	limit=clampi(int(g.config.get_value("video","limit",1)),0,CAP.size()-1)
	apply()

func apply():
	if g.fixture:return
	var win:Window=g.get_window()
	var wide:=win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen!=wide:win.mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var view:Viewport=g.get_viewport()
	if view.msaa_3d!=SMOOTH[quality]:view.msaa_3d=SMOOTH[quality]
	Engine.max_fps=CAP[limit]

func store():
	if g.fixture:return
	g.config.set_value("video","quality",quality)
	g.config.set_value("video","fullscreen",fullscreen)
	g.config.set_value("video","limit",limit)
	g.settings()

func toggle():
	fullscreen=not fullscreen
	apply()
	store()
	g.cues.play("access")
	if g.mode=="display":page()
	else:g.ui.toast(("Fullscreen" if fullscreen else "Windowed")+"    /    F11")

func select(i:int):
	quality=i
	apply()
	store()
	g.cues.play("toggle")
	page()

func cap(i:int):
	limit=i
	apply()
	store()
	g.cues.play("toggle")
	page()

func page():
	g.desk.prefs.tab="Display"
	g.desk.prefs.show_page()
