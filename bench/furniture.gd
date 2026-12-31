extends "res://bench/geometry.gd"
# Bench space uses centimetres, Y=0 on the green work surface. The static
# models are batched by material, while every removable item keeps its own ID.
const BENCH=preload("res://assets/table/casework.glb")
const GRID=preload("res://assets/table/mat.glb")
const PLAIN=preload("res://assets/table/wide.glb")
const LAMP=preload("res://assets/table/lamp.glb")
const METER=preload("res://assets/table/dm220.glb")
const LOUPE=preload("res://assets/table/loupe.glb")
const SOLDER=preload("res://assets/table/solder.glb")
const IRON=preload("res://assets/table/iron.glb")
const SCOPE=preload("res://assets/props/scope.glb")
const TRIM=preload("res://assets/table/drawer.glb")
const INSTRUMENTS=preload("res://assets/table/tools.glb")
const SUPPLIES=preload("res://assets/table/supplies.glb")
const STOCK=preload("res://assets/table/stock.glb")
const Organizer=preload("res://bench/organizer.gd")
const Fittings=preload("res://bench/desk_fittings.gd")
const Bindings=preload("res://ui/bindings.gd")
const NAMES={"driver":"Driver","pick":"Pick","tweezers":"Tweezers","insert":"Bits","meter":"Probes"}
const CONSUMABLES={"swab":"Swab","paste":"Paste","ribbon":"Ribbon","tape":"Tape"}
const KEYS={"driver":"1","pick":"2","tweezers":"3","insert":"KIT","meter":"4"}
const LENGTH={"Driver":10.52,"Power":10.59,"Pick":6.54,"Tweezers":10.52,"Bits":10.116,"Probes":10.51}
const CLEARANCE={"Driver":.732,"Power":.887,"Pick":.191,"Tweezers":.263,"Bits":.001,"Probes":.504}
const PITCH=6.625
const METER_AT=Vector3(-19,-.28,-18.9)
const PROBE_SLOT=16.816
const DRAWER_Z=22.04
const OPEN_FACE=30.026
const CLOSED_FACE=14.24
const LIP=AABB(Vector3(-64.,-2.41,-29.),Vector3(128.,2.135,44.018))
const OPEN_SECONDS=.46
const CLOSE_SECONDS=.36

# Cache immutable mesh resources, never live nodes or mutable item state.
static var parts:Dictionary={}
var display:Label3D
var _lcd:MeshInstance3D
var scope_body:Node3D
var lamp_rig:Node3D
var _lamp_mat:MeshInstance3D
var _long_lead:=false
var work_mat:Node3D
var wide_mat:Node3D
var meter_body:Node3D
var meter_selector:MeshInstance3D
var task_light:SpotLight3D
var _lamp_lenses:Array[StandardMaterial3D]=[]
var _meter_text:="0.00"
var _meter_unit:="V"
var bindings:Dictionary={}
var upgrades:Array=[]
var stock:Dictionary={}
var cells:Dictionary={}
var slides:Dictionary={}
var trays:Dictionary={}
var travel:=[0.,0.]
var open_row:=-1

static func _prepare_geometry(item:MeshInstance3D):
	item.layers=LAYER
	for i in item.mesh.get_surface_count():
		var m=item.mesh.surface_get_material(i) as StandardMaterial3D
		if not m: continue
		if item.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
			m.vertex_color_use_as_albedo=true
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if m.resource_name=="OpticalGlass":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color(.49,.65,.62,.34)
			m.metallic=.26
			m.roughness=.145
		if m.resource_name=="AmberGlass":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color(.784,.711,.523,.351)

static func _part(key:String) -> MeshInstance3D:
	if parts.is_empty():
		for archive in [TRIM,INSTRUMENTS,STOCK]:
			var library=archive.instantiate()
			for item in library.find_children("*","MeshInstance3D",true,false):
				_prepare_geometry(item)
				parts[str(item.name)]=item.mesh
			library.free()
	var node:=MeshInstance3D.new()
	node.layers=LAYER
	node.mesh=parts[key]
	node.name=key
	return node

