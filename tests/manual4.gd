extends SceneTree
## Read-only parity check for the actual packaged HTML. Compare against
## callable workshop rules, independently of the Python table assembler.
const Diagnosis=preload("res://bench/diagnosis.gd")
const Parts=preload("res://bench/teardown.gd")
const Cases=preload("res://bench/modules.gd")
const C=preload("res://specialists/catalog.gd")
const N=preload("res://specialists/notes.gd")
const K=C.Kit
const Firm=preload("res://campaign/firm.gd")
const Orders=preload("res://campaign/orders.gd")
const HTML:="res://build/four/manual4/TechSim Field Manual.html"
const START:="<script type=\"application/json\" id=\"payload\">"
var errors:=0
var checks:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",msg)

func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():
		quit(2)
		return
	if not FileAccess.file_exists(HTML):
		print("FAIL Build the Field Manual before running this fixture.")
		quit(1)
		return
	var file:=FileAccess.get_file_as_string(HTML)
	var body:=file.get_slice(START,1).get_slice("</script>",0)
	var data:Variant=JSON.parse_string(body)
	if not data is Dictionary or not data.has("specialists"):
		print("FAIL The manual has no usable payload.")
		quit(1)
		return
	check(data.devices.size()==20,"20 device records")
	for d in data.devices:_hardware(d)
	var study:Dictionary=data.specialists
	check(study.devices.size()==K.DATA.size() and study.devices.size()==13,"13 illustrated contracts")
	check(study.final==Orders.LAST,"last instrument")
	for id in K.DATA:_instrument(study,id)
	for pair in [["sites","deeds"],["machines","machines"],["optics","optics"]]:
		for i in Firm.PRICES[pair[1]].size():
			var price:Array=study[pair[0]][i]
			check(price[0]==Firm.COLLECTIONS[pair[1]][i] and price[1]==Firm.PRICES[pair[1]][i],pair[1]+" "+str(i))
	print("Manual parity ",checks," checks. ",errors," errors. 900 readings, 5120 evidence sets, 20 access routes, 13 photographed readings, 39 paths, 39 calibration methods.")
	quit(1 if errors else 0)

func _readings(d:Dictionary):
	for v in range(-1,8):
		var ticket:={"kind":d.kind,"stage":"diagnose","tested":false,"casefile":Diagnosis.fresh(v,true,false,12)}
		var actual:Dictionary=d.healthy if v<0 else d.cases[v].readings
		for test in Diagnosis.PROBES:
			var live:=Diagnosis.reading(ticket,test)
			var saved:Dictionary=actual[test]
			check(live.suspect==saved.suspect and live.detail==saved.detail and live.unit==saved.unit and live.reference==saved.reference and is_equal_approx(live.value,saved.value),"%s %d %s exact bench evidence"%[d.kind,v,test])
		if v<0:continue
		var evidence:=PackedInt32Array(d.cases[v].evidence)
		for mask in 32:
			ticket.casefile.before={}
			for i in Diagnosis.PROBES.size():
				if mask & (1<<i):Diagnosis.observe(ticket,Diagnosis.PROBES[i])
			check(Diagnosis.ready(ticket)==(mask in evidence),"%s %d evidence subset %d"%[d.kind,v,mask])

func _hardware(d:Dictionary):
	_readings(d)
	var k:String=d.kind
	var r:={"kind":k}
	var names:=PackedStringArray()
	for part in d.parts:names.append(part[0])
	if k=="pad":
		check(names==PackedStringArray(["Battery pack","Left rumble motor","Right rumble motor"]),"PACK and both motors")
		check(PackedInt32Array(d.access.front)==PackedInt32Array([0,1,2]),"controller lift order")
	else:
		var ids:=[]
		for index in d.access.front:ids.append(Parts.module_id(int(index)))
		check(ids==Parts.removal_order(r),k+" lifts")
		ids.reverse()
		check(ids==Parts.refit_order(r),k+" refit")
		var seat:=Cases.get_part(k)
		var cover:=[]
		for index in d.access.cover:cover.append(Parts.module_id(int(index)))
		cover.append(seat)
		check(cover==Parts.removal_order(r,seat),k+" seat clearance")
		check(Parts.part_label(r,seat)==d.module,k+" seat label")
		if d.access.tray!=null:check(Parts.module_id(int(d.access.tray))==Parts.CARRIER,k+" carrier")
		for i in d.parts.size():
			var id:=Parts.module_id(i)
			check(Parts.count(r,id)==d.parts[i][1] and Parts.part_label(r,id)==names[i],k+" module "+str(i))
	check(Parts.count(r,"td_main")==d.board,k+" board fasteners")
	for issue in d.cases:check(Parts.kit_cost(int(issue.variant))==issue.cost,k+" kit cost "+str(issue.variant))

func _instrument(study:Dictionary,id:String):
	var d:Dictionary=study.devices[id]
	var tier:=C.tier(id)
	var g:Dictionary=study.groups[tier]
	var state:=C.fresh(id,12,true)
	check(d.title==C.label(id) and d.tier==tier and d.move==N.DEVICE[id],id+" title")
	check(d.locks==C.lock_count(id),id+" cover keepers")
	check(d.scans==C.min_scans(state) and C.min_trials(state)==2,id+" Engineering evidence")
	state.tech=false
	check(C.min_trials(state)==1 and C.min_scans(state)==(3 if id==Orders.LAST else 1),id+" Cozy evidence")
	check(g.ids==C.models(tier) and g.name==Orders.TIERS[tier],id+" chapter")
	check(g.scan==N.SCAN[tier] and g.reader==K.TOOLS[tier],id+" reader")
	check(g.band==K.BANDS[tier] and g.unit==K.OBS_UNITS[tier] and g.quantity==K.QUANTITIES[tier],id+" tolerance")
	check(d.unit==K.unit(id),id+" output unit")
	# Reproduce the precise setting and unit used by specialist_plates.gd.
	var shot:=2 if id in ["iris","sun","whorl","reef","atlas","beacon"] else 1
	check(d.photo[0]==shot and d.photo[1]==N.trial_value(C.fresh(id,352,true),shot),id+" pictured reading")
	for i in 3:
		var trial:Array=d.trials[i]
		check(trial[0]==K.mark(id,i) and trial[1]==K.codes(K.path(id,i)).replace(" ","") and trial[2]==K.standard(id,i),id+" trial "+str(i))
		var tool:=K.repair(id,i)
		check(d.modules[i]==[K.module(id,i),C.Lab.TITLES[tool],N.TOOL[tool]],id+" adjustment "+str(i))
