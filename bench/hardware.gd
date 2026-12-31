extends "res://bench/geometry.gd"
const Components=preload("res://bench/components.gd")
const Deep=preload("res://bench/teardown.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const CaseTrim=preload("res://bench/case_trim.gd")
const FastenerMesh=preload("res://bench/fastener_mesh.gd")
## The worktop is measured in cm. Keep service positions in device-local space
## so the same hit volumes work from the mat, side view and microscope.
const Devices=preload("res://shop/new_devices.gd")
const Neighborhood=preload("res://bench/neighborhood/models.gd")
const Fit = preload("res://bench/service.gd")
const Catalog = preload("res://shop/catalog.gd")
const SCREW_ASSET=preload("res://assets/device/body.glb")
static var HEIGHT={"console":6.365,"pc":21.106,"tv":3.13}.merged(Devices.HEIGHT)
static var EXTENT={"console":Vector2(14.7,11.2),"pc":Vector2(13.2,14.55),"tv":Vector2(25.,15.)}.merged(Devices.EXTENT)
static var SCREWS={"console":Vector3(12.19,-8.93,8.93),"pc":Vector3(11.96,-13.871,12.726),"tv":Vector3(23.48,-13.71,13.71)}.merged(Devices.SCREWS)
const POWER={"console":Vector3(4.43,2.63,11.397),"pc":Vector3(13.61,11.745,11.893),"tv":Vector3(-22.804,-.354,13.432)}
const FAN={"console":Vector3(-6.206,4.76,-.271),"pc":Vector3(-2.8,13.42,-5.24)}
const LEAD={"console":Vector3(1.45,3.2,7.12),"pc":Vector3(4.64,3.87,1.49)}
const LOOSE={"console":Vector3(-.35,3.55,6.43),"pc":Vector3(3.11,4.36,1.63)}
const CPU=Vector3(-2.8,4.82,-5.24)
const LINT=Vector3(-1.79,2.66,1.74)
const LATCHES=[Vector3(11.06,2.245,-3.46),Vector3(.29,2.245,11.438)]
const FLEX=Vector3(5.42,2.232,5.34)
const SIDES={"console":Vector3(0,0,1),"pc":Vector3(1,0,0),"tv":Vector3(0,-1,0)}
var pad:Node3D
var r:Dictionary
var kind:String
var cozy:bool
var back:bool
var rotor:Node3D
var display:ShaderMaterial
var pulse:Node3D
var target_key:=""
var target_pos:=Vector3.ZERO
var target_parent:Node3D
var lens_center:=Vector3.ZERO
var points:Dictionary={}
var elapsed:=0.
var extended:=false
var cable_motion:Dictionary={}
var previous_bend:=-1

func _init(device:String):
	kind=device
	if kind not in Devices.IDS:
		register_parts(load("res://assets/device/"+kind+".glb"))
		register_parts(load("res://assets/device/"+kind+"_inside.glb"))
	register_parts(SCREW_ASSET)

func build(parent:Node,state:Dictionary,rear:bool,tech:bool,selected:int):
	targets.clear()
	models.clear()
	points.clear()
	r=state
	back=rear
	cozy=not tech
	pad=group(parent)
	pad.name=Catalog.MODEL[kind]
	rotor=null
	display=null
	pulse=null
	target_key=""
	target_parent=null
	extended=false
	var size:Vector2=EXTENT[kind]
	var y:float=HEIGHT[kind]
	if kind in Devices.IDS:
		Neighborhood.build(self,parent,state,selected)
	else:
		part(pad,"Base")
		if r.stage=="inside":
			inside(parent)
			carrier(parent,size,y)
		else:
			models.cover=part(pad,"Lid")
			CaseTrim.new().fit(models.cover,kind)
			hit(pad,"rear",Vector3(0,y-.52,0),Vector3(size.x*1.92,1.,size.y*1.94))
	tray(parent,selected,size.x+2.334,y)
	if r.stage=="inside" and rear:
		var goal:String="cover" if Fit.done(r) else Fit.current(r)[0]
		focus(goal)
	elif Fit.front(r) and not rear and not r.tested and r.stage!="isolate" and (r.stage!="test" or r.applied):
		focus("power")
	elif rear and r.stage=="loosen" and r.turns.count(0)==4:
		focus("rear")
	elif rear and r.stage in ["tighten","loosen"]:
		var pending:=Fasteners.first_match(r,selected) if selected>=0 else -1
		if pending<0:
			for i in 4:
				if r.turns[i]!=(0 if r.stage=="loosen" else 2):
					pending=i
					break
		if pending<0: return
		if selected<0 and r.stage=="tighten" and 1 in r.turns: pending=r.turns.find(1)
		if r.stage=="tighten" and tech and selected==-1 and not r.turns[pending]: focus("slot"+str(Fasteners.owner(r,pending)))
		else: focus("screw"+str(pending))

func focus(id:String):
	for t in targets:
		if t[1]!=id: continue
		target_key=id
		target_parent=t[0]
		target_pos=t[2].get_center()
		lens_center=target_pos if target_parent==pad else Vector3.ZERO
		if kind not in Devices.IDS and target_key in ["refit","cover"]: lens_center=CPU if kind=="pc" else (FLEX if kind=="tv" else LINT)
		if id in Devices.DRAG.get(kind,{}):
			for t2 in targets:
				if t2[1]==Devices.DRAG[kind][id]: lens_center=pad.to_local((target_world()+t2[0].to_global(t2[2].get_center()))*.5)
		if id=="fan_in": lens_center=(LEAD[kind]+LOOSE[kind])*.5
		break

func target_world()->Vector3:
	return target_parent.to_global(target_pos) if is_instance_valid(target_parent) else pad.global_position

func tray(parent:Node3D,selected:int,x:float,y:float):
	var dims:Vector3=SCREWS[kind]
	var holder:=group(parent,Vector3(x,.17,.6))
	preload("res://bench/desk_fittings.gd").new().fasteners(holder)
	for i in 4:
		var socket:=Vector3(.072,.247,(i-1.5)*3.876)
		var hole:=Vector3(dims.x*(1 if i%2 else -1),y,dims.y if i<2 else dims.z)
		var tag:=label(holder,socket+Vector3(-.898,.146,-1.12),Fasteners.code(r,i),.704,"ffdc96")
		tag.shaded=false
		tag.outline_size=4
		tag.outline_modulate=Color("112e2b")
		if Fasteners.loose(r,i):
			if i!=selected:
				var base:=group(holder,socket+Vector3(.37,.503,-.36))
				var screw:=FastenerMesh.part(self,base,i)
				screw.rotation=Vector3(-1.446,0,.18)
				screw.scale=Vector3.ONE*1.43
				base.rotation.y=.181*i-.31
				models["screw"+str(i)]=base
			hit(holder,"slot"+str(i),socket+Vector3.UP*.256,Vector3(3.75,1.28,3.79))
		# Keep the selection inside the open cup, below the code plate.
		# The socket and its entire hit volume remain fixed.
		if selected==i: ring(holder,socket+Vector3(.23,.129,.373),1.069)
		if r.stage=="inside": continue
		if r.turns[i]:
			var screw:=FastenerMesh.part(self,pad,i,hole+Vector3.UP*(.06 if r.turns[i]==2 else .51))
			screw.scale=Vector3.ONE*1.42
			screw.rotation.y=.329*i+(.73 if r.turns[i]==1 else 0.)
			models["screw"+str(i)]=screw
		hit(pad,"screw"+str(i),hole+Vector3.UP*.294,Vector3(2.029,1.127,2.095))
		if r.stage=="tighten" or (r.stage=="loosen" and r.turns.count(0)<4):
			if cozy and (r.turns[i]>0 if r.stage=="loosen" else r.turns[i]<2) or (Fasteners.matches(r,selected,i) and not r.turns[i]):
				ring(pad,hole+Vector3.UP*.092,.721,GOLD)
			# Leave paired codes distinct and clear neighboring hardware and
			# factory markings. Only the ink moves, never the screw or its ID.
			var inset:=1.398 if kind in ["mouse","speaker","console"] else 1.86
			var offset:=Vector3(-signf(hole.x)*inset,.17,0.)
			if kind=="phone" and i<2:offset.z=-.5
			if kind=="speaker":offset.z=signf(hole.z)*.406
			if kind=="router":offset.z=signf(hole.z)*.219
			if kind=="console" and i>=2:offset.z=.146
			var dark:=kind in ["console","mouse","router","mini","synth"]
			var number:=label(pad,hole+offset,Fasteners.code(r,i),.706,BLACK if dark else "ffe6b8")
			number.shaded=false
			number.outline_size=7
			number.outline_modulate=Color("fff7e6" if dark else "0c241f")

func carrier(parent:Node3D,size:Vector2,y:float):
	# A padded return holds the actual lid on edge, outside the optical field.
	var x:=-size.x-(8.3 if kind=="tv" else 6.39)
	var cradle:=group(parent,Vector3(x,.27,-.64))
	preload("res://bench/desk_fittings.gd").new().carrier(cradle,kind,5.30,2.*size.y+.7,true)
	var rack:=group(cradle,Vector3(0,.72+size.x*.961,0))
	rack.rotation.z=1.327 if kind=="tv" else 1.25
	CaseTrim.new().fit(part(rack,"Lid",Vector3.DOWN*(y-.49)),kind)
	models.rear=rack
	hit(rack,"cover",Vector3.ZERO,Vector3(1.983*size.x,2.086,1.957*size.y))
	var tab:=label(cradle,Vector3(4.466,1.12,0),"PANEL",.791,"ffe3b4")
	tab.rotate_y(PI/2)

func front():
	var v:Vector3=POWER[kind]
	var outward:Vector3=SIDES[kind]
	hit(pad,"power",v,Vector3(2.383,2.461,2.269))
	if kind=="tv":
		var glass:=MeshInstance3D.new()
		glass.name="Display"
		var surface:=QuadMesh.new()
		surface.size=Vector2(48.378,27.116)
		glass.mesh=surface
		pad.add_child(glass)
		glass.position=Vector3(0,-.216,-.793)
		glass.basis=Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN)
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		display=ShaderMaterial.new()
		display.shader=preload("res://bench/lumen.gdshader")
		glass.material_override=display
		glass.visible=r.tested or r.stage=="isolate"
		display.set_shader_parameter("fault",r.stage=="isolate")
		display.set_shader_parameter("complete","signal" in r.checks)
	if not r.tested and r.stage!="isolate" and not (r.stage=="test" and r.applied): return
	var lamp:Vector3={"console":Vector3(0,2.63,11.266),"pc":Vector3(13.54,9.043,11.893),"tv":Vector3(-21.689,-.202,13.432)}[kind]
	var c:=MINT if r.tested else "ffd068"
	pulse=box(pad,lamp,Vector3(1.819,.239,.033),c,.015) if kind=="console" else disk(pad,lamp,.151,.058,c)
	if kind!="console": pulse.quaternion=Quaternion(Vector3.UP,outward)

