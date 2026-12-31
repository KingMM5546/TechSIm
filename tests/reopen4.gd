extends "res://tests/merit4_campaign.gd"
## Revisit an already credited repair, make a physical mistake, and resume
## in a fresh Season. The first receipt is frozen, the final grade is live.

func checkpoint(label:String):
	scenario=label
	var before:=Time.get_ticks_usec()
	good(shop.save_game())
	if failed:return
	var loaded:=Season.new()
	loaded.save_path=path
	good(loaded.load_game())
	expect(loaded.data==d and not loaded.pop_bonuses(),"exact reload without new payment")
	shop=loaded
	d=shop.data
	print(label," save + load µs ",Time.get_ticks_usec()-before,"   balance ",d.cents)

func revisit():
	scenario="precise mouse repair"
	start(true)
	fill()
	good(shop.decline()) # The scripted controller is ineligible for a bonus.
	good(shop.accept())
	while d.queue:good(shop.decline())
	var j:Dictionary=d.jobs[0]
	var serial:int=j.serial
	expect(j.kind=="mouse" and j.group>1,"unguided mouse ticket")
	good(shop.take(j.id))
	measure(j)
	one_stroke(j)
	if failed:return
	verify(j.repair)
	good(shop.commit_repair())
	var before:int=d.cents
	var first:=shop.receipt(j.id)
	expect((first.bonus_mask & Awards.PRECISE)!=0 and first.score==100,"perfect two-measurement intake")
	good(shop.store_device())
	expect(shop.pop_bonuses().size()==1 and d.cents==before+first.bonus,"first shelf credit")
	var bad:=d.duplicate(true)
	D.mistake(bad.jobs[0].repair,"Bent clip")
	expect(not Journal.valid(bad),"unearned precision rejected before reopening")
	checkpoint("first shelf")
	if failed:return

	j=shop.serial(serial)
	good(shop.take(j.id))
	var b:=Bench.new()
	root.add_child(b)
	b.start(j.repair,d.layout,d.tech,d.powered,d.stock,true)
	key(KEY_U)
	good(shop.commit_repair())
	expect(j.repair.reopens==1 and not j.ready,"undo invalidates tests")
	good(W._process_job(j.repair,d.stock,0))
	key(KEY_2)
	expect(InputRoute.trace(b),"open the entire seam again")
	key(KEY_SPACE)
	b.act("parts","",0.)
	b.act("td_main","",0.)
	expect(b.force_target=="td_main" and not j.repair.casefile.mistakes,"first pull only warns")
	b.act("td_main","",0.)
	expect(j.repair.teardown.damage=="td_main" and j.repair.casefile.mistakes==1,"forced pull bends clip")
	b.free()
	good(shop.commit_repair())
	if failed:return
	checkpoint("bent clip")
	if failed:return

	j=shop.serial(serial)
	expect(j.id==d.carried and j.bonus_mask==first.bonus_mask,"same ticket and frozen receipt")
	bad=d.duplicate(true)
	bad.jobs[0].repair.casefile.guided=true
	expect(not Journal.valid(bad),"reopening cannot legitimize a guided precision bonus")
	bad=d.duplicate(true)
	bad.jobs[0].repair.casefile.rejected=[1]
	expect(not Journal.valid(bad),"a rejected intake diagnosis predates every reopening")
	expect(not Awards.precise(j.repair.casefile),"new awards still use the live mistake count")
	b=Bench.new()
	root.add_child(b)
	b.start(j.repair,d.layout,d.tech,d.powered,d.stock,true)
	expect(b.parts and b.r.teardown.damage=="td_main","resume on the damaged board")
	key(KEY_3)
	b.act("td_main","",0.)
	expect(not b.r.teardown.damage and b.r.casefile.mistakes==1,"straightening keeps mistake")
	b.free()
	good(shop.commit_repair())
	checkpoint("straightened clip")
	if failed:return

	j=shop.serial(serial)
	expect(Service.apply(j.repair,"cover","hand",true,false,"",0.,-1,d.stock)[0],"cover refitted")
	good(W._process_job(j.repair,d.stock,1))
	verify(j.repair)
	good(shop.commit_repair())
	good(shop.store_device())
	expect(d.cents==before+first.bonus and not shop.pop_bonuses(),"no duplicate shelf bonus")
	checkpoint("retested and shelved")
	if failed:return

	good(shop.close_day())
	good(shop.next_day())
	fill()
	expect(d.pickups.size()==1,"one claim the following morning")
	if failed:return
	settle() # Also rejects a duplicate pickup attempt.
	expect(d.last.serial==serial and d.last.score==91 and d.last.materials==50,"final grade and clip cost")
	expect(d.last.bonus_paid and d.last.bonus_mask==first.bonus_mask,"original bonus on final receipt")
	expect(d.skill.bonuses.total==first.bonus and d.skill.bonuses.settled==first.bonus,"settled exactly once")
	expect(d.cents==before+first.bonus+d.last.total and not shop.pop_bonuses(),"no bonus at pickup")
	checkpoint("paid")

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	var folder:=QA.ROOT+"reopen-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:quit(3);return
	path=folder+"career.save"
	revisit()
	print("Reopened repair ",checks," checks, ",failed," errors")
	quit(int(failed>0))