static func _part_name(key:String,powered:bool) -> String:
	return "Power" if key=="driver" and powered else NAMES[key]

# Also used by the held-tool renderer. The tip sits at local zero and the
# grip runs along +Z. A pair of probes has 1 cm centre-to-centre separation.
static func tool_mesh(key:String,powered:=false) -> Node3D:
	if key in CONSUMABLES: return _part(CONSUMABLES[key])
	return _part(_part_name(key,powered))

func _add(parent:Node,key:String,at:=Vector3.ZERO) -> MeshInstance3D:
	var obj=_part(key)
	parent.add_child(obj)
	obj.position=at
	return obj

func _place(parent:Node,archive:PackedScene,at:=Vector3.ZERO) -> Node3D:
	var obj=archive.instantiate() as Node3D
	parent.add_child(obj)
	obj.position=at
	for item in obj.find_children("*","MeshInstance3D",true,false):
		_prepare_geometry(item)
	return obj

func build(parent:Node3D):
	targets=[]
	models={}
	_lamp_lenses=[]
	_place(parent,BENCH)
	work_mat=_place(parent,GRID)
	wide_mat=_place(parent,PLAIN)
	wide_mat.visible=false
	var lamp=_place(parent,LAMP,Vector3(-36.8,-.28,-7.15))
	lamp_rig=lamp
	hit(lamp,"lamp",Vector3(0,1.,0),Vector3(9.12,2.13,8.82))
	hit(lamp,"lamp",Vector3(8.52,13.82,4.32),Vector3(8.69,7.47,7.89))
	for item in lamp.find_children("*","MeshInstance3D",true,false):
		for i in item.mesh.get_surface_count():
			var m=item.mesh.surface_get_material(i) as StandardMaterial3D
			if m and m.emission_enabled:
				# A garage lamp can share the mesh with the active repair scene.
				# Emission belongs only to this particular lamp.
				var lens=m.duplicate() as StandardMaterial3D
				lens.emission_energy_multiplier=1.31
				item.set_surface_override_material(i,lens)
				_lamp_lenses.append(lens)
	task_light=SpotLight3D.new()
	lamp.add_child(task_light)
	task_light.position=Vector3(9.37,13.15,5.54)
	task_light.light_color=Color("ffdd9c")
	task_light.light_cull_mask=LAYER
	task_light.light_energy=1.01
	task_light.spot_range=43.
	task_light.spot_angle=47.
	task_light.spot_angle_attenuation=.73
	task_light.spot_attenuation=.68
	task_light.look_at_from_position(task_light.global_position,parent.to_global(Vector3(-14,0,.2)))
	_place(parent,LOUPE,Vector3(-7,-.28,-18.7))
	_place(parent,SOLDER,Vector3(2.6,-.28,-18.3))
	var caddy=_place(parent,SUPPLIES,Vector3(14.327,-.28,-19.726))
	hit(caddy,"supplies",Vector3(0,.849,0),Vector3(9.37,1.971,8.219))
	hit(caddy,"supplies",Vector3(-1.32,4.181,-1.843),Vector3(5.687,6.264,3.114))
	_place(parent,IRON,Vector3(35.8,-.28,-10.3))
	scope_body=group(parent,Vector3(23.9,0,-10.6))
	var scope=_place(scope_body,SCOPE)
	scope.scale=Vector3.ONE*40.
	hit(scope_body,"scope",Vector3(0,6.75,0),Vector3(8.12,13.62,9.33))
	meter_body=_place(parent,METER,METER_AT)
	var dial=group(meter_body,Vector3(0,4.90,.43))
	dial.rotation_degrees.x=57.
	meter_selector=meter_body.find_child("Selector",true,false) as MeshInstance3D
	_select_range()
	hit(dial,"meter",Vector3.ZERO,Vector3(7.62,2.96,10.76))
	display=label(dial,Vector3(.04,1.344,-3.081),_meter_text,1.365,"28301f")
	var face=SystemFont.new()
	face.font_names=PackedStringArray(["Consolas","Courier New"])
	face.font_weight=700
	display.font=face
	display.font_size=72
	display.pixel_size=1.47/72.
	display.shaded=false
	_lcd=MeshInstance3D.new()
	dial.add_child(_lcd)
	_lcd.layers=LAYER
	_lcd.position=display.position
	_lcd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update_digits()

