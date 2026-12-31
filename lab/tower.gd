extends "res://bench/geometry.gd"
## Shared signature chassis. Built in cm like the repair bench. The shelf
## model scales to metres, with its feet at y=0 and the fascia facing +Z.
const Components=preload("res://lab/parts.gd")
const SHELL:="f2e4cb"
const DARK:="142325"
const WARM:="dea458"
const GOLDEN:="e9c178"
const CARBON:="263739"
const BOARD_GREEN:="177560"
const COPPER:="c77641"
const PORT:="081617"
const SLAT:=["a75b32","cb8250","ba6737","ce9054"]
var panel:Node3D
var sink:Node3D
var rotor:Node3D
var intake:Node3D
var drive:Node3D
var memory:Node3D
var chip:Node3D
var system_board:Node3D
var harness:Node3D
var mounts:Node3D
var body:Node3D
var badge:Label3D
var fan_phase:=0.

static func display(product:Dictionary) -> Node3D:
	var builder=load("res://lab/tower.gd").new()
	var tower:Node3D=builder.shell(product.get("finish","196553"),product.get("brand","Alder"),0,true)
	tower.scale=Vector3.ONE*.01
	return tower

func _front_plate(parent:Node3D,p:Vector3,size:Vector3,color:String,corner:float):
	var face:=box(parent,p,Vector3(size.x,size.z,size.y),color,corner)
	face.rotation.x=PI*.5
	return face

func _front_disk(parent:Node3D,p:Vector3,r:float,h:float,color:String):
	var d:=disk(parent,p,r,h,color)
	d.rotation.x=PI*.5
	return d

# Batch static surfaces per moving part. A finished machine on the rack
# uses two shaded meshes and one label regardless of vent or port count.
func _pack(node:Node3D):
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for child in node.get_children():
		if not child is MeshInstance3D: continue
		var xf:Transform3D=child.transform
		var data:Array=child.mesh.surface_get_arrays(0)
		var start:=verts.size()
		verts.append_array(xf*data[Mesh.ARRAY_VERTEX])
		norms.append_array(Transform3D(xf.basis,Vector3.ZERO)*data[Mesh.ARRAY_NORMAL])
		var color:Color=child.material_override.albedo_color
		for i in range(start,verts.size()): colors.append(color)
		if data[Mesh.ARRAY_INDEX]!=null:
			for idx in data[Mesh.ARRAY_INDEX]: indices.append(idx+start)
		else:
			for idx in range(start,verts.size()): indices.append(idx)
		child.free()
	if verts.is_empty(): return
	var surface:=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_NORMAL]=norms
	surface[Mesh.ARRAY_COLOR]=colors
	surface[Mesh.ARRAY_INDEX]=indices
	var joined:=ArrayMesh.new()
	joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.metallic=.12
	paint.roughness=.49
	joined.surface_set_material(0,paint)
	var item:=MeshInstance3D.new()
	item.mesh=joined
	node.add_child(item)

