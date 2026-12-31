extends "res://tests/teardown.gd"
## Check every mesh owner on the open mat and after the board comes out.
const Model=preload("res://ui/part_model.gd")
const Notes=preload("res://bench/part_notes.gd")
const Guide=preload("res://ui/part_exam.gd")
const Ui=preload("res://ui/interface.gd")
const SeatLesson=preload("res://ui/study.gd")
var n:=0
var modules:=0
var coverage:={}
var review:="res://build/three/exam_models/"

func inspected(kind:String,id:String):
	if not id.begins_with("td_aux") and id not in ["battery","motor_l","motor_r"]:return
	coverage[kind+"."+id]=true
	modules=coverage.size()

func examine(reverse:bool):
	var b=game.bench
	var k:String=b.kind()
	var r:Dictionary=b.r
	if not b.parts:key(KEY_V)
	var ids:=Notes.controls(r)
	var guide=Guide.new()
	guide.attach(game)
	var ui=game.ui
	ui.page("Technical review","Inside "+Catalog.MODEL[k],-1,540)
	var v:=Model.new()
	v.setup(game)
	var hold:=r.duplicate(true)
	for index in ids.size():
		var id:String=ids[index]
		context=k+"/"+id
		var part=guide.source(id)
		expect(is_instance_valid(part),"physical part")
		if errors:return
		guide.id=id
		var copy:=Notes.description(r,id)
		expect(copy.length()>40,"context")
		var pos:Transform3D=part.global_transform
		v.read_model(id,part,Notes.title(r,id),guide.describe(r),index,ids.size())
		expect(v.pieces>0 and v.bounds3.has_surface(),"visible mesh")
		expect(v.camera.size>1. and v.camera.size<50.,"object fitted")
		expect(v.product.get_minimum_size().x<458.,"model name fits")
		expect(v.status.get_minimum_size().x<578.,"state line fits")
		expect(part.global_transform==pos,"no repositioning")
		inspected(k,id)
		n+=1
		if capture and (id=="td_main" or k=="pc" or id=="td_aux0"):
			await process_frame
			await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			pic.save_png(review+k+("_b_" if reverse else "_out_" if Deep.is_out(r,id) or id in r.removed else "_a_")+id+".png")
		if errors:return
	expect(r==hold,"inspection is read-only")
	ui.clear()
	await process_frame

func capture_teardown(side:String):
	if side=="reverse":await examine(true)

func inspect_removed():
	await examine(false)

func reference_seat(kind:String):
	# A reference can compare a covered seat without changing the player's
	# repair, adding a probe observation or exposing that part on the mat.
	var before:Dictionary=game.bench.r.duplicate(true)
	game.ui.page("Seat comparison",Catalog.MODEL[kind],-1,540)
	var sheet:=SeatLesson.new()
	sheet.setup(game,false,kind,7)
	expect(sheet.seat_readout=="2.64 Ω" and not sheet.part_name.is_empty(),"faulty reference "+kind)
	sheet.healthy=true
	sheet.refresh()
	expect(sheet.seat_readout=="0.14 Ω" and before==game.bench.r,"isolated comparison "+kind)
	game.ui.clear()

func run():
	if "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	capture="--capture" in OS.get_cmdline_user_args()
	game.ui=Ui.new()
	game.reduced=true
	root.add_child(game.ui)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(review))
	await process_frame
	for k in Catalog.MODEL:
		setup(k,6,true)
		open()
		if not errors:reference_seat(k)
		if not errors:await examine(false)
		if not errors:await Helper.restore(self)
		if not errors:finish()
		if errors:break
		game.bench.free()
		await process_frame
	if not errors:expect(modules==71,"all modules")
	print("Inspected ",n," physical projections, ",modules," independent modules")
	if is_instance_valid(game.bench):game.bench.free()
	game.ui.free()
	await process_frame
	print("Model checks ",checks," errors ",errors)
	quit(1 if errors else 0)
