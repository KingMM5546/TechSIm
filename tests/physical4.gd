extends "res://tests/teardown.gd"
## Exercise the same V/H/Enter and pointer routes as a player, including
## layer changes, blocked refits, interrupted work, and reverse-side access.
const Notes=preload("res://bench/part_notes.gd")
var actions:=0
var blocked:=0
var shots:=0
var folder:=""
var answered:=-1
var committed:=-1
var supplies:=0

func turn(id:String):
	var b=game.bench
	if not b.assist or b.powered:
		super.turn(id)
		return
	# With Assist enabled a manual driver takes one click per half-turn.
	for i in 2:click(target(id))

func shot(name:String):
	if not folder or errors:return
	var b=game.bench
	b.pointer.visible=false
	for i in 3:await RenderingServer.frame_post_draw
	var path:String=folder+b.kind()+"-"+name+".jpg"
	expect(root.get_texture().get_image().save_jpg(path,.96)==OK,"captured "+name)
	b.pointer.visible=true
	shots+=1

func seen():
	var b=game.bench
	var r:Dictionary=b.r
	var choices:=Notes.controls(r)
	var fitted=b.jig.fitted
	var back:=Deep.lifted(r)
	expect(b.parts and r.stage=="inside","inside physical tray")
	for id in ["td_link","td_card","td_edge","td_gate"]:
		expect((id in choices)==back and b.target_at(id).is_finite()==back,"access from the correct side "+id)
	if back:
		expect(not b.target_at("td_wire").is_finite(),"no loom through the board")
		for id in ["td_link","td_card"]:
			var node:Node3D=b.model.models[id]
			var detached:=Deep.is_out(r,id)
			expect(b.model.models.td_main.is_ancestor_of(node)!=detached,"actual mounting "+id)
			expect(b.jig.inspection(id)==(node if detached else b.model.models.td_main),"inspection in context "+id)
	else:
		expect(fitted.assembly.is_ancestor_of(b.model.models.td_main),"PCB stays in case")
		expect(b.jig.inspection("td_main")==fitted.assembly,"no free board cutaway")
		expect(not Deep.probe(r,"td_edge"),"no underside spot measurement")
		for stud in Deep.studs(r,"td_main"):
			if Deep.covered_stud(r,stud):
				var old:=r.duplicate(true)
				expect(not b.target_at(stud).is_finite() and not b.model.models.has(stud),"covered screw "+stud)
				expect(not Deep.action(r,stud,"driver",false,true,"",180.,{})[0] and r==old,"no turning through a card")
				blocked+=1
		expect(b.jig.inspection("td_wire")== (b.model.models.td_wire if Deep.is_out(r,"td_wire") else b.jig.connector),"plug still connected to fixture")
	for id in fitted.parts:
		if id=="td_main":continue
		var node:Node3D=fitted.parts[id]
		var detached:bool=fitted.out(id)
		expect(fitted.assembly.is_ancestor_of(node)!=detached,"only removed geometry separated "+id)
		var accessible:bool=id in choices
		expect(b.model.models.has(id)==accessible,"registered only when accessible "+id)
		expect(b.target_at(id).is_finite()==accessible,"click only when accessible "+id)
		if accessible:
			expect(b.jig.inspection(id)==(node if detached else fitted.assembly),"correct inspection "+id)
			var caption:=Notes.title(r,id)
			if detached and (caption.begins_with("Left ") or caption.begins_with("Right ")):
				var center:Vector3=b.jig.last_layout[id]*fitted.Pieces.bounds(node).get_center()
				var x:float=b.jig.root.to_local(center).x
				expect(x< -10. if caption.begins_with("Left ") else x>10.,"matched return well "+caption)
			if detached and b.kind()=="pc":
				var extent:Vector3=fitted.Pieces.bounds(node).size
				if id=="td_aux5":expect(extent.x<5.5 and extent.z<5.5,"CPU lifts clear of its fixed socket")
				if id in ["td_aux1","td_aux2"]:expect(extent.x<.71,"memory clips remain on board")
				if id=="td_aux7":expect(extent.y<9.,"roof flanges stay in the tower")
			if detached and b.kind()=="console" and id=="td_aux0":
				expect(fitted.Pieces.bounds(node).position.x>2.5,"fan socket stays on board")
		else:
			var prior:=r.duplicate(true)
			expect(not Deep.probe(r,id),"no probes under cover "+id)
			expect(b.jig.inspection(id)==null,"no detached inspection under cover "+id)
			var upper:=Deep.covering(r,id)
			var position:Vector2=b.target_at("under_"+upper)
			expect(position.is_finite(),"accessible obstruction explanation "+id)
			if position.is_finite():
				click(position)
				expect(last.contains(Deep.part_label(r,upper)) and prior==r,"named obstruction "+upper)
			expect(not Deep.action(r,id,"hand",false,true,"",180.,{},0.,true)[0],"cannot force through a layer "+id)
			for stud in Deep.studs(r,id):
				expect(not b.target_at(stud).is_finite(),"hidden retainer "+stud)
				expect(not Deep.action(r,stud,"driver",false,true,"",180.,{})[0],"no buried screw "+stud)
			expect(r==prior,"hidden layer input has no cost or effect")
			blocked+=1

