extends "res://tests/season3.gd"
## Local profile, campaign separation, strict persistence and recovery. The
## production --fixture profile never touches disk. Only this adapter writes
## its private test records, under the evidence folder.
const Badges=preload("res://shop/achievements.gd")
const Merit=preload("res://shop/merits.gd")
const ROOT="res://build/four/economy/"
var folder:=""
var profile:String
var notices:=[]
var expected:={}
var unlock_date:=""
var elapsed:=[]
var profiles:=0

class QAStore extends "res://shop/achievements.gd":
	var target:=""
	var blocked:=false
	func _location(_fixture:bool)->String:
		assert(OS.get_cmdline_user_args().has("--fixture") and target.begins_with("res://build/four/economy/") and ".." not in target)
		return target
	func _write(records:Dictionary)->String:
		return "Read only test fixture" if blocked else super._write(records)

func adapter(file:String)->QAStore:
	var temp:=QAStore.new()
	temp.target=file
	return temp

func card(id:String,account=shop.achievements)->Dictionary:
	for row in account.rows():
		if row.id==id:return row
	return {}

func change(expected_ids:Array):
	var t:=Time.get_ticks_usec()
	persist()
	elapsed.append(Time.get_ticks_usec()-t)
	var fresh:=shop.achievements.pop_unlocks()
	var ids:=[]
	for row in fresh:
		expect(row.earned and row.goal==row.progress and row.earned_at>0 and row.date.length()==10,"award time")
		expect(not row.id in notices,"duplicate toast "+row.id)
		ids.append(row.id)
		notices.append(row.id)
		if row.id=="dog":unlock_date=row.date
	expect(ids==expected_ids,"expected "+str(expected_ids)+", saw "+str(ids))
	expect(not shop.achievements.pop_unlocks(),"queue delivered once")
	expect(shop.achievements.count()==notices.size(),"count matches unique unlocks")
	for row in shop.achievements.rows():
		expect(row.progress>=expected.get(row.id,0) and row.progress<=row.goal,"monotonic "+row.id)
		expected[row.id]=row.progress

func check_catalog():
	var a=shop.achievements
	expect(a.count()==0 and a.rows().size()==50,"fresh title has all 50 badges")
	expect(a.categories().size()==5,"five collections")
	var groups:={}
	var labels:={}
	var ids:={}
	var descriptions:={}
	for row in a.rows():
		var id:String=row.id
		expect(not row.id in ids and not row.name in labels and not row.description in descriptions,"unique "+id)
		expect(row.name and row.description and row.goal>0 and row.icon and row.category in a.categories(),"clear metadata "+id)
		expect(not row.progress and not row.earned and not row.earned_at and not row.date,"unearned "+id)
		groups[row.category]=groups.get(row.category,0)+1
		labels[row.name]=true
		descriptions[row.description]=true
		ids[id]=true
		row.name="Mutated"
		row.progress=222
	for category in a.categories():expect(groups.get(category)==10,"ten in "+category)
	expect(a.rows()[0].name!="Mutated" and a.rows()[0].progress==0,"display objects never own records")

