extends RefCounted
## The A-side is a scaled view of the same open housing used at the bench.
## Each component keeps its fitted transform until its release is committed.
## These nodes and the picking cache have no ownership of ticket state.
const Pieces=preload("res://bench/components.gd")
const T=preload("res://bench/teardown.gd")
const Shell=preload("res://bench/neighborhood/enclosures.gd")
const Assembly=preload("res://bench/neighborhood/assembly.gd")
const Fit=preload("res://bench/service.gd")
const Pad=preload("res://bench/repair.gd")
var hw
var r:Dictionary
var kind:String
var assembly:Node3D
var parts:Dictionary
var bolts:Dictionary
var surfaces:Dictionary
var lip:=Vector3.ZERO

func out(id:String)->bool:
	return id in r.removed if id in Pad.MODULES else T.is_out(r,id)

func _controller():
	# Reuse the physical battery leads, motor cradles and front controls.
	# Keep the assembly's own interaction map out of the inspection mat.
	var mat:Node3D=hw.pad
	var targets:Array=hw.targets
	var models:Dictionary=hw.models
	var cozy:bool=hw.cozy
	hw.pad=assembly
	hw.targets=[]
	hw.models={}
	hw.cozy=false
	hw.front()
	hw.inside(assembly)
	for id in ["td_main","battery","motor_l","motor_r"]:
		var old:Node3D=hw.models["board" if id=="td_main" else id]
		var holder:Node3D=hw.group(assembly)
		holder.name=id
		holder.transform=old.transform
		old.reparent(holder,false)
		old.transform=Transform3D.IDENTITY
		parts[id]=holder
	if r.connected:
		var plug:Node3D=hw.models.plug
		targets.append([plug,"plug",plug.get_aabb().grow(.12)])
	hw.pad=mat
	hw.targets=targets
	hw.models=models
	hw.cozy=cozy

func _screw(id:String,parent:Node3D,p:Vector3,mesh:Mesh,pose:Transform3D):
	if id.begins_with("stud_aux7_"):
		# The vent is fixed to the roof. Its four heads withdraw along
		# the back of the chassis rather than across the slats.
		var socket:Node3D=hw.group(parent,p)
		socket.rotation.x=-PI*.5
		pose=Transform3D(socket.basis.inverse(),Vector3.ZERO)*pose
		p=Vector3.ZERO
		parent=socket
	var sleeve:Node3D=hw.group(parent,p)
	var head:=MeshInstance3D.new()
	head.mesh=mesh
	sleeve.add_child(head)
	head.transform=pose
	bolts[id]=sleeve
	turn(id)
	if id in T.visible_ids(r):
		hw.hit(sleeve,id,Vector3.UP*.08,Vector3(.86,.48,.86))

func turn(id:String):
	if not id in bolts:return
	var holder:Node3D=bolts[id]
	var state:=T.state(r,id)
	var partial:=absi(state)==1
	holder.visible=state!=0
	holder.rotation.y=.84 if partial else .0
	var seated:Vector3=holder.get_meta("seat",holder.position)
	holder.set_meta("seat",seated)
	holder.position=seated+Vector3.UP*(.154 if partial else .0)

