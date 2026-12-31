extends "res://tests/teardown.gd"
## Photograph the service jig on both sides through the same player input
## routes as a real repair. Keep timing and poses identical across revisions.
var destination:=""
var pictures:=0

func record(side:String):
	if errors:return
	var b=game.bench
	expect(b.parts and Deep.lifted(b.r)==(side=="reverse"),"correct side")
	b.pointer.visible=false
	for j in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	expect(image.save_jpg(destination+side+"-"+b.kind()+".jpg",.966)==OK,"readback")
	print("JIG ",side," ",b.kind()," ",image.get_size()," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," draws")
	pictures+=1

func run():
	var flags:=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or "--fixture" not in flags or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var revision:="ServiceJig"
	var include:=""
	for flag in flags:
		if flag.begins_with("--revision="):revision=flag.trim_prefix("--revision=").validate_filename()
		if flag.begins_with("--items="):include=flag.trim_prefix("--items=")
	if not revision.is_valid_identifier():
		quit(2)
		return
	destination="res://build/four/art/"+revision+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	await process_frame
	for kind in Catalog.MODEL:
		if include and not kind in include.split(","):continue
		setup(kind,6,true)
		open()
		if errors:break
		var b=game.bench
		key(KEY_V)
		if b.tool!="hand":key(KEY_SPACE)
		await record("parts")
		if not b.wide:
			await Helper.use(self,"plug","tweezers")
			for id in ["battery","motor_l","motor_r"]:await Helper.use(self,id,"hand")
		await Helper.clear_front(self)
		await Helper.use(self,"td_wire","tweezers")
		await Helper._studs(self,"td_main")
		await record("cleared")
		await Helper.use(self,"td_main","hand")
		await record("reverse")
		b.free()
		if errors:break
	for i in 3:await process_frame
	expect(pictures>0,"nonempty set")
	print("FAIL" if errors else "PASS"," service jig ",pictures," images ",checks," checks ",errors," errors ",destination)
	quit(1 if errors else 0)

