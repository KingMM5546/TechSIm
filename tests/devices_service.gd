extends SceneTree
## Every operation in both modes. Include deliberate wrong actions, interrupted
## turns, swapped screws, reinspection, loading a saved partway repair and
## reserving materials for another job. No persistent user data is accessed.
const Devices = preload("res://shop/new_devices.gd")
const Service = preload("res://bench/service.gd")
const Fasteners = preload("res://bench/fasteners.gd")
const Catalog = preload("res://shop/catalog.gd")
var checks := 0
var failures := 0
var r:Dictionary
var stock:Dictionary
var tech:bool
var motor:bool
var mode:String

func _init() -> void:
	run.call_deferred()

func check(ok:bool,detail:String) -> void:
	checks += 1
	if not ok:
		print("FAIL %s %s %s step %d  %s"%[r.kind,mode,r.stage,r.step,detail])
		failures += 1

func act(id:String,tool:String,accept:=true,selected:=-1,end:="",travel:=0.) -> String:
	var before := r.duplicate(true)
	var spent := stock.duplicate(true)
	var reply := Service.apply(r,id,tool,tech,motor,end,180.,selected,stock,travel)
	check(reply[0]==accept,"expected %s with %s = %s, got %s"%[id,tool,accept,reply])
	if not accept:
		check(r==before and spent==stock,"failed action changed state or inventory")
	check(Service.valid(r),"invalid after "+id)
	var copy:Dictionary = bytes_to_var(var_to_bytes(r))
	check(copy==r and Service.valid(copy),"resume after "+id)
	r = copy
	return reply[1]

func loosen() -> void:
	for i in 4:
		var id := "screw"+str(i)
		act(id,"tweezers",false)
		act(id,"driver")
		if not motor:
			check(r.turns[i]==1,"manual halfway position")
			act(id,"driver")
		check(r.turns[i]==0,"screw is loose")
		act(id,"driver",false)
	check(r.stage=="loosen","unlocked")
	act("rear","driver",false)
	act("rear","pick")
	check(r.stage=="inside","open")

func repair() -> void:
	var expected := []
	for step:Array in Devices.STEPS[r.kind]:
		var id:String = step[0]
		var tool:String = step[1]
		var target := Service.drag_target(r.kind,id)
		var before:int = r.step
		check(Service.current(r)==step,"wrong active row")
		check(Service.anchor_name(r.kind,id)==Devices.ANCHORS[r.kind][id],"wrong anchor label")
		check(not Service.guide(r,tech,stock).is_empty(),"empty guidance")
		act(id,"pick" if tool=="hand" else "hand",false)
		act("cover","hand",false)
		act("power","hand",false)
		act("signal","hand",false)
		if id in Devices.DRAG[r.kind] and tech:
			act(id,tool,false,-1,id)
			act(id,tool,false,-1,"inside")
			act(id,tool,false,-1,"")
			check(Devices.ANCHORS[r.kind].has(target),"unknown drag destination")
		if tool=="swab" and tech:
			act(id,tool,false,-1,"",23.9)
		if tool in Catalog.ITEMS:
			var count:int = stock[tool]
			stock[tool] = 0
			act(id,tool,false,-1,target,33.)
			check(Service.guide(r,tech,stock).contains(Catalog.TITLE[tool].to_lower()),"missing supply guidance")
			stock[tool] = count
			expected.append(tool)
		if tool=="driver" and not motor:
			act(id,tool)
			check(r.partial and r.step==before,"partial captive fastener")
		var note := act(id,tool,true,-1,target,34.)
		check(note==step[3],"wrong observation")
		check(Service.consumed(r)==expected,"supply history")
		check(not r.partial and r.step==before+1,"exactly one step completed")
		act(id,tool,false,-1,target,34.)
	check(Service.done(r) and r.connected and r.routed,"service flags")
	check(Service.consumed(r)==Devices.KIT[r.kind],"kit mismatch")
	for key in Catalog.ITEMS:
		check(stock[key]==Catalog.CAP[key]-expected.count(key),"stock mismatch "+key)

func close() -> void:
	act("cover","hand")
	check(r.stage=="tighten","cover reinstalled")
	if tech: act("screw0","driver",false)
	var match_a := -1
	var match_b := -1
	var wrong_a := -1
	var wrong_b := -1
	for a in 4:
		for b in range(a+1,4):
			if Fasteners.matches(r,a,b):
				match_a = a
				match_b = b
			else:
				wrong_a = a
				wrong_b = b
	check(match_a>=0 and wrong_a>=0,"needs both matching and incompatible screws")
	var message := act("screw"+str(wrong_a),"driver",false,wrong_b)
	check(message=="Incorrect screw.","slot mismatch should not demand numbered origin")
	for i in 4:
		var selected := match_b if i==match_a else (match_a if i==match_b else i)
		var id := "screw"+str(i)
		act(id,"driver",true,selected)
		check(not Fasteners.loose(r,selected) and Fasteners.owner(r,i)==selected,"wrong screw used")
		if not motor:
			check(r.turns[i]==1,"manual tightening halfway")
			act(id,"driver")
	check(r.stage=="test" and r.turns==[2,2,2,2],"ready to test")

func verify() -> void:
	act("signal","hand",false)
	act("power","hand",false)
	act("isolate","hand")
	act("undo","hand",false)
	act("load","hand",false)
	act("power","hand")
	act("power","hand",false)
	for id in ["signal","load"]:
		var note := act(id,"hand")
		check(note==Devices.PASS[r.kind][Service.CHECKS.find(id)],"wrong pass result")
		act(id,"hand",false)
	check(r.tested and r.checks.size()==2,"full test")
	act("isolate","hand")
	check(not r.applied and not r.tested and r.checks.is_empty(),"isolation clears tests")

func visit(kind:String) -> void:
	r = Service.fresh(kind)
	stock = Catalog.CAP.duplicate()
	check(Catalog.DEVICE[kind]==Devices.NAMES[kind],"catalog label")
	check(Catalog.TESTER[kind]==Devices.TESTER[kind],"tester mismatch")
	check(Service.valid(r),"fresh")
	act("screw0","driver",false)
	act("isolate","hand",false)
	var fault := act("power","hand")
	check(fault==Devices.DIAGNOSIS[kind],"wrong fault output")
	act("rear","pick",false)
	act("isolate","hand")
	loosen()
	repair()
	close()
	verify()
	var after := stock.duplicate(true)
	act("undo","hand")
	loosen()
	check(Service.done(r),"inspection lost repair")
	close()
	verify()
	check(stock==after and r.reopens==1,"inspection charged twice")
	for damage:Dictionary in [{"step":-1},{"step":Devices.STEPS[kind].size()+1},
			{"checks":["load","load"]},{"turns":[2,1,2,2]},{"assignment":[3,1,3,2]},
			{"connected":false},{"applied":1},{"partial":true}]:
		var bad := r.merged(damage,true)
		check(not Service.valid(bad),"accepted invalid save offsets "+str(damage))

func run() -> void:
	for m in [false,true]:
		motor = m
		for t in [false,true]:
			tech = t
			mode = ("Tech " if tech else "Cozy ")+("powered" if motor else "manual")
			for kind in Devices.IDS:
				visit(kind)
	print("Service and recovery checks %d, failures %d"%[checks,failures])
	quit(1 if failures else 0)
