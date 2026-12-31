extends "res://tests/counter4.gd"
## Synthetic queue contents test typography. The queue changes only in
## memory and is restored without triggering an acceptance or persistence.
const Street=preload("res://campaign/streets.gd")
var limits:={}
var faults:=PackedStringArray()

func measure(section:String,k:String,v:int):
	await frames(3)
	var ui=game.ui
	var h:float=ui.body.get_combined_minimum_size().y
	var area:Rect2=ui.board.get_global_rect()
	var issue:="%s %s/%d h %.0f"%[section,k,v,h]
	if not limits.has(section) or limits[section][0]<h:limits[section]=[h,issue]
	highest=maxf(highest,h)
	if h>600. or ui.scroll.get_v_scroll_bar().visible:faults.append(issue+" vertical overflow")
	if not inside_modal():faults.append(issue+" focus left modal")
	if not Rect2(0,0,1280,720).encloses(area):faults.append(issue+" board outside viewport")
	for label in ui.body.find_children("*","Label",true,false):
		if not area.grow(1.).encloses(label.get_global_rect()):faults.append(issue+" outside panel "+label.text)
	for action in ui.body.find_children("*","Button",true,false):
		if not fits(action):faults.append(issue+" button "+action.text)
	checks+=1

# Exercise the longest real offer independently of the run’s first
# festival. Every model can be sponsored on at least one calendar.
func qualifying_seed(key:String)->int:
	var trial:={"day":1,"seed_value":0,"career":{}}
	for seed_number in range(1,201):
		trial.seed_value=seed_number
		if Street.pledge(trial,{"kind":key,"group":2}):return seed_number
	return 0

func run():
	folder="res://build/four/counter/matrix/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(9)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"isolated viewport")
	shop.save_path=folder+"base.save"
	game.start(true)
	game.cues.muted=true
	game.apply_preferences()
	await frames(5)
	if game.mode=="intro":await key(KEY_ESCAPE)
	d=game.d
	good(shop.open())
	good(shop.tick(120.))
	var original:Dictionary=d.duplicate(true)
	var rows:Array=shop.waiting()
	expect(rows.size()==5,"full queue of five")
	var pair:Dictionary=d.visits[1].duplicate(true)
	var single:Dictionary=d.visits[0].duplicate(true)
	single.group=2
	single.name="Eli"
	d.skill.visits.Eli=1 # longest greeting
	for key in Catalog.MODEL:
		d.seed_value=qualifying_seed(key)
		expect(d.seed_value>0,"sponsored date for "+key)
		for variant in [0,1,2,7]:
			var item:Dictionary=pair.duplicate(true)
			item.kind=key
			item.variant=variant
			item.same=false
			item.extra.same=false
			item.extra.kind=key
			item.extra.variant=variant
			d.visits[0]=item
			game.counter.intake(true)
			await measure("pair",key,variant)
			item=single.duplicate(true)
			item.kind=key
			item.variant=variant
			d.visits[0]=item
			game.counter.intake(true)
			await measure("single",key,variant)
			for ticket in shop.waiting():
				ticket.kind=key
				ticket.variant=variant
				ticket.name="Diego"
				ticket.same=false
				ticket.group=2
			game.counter.review_waiting()
			await measure("five",key,variant)
	d.seed_value=original.seed_value
	d.visits=original.visits
	d.skill=original.skill
	expect(d==original and Journal.valid(d),"no change outside synthetic queue")
	print("Heights ",limits)
	print("Layout problems ",faults)
	expect(faults.is_empty(),"queue overflows "+str(faults))
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS ",checks," synthetic content combinations, body ",highest," / 600")
	quit(0)
