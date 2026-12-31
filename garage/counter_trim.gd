extends "res://bench/neighborhood/mold.gd"
## Thin finishes for the fixed service furniture in garage.glb. Local centimetres,
## +Z toward the aisle. The job props, lettering and targets remain in Garage.
## Three independently culled meshes, no physics, shadows or per-frame update.

const PATINA:="98653c"
const EDGE:="e7bb71"
const INSET:="35261c"

func install(room:Node3D,original:Node):
	# Local overrides keep the existing grain, UVs and baked occlusion. Avoid
	# changing the shared leather or paper on any of the other furniture.
	_soften(original,"Intake and pickup","leather",.78,.25,Color.WHITE)
	_soften(original,"Tagged storage","matte",.84,.12,Color("ece6dc"))
	_mount(room,"Cash desk fittings",_desk,Vector3(-4.945,0,0),PI*.5)
	_mount(room,"Tray hardware",_tray,Vector3(-4.956,0,-2.319),PI*.5)
	_mount(room,"Order rails",_shelves,Vector3(-2.45,0,-4.058),0.)

func _soften(original:Node,model:String,finish:String,rough:float,spec:float,tint:Color):
	var base:=original.find_child(model,true,false) as MeshInstance3D
	if not base:return
	for i in base.mesh.get_surface_count():
		var m:=base.get_active_material(i) as StandardMaterial3D
		if m and m.resource_name==finish:
			var local:=m.duplicate() as StandardMaterial3D
			local.roughness=rough
			local.metallic_specular=spec
			local.albedo_color*=tint
			base.set_surface_override_material(i,local)

func _mount(room:Node3D,key:String,build:Callable,at:Vector3,yaw:float):
	var item:=part(room,key,build)
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.transform=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*.01),at)

# Match the garage GLB's sRGB vertex paint and local specular response. The
# polished bell shares the room's reflection panorama with the original metal.
func _finish()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	for id:int in _batches:
		var batch:Batch=_batches[id]
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=.68
		m.metallic_specular=.23
		# Neutral underprint limits direct-sun glare and adds a little
		# reflected fill behind the non-emissive lettering at dusk.
		if id==INK:
			m.roughness=.93
			m.metallic_specular=.02
			m.emission_enabled=true
			m.emission=Color("ead9bc")
			m.emission_energy_multiplier=.438
		if id==METAL or id==GLASS:
			m.roughness=.36 if id==METAL else .19
			m.metallic=.41 if id==METAL else .48
			m.metallic_specular=.58
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,batch.data())
		mesh.surface_set_material(mesh.get_surface_count()-1,m)
	return mesh

func _screw(x:float,z:float,y:float,angle:float,r:=.52):
	push(x,z,y,angle)
	_rim(_bucket(RESIN),Vector3.ZERO,Vector2.ZERO,8,[Vector3(r*1.24,.07,PI*.5)],Color(INSET))
	_rim(_bucket(METAL),Vector3.ZERO,Vector2.ZERO,8,
		[Vector3(r,.054,.17),Vector3(r*.87,.206,PI*.5)],Color(EDGE))
	slab(0.,0.,r*1.63,r*.32,INSET,.203,.029)
	pop()

func _desk():
	_pad(-79.5,92.5)
	_pad(104.6,129.7)
	push(-11.8,8.5,105.1,-.109)
	_printer()
	pop()
	push(31.6,27.3,105.1)
	_bell()
	pop()
	push(17.1,-8.8,105.1)
	band(0.,0.,8.12,1.13,EDGE,16.24,1.26,METAL)
	band(0.,0.,7.74,.34,"ba8540",14.98,.37,METAL)
	band(0.,0.,7.59,.45,"c48a46",1.,.84,METAL)
	pop()

