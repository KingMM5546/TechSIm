extends SceneTree
## No room, tickets or campaign are created by this property test.
const Lab=preload("res://ui/exhibits_sim.gd")
var checks:=0
var errors:=0
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		if errors<8:printerr("FAIL ",what)
		errors+=1

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	run.call_deferred()

static func route(start:Vector2i,target:Vector2i)->Array:
	var pending:=[start]
	var paths:={start:[]}
	while pending:
		var p:Vector2i=pending.pop_front()
		if p==target:return paths[p]
		for dir in 4:
			var next:Vector2i=p+Lab.DIRECTION[dir]
			if Lab.walkable(next) and not paths.has(next):
				paths[next]=paths[p]+[dir]
				pending.append(next)
	return []

func image(n:int):
	var s=Lab.new()
	check(s.configure("compact",n),"compact profile")
	var initial:int=s.change
	check(not s.configure("unlisted",n) and not s.configure("compact",8) and s.change==initial,"bad profile rejected")
	check(not s.power() and not s.key(1) and not s.patch() and not s.set_dial(2,1) and s.change==initial,"wrong inputs inert")
	check(not s.advance(-1) and not s.advance(INF) and not s.age,"invalid time rejected")
	var wins:=0
	for x in 17:
		for y in 17:
			s.set_dial(0,x)
			s.set_dial(1,y)
			wins+=int(s.in_sync())
			check(s.in_sync()==(s.clock(0)==s.clock(0,true) and s.clock(1)==s.clock(1,true)),"two clocks agree")
	check(wins==1,"one lock per profile")
	s.set_dial(0,-200)
	s.set_dial(1,200)
	check(s.dials==[0,16],"bounded trim")
	s.set_dial(0,Lab.TRIM[n][0])
	s.set_dial(1,Lab.TRIM[n][1])
	for i in 9:s.advance(.125)
	check(not s.done,"hold not complete")
	s.set_dial(1,0)
	check(s.dwell==0.,"breaking sync resets dwell")
	s.set_dial(1,Lab.TRIM[n][1])
	for i in 9:s.advance(.125)
	check(s.advance(.125)=="lab_pass" and s.done and not s.set_dial(0,0),"lock and freeze")
	check(not s.advance(.125),"no repeated completion")

func game(n:int):
	var s=Lab.new()
	check(s.configure("pocket",n),"pocket profile")
	var path:=route(s.courier,s.destination)
	check(path.size()>5,"route exists")
	for k in 17:
		s.set_dial(0,k)
		s.key(4)
		var clean:bool=k>Lab.BOUNCE[n] and k<=Lab.PAIR[n]
		check(s.clean_pair==clean,"correct software filter")
		check(s.received.size()==(2 if clean else 1 if k>Lab.PAIR[n] else 2 if k>Lab.PAIR[n]-Lab.BOUNCE[n] else 3),"edge count")
	s.set_dial(0,Lab.BOUNCE[n]+1)
	s.key(4)
	s.key(path.front())
	s.key(5)
	check(s.moves==0 and s.courier==Lab.START[n] and s.clean_pair,"B keeps filter")
	for dir in path:s.key(dir)
	check(s.done and s.moves==path.size() and not s.key(5),"courier delivered")
	check(s.configure("pocket",n) and s.moves==0 and not s.done and not s.clean_pair,"fresh handheld")

func board(n:int):
	var s=Lab.new()
	s.configure("circuit",n)
	check(not s.probe(-1,3) and not s.pad(5) and not s.probe(2,2) and not s.readings,"invalid electrodes")
	s.pad(0)
	s.pad(0)
	check(s.pending==-1 and not s.readings,"cancel clip")
	check(s.patch()=="lab_warn" and not s.patched,"missing test")
	s.probe(s.gap,s.gap+1)
	check(s.patch()=="lab_warn" and not s.patched,"open without reference")
	for a in 5:
		for b in 5:
			if a==b:continue
			var ol:bool=mini(a,b)<=s.gap and maxi(a,b)>s.gap
			var beep:=s.probe(a,b)
			check(s.readings[0].ol==ol and beep==("probe_off" if ol else "probe_live"),"series continuity")
			if absi(a-b)!=1 or not ol:check(s.patch()=="lab_warn" and not s.patched,"wrong link rejected")
	s.pad(s.gap+1)
	s.pad(s.gap)
	check(s.patch()=="board_seat" and not s.done and not s.patch(),"clip once")
	check(s.probe(1,4)=="probe_live" and not s.done,"partial check")
	check(s.probe(4,0)=="lab_pass" and s.done and s.readings[0].text=="0.35 Ω","full path")
	check(s.readings.size()==4 and not s.probe(4,0),"bounded history and complete")

func cooling(n:int):
	var s=Lab.new()
	check(s.configure("fan",n),"fan profile")
	s.set_dial(0,0)
	s.power()
	for i in 25:s.advance(.1)
	check(not s.loaded and s.tripped and not s.done,"overheat trip")
	check(not s.clear_vent(-1) and not s.clear_vent(7),"invalid vents")
	s.power()
	for i in Lab.VENTS:
		check(s.clear_vent(i)!="" and not s.clear_vent(i),"one removal per vent")
	var solutions:=[]
	for k in 17:
		s.set_dial(0,k)
		if s.target_temp()<=Lab.TEMP_LIMIT and s.noise()<=Lab.NOISE_LIMIT:solutions.append(s.speed())
	check(solutions==[60,65],"air and noise budget "+str(solutions))
	for i in 52:s.advance(.1)
	check(not s.done and s.noise()>Lab.NOISE_LIMIT and s.temp<Lab.TEMP_LIMIT,"noisy run fails")
	s.set_dial(0,9)
	for i in 14:s.advance(.125)
	check(not s.done and s.qualified(),"hold time")
	s.power()
	check(not s.dwell and not s.loaded,"idle clears qualification")
	s.power()
	for i in 130:s.advance(.125)
	check(s.done and not s.set_dial(0,0) and not s.power() and s.samples.size()==Lab.HISTORY,"stable and bounded")

func run():
	for n in 4:
		image(n)
		game(n)
		board(n)
		cooling(n)
	print("Cabinet simulations ",checks," checks, ",errors," errors")
	quit(int(errors>0))