func _imported(carrier:bool):
	hw.part(assembly,"Base")
	if carrier:
		var piece:=Pieces._surfaces(hw.library.Inside,"pc_Inside")
		parts[T.CARRIER]=hw.group(assembly)
		var tray:=MeshInstance3D.new()
		tray.mesh=piece.aux6
		parts[T.CARRIER].add_child(tray)
	else:parts=Pieces.populate(hw,r,assembly)
	for section in (["Inside","Fan"] if kind=="console" else ["Inside"]):
		var pieces:=Pieces._surfaces(hw.library[section],kind+"_"+section)
		for key in pieces:
			if key=="frame":
				var panel:=MeshInstance3D.new()
				panel.mesh=pieces[key]
				assembly.add_child(panel)
			if not T.is_stud(key):continue
			var owner:=T.owner(key)
			if not parts.has(owner) or out(owner):continue
			var p:Vector3=Pieces.Map.STUDS[kind][key]
			_screw(key,assembly,p,pieces[key],Transform3D(Basis.IDENTITY,-p))
	if carrier:return
	if kind=="pc":
		if not out("td_aux4"):
			for i in 4:
				var p:=Vector3(-7.03 if i%2==0 else 1.43,13.49,-9.47 if i<2 else -1.01)
				_screw(T.stud("td_aux4",i),assembly,p,hw.library["Screw"+str(i)],Transform3D(Basis.IDENTITY,-p))
		if not Fit.completed(r,"old"):hw.part(parts.td_aux5,"OldPaste")
		elif Fit.completed(r,"die"):hw.part(parts.td_aux5,"FreshPaste")
	elif kind=="console" and not Fit.completed(r,"lint"):hw.part(parts.td_main,"Lint")

func _street():
	Assembly.body(assembly,kind)
	var bed:Node3D=hw.group(assembly,Vector3.UP*Shell.deck(kind))
	bed.scale.y=Shell.lift(kind)
	parts=Pieces.populate(hw,r,bed)
	if kind not in ["arcade","gpu"] or out("td_aux2"):return
	for i in T.count(r,"td_aux2"):
		var side:=1. if i%2 else -1.
		var p:=Vector3(3.291*side,1.184,1.617) if kind=="arcade" else Vector3(2.535+3.195*side,1.132,-3.196 if i<2 else 3.196)
		hw.disk(bed,p-Vector3.UP*.173,.472,.097,"453932")
		_screw(T.stud("td_aux2",i),bed,p,hw.library.Fastener,Transform3D(Basis.IDENTITY.scaled(Vector3(.93,.58,.93)),Vector3.ZERO))

func _surface(piece:MeshInstance3D,id:String):
	# Broad bounds alone swallow thin wires, the spaces between memory
	# sticks and the entire PC interior inside its folded chassis tray.
	var mesh:Mesh=piece.mesh
	if not mesh:return
	if not mesh in surfaces:surfaces[mesh]=mesh.generate_triangle_mesh()
	hw.targets.append([piece,id,piece.get_aabb(),surfaces[mesh]])

func make(model,state:Dictionary,well:Node3D,center:Vector3,limit:Vector3,carrier:=false):
	hw=model
	r=state
	kind=T.name_of(r)
	assembly=hw.group(well)
	assembly.name="Mounted"
	if kind=="pad":_controller()
	elif kind in Pieces.Devices.IDS:_street()
	else:_imported(carrier)
	# Only the shell fixes scale and location. Removing a tall or wide
	# module must never resize the remaining parts or shift screw holes.
	var bounds:=Pieces.bounds(assembly)
	if kind=="pad":
		for node in assembly.get_children():
			if node.name=="Front" or node.rotation.z>3. or node.rotation.z< -3.:
				bounds=node.transform*Pieces.bounds(node)
				break
	var scale:=minf(limit.x/bounds.size.x,limit.z/bounds.size.z)
	var anchor:=bounds.get_center()
	anchor.y=bounds.position.y
	assembly.scale=Vector3.ONE*scale
	assembly.position=center-anchor*scale
	lip=assembly.transform*Vector3(bounds.end.x,bounds.position.y,bounds.end.z)
	if kind=="pad":lip.z=1.291 # recessed waist between the controller grips
	var exposed:=T.visible_ids(r)
	surfaces=hw.get_meta("mounted_faces",{})
	for id in parts:
		var part:Node3D=parts[id]
		if out(id):continue
		var target:String=id
		if id not in exposed and id not in Pad.MODULES:
			target="under_"+T.covering(r,id)
		else:hw.models[id]=part
		for node in part.get_children():
			if node is MeshInstance3D:_surface(node,target)
	hw.set_meta("mounted_faces",surfaces)