func shell(finish:String,brand:String,style:int,distant:=false) -> Node3D:
	body=Node3D.new()
	body.name="Desktop"
	var frame:=group(body)
	frame.name="Enclosure"
	for x in [-8.,8.]:
		for z in [-14.,14.]:
			disk(frame,Vector3(x,.58,z),1.55,1.16,DARK)
	box(frame,Vector3(0,1.43,-.36),Vector3(21.95,.86,35.05),DARK,1.33)
	box(frame,Vector3(0,2.16,-.3),Vector3(22,.74,35.33),finish,1.34)
	box(frame,Vector3(0,33.27,-.12),Vector3(22,1.46,35.72),finish,1.39)
	box(frame,Vector3(-10.46,17.47,-.39),Vector3(.83,30.3,34.23),finish,.38)
	_front_plate(frame,Vector3(0,17.54,-17.38),Vector3(21.84,31.15,.99),CARBON,.7)
	_front_plate(frame,Vector3(0,17.63,16.59),Vector3(21.9,32.55,1.76),SHELL,1.22)
	_front_plate(frame,Vector3(-2.94,17.78,17.52),Vector3(12.65,29.18,.28),DARK,.86)
	for i in 10:
		var x:float=-8.29+i*1.188
		_front_plate(frame,Vector3(x,17.79,17.77),Vector3(.71,28.65,.44),SLAT[(i+style)%4],.18)
		if not distant:
			_front_plate(frame,Vector3(x+.13,17.81,17.989),Vector3(.045,28.2,.01),"dd9a5e",0.)
	_front_plate(frame,Vector3(6.81,17.82,17.54),Vector3(4.31,28.87,.26),finish,.64)
	_front_disk(frame,Vector3(6.81,28.92,17.73),1.29,.28,DARK)
	_front_disk(frame,Vector3(6.81,28.92,17.88),1.055,.19,WARM)
	_front_disk(frame,Vector3(6.81,28.92,17.97),.76,.05,GOLDEN)
	for y in [25.4,23.9]:
		_front_plate(frame,Vector3(6.81,y,17.69),Vector3(2.35,.83,.12),DARK,.19)
		_front_plate(frame,Vector3(6.81,y,17.77),Vector3(1.89,.24,.04),"7bb9be",.08)
	_front_disk(frame,Vector3(6.81,21.73,17.69),.49,.14,GOLDEN)
	_front_disk(frame,Vector3(6.81,21.73,17.78),.31,.09,DARK)
	_front_plate(frame,Vector3(6.81,7.21,17.76),Vector3(2.97,5.85,.31),GOLDEN,.29)
	badge=label(frame,Vector3(6.83,7.21,17.954),brand.to_upper(),.75,DARK,0.)
	badge.rotation.z=PI*.5
	badge.pixel_size=minf(.026,.21/maxi(1,brand.length()))
	badge.shaded=false
	if not distant:
		for i in range(8 if style<2 else 15):
			var x:float=(i-(3.5 if style<2 else 7.))*.91
			box(frame,Vector3(x,34.005,-8.1),Vector3(.37,.03,12.5),DARK,.18)
		for z in [-15.75,14.74]:
			box(frame,Vector3(10.12,17.57,z),Vector3(1.1,30.59,.64),DARK,.25)
		for i in 9:
			_front_plate(frame,Vector3(3.15,30.75-i*1.21,-17.92),Vector3(10.65,.57,.11),PORT,.22)
		for i in 5:
			_front_plate(frame,Vector3(-6.8,28.99-i*2.08,-17.9),Vector3(3.97,1.38,.16),SILVER,.18)
			_front_plate(frame,Vector3(-6.8,28.99-i*2.08,-18.),Vector3(3.12,.82,.09),PORT,.13)
		_front_plate(frame,Vector3(.42,6.16,-17.97),Vector3(14.8,6.76,.13),DARK,.34)
		_front_plate(frame,Vector3(4.34,6.16,-18.1),Vector3(3.44,2.76,.23),PORT,.25)
		for i in 7:
			_front_plate(frame,Vector3(-2.1,8.54-i*.78,-18.06),Vector3(7.36,.4,.06),PORT,.14)
	_pack(frame)
	panel=group(body)
	panel.name="SidePanel"
	box(panel,Vector3(10.4,17.57,-.78),Vector3(.74,30.03,32.55),DARK,.25)
	box(panel,Vector3(10.76,17.57,-.84),Vector3(.41,29.49,31.89),finish,.2)
	box(panel,Vector3(10.98,6.24,-.8),Vector3(.032,.25,31.47),GOLDEN)
	if not distant:
		for i in 13:
			box(panel,Vector3(10.99,16.2,13.21-i*.94),Vector3(.045,14.6,.47),DARK,.017)
		for y in [8.35,30.1]:
			for z in [-14.9,13.52]:
				disk(panel,Vector3(11.,y,z),.34,.12,GOLDEN).rotation.z=-PI*.5
	_pack(panel)
	return body


func _side_disk(parent:Node3D,p:Vector3,r:float,h:float,color:String):
	var d:=disk(parent,p,r,h,color)
	d.rotation.z=-PI*.5
	return d

func _fan(at:Vector3,r:float,front:bool) -> Node3D:
	# Rotor local X is its spindle. Blades sweep from the hub to the ring.
	var motor:=group(body,at)
	_side_disk(motor,Vector3.ZERO,r*.33,.61,CARBON)
	_side_disk(motor,Vector3(.37,0,0),r*.237,.1,GOLDEN)
	_side_disk(motor,Vector3(.46,0,0),r*.116,.09,DARK)
	for i in 9:
		var edge:=PackedVector2Array()
		for p in [Vector2(.17,-.12),Vector2(.82,-.39),Vector2(.94,-.31),Vector2(.975,-.06),
				Vector2(.90,.098),Vector2(.47,.11),Vector2(.22,.22)]:
			edge.append(p.rotated(TAU*i/9.)*r)
		var blade:=show_mesh(motor,Vector3.ZERO,extrude(edge,.245,.057),"445755" if front else "b1c2b9")
		blade.rotation.z=-PI*.5
	_pack(motor)
	return motor

