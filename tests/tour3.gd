extends "res://tests/portfolio3.gd"
const Station=preload("res://tests/reflow_route.gd")
var dot
class Pointer extends Node2D:
	var mark:=Vector2.ZERO
	var down:=false
	var left:=0.
	func _process(dt):
		left=maxf(0.,left-dt)
		queue_redraw()
	func _draw():
		if left<=0.:return
		var opacity:=minf(1.,left*6.)
		var radius:=7.6 if down else 5.
		draw_circle(mark,radius+1.9,Color("091e1f",.82*opacity),false,2.8,true)
		draw_circle(mark,radius,Color("ffce66" if down else "fffcec",opacity),false,2.,true)
		draw_circle(mark,1.7,Color("fff7e5",opacity),true,-1,true)

# A viewer needs time to hear the player's sentence. Stop between
# operations only. Never change the duration of a held tool gesture.
func _listen(finish_station:=false):
	if not is_instance_valid(game) or not is_instance_valid(dot) or dot.down:return
	if game.mode=="micro" or game.mode=="station" and not finish_station:return
	var remaining:float=game.guide_voice.remain
	if remaining>0.:
		for i in ceili(remaining*FPS)+2:
			await process_frame
			if game.guide_voice.remain<=0.:break

# Leave enough time to see the new faceplate and hear any first-use
# sentence before beginning a continuous sweep or a live load.
func _present_probe(id:String):
	await hold(.8,"probe "+id)

func frames(n:=2):
	await super.frames(n)
	await _listen()

func key(k:int):
	await _listen()
	await super.key(k)

func mark(at:Vector2):
	dot.mark=at
	dot.left=.61

func mouse(p:Vector2,down:bool,idx:=MOUSE_BUTTON_LEFT):
	mark(p)
	dot.down=down
	super.mouse(p,down,idx)

func motion(p:Vector2,mask:=0):
	mark(p)
	super.motion(p,mask)

func click(p:Vector2,end:=Vector2.INF):
	if errors:return
	if active_cursor!=Vector2.ZERO and not dot.down:
		var orig:=active_cursor
		for i in 5:
			motion(orig.lerp(p,smoothstep(0.,5.,i)))
			await process_frame
	motion(p)
	await frames(4)
	mouse(p,true)
	await frames(3)
	if end.is_finite():
		for i in 19:
			motion(p.lerp(end,smoothstep(0.,18.,i)),MOUSE_BUTTON_MASK_LEFT)
			await process_frame
	mouse(active_cursor,false)
	await frames(5)

func turn(id:String,wrong:=false):
	if not errors:await circle(id,.68 if id=="screw0" else .44)

func snap(label:String):
	if errors:return
	context=label
	var duration:=1.17
	if label.ends_with("_lesson"):duration=3.0
	elif label.ends_with("_slip") or label.ends_with("_return"):duration=2.56
	elif label.ends_with("_report") or label.ends_with("_offer"):duration=1.65
	elif label.ends_with("_ticket") or label.ends_with("_tests"):duration=.92
	elif label.ends_with("_response"):duration=.46
	await hold(duration,label)

# Local gameplay reel. All inputs are game events. Cut between stations and
# skip waits. Record native frames, voice, music and effects in the game.
var room
var start_frame:int
const FPS:=30

func hold(t:float,label:=""):
	if label: print("Reel ",label," ",snappedf((Engine.get_process_frames()-start_frame)/30.,.01)," ",game.mode)
	await frames(roundi(t*FPS))

func travel(to:Vector2,look:Vector2,seconds:float,tilt:float=-.12):
	var pos:Vector3=room.body.position
	var final:=Vector3(to.x,.002,to.y)
	var yaw:float=room.body.rotation.y
	var a:float=room.camera.rotation.x
	var n:int=roundi(seconds*FPS)
	for i in range(1,n+1):
		var u:float=float(i)/n
		var step:=smoothstep(.0,1.,u)
		var eye:=pos.lerp(final,step)
		room.body.position=eye
		var toward:=atan2(eye.x-look.x,eye.z-look.y)
		room.body.rotation.y=lerp_angle(yaw,toward,smoothstep(0.,.77,u))
		room.camera.rotation.x=lerpf(a,tilt,step)
		await process_frame

func circle(id:String,duration:float):
	var p:=target(id)
	var dir:=-1. if Fasteners.loosens(game.bench.r,id) else 1.
	motion(p)
	await frames(5)
	if id=="screw0":await hold(.27,"first turn" if dir<0. else "first refit")
	mouse(p,true)
	var n:int=roundi(duration*30.)
	for i in n:
		motion(p+Vector2.from_angle(i*TAU*dir/(n-2))*30.,MOUSE_BUTTON_MASK_LEFT)
		await process_frame
	mouse(active_cursor,false)
	await frames(6)

