extends SceneTree
# All fixture files are under build/three/qa-review3. No main scene, no user data.
const Instrument=preload("res://ui/meters/fixture.gd")
const Catalog=preload("res://shop/catalog.gd")
class Holder:
	extends RefCounted
	var r:Dictionary
	func kind()->String: return r.get("kind","pad")

const Shop=preload("res://shop/season.gd")
const Book=preload("res://shop/journal.gd")
const Pad=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
const D=preload("res://bench/diagnosis.gd")
const W=preload("res://shop/workshop.gd")
const Fast=preload("res://bench/fasteners.gd")
const PRIVATE_DIR="res://build/three/qa-review3"
var failures:=0
var checks:=0
var bad_setup:=0

func check(c:bool,label:String):
	checks+=1
	if not c:
		failures+=1
		print("OBSERVATION ",label)

func require(c:bool,label:String):
	if not c:
		bad_setup+=1
		printerr("FAIL fixture setup ",label)

func good(note:String):
	require(note=="",note)

func solve(shop,idx:int):
	var ticket:Dictionary=shop.job(idx)
	var r:Dictionary=ticket.repair
	for probe in D.PROBES:require(D.observe(r,probe)[0],"measure "+probe)
	require(D.hypothesis(r,r.casefile.variant)[0],"diagnose")
	if r.stage=="isolate": require(Service.apply(r,"isolate","hand",false,false,"",0.,-1,{})[0],"isolate")
	# Only preliminary work to create a lawful tested fixture is time-compressed.
	good(W._process_job(r,shop.data.stock,2))
	r.casefile.automation=false
	if r.has("kind"):require(Service.apply(r,"isolate","hand",false,false,"",0.,-1,{})[0],"restore")
	for probe in D.requirements(r):require(D.observe(r,probe)[0],"verify "+probe)
	require(Book.valid(shop.data),"prepared ticket")
	good(shop.store_device())

func make_pair()->Shop:
	var shop:=Shop.new()
	shop.save_path=PRIVATE_DIR+"/paired-%d.save"%OS.get_process_id()
	good(shop.begin(true,Pad.layout(),72831,true))
	good(shop.open())
	good(shop.tick(60.))
	good(shop.decline())
	good(shop.accept(true))
	good(shop.decline())
	good(shop.decline())
	good(shop.batch())
	require(shop.job(1).name==shop.job(2).name and shop.job(1).kind=="mouse" and shop.job(2).kind=="pad","Eli pair")
	for idx in [1,2]:
		good(shop.take(idx))
		solve(shop,idx)
	good(shop.close_day())
	good(shop.next_day())
	good(shop.take(1))
	good(shop.open())
	require(Book.valid(shop.data),"pair on day 2")
	return shop

func pair(before:bool):
	var shop=make_pair()
	var d:Dictionary=shop.data
	var original:Dictionary=shop.job(1)
	var joined:Dictionary=shop.job(2)
	good(shop.tick(2.0 if before else 5.0))
	print("Pair before due=",before," t=",d.time," arrivals=",original.arrival,",",joined.arrival," valid=",Book.valid(d))
	good(shop.save_game())
	# Same path as the U shortcut in Bench.act, followed by Main.bench_changed.
	var r:Dictionary=original.repair
	require(Service.apply(r,"isolate","hand",false,false,"",0.,-1,d.stock)[0],"U sensor")
	require(Service.apply(r,"undo","hand",true,false,"",0.,-1,d.stock)[0],"U undo")
	D.invalidate(r)
	good(shop.commit_repair())
	var status:String=shop.save_game()
	print("After U req: ready=",original.ready,"/",joined.ready," arrived=",original.arrived,"/",joined.arrived," arrivals=",original.arrival,",",joined.arrival," valid=",Book.valid(d)," save=",status)
	check(Book.valid(d) and status=="","Scheduled sibling orphaned when first device is reopened")
	good(shop.tick(100.))
	print("After +100 s: q=",d.pickups," valid=",Book.valid(d))
	check(not d.pickups.is_empty(),"No claim after +100 s")
	check(shop.pay()!="","untested item paid")
	if before:
		check(not d.pickups.is_empty() and d.pickups.front().id==2,"Existing appointment should transfer to the tested sibling")
		good(shop.take(2))
		check(shop.pay()=="" and shop.job(2).is_empty() and shop.job(1).ready==false,"Return the tested sibling while the first item remains in rework")
		check(shop.save_game()=="" and shop.load_game()=="" and shop.data.books.paid==1 and not shop.job(1).repair.tested,"Reload after transferring and paying only the finished sibling")
	else:
		check(not d.pickups.is_empty() and d.pickups.front().id==1,"Already arrived claimant must remain with the original ticket")

