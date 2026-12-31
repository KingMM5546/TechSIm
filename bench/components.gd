extends RefCounted
## The parts jig is another projection of the real assembly. It resolves a
## merged import by ownership of original triangles, never by tint or by
## deleting a rectangular chunk of the source. Unchanged channels and PBR
## materials travel with every extracted component. Cache one mesh per part.
const Map=preload("res://bench/assembly_map.gd")
const Rules=preload("res://bench/teardown.gd")
const Devices=preload("res://shop/new_devices.gd")
const Boards=preload("res://bench/neighborhood/boards.gd")
const Actions=preload("res://bench/neighborhood/interventions.gd")
const STATIC_PARTS={
	"radio":[0,1,2,3], "mouse":[0,2], "router":[0,1], "player":[0,1],
	"camera":[0,1],"keyboard":[0,1],"speaker":[0,1],"reader":[0,1],
	"phone":[0,1],"tablet":[0,1],"arcade":[0,1],"handheld":[0,1],
	"synth":[0,1,2],"laptop":[0,1,2],"mini":[0],"gpu":[0,1]
}
static var sliced:Dictionary={}
# A focused view may be opened before the full parts jig. Partial geometry
# must never satisfy a full lookup. Keep only the immutable mesh resources.
static var _focused:Dictionary={}

static func _remap(a:Array,indices:PackedInt32Array)->Array:
	# Preserve complete attribute tuples, including tangents for normal maps.
	var src:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var where:=PackedInt32Array()
	where.resize(src.size())
	where.fill(-1)
	var order:=PackedInt32Array()
	for i in indices.size():
		var old:int=indices[i]
		if where[old]<0:
			where[old]=order.size()
			order.append(old)
		indices[i]=where[old]
	var result:=[]
	result.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if a[channel]==null: continue
		var data:Variant=a[channel]
		var part:Variant=data.slice(0,0)
		if channel==Mesh.ARRAY_TANGENT:
			part.resize(order.size()*4)
			for i in order.size():
				for j in 4: part[4*i+j]=data[4*order[i]+j]
		else:
			part.resize(order.size())
			for i in order.size(): part[i]=data[order[i]]
		result[channel]=part
	result[Mesh.ARRAY_INDEX]=indices
	return result

static func _surfaces(source:Mesh,key:String,only:="")->Dictionary:
	if sliced.has(key): return sliced[key]
	if only and key in _focused and only in _focused[key]: return _focused[key][only]
	var out:Dictionary={}
	var owners:Array=Map.GROUPS[key]
	assert(source.get_surface_count()==owners.size(),"Incompatible surface count in "+key)
	for i in source.get_surface_count():
		if only:
			var owns_surface:=false
			for span:Array in owners[i]:
				if span[0]==only:
					owns_surface=true
					break
			if not owns_surface: continue
		var arrays:=source.surface_get_arrays(i)
		var all:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var groups:Dictionary={}
		var prev:=0
		for entry:Array in owners[i]:
			var owner:String=entry[0]
			var end:int=entry[1]
			if not only or owner==only:
				if not groups.has(owner): groups[owner]=PackedInt32Array()
				groups[owner].append_array(all.slice(prev,end))
			prev=end
		assert(prev==all.size(),"Incompatible triangle count in "+key)
		for owner in groups:
			if not out.has(owner): out[owner]=ArrayMesh.new()
			var piece:ArrayMesh=out[owner]
			piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays if groups[owner].size()==prev else _remap(arrays,groups[owner]))
			piece.surface_set_material(piece.get_surface_count()-1,source.surface_get_material(i))
	if only:
		if key not in _focused: _focused[key]={}
		_focused[key][only]=out
	else:
		sliced[key]=out
		_focused.erase(key)
	return out

## On the three merged imports, every screw retains its real position on the
## assembly. The Parts mat provides the equivalent action when it's buried.
static func install(hw,host:Node3D,key:String):
	var r:Dictionary=hw.r
	var source:String=r.kind+"_"+key
	if not Rules.engaged(r) or source not in Map.GROUPS:
		hw.part(host,key)
		return
	var pieces:=_surfaces(hw.library[key],source)
	var by_id:Dictionary=Map.STUDS[r.kind]
	for k in pieces:
		var node:=MeshInstance3D.new()
		node.name=k
		node.mesh=pieces[k]
		if not Rules.is_stud(k):
			host.add_child(node)
			continue
		var p:Vector3=by_id[k]
		var angle:=-PI*.5 if k.begins_with("stud_aux7_") else 0.
		var sleeve:Node3D=hw.group(host,p)
		sleeve.rotation.x=angle
		var state:=Rules.state(r,k)
		var pivot:Node3D=hw.group(sleeve,Vector3.UP*(.23 if absi(state)==1 else 0.))
		pivot.add_child(node)
		node.rotation.x=-angle
		node.position=node.basis*(-p)
		node.visible=state!=0
		hw.models[k]=pivot
		if state==0:
			hw.disk(sleeve,Vector3.UP*.023,.327,.052,"1b2927")
			hw.ring(sleeve,Vector3.UP*.072,.374,"8bd6bb")
		elif absi(state)==1: pivot.rotation.y=.861
		if k in Rules.visible_ids(r):
			hw.hit(sleeve,k,Vector3.UP*.107,Vector3(1.236,.878,1.236))