func intake_response():
	if game.bench.kind()!="pad":
		await super.intake_response()
		return
	await hold(.65,"receiver")
	await Meter.press(self,"wake",show_delay)
	expect(game.dock.available("record"),"the dead receiver can be logged")
	await hold(1.82,"no link")

func leave_bench():
	if not errors and game.mode=="bench" and game.bench.kind()=="pad" and game.bench.r.tested:
		await key(KEY_J)
		await button("Measurements")
		if errors:return
		var logbook=game.notes.chart
		await click(logbook.global_position+Vector2(105.,logbook.TOP+logbook.row_h*3.5))
		await hold(3.72,"compare trials")
		expect(game.notes.verified.visible and "No light" in game.notes.observations.text,"show both receiver results")
		await button("Return to bench")
	await super.leave_bench()

func follow_seam():
	if errors:return
	await hold(.74,"seat pick")
	var b=game.bench
	var path:PackedVector2Array=b.seam_path(false,152)
	expect(not path.is_empty(),"complete projected rim")
	if errors:return
	motion(path[0])
	await hold(.43)
	mouse(path[0],true)
	await hold(.26,"follow the rim")
	for i in range(1,path.size()):
		motion(path[i],MOUSE_BUTTON_MASK_LEFT)
		await process_frame
		if b.r.stage=="inside":break
	mouse(active_cursor,false)
	await hold(.77,"release cover")
	expect(b.r.stage=="inside" and not b.seam_active(),"unclipped shell")

var dialogue:={}
var speaking:={}
var previous:=""
var turn_index:=0

func _transcript():
	if not is_instance_valid(game) or not game.cues:return
	var mix=game.cues
	var stream:AudioStreamPlayer=mix.speaker if mix.speaker.playing else mix.narration
	var clip:String=stream.stream.resource_path if stream.playing and stream.stream else ""
	var turn:int=mix.played.get(clip,0)
	if previous==clip and turn_index==turn:return
	_final_line()
	previous=clip
	turn_index=turn
	if not clip:return
	speaking={"frame":Engine.get_process_frames(),"file":clip.get_file(),"seconds":stream.stream.get_length()}
	if stream==mix.narration:
		speaking.actor="Player"
		speaking.line=preload("res://audio/player_lines.gd").LINES[mix.instruction][0]
	else:
		var take:Array=dialogue[clip]
		speaking.actor=take[0]
		speaking.line=take[1]

func _final_line():
	if not speaking:return
	speaking.end=Engine.get_process_frames()
	print("ReelSpeech ",JSON.stringify(speaking))
	speaking={}

func run():
	tech=true
	show_delay=.162
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	var future:=OS.get_cmdline_user_args().has("--future")
	if future:preset()
	if errors:return
	start_frame=Engine.get_process_frames()
	game=Scene.instantiate()
	root.add_child(game)
	room=game.garage
	for actor in game.Lines.LINES:
		for index in 16:
			var line:String=game.Lines.line(actor,index)
			if line:dialogue[game.Lines.path(actor,index)]=[actor,line]
	process_frame.connect(_transcript)
	var overlay=CanvasLayer.new()
	overlay.layer=60
	root.add_child(overlay)
	dot=Pointer.new()
	overlay.add_child(dot)
	expect(game.shop.save_path==SAVE,"private fixture")
	await frames(6)
	if future:await growth()
	else:await first_day()
	if errors:return
	process_frame.disconnect(_transcript)
	_final_line()
	print("End reel frame ",Engine.get_process_frames())
	await finish()

