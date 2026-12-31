extends "res://tests/season3.gd"
## Measure synchronous commands only, never latency at the display. The sample
## comes solely from merit4_campaign.gd after a month, never a player's files.
const QA=preload("res://tests/merit4_profile.gd")
const BADGES=preload("res://shop/achievements.gd")
const N=60
var directory:=""
var sample:={}
var full:={}
var report:={}
var tag:=""
var profile_file:=""

func batch(label:String,invoke:Callable,repeats:int=N):
	var results:=[]
	for i in repeats+3:
		var t:=Time.get_ticks_usec()
		invoke.call()
		var delay:=Time.get_ticks_usec()-t
		if i>=3:results.append(delay)
		if failed:break
	results.sort()
	if not results:return
	var p50:int=results[ceili(.5*results.size())-1]
	var p95:int=results[ceili(.95*results.size())-1]
	print(label," time (µs) n=",results.size()," median=",p50," p95=",p95," max=",results.back())
	report[label]=results

func save_now():
	good(shop.save_game())
	expect(not shop.achievements.error and not shop.achievements.pop_unlocks(),"no repeat celebration")

func changed():
	good(shop.tick(.5))
	save_now()

func load_private():
	shop=Season.new()
	shop.save_path=path
	shop.achievements=QA.QAStore.new()
	shop.achievements.target=profile_file
	good(shop.open_achievements(true))
	good(shop.load_game())
	d=shop.data
	expect(shop.achievements.count()==50 and d.books.paid==97 and d.day==29,"loaded four-week sample")
	valid()

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	tag="baseline" if "--before" in OS.get_cmdline_user_args() else "candidate"
	directory=QA.ROOT+"speed-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:quit(3);return
	path=directory+"campaign.save"
	profile_file=directory+"profile.save"
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(QA.ROOT+"timing-career.save"),ProjectSettings.globalize_path(path))!=OK:quit(4);return
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(QA.ROOT+"timing-merits.save"),ProjectSettings.globalize_path(profile_file))!=OK:quit(4);return
	load_private()
	if failed:quit(1);return
	print("Godot ",Engine.get_version_info().string," repeat saves ",tag," completed jobs ",d.books.paid," profile ",shop.achievements.count()," day ",d.day)
	var profile_bytes:=FileAccess.get_file_as_bytes(profile_file)
	batch("idle closed career",save_now)
	fill()
	good(shop.accept_all())
	if shop.tray_count():good(shop.batch())
	expect(d.jobs.size()==5,"full shelf")
	print("Working snapshot bytes ",var_to_bytes(d).size()+4)
	save_now()
	batch("validate live",func():expect(Journal.valid(d),"live data valid"))
	batch("readback",func():expect(Journal._read(path)==d,"disk data valid and exact"))
	batch("serialize in memory",func():expect(var_to_bytes(d).size()>1000,"serialized"))
	batch("profile only",func():shop.achievements.record_saved_career(d))
	batch("idle five jobs",save_now)
	batch("clock advances five jobs",changed)
	var before:Dictionary=d.duplicate(true)
	load_private()
	expect(d==before and not shop.recovered,"final verified primary")
	expect(profile_bytes==FileAccess.get_file_as_bytes(profile_file),"no profile revision")
	expect(not FileAccess.file_exists(profile_file+".bak"),"no profile write")
	var output:=FileAccess.open(QA.ROOT+"timing-"+tag+".json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"\t"))
	output.close()
	print("Timing ",checks," checks, ",failed," errors")
	quit(int(failed>0))