func _bell():
	# Rolled felt shoe, tarnished recess, foot and skirt. Vary the patina
	# across the turned shoulder. Reflections move with the player.
	band(0.,0.,11.78,.66,"442c22",1.04,.91,RESIN,40)
	band(0.,0.,11.36,.6,"ce9253",2.21,.28,METAL,40)
	band(0.,0.,10.88,2.54,"6f4528",2.94,.73,RESIN,36)
	band(0.,0.,10.81,.44,EDGE,3.5,.23,METAL,36)
	band(0.,0.,9.84,1.2,INSET,4.76,.35,RESIN,40)
	var shape:=[
		Vector3(9.65,4.95,-1.12),Vector3(9.92,5.24,-.5),Vector3(9.91,5.68,.12),
		Vector3(9.68,5.92,.65),Vector3(9.48,6.19,.43),Vector3(9.32,6.54,.12),
		Vector3(9.04,8.13,.29),Vector3(8.38,9.63,.51),Vector3(7.41,10.77,.79),
		Vector3(6.11,11.85,1.02),Vector3(4.,12.66,1.29),Vector3(1.28,13.18,1.53)]
	var tints:=["74401a","db9f43","ffdc77","ffefa7","aa681e","ba7020",
		"e29026","ffba39","ffd359","ffdc71","ffdd74","dc8e29"]
	var b:=_bucket(GLASS)
	var first:=b.colors.size()
	const STEPS:=48
	_rim(b,Vector3.ZERO,Vector2.ZERO,STEPS,shape,Color.WHITE,false)
	for j in shape.size():
		var tint:=Color(tints[j])
		for i in STEPS:
			b.colors[first+j*STEPS+i]=tint
	# Washer, collar and concentric button crown.
	disk(0.,0.,2.25,"804a25",12.87,.41,METAL,24,1.96)
	disk(0.,0.,1.95,EDGE,13.19,.35,GLASS,24,1.42)
	disk(0.,0.,1.21,INSET,13.48,.2,RESIN,16)
	band(0.,0.,2.86,.42,"d79131",15.56,.64,METAL,24)
	disk(0.,0.,2.69,"ffdd7d",16.04,.42,GLASS,28,2.37)
	band(0.,0.,2.17,.12,"ba762b",16.42,.13,METAL,28)

func _pad(x:float,width:float):
	# The existing 106.55 cm pad top remains clear for handoffs. A burnished
	# bevel wraps its perimeter, followed by one recessed line of thread.
	push(x,-1.,106.55)
	var b:=_bucket(RESIN)
	var half:=Vector2(width*.5,29.3)
	var span:=half-Vector2(3.64,3.64)
	_rim(b,Vector3.ZERO,span,6,[Vector3(3.68,-1.28,0.),Vector3(3.65,-.45,.29),
		Vector3(3.39,-.24,.48),Vector3(2.35,.13,1.27),Vector3(1.86,.025,1.76)],Color("6b412c"),false)
	_rim(b,Vector3.ZERO,span,6,[Vector3(3.55,-.3,.5),Vector3(3.21,-.12,1.15)],Color("b57a44"),false)
	_rim(b,Vector3.ZERO,span,6,[Vector3(2.01,.12,1.57),Vector3(1.25,.12,1.57)],Color("251d18"),false)
	for j in 4:
		push(0.,0.,0.,-j*PI*.5)
		var length:=span.x if j%2==0 else span.y
		var side:=(span.y if j%2==0 else span.x)
		var count:=roundi(2.*length/1.73)
		for k in count:
			var a:=-length+2.*length*k/count
			_thread(Vector2(a,side+1.68),Vector2(a+1.24,side+1.68))
		for k in 2:
			var angle:=-PI*.25*k
			var center:=Vector2(length,side)
			_thread(center+Vector2.DOWN.rotated(angle)*1.68,center+Vector2.DOWN.rotated(angle-.56)*1.68)
		pop()
	pop()

func _thread(a:Vector2,b:Vector2):
	var margin:=(b-a).orthogonal().normalized()*.121
	var thread:=_bucket(RESIN)
	var offset:=thread.points.size()
	for p in [a+margin,b+margin,b-margin,a-margin]:
		thread.vert(frame*Vector3(p.x,.18,p.y),normal_frame.y,Color("b98757"))
	thread.tri(offset,offset+1,offset+2)
	thread.tri(offset,offset+2,offset+3)

