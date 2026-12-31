## Numbered stub, sized to be held at its lower corner. The front faces +Z.
extends Node3D

var _number: Label3D


func _init() -> void:
	name = "Pickup slip"
	var paper := PackedVector2Array()
	for side in [1,-1]:
		for i in 13:
			var tooth := .0025 if i % 2 == 1 else 0.0
			paper.append(Vector2(side*(.08-tooth),side*(i*.008-.048)))
	var shell := MeshInstance3D.new()
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in paper.size():
		fan.set_normal(Vector3.BACK)
		fan.add_vertex(Vector3.ZERO)
		fan.add_vertex(Vector3(paper[i].x,paper[i].y,0))
		fan.add_vertex(Vector3(paper[i-1].x,paper[i-1].y,0))
	shell.mesh = fan.commit()
	var stock := StandardMaterial3D.new()
	stock.albedo_color = Color("ffdf9b")
	stock.roughness = .91
	stock.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.material_override = stock
	add_child(shell)
	_band(0,.021,.138,.0015,"965533")
	_band(0,-.024,.138,.0015,"965533")
	_caption("TECHSIM    /    PICKUP",.033,.0105,"813821")
	_number = _caption("",-.001,.038,"272a27")
	_number.position.x = .009
	_caption("KEEP THIS STUB",-.035,.009,"813821")


func _band(x: float, y: float, width: float, height: float, ink: String) -> void:
	var line := MeshInstance3D.new()
	var geometry := QuadMesh.new()
	geometry.size = Vector2(width,height)
	line.mesh = geometry
	line.position = Vector3(x,y,.00045)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(ink)
	line.material_override = mat
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)


func _caption(content: String, y: float, size: float, ink: String) -> Label3D:
	var label := Label3D.new()
	label.text = content
	label.font_size = 56
	label.pixel_size = size/56
	label.outline_size = 0
	label.modulate = Color(ink)
	label.double_sided = false
	label.shaded = true
	label.position = Vector3(0,y,.00068)
	add_child(label)
	return label


func number(id: int) -> void:
	_number.text = "#%03d"%id