func inside(parent:Node3D):
	Components.install(self,pad,"Inside")
	if kind=="tv":
		lumen()
		return
	var pc:=kind=="pc"
	var free:=Fit.completed(r,"fan_out") and not Fit.completed(r,"fan_in")
	var lifted:=Fit.parked(r)
	var ctr:Vector3=FAN[kind]
	var bracket:=group(pad)
	var name_id:="Cooler" if pc else "Fan"
	var at:=Vector3(25.512 if pc else 26.75,0.,.914)
	if lifted:
		var base:=Vector3(13.827 if pc else 13.9,.468,14.166)
		box(parent,at+Vector3.UP*.252,base,"19342e",.959)
		box(parent,at+Vector3.UP*.398,base*Vector3(.953,.228,.953),"162823",.83)
		bracket.reparent(parent,false)
		var surface_y:=minf(library[name_id].get_aabb().position.y,library["LooseLead"].get_aabb().position.y)
		bracket.position=at-Vector3(ctr.x,surface_y-.515,ctr.z)
		extended=true
	models.lift=bracket
	models.refit=bracket
	Components.install(self,bracket,name_id)
	rotor=group(bracket,ctr)
	part(rotor,"Rotor",-ctr)
	models.cable=part(bracket,"LooseLead" if free else "Lead")
	previous_bend=-1
	if not lifted:
		var plug:Vector3=LOOSE[kind] if free else LEAD[kind]
		hit(pad,"fan_in" if free else "fan_out",plug,Vector3(1.675,1.53,1.664))
		if free: hit(pad,"jack",LEAD[kind],Vector3(1.629,1.39,1.596))
		hit(pad,"lift",ctr,Vector3(9.146 if pc else 10.,.703,9.149 if pc else 10.))
	else:
		hit(bracket,"refit",ctr,Vector3(11.817,2.422,11.733))
	if pc:
		for i in 4:
			var key:="Screw"+str(i)
			var pos:=Vector3(-7.03 if i%2==0 else 1.43,13.49,-9.47 if i<2 else -1.01)
			var loose:=Fit.completed(r,"bolt"+str(i)) and not Fit.completed(r,"seat"+str(i))
			var bolt:="seat"+str(i) if Fit.completed(r,"refit") else "bolt"+str(i)
			var partial:bool=r.partial and Fit.current(r)[0]==bolt
			if Deep.engaged(r) and (Fit.done(r) or r.step==0):
				bolt=Deep.stud("td_aux4",i)
				loose=Deep.state(r,bolt)==0
				partial=absi(Deep.state(r,bolt))==1
			var via:=group(bracket,pos+Vector3.UP*(.14 if partial else (.26 if loose else 0.)))
			if loose and Deep.is_stud(bolt):
				ring(via,Vector3.UP*.086,.526,"8bd6bb")
			else: part(via,key,-pos)
			models[bolt]=via
			if not lifted: hit(pad,bolt,pos+Vector3.UP*.214,Vector3(1.968,1.267,1.968))
		if not Fit.completed(r,"old"): part(pad,"OldPaste")
		elif Fit.completed(r,"die"): part(pad,"FreshPaste")
		if lifted: hit(pad,"die" if Fit.completed(r,"old") else "old",CPU,Vector3(4.701,1.21,4.714))
	else:
		if not Fit.completed(r,"lint"):
			part(pad,"Lint")
			if lifted: hit(pad,"lint",LINT,Vector3(3.89,2.318,5.96))
	hit(pad,"inside",Vector3(0,1.03,0),Vector3(24.,1.9,21.63))

