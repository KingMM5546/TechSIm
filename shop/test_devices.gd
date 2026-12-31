extends SceneTree
## Pure simulation. Save after every change, including intermediate screw turns.
const Shop=preload("res://shop/shop.gd")
const Catalog=preload("res://shop/catalog.gd")
const Fit=preload("res://bench/service.gd")
const Pad=preload("res://bench/repair.gd")
var ledger=Shop.new()
var count:=0
var failures:=0
var transitions:=0
var rejections:=0
var fpath:="user://service-test-%s.save"%OS.get_process_id()

func _initialize():
	ledger.save_path=fpath
	legacy()
	for tech in [true,false]:
		for rush in [true,false]:
			round_trip(tech,rush)
	forged()
	if FileAccess.file_exists(fpath):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(fpath))
	print("Devices: %d checks, %d reloads, %d negative cases, %d failures"%[count,transitions,rejections,failures])
	quit(1 if failures else 0)

func expect(condition:bool,detail:String):
	count+=1
	if not condition:
		failures+=1
		if failures<8: push_error(detail)

func accept(message:String):
	expect(message.is_empty(),message)

func restore():
	transitions+=1
	var snapshot:Dictionary=ledger.data.duplicate(true)
	accept(ledger.save_game())
	ledger=Shop.new()
	ledger.save_path=fpath
	accept(ledger.load_game())
	expect(ledger.data==snapshot,"Snapshot differs on restore")

func reject(action:Callable):
	var before=ledger.data.duplicate(true)
	expect(action.call()!="","Should have refused command")
	expect(ledger.data==before,"Rejected transaction mutated the shop")
	rejections+=1

func legacy():
	accept(ledger.begin(true,Pad.layout(),2))
	accept(ledger.accept(Pad.fresh()))
	accept(ledger.batch())
	accept(ledger.take(1))
	var old=ledger.data.duplicate(true)
	for k in ["limit","stock","history","purchased"]: old.erase(k)
	old.version=1
	var copy=old.duplicate(true)
	var upgraded:Dictionary=ledger.upgrade(old)
	expect(copy==old,"Migration touched the old snapshot")
	expect(ledger._valid(upgraded) and upgraded.carried==1 and upgraded.queue==["Eli","Jo","Sam","Nina"],"Upgrade a carried order")
	old.time=Shop.DAY_SECONDS
	old.queue=[]
	upgraded=ledger.upgrade(old)
	expect(ledger._valid(upgraded) and upgraded.queue.is_empty(),"Closed save must stay closed")
	old.cents+=1
	expect(ledger.upgrade(old).is_empty(),"Invalid migration")

func tap(id:String,tool:="hand",success:=true,end:="",rise:=38.,selected:=-1,travel:=56.):
	var d:Dictionary=ledger.data
	var r:Dictionary=ledger.job(d.carried).repair
	var before=d.duplicate(true)
	var result:=Fit.apply(r,id,tool,d.tech,d.powered,end,rise,selected,d.stock,travel)
	expect(result[0]==success,"%s / %s / %s / %s"%[r.kind,id,tool,result[1]])
	if success:
		accept(ledger.commit_repair())
		restore()
	else:
		expect(before==d,"Rejected %s mutated %s"%[id,r.kind])
		rejections+=1