func _system(parts:Array):
	var board:Dictionary=Components.BOARDS[parts[1]]
	var chip_info:Dictionary=Components.CPUS[parts[0]]
	var z_span:=float(board.size)
	var y_span:=minf(22.65,z_span)
	system_board=group(body)
	system_board.name="Board"
	var pcb:bool=Components.BOARDS[parts[1]].socket=="A"
	var color:="146855" if pcb else "1b526d"
	var board_z:float=-15.6+z_span*.5
	var board_y:float=31.63-y_span*.5
	var c:=Vector3(-8.92,board_y,board_z)
	box(system_board,c,Vector3(.36,y_span,z_span),color,.122)
	# The stamped carrier and threaded posts are chassis hardware. Put
	# the steel heads on the board and leave their brass seats in place.
	mounts=group(body)
	mounts.name="FixedMounts"
	box(mounts,Vector3(-10.017,board_y,board_z),Vector3(.153,y_span+.39,z_span+.29),"384848",.062)
	var back:=Vector3(-9.92,22.68,-6.48)
	box(mounts,back,Vector3(.172,10.89,10.89),CARBON,.078)
	box(mounts,back+Vector3.RIGHT*.093,Vector3(.099,10.25,10.25),DARK,.042)
	for side in [-1.,1.]:
		box(mounts,back+Vector3(.185,side*4.88,0.),Vector3(.145,.368,8.58),"485b59",.069)
		for j in 4:
			box(mounts,back+Vector3(.184,side*(1.06+.85*j),0.),Vector3(.091,.31,7.66),PORT,.039)
		box(mounts,Vector3(-9.85,board_y,board_z+side*(z_span*.5-.651)),Vector3(.314,y_span-.54,.989),"4e6260",.146)
	# Isolate the power unit against the lower rail of the shell.
	for x in [-5.54,5.84]:
		box(mounts,Vector3(x,2.576,-10.91),Vector3(1.287,.091,10.7),DARK,.042)
	for i in 18:
		var y:float=board_y-y_span*.5+.64+i*.232
		var z:float=board_z-2.9+i*.2
		box(system_board,Vector3(-8.712,y,z),Vector3(.054,.066,z_span*.35),"549b87")
		box(system_board,Vector3(-8.712,y+1.2,z-z_span*.175-1.2),Vector3(.054,.066,3.41),"549b87").rotation.x=PI*.25
	for y in [-1.,1.]:
		for z in [-1.,1.]:
			var hole:=c+Vector3(0,(y_span*.5-.65)*y,(z_span*.5-.65)*z)
			_side_disk(mounts,hole+Vector3.LEFT*.481,.365,.605,GOLDEN)
			_side_disk(mounts,hole+Vector3.LEFT*.169,.161,.042,PORT)
			_side_disk(system_board,hole+Vector3.RIGHT*.35,.224,.136,SILVER)
			box(system_board,hole+Vector3.RIGHT*.43,Vector3(.022,.056,.271),DARK)
	_pack(mounts)
	for i in 5:
		box(system_board,Vector3(-7.83,29.4-i*2.0,-14.76),Vector3(1.76,1.7,3.92),SILVER,.095)
	for i in 8:
		var p:=Vector3(-8.32,30.62,-12.36+i*1.45)
		box(system_board,p,Vector3(.87,.69,.96),DARK,.076)
		_side_disk(system_board,p+Vector3(0,-1.16,0),.43,1.16,SILVER)
		_side_disk(system_board,p+Vector3(.59,-1.16,0),.26,.06,"467277")
	for i in range(1 if pcb else 2):
		var p:=Vector3(-8.,board_y-y_span*.5+1.09+i*1.76,-7.51)
		box(system_board,p,Vector3(1.53,.78,12.77),CARBON,.12)
		box(system_board,p+Vector3(.78,0,0),Vector3(.08,.25,11.9),PORT)
		box(system_board,p+Vector3(.29,0,6.66),Vector3(1.58,.68,.74),SHELL,.09)
	# Thermal plate and retention frame remain with the board on reveal.
	var center:=Vector3(-8.26,22.68,-6.48)
	box(system_board,center,Vector3(.92,5.9,5.93),CARBON,.12)
	box(system_board,center+Vector3.RIGHT*.49,Vector3(.13,5.25,5.22),SILVER,.05)
	box(system_board,center+Vector3.RIGHT*.61,Vector3(.14,4.31,4.38),PORT,.05)
	for y in [-1,1]:
		for z in [-1,1]:
			_side_disk(system_board,center+Vector3(.62,y*4.06,z*4.06),.25,.43,GOLDEN)
	if z_span>17:
		box(system_board,Vector3(-8.35,14.05,3.86),Vector3(.81,5.45,5.62),"29373d",.15)
		for i in 8:
			box(system_board,Vector3(-7.8,14.05,1.58+i*.65),Vector3(.31,5.38,.23),SILVER,.06)
	chip=group(body)
	chip.name="Processor"
	box(chip,center+Vector3.RIGHT*.81,Vector3(.28,4.18,4.17),BOARD_GREEN,.11)
	box(chip,center+Vector3.RIGHT*1.02,Vector3(.29,3.89,3.89),"c8d1cc",.1)
	box(chip,center+Vector3(1.19,1.62,-1.6),Vector3(.075,.24,.29),GOLDEN)
	var cpu_logo:=label(chip,center+Vector3.RIGHT*1.21,chip_info.name.to_upper(),.58,CARBON,0.)
	cpu_logo.rotation.y=PI*.5
	_pack(chip)
	memory=group(body)
	memory.name="Memory"
	var ram:Dictionary=Components.MEMORY[parts[2]]
	for i in 2:
		var p:=Vector3(-8.15,23.28,.08+i*1.09)
		box(system_board,p,Vector3(1.19,14.6,.71),CARBON,.13)
		for s in [-1,1]:
			box(system_board,p+Vector3(.27,s*7.04,0),Vector3(1.56,.88,.93),SHELL,.1)
		if i==1 and ram.gb==8: continue
		box(memory,p+Vector3(1.68,0,0),Vector3(3.56,13.43,.32),BOARD_GREEN,.071)
		box(memory,p+Vector3(2.37,0,0),Vector3(2.49,13.2,.63),"58676a" if ram.ram==4 else "345374",.195)
		box(memory,p+Vector3(3.66,0,0),Vector3(.29,12.93,.63),GOLDEN if ram.ram==4 else "8dded2",.119)
		for j in 7:
			box(memory,p+Vector3(1.89,5.39-j*1.76,.36),Vector3(1.42,1.28,.2),DARK,.07)
	_pack(memory)
	_pack(system_board)

