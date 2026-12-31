extends SceneTree
const C=preload("res://specialists/catalog.gd")
func _initialize():
	if not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	for tier in range(1,5):
		var list:=C.models(tier)
		if tier==4:list.append("beacon")
		for id in list:
			var s:=C.fresh(id,352,true)
			assert(C.valid(s))
			assert(not C.solved(s))
			assert(C.progress(s)=="On the bench")
			assert(C.mistakes(s)==0)
			assert(C.tier(id)==tier)
			assert(C.act(s,C.request(s,"run",0,C.Kit.input(id,0)))=="")
			print(id,"  ",C.label(id),"  ",C.description(id,352),"  ",C.progress(s))
	print("PASS specialist catalog")
	quit()

