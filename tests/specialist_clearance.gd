extends SceneTree
## Sample actual world geometry through flip and service trajectories. Raw
## mesh vertices are inspected only if the conservative box reaches a limit.
## Camera sprites, particles and labels carry no physical support.
const P=preload("res://specialists/platform.gd")
const C=preload("res://specialists/catalog.gd")
const UI=preload("res://ui/interface.gd")
const AXIS=P.Cradle.AXIS
const TABLE:=0.
const BEAM:=AABB(Vector3(-9.637,-10.,6.793),Vector3(19.274,10.639,.942))
const WELL:=AABB(Vector3(-4.368,-10.,8.303),Vector3(8.736,10.837,5.694))
const HOUSING:=AABB(Vector3(-2.169,-10.,8.647),Vector3(4.338,11.031,5.007))
const PAD:=AABB(Vector3(-1.882,-10.,8.889),Vector3(3.764,11.159,4.522))
var ui:=UI.new()
var deck:P
var s:Dictionary
var part_id:=""
var checks:=0
var errors:=0
var measured:=0
var n:=0
var support:=0
var min_height:=INF
var card_gap:=INF
var top_gap:=INF
var dock_gap:=INF
var selected:=PackedStringArray()
var cache:={}
var all_parts:Array[MeshInstance3D]=[]
var bad:={}

func _initialize():
	if not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--models="):selected=arg.trim_prefix("--models=").split(",",false)
	call_deferred("_all")

func expect(ok:bool,what:String):
	checks+=1
	if ok:return
	errors+=1
	if not what in bad and bad.size()<32:
		bad[what]=true
		print("FAIL ",part_id,"   ",what)

func read_mesh(obj:MeshInstance3D)->PackedVector3Array:
	if cache.has(obj):return cache[obj]
	var verts:=PackedVector3Array()
	for index in obj.mesh.get_surface_count():
		var arrays:=obj.mesh.surface_get_arrays(index)
		if arrays and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			verts.append_array(arrays[Mesh.ARRAY_VERTEX])
	cache[obj]=verts
	return verts

func physical(start:Node3D):
	for obj:MeshInstance3D in start.find_children("*","MeshInstance3D",true,false):
		if obj.mesh is ArrayMesh:all_parts.append(obj)

func clear(pos:Vector3)->bool:
	if pos.y<TABLE-.002:return false
	if pos.y>.641 and absf(pos.z)<8.3:return true
	var side:=Vector3(pos.x,pos.y,absf(pos.z))
	return not BEAM.has_point(side) and not WELL.has_point(pos) and not HOUSING.has_point(pos) and not PAD.has_point(pos)

func inspect_frame(tag:String):
	n+=1
	var safe:=100.
	for obj in all_parts:
		if not obj.is_visible_in_tree():continue
		measured+=1
		var box:AABB=obj.global_transform*obj.get_aabb()
		var floor_y:=box.position.y
		if floor_y<1.173 or floor_y<safe:
			if floor_y>1.173:
				safe=floor_y
				continue
			var pts:=read_mesh(obj)
			if pts.size()==0:
				expect(false,"Missing vertex stream for "+str(obj.name))
				continue
			var points:PackedVector3Array=obj.global_transform*pts
			support+=points.size()
			for v in points:
				safe=minf(safe,v.y)
				if not clear(v):
					var label:=part_id+" "+str(obj.name)
					if not label in bad and bad.size()<32:print("Position ",v,"   ",tag)
					expect(false,label)
					break
	min_height=minf(min_height,safe)
	expect(safe>-.002,part_id+" table clearance")

func command(op:String,at:=-1,to:=-1,moving:=false):
	var copy:=s.duplicate(true)
	var issue:=C.act(s,C.request(s,op,at,to))
	expect(issue=="","Geometry fixture "+op+" "+issue)
	if issue:return
	deck.commit(copy,op,at)
	if moving:
		var count:=22 if op=="plug" else 15
		for j in count:
			deck.step(deck.duration/count)
			inspect_frame(op+str([j,at]))
	deck.step(.0,true)
	inspect_frame(op+" rest")

func service_card(i:int):
	var card:=deck.bay.cards[i]
	var reference:=deck.bay.rear.global_transform.affine_inverse()
	var low:=INF
	var high:=-INF
	for item:MeshInstance3D in card.root.find_children("*","MeshInstance3D",true,false):
		if not item.mesh is ArrayMesh:continue
		var bb:AABB=(reference*item.global_transform)*item.get_aabb()
		low=minf(low,bb.position.y)
		high=maxf(high,bb.end.y)
	card_gap=minf(card_gap,low-1.31)
	top_gap=minf(top_gap,P.Back.ROOF-high)
	expect(low>=1.308 and high<=P.Back.ROOF+.002,"Card "+str(i)+" fits between substrate and cover  "+str([low,high]))
	command("lift",i,-1,true)
	expect(card.root.global_position.is_equal_approx(P.Cradle.DOCK),"Lands in tray")
	var min_pick:=INF
	for item:MeshInstance3D in card.root.find_children("*","MeshInstance3D",true,false):
		if not item.mesh is ArrayMesh:continue
		var bb:AABB=item.global_transform*item.get_aabb()
		min_pick=minf(min_pick,bb.position.y)
	dock_gap=minf(dock_gap,min_pick-PAD.end.y)
	expect(min_pick>=PAD.end.y,"Sensor face clears well "+str(min_pick))
	command("seat",i,-1,true)

func item(id:String):
	part_id=id
	s=C.fresh(id,352,true)
	deck=P.new()
	root.add_child(deck)
	deck.prepare(s,ui,false)
	min_height=INF
	card_gap=INF
	top_gap=INF
	dock_gap=INF
	all_parts.clear()
	cache.clear()
	physical(deck.pivot)
	for card in deck.bay.cards:physical(card.root)
	expect(all_parts.size()>13,"Mesh population "+str(all_parts.size()))
	expect(is_equal_approx(deck.pivot.position.y,AXIS),"First display height")
	inspect_frame("initial")
	for i in [2,1,0]:command("run",i,C.Kit.input(id,i))
	command("plug",-1,1,true)
	for i in C.lock_count(id):command("turn",i,1)
	command("case",-1,1,true)
	for i in 3:service_card(i)
	command("case",-1,0,true)
	for i in C.lock_count(id):command("turn",i,0)
	command("plug",-1,0,true)
	print(id,"  cm min Y bound ",snappedf(min_height,.001),"  card lower ",snappedf(card_gap,.001),"  upper ",snappedf(top_gap,.001),"  well ",snappedf(dock_gap,.001))
	root.remove_child(deck)
	deck.free()
	cache.clear()
	all_parts.clear()
	await process_frame

func _all():
	var begin:=Time.get_ticks_msec()
	root.add_child(ui)
	for tier in range(1,5):
		var ids:=C.models(tier)
		if tier==4:ids.append("beacon")
		for id in ids:
			if selected.size() and not id in selected:continue
			await item(id)
	ui.free()
	expect(n>0,"At least one trajectory")
	print("SPECIALIST CLEARANCE  ",JSON.stringify({"ms":Time.get_ticks_msec()-begin,"checks":checks,"frames":n,"boxes":measured,"vertices":support,"errors":errors}))
	if not errors:print("PASS specialist geometry samples")
	quit(1 if errors else 0)
