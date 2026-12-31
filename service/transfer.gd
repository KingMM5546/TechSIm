extends RefCounted
## The current run lives in this build's private user directory. Older game
## files are read only. The menu asks before copying any campaign data.
const Journal=preload("res://shop/journal.gd")
const PREVIOUS:="TechSim - Build 3/home.save"

static func previous_path()->String:
	return OS.get_user_data_dir().get_base_dir().path_join(PREVIOUS)

static func any_copy(path:String)->bool:
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix):return true
	return false

static func inspect(source:String)->Dictionary:
	if not any_copy(source):return {}
	var old:=Journal.load_good(source)
	if old.is_empty() or old.data.version!=5:
		return {"error":"Build 3 found, but its save could not be verified. The original files are untouched."}
	var d:Dictionary=old.data
	if d.phase=="ended":return {"error":"Your Build 3 lease ended. Choose Play to start a new run here."}
	return {"error":"","day":d.day,"tech":d.tech,"cents":d.cents,"phase":d.phase,"paid":d.books.paid,
		"tickets":d.jobs.size(),"rep":d.rep,"backup":old.recovered,"time":d.time,"seed":d.seed_value,"snapshot":var_to_bytes(d)}

static func transfer(source:String,destination:String,preview:Dictionary)->String:
	if preview.is_empty() or preview.get("error","Invalid"):
		return "There is no verified Build 3 save to copy."
	if any_copy(destination):
		return "Build 4 already has a save. Restart to read it."
	var old:=Journal.load_good(source)
	if old.is_empty() or old.data.version!=5 or old.data.phase=="ended" or var_to_bytes(old.data)!=preview.get("snapshot"):
		return "The previous run changed. Check its details and try again."
	# Use the current save validator and an atomic, verified write. No copy
	# or rename operation ever has the Build 3 file as its destination.
	var err:=Journal.write(destination,old.data)
	if err:return err
	var restored:=Journal.load_good(destination)
	if restored.is_empty() or restored.data!=old.data:
		return "Couldn't verify the imported run. Your original is still safe."
	return ""