func check_activity():
	scenario="fixture isolation"
	var guard:=Season.new()
	expect(guard._fixture_collision(),"default save destination blocked")
	guard.save_path=ProjectSettings.globalize_path(Season.DEFAULT_PATH).to_upper()+".TMP"
	expect(guard._fixture_collision(),"normalized temporary destination blocked")
	expect(not shop._fixture_collision(),"private campaign destination")
	good(shop.open_achievements(false))
	expect(shop.achievements._path=="","--fixture always memory")
	expect(not shop.milestone("dog") and not shop.milestone("scope"),"no career")
	check_catalog()
	shop.achievements=adapter(profile)
	good(shop.open_achievements(true))
	check_catalog()
	good(shop.begin(true,Repair.layout(),491,true))
	d=shop.data
	change([])
	expect(not FileAccess.file_exists(profile+".bak"),"fresh title writes at most initial progress")
	expect(not shop.milestone("scope"),"no item for microscope")
	expect(not shop.milestone("radio",-1) and not shop.milestone("radio",25) and not shop.milestone("rent"),"reject counterfeit interactions")
	var fake:Dictionary=d.duplicate(true)
	fake.serial=201
	shop.data=fake
	expect(not shop.milestone("dog"),"practice excluded")
	rejected(shop.save_game())
	shop.data=d
	expect(not shop.achievements.count(),"practice has no badges")
	expect(shop.milestone("dog") and not shop.milestone("dog"),"pet once")
	shop.save_path=folder+"missing/never.save"
	rejected(shop.save_game())
	expect(shop.achievements.count()==0 and not shop.achievements.pop_unlocks(),"failed campaign save blocked profile publication")
	shop.save_path=path
	change(["dog"])
	var at:int=card("dog").earned_at
	change([])
	good(shop.load_game())
	d=shop.data
	change([])
	expect(not shop.milestone("dog"),"pet survives reload")
	expect(card("dog").earned_at==at and card("dog").date==unlock_date,"date stable across reload")
	for id in [0,1,2]:
		expect(shop.milestone("radio",id),"new track")
		expect(not shop.milestone("radio",id),"same track")
	change([])
	expect(card("radio").progress==3,"three distinct")
	good(shop.begin(false,Repair.layout(),99,true))
	d=shop.data
	expect(shop.milestone("dog") and shop.milestone("radio",23) and shop.milestone("radio",24),"restart career")
	change([])
	expect(card("dog").earned_at==at and card("radio").progress==3,"no adding unrelated careers")
	for i in range(1,4):expect(shop.milestone("radio",i),"five tracks in one career")
	change(["radio"])
	for n in W.Home.PLANTS:good(W.Home.water(d.home,n,1))
	good(W.Home.sip(d.home))
	good(W.Home.brew(d.home))
	d.skill.postcard={"who":"Kit","index":0}
	change(["brew","plants","pin"])
	d.skill.postcard.clear()
	change([])
	expect(shop.milestone("photo"),"save image event")
	shop.achievements.blocked=true
	good(shop.save_game())
	expect(shop.achievements.error and not card("photo").earned,"failed profile save does not roll back career")
	var other:=Season.new()
	other.save_path=path
	good(other.load_game())
	expect(other.data.skill.merits.flags.photo,"campaign committed despite profile error")
	shop.achievements.blocked=false
	good(shop.begin(true,Repair.layout(),8091,true))
	d=shop.data
	change(["photo"])
	expect(not shop.achievements.error and card("photo").earned,"failed transaction retried after new run")
	var mirror:=adapter(profile)
	good(mirror.open(true))
	expect(mirror.rows()==shop.achievements.rows() and not mirror.pop_unlocks() and not mirror.recovered,"cold title reload")
	profiles+=1
	print("Title + save lifecycle exercised. Awards ",notices," date ",unlock_date)

func raw(file:String,value:Variant):
	var f:=FileAccess.open(file,FileAccess.WRITE)
	expect(f and f.store_var(value),"write private profile snapshot")
	f.close()

