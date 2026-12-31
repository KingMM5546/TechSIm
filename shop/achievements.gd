extends RefCounted
## The local Build 4 profile is separate from the replaceable campaign.
## Each record is [best in one career, first unlock UTC, local offset minutes].
## The title can open and read this file before any game exists.
const List=preload("res://shop/merit_catalog.gd")
const Evidence=preload("res://shop/merits.gd")
const PATH:="user://achievements4.save"
const VERSION:=1
const LIMIT:=32768
var error:=""
var recovered:=false
var _opened:=false
var _path:=""
var _records:={}
var _pending:={}
var _unlocks:=[]

func categories()->Array:
	return List.CATEGORIES.duplicate()

func count()->int:
	var total:=0
	for record in _records.values():total+=int(record[1]>0)
	return total

func _row(id:String)->Dictionary:
	var def:Array=List.BADGES[id]
	var record:Array=_records.get(id,[0,0,0])
	var stamp:int=record[1]
	var date:="" if not stamp else Time.get_date_string_from_unix_time(stamp+record[2]*60)
	return {"id":id,"name":def[1],"description":def[2],"goal":def[3],
		"category":List.CATEGORIES[def[0]],"icon":List.ICONS[def[0]],
		"progress":record[0],"earned":stamp>0,"date":date,"earned_at":stamp}

func rows()->Array:
	var result:=[]
	for id in List.BADGES:result.append(_row(id))
	return result

func pop_unlocks()->Array:
	var result:=[]
	for id in _unlocks:result.append(_row(id))
	_unlocks.clear()
	return result

func _location(fixture:bool)->String:
	return "" if fixture or OS.get_cmdline_user_args().has("--fixture") else PATH

func open(fixture:bool)->String:
	_path=_location(fixture)
	_records.clear()
	_pending.clear()
	_unlocks.clear()
	error=""
	recovered=false
	_opened=true
	if not _path:return ""
	var exists:=false
	var valid:=false
	var primary:={}
	for suffix in ["",".tmp",".next",".bak"]:
		var file:String=_path+suffix
		if not FileAccess.file_exists(file):continue
		exists=true
		var snapshot:=_read(file)
		if not snapshot:continue
		valid=true
		if not suffix:primary=snapshot
		_merge(_records,snapshot.records)
	if exists and not valid:
		_opened=false
		error="Couldn’t read your achievements. The profile files are untouched."
	elif valid:
		recovered=not primary or primary.records!=_records
	return error

static func _merge(into:Dictionary,source:Dictionary):
	for key in source:
		var prior:Array=into.get(key,[0,0,0])
		var next:Array=source[key]
		if next[0]>prior[0] or (next[1]>0 and next[1]<prior[1]):into[key]=next.duplicate()

static func _read(file:String)->Dictionary:
	var f:=FileAccess.open(file,FileAccess.READ)
	if f==null:return {}
	if f.get_length()<8 or f.get_length()>LIMIT or f.get_32()!=f.get_length()-4:return {}
	f.seek(0)
	var item:Variant=f.get_var(false)
	f.close()
	if not item is Dictionary or item.size()!=2 or item.get("version")!=VERSION or not item.get("records") is Dictionary:return {}
	var records:Dictionary=item.records
	if records.size()>List.BADGES.size():return {}
	for id in records:
		if not id is String or id not in List.BADGES:return {}
		var rec:Variant=records[id]
		if not rec is Array or rec.size()!=3 or not rec[0] is int or not rec[1] is int or not rec[2] is int:return {}
		var goal:int=List.BADGES[id][3]
		if rec[0]<=0 or rec[0]>goal or (rec[0]==goal)!=(rec[1]>0):return {}
		if rec[1]<0 or rec[1]>253402214399 or rec[2]<-840 or rec[2]>840:return {}
		if rec[1]==0 and rec[2]!=0:return {}
	return item

# Windows can interrupt rotation with a valid, newer temporary file next
# to the primary. Never truncate a copy that holds unique earned progress.
static func _draft(dst:String)->String:
	var a:=dst+".tmp"
	var b:=dst+".next"
	if not FileAccess.file_exists(a):return a
	if not FileAccess.file_exists(b):return b
	var base:={}
	for file in [dst,dst+".bak"]:
		_merge(base,_read(file).get("records",{}))
	for pair in [[a,b],[b,a]]:
		var safe:=base.duplicate()
		_merge(safe,_read(pair[1]).get("records",{}))
		var all:=safe.duplicate()
		_merge(all,_read(pair[0]).get("records",{}))
		if all==safe:return pair[0]
	return ""

func _write(records:Dictionary)->String:
	if not _path:return ""
	var dst:=ProjectSettings.globalize_path(_path)
	var tmp:=_draft(dst)
	if not tmp:return "Couldn’t combine the achievement backups. All copies are safe."
	var payload:={"version":VERSION,"records":records}
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:return "Couldn’t save achievements. Check free space."
	var ok:=f.store_var(payload)
	f.flush()
	var code:=f.get_error()
	f.close()
	if not ok or code!=OK or _read(tmp)!=payload:return "Couldn’t verify the new achievements file."
	if FileAccess.file_exists(dst) and _read(dst):
		if DirAccess.rename_absolute(dst,dst+".bak")!=OK:return "Couldn’t update the achievements backup."
	if DirAccess.rename_absolute(tmp,dst)!=OK:return "Couldn’t finish saving achievements."
	# Only retire an interrupted candidate once its full contents are saved.
	for leftover in [dst+".tmp",dst+".next"]:
		if FileAccess.file_exists(leftover):
			var active:=records.duplicate()
			_merge(active,_read(leftover).get("records",{}))
			if active==records:DirAccess.remove_absolute(leftover)
	recovered=false
	return ""

func record_saved_career(d:Dictionary):
	# Season calls this once a validated, playable career is durably saved.
	# Keep a failed profile transaction pending, even if a new run starts.
	if not _opened or d.get("version")!=5:return
	if not _pending and _records.size()==List.BADGES.size() and count()==List.BADGES.size():return
	var counters:=Evidence.progress(d)
	var stamp:=0
	var bias:=0
	# Dot-assigned evidence flags can be StringNames. Persist the catalog's
	# canonical String IDs so strict validation also works in a fresh process.
	for id in List.BADGES:
		if id not in counters:continue
		var goal:int=List.BADGES[id][3]
		var best:=clampi(counters[id],0,goal)
		if best<=_pending.get(id,_records.get(id,[0]))[0]:continue
		if best==goal and not stamp:
			stamp=maxi(1,int(Time.get_unix_time_from_system()))
			bias=Time.get_time_zone_from_system().bias
		_pending[id]=[best,stamp if best==goal else 0,bias if best==goal else 0]
	flush_pending()

func has_pending()->bool:
	return not _pending.is_empty()

func flush_pending()->bool:
	if not _pending:return true
	var next:=_records.duplicate(true)
	_merge(next,_pending)
	error=_write(next)
	if error:return false
	for id in List.BADGES:
		if id in _pending and _pending[id][1] and not _records.get(id,[0,0])[1]:_unlocks.append(id)
	_records=next
	_pending.clear()
	return true
