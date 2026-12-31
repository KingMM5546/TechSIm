extends "res://tests/build3.gd"
## Check the editable worksheet against the live event paths and save validation.
const Evidence=preload("res://ui/evidence.gd")
const Ideas=preload("res://ui/working_notes.gd")
const TEXT:="No lights or rumble. Check both plug joints."
func write_memo(text:String):
	for i in text.length():
		var e:=InputEventKey.new()
		e.unicode=text.unicode_at(i)
		e.keycode=text[i].to_upper().unicode_at(0)
		e.physical_keycode=e.keycode
		e.pressed=true
		root.push_input(e,true)
		e.pressed=false
		root.push_input(e,true)
	await frames(4)

func _bad(ideas:Dictionary):
	var r:Dictionary=game.shop.job(1).repair.duplicate(true)
	r.casefile.ideas=ideas
	expect(not Diagnosis.valid(r),"reject malformed annotation")

func tests():
	var r:Dictionary=game.bench.r
	var was_mute:bool=game.cues.muted
	await key(KEY_J)
	await button("My notes")
	expect(game.mode=="working_notes","notebook open")
	var pad=game.notebook
	await click(pad.buttons[2].get_global_rect().get_center())
	await click(pad.buttons[1].get_global_rect().get_center())
	await click(pad.buttons[1].get_global_rect().get_center())
	await click(pad.line.get_global_rect().get_center())
	await write_memo(TEXT)
	expect(game.cues.muted==was_mute and game.mode=="working_notes","game shortcuts suppressed")
	expect(pad.line.text==TEXT,"memo exact "+pad.line.text)
	await snap("01_notes")
	await button("Save notes")
	expect(game.mode=="order" and r.casefile.has("ideas"),"saved draft")
	if errors:return
	var draft:Dictionary=r.casefile.ideas.duplicate(true)
	expect(draft.memo==TEXT and draft.tags==[0,2,1,0,0,0,0,0],"flags persist by case")
	expect(not Diagnosis.ready(r) and not r.casefile.diagnosed,"no answer given")
	check_data()
	_bad({"memo":"abcdefgh".repeat(26),"tags":draft.tags})
	_bad({"memo":"not\nvalid","tags":draft.tags})
	_bad({"memo":"short","tags":[1]})
	_bad({"memo":"ok","tags":[3,0,1,0,0,1,0,0]})
	await button("Edit notes")
	await click(pad.buttons[0].get_global_rect().get_center())
	await key(KEY_ESCAPE)
	expect(r.casefile.ideas==draft and game.mode=="order","cancel preserves memo")
	await button("Return to bench")
	await Meter.press(self,"connect")
	await Meter.test(self,"supply")
	await Meter.test(self,"visual")
	await Meter.press(self,"report")
	await snap("02_report")
	await Meter.press(self,"fault0")
	await Meter.press(self,"submit")
	await frames(5)
	if game.mode=="lesson":await button("Back to the repair")
	expect(r.casefile.diagnosed and not r.casefile.mistakes,"labels have no scoring side effect")
	await key(KEY_J)
	await button("Edit notes")
	await frames(17)
	await snap("03_reading")
	expect(pad.line.text==TEXT and pad.choice[1]==2,"reopen same ticket")
	await button("Cancel")
	await button("Return to bench")
	await leave_bench()
	await interact("shelf")
	await button("02")
	expect(not game.shop.job(2).repair.casefile.has("ideas"),"separate bay")
	game.life.interact("local:pencil")
	await frames(5)
	expect(game.mode=="working_notes" and pad.serial==game.shop.job(2).serial,"physical pencil")
	await click(pad.line.get_global_rect().get_center())
	await write_memo("wheel")
	await key(KEY_ENTER)
	expect(game.mode=="walk" and game.shop.job(2).repair.casefile.ideas.memo=="wheel","write on floor")
	expect(game.shop.job(1).repair.casefile.ideas==draft,"first ticket intact")
	check_data()

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	folder="res://build/three/notebook/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await tests()
	if not errors:await finish()
