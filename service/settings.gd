extends ConfigFile
## One owner for options, key bindings, narration history and the framed print.
## Only independently reopened, valid copies reach .tmp. A crash during
## promotion leaves that copy readable. Scratch (.stage) is never trusted.
const Bindings=preload("res://ui/bindings.gd")
const PATH:="user://preferences.cfg"
const MAX_BYTES:=131072
const UNSAVED:="Options couldn't be saved. We'll retry on the next change or when you quit."
signal failure_changed

var error:=""
var failed:=false
var buffered:=false
var pending:bool:
	get:return buffered or failed
var _path:=""
var _saved:=""

static func _accept(section:String,key:String,value:Variant)->bool:
	match section:
		"play":
			if key=="speed":return (value is float or value is int) and is_finite(float(value))
			if key=="keys":return Bindings.valid(value)
			if key in ["muted","reduced","assist","coach","read_aloud","subtitles"]:return value is bool
		"video":
			if key=="fullscreen":return value is bool
			if key in ["quality","limit"]:return value is int
		"mix":
			if key in ["Guidance","Music","Tools","Street","Interface","Voices"]:return value is int
		"radio":
			if key in ["channel","track"]:return value is int
			if key in ["paused","repeat"]:return value is bool
		"gallery":
			if key=="framed":return value is String
		"player":
			if key=="campaign":return value is int
			if key=="heard":
				if not value is Array:return false
				for id in value:
					if not id is String:return false
	return true

# ConfigFile can accept a chopped final key and log errors for open values.
# Reject those before parsing. Keep quoting, comments and nested values opaque.
static func _complete(text:String)->bool:
	var depth:=0
	var quoted:=false
	var escaped:=false
	var comment:=false
	var assigned:=false
	var last:=""
	for c in text+"\n":
		if quoted:
			if escaped:escaped=false
			elif c=="\\":escaped=true
			elif c=='"':quoted=false
		elif c=="\n":
			comment=false
			if depth or last=="=":continue
			if last and last!="]" and not assigned:return false
			assigned=false
			last=""
		elif comment or c==";":comment=true
		elif c in " \t\r":continue
		elif c=='"':
			quoted=true
			if not depth:last=c
		elif c in "[{(":depth+=1
		elif c in "]})":
			depth-=1
			if depth<0:return false
			if not depth:last=c
		elif not depth:
			last=c
			if c=="=":assigned=true
	return not quoted and depth==0 and last!="="

static func _snapshot(path:String)->ConfigFile:
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file:return null
	var size:=file.get_length()
	if size==0 or size>MAX_BYTES:return null
	var raw:=file.get_as_text()
	file.close()
	var cfg:=ConfigFile.new()
	if not _complete(raw) or cfg.parse(raw)!=OK or cfg.get_sections().is_empty():return null
	return cfg

# Leave good and unfamiliar fields intact when a single setting is unreadable.
static func _sanitize(cfg:ConfigFile)->bool:
	var intact:=true
	for section in cfg.get_sections():
		for key in cfg.get_section_keys(section):
			if not _accept(section,key,cfg.get_value(section,key)):
				cfg.erase_section_key(section,key)
				intact=false
	return intact

func read(path:=PATH)->bool:
	if pending:return false
	if OS.get_cmdline_user_args().has("--fixture"):
		var local:=ProjectSettings.globalize_path(path).simplify_path().to_lower()
		if local.begins_with(ProjectSettings.globalize_path(PATH).to_lower()):return false
	clear()
	_path=path
	_saved=""
	error=""
	var current:=_snapshot(path+".tmp")
	if current and _sanitize(current):
		error="Options restored after an interrupted save."
	else:
		current=_snapshot(path)
	if not current or not _sanitize(current):
		var previous:=_snapshot(path+".bak")
		if previous and _sanitize(previous):
			current=previous
			error="Options restored from the previous save."
		elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".tmp"):
			error="Some options couldn't be read. Defaults are in use."
	if not current:return false
	_saved=current.encode_to_text()
	return parse(_saved)==OK

# Keep an unreadable original for recovery, even if that happened before.
func _archive(path:String)->bool:
	var target:=path+".unreadable"
	var index:=1
	while FileAccess.file_exists(target):
		target=path+".unreadable."+str(index)
		index+=1
	return DirAccess.rename_absolute(path,target)==OK

func _promote(tmp:String)->bool:
	var bak:=_path+".bak"
	if DirAccess.dir_exists_absolute(_path):return false
	if FileAccess.file_exists(_path):
		var current:=_snapshot(_path)
		if not current or not _sanitize(current):
			if not _archive(_path):return false
		else:
			if DirAccess.dir_exists_absolute(bak):return false
			if FileAccess.file_exists(bak):
				var previous:=_snapshot(bak)
				if (not previous or not _sanitize(previous)) and not _archive(bak):return false
			if DirAccess.rename_absolute(_path,bak)!=OK:return false
	return DirAccess.rename_absolute(tmp,_path)==OK

func _commit(candidate:String)->bool:
	var tmp:=_path+".tmp"
	if DirAccess.dir_exists_absolute(tmp):return false
	if FileAccess.file_exists(tmp):
		# Finish an earlier, verified write without opening it for writing.
		var prior:=_snapshot(tmp)
		if prior and _sanitize(prior):
			if not _promote(tmp):return false
			if prior.encode_to_text()==candidate:return true
		elif not _archive(tmp):return false
	var stage:=_path+".stage"
	if candidate.length()>MAX_BYTES or DirAccess.dir_exists_absolute(stage) or save(stage)!=OK:return false
	var check:=_snapshot(stage)
	if not check or not _sanitize(check) or check.encode_to_text()!=candidate:return false
	if DirAccess.rename_absolute(stage,tmp)!=OK:return false
	return _promote(tmp)

func flush()->bool:
	buffered=false
	var candidate:=encode_to_text()
	if candidate==_saved and not failed:return true
	var was_failed:=failed
	failed=_path.is_empty() or not _commit(candidate)
	if failed:
		error=UNSAVED
	else:
		_saved=candidate
		error=""
	if was_failed!=failed:failure_changed.emit()
	return not failed