func lumen():
	for i in 2:
		var name_id:="bottom" if i else "top"
		var open:=Fit.completed(r,name_id) and not Fit.completed(r,"lock"+str(i))
		var p:Vector3=LATCHES[i]
		var id:="lock"+str(i) if open else name_id
		var pivot:=group(pad,p)
		part(pivot,("Open" if open else "Latch")+str(i),-p)
		models[name_id]=pivot
		models["lock"+str(i)]=pivot
		hit(pad,id,p+Vector3.UP*.135,Vector3(5.29,1.,1.68))
	if not Fit.completed(r,"strip") or Fit.completed(r,"tape"):
		models.strip=part(pad,"Tape")
		models.tape=models.strip
		hit(pad,"strip",FLEX+Vector3.UP*.444,Vector3(2.746,1.372,4.181))
	if not Fit.completed(r,"damaged"):
		part(pad,"Damaged")
		hit(pad,"damaged",FLEX,Vector3(4.263,1.047,5.05))
		hit(pad,"damaged",Vector3(11.03,2.237,-1.343),Vector3(3.88,.691,2.32))
		hit(pad,"damaged",Vector3(.29,2.237,9.027),Vector3(3.88,.691,2.32))
	elif Fit.completed(r,"path"):
		models.path=part(pad,"Ribbon")
		if not Fit.completed(r,"tape"): hit(pad,"tape",FLEX+Vector3.UP*.28,Vector3(4.1,1.354,4.876))
	else:
		hit(pad,"path",LATCHES[0]+Vector3(0,.415,1.037),Vector3(5.292,1.316,3.104))
	hit(pad,"inside",Vector3(0,1.,0),Vector3(48.52,1.742,28.27))

