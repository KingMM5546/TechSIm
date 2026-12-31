extends RefCounted
## Specialist contract public boundary. See build/four/specialist/PLAN.md.
## Only this module commits repairs. Scene code translates gestures into
## commands. The outer Season owns the active contract, cash and settlement.
const Kit=preload("res://specialists/instruments.gd")
const Lab=preload("res://specialists/calibration.gd")
const VERSION:=1
const ALL:=7
const MAX_REV:=1000000000000
const INT_FIELDS:=["v","roll","rev","survey","locks","scans","marked","refused","tray","fixed","slips","proof"]
const BOOL_FIELDS:=["tech","isolated","open","signed"]
const COMMANDS:={
	"run":["at","to"],"plug":["to"],"turn":["at","to"],"case":["to"],
	"scan":["at","to"],"select":["to"],"sign":[],
	"lift":["at"],"seat":["at"],"adjust":["at","handle","to"],"bond":["at"]
}

static func models(group:int)->Array:
	return Kit.ORDER[group].duplicate() if group>=1 and group<=4 else []

static func tier(id:String)->int:
	return Kit.tier(id)

static func label(id:String)->String:
	return Kit.DATA[id][1] if Kit.DATA.has(id) else ""

static func description(id:String,roll:int)->String:
	if not Kit.allowed(id,roll):return ""
	if roll%3==0 and id!="beacon":
		var failing:=Kit.failing(id,Kit.faults(id,roll))
		var at:=Kit.draw(id,roll,128,3)
		while not (failing&(1<<at)):at=(at+1)%3
		var stimulus:=Kit.mark(id,at)
		match id:
			"loop":return "The reel lags badly on %s. Sounds like a long night."%stimulus
			"glow":return "We're missing some light. %s looked especially dim."%stimulus
			"vista":return "Could you look at the slide gate? %s came out very dark."%stimulus
			"gust":return "Try the air stand. %s couldn't get the cups up to speed."%stimulus
			"level":return "We tried a %s slope. The needle disagrees with the survey."%stimulus
			"pen":return "I don't trust the storm trace anymore. %s was short on paper."%stimulus
			"iris":return "There's a deep drop at %s. Our calibration stars disappeared."%stimulus
			"halo":return "When I asked for %s, the sample stopped short."%stimulus
			"sun":return "Can you check the hinge? At %s the array barely charged."%stimulus
			"whorl":return "The tiles say %s should cast more shadows than we're seeing."%stimulus
			"reef":return "The dream went quiet at %s. Could you wake the lights?"%stimulus
			"atlas":return "The old chart says there's a gap in the sky at %s."%stimulus
	return Kit.DATA[id][2]

static func forecast(id:String,roll:int)->String:
	return Kit.DATA[id][3] if Kit.allowed(id,roll) else ""

static func fresh(id:String,roll:int,tech:bool)->Dictionary:
	if not Kit.allowed(id,roll):return {}
	return {"v":VERSION,"id":id,"roll":roll,"tech":tech,"rev":0,
		"survey":0,"isolated":false,"locks":0,"open":false,
		"scans":0,"marked":0,"refused":0,"signed":false,"tray":-1,
		"work":[0,0,0],"fixed":0,"slips":0,"proof":0}

static func progress(s:Dictionary)->String:
	if not valid(s):return ""
	if s.proof==ALL:return "Verified"
	if s.fixed==Kit.faults(s.id,s.roll):
		if s.isolated:return "Reassembly"
		return "Retest   %d / 3"%Kit.count(s.proof)
	if s.signed:return "Restored   %d / %d"%[Kit.count(s.fixed),Kit.count(Kit.faults(s.id,s.roll))]
	if s.scans or s.open:return "Inspection   %d / 3"%Kit.count(s.scans)
	if s.isolated:return "Isolated"
	if s.survey:return "Bench tests   %d / 3"%Kit.count(s.survey)
	return "On the bench"

static func solved(s:Dictionary)->bool:
	return valid(s) and s.proof==ALL

static func mistakes(s:Dictionary)->int:
	return Kit.count(s.slips)+Kit.count(s.refused) if valid(s) else 0

static func lock_count(id:String)->int:
	if id=="beacon":return 4
	return 3 if tier(id)==4 or id in ["gust","iris"] else 2

static func full_mask(id:String)->int:
	return (1<<lock_count(id))-1

static func min_trials(s:Dictionary)->int:
	return 2 if s.tech else 1

static func min_scans(s:Dictionary)->int:
	return 3 if s.id=="beacon" else (2 if s.tech and tier(s.id)>1 else 1)

