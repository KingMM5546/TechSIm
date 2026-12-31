extends Control
## The workshop sheet owns all controls and focus. This panel previews a
## photograph of the real cabinet at the stage being considered.
const Club=preload("res://shop/fix_club.gd")
const Sheet=preload("res://ui/counter4.gd")
const PHOTO=Rect2(25.,66.,560.,315.)
var g
var ui
var image:Texture2D
var stage:=0
var current:=false
var session:=0
var wall:=false

func show_page(game,at_wall:=false,confirm:=false):
	g=game
	ui=g.ui
	wall=at_wall
	var d:Dictionary=g.d
	var c:=Club.state(d)
	current=not c.is_empty() and (Club.open(d) or c.week==Club.Route.week(d.day))
	session=c.get("sessions",0)+int(not current)
	stage=mini(4,session)
	g.page("Pine Street   ·   Fix Club   ·   Session %d"%session,Club.title(session),-1,543)
	g.mode="club"
	g.back=g.walk if wall else g.renovation.work
	if confirm:g.back=g.renovation.club.bind(wall)
	name="LibraryPreview"
	ui.modal.add_child(self)
	ui.rect(self,624,111,610,498)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=MOUSE_FILTER_IGNORE
	var art:="res://assets/plates/club-%d.png"%stage
	image=load(art) if ResourceLoader.exists(art) else ui.Art.artwork("garage/3")
	ui.body.add_theme_constant_override("separation",7)
	var goal:=Club.focus(session)
	if current:_progress(c,goal)
	else:_offer(d,goal,confirm)
	var back:Button=Sheet.back(g,"Back" if confirm else (g.back_label() if wall else "Back to upgrades"))
	if current or confirm or Club.reason(d,session)!="":back.grab_focus()
	queue_redraw()

func _objective(goal:int):
	Sheet.text_row(ui,Club.FOCUS[goal],"2 models",true)
	ui.line("Return two different models to their owners. "+Club.TARGET[goal],17,ui.INK)
	if goal>=3:ui.line("Electrical tests include the supply, isolated path and load.",16)
	else:ui.line("Powered tools are fine. A robot repair won’t count.",16)

func _offer(d:Dictionary,goal:int,confirm:bool):
	if not confirm:
		if session<=4:ui.line(Club.INTRO[session],17,ui.INK)
		else:ui.line("Restock the loan cases for another group of neighbors. The tools stay on your wall between sessions.",17,ui.INK)
		ui.rule()
		_objective(goal)
	else:
		ui.line("Sponsor session %d?"%session,19,ui.INK,ui.medium)
		ui.line("The club shares your tools for free. You keep the full repair fee. Finish the two examples at your own pace.",17)
	ui.rule()
	var cost:=Club.fee(session)
	var safe:=Club.reserve(d)
	Sheet.cash(ui,"In the till",d.cents)
	Sheet.cash(ui,"Rent, power and supplier credit" if safe>Club.Route.BILL else "Rent and power reserve",safe)
	Sheet.cash(ui,"Tools and cases" if session<=4 else "Replacement supplies",cost)
	var why:=Club.reason(d,session)
	if why:ui.line(why,16,ui.RUST,ui.medium)
	else:Sheet.cash(ui,"Free cash afterward",d.cents-safe-cost,true)
	if confirm:
		ui.action("Sponsor for "+g.cash(cost),_fund,true,not why)
	else:
		ui.action("Review sponsorship",g.renovation.club.bind(wall,true),true,not why)

func _progress(c:Dictionary,goal:int):
	var done:bool=c.served.size()==2
	Sheet.text_row(ui,"Session complete" if done else Club.FOCUS[goal],"%d / 2"%c.served.size(),true)
	Sheet.meter(ui,c.served.size()*.5)
	for i in c.served.size():
		Sheet.text_row(ui,"#%03d   ·   "%c.served[i]+Club.Catalog.MODEL[c.models[i]],"Returned")
	if done:
		ui.line("Two working examples for the club. The next session opens on Monday.",17,ui.INK)
	else:
		ui.line("Return two different models. "+Club.TARGET[goal],17,ui.INK)
		if goal>=3:ui.line("Electrical tests include the supply, isolated path and load.",16)
		ui.line("Use your usual customer tickets. Powered tools are fine. Robot repairs don’t count. Unfinished pairs carry over.",16)
	ui.rule()
	Sheet.cash(ui,"Total sponsored",Club.expense(c.sessions))
	Sheet.text_row(ui,"Lessons shared",str(2*(c.sessions-1)+c.served.size()))
	ui.line("Find the loan tools on the wall beside the upgrade station.",16,ui.SUB)

func _fund():
	if not is_inside_tree() or g.mode!="club" or current:return
	var result:=Club.fund(g.d,session)
	g.commit(result,g.renovation.club.bind(wall),"Fix Club   ·   "+("Shared tools installed" if session<=4 else "Cases restocked"),"paid")

func _draw():
	if not ui or not image:return
	var plate:StyleBoxFlat=ui.style(ui.SURFACE,16)
	plate.shadow_size=16
	plate.shadow_color=Color("02111154")
	plate.set_border_width_all(1)
	plate.border_color=Color("94c9ab4c")
	draw_style_box(plate,Rect2(Vector2.ZERO,size))
	draw_string(ui.tracked,Vector2(25,40),"TOOL LIBRARY" if current or session>4 else "INSTALLATION PREVIEW",HORIZONTAL_ALIGNMENT_LEFT,383,14,ui.GREEN)
	draw_string(ui.medium,Vector2(424,40),"Stage %d of 4"%stage,HORIZONTAL_ALIGNMENT_RIGHT,161,16,ui.SUB)
	draw_texture_rect(image,PHOTO,false)
	draw_rect(PHOTO.grow(1.),ui.EDGE,false)
	var x:=25.
	for i in range(1,5):
		var installed:bool=i<=Club.state(g.d).get("stage",0)
		var col:Color=ui.GREEN if installed else (ui.HONEY if i==stage else ui.EDGE)
		draw_rect(Rect2(x,408.,134.,4.),col)
		var title:String=["","Hand tools","Precision","Meters","Loan kits"][i]
		draw_string(ui.medium,Vector2(x,440.),title,HORIZONTAL_ALIGNMENT_CENTER,134.,16,ui.INK if i==stage or installed else ui.SUB)
		x+=142.
	draw_string(ui.normal,Vector2(25.,475.),"A new session opens each week after you finish the current pair.",HORIZONTAL_ALIGNMENT_CENTER,560.,16,ui.SUB)