func wrong_order(id:String):
	var b=game.bench
	if b.tool!="hand":key(KEY_SPACE)
	var start:Dictionary=b.r.duplicate(true)
	var changes:=drives
	click(target(id))
	expect(start==b.r and drives==changes and last.length()>12,"action blocked with feedback "+id)
	blocked+=1

func keyboard_path(kind:String,v:int):
	tech=true
	setup(kind,v,v%2==0)
	open()
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	b.feedback.connect(func(_msg,_ok):answered=Engine.get_process_frames())
	b.changed.connect(func():committed=Engine.get_process_frames())
	key(KEY_SPACE)
	key(KEY_V)
	context="fresh physical mat"
	seen()
	if errors:return
	if v==6:
		await shot("01-seated")
		if b.wide:
			await Helper.use(self,"td_wire","tweezers")
			for stud in Deep.studs(r,"td_main"):
				if not Deep.covered_stud(r,stud):await Helper.use(self,stud,"driver")
			wrong_order("td_main")
			expect(not Deep.lifted(r) and not r.teardown.damage,"attached modules prevent board lift")
			for stud in Deep.studs(r,"td_main"):
				if not Deep.covered_stud(r,stud):await Helper.use(self,stud,"driver")
		var old:=r.duplicate(true)
		# Earlier tickets could resume on side B before a module was
		# detached. Preserve that ticket and a legal route back to A.
		if b.wide:
			for key_id in Deep.studs(old,"td_main"):old.teardown.studs[key_id]=0
			old.teardown.out.append("td_main")
			expect(Deep.valid(old),"old B-side ticket resumes")
			expect(Deep.action(old,"td_main","hand",false,true,"",180.,{})[0] and Deep.valid(old),"old ticket can return")
	if errors:return
	key(KEY_H)
	expect(b.lesson.showing(b),"explicit hint before enabling Assist")
	b.assist=true
	var first:=true
	var rear:=false
	var back_to_front:=false
	var carrier:=false
	for turn_number in 210:
		if errors:return
		var id:String=b.Lesson.goal(b)
		context="Assist "+id+" at "+str(turn_number)
		if not b.parts and id=="cover":break
		expect(id!="" and b.guide().length()>2,"legal guidance")
		if errors:return
		if id=="td_main" and not Deep.lifted(r) and not rear:
			await shot("03-cleared")
		if id=="td_main" and Deep.lifted(r) and kind=="pc" and not carrier:
			await Helper._studs(self,Deep.CARRIER)
			await Helper.use(self,Deep.CARRIER,"hand")
			expect(Deep.is_out(r,Deep.CARRIER),"carrier lifted after PCB")
			seen()
			wrong_order("td_main")
			_resume()
			await shot("06-carrier")
			carrier=true
			continue
		var required:String=b.Lesson.needed(b)
		if id!="parts" and b.tool!=required:
			if required in Catalog.ITEMS:
				# The shop's supplies overlay isn't present in this isolated
				# Bench. Select stock through the same command as that menu.
				b.equip(required)
				supplies+=1
			else:
				expect(required in b.Lesson.TOOL_KEYS,"selectable tool "+required)
				if errors:return
				key(b.Lesson.TOOL_KEYS[required])
		if id!="parts":
			if not b.target_at(id).is_finite():key(KEY_T if b.view=="device" else KEY_X)
			expect(b.target_at(id).is_finite(),"guide points to reachable part")
			if Deep.handles(id):expect(id in Deep.visible_ids(r),"exposed physical action")
		if errors:return
		var previous:=r.duplicate(true)
		var changed:=drives
		answered=-1
		committed=-1
		var frame:=Engine.get_process_frames()
		key(KEY_ENTER)
		expect(answered==frame,"same input tick feedback")
		if id in ["parts","td_clean"]:
			expect(previous==r and changed==drives,"navigation or tool only")
			continue
		expect(committed==frame and drives==changed+1 and previous!=r,"one committed change in the input tick")
		actions+=1
		if v==0 and b.wide and not Fit.done(r) and r.step==1:
			key(KEY_V)
			expect(not b.parts,"in-progress service stays on actual device")
		if b.parts and Deep.closed(r):await shot("08-refitted")
		if not b.parts or Deep.is_stud(id):continue
		if id in Deep.modules(r) or id in ["battery","motor_l","motor_r"]:
			if first:
				await shot("02-first-removed")
				first=false
			seen()
			if Deep.is_out(r,id) and Deep.covering(r,id)=="":
				for blocker in Deep.removal_order(r,id):
					if blocker!=id and Deep.is_out(r,blocker):wrong_order(blocker)
		elif id=="td_main":
			seen()
			if Deep.lifted(r):
				rear=true
				_resume()
				await shot("04-reverse")
			else:
				back_to_front=true
				wrong_order("motor_l" if not b.wide else Deep.refit_order(r)[0])
				await shot("07-pcb-returned")
		elif id=="td_card" and Deep.is_out(r,"td_card"):
			seen()
			await shot("05-card-released")
		elif id in ["td_new_card","td_new_link"]:seen()
	if errors:return
	expect(not b.parts and Deep.closed(r),"keyboard exits with no loose hardware")
	expect(rear==back_to_front and rear==(v in [1,3,4,5,6]),"B only on board work")
	expect(Deep.resolved(r) and Deep.cost(r)==Deep.kit_cost(v),"verified route without hidden spending")
	if not errors:keyboard_finish()

