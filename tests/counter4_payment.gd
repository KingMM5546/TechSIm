extends "res://tests/payment3.gd"
## Exercise the project’s existing receipt matrix in a separate QA folder.
## Synthetic scores stress line length and fit. No career is written.
func run():
	tech=true
	folder="res://build/four/counter/bills/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.fixture and game.shop.save_path==SAVE,"isolated test mode")
	game.shop.save_path="res://build/four/counter/unused.save"
	game.shop.begin(true,game.Bench.new_layout(),28472,true)
	game.d=game.shop.data
	game.d.skill.visits.Maya=2
	game.d.skill.xp=40
	for kind in PartsList.MODULES:
		for variant in 8:
			await show_bill(kind,variant,variant!=6,true)
			if errors:return
		game.d.skill.xp=411
		await show_bill(kind,7,false,false)
		game.d.skill.xp=40
		if errors:return
	print("Receipt max body height ",max_height," / 600")
	expect(not game.shop.available(),"no fixture save")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS ",count," payment layout checks")
	quit(0)