func _cooling(parts:Array):
	var cooler:Dictionary=Components.COOLERS[parts[5]]
	var height:float=cooler.height*.1
	var radius:=float([3.96,4.74,5.24,5.6][parts[5]])
	var y:=22.68
	var z:=-6.48
	sink=group(body)
	sink.name="Cooler"
	var top:=-7.04+height
	var depth:=height-2.1
	var start:=-7.04
	_side_disk(sink,Vector3(start+.38,y,z),2.37,.76,COPPER)
	for i in 18:
		var q:=Vector3(start+.91+(depth-.94)*i/17.,y,z)
		box(sink,q,Vector3(.135,radius*1.94,radius*1.94),SILVER,.053)
	for dy in [-1.,1.]:
		for dz in [-1.,1.]:
			rod(sink,Vector3(-6.94,y+dy*3.97,z+dz*3.97),Vector3(top-2.1,y+dy*3.97,z+dz*3.97),.155,COPPER)
			if height>6:
				flex(sink,[Vector3(start+.28,y+dy*.93,z+dz*.84),Vector3(start+.44,y+dy*3.56,z+dz*4.7),
					Vector3(start+2.15,y+dy*3.56,z+dz*5.31),Vector3(top-2.45,y+dy*3.55,z+dz*5.31)],.154,COPPER)
	box(sink,Vector3(top-1.42,y,z),Vector3(.71,2.16*radius,2.16*radius),CARBON,.29)
	_side_disk(sink,Vector3(top-.99,y,z),radius,.19,DARK)
	for dy in [-1.,1.]:
		for dz in [-1.,1.]:
			_side_disk(sink,Vector3(top-.86,y+dy*radius*.933,z+dz*radius*.933),.234,.42,SILVER)
	_pack(sink)
	rotor=_fan(Vector3(top-.49,y,z),radius*.99,false)
	rotor.reparent(sink,false)
	intake=_fan(Vector3(1.1,20.1,14.23),6.88,true)
	intake.rotation.y=PI*.5
	var frame:=group(body)
	box(frame,Vector3(1.1,20.1,15.29),Vector3(15.22,15.13,.84),CARBON,.39)
	_front_disk(frame,Vector3(1.1,20.1,14.84),7.01,.23,DARK)
	_pack(frame)