func drag(origin:Vector3,direction:Vector3):
	if kind in Devices.IDS:
		Neighborhood.drag(self,origin,direction)
		return
	if kind not in ["console","pc"] or not models.has("cable"): return
	var start:Vector3=LOOSE[kind]
	var end:Vector3=LEAD[kind]
	var hit_plane:=Plane(pad.global_basis.y,pad.to_global(start))
	var target:Variant=hit_plane.intersects_ray(origin,direction)
	if target==null: return
	var axis:Vector3=(end-start).slide(Vector3.UP)
	var amount:=clampf((pad.to_local(target)-start).dot(axis)/axis.length_squared(),0.,1.)
	var tick:=roundi(amount*20.)
	if previous_bend==tick: return
	previous_bend=tick
	if not cable_motion.has(tick):
		# Only the free tip and the last few centimetres move. Keep the
		# seated fan, fixed wire run and the source mesh untouched.
		var cable:Mesh=library.LooseLead
		var moving:=ArrayMesh.new()
		var u:=tick*.05
		var displacement:Vector3=(end-start)*u+Vector3.UP*.37*sin(PI*u)
		for i in cable.get_surface_count():
			var arrays:=cable.surface_get_arrays(i)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for n in points.size():
				var weight:=1.-smoothstep(.93,2.32,points[n].distance_to(start))
				points[n]+=displacement*weight
			arrays[Mesh.ARRAY_VERTEX]=points
			moving.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			moving.surface_set_material(i,cable.surface_get_material(i))
		cable_motion[tick]=moving
	models.cable.mesh=cable_motion[tick]

