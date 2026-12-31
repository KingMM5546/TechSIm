extends SceneTree
## Deterministic checks of the interval and model invariants. No scene adapter.
const Seam=preload("res://bench/seam.gd")
const Profile=preload("res://bench/seam_profile.gd")
const Pad=preload("res://bench/repair.gd")
const Fit=preload("res://bench/service.gd")
var errors:=0
var checks:=0

func expect(ok:bool,description:String):
	checks+=1
	if ok: return
	errors+=1
	if errors<=10: print("FAIL ",description)

func ticket(kind:String) -> Dictionary:
	var r:=Pad.fresh() if kind=="pad" else Fit.fresh(kind)
	r.stage="loosen"
	r.turns=[0,0,0,0]
	return r

func valid(r:Dictionary) -> bool:
	return Fit.valid(r) if r.has("kind") else Pad.valid(r,Pad.layout())

func command(r:Dictionary,id:String) -> bool:
	if r.has("kind"): return Fit.apply(r,id,"pick",true,false,"",360.,-1,{})[0]
	return Pad.apply(r,id,"pick",true,false,"",360.,-1)[0]

func invariants(kind:String):
	var r:=ticket(kind)
	var f:=Seam.new()
	expect(valid(r),kind+" original")
	for bad in [0,{},false,{"start":1,"span":3,"extra":4},{"start":0,"span":"x"},{"start":0,"span":0},{"start":false,"span":1},{"start":-1,"span":1},{"start":Seam.LENGTH,"span":4},{"start":4,"span":Seam.LENGTH}]:
		r.seam=bad
		expect(not valid(r),kind+" reject malformed progress")
	r.erase("seam")
	for bad in [true,1,"yes",{}]:
		r.seam_run=bad
		expect(not valid(r),kind+" premature or malformed one-stroke award")
	r.erase("seam_run")
	r.turns[1]=1
	expect(not f.begin(r,22,true),kind+" screwed")
	r.seam={"start":0,"span":45}
	expect(not valid(r),kind+" no release under screws")
	r.erase("seam")
	r.turns[1]=0
	expect(not f.advance(r,242),kind+" no motion without insertion")
	expect(f.begin(r,45,true),kind+" begin")
	for j in [45,-1,Seam.LENGTH,1800,9327]:
		f.advance(r,j)
		expect(not r.has("seam"),kind+" no jump or idle count")
	expect(f.advance(r,17) and f.advance(r,Seam.LENGTH-12),kind+" wrap before zero")
	expect(Seam.span(r)==57 and Seam.start(r)==Seam.LENGTH-12,kind+" wrapped span")
	expect(f.advance(r,73) and Seam.span(r)==85,kind+" extend other end")
	expect(f.advance(r,30) and Seam.span(r)==85,kind+" overlap ignored")
	expect(not f.begin(r,881,true),kind+" no disconnected segment")
	expect(f.begin(r,73,true) and not f.single,kind+" resume is not a single stroke")
	expect(valid(r),kind+" while tracing")
	var before:=r.duplicate(true)
	expect(not command(r,"rear") and r==before,kind+" incomplete cannot commit")
	for i in range(1,Seam.LENGTH,157):
		if not f.advance(r,(73+i)%Seam.LENGTH):
			expect(false,kind+" route interrupted")
			break
		if f.complete: break
	f.advance(r,67)
	expect(f.complete and f.consume(r) and not f.consume(r),kind+" complete once")
	expect(command(r,"rear") and valid(r),kind+" committed")
	r.seam_run=true
	expect(valid(r),kind+" single stroke achievement field")
	r.seam={"start":0,"span":45}
	expect(not valid(r),kind+" stale progress while inside")
	var path:=Profile.new(kind)
	expect(path.rim.size()==Profile.SAMPLES and path.clips.size()>=6,kind+" complete shell shape")
	expect(path.rim[0].x==0. or absf(path.rim[0].x)<.001,kind+" starts at mid shoulder")

func _initialize():
	if "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for kind in ["pad"]+Fit.STEPS.keys(): invariants(kind)
	# Every corner of the ring, both directions, uneven motion and overlap.
	var random:=RandomNumberGenerator.new()
	random.seed=9742
	for i in 400:
		var r:=ticket("pad")
		var f:=Seam.new()
		var start:=random.randi_range(0,Seam.LENGTH-1)
		var sign_dir:=1 if i%2==1 else -1
		f.begin(r,start,true)
		var total:=0
		while total<Seam.LENGTH:
			var dt:=random.randi_range(4,954)
			total+=dt
			var at:=posmod(start+sign_dir*total,Seam.LENGTH)
			expect(f.advance(r,at),"accept uninterrupted movement")
			expect(f.complete==(total>=Seam.LENGTH),"exact completion")
			if f.complete: break
			f.advance(r,posmod(at-sign_dir*dt,Seam.LENGTH))
			f.advance(r,at)
			expect(Seam.span(r)==total,"backtracking pays nothing")
		expect(f.complete and f.single,"complete trace")
	print("RULES ",checks," checks, ",errors," errors")
	quit(1 if errors else 0)
