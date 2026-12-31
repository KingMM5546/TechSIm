## The lounge and movable furniture are projections of the saved layout.
## Their physical roots move together with trim, light and contact patches.
extends Node3D
const Decor=preload("decor.gd")
const Finishes=preload("finishes.gd")
const Contacts=preload("contacts.gd")
const Snack=preload("snack.gd")
const CUP_ORIGIN := Vector3(4.47,.586,.968)
var arcade_at: Vector2=Decor.PADS.couch
var pieces: Dictionary={}
var _mail: Array[Label3D]=[]
var _snack:=Snack.new()
var _model: Node3D
var _lamp: OmniLight3D
var _dog: Node3D
var _served:=false
var _motion:=true
var _kit: Dictionary={}
var _layout: Dictionary={}
var _upright:=false
var _cafe_light: OmniLight3D
var _case_light: OmniLight3D
var _guest_cup: MeshInstance3D


func setup(room,original: Node3D,dog: Node3D):
	_dog=dog
	# Recreated by the original couch function without the attached cabinet.
	original.get_node("Reading corner").hide()
	_model=preload("res://garage/fittings/lounge.glb").instantiate()
	_model.name="Rest corner"
	add_child(_model)
	Finishes.apply(_model)
	_cut_guest_cup(_model.get_node("Reading corner"))
	var foam:=_model.get_node("Foam") as MeshInstance3D
	foam.position=CUP_ORIGIN
	foam.hide()
	_model.get_node("Upright").hide()
	for k in ["Builtins","Mail rack","Cafe","Exhibit"]: _model.get_node(k).hide()
	_cafe_light=Finishes.light(self,Vector3(4.33,1.83,3.59),"ffd5a2",1.67,.512)
	_case_light=Finishes.light(self,Vector3(3.64,.89,3.455),"ffdc95",1.91,.772)
	_case_light.hide()
	_cafe_light.hide()
	for i in 2:
		var plaque: Label3D=room._text(Vector3(-2.45+[-.287,.512][i],.379,-3.771),"ffdc82",.051)
		plaque.hide()
		_mail.append(plaque)
	for key in Decor.DEFAULT:
		var piece:=StaticBody3D.new()
		add_child(piece)
		piece.name="Move_"+key
		pieces[key]=piece
		var shape:=CollisionShape3D.new()
		piece.add_child(shape)
		shape.name="Footprint"
		shape.shape=BoxShape3D.new()
		var size: Vector3=Decor.SIZE[key]
		shape.shape.size=size
		shape.position.y=size.y*.5
		var patch:=Contacts.new()
		piece.add_child(patch)
		patch.contact(0,.003,0,size.x*1.67,size.z*1.64,.63,2.39)
		patch.seal()
		if key=="plant":
			var tree:=preload("res://assets/props/plant.glb").instantiate() as Node3D
			piece.add_child(tree)
			tree.scale*=1.083
		else:
			var item:=_model.get_node(str(key).capitalize()) as MeshInstance3D
			item.reparent(piece,false)
			if key=="arcade":
				_model.get_node("Upright").reparent(piece,false)
			if key=="lamp": _lamp=Finishes.light(piece, Vector3(0,1.17,.205),"ffcf85",1.957,.75)
	_place(Decor.DEFAULT)
	_arcade(false)
	_snack.setup(_dog,_model.get_node("Foam"))


func _cut_guest_cup(sofa: MeshInstance3D) -> void:
	# The original approved lounge GLB has a second, empty dog-safe cup
	# fused into the sofa mesh. Separate just its shell and gilt rim, keeping
	# the original resource untouched and the resting cushion clear.
	var plain := ArrayMesh.new()
	var china := ArrayMesh.new()
	for i in sofa.mesh.get_surface_count():
		var material := sofa.mesh.surface_get_material(i)
		var arrays: Array = sofa.mesh.surface_get_arrays(i)
		if material.resource_name=="Throw": preload("res://garage/opening_finish.gd").throw_fit(arrays)
		var main: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if material.resource_name in ["brass","plastic"]:
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var remaining := PackedInt32Array()
			var cup := PackedInt32Array()
			for index in main:
				if vertices[index].distance_squared_to(CUP_ORIGIN)<.0529:
					cup.append(index)
				else:
					remaining.append(index)
			assert(cup.size()%3==0)
			if not cup.is_empty():
				arrays[Mesh.ARRAY_INDEX] = cup
				china.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				china.surface_set_material(china.get_surface_count()-1,material)
			main = remaining
		if not main.is_empty():
			arrays[Mesh.ARRAY_INDEX] = main
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			plain.surface_set_material(plain.get_surface_count()-1,material)
	sofa.mesh = plain
	_guest_cup = MeshInstance3D.new()
	_guest_cup.name = "Optional dog treat"
	_guest_cup.mesh = china
	sofa.add_child(_guest_cup)
	_guest_cup.hide()


func _place(layout: Dictionary):
	if layout==_layout: return
	for item in layout:
		var point: Vector2=Decor.PADS[layout[item]]
		var piece: StaticBody3D=pieces[item]
		piece.position=Vector3(point.x,0,point.y)
		piece.rotation.y=Decor.YAW[layout[item]]
		if item=="arcade": arcade_at=point
	_layout=layout.duplicate()


func sync(data: Dictionary):
	var state: Dictionary=data.get("home",{}).get("decor",data.get("decor",Decor.fresh()))
	if Decor.valid(state): _place(state.places)
	var upgrades: Array=data.get("upgrades",[])
	_model.get_node("Builtins").visible="UP28" in upgrades
	_model.get_node("Cafe").visible="UP32" in upgrades
	_model.get_node("Exhibit").visible="UP33" in upgrades
	_cafe_light.visible="UP32" in upgrades
	_case_light.visible="UP33" in upgrades
	var tags: Array=data.get("mail_tags",[])
	var show_mail:=not tags.is_empty() or "UP23" in upgrades
	_model.get_node("Mail rack").visible=show_mail
	for i in 2:
		_mail[i].visible=show_mail and (i==0 or "UP23" in upgrades)
		_mail[i].text=str(tags[i]).left(15) if i<tags.size() and str(tags[i])!="" else "MAIL  0%d"%(i+1)
	if not "UP32" in upgrades:
		_model.get_node("Foam").hide()
		_guest_cup.hide()
		if _snack._served:
			_snack.still()
	_arcade("UP34" in upgrades)


func _arcade(owned: bool) -> void:
	_upright = owned
	var machine: StaticBody3D = pieces.arcade
	machine.visible = owned
	machine.get_node("Arcade").hide()
	machine.get_node("Upright").visible = owned
	var collider := machine.get_node("Footprint") as CollisionShape3D
	collider.disabled = not owned
	var size: Vector3 = Decor.SIZE.arcade
	size.y = 1.56 if owned else size.y
	collider.shape.size = size
	collider.position.y = size.y*.5


func pet() -> void:
	_guest_cup.hide()
	_model.get_node("Foam").hide()
	_snack.scratch(_motion)


func petting() -> bool:
	return _snack.petting


func awake(enabled: bool) -> void:
	if enabled and _motion: _snack.awake()
	else: _snack.still()


func serve():
	if _model.get_node("Cafe").visible:
		_guest_cup.show()
		_snack.serve(_motion)


func set_motion(enabled: bool):
	_motion=enabled
	if not enabled: _snack.still()


func update(delta: float):
	if _motion: _snack.update(delta)