static func matches(s:Dictionary,guess:int)->bool:
	var actual:=Kit.faults(s.id,s.roll)
	var current_fails:=Kit.failing(s.id,actual)
	var predicted:=Kit.failing(s.id,guess)
	return ((actual^guess)&s.scans)==0 and ((current_fails^predicted)&s.survey)==0

static func candidates(s:Dictionary)->int:
	var remaining:=0
	for bits:int in Kit.pool(s.id):
		if matches(s,bits):remaining+=1
	return remaining

static func failed(s:Dictionary)->int:
	return s.survey&Kit.failing(s.id,Kit.faults(s.id,s.roll))

# Keep the original acceptance rules for records made by older saves.
# The additional Cozy comparison below applies only to new signatures.
static func _recorded_evidence(s:Dictionary)->String:
	if not failed(s):return "Reproduce a weak output with the cover fitted."
	if Kit.count(s.survey)<min_trials(s):return "Try a second setting with the cover fitted."
	if Kit.count(s.scans)<min_scans(s):
		var unit:="one module" if min_scans(s)==1 else "%d different modules"%min_scans(s)
		return "Read %s with the %s."%[unit,Kit.TOOLS[tier(s.id)].to_lower()]
	if s.tech and candidates(s)>1:return "More than one explanation still fits. Scan another module."
	return ""

# Prefer a scan that splits the possible fault sets as evenly as possible.
# Only recorded strong/weak paths and module readings affect this choice.
static func _comparison(s:Dictionary)->String:
	var total:=0
	var hits:=[0,0,0]
	for mask:int in Kit.pool(s.id):
		if not matches(s,mask):continue
		total+=1
		for slot in 3:
			if mask&(1<<slot):hits[slot]+=1
	var best:=-1
	var gain:=0
	for slot in 3:
		if s.scans&(1<<slot):continue
		var split:=mini(hits[slot],total-hits[slot])
		if split>gain:
			gain=split
			best=slot
	if best<0:return ""
	return "%d fault sets fit. Scan %s to narrow the search."%[total,Kit.CODES[best]]

static func next_evidence(s:Dictionary)->String:
	var needed:=_recorded_evidence(s)
	if needed or s.tech or s.signed:return needed
	return _comparison(s)

static func valid(s:Dictionary)->bool:
	if s.size()!=INT_FIELDS.size()+BOOL_FIELDS.size()+2:return false
	for k in INT_FIELDS:
		if not s.get(k) is int:return false
	for k in BOOL_FIELDS:
		if not s.get(k) is bool:return false
	if not s.get("id") is String or not Kit.allowed(s.id,s.roll):return false
	if s.v!=VERSION or s.rev<0 or s.rev>MAX_REV:return false
	if not s.get("work") is Array or s.work.size()!=3:return false
	for k in ["survey","scans","marked","fixed","slips","proof"]:
		if s[k]<0 or s[k]>ALL:return false
	if s.locks<0 or s.locks>full_mask(s.id):return false
	if s.tray < -1 or s.tray>2 or s.refused<0 or s.refused>254 or s.refused%2:return false
	if s.locks and not s.isolated:return false
	if s.open and s.locks!=full_mask(s.id):return false
	if s.tray!=-1 and not s.open:return false
	var causes:=Kit.faults(s.id,s.roll)
	if s.refused&(1<<causes):return false
	if s.signed and s.marked!=causes:return false
	if s.signed or s.refused:
		if _recorded_evidence(s):return false
	if (s.fixed or s.slips) and not s.signed:return false
	if ((s.fixed|s.slips)&causes)!=(s.fixed|s.slips):return false
	for p in 3:
		var tool:=Kit.repair(s.id,p)
		var n:Variant=s.work[p]
		if not n is int or n<0 or n>Lab.ceiling(tool):return false
		if n>0 and (not s.signed or not (causes&(1<<p))):return false
		if (s.fixed&(1<<p)) and n!=Lab.target(s,p):return false
		if (s.slips&(1<<p)) and tool=="clean" and not n:return false
	if s.proof and (s.fixed!=causes or s.isolated):return false
	return s.rev>=_minimum_edits(s)

static func _minimum_edits(s:Dictionary)->int:
	# The token is monotonic. A save containing more evidence, signed work
	# and physical disassembly than its revision allows cannot be resumed.
	# Count only unavoidable steps. A player can always make extra moves.
	var floor_rev:=Kit.count(s.survey)+Kit.count(s.scans)+Kit.count(s.proof)
	if s.open or s.scans or s.marked or s.refused or s.signed:
		var n:=lock_count(s.id)
		floor_rev+=2+n # power off, release each keeper and lift
		if not s.open:floor_rev+=1+n-Kit.count(s.locks)+int(not s.isolated)
	else:floor_rev+=int(s.isolated)+Kit.count(s.locks)
	floor_rev+=2*Kit.count(s.refused)+int(s.signed)
	if (s.marked or s.refused) and not s.refused&(1<<s.marked):floor_rev+=1
	floor_rev+=Kit.count(s.fixed)+Kit.count(s.slips)
	for p in 3:
		var work:int=s.work[p]
		if not work and s.tray!=p and not (s.slips&(1<<p)):continue
		floor_rev+=1 if s.tray==p else 2
		match Kit.repair(s.id,p):
			"clean":floor_rev+=Kit.count(work)
			"weave","bridge":floor_rev+=work
			_:floor_rev+=int(work>0)
	return floor_rev

