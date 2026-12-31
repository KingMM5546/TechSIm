extends SceneTree
## Validate the author's board generator and the same jig slices used by
## Components. Run only with the editor runner's isolated --fixture profile.
const Parts=preload("res://bench/components.gd")
const Boards=preload("res://bench/neighborhood/boards.gd")
const Devices=preload("res://shop/new_devices.gd")
var checks:=0
var failures:=0
var active:=""

# Record the component envelope in board coordinates before baking. Avoid
# coupling the check to any palette, generated vertex order, or scene node.
class Survey:
	extends "res://bench/neighborhood/boards.gd"
	var cells:Array[Rect2]=[]
	var labels:Array[String]=[]
	var magnets:=[]
	var vias:=0
	var routes:=0
	var landing:=PackedVector3Array()

	func _lands(kind:String) -> void:
		var before:={}
		for finish in _batches:before[finish]=_batches[finish].points.size()
		super(kind)
		for finish in _batches:
			landing.append_array(_batches[finish].points.slice(before.get(finish,0)))

	func reserve(x:float,z:float,w:float,d:float,id:String) -> void:
		var p:=frame*Vector3(x,0.,z)
		var span:=frame.basis.x.abs()*w+frame.basis.z.abs()*d
		var size:=Vector2(span.x,span.z)
		cells.append(Rect2(Vector2(p.x,p.z)-size*.5,size))
		labels.append(id)

	func _chip(x:float,z:float,w:float,d:float,name_id:="",yaw:=0.) -> void:
		push(x,z,0.,yaw)
		var legs:=name_id not in ["DSP","CMOS","CANVAS","VRAM","INK"]
		reserve(0.,0.,w+(.5 if legs and w<=d*1.52 else .08),d+(.5 if legs and d<=w*1.52 else .08),"IC "+name_id)
		pop()
		super(x,z,w,d,name_id,yaw)

	func _cap(x:float,z:float,r:=.337) -> void:
		reserve(x,z,2.*r,2.*r,"capacitor")
		super(x,z,r)

	func _magnet(x:float,z:float,r:float,tag:String) -> void:
		magnets.append([x,z,r])
		super(x,z,r,tag)

	func _passive(x:float,z:float,model:int) -> void:
		reserve(x,z,.238,.522,"passive")
		super(x,z,model)

	func _crystal(x:float,z:float,vertical:=false,code:="24") -> void:
		reserve(x,z,.599 if vertical else 1.441,1.441 if vertical else .599,"crystal")
		super(x,z,vertical,code)

	func _driver(x:float,z:float,vertical:=false,code:="A6") -> void:
		reserve(x,z,.956,.956,"driver")
		super(x,z,vertical,code)

	func _choke(x:float,z:float,code:="2R2",scale:=1.) -> void:
		reserve(x,z,1.226*scale,.908*scale,"choke")
		super(x,z,code,scale)

	func plate(x:float,z:float,w:float,d:float,y:float,col:=STEEL) -> void:
		reserve(x,z,w,d,"shield")
		super(x,z,w,d,y,col)

	func cell(x:float,z:float,w:float,d:float,y:float,capacity:String,vertical:=false) -> void:
		reserve(x,z,d if vertical else w,w if vertical else d,"battery")
		super(x,z,w,d,y,capacity,vertical)

	func _switch_pad(x:float,z:float) -> void:
		reserve(x,z,1.711,1.554,"key")
		super(x,z)

	func _test_row(x:float,z:float,n:int,vertical:=false,code:="TP1") -> void:
		reserve(x,z,.165 if vertical else n*.243,n*.243 if vertical else .165,"probe lands")
		super(x,z,n,vertical,code)

	func _via(x:float,z:float,r:=.062,y:=.014,col:="ad8850") -> void:
		vias+=1
		super(x,z,r,y,col)

	func _trace(a:Vector2,b:Vector2,width:float) -> void:
		routes+=1
		super(a,b,width)

func _init() -> void:
	call_deferred("run")

func check(ok:bool,why:String) -> void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=60:print("FAIL ",active," ",why)

func overlap(a:Rect2,b:Rect2) -> bool:
	var d:=a.intersection(b).size
	return minf(d.x,d.y)>.002

# Low-level hardware and moving parts with small vertical margins. More
# complex angled sweeps and the actual rays are covered by devices_clearance.
func service_space(board:Survey) -> void:
	var keep:=[]
	var rounds:=[]
	match active:
		"radio":
			keep=[[1.576,-3.07,1.239,.933]]
			rounds=[[5.558,.096,1.42],[6.52,-2.524,.43]]
			for magnet:Array in board.magnets:
				check(Vector2(-1.621,-1.266).distance_to(Vector2(magnet[0],magnet[1]))>magnet[2]+.379,"aerial post clips speaker")
		"mouse":keep=[[-1.136,-2.032,.82,1.613],[.125,-2.198,1.238,1.372]]
		"router":keep=[[5.792,-3.,1.461,.895],[2.659,-2.631,.76,.76],[-2.659,-2.631,.76,.76]]
		"player":rounds=[[-1.987,.968,1.988],[2.317,2.521,1.426]]
		"camera":keep=[[4.236,-.097,.797,2.651]]
		"keyboard":keep=[[0.,3.026,14.761,2.619]]
		"speaker":keep=[[-.619,-2.633,1.685,.797]]
		"reader":keep=[[5.083,.081,2.28,5.628]]
		"phone":keep=[[0.,5.237,3.948,1.969]]
		"tablet":keep=[[5.467,-7.794,2.601,.797]]
		"arcade":keep=[[0.,1.612,7.806,6.512]]
		"handheld":keep=[[8.727,1.213,4.667,4.285],[4.208,2.273,2.32,.797]]
		"synth":keep=[[0.,-3.634,8.211,.797],[-4.451,-3.621,.727,1.471],[4.451,-3.621,.727,1.471]]
		"laptop":
			keep=[[0.,-2.96,10.321,7.81]]
			rounds=[[10.663,-4.322,4.117],[-10.663,-4.322,4.117]]
		"mini":keep=[[-3.645,-.786,6.767,6.894],[4.638,4.449,2.027,.797]]
		"gpu":keep=[[2.535,.0,6.861,6.664]]
	rounds.append_array(board.magnets)
	for i in board.cells.size():
		var box:=board.cells[i]
		var id:=str(board.labels[i]," ",box.get_center())
		for region:Array in keep:
			var center:=Vector2(region[0],region[1])
			var area:=Vector2(region[2],region[3])
			check(not overlap(box,Rect2(center-area*.5,area)),"service space "+id)
		for region:Array in rounds:
			var center:=Vector2(region[0],region[1])
			var gap:=center.distance_to(center.clamp(box.position,box.end))
			check(gap>=region[2],"rim space "+id)