func update(dt:float,testing:String,reduced:bool):
	elapsed+=dt
	if kind in Devices.IDS: Neighborhood.update(self,dt,testing,reduced)
	if is_instance_valid(pulse) and not reduced:
		pulse.visible=r.tested or sin(elapsed*5.84)>.0
	if display:
		display.set_shader_parameter("test_mode",1 if testing=="load" else (2 if testing=="signal" else 0))
		display.set_shader_parameter("reduced",reduced)

func respond(id:String,powered:bool):
	if kind in Devices.IDS and Neighborhood.respond(self,id,powered): return
	if not models.has(id): return
	var node:Node3D=models[id]
	var tween:=node.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if Fasteners.is_thread(id):
		var loosen:bool=r.stage=="loosen" or id.begins_with("bolt") or (Deep.is_stud(id) and Deep.state(r,id) in [0,-1])
		tween.tween_property(node,"rotation:y",node.rotation.y,.146 if powered else .216).from(node.rotation.y+(-4.213 if loosen else 4.213))
		tween.parallel().tween_property(node,"position:y",node.position.y,.156).from(node.position.y+.41)
	elif id in ["top","bottom","lock0","lock1"]:
		tween.tween_property(node,"rotation:x",0.,.152).from(-.691 if id.begins_with("lock") else .901)
	else:
		tween.tween_property(node,"position:y",node.position.y,.27).from(node.position.y+1.441)