func unpowered(variant:int):
	# Fully solved pad then intentionally disconnect the power lead under rework.
	var shop:=Shop.new()
	good(shop.begin(true,Pad.layout(),5427,true))
	good(shop.open())
	good(shop.tick(5.))
	shop.data.visits[0].variant=variant
	good(shop.accept())
	good(shop.take(1))
	solve(shop,1)
	good(shop.take(1))
	var r:Dictionary=shop.job(1).repair
	var restored=D.reading(r,"path")
	require(not restored.suspect,"isolated path normal after repair")
	require(Pad.apply(r,"undo","hand",true,false,"",0.,-1)[0],"reopen U")
	D.invalidate(r)
	for i in 4:require(Fast.turn(r,i,-1,false,true)[0],"remove retaining screw")
	require(Pad.apply(r,"rear","pick",true,false,"",0.,-1)[0],"open panel")
	require(Pad.apply(r,"plug","tweezers",true,false,"",0.,-1)[0],"unplug")
	require(Pad.apply(r,"cover","hand",true,false,"",0.,-1)[0],"refit panel")
	for i in 4:require(Fast.turn(r,i,-1,false,true)[0],"refit fastener")
	good(shop.commit_repair())
	require(Book.valid(shop.data),"unpowered rework legal")

	var cam:=Instrument.new()
	cam.b=Holder.new()
	cam.b.r=r
	var visual:=D.reading(r,"visual")
	cam.start("visual",visual)
	print("Service camera v",variant," text=",visual.detail," shown=",cam._visible_defect()," expected local plug=0")
	check(cam._visible_defect()==0,"Service camera should show the unseated battery plug")
	var s=D.reading(r,"supply")
	var p=D.reading(r,"path")
	var e=D.reading(r,"response")
	print("Unpowered ARC case ",variant," work=",r.teardown.work," connected=",r.connected," V=",s.value," R=",p.value," response=",e.value,"%")
	check(s.suspect and s.value==0. and e.value==0.,"No pack power should read zero. Variant "+str(variant))
	check(p==restored and not p.suspect,"Isolated continuity must retain successful repair after unplugging")
	require(D.observe(r,"response")[0],"record failing check")
	check(r.casefile.mistakes==1,"first failed qualification after a successful first cycle should cost a mistake")
	require(D.observe(r,"response")[0],"repeat the failing observation")
	require(D.observe(r,"supply")[0],"different failing observation")
	check(r.casefile.mistakes==1,"Repeated bad readings on one enclosed device should cost one mistake")
	check(not r.tested,"disconnected controller certified")
	check(Book.valid(shop.data),"Failed device should stay saveable")

func evaluate():
	var cases:=Catalog.MODEL.size()*8*5
	for a in 5:
		for b in range(a+1,5):
			var accepted:=0
			for k in Catalog.MODEL:
				for v in 8:
					for serial in range(1,6):
						var r:={"kind":k,"casefile":D.fresh(v,true,false,serial),"stage":"diagnose","tested":false}
						D.observe(r,D.PROBES[a])
						D.observe(r,D.PROBES[b])
						if D.ready(r):accepted+=1
			print("Pair ",D.PROBES[a],"+",D.PROBES[b]," qualifies ",accepted,"/",cases)
			check(accepted<cases,"A fixed pair can solve every ticket")

func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():quit(2);return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PRIVATE_DIR))!=OK:quit(2);return
	evaluate()
	for v in 8:unpowered(v)
	print("Independent checks=",checks," nonconformances=",failures," bad fixture setup=",bad_setup)
	quit(int(failures>0 or bad_setup>0))