func _printer():
	# A split cream housing around the existing feed throat, stock and cutter.
	# The exposed roll follows the underside of the 16.4 cm printed ribbon.
	slab(0.,0.,27.15,27.08,"302c27",.31,1.52,2.71)
	slab(0.,0.,26.98,26.98,"976a42",1.72,.5,2.59,METAL)
	slab(0.,0.,26.31,26.93,"e0bd8c",2.24,.97,2.49)
	slab(0.,0.,25.5,26.87,"886c50",10.57,.36,2.22)
	slab(0.,0.,25.55,26.83,"ebd7af",10.92,1.22,2.23)
	for side:float in [-1.,1.]:
		push(side*12.49,0.,0.,side*PI*.5,PI*.5)
		slab(-side*.5,-6.91,12.8,4.64,"caa375",0.,.18,.61)
		for j in 8:
			var x:=(j-3.5)*1.44-side*.5
			slab(x,-6.95,.71,3.38,"564330",.16,.097)
			slab(x,-5.47,.65,.25,"f1dcad",.238,.078)
		_screw(-8.56,-7.01,.0,.72,.43)
		_screw(8.56,-7.01,.0,-.62,.43)
		pop()
		# Roll end, exposed hub and axle.
		push(0.,9.7,17.3,0.,0.,-side*PI*.5)
		disk(0.,0.,7.68,"dfc49b",0.,7.69,RESIN,28)
		disk(0.,0.,7.33,"fbebc7",7.65,.22,RESIN,28)
		band(0.,0.,6.83,.16,"c7ae83",7.85,.1,RESIN,24)
		disk(0.,0.,2.78,"ac845d",7.86,.27,RESIN,20)
		disk(0.,0.,2.17,INSET,8.07,.52,RESIN,20)
		disk(0.,0.,1.41,PATINA,8.48,1.24,METAL,14)
		# The axle seats in two stamped cheeks so the roll clears the key.
		slab(side*1.18,0.,6.87,5.66,"af926a",9.21,.73,1.46)
		disk(0.,0.,1.48,"624d34",9.91,.42,RESIN,14)
		_screw(0.,0.,10.31,.49,.91)
		pop()
	# Hinged brass feed bar and shadow under the lip.
	push(0.,13.18,6.89,0.,PI*.5)
	slab(0.,0.,16.14,4.51,"b18b64",0.,.49,.61)
	slab(0.,-.39,15.03,2.24,"4e3828",.45,.22,.52)
	slab(0.,-.54,13.83,.52,"221d18",.66,.29)
	slab(0.,1.07,14.67,.67,EDGE,.54,.51,.31,METAL)
	for side:float in [-1.,1.]:
		_screw(9.4*side,0.,.0,.73*side,.53)
	pop()
	slab(8.37,8.54,4.81,2.62,"584430",16.72,.49,.41)
	slab(10.38,3.14,2.95,4.18,"5b4026",14.87,.88,.52)
	slab(10.38,3.14,2.42,3.62,"266151",15.68,.63,.42)
	for j in 3:slab(10.38,2.39+.75*j,1.71,.22,"9fbd91",16.27,.11)
	# Trim the loose end of the original paper curl without obscuring its barcode.
	wire([Vector3(-8.12,14.04,17.018),Vector3(8.12,14.04,17.018)],.083,"d8bc92",RESIN,1,6)

