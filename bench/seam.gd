extends RefCounted
## One connected interval on a ring. The ticket owns released distance. The
## temporary pointer owns only its current position, never a count of events.
## No pixels, nodes or view-dependent coordinates are written into a save.
const LENGTH := 13824 # 384 contour samples, 36 subdivisions per segment.
const HALF := LENGTH >> 1
const MAX_STEP := 1382

var head := -1
var changed := false
var single := false
var complete := false

static func eligible(r:Dictionary) -> bool:
	return r.stage=="loosen" and r.turns.count(0)==4

static func valid(r:Dictionary) -> bool:
	if r.has("seam_run"):
		if not r.seam_run is bool: return false
		if r.seam_run and (r.stage in ["diagnose","isolate"] or (r.stage=="loosen" and r.reopens==0)): return false
	if not r.has("seam"): return true
	if not eligible(r) or not r.seam is Dictionary or r.seam.size()!=2: return false
	var at:Variant=r.seam.get("start")
	var n:Variant=r.seam.get("span")
	return at is int and at>=0 and at<LENGTH and n is int and n>0 and n<LENGTH

static func span(r:Dictionary) -> int:
	return r.seam.span if r.has("seam") else 0

static func start(r:Dictionary) -> int:
	return r.seam.start if r.has("seam") else 0

static func end(r:Dictionary) -> int:
	return (start(r)+span(r))%LENGTH

static func delta(a:int,b:int) -> int:
	return posmod(b-a+HALF,LENGTH)-HALF

static func contains(r:Dictionary,at:int) -> bool:
	return r.has("seam") and posmod(at-start(r),LENGTH)<=span(r)

func begin(r:Dictionary,at:int,manual:bool) -> bool:
	if not eligible(r) or at<0 or at>=LENGTH: return false
	if r.has("seam") and not contains(r,at): return false
	head=at
	changed=false
	single=manual and not r.has("seam")
	complete=false
	return true

func advance(r:Dictionary,at:int,closure:int=0) -> bool:
	if head<0 or complete or at<0 or at>=LENGTH or not eligible(r): return false
	var step:=delta(head,at)
	if absi(step)>MAX_STEP: return false
	if step==0: return true
	var n:=span(r)
	var a:=start(r) if n else head
	var offset:=posmod(head-a,LENGTH)
	if offset>n: return false
	head=at
	var next:=offset+step
	if next>=0 and next<=n: return true # crossing our own work
	if next<0:
		a=posmod(a+next,LENGTH)
		n-=next
	else:
		n=next
	changed=true
	# A true return to the insertion point, allowing at most half a percent
	# of slack for the thickness of the blade at the last released clip.
	complete=n>=LENGTH-clampi(closure,0,69)
	if not complete: r.seam={"start":a,"span":n}
	return true

func consume(r:Dictionary) -> bool:
	if not complete or not eligible(r) or not r.has("seam"): return false
	complete=false
	r.erase("seam")
	return true
