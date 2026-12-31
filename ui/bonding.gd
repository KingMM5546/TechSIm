extends RefCounted
## Owns the modal station and binds a persistent joint pair to a single ticket.
## The practice board is a separate in-memory fixture, with no stock or score.
const ReworkPanel=preload("res://ui/reflow.gd")
const Micro=preload("res://bench/micro.gd")
const D=preload("res://bench/diagnosis.gd")
const Parts=preload("res://bench/teardown.gd")
var g
var panel
var serial:=0
var last_damage:=0
var current:Dictionary={}
var practice_return:Callable

func attach(game):
	g=game

func practice(where:Callable):
	if is_instance_valid(panel): return
	practice_return=where
	serial=0
	current=Micro.fresh()
	_open()

func ticket():
	if not is_instance_valid(g.bench) or g.mode not in ["bench","caddy"]:return
	var r:Dictionary=g.bench.r
	if not g.bench.parts or not Parts.station_available(r) or is_instance_valid(panel):return
	serial=r.casefile.serial
	if not r.has("micro"):
		r.micro=Micro.fresh()
		if "link" in r.teardown.work:
			r.micro.link="new"
			r.micro.joints=[Micro.SOUND,Micro.SOUND]
			r.micro.wear=[2,2]
			r.micro.verified=true
	current=r.micro
	g.overlay("micro")
	g.persist()
	_open()

func _open():
	g.ui.clear()
	g.mode="micro"
	g.back=close
	last_damage=current.damage
	panel=ReworkPanel.new()
	g.ui.add_child(panel)
	panel.changed.connect(commit)
	panel.close_requested.connect(close)
	panel.setup(g,current,not serial)
	g.cues.play("lab_enter")

func commit():
	if not serial or g.mode!="micro" or not is_instance_valid(g.bench):return
	var r:Dictionary=g.bench.r
	if r.casefile.serial!=serial or not Micro.valid(current):return
	for i in mini(6,current.damage-last_damage): D.mistake(r,"L1   /   Pad wear or excess heat")
	last_damage=current.damage
	if Micro.complete(current) and not "link" in r.teardown.work:
		r.teardown.work.append("link")
	g.bench_changed()

func close():
	if g.mode!="micro" or not is_instance_valid(panel):return
	commit()
	g.ui.remove_child(panel)
	panel.queue_free()
	panel=null
	g.cues.play("back")
	if not serial:
		practice_return.call()
	else:
		g.bench.draw_controller()
		g.return_to_bench()
		if Micro.complete(current):g.ui.toast("L1 passes. Refit the board and verify the full device.")
		elif Parts.reworking(g.bench.r):g.ui.toast("Joint work saved. Select L1 to resume.",false)
	current={}