func corrupt():
	scenario="campaign corruption"
	var baseline:Dictionary=d.duplicate(true)
	expect(shop.milestone("radio",5),"radio")
	var bad:Dictionary=d.duplicate(true)
	bad.skill.merits.flags.unknown=true
	expect(not Journal.valid(bad),"unknown flag")
	bad=d.duplicate(true)
	bad.skill.merits.tracks[25]=true
	expect(not Journal.valid(bad),"outside track list")
	bad=d.duplicate(true)
	bad.skill.merits.best=33
	expect(not Journal.valid(bad),"counterfeit streak")
	bad=d.duplicate(true)
	bad.skill.merits.waiting=[1]
	expect(not Journal.valid(bad),"missing sibling")
	shop.data=baseline
	d=baseline
	change([])
	scenario="profile corruption"
	var good_copy:=Badges._read(profile)
	expect(good_copy.records.size()>5,"real snapshot")
	var recover_path:=folder+"recover.save"
	raw(recover_path,{"bad":true})
	raw(recover_path+".bak",good_copy)
	var temp:=adapter(recover_path)
	good(temp.open(true))
	expect(temp.recovered and temp.rows()==shop.achievements.rows() and not temp.pop_unlocks(),"backup recovered")
	var extra:Dictionary=good_copy.duplicate(true)
	extra.records["scope"]=[1,1710000000,60]
	extra.records.dog=[1,1710000001,-480]
	extra.records["own"]=[2,0,0]
	raw(recover_path+".tmp",extra)
	good(temp.open(true))
	if temp.count()!=shop.achievements.count()+1:print("Interrupted snapshot ",extra," parsed ",Badges._read(recover_path+".tmp")," loaded ",temp._records)
	expect(temp.count()==shop.achievements.count()+1 and card("own",temp).progress==2 and temp.recovered,"greatest valid progress after interruption")
	expect(card("dog",temp).earned_at==1710000001 and card("dog",temp).date=="2024-03-09","earliest local date")
	expect(not temp.pop_unlocks(),"recovery does not re-celebrate")
	# Keep the recovered .tmp intact even when an old valid primary is
	# present and the next write runs out of space.
	raw(recover_path,good_copy)
	good(temp.open(true))
	var protected_bytes:=FileAccess.get_file_as_bytes(recover_path+".tmp")
	var pad:=ProjectSettings.globalize_path(recover_path+".next")
	expect(DirAccess.make_dir_absolute(pad)==OK,"simulate unwritable new draft")
	temp._pending["own"]=[3,0,0]
	expect(not temp.flush_pending() and temp.has_pending(),"unwritten evidence remains queued")
	expect(FileAccess.get_file_as_bytes(recover_path+".tmp")==protected_bytes,"preserve newer interrupted copy")
	expect(DirAccess.remove_absolute(pad)==OK,"restore temporary write access")
	var interrupted:=adapter(recover_path)
	good(interrupted.open(true))
	expect(card("scope",interrupted).earned and card("own",interrupted).progress==2,"latest copy survives failed retry")
	expect(temp.flush_pending() and not temp.has_pending() and not temp.error,"retry succeeds")
	good(interrupted.open(true))
	expect(card("scope",interrupted).earned and card("own",interrupted).progress==3 and not interrupted.recovered,"recovered and new progress combined")
	var all_bad:=folder+"damaged.save"
	for record in [
		{"dog":[0,0,0]},{"dog":[1,0,0]},{"dog":[2,1,0]},{"dog":[1,-1,0]},{"dog":[1,9,900]},
		{"dog":[1,1]},{"dog":"malformed"},{"dog":[true,1,0]},{"oops":[1,1,0]},
		{"level":[4,1000,0]},{"level":[4,0,42]},{"first":[1,253402300799,0]}]:
		var obj={"version":1,"records":record}
		raw(all_bad,obj)
		var guard:=adapter(all_bad)
		rejected(guard.open(true))
		expect(guard.count()==0 and guard.error and not guard.pop_unlocks(),"malformed record refused")
		guard.record_saved_career(d)
		var f:=FileAccess.open(all_bad,FileAccess.READ)
		expect(f and f.get_var(false)==obj,"do not replace damaged file")
		f.close()
		profiles+=1
	var f:=FileAccess.open(all_bad,FileAccess.WRITE)
	f.store_32(999)
	f.store_32(0)
	f.close()
	var broken:=adapter(all_bad)
	rejected(broken.open(true))
	expect(not broken.count(),"truncated record")
	print("Profile negative cases ",profiles," and validated recovery from backup and pending copies")

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	folder=ROOT+"profile-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:quit(3);return
	path=folder+"career.save"
	profile=folder+"test.save"
	shop.save_path=path
	check_activity()
	if not failed:corrupt()
	elapsed.sort()
	if elapsed:print("Synchronous validated campaign save + profile processing + mirror load, microseconds, median ",elapsed[floori(float(elapsed.size())/2)]," max ",elapsed.back()," n ",elapsed.size())
	print("Achievement lifecycle ",checks," checks, ",failed," errors")
	quit(1 if failed else 0)