func _power(parts:Array,finish:String):
	var psu:Dictionary=Components.SUPPLIES[parts[4]]
	drive=group(body)
	drive.name="Power"
	var length:=14.9 if psu.psu=="ATX" else 11.4
	var base:=Vector3(.27,6.23,-16.68+length*.5)
	box(drive,base,Vector3(15.45,7.22,length),CARBON,.31)
	box(drive,base+Vector3.RIGHT*7.71,Vector3(.17,4.59,length-.76),SHELL,.072)
	box(drive,base+Vector3(7.82,.16,-length*.5+1.31),Vector3(.11,4.58,1.65),finish,.04)
	var watts:=label(drive,base+Vector3(7.89,.02,.81),str(psu.capacity)+" W",1.53,DARK,0.)
	watts.rotation.y=PI*.5
	for i in 11:
		box(drive,base+Vector3(-5.38+i*1.06,3.64,0),Vector3(.43,.065,length-2.),PORT,.019)
	_pack(drive)
	# The lead has a keyed plug at each end and a formed saddle attached
	# to the lower rail. Its sockets stay with their respective owners.
	var plug:=base+Vector3(4.99,.48,length*.5)
	box(drive,plug+Vector3.BACK*.086,Vector3(3.29,1.41,.59),DARK,.11)
	box(drive,plug+Vector3.BACK*.298,Vector3(2.93,1.13,.24),PORT,.057)
	var collar:=group(system_board)
	box(collar,Vector3(-8.12,17.71,1.64),Vector3(1.69,4.67,1.47),CARBON,.131)
	box(collar,Vector3(-7.29,17.71,1.64),Vector3(.19,4.32,1.21),PORT,.07)
	_pack(collar)
	harness=group(body)
	harness.name="PowerLoom"
	box(harness,Vector3(-7.08,17.71,1.64),Vector3(.68,3.62,1.04),"52615e",.105)
	box(harness,Vector3(-6.71,17.71,1.95),Vector3(.34,1.95,.73),CARBON,.079)
	box(harness,plug+Vector3.BACK*.558,Vector3(2.79,.956,.64),"41514e",.084)
	box(harness,plug+Vector3(.0,.51,.636),Vector3(1.18,.178,.51),DARK,.054)
	var saddle:=group(body)
	box(saddle,Vector3(2.25,4.59,12.17),Vector3(.47,4.19,.97),CARBON,.114)
	box(saddle,Vector3(2.25,2.66,12.17),Vector3(1.68,.28,1.74),DARK,.128)
	box(saddle,Vector3(2.25,6.65,12.17),Vector3(.89,.39,3.19),"394846",.096)
	for i in [-1.,1.]:
		box(saddle,Vector3(2.25,7.11,12.17+1.476*i),Vector3(.87,1.,.27),CARBON,.094)
	_pack(saddle)
	box(harness,Vector3(2.25,7.573,12.17),Vector3(.85,.242,3.19),"58615b",.085)
	for i in 6:
		var c:String=[DARK,COPPER,"c09136","b23f37",DARK,"cc5e36"][i]
		flex(harness,[base+Vector3(3.92+i*.42,.48,length*.5+.62),
			Vector3(4.05+i*.47,6.42,5.88+i*.41),Vector3(2.25,7.15,11.1+i*.43),
			Vector3(-2.87,12.95,9.5+i*.41),Vector3(-3.56,16.71+i*.42,3.41),
			Vector3(-6.95,16.71+i*.42,1.64)],.167,c)
	_pack(harness)

func assemble(draft:Dictionary,brand:String) -> Node3D:
	var finish:String=Components.FINISHES[draft.finish]
	var parts:Array=draft.parts
	shell(finish,brand,parts[3])
	_system(parts)
	_cooling(parts)
	_power(parts,finish)
	return body

func expose(amount:float):
	# The portfolio can open the lid. Only the studio's service commands
	# can take hardware out of this case.
	panel.position=Vector3.ZERO
	panel.visible=amount<.02

func spin(step:float):
	rotor.rotation.x+=step
	intake.rotation.x+=step*.68