func placement(board:Survey) -> void:
	service_space(board)
	var studs:Vector3=Devices.SCREWS[active]
	var size:Vector2=Devices.EXTENT[active]-Vector2.ONE*.418
	var supports:=[Vector2(studs.x,studs.y),Vector2(studs.x,studs.z)]
	var gap_min:=INF
	var on_board:=true
	var mask_only:=true
	for point in board.landing:
		var flat:=Vector2(point.x,point.z)
		for support:Vector2 in supports:
			gap_min=minf(gap_min,Vector2(absf(flat.x),flat.y).distance_to(support))
		on_board=on_board and absf(flat.x)<size.x and absf(flat.y)<size.y
		if active=="mouse":
			on_board=on_board and (flat/(size-Vector2(.023,.166))).length()<1.
		var deck:=point.y-.127
		mask_only=mask_only and deck>0. and deck<.018
		if active=="tablet":mask_only=mask_only and deck<.009
		if active=="keyboard" and flat.y<1.:mask_only=mask_only and deck<.009
		if active=="player" and flat.y< -2.6:mask_only=mask_only and deck<.006
	check(not board.landing.is_empty() and on_board,"missing or unsupported module pads")
	check(gap_min>.465,"exposed pad in standoff "+str(gap_min))
	check(mask_only,"pad above module floor")
	for i in board.cells.size():
		var box:=board.cells[i]
		var id:=str(board.labels[i]," ",box.get_center())
		var p:=box.position.abs().max(box.end.abs())
		check(p.x<size.x and p.y<size.y,"overhang "+id)
		if active=="mouse":
			check((p/(size-Vector2(.023,.166))).length()<1.,"ellipse "+id)
		for sx in [-studs.x,studs.x]:
			for sz in [studs.y,studs.z]:
				var center:=Vector2(sx,sz)
				var gap:=center.distance_to(center.clamp(box.position,box.end))
				check(gap>.465,"standoff "+id+" gap "+str(gap))
		for j in range(i):
			if overlap(box,board.cells[j]):
				check(false,str("interference ",id," with ",board.labels[j]," ",board.cells[j].get_center()," by ",box.intersection(board.cells[j]).size))
	check(board.cells.size()>=18 and board.vias>=32 and board.routes>=25,"missing population or copper")

# Commutative fingerprints let us compare an assembled board to the same
# geometry partitioned into service parts, independent of ownership order.
func counts(source:Boards,out:Dictionary) -> int:
	check(source._stack.is_empty() and source.frame==Transform3D.IDENTITY,"unbalanced local transforms")
	var tris:=0
	for finish:int in source._batches:
		var batch=source._batches[finish]
		var n:int=batch.points.size()
		check(n==batch.normals.size() and n==batch.colors.size(),"missing vertex channels")
		check(batch.indices.size()%3==0,"partial triangle")
		tris+=batch.indices.size()/3
		var stat:Array=out.get(finish,[0,0,0,0])
		stat[0]+=n
		stat[1]+=batch.indices.size()
		for point:Vector3 in batch.points:
			stat[2]+=hash(point)
		for tint:Color in batch.colors:
			stat[3]+=hash(tint)
		out[finish]=stat
	for label:Array in source._marks:
		out["marks"]=out.get("marks",0)+hash(label)
	return tris

func visit(id:String) -> void:
	active=id
	var original:=Survey.new()
	original.draw(id)
	placement(original)
	var full:={}
	var tris:=counts(original,full)
	check(original._batches.size()<=6 and original._marks.size()<=12,"draw grouping")
	check(tris>3500 and tris<57000,"triangle budget "+str(tris))
	var split:={}
	for portion:int in [-1]+Parts.STATIC_PARTS[id]:
		var piece:=Boards.new()
		piece.draw(id,portion)
		check(counts(piece,split)>0,"empty service slice "+str(portion))
	check(split==full,"jig loses or duplicates board detail")
	print("BOARD ",id," ",tris," tris ",original._batches.size()," finishes ",original._marks.size()," labels ",original.cells.size()," footprints ",original.vias," vias")

func run() -> void:
	if "--fixture" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(2)
		return
	check(overlap(Rect2(0,0,1,1),Rect2(.93,.93,.1,.1)),"intersection negative control")
	check(not overlap(Rect2(0,0,1,1),Rect2(1.,.3,1,1)),"adjacency")
	for id in Devices.IDS:visit(id)
	print("FAIL" if failures else "PASS"," boards ",Devices.IDS.size()," devices ",checks," checks ",failures," errors")
	quit(1 if failures else 0)