func keyboard_finish():
	var b=game.bench
	context="keyboard reassembly"
	if not b.wide:key(KEY_T)
	if b.tool!="hand":key(KEY_SPACE)
	key(KEY_ENTER)
	expect(b.r.stage=="tighten","keyboard closes the cover")
	if errors:return
	key(KEY_1)
	for i in 16:
		if b.r.stage!="tighten":break
		var id:String=b.Lesson.goal(b)
		expect(b.target_at(id).is_finite(),"reach "+id)
		key(KEY_ENTER)
	expect(b.r.stage=="test","keyboard fastened the case")
	if errors:return
	key(KEY_G)
	expect(b.connect_tester(),"reconnect")
	if b.wide:expect(b.verify("isolate"),"restore feed")
	for id in Diagnosis.requirements(b.r):expect(b.observe(id),"retest "+id)
	expect(b.complete(),"final verification")

func run():
	var flags:=OS.get_cmdline_user_args()
	if "--fixture" not in flags:
		quit(2)
		return
	root.size=Vector2i(1280,720)
	var devices:Array=Catalog.MODEL.keys()
	var variants:=[6,7]
	if "--all" in flags:variants=[0,1,2,3,4,5,6,7]
	if "--review" in flags:devices=["pc","pad","tv","mini","player","tablet"]
	if "--capture" in flags and DisplayServer.get_name()!="headless":
		devices=["pc","pad","tablet","mini"]
		variants=[6]
		folder="res://build/four/art/PhysicalSteps/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await process_frame
	for device in devices:
		for v in variants:
			await keyboard_path(device,v)
			if errors:break
			count+=1
			game.bench.free()
			await process_frame
		if errors:break
		print("Mounted ",device," routes=",count," actions=",actions," negatives=",blocked)
	print("PHYSICAL routes=",count," checks=",checks," actions=",actions," supply selections=",supplies," negative controls=",blocked," captures=",shots," errors=",errors)
	if is_instance_valid(game.bench):game.bench.free()
	quit(1 if errors else 0)