func set_lamp(on:bool):
	if is_instance_valid(task_light):
		task_light.visible=on
	for m in _lamp_lenses:
		m.emission_enabled=on

# Align the moving pointer with the 18.7° detents printed on the fascia.
# The resistance mark is the fourth click from OFF. DC V is the first.
func _select_range():
	var detent:=4 if _meter_unit=="Ω" else 1
	var yaw:=deg_to_rad(64.-18.7*detent)
	meter_selector.basis=Basis(Vector3.RIGHT,deg_to_rad(57.))*Basis(Vector3.UP,yaw)

func set_meter(value:String,unit:="V"):
	if value==_meter_text and unit==_meter_unit: return
	_meter_text=value
	_meter_unit=unit
	if is_instance_valid(display):
		display.text=value
		_select_range()
		_update_digits()

# Each LCD segment has a chamfered shoulder. Unlit segments remain faintly
# visible through the green polarizer. Other diagnostic codes use the label.
const SEGMENTS={"0":63,"1":6,"2":91,"3":79,"4":102,"5":109,"6":125,"7":7,
	"8":127,"9":111,"-":64,"O":63,"L":56," ":0}
const SEGMENT_AT=[Vector2(0,-.596),Vector2(.318,-.296),Vector2(.318,.296),
	Vector2(0,.596),Vector2(-.318,.296),Vector2(-.318,-.296),Vector2.ZERO]

func _update_digits():
	var marks=_meter_text.replace(".","")
	var numeric=marks.length() in [1,2,3,4]
	for ch in marks:
		if not SEGMENTS.has(ch): numeric=false
	display.visible=not numeric
	_lcd.visible=numeric
	if not numeric: return
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_polarizer(tool)
	var pitch=.99 if marks.length()==4 else 1.21
	var x=-pitch*.5*(marks.length()-1)
	for ch in _meter_text:
		if ch==".":
			_draw_segment(tool,Vector2(x-.5*pitch,.576),Vector2(.225,.179),false,true)
			continue
		for i in 7:
			_draw_segment(tool,SEGMENT_AT[i]+Vector2(x,0),Vector2(.578,.164),
				i in [1,2,4,5],(SEGMENTS[ch]&(1<<i))!=0)
		x+=pitch
	var film=StandardMaterial3D.new()
	film.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	film.cull_mode=BaseMaterial3D.CULL_DISABLED
	film.vertex_color_use_as_albedo=true
	film.vertex_color_is_srgb=true
	tool.set_material(film)
	_lcd.mesh=tool.commit()

# A single LCD face replaces the printed volts legend on the display. All
# strokes, icons and digits share one surface, rebuilt only on a reading.
func _stroke(tool:SurfaceTool,a:Vector2,b:Vector2,w:float):
	var q:=(b-a).normalized()*w*.5
	var p:=q.orthogonal()
	for v:Vector2 in [a-q+p,a-q-p,b+q+p,b+q+p,a-q-p,b+q-p]:
		tool.add_vertex(Vector3(v.x,-.008,v.y))

func _glyph(tool:SurfaceTool,x:float,z:float,points:Array):
	for j in range(2,points.size(),2):
		_stroke(tool,Vector2(x+points[j-2],z+points[j-1]),Vector2(x+points[j],z+points[j+1]),.038)

