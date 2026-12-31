extends RefCounted
## Bindings are a sparse map of original key -> physical key, shared on foot
## and at the bench. Keep Esc, focus traversal and editing shortcuts intact.
const GROUPS = {
	"Garage": [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_M],
	"Bench": [KEY_1, KEY_2, KEY_3, KEY_4, KEY_SPACE, KEY_Q, KEY_L, KEY_H],
	"Views": [KEY_G, KEY_X, KEY_C, KEY_T, KEY_R, KEY_B, KEY_J, KEY_U, KEY_V, KEY_I]
}
const TITLES = {
	KEY_W:"Forward", KEY_A:"Left  /  Arrange", KEY_S:"Back", KEY_D:"Right  /  Drawer",
	KEY_E:"Interact", KEY_M:"Mute", KEY_1:"Driver", KEY_2:"Nylon pick", KEY_3:"Tweezers",
	KEY_4:"Probes", KEY_SPACE:"Empty hand", KEY_Q:"Other drawer", KEY_L:"Lamp",
	KEY_H:"Target guide", KEY_G:"Tests", KEY_X:"Focus device", KEY_C:"Microscope",
	KEY_T:"Whole table", KEY_R:"Reset view", KEY_B:"Supply caddy", KEY_J:"Job sheet", KEY_U:"Reopen", KEY_V:"Parts view", KEY_I:"Inspect a part"
}

static func logical(bindings:Dictionary,key:int)->int:
	if bindings.is_empty(): return key
	var orig=bindings.find_key(key)
	if orig!=null: return orig
	return KEY_NONE if bindings.has(key) else key

# A scope dial and a photo shutter advertise fixed local controls. Let
# those controls, editing keys and focused buttons win over an overlapping
# mute binding. A free key still reaches the mixer's global shortcut.
static func local_control(mode:String,code:int)->bool:
	if mode in ["intro","walk","bench"]:return false
	if code in [KEY_SPACE,KEY_RIGHT,KEY_LEFT,KEY_UP,KEY_DOWN]:return true
	match mode:
		"wavebench":return code in [KEY_R,KEY_A,KEY_B] or code>=KEY_1 and code<=KEY_6
		"photo":return code in [KEY_H,KEY_R,KEY_G]
		"micro":return code in [KEY_A,KEY_B,KEY_T,KEY_G,KEY_S,KEY_C] or code>=KEY_1 and code<=KEY_5
		"studio":return code>=KEY_1 and code<=KEY_6
	return false

static func mute_event(g,e:InputEventKey)->bool:
	var raw:int=e.physical_keycode if e.physical_keycode else e.keycode
	var keymap:Dictionary=g.bindings if "bindings" in g else {}
	if logical(keymap,raw)!=KEY_M:return false
	if g.mode=="specialist" and "specialist" in g and is_instance_valid(g.specialist):
		return not g.specialist.owns_arrow(raw)
	return not local_control(g.mode,e.keycode if e.keycode else raw)

static func label(bindings:Dictionary,original:int)->String:
	return OS.get_keycode_string(bindings.get(original,original))

static func cap(text:String)->String:
	match text:
		"Left":return "←"
		"Right":return "→"
		"Up":return "↑"
		"Down":return "↓"
	return text

static func allowed(code:int)->bool:
	return (code>=KEY_A and code<=KEY_Z) or (code>=KEY_0 and code<=KEY_9) or code in [KEY_SPACE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]

static func valid(bindings:Variant)->bool:
	if not bindings is Dictionary: return false
	for key in bindings:
		if not key is int or not TITLES.has(key) or not bindings[key] is int or not allowed(bindings[key]): return false
	var assigned:=[]
	for key in TITLES:
		var value:int=bindings.get(key,key)
		if value in assigned: return false
		assigned.append(value)
	return true

static func assign(bindings:Dictionary,original:int,code:int)->String:
	if not TITLES.has(original) or not allowed(code):
		return "Choose a letter, digit, arrow key or Space. Esc cancels."
	var used:=logical(bindings,code)
	if used==original: return ""
	if TITLES.has(used): bindings[used]=bindings.get(original,original)
	bindings[original]=code
	for key in bindings.keys():
		if bindings[key]==key: bindings.erase(key)
	return ""

static func hints(bindings:Dictionary,text:String)->String:
	if bindings.is_empty(): return text
	var match_key:=RegEx.new()
	match_key.compile("\\b(?:WASD|Space|1[–-][34]|[A-Z]|[1-4](?= +[A-Za-z]))\\b")
	var output:=""
	var last:=0
	for token in match_key.search_all(text):
		var original:=token.get_string()
		var value:=original
		if original=="WASD":
			var move:=[]
			var long_key:=false
			for key in [KEY_W,KEY_A,KEY_S,KEY_D]:
				var text_key:=label(bindings,key)
				long_key=long_key or text_key.length()>1
				move.append(text_key)
			value=(" / " if long_key else "").join(move)
		elif original.begins_with("1") and original.length()==3:
			var keys:=[]
			for i in int(original[2]): keys.append(label(bindings,KEY_1+i))
			value="/".join(keys)
		elif original!="A" or token.get_start()>0 or text.begins_with("A  "):
			var key:=OS.find_keycode_from_string(original)
			if bindings.has(key): value=label(bindings,key)
		output+=text.substr(last,token.get_start()-last)+value
		last=token.get_end()
	return output+text.substr(last)
