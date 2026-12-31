extends "res://tests/assignment3.gd"
## Operate and re-open the live two-fault ticket, with the actual narrator.
## Keep output separate from reference frames left by earlier playtests.

func snap(label:String):
	if errors:return
	folder="res://build/four/advanced/ticket"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if label!="41_station":
		var wanted:=capture
		capture=wanted and label in ["42_resume","43_probe","44_soldered"]
		await super(label)
		capture=wanted
		return
	var narration=game.guide_voice
	var old_subtitles:bool=game.subtitles
	game.subtitles=true
	for n in 260:
		if not game.cues.speaker.playing:break
		await frames(1)
	await key(KEY_F3)
	expect(narration.visible and narration.last=="micro","manual station narration")
	expect(Rect2(238,96,444,90).encloses(narration._region),"caption avoids pad labels and header")
	await super(label)
	await key(KEY_T)
	await super("41_tips")
	expect(game.bond.panel.tips and not narration.visible,"Tips never overlap a previous caption")
	await key(KEY_ESCAPE)
	expect(game.mode=="micro" and not game.bond.panel.tips,"Escape closes Tips, keeping ticket open")
	await key(KEY_F3)
	expect(narration.visible and narration.last=="micro","narrator replay after Tips")
	game.subtitles=old_subtitles