func _polarizer(tool:SurfaceTool):
	# Keep the molded bezel and shadow along its inner edge.
	for j in 8:
		for i in [0,1,2,1,3,2]:
			var t:float=(j+(i>>1))*.125
			tool.set_color(Color("c7ca9d").darkened(.245*exp(-t*8.)+.029*t))
			tool.add_vertex(Vector3(-.04+(2.678 if i%2 else -2.678),-.019,-.991+t*2.004))
	tool.set_color(Color("49533c"))
	for j in 41:
		var x:float=-2.42+j*.119
		_stroke(tool,Vector2(x,.899),Vector2(x,.819 if j%5 else .773),.032)
	_glyph(tool,2.013,-.759,[0.,0.,.443,0.,.443,.22,0.,.22,0.,0.])
	for j in 4:
		var x:float=2.089+j*.097
		_stroke(tool,Vector2(x,-.694),Vector2(x,-.604),.06)
	_stroke(tool,Vector2(2.499,-.683),Vector2(2.499,-.615),.051)
	tool.set_color(Color("262f21"))
	if _meter_unit=="Ω":
		# Open at the foot, with square serifs, to distinguish Ω from 0.
		var center:=Vector2(2.244,.016)
		var last:=center+Vector2.from_angle(2.18)*.222
		_stroke(tool,last,Vector2(2.005,last.y),.076)
		for i in range(1,19):
			var next:=center+Vector2.from_angle(2.18+5.065*i/18.)*.222
			_stroke(tool,last,next,.076)
			last=next
		_stroke(tool,last,Vector2(2.483,last.y),.076)
	else:
		_glyph(tool,-2.481,-.757,[0.,0.,.096,0.,.164,.062,.164,.182,.096,.243,0.,.243,0.,0.])
		_glyph(tool,-2.245,-.757,[.158,.019,.061,0.,0.,.055,0.,.188,.061,.243,.158,.224])
		_stroke(tool,Vector2(-2.487,-.414),Vector2(-2.251,-.414),.038)
		_stroke(tool,Vector2(2.055,-.174),Vector2(2.246,.226),.092)
		_stroke(tool,Vector2(2.246,.226),Vector2(2.437,-.174),.092)

func _draw_segment(tool:SurfaceTool,at:Vector2,size:Vector2,vertical:bool,on:bool):
	tool.set_color(Color("202a1c" if on else "b7b58a"))
	var a=size.x*.5
	var h=size.y*.5
	var bar=[Vector2(-a,0),Vector2(h-a,-h),Vector2(a-h,-h),
		Vector2(a,0),Vector2(a-h,h),Vector2(h-a,h)]
	for j in [0,1,2,0,2,3,0,3,4,0,4,5]:
		var v:Vector2=bar[j]
		v=at+(Vector2(v.y,v.x) if vertical else v)
		tool.add_vertex(Vector3(v.x-.066*v.y,0,v.y))

# A large chassis needs a clear surface. Keep the optics accessible on the
# return, pull the meter back and use the mat without printed controller bays.
func set_wide(on:bool,television:=false):
	work_mat.visible=not on
	wide_mat.visible=on
	scope_body.position=Vector3(36.,-.28,5.7) if on else Vector3(23.9,0,-10.6)
	meter_body.position=METER_AT-Vector3(0,0,2.18) if on else METER_AT
	# Pivot about the same rear socket. The base clears the small oak chest
	# and the reflector leaves space for even the upright television panel.
	lamp_rig.rotation.y=(-.842 if television else -.26) if on else 0.
	var cable_end:=Vector3(-4.5,0.,-21.6)
	var socket:=Vector3(-41.3,-.199 if on else -.28,-28.75)
	lamp_rig.position=socket-lamp_rig.basis*cable_end
	if on:
		if television:lamp_rig.position=Vector3(-48.27,-.199,-6.89)
		# The test deck parks the lamp meshes but copies the broad optical
		# mat. Keep this rubber pad and its spare lead with the lamp instead.
		if not _lamp_mat or television!=_long_lead:
			if _lamp_mat:_lamp_mat.free()
			_long_lead=television
			var lead:=lamp_rig.transform*(cable_end+Vector3.UP*.56) if television else Vector3.ZERO
			_lamp_mat=Fittings.new().lamp_mat(lamp_rig,lead)
		_lamp_mat.transform=lamp_rig.transform.affine_inverse()
	if _lamp_mat:_lamp_mat.visible=on
	task_light.look_at(lamp_rig.get_parent().to_global(Vector3(-13.7,0,.2)))