func service(id:int):
	accept(ledger.take(id))
	var d:Dictionary=ledger.data
	var tech:bool=d.tech
	var power:bool=d.powered
	var kind:=Catalog.kind(id)
	tap("screw0","driver",false)
	tap("power","tweezers",false)
	tap("power")
	tap("rear","pick",false)
	tap("isolate")
	tap("cover","hand",false)
	if tech: tap("screw0","driver",false,"",23)
	for j in 4:
		for n in (1 if power else 2):
			tap("screw"+str(j),"driver")
	tap("rear","pick")
	for s in Fit.STEPS[kind]:
		tap("cover","hand",false)
		tap(s[0],"meter",false)
		if s[1]=="swab" and tech: tap(s[0],s[1],false,"",0,-1,5.)
		if s[0]=="fan_in" and tech: tap(s[0],s[1],false)
		if s[0]=="path":
			tap(s[0],s[1],false)
			accept(ledger.restock("ribbon"))
			restore()
		tap(s[0],s[1],true,"jack")
		if s[1]=="driver" and not power: tap(s[0],s[1])
		if s[1] in Catalog.ITEMS: tap(s[0],s[1],false)
	tap("cover")
	if tech: tap("screw0","driver",false,"",0,2)
	for j in 4:
		for n in (1 if power else 2): tap("screw"+str(j),"driver",true,"",0,j)
	tap("power","hand",false)
	tap("isolate")
	tap("undo","hand",false)
	tap("power")
	expect(ledger.receipt(id).score==92,"Power alone should leave 8 points on the table")
	tap("signal")
	tap("signal","hand",false)
	tap("load")
	expect(ledger.receipt(id).score==100,"Both tests complete")
	if id==5:
		var stock_before=ledger.data.stock.duplicate()
		tap("isolate")
		tap("undo")
		for j in 4:
			for n in (1 if power else 2): tap("screw"+str(j),"driver")
		tap("rear","pick")
		tap("path","ribbon",false)
		tap("cover")
		for j in 4:
			for n in (1 if power else 2): tap("screw"+str(j),"driver",true,"",0,j)
		tap("isolate")
		tap("power")
		tap("load")
		tap("signal")
		expect(stock_before==ledger.data.stock,"Reopening consumed inventory")
	accept(ledger.store_device())
	accept(ledger.tick(33.0))
	accept(ledger.take(id))
	accept(ledger.pay())
	restore()

func round_trip(tech:bool,rush:bool):
	accept(ledger.begin(tech,Pad.layout()))
	for i in 5:
		if i>=2: reject(ledger.accept.bind(Pad.fresh()))
		accept(ledger.accept(ledger.fresh_order()))
	accept(ledger.batch())
	reject(ledger.restock.bind("unknown"))
	reject(ledger.restock.bind("paste"))
	accept(ledger.restock("swab"))
	expect(ledger.reserve()==800,"Reserve for service parts")
	for i in [1,2]:
		accept(ledger.take(i))
		ledger.job(i).repair.merge({"tested":true,"routed":true,"connected":true,
			"stage":"test","checks":Pad.CHECKS.duplicate()},true)
		accept(ledger.store_device())
		accept(ledger.tick(31.))
		accept(ledger.take(i))
		accept(ledger.pay())
	if rush: accept(ledger.buy(true))
	restore()
	for i in [5,3,4]: service(i)
	expect(ledger.finished() and ledger.data.stock=={"swab":1,"paste":0,"ribbon":0,"tape":0},"Stock reconciled")
	var earned:int=1200+roundi((3500*2+5400+6800+8200)*1.25)-950-(3000 if rush else 0)
	expect(ledger.data.cents==earned,"Five-device settlement")
	accept(ledger.sleep_night())
	expect(ledger.data.jobs.is_empty() and ledger.data.queue==Catalog.PEOPLE,"Reopen five bays")
	accept(ledger.restock("paste"))
	accept(ledger.restock("tape"))
	accept(ledger.restock("ribbon"))
	accept(ledger.restock("swab"))
	expect(ledger.data.cents==earned-1500 and ledger.reserve()==0,"New supply order")
	for i in 2: accept(ledger.restock("paste"))
	reject(ledger.restock.bind("paste"))
	restore()
	print("Service / tech=",tech," powered=",rush," earnings=",earned," inventory=",ledger.data.stock)

func forged():
	for action in [
		func(s): s.stock.swab+=1,
		func(s): s.purchased.swab-=1,
		func(s): s.history[0][0].total+=1,
		func(s): s.history[0].remove_at(0),
		func(s): s.history[0][0].id=3,
		func(s): s.cents-=1]:
		var f=ledger.data.duplicate(true)
		action.call(f)
		expect(not ledger._valid(f),"Changed ledger accepted")
	for key in ["console","pc","tv"]:
		var r:=Fit.fresh(key)
		for action in [
			func(s): s.step+=1,
			func(s): s.tested=true,
			func(s): s.partial=true,
			func(s): s.step=500,
			func(s): s.stage="inside",
			func(s): s.applied=true]:
			var f=r.duplicate(true)
			action.call(f)
			expect(not Fit.valid(f),"Invalid service state accepted")
