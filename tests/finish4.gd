extends "res://tests/seam4.gd"
## Matched lighting and material checks in the actual viewport, at working
## distance, in orbit, under magnification and at both parts drawers.
var art_dir:=""
var focus:=""
var selected:=[]
var detailed:=false
var views:=0
var sets:=0

func frame_art(mode:String):
	if selected and mode not in selected:return
	await frames(3)
	var bitmap:=root.get_texture().get_image()
	var outfile:=art_dir+mode+"-"+label
	var ok:=bitmap.save_png(outfile+".png") if detailed else bitmap.save_jpg(outfile+".jpg",.966)
	expect(ok==OK,"readback "+mode)
	var low:=1.
	var high:=0.
	for i in range(10,bitmap.get_width(),37):
		for j in range(10,bitmap.get_height(),33):
			var g:=bitmap.get_pixel(i,j).get_luminance()
			low=minf(low,g)
			high=maxf(high,g)
	expect(high-low>.25,"visible content "+mode)
	var calls:=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives:=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print("ART ",label," ",mode," ",bitmap.get_size()," ",int(calls)," ",int(primitives)," ",snappedf(b.camera.size,.01)," cm")
	views+=1

func survey(kind:String):
	make(kind,true)
	b.pointer.visible=false
	await frame_art("back")
	b.spin=.32
	b.tilt=.315
	b.zoom=1.09
	b.pose()
	await frame_art("rear")
	b.reset_pose()
	b.pose()
	if kind=="pad" or kind=="laptop":
		b.switch("table",false)
		await frame_art("table")
		for i in 2:
			b.drawer=i
			b.switch("drawer",false)
			await frame_art("bin"+str(i))
		b.switch("arrange",false)
		await frame_art("layout")
	make(kind)
	expect(InputRoute.trace(b),"complete seam "+kind)
	b.equip("hand",false)
	b.pointer.visible=false
	await frame_art("open")
	b.spin=-.27
	b.tilt=.19
	b.zoom=1.17
	b.pose()
	await frame_art("turn")
	b.reset_pose()
	b.switch("scope",false)
	await frame_art("lens")
	b.switch("table",false)
	if kind=="pad" or kind=="laptop":await frame_art("whole")
	sets+=1

func run():
	var flags:=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or "--fixture" not in flags or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var revision:="sample"
	detailed="--png" in flags
	for flag in flags:
		if flag.begins_with("--revision="):revision=flag.trim_prefix("--revision=").validate_filename()
		if flag.begins_with("--items="):focus=flag.trim_prefix("--items=")
		if flag.begins_with("--angles="):selected=Array(flag.trim_prefix("--angles=").split(","))
	art_dir="res://build/four/art/"+revision+"/"
	if not revision.is_valid_identifier():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(art_dir))
	await process_frame
	for kind in ["pad"]+Fit.STEPS.keys():
		if not focus or kind in focus.split(","):await survey(kind)
	if is_instance_valid(b): b.free()
	await frames(4)
	expect(views>0,"nonempty set")
	print("FAIL" if errors else "PASS"," finish ",sets," models ",views," images ",checks," checks ",errors," errors ",art_dir)
	quit(1 if errors else 0)