func _stamp(parent,at:Vector3,s:String,h:float,col:="f5d396",tilt:=-90.) -> Label3D:
	var tag=label(parent,at,s,h,col,tilt)
	tag.shaded=false
	tag.pixel_size=h/64.
	tag.font_size=76
	return tag

func _rest(parent,key:String,powered:bool,surface:float,staged:=false):
	var name_id=_part_name(key,powered)
	var obj=tool_mesh(key,powered)
	parent.add_child(obj)
	obj.position=Vector3(0,surface+CLEARANCE[name_id],-LENGTH[name_id]*.5)
	if staged:
		var a={"driver":.019,"tweezers":-.025,"insert":0.,"pick":.03}[key]
		obj.rotation.y=a
		obj.position.x=-sin(a)*LENGTH[name_id]*.5
	models[key]=obj

func _face(parent,row:int):
	var y=-4.85-row*5
	var handle=_add(parent,"Front",Vector3(0,y,OPEN_FACE))
	_stamp(handle,Vector3(-9.175,.036,.871),"0"+str(row+1),1.18,"eac793",0)
	hit(handle,"drawer"+str(row),Vector3(0,0,.602),Vector3(43.38,4.72,1.61))
	# Include the protruding brass pull at shallow viewing angles.
	hit(handle,"drawer"+str(row),Vector3(0,0,1.934),Vector3(9.1,1.67,1.44))

func keycap(id:String) -> String:
	var key:int={"driver":KEY_1,"pick":KEY_2,"tweezers":KEY_3,"meter":KEY_4}.get(id,KEY_NONE)
	return Bindings.label(bindings,key) if key else KEYS.get(id,"")

func _collar(owner:Node3D,key:String):
	var cap:=keycap(key)
	Fittings.new().indexing(owner)
	var h:=.811 if cap.length()<=1 else minf(.493,1.55/cap.length())
	_stamp(owner,Vector3(-2.056,.435,-4.998),cap,h)

func _open_drawer(parent,row:int,equipped:String) -> Node3D:
	var drawer=group(parent,Vector3(0,-4.85-row*5,DRAWER_Z))
	_add(drawer,"Runner")
	_add(drawer,"Cleaning" if row==0 else "Supplies")
	var fill:=OmniLight3D.new()
	drawer.add_child(fill)
	fill.position=Vector3(-6,15,4)
	fill.light_cull_mask=LAYER
	fill.light_color=Color("ffe2bb")
	fill.light_energy=.39
	fill.omni_range=38.
	fill.omni_attenuation=.58
	if row==0:
		var probes=group(drawer,Vector3(PROBE_SLOT,0,0))
		_collar(probes,"meter")
		if equipped!="meter":
			_rest(probes,"meter",false,-.134)
		hit(probes,"meter",Vector3.UP*.36,Vector3(6.18,1.62,12.54))
	hit(drawer,"supplies",Vector3(-PROBE_SLOT,.386,0),Vector3(6.18,1.62,12.54))
	return drawer

func _partition(owner:Node3D,id:String):
	var insert:=group(owner)
	models[id]=insert
	var twin:=id=="divider_b"
	var upgraded:="UP39" in upgrades
	Fittings.new().partition(insert,twin,upgraded)
	if upgraded:
		# A modular organizer converts the two divider inserts into marked bins.
		var supply_keys:=["ribbon","tape"] if twin else ["swab","paste"]
		for i in 2:
			var amount:int=stock.get(supply_keys[i],0)
			var z:float=(i-.5)*5.67
			_stamp(insert,Vector3(0,.741,z),"%s  %d"%[supply_keys[i].to_upper(),amount],.625,"ffe8b0" if amount else "ffa76b")