## Pass the module ID only for a read-only cutaway. Empty focus builds the
## original parts jig. Placement, step and loose objects resolve on each call.
static func populate(hw,r:Dictionary,parent:Node3D,focus:="")->Dictionary:
	var kind:=Rules.name_of(r)
	if focus and focus not in Rules.modules(r) and focus!="td_main":
		if kind!="pad" or focus not in ["battery","motor_l","motor_r"]: return {}
	var parts:Dictionary={}
	for id in ["td_main","fasteners"]+Rules.modules(r):
		parts[id]=hw.group(parent)
		parts[id].name=id
	if kind=="pad":
		if not focus or focus=="td_main": hw.part(parts.td_main,"PCB")
		for pair in [["battery","Pack"],["motor_l","Motor"],["motor_r","Motor"]]:
			if focus and focus!=pair[0]: continue
			parts[pair[0]]=hw.group(parent)
			hw.part(parts[pair[0]],pair[1])
	elif kind in Devices.IDS:
		var builder:=Boards.new()
		if not focus or focus=="td_main": builder.part(parts.td_main,kind+"_fixed",builder.draw.bind(kind,-1))
		for i in STATIC_PARTS[kind]:
			var id:=Rules.module_id(i)
			if focus and focus!=id: continue
			builder.part(parts[id],kind+"_slice"+str(i),builder.draw.bind(kind,i))
		# The static slice can also own per-step pieces, e.g. a pulley.
		var loose:=not focus or focus=="td_main"
		if not loose:
			for index in Actions.LOOSE.get(kind,{}).values():
				if focus==Rules.module_id(index):
					loose=true
					break
		if loose: Actions.new().show(hw,r,parts)
	else:
		for name_id in (["Inside","Fan"] if kind=="console" else ["Inside"]):
			var pieces:=_surfaces(hw.library[name_id],kind+"_"+name_id,focus.trim_prefix("td_"))
			for k in pieces:
				if focus and focus!="td_"+k: continue
				if Rules.is_stud(k) or k=="frame": continue
				var part:=MeshInstance3D.new()
				part.mesh=pieces[k]
				parts["td_"+k].add_child(part)
		match kind:
			"console":
				hw.part(parts.td_aux3,"Rotor")
				hw.part(parts.td_aux3,"Lead")
			"pc":
				hw.part(parts.td_aux4,"Cooler")
				hw.part(parts.td_aux4,"Rotor")
				hw.part(parts.td_aux4,"Lead")
			"tv":
				hw.part(parts.td_aux3,"Damaged" if r.step<4 else "Ribbon")
				hw.part(parts.td_aux3,"Tape")
				hw.part(parts.td_main,"Latch0")
				hw.part(parts.td_aux0,"Latch1")
	parts.fasteners.free()
	parts.erase("fasteners")
	if focus:
		for id in parts.keys():
			if id!=focus:
				parts[id].free()
				parts.erase(id)
	return parts

static func bounds(group:Node3D)->AABB:
	var bb:=AABB()
	for item:Node3D in group.get_children():
		if not item is MeshInstance3D: continue
		var sub:AABB=item.transform*item.mesh.get_aabb()
		bb=bb.merge(sub) if bb.has_surface() else sub
	return bb

static func arrange(group:Node3D,pos:Vector3,size:Vector3,pose:=Basis.IDENTITY)->Vector3:
	var box:AABB=Transform3D(pose,Vector3.ZERO)*bounds(group)
	var scale:=minf(size.x/maxf(.01,box.size.x),minf(size.z/maxf(.01,box.size.z),size.y/maxf(.01,box.size.y)))
	var center:=box.get_center()
	center.y=box.position.y
	group.transform=Transform3D(pose.scaled(Vector3.ONE*scale),pos-center*scale)
	return box.size*scale
