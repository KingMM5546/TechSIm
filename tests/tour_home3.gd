extends "res://tests/tour3.gd"
## Optional close-ups of home life, including the four objects in the glass
## cabinet. All actions use the visible controls on a separate game fixture.
const Cabinet=preload("res://ui/exhibits.gd")
const Guide=preload("res://tests/exhibits_sim.gd")
var props
var pane
var ph

func aim(at:Vector3,look:Vector3,seconds:float=.88):
	var delta:=at-look
	await travel(Vector2(at.x,at.z),Vector2(look.x,look.z),seconds,-atan2(delta.y,Vector2(delta.x,delta.z).length()))
	await frames(3)

func use_here(id:String):
	if errors:return
	expect(room.station()==id,"expected "+id+" found "+room.station())
	if not errors:await key(KEY_E)

func study(id:String):
	if errors:return
	var target:Vector3=props.things[id].body.position
	await aim(Vector3(3.868 if target.x>3.8 else 3.17,1.632,2.799),target)
	await hold(.52,id)
	await use_here("thing:"+id)
	if errors:return
	await hold(1.18,"before "+id)
	await button(Cabinet.OPEN[id])
	if errors:return
	pane=game.ui.modal.get_node_or_null("CabinetExperiment")
	expect(game.mode=="exhibits" and is_instance_valid(pane),"experiment "+id)
	await hold(1.66,"try "+id)

func spot(name:String)->Vector2:
	return pane.global_position+pane.ink.zones[name].get_center()

func done(id:String):
	if errors:return
	await hold(1.82,"solved "+id)
	expect(pane.sim.done,"completed "+id)
	await button("Back to the garage")
	await frames(6)

func computer():
	await study("compact")
	if errors:return
	await click(spot("dial0"),spot("dial0")+Vector2.UP*96.)
	await hold(.45)
	await click(spot("dial1"),spot("dial1")+Vector2.DOWN*84.)
	await hold(1.38,"steady clock")
	await done("compact")

func board():
	await study("circuit")
	if errors:return
	await click(spot("pad0"),spot("pad4"))
	await hold(.92,"open path")
	await click(spot("pad0"),spot("pad1"))
	await hold(.59,"reference span")
	await click(spot("pad2"),spot("pad3"))
	await hold(.95,"isolate break")
	await button("Fit link")
	await hold(.75,"link fitted")
	await click(spot("pad0"),spot("pad4"))
	await done("circuit")

func pocket():
	await study("pocket")
	if errors:return
	await click(spot("key4"))
	await hold(1.1,"extra switch edges")
	await click(spot("slider")+Vector2.LEFT*15.5)
	await click(spot("key4"))
	expect(pane.sim.clean_pair,"clean input")
	await hold(.89,"filtered edges")
	for step in Guide.route(pane.sim.courier,pane.sim.destination):
		await key([KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN][step])
		await frames(5)
	await done("pocket")

func fan():
	await study("fan")
	if errors:return
	await hold(.45,"dusty vent")
	await click(spot("vent0"),spot("vent6"))
	expect(not pane.sim.filter_mask,"removed the dust")
	await button("Apply 9 W")
	await hold(.47)
	await click(spot("dial0"),spot("dial0")+Vector2.DOWN*24)
	expect(pane.sim.loaded and pane.sim.speed()==65,"cooling on "+str([pane.sim.loaded,pane.sim.speed()]))
	await hold(2.91,"quiet at load")
	await done("fan")

func camera_button(id:String):
	if errors:return
	await frames()
	expect(ph.screen.areas.has(id),"photo "+id)
	if not errors:await click(ph.screen.areas[id].get_center())

func photo():
	await interact("door")
	if errors:return
	await hold(1.78,"door up")
	room.body.position=Vector3(-3.67,.002,-.328)
	room.body.rotation.y=PI*.5
	room.camera.rotation.x=-.019
	await frames(4)
	await key(KEY_F8)
	expect(game.mode=="photo","viewfinder")
	if errors:return
	ph=game.photos
	await hold(.96,"morning outside")
	for i in 4:
		await camera_button("time")
		await hold(.89)
	await camera_button("grid")
	await hold(.54,"compose in dusk")
	await camera_button("take")
	for i in 90:
		if not ph.saving:break
		await frames(1)
	expect(not ph.saving and ph.images,"saved still")
	await hold(.76)
	await camera_button("roll")
	await hold(.8,"album")
	await camera_button("frame")
	await hold(.91)
	await key(KEY_F8)
	room.body.position=Vector3(3.13,.002,-1.62)
	room.body.rotation.y=-PI*.5
	room.camera.rotation.x=.154
	await hold(1.65,"print")
	await key(KEY_F8)
	await key(KEY_LEFT)
	await key(KEY_H)
	await hold(2.61,"home")

func first_day():
	await button("Start Cozy")
	await frames(4)
	await key(KEY_ESCAPE)
	await frames(5)
	props=room.living.props
	await aim(Vector3(3.732,1.632,-1.447),room.fit.PLANT_AT.leaf,.25)
	await hold(.45,"plants")
	await use_here("flower:leaf")
	await hold(2.5,"water")
	if errors:return
	await aim(Vector3(3.622,1.632,2.202),props.things.mug.body.position,1.82)
	await use_here("thing:mug")
	await hold(1.92,"another sip")
	if errors:return
	await aim(Vector3(3.861,1.632,2.555),Vector3(4.701,1.498,4.04))
	await use_here("coffee")
	await hold(.92,"coffee")
	await button("Decaf")
	await hold(.76)
	await button("Brew")
	await hold(2.32,"brewing")
	if errors:return
	await aim(Vector3(3.672,1.632,2.528),Vector3(4.346,.709,3.597))
	await use_here("switch:case_l")
	await hold(1.31,"glass doors")
	await computer()
	await board()
	if errors:return
	game.interact("switch:case_r")
	await hold(1.2,"slide across")
	await pocket()
	await fan()
	if errors:return
	await photo()