func _slot(parent,pos:Vector3,key,index:int,equipped:String,powered:bool,arrange:bool):
	var owner=group(parent,pos)
	cells[index]=owner
	var staged=index>=8
	var divider:bool=key in Organizer.DIVIDERS
	var w=3.42 if staged else 6.21
	var bed=0.004
	if staged:
		if arrange:
			_add(owner,"Empty").scale.x=.55
			bed=-.284
	elif key!=null and not divider:
		_add(owner,"Home"+_part_name(key,powered))
		bed=-.134
		_collar(owner,key)
	else:
		_add(owner,"Empty")
		Fittings.new().lining(owner)
	var id="bay"+str(index)
	if divider:
		_partition(owner,key)
		id=key
	elif key!=null and key!=equipped:
		_rest(owner,key,powered,bed,staged)
		id=key
	if arrange or key!=null:
		hit(owner,id,Vector3.UP*.398,Vector3(w,1.416,11.66 if staged else 12.41))
	if arrange:
		_stamp(owner,Vector3(0,.782,5.712),str(index%4+1),.618,"f5dba6")

func _layout(parent) -> Array:
	var bg=_place(parent,PLAIN,Vector3(0,1.291,-3.858))
	bg.scale=Vector3(1.514,1,2.112)
	var rows=[]
	for row in 2:
		var rack=group(parent,Vector3(-14.14+row*28.28,3.286,.516))
		_add(rack,"Rack")
		_stamp(rack,Vector3(0,-.194,8.302),"D R A W E R     0"+str(row+1),.871,"f9dfae")
		rows.append(rack)
	_stamp(parent,Vector3(-14.14,1.461,-12.41),"S T A G I N G",.865,"f9dfae")
	rows.append(group(parent,Vector3(0,3.299,-12.822)))
	return rows

func moving()->bool:
	for row in 2:
		if travel[row]!=(1. if row==open_row else 0.): return true
	return false

# Face, handle, tools and their hit volumes share the same carriage. A new
# selection reverses the current move without leaving an animation running.
func advance(dt:float):
	for row in 2:
		if not slides.has(row): continue
		var target:=1. if row==open_row else 0.
		var seconds:=OPEN_SECONDS if row==open_row else CLOSE_SECONDS
		travel[row]=move_toward(travel[row],target,dt/seconds)
		var fraction:float=1.-pow(1.-travel[row],2.6)
		slides[row].position.z=(CLOSED_FACE-OPEN_FACE)*(1.-fraction)
		if trays.has(row): trays[row].visible=travel[row]>0.

func ray(origin:Vector3,dir:Vector3,drag_plug:=false) -> Array:
	var nearest:=super.ray(origin,dir,drag_plug)
	if nearest[0].is_empty(): return nearest
	# Never pick a moving tool through the solid oak top.
	var surface:Variant=LIP.intersects_ray(origin,dir)
	if surface!=null and origin.distance_squared_to(surface)<nearest[1]: return ["",INF]
	return nearest

func tools(parent,slots:Dictionary,equipped:String,powered:bool,open:int,arrange:bool,wide:=false):
	targets=[]
	models={}
	cells={}
	slides={}
	trays={}
	open_row=open
	if arrange: travel=[0.,0.]
	var active:=Organizer.effective(slots,wide and not arrange)
	var racks=_layout(parent) if arrange else []
	for row in 3:
		var holder:Node3D
		var first_interactive:=targets.size()
		if arrange:
			holder=racks[row]
		elif row<2:
			slides[row]=group(parent)
			_face(slides[row],row)
			if open!=row and travel[row]<=0.: continue
			first_interactive=targets.size()
			holder=_open_drawer(slides[row],row,equipped)
			trays[row]=holder
		elif wide:
			continue
		else:
			holder=group(parent,Vector3(21.68,0,.8))
		var step=PITCH if row<2 else 3.72
		if arrange:Fittings.new().index_tabs(holder,step)
		for i in 4:
			var index=row*4+i
			_slot(holder,Vector3((i-1.5)*step,0,0),active.find_key(index),
				index,equipped,powered,arrange)
		if row<2 and not arrange and open!=row:
			targets.resize(first_interactive)
	advance(0.)
