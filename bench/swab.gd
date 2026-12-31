extends RefCounted
## The mask belongs to this tool on this exposed assembly. Motion, preview
## and partial passes never alter the ticket. Only an on-part release can
## submit a finished pass to Service, which checks the current inventory.
const Residue=preload("res://bench/swab_residue.gdshader")
const DEPOSIT={
	"mouse":"mouse_fluff","reader":"reader_smudge","phone":"phone_dust",
	"handheld":"handheld_crumb","laptop":"laptop_dust","mini":"mini_clog",
	"gpu":"gpu_dry","console":"Lint","pc":"OldPaste"
}
const SIZE:=48
const GOAL:=.78
const INK:=Color("102b2a")
const GOLD:=Color("ffce79")
const MINT:=Color("a2ffcf")
var target:String
var step:int
var residue:MeshInstance3D
var region:Rect2i
var surface:Transform2D
var radius:Vector2
var _origin:Vector3
var _across:Vector3
var _down:Vector3
var _size:Vector2
var _stain:=Rect2(.1,.1,.8,.8)
var swept:=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_L8)
var texture:ImageTexture
var covered:=0
var last:=Vector2.INF
var touching:=false
var moved:=false
var originals:Array[Material]=[]

func _init(b,id:String):
	target=id
	step=b.r.step
	residue=b.model.pad.find_child(DEPOSIT[b.kind()],true,false)
	for hit in b.model.targets:
		if hit[1]!=target:continue
		var part:Node3D=hit[0]
		var box:AABB=hit[2]
		# Orthographic projection from the actual work plane to logical
		# pixels. A turn of the camera also turns the brush and dirt map.
		var p:=box.position+Vector3.UP*box.size.y*.5
		_origin=part.to_global(p)
		_across=part.to_global(p+Vector3.RIGHT*box.size.x)
		_down=part.to_global(p+Vector3.BACK*box.size.z)
		_size=Vector2(box.size.x,box.size.z)
		if residue:
			var local:=Transform3D(Basis.IDENTITY,-box.position).scaled(Vector3.ONE/box.size)
			local=local*part.global_transform.affine_inverse()*residue.global_transform
			var bounds:=local*residue.get_aabb()
			_stain=_stain.intersection(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z))
			_preview(local)
		break

func _preview(local:Transform3D):
	texture=ImageTexture.create_from_image(swept)
	for i in residue.get_surface_override_material_count():
		originals.append(residue.get_surface_override_material(i))
		var base:=residue.get_active_material(i) as StandardMaterial3D
		if not base:continue
		var mat:=ShaderMaterial.new()
		mat.shader=Residue
		mat.set_shader_parameter("swept",texture)
		mat.set_shader_parameter("local_to_pad",local)
		mat.set_shader_parameter("tint",base.albedo_color)
		mat.set_shader_parameter("roughness",base.roughness)
		mat.set_shader_parameter("metallic",base.metallic)
		if base.albedo_texture:mat.set_shader_parameter("finish",base.albedo_texture)
		residue.set_surface_override_material(i,mat)

func clear():
	if is_instance_valid(residue):
		for i in originals.size():residue.set_surface_override_material(i,originals[i])
	originals.clear()

func amount()->float:
	return minf(1.,float(covered)/maxf(1.,region.get_area()*GOAL))

func begin(b):
	var o:Vector2=b.camera.unproject_position(_origin)
	surface=Transform2D(b.camera.unproject_position(_across)-o,b.camera.unproject_position(_down)-o,o)
	# At full microscope power, fit the work area and the tip together.
	# A tiny dab should never uncover the whole visible patch.
	var area:=_stain.size*.77
	if b.view=="scope":area=area.min(Vector2.ONE*b.camera.size*.51/_size)
	region=Rect2i(Vector2i(((_stain.get_center()-.5*area)*SIZE).round()),Vector2i((area*SIZE).ceil()).max(Vector2i.ONE))
	var width:=clampf(minf(_size.x,_size.y)*.39,.66,1.85)
	radius=(Vector2.ONE*width*.5/_size).max(Vector2.ONE*.065).min(area*.36)*SIZE
	last=Vector2.INF
	moved=false
	sample(b)

func sample(b):
	var uv:Vector2=surface.affine_inverse()*b.cursor
	touching=uv.is_finite() and Rect2(0,0,1,1).has_point(uv) and b.hover==target and b.at(b.cursor)==target
	if not touching:
		# On re-entry start a new stroke. Never bridge a skipped segment.
		last=Vector2.INF
		moved=false
		return
	if not last.is_finite():
		last=uv
		return
	var displacement:=surface.basis_xform(uv-last).length()
	if displacement<(1. if moved else 4.5) or amount()>=1.:return
	moved=true
	_paint(last*SIZE,uv*SIZE)
	last=uv

func _paint(a:Vector2,z:Vector2):
	# Rasterize the entire swept tip, including coalesced mouse events.
	# Repeated passes over the same pixels add no coverage.
	var lo:=Vector2i((a.min(z)-radius).floor()).max(Vector2i.ZERO)
	var hi:=Vector2i((a.max(z)+radius).ceil()).min(Vector2i.ONE*SIZE)
	var line:=(z-a)/radius
	var length_sq:=line.length_squared()
	var dirty:=false
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			if swept.get_pixel(x,y).r>.5:continue
			var d:=(Vector2(x+.5,y+.5)-a)/radius
			var t:=clampf(d.dot(line)/length_sq,0.,1.)
			if (d-line*t).length_squared()>1.:continue
			swept.set_pixel(x,y,Color.WHITE)
			if region.has_point(Vector2i(x,y)):covered+=1
			dirty=true
	if dirty and texture:
		if amount()>=1.:swept.fill(Color.WHITE)
		texture.update(swept)

func hint()->String:
	if not touching:return "Bring the swab back to the part."
	if amount()>=1.:return "Release the swab on the part."
	return "Wipe back and forth over the residue."

func draw(c:Control,at:Vector2):
	var progress:=amount()
	var color:=MINT if progress>=1. else GOLD
	if not touching:color=Color("ff976d")
	# A few flecks show where to move next without hiding small targets.
	if progress<1.:
		for y in [.12,.88]:
			for x in [.14,.86]:
				var cell:=region.position+Vector2i(Vector2(region.size)*Vector2(x,y))
				if swept.get_pixelv(cell).r>.5:continue
				var p:=surface*((Vector2(cell)+Vector2.ONE*.5)/SIZE)
				if p.distance_to(at)<7.:continue
				c.draw_circle(p,3.,INK,true,-1.,true)
				c.draw_circle(p,1.75,GOLD,true,-1.,true)
	c.draw_arc(at,15.,0.,TAU,48,INK,5.,true)
	if progress>0.:c.draw_arc(at,15.,-PI*.5,TAU*progress-PI*.5,48,color,2.5,true)
	if not touching or progress>=1.:
		var p:=at+Vector2(19.,-13.)
		c.draw_circle(p,9.,INK,true,-1.,true)
		if touching:
			c.draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(5,-4)]),color,2.3,true)
		else:c.draw_line(p+Vector2(-5,0),p+Vector2(5,0),color,2.6,true)
