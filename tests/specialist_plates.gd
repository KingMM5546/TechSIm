extends SceneTree
## Clean instrument portraits from the actual runtime scene. No campaign I/O.
## Guard via build/playtest/run.ps1. Optional --models=loop,glow,vista
## --revision=plates --service --capture under build/four/specialist.
const P=preload("res://specialists/platform.gd")
const C=preload("res://specialists/catalog.gd")
const UI=preload("res://ui/interface.gd")
var target:=""
var render:=false
var service:=false
var errors:=0
var checks:=0
var count:=0
var deck:P
var state:Dictionary
var selected:=PackedStringArray()
var ui:=UI.new()
var format:="jpg"

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not args.has("--fixture"):
		quit(2)
		return
	render=args.has("--capture")
	service=args.has("--service")
	var rev:="plates"
	for arg in args:
		if arg.begins_with("--models="):selected=arg.trim_prefix("--models=").split(",",false)
		if arg.begins_with("--revision="):rev=arg.trim_prefix("--revision=")
		if arg=="--png":format="png"
	if not rev.is_valid_filename() or rev.begins_with("."):
		quit(2)
		return
	target=ProjectSettings.globalize_path("res://build/four/specialist/"+rev)
	if render:DirAccess.make_dir_recursive_absolute(target)
	call_deferred("_all")

func expect(ok:bool,note:String):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",note)

func _snap(name:String):
	if not render:return
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	var path:=target+"/"+name+"."+format
	var code:=frame.save_png(path) if format=="png" else frame.save_jpg(path,.974)
	expect(code==OK,"Save "+path)
	count+=1

func _act(op:String,at:=-1,to:=-1):
	var ref:=state.duplicate(true)
	var issue:=C.act(state,C.request(state,op,at,to))
	expect(issue=="",str([op,issue]))
	deck.commit(ref,op,at)
	deck.step(.0,true)

func _item(id:String):
	var started:=Time.get_ticks_msec()
	state=C.fresh(id,352,true)
	deck=P.new()
	root.add_child(deck)
	deck.prepare(state,ui,false)
	expect(deck.started,"Created "+id)
	if not deck.started:
		deck.free()
		return
	deck.trial(2 if id in ["iris","sun","whorl","reef","atlas","beacon"] else 1)
	deck.step(.61,true)
	expect(is_equal_approx(deck.pivot.position.y,P.Cradle.AXIS),"Instrument seated before first action")
	deck.origin=Vector3(.0,5.926,.192)
	deck.size=22.74
	deck.pitch=62.31 if id in ["whorl","reef","beacon"] else 67.41
	deck._camera()
	deck.camera.rotation_degrees.y=5.47 if id in ["glow","level","halo","reef","beacon"] else -6.8
	deck.camera.position=deck.origin+deck.camera.basis.z*68.
	await _snap(id)
	print("Plate ",id,"  ms ",Time.get_ticks_msec()-started,"  path ",target)
	if service:
		deck.step(.0,true)
		await _snap(id+"-test")
		for i in 3:_act("run",i,C.Kit.input(id,i))
		_act("plug",-1,1)
		await _snap(id+"-back")
		for i in C.lock_count(id):_act("turn",i,1)
		_act("case",-1,1)
		await _snap(id+"-inside")
		for i in 3:
			deck.view(i)
			deck.step(.0,true)
			_act("scan",i,C.Kit.pole(id,state.roll,i))
			if i==1:await _snap(id+"-reader")
			deck.view(-1)
			deck.step(.0,true)
		_act("select",-1,C.Kit.faults(id,state.roll))
		_act("sign")
		for i in 3:
			_act("lift",i)
			await _snap(id+"-"+C.Kit.repair(id,i))
			_act("seat",i)
	root.remove_child(deck)
	deck.free()
	await process_frame

func _all():
	root.add_child(ui)
	var begin:=Time.get_ticks_msec()
	for tier in range(1,5):
		var ids:=C.models(tier)
		if tier==4:ids.append("beacon")
		for id in ids:
			if selected.size() and id not in selected:continue
			await _item(id)
	ui.free()
	expect(checks>0,"At least one matching portrait")
	print("SPECIALIST PLATES  ",JSON.stringify({"ms":Time.get_ticks_msec()-begin,"checks":checks,"images":count,"errors":errors,"size":str(root.size)}))
	if not errors:print("PASS specialist scene")
	quit(1 if errors else 0)

