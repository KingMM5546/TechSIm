extends "res://tests/keymap4.gd"
## Prompt and input must refer to the same physical key after swaps.
const Rules=preload("res://bench/repair.gd")

func run():
	tech=true
	smoke=true
	await intro()
	if errors:return
	set_test_keys({})
	await diagnose("bindings")
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	await key(KEY_X)
	await key(KEY_1)
	for i in 4:await turn("screw"+str(i))
	await key(KEY_2)
	await follow_seam()
	await frames(15)
	expect(r.stage=="inside","accessible controller")
	var saved:Dictionary=r.duplicate(true)
	folder="res://build/four/hints"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	set_test_keys({KEY_3:KEY_P,KEY_2:KEY_1,KEY_A:KEY_RIGHT,KEY_U:KEY_DOWN,KEY_SPACE:KEY_Z})
	await key(KEY_Z)
	await click(target("plug"))
	await snap("plug_prompt")
	print("PROMPT ",game.ui.result.text)
	expect("(P)" in game.ui.result.text and not "(3)" in game.ui.result.text,"remapped tweezers")
	await key(KEY_3)
	expect(b.tool=="hand","old shortcut released")
	await key(KEY_P)
	expect(b.tool=="tweezers","new key takes tool")
	await click(target("lead"))
	expect("(1)" in game.ui.result.text,"swapped pick")
	await key(KEY_1)
	expect(b.tool=="pick","follow pick hint")
	await click(target("motor_l"))
	expect("Press Z" in game.ui.result.text,"remapped empty hand "+game.ui.result.text)
	expect(not r.connected and not r.removed,"no unintended repair")
	for code in [KEY_P,KEY_DOWN,KEY_1,KEY_SPACE,KEY_4]:
		var map:={}
		expect(Keys.assign(map,KEY_3,code).is_empty(),"register swap")
		var cue:String=Rules.apply(saved,"plug","hand",true,false,"",0.,-1,map)[1]
		expect("("+Keys.label(map,KEY_3)+")" in cue,"bound key "+cue)
		var wide:=Fit.fresh("console")
		wide.stage="loosen"
		wide.turns=[0,0,0,0]
		var result:=Fit.apply(wide,"rear","hand",true,false,"",0.,-1,{},0.,Callable(),{KEY_2:code})
		expect(not result[0] and "("+Keys.label({KEY_2:code},KEY_2)+")" in result[1],"wide housing hint "+str(result))
	set_test_keys({})
	if not errors:await finish()