func _tray():
	# Pad the stock cart's metal perimeter, clear of the active tray.
	for sgn:float in [-1.,1.]:
		slab(sgn*31.97,0.,.46,64.69,"936a43",91.52,.08)
		slab(0.,sgn*32.46,64.36,.46,"936a43",91.52,.08)
		slab(sgn*35.41,0.,2.56,19.4,"67432d",93.84,.62,.88)
		for end:float in [-1.,1.]:
			push(sgn*35.41,end*20.86,93.96)
			slab(0.,0.,2.94,7.45,PATINA,0.,.54,.81,METAL)
			_screw(0.,end*2.,.48,.71,.52)
			pop()
		wire([Vector3(sgn*35.4,94.,-19.21),Vector3(sgn*35.4,97.14,-18.85),
			Vector3(sgn*35.4,99.38,-16.01),Vector3(sgn*35.4,99.39,16.01),
			Vector3(sgn*35.4,97.14,18.85),Vector3(sgn*35.4,94.,19.21)],.83,EDGE,METAL,3,8)
		wire([Vector3(sgn*35.4,99.39,-11.4),Vector3(sgn*35.4,99.39,11.4)],1.28,"623b29",RESIN,1,10)
		for end:float in [-1.,1.]:
			band(sgn*30.9,end*32.1,2.41,.55,"c79659",26.89,1.77,METAL,12)
			band(sgn*30.9,end*32.1,2.41,.47,PATINA,74.17,1.06,METAL,12)
	for j in 2:
		push(0.,21.41,33.3+j*19.9,0.,PI*.5)
		# Brass framed cards and bent drawer bail on the two stock boxes.
		slab(0.,0.,18.24,6.59,INSET,0.,.5,.61)
		slab(0.,0.,17.9,6.43,PATINA,.39,.46,.49,METAL)
		slab(0.,0.,13.14,5.18,"554126",.83,.36,.27)
		slab(0.,0.,12.27,4.46,"d1bc8b",1.13,.22)
		for k in 2:
			slab(-.95+j,.97-1.65*k,6.51+1.72*k,.27,"93734a",1.32,.09)
		for sgn:float in [-1.,1.]:
			_screw(sgn*7.65,0.,.83,.61,.54)
			slab(22.86*sgn,-6.87,4.87,4.56,"9c7043",.76,.38,.38,METAL)
			_screw(22.86*sgn,-6.87,1.11,sgn,.51)
			disk(sgn*6.77,5.12,1.53,PATINA,0.,.81,METAL,12)
		wire([Vector3(-6.77,.48,5.12),Vector3(-6.73,3.49,5.43),Vector3(-5.12,4.24,5.77),
			Vector3(5.12,4.24,5.77),Vector3(6.73,3.49,5.43),Vector3(6.77,.48,5.12)],.63,EDGE,METAL,3,8)
		slab(0.,-4.28,51.3,.51,"6b492c",0.,.29)
		pop()

func _shelves():
	for i in 5:
		push((i%3-1)*75.8,0.,125.8 if i<3 else 72.9)
		# A folded back lip and two low runners. The rubber liner and
		# controller cradles from the original shelf still hold each job.
		slab(0.,-25.92,66.81,3.35,"416957",27.84,1.31)
		slab(0.,-24.15,65.96,.51,"334e41",26.29,.61)
		for side:float in [-1.,1.]:
			var x:=side*32.98
			slab(x,0.,3.56,54.02,"325041",15.31,1.25)
			slab(x,0.,2.32,53.85,"ad814c",16.52,.51,0.,METAL)
			slab(side*30.73,.22,.69,47.82,"463923",9.73,.21)
			slab(x,21.76,3.65,9.97,"ac7845",16.84,.41,0.,METAL)
			_screw(x,23.32,17.16,.87*side)
			# Rubbed finish on the high points, staggered between bins.
			for j in 3:
				var at:=fposmod(11.71*i+7.22*side-14.3*j,41.)-21.
				slab(x-.71*side,at,.28,2.13+j,EDGE,17.02,.06,0.,METAL)
		push(0.,0.,7.2,0.,PI*.5)
		# Keep the new stock between the static face at 32.35 cm and
		# Garage's live BAY / job captions at 32.70 cm, even at a grazing angle.
		slab(0.,0.,56.85,9.48,"827867",32.37,.13,0.,INK)
		for side:float in [-1.,1.]:
			slab(0.,5.61*side,59.76,.69,"bc8749",31.4,.57,0.,METAL)
			slab(side*29.38,0.,1.19,11.46,"c9975a",31.38,.76,0.,METAL)
			slab(side*28.56,0.,1.29,7.31,"9e6d3b",31.97,.64,0.,METAL)
			slab(side*27.74,0.,.48,6.51,EDGE,32.53,.108,0.,METAL)
			slab(side*25.83,0.,.19,7.91,"645140",32.49,.07,0.,INK)
		_screw(-32.01,-.69,30.33,.96,.83)
		band(32.,-.7,2.32,.53,EDGE,31.04,.97,METAL,16)
		pop()
		pop()
