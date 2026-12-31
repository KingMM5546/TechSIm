extends "res://tests/live4.gd"
## Live equipment from the actual response cycle. Full testing stays in
## live4.gd. This fixture saves only the selected high-quality review frames.
var revision:="Instruments"
var start_states:=false

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--revision="):revision=flag.trim_prefix("--revision=").validate_filename()
		if flag=="--start-states":start_states=true
	if not revision.is_valid_identifier():
		quit(2)
		return
	path="res://build/four/art/"+revision+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	await super.run()

func snap(label:String):
	if not label.begins_with("done_") and not start_states:return
	var elements:=label.split("_")
	var view:=elements[2] if elements[0]=="done" else "start_"+elements[2]
	await frames(2)
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	expect(image.save_jpg(path+view+"-"+elements[1]+".jpg",.966)==OK,"live capture")
	var rig=dock.instruments.deck
	var edge:AABB=rig.footprint
	edge.position+=rig.root.position
	var gap:=minf(43.88-maxf(absf(edge.position.x),absf(edge.end.x)),minf(edge.position.z+26.108,12.739-edge.end.z))
	expect(gap>.05,"equipment clear of mat edge "+label+" "+str(gap))
	print("LIVE ART ",label," ",image.get_size()," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," draws")
	captures+=1

