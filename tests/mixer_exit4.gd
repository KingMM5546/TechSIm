extends RefCounted
## A fixed-rate fixture can advance four game frames in less than one
## hardware mix. Give the last playback buffers the same real time to
## retire as a normal quit. Leave the SceneTree alive for the next fixture.
static func finish_scene(game):
	var tree:SceneTree=game.get_tree()
	game.set_process(false)
	game.cues.shutdown()
	var until:=Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<until:
		OS.delay_msec(8)
		await tree.process_frame
	game.free()