# A token belongs to one input edge. Reject it after any intervening edit.
# Controllers capture this value on press and commit after a valid release.
static func request(s:Dictionary,op:String,at:=-1,to:=-1,handle:=-1)->Dictionary:
	var out:={"op":op,"rev":s.get("rev",-1)}
	if at>=0:out.at=at
	if to>=0:out.to=to
	if handle>=0:out.handle=handle
	return out

static func act(s:Dictionary,c:Dictionary)->String:
	if not valid(s):return "Check the instrument record."
	if s.proof==ALL:return "This instrument has passed its final checks."
	if not c.get("op") is String or not COMMANDS.has(c.op):return "Choose a known service action."
	if not c.get("rev") is int or c.rev!=s.rev:return "The instrument changed. Try again."
	var fields:Array=COMMANDS[c.op]
	if c.size()!=fields.size()+2:return "Check the service tool."
	for k in fields:
		if not c.get(k) is int or c[k]<0 or c[k]>1000:return "Check the service setting."
	if c.has("at") and c.at>=(lock_count(s.id) if c.op=="turn" else 3):return "Choose a point on the instrument."
	var after:=s.duplicate(true)
	var problem:=_apply(after,c)
	if problem:return problem
	if after==s:return ""
	after.rev+=1
	if not valid(after):return "That move would damage the service record."
	s.merge(after,true)
	return ""

static func _apply(s:Dictionary,c:Dictionary)->String:
	var causes:=Kit.faults(s.id,s.roll)
	match c.op:
		"run":
			if s.isolated:return "Refit the bay and connect the test stand."
			if c.to!=Kit.input(s.id,c.at):return "Bring the control to a marked setting."
			if s.fixed==causes:s.proof|=1<<c.at
			elif not s.signed:s.survey|=1<<c.at
		"plug":
			if c.to>1 or bool(c.to)==s.isolated:return "Check the isolator position."
			if s.locks:return "Secure the cover before connecting the stand."
			s.isolated=bool(c.to)
			s.proof=0
		"turn":
			if not s.isolated:return "Disconnect the test stand first."
			if s.open:return "Fit the cover before turning a keeper."
			var bit:int=1<<c.at
			if c.to>1 or bool(c.to)==bool(s.locks&bit):return "Turn the keeper the other way."
			s.locks^=bit
		"case":
			if not s.isolated or s.locks!=full_mask(s.id):return "Release every keeper before lifting the cover."
			if c.to>1 or bool(c.to)==s.open:return "Check the cover position."
			if s.tray!=-1:return "Return the lifted module to its bay."
			s.open=bool(c.to)
		"scan":
			if not s.open or s.tray!=-1:return "Fit every module and leave the cover off."
			if c.to!=Kit.pole(s.id,s.roll,c.at):return "Align the two marks to lock the reading."
			if not s.signed:s.scans|=1<<c.at
		"select","sign":
			if not s.open or s.tray!=-1:return "Expose the three installed modules first."
			if s.signed:return "Your diagnosis is already on file."
			if c.op=="select":
				if c.to>ALL:return "Choose modules on this board."
				s.marked=c.to
				return ""
			if not s.marked:return "Mark the modules you suspect."
			var reason:=next_evidence(s)
			if reason:return reason
			if s.marked==causes:s.signed=true
			else:s.refused|=1<<s.marked
		"lift":
			if not s.open or s.tray!=-1:return "Lift one part at a time from the open bay."
			s.tray=c.at
		"seat":
			if c.at!=s.tray:return "Use the original socket."
			s.tray=-1
		"adjust","bond":
			if not s.signed:return "Record your diagnosis before changing a module."
			if s.tray!=c.at:return "Lift the module onto the service cradle."
			var bit:int=1<<c.at
			if not (causes&bit):return "That module passed its checks."
			if s.fixed&bit:return "This part is already calibrated."
			if c.op=="adjust":return Lab.move(s,c.at,c.handle,c.to)
			if s.work[c.at]==Lab.target(s,c.at):s.fixed|=bit
			elif s.work[c.at] or Kit.repair(s.id,c.at)!="clean":s.slips|=bit
			else:return "Clean the contacts before checking them."
	return ""