func first_day():
	await hold(2.21,"title")
	await button("Achievements")
	await hold(1.77,"achievements")
	await button("Business")
	await hold(1.73,"business")
	await button("Back")
	await button("Options")
	await hold(1.44,"mix")
	await button("Guidance")
	await hold(1.68,"hints")
	await button("Done")
	await button("Play")
	await hold(1.64,"choose pace")
	await button("Start Engineering")
	await hold(7.85,"morning")
	expect(game.mode=="walk" and room.station()=="door","at wall switch")
	await key(KEY_E)
	await hold(2.38,"door")
	await travel(Vector2(-3.18,-.88),room.STATIONS.intake,3.04,-.137)
	expect(room.station()=="intake","drop-off")
	await key(KEY_E)
	for i in 185:
		if game.mode=="intake":break
		await process_frame
	await hold(4.42,"Maya")
	await button("Accept repair")
	await hold(.51)
	await travel(Vector2(-2.59,-2.23),room.STATIONS.shelf,1.58,-.25)
	expect(room.station()=="shelf","at shelf")
	await key(KEY_E)
	await hold(1.35,"shelf")
	await button("01")
	await travel(Vector2(.59,-1.94),room.STATIONS.bench,1.72,-.363)
	expect(room.station()=="bench","at bench")
	await key(KEY_E)
	await hold(4.83,"first lesson")
	await button("Open Tests")
	if errors:return
	await diagnose("Maya")
	await hold(.52,"ready")
	await key(KEY_F1)
	await hold(3.65,"learn by hand")
	await key(KEY_F1)
	await hold(.63)
	await inside("Maya")
	if errors:return
	await verify("Maya")
	if errors:return
	await interact("shelf")
	await hold(.85)
	await button("Store and notify")
	await hold(.5,"on shelf")
	await collect("01_Maya")
	if errors:return
	await hold(2.87,"first payment")
	await key(KEY_TAB)
	await hold(1.65,"shop planner")
	await button("Home bill")
	await hold(1.82,"rent")
	await button("Tickets")
	await button("Field notes")
	await hold(1.85,"field library")
	await key(KEY_TAB)
	if errors:return
	await interact("phone")
	await hold(2.28,"Kit")
	await key(KEY_ESCAPE)
	if game.mode!="walk":await key(KEY_ESCAPE)
	var pt=Vector3(3.57,.002,1.18)
	var to=Vector3(4.429,.805,.713)
	room.body.position=pt
	room.body.rotation.y=atan2(pt.x-to.x,pt.z-to.z)
	room.camera.rotation.x=(to-(pt+Vector3.UP*1.63)).normalized().y
	room.camera.rotation.x=asin(room.camera.rotation.x)
	await hold(.63,"lounge")
	expect(room.station()=="local:bean","pet prompt "+room.station())
	await key(KEY_E)
	await hold(2.26,"pet")
	await back_wall("radio")
	await hold(1.45,"radio")
	await button("Hip-hop")
	await hold(2.72,"hip-hop")
	await key(KEY_ESCAPE)
	await back_wall("upgrades")
	await hold(1.8,"upgrades")
	await button("Microsoldering practice")
	await hold(1.42,"rework")
	await Station.solve(self,game.bond.panel,.211)
	await hold(2.09,"ready for service")
	await key(KEY_ESCAPE)
	if game.mode!="walk":await key(KEY_ESCAPE)
	await hold(.8,"room")

func growth():
	await button("Continue")
	await hold(.5,"week two")
	await upgrade("precision",2)
	if errors:return
	good(game.shop.order({"thermal":1},true))
	good(game.shop.collect())
	game.persist()
	await back_wall("upgrades")
	await hold(.67,"comparison")
	await click(Vector2(933,348),Vector2(742,348))
	await hold(.7)
	await button("Review renovation")
	await hold(1.34,"dual arms")
	await button("Install for")
	await hold(1.98,"installed")
	await to_cell("trained",2)
	if errors:return
	# Let Kit hand the conversation back to the player. Leaving this
	# screen dismisses its introduction even while the station runs.
	for frame in FPS*2:
		if game.guide_voice.last=="automate" and game.guide_voice.remain>0.:break
		await process_frame
	await _listen(true)
	await frames(4)
	expect(game.guide_voice.remain<=0.,"automation introduction finished before leaving")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","room while working")
	await travel(Vector2(-.52,1.37),Vector2(-1.46,4.036),2.25,-.12)
	await hold(2.8,"in motion")
	game._process(32.)
	await hold(1.49,"done")
	await back_wall("upgrades")
	await button("Custom PCs")
	await hold(1.5,"commissions")
	await click(Vector2(1016,326),Vector2(798,344))
	await button("Hush")
	await hold(1.31,"assembly")
	var panel=game.portfolio.panel
	await StudioRoute.press(self,panel,"service",.25)
	await StudioRoute.press(self,panel,"handle",.35)
	await hold(1.25,"parts")
	await click(Vector2(715,364),Vector2(513,340))
	await StudioRoute.press(self,panel,"paint2",.3)
	await hold(.83,"finish")
	await StudioRoute.press(self,panel,"home",.45)
	await StudioRoute.refit(self,panel,.35)
	await StudioRoute.press(self,panel,"open",.35)
	await StudioRoute.solve(self,panel,.342)
	if errors:return
	await hold(1.49,"tests passed")
	await StudioRoute.submit(self,panel,.55)
	await hold(3.68,"accepted")
	await button("Return to custom PCs")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await back_wall("upgrades")
	await button("Fix Club")
	await hold(2.8,"tool library")
	await button("Review sponsorship")
	await hold(1.92,"protected rent")
	await button("Sponsor for")
	await hold(2.13,"support")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await travel(Vector2(-3.67,2.58),Vector2(-4.13,4.28),1.77,.298)
	await hold(2.84,"cabinet")
	expect(room.station()=="club","visit the real lending cabinet")
	await travel(Vector2(1.02,1.19),Vector2(-5.37,.323),2.84,-.119)
	await hold(2.01,"home")

