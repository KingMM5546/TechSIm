extends "res://tests/home3_input.gd"
## Seek a few visual samples in the real scene without delaying other playtests.
## The separate input fixture verifies uncompressed action timing.
func compose(eye:Vector3,at:Vector3,id:String,action:="",time:=.853):
	await aim(eye,at)
	if action:
		check(room.station()==action,id+" sees "+room.station())
		game.interact(action)
	if life.busy(): life.activity._advance(time)
	room.fit.advance(time)
	game.update_hud()
	await frames(1)
	await snap(id)
	if life.busy(): life.activity.stop()
	if game.mode!="walk": game.walk()
	if game.ui.note: game.ui.note.hide()


func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	clean()
	game=Scene.instantiate()
	if not game.has_method("start"):
		game.free()
		quit(2)
		return
	root.add_child(game)
	room=game.garage
	life=room.living
	props=life.props
	game.shop.save_path=PATH
	game.start(false)
	room.skip_morning()
	await frames(4)
	await compose(Vector3(3.53,1.632,.927),Vector3(4.449,.809,.713),"pet","local:bean")
	await compose(Vector3(3.622,1.632,2.202),props.things.mug.body.position,"drink","thing:mug",.528)
	var bar:=Vector3(3.861,1.632,2.555)
	var pump:=Vector3(4.721,1.451,3.935)
	await compose(bar,pump,"bar","coffee")
	game.life._perform("brew")
	await compose(bar,pump,"brew")
	await compose(Vector3(3.732,1.632,-1.447),room.fit.PLANT_AT.leaf,"water","flower:leaf")
	await compose(Vector3(3.732,1.632,-1.447),room.fit.PLANT_AT.leaf,"rounds","flower:leaf")
	await compose(Vector3(.914,1.632,2.144),Vector3(2.066,2.199,4.113),"vine","flower:trailing")
	await compose(Vector3(3.672,1.632,2.528),Vector3(4.346,.709,3.597),"open_case","switch:case_l")
	await aim(Vector3(3.868,1.632,2.799),props.things.compact.body.position)
	check(not props.take("compact"),"take exhibit")
	await compose(Vector3(.238,1.632,-.296),Vector3(-2.69,1.12,-2.99),"carry")
	props.cancel()
	await compose(Vector3(-2.413,1.632,1.477),Vector3(-2.52,.703,2.95),"cart","local:cart")
	await compose(Vector3(-2.562,1.632,-2.226),Vector3(-3.523,2.397,-3.832),"fern","flower:fern")
	print(checks," visual samples, ",errors," errors")
	game.queue_free()
	await frames(3)
	clean()
	quit(int(errors>0))
