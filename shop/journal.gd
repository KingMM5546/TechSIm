extends RefCounted
const Designs=preload("res://shop/designs.gd")
## Plain values only. Validate a whole run before changing live state. A verified
## backup survives power loss during rotation and an incomplete primary file.
const Catalog = preload("res://shop/catalog.gd")
const Service = preload("res://bench/service.gd")
const Repair = preload("res://bench/repair.gd")
const Route = preload("res://shop/route.gd")
const Supply = preload("res://shop/supply.gd")
const Growth=preload("res://shop/workshop.gd")
const Rewards=preload("res://shop/rewards.gd")
const Merits=preload("res://shop/merits.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const LIMIT := 1024*1024
const COUNT_LIMIT := 100000000
const PHASES := ["morning","open","closed","ended"]
# Private to one Season. Exact bytes, never size or modification time, let a
# subsequent save recognize a previously verified primary. Every call still
# validates the live data and checks the file's current on-disk contents.
var _verified:=PackedByteArray()
var _backup:=PackedByteArray()

static func repair_ok(j:Dictionary,layout:Dictionary) -> bool:
	if not j.get("repair") is Dictionary or not Catalog.MODEL.has(j.get("kind")): return false
	var r:Dictionary=j.repair
	if r.get("kind","pad")!=j.kind or not r.get("reopens") is int: return false
	if not r.get("turns") is Array or r.turns.size()!=4: return false
	for turn in r.turns:
		if not turn is int: return false
	if r.has("assignment"):
		if not r.assignment is Array or r.assignment.size()!=4: return false
		for n in 4:
			if not r.assignment[n] is int or not r.assignment.has(n): return false
	if r.has("samples"):
		if j.kind!="pad" or r.get("tested")!=true or not r.samples is Dictionary: return false
		for k in r.samples:
			if k not in ["left","right","dpad","buttons"] or not r.samples[k] is int or r.samples[k]<0 or r.samples[k]>15: return false
	if not Diagnosis.valid(r): return false
	if j.kind=="pad":
		if r.has("kind") or not Repair.valid(r,layout): return false
		return not r.checks or r.tested
	return Service.valid(r)

static func _book(b:Dictionary,business:=false,carry:=0) -> bool:
	var expected:=Route.clean_ledger(business)
	if b.size()!=expected.size(): return false
	for key in expected:
		if not b.get(key) is int or b[key]<0 or b[key]>1000000000000: return false
	if b.repaid>b.credit or b.credit-b.repaid>Supply.MAX_TAB+carry or b.credit>b.stock+b.rush: return false
	return b.tips<=b.service and b.late<=b.paid and b.hire%Supply.RENTAL==0 and b.hire<=b.paid*Supply.RENTAL and Route.balance(b)>=0

static func _ticket(d:Dictionary,j:Dictionary) -> bool:
	for k in ["id","bay","serial","day","due","quote","collect_on"]:
		if not j.get(k) is int: return false
	for k in ["tray","ready","late","same","arrived"]:
		if not j.get(k) is bool: return false
	if j.id<1 or j.id>Route.BAYS or j.id!=j.bay: return false
	if j.serial<1 or j.serial>=d.serial or j.day<1 or j.day>d.day: return false
	if j.get("name") not in Catalog.NEIGHBORS or j.get("loan") not in ["","ordered","collected"]: return false
	if j.due!=j.day+int(not j.same) or not repair_ok(j,d.layout): return false
	if j.quote!=Catalog.QUOTES[j.kind] or j.late and (not j.ready or not d.tech): return false
	if d.has("skill"):
		if not j.get("group") is int or j.group<1 or j.group>d.cursor: return false
		if not Diagnosis.has(j.repair) or j.repair.casefile.serial!=j.serial or j.repair.casefile.engineering!=d.tech: return false
		if j.repair.casefile.automation and (d.home.tier<3 or not Growth.trained(d,j)): return false
	elif Diagnosis.has(j.repair): return false
	if j.tray and (j.repair.stage!="diagnose" or j.id==d.carried or j.ready): return false
	if j.ready and not j.repair.tested: return false
	if j.repair.stage!="diagnose" and not Supply.devices(d,j).has(Catalog.TESTER[j.kind]): return false
	if not j.get("arrival") is float or not is_finite(j.arrival) or (j.arrival<0. and j.arrival!=-1.): return false
	if j.collect_on<0 or j.collect_on>d.day+1: return false
	if j.arrived!=(j.arrival>=0. and j.arrival<=d.time): return false
	if j.arrival>=0 and (d.phase!="open" or j.collect_on>d.day or j.collect_on==0): return false
	if not j.arrived and j.ready!=(j.collect_on>0): return false
	if j.collect_on<=d.day and j.ready and d.phase=="open" and j.arrival<0 and not Dispatch.reserved(d,j): return false
	return true

static func _schedule(d:Dictionary,people:Array,expected:Array) -> bool:
	if d.visits.size()>Route.BAYS or d.queue.size()>d.visits.size(): return false
	var units:=0
	var actual:=[]
	var time:=-1.
	for v in d.visits:
		if not v is Dictionary or v.get("name") not in Catalog.NEIGHBORS or people.has(v.name): return false
		if not v.get("same") is bool or not Catalog.MODEL.has(v.get("kind")): return false
		units+=1
		if d.has("skill"):
			if not v.get("variant") is int or v.variant not in range(8) or not v.get("extra") is Dictionary: return false
			if not v.get("group") is int or v.group<1 or v.group>d.cursor: return false
			if v.extra:
				var extra:Dictionary=v.extra
				units+=1
				if not Catalog.MODEL.has(extra.get("kind")) or extra.get("name")!=v.name or extra.get("group")!=v.group: return false
				if not extra.get("same") is bool or not extra.get("variant") is int or extra.variant not in range(8): return false
		if units>Route.BAYS: return false
		if not v.get("at") is float or not is_finite(v.at) or v.at<=time: return false
		time=v.at
		if time<=d.time: actual.append(v.name)
		people.append(v.name)
	if d.queue!=actual: return false
	if d.phase!="open" and (d.pickups or d.visits): return false
	if d.pickups.size()!=expected.size(): return false
	for p in d.pickups:
		if p not in expected: return false
		expected.erase(p)
	return true

static func _payments(d:Dictionary) -> bool:
	if d.books.paid==0: return d.last.is_empty()
	var s:Dictionary=d.last
	for k in ["id","serial","day","score","quote","total","fee","tip","hire","repaid","connection","care","verification","reassembly","adjustment","reputation"]:
		if not s.get(k) is int: return false
	for k in ["led","checked","late","routed"]:
		if not s.get(k) is bool: return false
	if s.get("name") not in Catalog.NEIGHBORS or not Catalog.MODEL.has(s.get("kind")): return false
	if not s.get("grade") is String or not s.get("response") is String: return false
	if s.quote!=Catalog.QUOTES[s.kind] or s.serial<1 or s.serial>=d.serial or s.day>d.day: return false
	if s.score!=s.connection+s.care+s.verification+s.reassembly: return false
	if d.has("skill"):
		for k in ["xp","variant","voice","mistakes","materials"]:
			if not s.get(k) is int or s[k]<0: return false
		if not s.get("regular",false) is bool or s.reputation not in [-5,0,1,2]: return false
		if s.variant not in range(8) or not s.get("automated") is bool or not s.get("trained") is bool: return false
	return s.repaid>=0 and s.repaid<=mini(d.books.repaid,Supply.MAX_TAB+d.get("kit_carry",0)) and s.total==s.fee+s.tip-s.hire-s.repaid-s.get("materials",0) and s.adjustment==s.fee-s.quote

static func valid(d:Dictionary) -> bool:
	if d.get("version") not in [4,5] or d.has("skill")!=(d.version==5) or d.get("phase") not in PHASES: return false
	for k in ["queue","pickups","jobs","orders","visits"]:
		if not d.get(k) is Array: return false
	for k in ["gear","stock","layout","bought","used","books","week_start","day_start","last_week","last","counts","helped"]:
		if not d.get(k) is Dictionary: return false
	for k in ["story","tech","powered"]:
		if not d.get(k) is bool: return false
	for k in ["rep","cents","day","cursor","carried","serial","paid_through","seed_value"]:
		if not d.get(k) is int or d[k]<0 or d[k]>1000000000000: return false
	if not d.get("time") is float or not is_finite(d.time) or d.time<0. or d.time>8640000.: return false
	if d.day<1 or d.day>COUNT_LIMIT or d.rep>50 or not Repair.valid_layout(d.layout): return false
	if d.jobs.size()>Route.BAYS or d.orders.size()>32 or d.counts.size()>Catalog.MODEL.size(): return false
	var business:=d.has("career")
	if business and d.version!=5:return false
	if d.has("kit_carry") and (not d.kit_carry is int or d.kit_carry<=0 or d.kit_carry>Supply.MAX_TAB):return false
	var carry:int=d.get("kit_carry",0)
	for key in ["books","week_start","day_start"]:
		if not _book(d[key],business,carry):return false
	for k in d.books:
		if d.week_start[k]>d.day_start[k] or d.day_start[k]>d.books[k]: return false
	if d.serial!=d.books.paid+d.jobs.size()+1 or d.cents!=Route.balance(d.books): return false
	if not Growth.valid_standing(d) or d.paid_through%Route.WEEK!=0: return false
	if d.day-d.paid_through<0 or d.day-d.paid_through>Route.WEEK: return false
	if d.books.bills!=floori(float(d.paid_through)/Route.WEEK)*Route.BILL: return false
	if d.phase=="closed" and d.day-d.paid_through==Route.WEEK: return false
	if d.phase=="ended" and (d.day-d.paid_through!=Route.WEEK or d.cents>=Route.BILL): return false
	if d.version==5 and (not d.get("skill") is Dictionary or not d.get("home") is Dictionary or not Growth.Home.valid(d.home) or not d.skill.get("training") is Dictionary): return false
	var people:=[]
	var groups:={}
	var incoming:=[]
	var bays:=[]
	var ids:=[]
	var expected:=[]
	for j in d.jobs:
		if not j is Dictionary or not _ticket(d,j): return false
		if j.serial in ids or j.id in bays: return false
		if j.name in people:
			if not d.has("skill") or groups[j.name]!=j.group or people.count(j.name)>=2: return false
		groups[j.name]=j.get("group",0)
		if j.arrival>=0.:
			if j.name in incoming: return false
			incoming.append(j.name)
		people.append(j.name)
		ids.append(j.serial)
		bays.append(j.id)
		if j.arrived: expected.append({"id":j.id,"name":j.name})
	if d.carried and d.carried not in bays: return false
	if not _schedule(d,people,expected) or not _payments(d): return false
	var total:=0
	for k in d.counts:
		if not Catalog.MODEL.has(k) or not d.counts[k] is int or d.counts[k]<1: return false
		total+=d.counts[k]
	if total!=d.books.paid or not Supply.valid(d):return false
	if d.version==4:return not d.books.design
	if not (Growth.valid(d) and Designs.valid(d) and Rewards.valid(d) and Merits.valid(d)):return false
	return not business or preload("res://campaign/firm.gd").valid(d)

static func _payload(path:String)->PackedByteArray:
	if not FileAccess.file_exists(path):return PackedByteArray()
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return PackedByteArray()
	var length:=file.get_length()-4
	if length<4 or length>LIMIT-4 or file.get_32()!=length:return PackedByteArray()
	var bytes:=file.get_buffer(length)
	file.close()
	return bytes if bytes.size()==length else PackedByteArray()

static func _read(path:String)->Dictionary:
	return _decode(_payload(path))

static func _decode(bytes:PackedByteArray)->Dictionary:
	if bytes.is_empty():return {}
	var item:Variant=bytes_to_var(bytes)
	# A pre-studio fixture has no design ledger or project files. Do not
	# reinterpret any balances or convert incomplete project records.
	if item is Dictionary and not item.has("designs") and item.get("books") is Dictionary and not item.books.has("design"):
		for k in ["books","week_start","day_start"]:
			if not item.get(k) is Dictionary or item[k].has("design"):return {}
			item[k]["design"]=0
		if item.get("version")==5:item.designs=Designs.fresh()
	return item if item is Dictionary and valid(item) else {}

static func load_good(path:String) -> Dictionary:
	for suffix in ["",".tmp",".bak"]:
		var item:=_read(path+suffix)
		if item: return {"data":item,"recovered":not suffix.is_empty()}
	return {}

func checkpoint(path:String,d:Dictionary)->String:
	return _write(path,d,self)

static func write(path:String,d:Dictionary) -> String:
	return _write(path,d,null)

static func _write(path:String,d:Dictionary,session:RefCounted)->String:
	if not valid(d): return "Save paused. A ticket or inventory check failed. Your previous save is safe."
	var body:=var_to_bytes(d)
	if body.size()+4>LIMIT: return "This run exceeds the save size limit."
	var dst:=ProjectSettings.globalize_path(path)
	var tmp:=dst+".tmp"
	var previous:=_payload(dst)
	var trusted:bool=session!=null and not previous.is_empty() and session._verified==previous
	if not trusted:trusted=not _decode(previous).is_empty()
	# Preserve the last *different* recovery point when nothing has changed.
	# The second save still establishes the initial backup.
	if trusted and previous==body:
		var prior:=_payload(dst+".bak")
		if not prior.is_empty() and ((session!=null and session._backup==prior) or _decode(prior)):
			if session!=null:
				session._verified=body
				session._backup=prior
			return ""
	if not trusted and FileAccess.file_exists(tmp) and _read(tmp):
		# An interrupted rotation may have left the only good run in .tmp.
		if DirAccess.rename_absolute(tmp,dst)!=OK:return "Couldn’t restore the pending save. Please retry."
		previous=_payload(dst)
		trusted=true
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null: return "Couldn’t write the save. Check available disk space."
	var ok:=f.store_32(body.size()) and f.store_buffer(body)
	f.flush()
	var err:=f.get_error()
	f.close()
	# Byte-for-byte equality plus a round trip of the verified contents
	# establishes both write integrity and deserializability before rotation.
	if not ok or err!=OK or _payload(tmp)!=body or bytes_to_var(body)!=d:
		return "Couldn’t verify the new save. Please retry."
	if trusted and DirAccess.rename_absolute(dst,dst+".bak")!=OK: return "Couldn’t update the backup. Please retry."
	if DirAccess.rename_absolute(tmp,dst)!=OK: return "Couldn’t complete the save. Please retry."
	if session!=null:
		session._verified=body
		session._backup=previous if trusted else PackedByteArray()
	return ""
