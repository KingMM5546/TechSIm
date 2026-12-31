extends "res://tests/season3.gd"
## Negative controls for legacy careers, payment timing, immutable reward
## receipts and journal rotation. Uses only a private test directory.
const Rewards=preload("res://shop/rewards.gd")
const Prices=preload("res://shop/pricing.gd")
const Spot=preload("res://bench/spot.gd")
const QA=preload("res://tests/merit4_profile.gd")
var folder:=""

func solve_in_two(j:Dictionary):
	var r:Dictionary=j.repair
	good(shop.take(j.id))
	for id in ["response","visual","load","path","supply"]:
		expect(D.observe(r,id)[0],"read")
		if D.ready(r) and r.casefile.before.size()>=2:break
	expect(D.hypothesis(r,r.casefile.variant)[0],"diagnose")
	if r.stage=="isolate":expect(Service.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	good(W._process_job(r,d.stock,2))
	r.casefile.automation=false
	verify(r)
	good(shop.commit_repair())
	valid()

func migration():
	scenario="legacy career migration"
	path=folder+"legacy.save"
	start(true)
	fill()
	good(shop.accept())
	good(shop.accept(true))
	# Construct a Build 3 version-5 snapshot without Build 4 ticket markers.
	d.skill.erase("bonuses")
	for j in d.jobs:j.erase("bonus_mask")
	var older:Dictionary=d.duplicate(true)
	var f:=FileAccess.open(path,FileAccess.WRITE)
	expect(f.store_var(d),"previous store_var format")
	f.close()
	good(shop.load_game())
	d=shop.data
	expect(d==older and not d.skill.has("bonuses"),"unchanged import")
	solve_in_two(shop.job(1))
	good(shop.store_device())
	good(shop.tick(20.))
	settle()
	expect(d.cents==5575 and d.skill.xp==8 and not d.last.bonus and not shop.pop_bonuses(),"opening job stays on old terms")
	persist()
	good(shop.accept())
	expect(d.skill.bonuses.start==4 and shop.serial(4).bonus_mask==-1,"first eligible serial after import")
	while d.queue:good(shop.decline())
	solve_in_two(shop.job(2))
	var legacy:=shop.receipt(2)
	expect(legacy.bonus==0 and not legacy.bonus_paid and legacy.trained and legacy.xp==8,"no retroactive money or XP")
	good(shop.store_device())
	expect(not shop.pop_bonuses(),"legacy shelf pays no bonus")
	solve_in_two(shop.serial(4))
	var preview:=shop.receipt(shop.serial(4).id)
	expect(preview.bonus==500 and preview.trained and preview.xp==9,"new post-import contract")
	var initial:int=d.cents
	good(shop.store_device())
	expect(shop.pop_bonuses().size()==1 and d.cents==initial+500,"new eligible shelf only")
	persist()
	good(shop.tick(20.))
	settle()
	expect(d.skill.bonuses.settled==500 and d.cents==initial+500+preview.total,"pickup excludes early payment")
	persist()
	good(shop.close_day())
	good(shop.next_day())
	fill()
	settle()
	expect(d.last.serial==2 and d.last.bonus==0 and not shop.daily().bonus and shop.weekly().bonus==500,"older pickup after newer payout")
	persist()
	print("Legacy import paid tickets before and after fresh issue. No duplicate cash, XP or retroactive bonus.")

func bounded():
	scenario="scores and intake evidence"
	for late in [true,false]:
		for score in [59,60,79,80,94,95,98,99,100]:
			var p:=Prices.result(score,3500,late)
			var tip:=875 if score>=99 else 350 if score>=95 and not late else 0
			var fee:=3500 if score>=80 else 1750 if score>=60 else 0
			expect(p.tip==tip and p.fee==fee and p.total==tip+fee,"fee boundary "+str(score))
	var max_offer:=[0,0]
	var offers:=0
	for tech in [false,true]:
		for kind in Catalog.MODEL:
			for v in 8:
				for mask in range(1,32):
					var r:=Repair.fresh() if kind=="pad" else Service.fresh(kind)
					r.casefile=D.fresh(v,tech,false,42)
					r.teardown=P.fresh(kind)
					if tech and v in [3,5]:r.joint_mount=true
					for n in 5:
						if mask&(1<<n):D.observe(r,D.PROBES[n])
					if not D.ready(r):continue
					expect(D.hypothesis(r,v)[0],"solvable")
					# Pure offer tests isolate the evidence and grade inputs. The
					# physical actions are checked in the 28-day integration suite.
					r.tested=true
					r.seam_run=true
					if v==5:r.casefile.spots={"td_link":["OL","0.09"]}
					if v==6:r.casefile.spots={"td_edge":["3.80","0.16"]}
					var j:={"group":9,"repair":r}
					expect(not (Rewards._offer(j,95,false)&Rewards.REPRODUCED),"missing retest is not proof")
					r.casefile.after.response=true
					expect(not (Rewards._offer(j,95,false)&Rewards.REPRODUCED),"failed retest is not proof")
					r.casefile.after.response=false
					var offer:=Rewards._offer(j,95,false)
					expect(bool(offer&Rewards.REPRODUCED)==r.casefile.before.get("response",false),"real symptom proof")
					var cash:=Rewards.cents(offer)
					offers+=1
					max_offer[int(tech)]=maxi(max_offer[int(tech)],cash)
					expect(cash>=200 and cash<=Rewards.MAXIMUM,"bounded award")
					expect(Rewards._offer(j,94,false)==0 and Rewards._offer(j,100,true)==0,"require high grade on time")
					expect(bool(offer&Rewards.FOCUS)==(r.casefile.before.size()<=3),"short intake")
					expect(bool(offer&Rewards.PRECISE)==(tech and r.casefile.before.size()==2),"precise intake")
					expect(bool(offer&Rewards.COMPOUND)==(v in [5,6]),"compound")
					expect(bool(offer&Rewards.METER)==(v in [5,6]),"instrument proof")
					r.casefile.automation=true
					expect(not Rewards._offer(j,100,false),"no autonomous bonus")
					r.casefile.automation=false
					r.tested=false
					expect(not Rewards._offer(j,100,false),"no unfinished bonus")
					r.tested=true
					j.group=1
					expect(not Rewards._offer(j,100,false),"scripted opening remains unchanged")
	expect(max_offer==[900,1000],"reachable maximum for both modes "+str(max_offer))
	var example:=Repair.fresh()
	example.casefile=D.fresh(4,true,false,9)
	example.teardown=P.fresh("pad")
	example.casefile.spots={"td_card":["0.08","0.08"],"td_new_card":["0.63","0.63"],"td_wire":["OL","0.12"]}
	expect(not Rewards.proof(example),"spare on tray and disconnected healthy lead do not count")
	example.casefile.spots.td_card[1]="0.63"
	expect(Rewards.proof(example),"same installed point confirmed")
	print("Evidence / grade matrix ",offers," plausible intakes. Maximum bonus cents ",max_offer)

func locked():
	scenario="locked reward"
	path=folder+"bonus.save"
	start(true)
	fill()
	good(shop.decline())
	good(shop.accept())
	while d.queue:good(shop.decline())
	solve_in_two(shop.job(1))
	var j:=shop.job(1)
	var start_cash:int=d.cents
	expect(shop.receipt(1).bonus>0 and start_cash==Route.OPENING,"preview pure")
	persist()
	good(shop.store_device())
	var amount:int=d.cents-start_cash
	expect(amount==500 and shop.daily().bonus==amount and shop.weekly().bonus==amount,"credited once")
	persist()
	good(shop.load_game())
	d=shop.data
	j=shop.job(1)
	expect(not shop.pop_bonuses() and d.cents==start_cash+amount,"loading clears notification queue")
	for i in 4:
		good(shop.take(1))
		good(shop.store_device())
		expect(shop.receipt(1).bonus_paid and not shop.pop_bonuses(),"repeat shelving idempotent")
	expect(d.cents==start_cash+amount,"unchanged after four shelf repeats")
	for forged in [-1,0,3,4,5,15,31,32,34,63,64,99,"malformed",false]:
		var bad:=d.duplicate(true)
		bad.jobs[0].bonus_mask=forged
		expect(not Journal.valid(bad),"bad active marker "+str(forged))
	for field in ["start","total","settled","week_start","day_start"]:
		var bad:=d.duplicate(true)
		bad.skill.bonuses[field]+=100
		expect(not Journal.valid(bad),"bad bonus book "+field)
	var absent:=d.duplicate(true)
	absent.jobs[0].erase("bonus_mask")
	expect(not Journal.valid(absent),"removed marker")
	good(shop.close_day())
	good(shop.next_day())
	expect(not shop.daily().bonus and shop.weekly().bonus==amount,"day split")
	fill()
	settle()
	expect(d.last.bonus==amount and d.last.bonus_paid and d.skill.bonuses.settled==amount,"settled summary")
	for field in ["bonus","bonus_paid","bonus_mask","bonus_lines","bonus_note"]:
		var bad:=d.duplicate(true)
		bad.last.erase(field)
		expect(not Journal.valid(bad),"missing receipt "+field)
	persist()
	start(true)
	fill()
	good(shop.decline())
	good(shop.decline())
	good(shop.accept())
	while d.queue:good(shop.decline())
	solve_in_two(shop.job(1))
	var peak:=shop.receipt(1)
	expect(peak.bonus>0 and not peak.late,"on time before cutoff")
	good(shop.tick(Route.DAY_SECONDS-d.time))
	var after:=shop.receipt(1)
	expect(not after.bonus and after.late and after.tip==peak.tip,"late at exact boundary, perfect tip stays")
	good(shop.store_device())
	expect(d.cents==Route.OPENING and not shop.pop_bonuses(),"no late credit")
	persist()

func write_raw(filename:String,obj:Dictionary):
	var f:=FileAccess.open(filename,FileAccess.WRITE)
	expect(f.store_var(obj),"old typed serialization")
	f.close()

func rotations():
	scenario="journal integrity"
	path=folder+"rotating.save"
	start(true)
	good(shop.save_game())
	var first:Dictionary=d.duplicate(true)
	good(shop.save_game())
	expect(Journal._read(path+".bak")==first,"initial backup")
	good(shop.open())
	good(shop.tick(2.5))
	good(shop.save_game())
	var second:Dictionary=d.duplicate(true)
	expect(Journal._read(path)==second and Journal._read(path+".bak")==first,"two valid snapshots")
	for i in 4:good(shop.save_game())
	expect(Journal._read(path+".bak")==first,"redundant saves preserve last distinct backup")
	var f:=FileAccess.open(path,FileAccess.READ)
	expect(f.get_var(false)==d,"store_var reader remains compatible")
	f.close()
	var snapshot:=FileAccess.get_file_as_bytes(path)
	d.cents+=1
	rejected(shop.save_game())
	d.cents-=1
	expect(snapshot==FileAccess.get_file_as_bytes(path),"invalid live state preserves primary")
	var bad:=d.duplicate(true)
	bad.cents+=1
	write_raw(path+".bak",bad)
	good(shop.save_game())
	expect(Journal._read(path+".bak")==second,"bad backup repaired even on unchanged save")
	write_raw(path+".bak",first)
	write_raw(path,bad)
	expect(FileAccess.get_file_as_bytes(path).size()==snapshot.size(),"same length corruption")
	var rescue:=Journal.load_good(path)
	expect(rescue.recovered and rescue.data==first,"same-length corrupt primary rejected")
	good(shop.save_game())
	expect(Journal._read(path)==second and Journal._read(path+".bak")==first,"untrusted prior does not replace backup")
	good(shop.tick(3.))
	var third:=d.duplicate(true)
	write_raw(path,bad)
	write_raw(path+".tmp",third)
	rescue=Journal.load_good(path)
	expect(rescue.recovered and rescue.data==third,"valid pending rotation preferred")
	good(shop.tick(11.))
	good(shop.save_game())
	expect(Journal._read(path)==d and Journal._read(path+".bak")==third,"only good tmp protected on retry")
	var direct:=folder+"direct.save"
	good(Journal.write(direct,d))
	var before:=Journal._read(direct)
	good(shop.tick(.5))
	good(Journal.write(direct,d))
	expect(Journal._read(direct)==d and Journal._read(direct+".bak")==before,"import helper backup")
	print("Redundant checkpoints, same-size external corruption, temp promotion and legacy reader controls passed")

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	folder=QA.ROOT+"guards-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:quit(3);return
	path=folder+"risk.save"
	shop.save_path=path
	risk()
	if not failed:rotations()
	if not failed:migration()
	if not failed:locked()
	if not failed:bounded()
	if not failed and "--legacy" in OS.get_cmdline_user_args():
		path=folder+"catalog.save"
		fixtures()
		catalog()
		if not failed:season(false)
		if not failed:season(true)
	print("Guards ",checks," checks, ",failed," errors")
	quit(int(failed>0))
