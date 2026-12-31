extends "res://tests/build3.gd"
## Stress the separate scoring and cash columns without changing the economy.
## The campaign and credit suites verify actual amounts.
const PartsList=preload("res://bench/teardown.gd")
const Fees=preload("res://shop/pricing.gd")
const Talk=preload("res://audio/dialogue.gd")
var max_height:=0.

func show_bill(k:String,v:int,hard:bool,paid:bool):
	var grant:=99 if not hard else 59
	var quoted:=12550
	var earned:=Fees.result(grant,quoted,hard)
	earned.merge({"name":"Maya","kind":k,"quote":quoted,"serial":72,"connection":16 if hard else 40,
		"reassembly":30,"care":4 if hard else 20,"verification":9,"routed":not hard,"checked":not hard,
		"led":false,"hire":600,"materials":625,"repaid":650,"mistakes":4 if hard else 0,
		"variant":v,"xp":12,"regular":true,"trained":true})
	earned.total-=earned.hire+earned.materials+earned.repaid
	if v==6 and not hard:earned.sponsor=1700
	var word:String=earned.response
	for speaker in Talk.LINES:
		for s in Talk.LINES[speaker]:
			if str(s).length()>word.length():word=str(s)
	earned.response=word
	var frozen:=earned.duplicate(true)
	game.counter.slip(earned,paid,game.walk)
	await frames(4)
	var p=game.ui.body.get_node("Payment")
	max_height=maxf(max_height,game.ui.body.get_combined_minimum_size().y)
	var issue:=k+"/"+str(v)
	expect(p.problems.is_empty(),"popup type fits "+issue+" "+str(p.problems))
	expect(game.ui.body.get_combined_minimum_size().y<=600.,"content height "+issue+" "+str(max_height))
	expect(not game.ui.scroll.get_v_scroll_bar().visible,"no hidden rows "+issue)
	expect(frozen==earned,"receipt untouched")
	var actual:=0
	for charge in p.costs:actual+=charge[1]
	expect(actual==earned.total+earned.get("sponsor",0) and actual==Fees.collected(earned),"fee rows reconcile")
	if errors:return
	if k=="pad" and (v==0 or v==6) and paid:
		await frames(18)
		await snap("grade_"+str(v))

func run():
	tech=true
	folder="res://build/three/payment/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE and not game.started,"fixture")
	game.d.tech=true
	game.d.skill.xp=40
	game.d.skill.visits.Maya=2
	for kind in PartsList.MODULES:
		for v in 8:
			await show_bill(kind,v,v!=6,true)
			if errors:return
		game.d.skill.xp=411
		await show_bill(kind,7,false,false)
		game.d.skill.xp=40
		if errors:return
	print("Receipt max body height ",max_height," / 600")
	expect(not FileAccess.file_exists(SAVE),"no save")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS ",count," payment layout checks")
	quit(0)
