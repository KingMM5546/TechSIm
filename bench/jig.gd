extends RefCounted
## A sectional parts mat with the opened device fitted in the central well.
## Empty wells identify the seats and hold their retainers. A component
## reaches its own return well only when its removal has been committed.
const Mounted=preload("res://bench/mounted.gd")
const Fingers=preload("res://bench/contact_face.gdshader")
const Components=preload("res://bench/components.gd")
const Deep=preload("res://bench/teardown.gd")
const Kit=preload("res://bench/neighborhood/kit.gd")
const Repair=preload("res://bench/repair.gd")
const Catalog=preload("res://shop/catalog.gd")
const MeshScrew=preload("res://bench/fastener_mesh.gd")
const PAPER:="ffe9bb"
const BRASS:="d2a267"
const MINT:="80f7c0"
const GOLD:="ffbc66"
const SAGE:="a9c9b5"
const DARK:="122b28"
const INK:="0e211e"
const RED:="f2704d"
var stock:=preload("res://bench/jig_stock.gd").new()
var hw
var r:Dictionary
var kind:String
var root:Node3D
var plug:Node3D
var loom:Node3D
var last_layout:={}
var motions:=[]
var moving:Array[Tween]=[]
var suspended:Array[Tween]=[]
var film:ShaderMaterial
var holders:={}
var count_label:Label3D
var fitted:Mounted
var connector:Node3D
const FINGERS_AT:=Vector3(5.336,.421,3.465)
const FINGERS_SIZE:=Vector2(6.57,2.75)

# The projection exists only for the duration of a held input. Report
# lateral coverage in the fitted equivalents expected by Teardown.action.
# Press/release without travel remains available in Cozy and with Assist.
class Wipe:
	const GOAL:=1.008 # two pitches across the thirteen P1 contacts
	var last:=Vector2.INF
	var band:=Vector2.INF
	var best:=Vector2.INF

	func length_on_pad()->float:
		return best.y-best.x if best.is_finite() else 0.

	func pass_length()->float:
		return 24.*length_on_pad()/GOAL

	func add(pos:Vector2,limit:Vector2):
		var previous:=last
		last=pos
		if not pos.is_finite() or not previous.is_finite():
			band=Vector2.INF
			return
		# Clip the actual stroke. One fast mouse event may cross an entire
		# contact. Disconnected runs must not add up to a pass.
		var d:=pos-previous
		var start:=0.
		var stop:=1.
		for axis in 2:
			if absf(d[axis])<.00001:
				if absf(previous[axis])>limit[axis]:
					band=Vector2.INF
					return
			else:
				var a:=(-limit[axis]-previous[axis])/d[axis]
				var b:=(limit[axis]-previous[axis])/d[axis]
				start=maxf(start,minf(a,b))
				stop=minf(stop,maxf(a,b))
		if start>stop:
			band=Vector2.INF
			return
		var x0:=previous.x+d.x*start
		var x1:=previous.x+d.x*stop
		if not band.is_finite() or start>0.:band=Vector2(x0,x0)
		band=Vector2(minf(band.x,x1),maxf(band.y,x1))
		if band.y-band.x>length_on_pad():best=band
		if stop<1.:band=Vector2.INF

func wipe(stroke:Wipe,camera:Camera3D,at:Vector2):
	if not is_instance_valid(film) or not hw.models.has("td_main"):return
	var inv:Transform3D=hw.models.td_main.global_transform.affine_inverse()
	var origin:Vector3=inv*camera.project_ray_origin(at)
	var ray:Vector3=inv.basis*camera.project_ray_normal(at)
	var local:Variant=Plane(Vector3.UP,FINGERS_AT).intersects_ray(origin,ray)
	if local==null:
		stroke.add(Vector2.INF,FINGERS_SIZE*.5)
		return
	var p:Vector3=local-FINGERS_AT
	stroke.add(Vector2(p.x,p.z),FINGERS_SIZE*.5)
	if stroke.best.is_finite():film.set_shader_parameter("wipe_band",stroke.best)

func dry():
	if is_instance_valid(film):film.set_shader_parameter("wipe_band",Vector2(7.,-7.))

func draw_wipe(c:Control,tip:Vector2,stroke:Wipe):
	var at:=tip.clamp(Vector2(21.,26.),Vector2(1246.,699.))
	if not at.is_equal_approx(tip):
		c.draw_line(tip,at,Color("092123"),4.,true)
		c.draw_line(tip,at,Color("b9edce"),1.5,true)
	var amount:=clampf(stroke.length_on_pad()/Wipe.GOAL,0.,1.)
	c.draw_arc(at,15.,0.,TAU,48,Color("092123dd"),5.,true)
	if amount>0.:
		c.draw_arc(at,15.,-PI*.5,TAU*amount-PI*.5,48,Color("b9edce") if amount>=1. else Color("ffe9bb"),2.5,true)
	if amount>=1.:
		c.draw_polyline(PackedVector2Array([at+Vector2(17.,-16.),at+Vector2(21.,-12.),at+Vector2(28.,-20.)]),Color("092123"),5.,true)
		c.draw_polyline(PackedVector2Array([at+Vector2(17.,-16.),at+Vector2(21.,-12.),at+Vector2(28.,-20.)]),Color("b9edce"),2.5,true)

# Keep generous fitted hit boxes, but make them children of their own mesh.
# An imported part may be scaled and rotated relative to its compartment.
func _moving_hit(piece:Node3D,frame:Node3D,id:String,at:Vector3,size:Vector3):
	var proxy:Node3D=hw.group(piece)
	proxy.transform=piece.global_transform.affine_inverse()*frame.global_transform
	hw.hit(proxy,id,at,size)

func hold(paused:bool):
	# On its last tick a finished tween may still be valid. Only resume a
	# motion this particular gesture found running and paused itself.
	if paused:
		for tween in moving:
			if tween.is_valid() and tween.is_running():
				tween.pause()
				suspended.append(tween)
	else:
		for tween in suspended:
			if tween.is_valid():tween.play()
		suspended.clear()

func _track(t:Tween,seconds:float,refresh:Callable):
	if not moving.has(t):moving.append(t)
	if refresh.is_valid():t.parallel().tween_method(refresh,0.,1.,seconds)

func lens_point(camera:Camera3D,cursor:Vector2,id:String)->Vector3:
	var fallback:Vector3=hw.pad.global_position
	for target in hw.targets:
		if target[1]!=id:continue
		var obj:Node3D=target[0]
		var box:AABB=target[2]
		fallback=obj.to_global(box.get_center())
		var inv:=obj.global_transform.affine_inverse()
		var hit:Variant=box.intersects_ray(inv*camera.project_ray_origin(cursor),inv.basis*camera.project_ray_normal(cursor))
		if hit==null:continue
		if target.size()>3:
			var precise:Dictionary=target[3].intersect_ray(inv*camera.project_ray_origin(cursor),inv.basis*camera.project_ray_normal(cursor))
			if not precise:continue
			hit=precise.position
		var spot:Vector3=obj.to_global(hit)
		# A lens rebuild completes any current transition. Follow the chosen
		# point to that same part's fitted transform, including a lifted card.
		while obj!=root:
			var key:Variant=hw.models.find_key(obj)
			if key!=null and last_layout.has(key):return last_layout[key]*obj.to_local(spot)
			obj=obj.get_parent()
		return spot
	return fallback

func label(parent:Node3D,at:Vector3,text:String,px:float,color:=PAPER)->Label3D:
	var node:Label3D=hw.label(parent,at,text,px,color)
	node.shaded=false
	node.outline_size=4
	node.outline_modulate=Color("072422")
	node.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func block(base:Node3D,at:Vector3,w:float,d:float,tone:=DARK)->Node3D:
	var bay:Node3D=hw.group(base,at)
	stock.well(bay,w,d,tone)
	return bay

func plate(base:Node3D,at:Vector3,text:String,width:float,tone:="a06138",size:=.506)->Node3D:
	var item:Node3D=hw.group(base,at)
	stock.badge(item,width,tone)
	label(item,Vector3.UP*.068,text,size)
	return item

func build(model,parent:Node3D,state:Dictionary):
	hw=model
	r=state
	kind=Deep.name_of(state)
	hw.targets.clear()
	hw.models.clear()
	hw.r=state
	hw.pad=hw.group(parent)
	root=hw.pad
	root.name="PartsMat"
	if kind!="pad":
		hw.points.clear()
		hw.display=null
		hw.pulse=null
		hw.rotor=null
		hw.target_key=""
	motions=[]
	moving.clear()
	suspended.clear()
	holders.clear()
	film=null
	fitted=Mounted.new()
	connector=null
	stock.rail(root)
	var head:String=Catalog.MODEL[kind].to_upper()
	label(root,Vector3(-14.78,.437,-8.697),head,.525,SAGE)
	label(root,Vector3(0,.437,-8.687),"SERVICE AREA B    /    MAGNIFIED" if Deep.lifted(r) else "CIRCUIT    /    A   •   COMPONENTS",.47,PAPER)
	count_label=label(root,Vector3(14.79,.437,-8.698),"",.444,SAGE)
	_count_retained()
	var deck:Node3D=hw.group(root,Vector3.UP*.621)
	if Deep.lifted(r):
		if kind=="pc":
			var bench:Node3D=hw.group(deck,Vector3(3.848,0,0))
			bench.scale=Vector3.ONE*.866
			_underside(bench)
			_carrier(deck)
		else:_underside(deck)
	else: _modules(deck)
	if r.teardown.damage:
		var id:String=r.teardown.damage
		for entry in hw.targets:
			if id!=entry[1] or entry.size()>3: continue
			var point:Vector3=root.to_local(entry[0].to_global(entry[2].get_center()))
			point.y+=entry[2].size.y*.5
			var bent:Node3D=hw.group(root,point)
			hw.box(bent,Vector3.UP*.066,Vector3(1.1,.147,.236),RED,.067).rotation.z=.31
			hw.box(bent,Vector3(.53,.03,-.32),Vector3(.18,.18,.71),BRASS,.08).rotation.x=-.51
			hw.ring(bent,Vector3(0,.28,0),.994,RED)
			break
	var current:={}
	for id in hw.models:
		var p:Node3D=hw.models[id]
		var before:String=id
		var fresh:String={"td_card":"td_new_card","td_link":"td_new_link"}.get(id,"")
		if fresh and fresh in last_layout and fresh not in hw.models: before=fresh
		if last_layout.has(before):
			var start:Transform3D=p.get_parent().global_transform.affine_inverse()*last_layout[before]
			if not p.transform.is_equal_approx(start): motions.append([p,start,p.transform])
		current[id]=p.global_transform
	last_layout=current

func _count_retained():
	var loose:=0
	for state in r.teardown.studs.values():
		if state==0:loose+=1
	var partial:int=r.teardown.studs.size()-loose
	count_label.text="SCREWS   •   %d OUT"%loose+("   /   %d PARTIAL"%partial if partial else "")

func stud(parent:Node3D,id:String,at:Vector3,scale:=1.):
	var cup:Node3D=hw.group(parent,at)
	stock.ferrule(cup)
	var screw:Node3D=hw.group(cup)
	hw.models[id]=screw
	holders[id]={"stem":MeshScrew.part(hw,screw,0),"ring":null,"spin":null}
	if not Deep.is_out(r,Deep.owner(id)):
		hw.hit(cup,id,Vector3.UP*.531,Vector3(1.28,1.102,1.45))
	cup.scale=Vector3.ONE*scale
	_place_stud(id)

func _place_stud(id:String):
	var turn:=Deep.state(r,id)
	var screw:Node3D=hw.models[id]
	var holder:Dictionary=holders[id]
	var spin:Tween=holder.spin
	if spin and spin.is_valid():spin.kill()
	holder.spin=null
	holder.stem.scale=Vector3(1.422,.484 if turn else .87,1.422)
	if not turn:
		screw.position=Vector3(0,.827,.204)
		screw.rotation=Vector3(-1.051,0,.127)
		if not holder.ring:holder.ring=hw.ring(screw.get_parent(),Vector3.UP*.231,.576,MINT)
	else:
		screw.position=Vector3.UP*(.416 if turn==2 else .778)
		screw.rotation=Vector3(0.,.243*int(id.right(1))+(.877 if absi(turn)==1 else .03),0.)
	if holder.ring:holder.ring.visible=not turn

# Only after a committed retainer turn. Keep the surrounding meshes, running
# transfers and hit targets intact. A missing presentation falls back to build.
func refresh_stud(id:String)->bool:
	if not holders.has(id) or not is_instance_valid(hw.models.get(id)):return false
	_place_stud(id)
	fitted.turn(id)
	_count_retained()
	last_layout[id]=hw.models[id].global_transform
	return true

func _place(deck:Node3D,id:String,point:Vector3,cell:Vector2,index:int):
	var parked:=fitted.out(id)
	var frame:Node3D=block(deck,point,cell.x,cell.y,"245346" if parked else "162e2b")
	var text:String=Repair.NAMES[id] if id in Repair.MODULES else Deep.part_label(r,id)
	var n:=Deep.count(r,id)
	var z:=.42 if not n else -.131
	var exposed:bool=hw.models.has(id) or parked
	var caption:=("OUT   " if parked else "%02d   "%[index+1])+text if exposed else "%02d    /    COVERED"%[index+1]
	var font_size:=minf(.534,11.631/maxf(1.,caption.length()))
	label(frame,Vector3(0,.082,-cell.y*.5+.471),caption,font_size,MINT if parked else PAPER if exposed else SAGE)
	var span:=cell.y-(2.29 if n and exposed else 1.241)
	if not parked:
		# An empty return well is also a large accessible handle for small
		# or edge-on installed parts. Never project the fitted part here.
		if exposed:
			var handle:=plate(frame,Vector3(0,.105,z),"IN PLACE",4.387,"30594e",.475)
			hw.hit(handle,id,Vector3.UP*.109,Vector3(4.831,.543,1.246))
		else:
			var cover:=Deep.covering(r,id)
			label(frame,Vector3(0,.115,.324),"Under "+Deep.part_label(r,cover),.467,SAGE)
			hw.hit(frame,"under_"+cover,Vector3(0,.109,.324),Vector3(cell.x-1.,.496,1.259))
		for side in [-1.,1.]:
			for k in 3:
				hw.box(frame,Vector3(side*(cell.x*.5-.811),.092,(z if exposed else .324)+(k-1)*.237),Vector3(.586 if k==1 else .352,.041,.058),"557466",.018)
	else:
		var part:Node3D=fitted.parts[id]
		part.reparent(deck,false)
		hw.models[id]=part
		var pose:=Basis.IDENTITY
		if kind=="pc":
			if id in ["td_aux1","td_aux2"]: pose=Basis(Vector3.UP,PI*.5)*Basis(Vector3.BACK,PI*.5)
			elif id=="td_aux3": pose=Basis(Vector3.UP,PI*.5)
			elif id=="td_aux7": pose=Basis(Vector3.RIGHT,PI*.5)
		if kind=="tv" and id in ["td_aux1","td_aux2"]: pose=Basis(Vector3.UP,PI*.5)
		pose=Basis(Vector3.UP,.074)*Basis(Vector3.RIGHT,-.071)*pose
		hw.box(frame,Vector3(0,.052,z),Vector3(cell.x-1.108,.082,span+.177),"163833",.158)
		hw.box(frame,Vector3(-cell.x*.5+.256,.087,0),Vector3(.097,.119,cell.y-.529),MINT,.05)
		var p:=point+Vector3(0,.136,z)
		var limit:=Vector3(cell.x-1.215,2.69,span-.038)
		var extent:=Components.arrange(part,p,limit,pose)
		var center:=p+Vector3.UP*(extent.y*.5)
		_moving_hit(part,deck,id,center,Vector3(maxf(2.95,extent.x),maxf(.679,extent.y),maxf(1.231,extent.z)))
	if not exposed:return
	for i in n:
		var x:float=(i-(n-1)*.5)*minf(1.455,(cell.x-1.)/n)
		stud(frame,Deep.stud(id,i),Vector3(x,.06,cell.y*.5-.777),.893 if n>4 else 1.)

func _carrier(deck:Node3D):
	# On the PC, only lifting the PCB reveals the floor of the chassis.
	var case_well:=block(deck,Vector3(-15.97,0,-4.041),7.414,7.979)
	fitted.make(hw,r,case_well,Vector3(0,.134,.763),Vector3(5.958,5.26,5.663),true)
	label(case_well,Vector3(0,.096,-3.36),"PC    /    CHASSIS",.467,PAPER)
	_place(deck,Deep.CARRIER,Vector3(-15.97,0,4.147),Vector2(7.414,7.886),6)

func _modules(deck:Node3D):
	var well:Node3D=block(deck,Vector3.ZERO,19.919,16.158,"153633")
	var pc:=kind=="pc"
	fitted.make(hw,r,well,Vector3(0,.108,-.587 if pc else -.918),Vector3(17.716,6.8,9.212 if pc else 9.956))
	var modules:=Deep.modules(r)
	# Keep paired seats on their physical side, independent of the stable
	# IDs used by tickets, readings and model-specific service notes.
	match kind:
		"pad": modules=["motor_l","motor_r","battery"]
		"tv","handheld","laptop":
			modules=modules.slice(1,3)+modules.slice(3)+[modules[0]]
	for side in 2:
		var total:=ceili(float(modules.size()-side)*.5)
		for row in total:
			var i:=row*2+side
			var height:=16.52/total
			var x:=(-15.064 if not side else 15.064)
			_place(deck,modules[i],Vector3(x,0,(row+.5)*height-8.26),Vector2(9.496,height-.263),i)
	var tab:=plate(well,Vector3(-5.925,.318,-6.946),"LIFT   /   PCB",5.426,"a36439",.483)
	hw.hit(tab,"td_main",Vector3.UP*.057,Vector3(5.481,.67,1.276))
	label(well,Vector3(2.312,.08,-6.954),Deep.part_label(r,"td_main").to_upper(),.493,SAGE)
	var n:=Deep.count(r,"td_main")
	for i in n:
		var x:float=(i-(n-1)*.5)*minf(2.714,17.31/n)
		var id:=Deep.stud("td_main",i)
		var cover:=Deep.covered_stud(r,id)
		if cover:
			var shutter:Node3D=hw.group(well,Vector3(x,.081,6.966))
			hw.disk(shutter,Vector3.ZERO,.52,.091,"162925")
			for u in [-1.,0.,1.]:
				hw.box(shutter,Vector3(u*.206,.062,0),Vector3(.072,.035,.597),"7a9484",.015).rotation.y=.24
			hw.hit(shutter,"under_"+cover,Vector3.ZERO,Vector3(1.369,.489,1.392))
		else:stud(well,id,Vector3(x,.059,6.966))
		label(well,Vector3(x+.713,.079,7.107),str(i+1),.398,SAGE)
	var offset:float={"pc":-.421,"phone":-.592,"mouse":-1.18}.get(kind,0.)
	connector=hw.group(well,Vector3(offset,0,-1.789))
	_plug(connector)
	_return_lead(connector)
	if kind=="pad":
		var head:=plate(well,Vector3(7.537,.221,-6.94),"PACK" if r.connected else "OFF",3.295,"478172" if r.connected else "324840")
		if r.connected:
			hw.hit(head,"plug",Vector3.UP*.091,Vector3(3.34,.716,1.516))

func inspection(id:String)->Node3D:
	# Installed parts stay in context in the magnifier. Only released
	# pieces and spares have a free-standing service model.
	if id=="td_wire" and not Deep.is_out(r,id):return connector
	if id=="td_edge":return hw.models.get("td_main") if Deep.lifted(r) else null
	if not hw.models.has(id):return null
	if id=="td_main" or id in fitted.parts:
		if fitted.parts.has(id) and not fitted.out(id):return fitted.assembly
	if id in ["td_gate","td_link","td_card"] and not Deep.is_out(r,id):return hw.models.get("td_main")
	return hw.models.get(id)

func settle_for_inspection():
	for tween in moving:
		if tween.is_valid() and tween.is_running():tween.custom_step(1.)

func _return_lead(parent:Node3D):
	# The fixed pigtail leaves the J1 solder tails, bends up to the device
	# and disappears under the shell. Only the left half moves when unplugged.
	var end:=fitted.lip.z-parent.position.z
	var x:=2.791
	# Follow the actual enclosure footprint. The controller has a deep
	# waist, the PC has rubber feet and the mouse tapers to a curved nose.
	match kind:
		"pad":end-=.534
		"pc":end-=.272
		"mouse":end-=.68
		"phone":end-=.261
	var relief:Node3D=hw.group(parent,Vector3(x,.116,end+.247))
	hw.box(relief,Vector3(0,.001,-.208),Vector3(1.22,.183,1.004),"182525",.142)
	for i in stock.WIRE_COLORS.size():
		var off:float=(i-1)*.298
		var run:=[Vector3(1.919,.214,6.901+(i-1)*.308)]
		for j in 5:
			var a:=j*PI/8.
			var bend:=.768+off
			run.append(Vector3(x-.768+sin(a)*bend,.233+.046*sin(a),6.133+cos(a)*bend))
		if end<5.58:run.append(Vector3(x+off,.259,end+.192))
		run.append(Vector3(x+off,.191,end-.513))
		hw.flex(parent,run,.111,stock.WIRE_COLORS[i],3)
	hw.box(relief,Vector3(0,.161,0),Vector3(1.076,.337,.394),"3a4542",.09)
	for side in [-1.,1.]:
		hw.box(relief,Vector3(.413*side,.331,0),Vector3(.071,.033,.341),"b8b4a2",.015)

func _plug(well:Node3D):
	var out:=Deep.is_out(r,"td_wire")
	var misaligned:bool="harness" in Deep.required(r) and "harness" not in r.teardown.work
	var socket:Node3D=hw.group(well,Vector3(.989,.328,6.901))
	stock.socket(socket)
	label(well,Vector3(4.024,.085,6.99),"J1",.671,PAPER)
	label(well,Vector3(6.673,.085,6.99),"HARNESS",.427,SAGE)
	hw.box(well,Vector3(-7.896-well.position.x,.282,6.886),Vector3(.876,.508,1.506),"97826a",.169)
	plug=hw.group(well,Vector3(-2.868 if out else -.269 if misaligned else .222,.506,6.889))
	plug.rotation.y=-.212 if out else .088 if misaligned else 0.
	hw.models.td_wire=plug
	stock.plug(plug,misaligned)
	loom=hw.group(well)
	_wire()
	hw.hit(plug,"td_wire",Vector3.UP*.172,Vector3(2.292,1.124,1.888))
	if out: hw.hit(socket,"td_socket",Vector3.UP*.261,Vector3(2.168,1.13,1.914))

func _wire():
	for old in loom.get_children(): old.free()
	var anchor:float=-7.821-loom.get_parent().position.x
	for i in stock.WIRE_COLORS.size():
		var z:float=(i-1)*.308
		var end:Vector3=plug.transform*Vector3(-.852,.094,z)
		hw.flex(loom,[Vector3(anchor,.316,6.878+z),Vector3(anchor+1.149,.415,6.886+z),
			Vector3(-4.302,.492,6.745+z),end+Vector3(-.421,.0,.056),end],.125,stock.WIRE_COLORS[i])

func drag(origin:Vector3,direction:Vector3):
	if not is_instance_valid(plug): return
	var plane:=Plane(plug.global_basis.y,plug.global_position)
	var point:Variant=plane.intersects_ray(origin,direction)
	if point==null: return
	var pos:Vector3=plug.get_parent().to_local(point)
	plug.position.x=clampf(pos.x,-3.061,.481)
	plug.position.z=clampf(pos.z,6.102,7.451)
	plug.rotation.y=lerpf(-.212,0.,smoothstep(-2.868,.115,plug.position.x))
	_wire()

func _link(p:Node3D,start:Vector3,cracked:bool,soldered:=false)->Node3D:
	var piece:Node3D=hw.group(p,start)
	if soldered:
		# Match the microscope. Gold at the left marks the new component.
		piece.name="Tinned link"
		hw.box(piece,Vector3.ZERO,Vector3(3.981,.281,1.357),"8d9691",.133)
		hw.box(piece,Vector3.UP*.1,Vector3(2.899,.272,1.397),"111c1e",.086)
		for side in [-1.,1.]:
			hw.box(piece,Vector3(1.718*side,.057,0.),Vector3(.562,.304,1.392),hw.SILVER,.106)
			hw.box(piece,Vector3(.0,.24,side*.603),Vector3(2.62,.018,.031),"43544f")
		label(piece,Vector3(.279,.261,0.),"L1",.532)
		if cracked:
			for i in 2:
				var fissure:=Vector3(-.602,.248,-.318+i*.648)
				hw.box(piece,fissure,Vector3(.106,.017,.768),"08090a").rotation.y=.327 if i==0 else -.446
				hw.box(piece,fissure+Vector3.LEFT*.061,Vector3(.017,.019,.757),"705c51").rotation.y=.327 if i==0 else -.446
		else:
			hw.box(piece,Vector3(-1.211,.246,0.),Vector3(.088,.015,1.139),"e6ad4c")
		return piece
	hw.box(piece,Vector3.ZERO,Vector3(3.991,.273,1.346),"d3b67f",.19)
	hw.box(piece,Vector3.UP*.158,Vector3(2.819,.114,1.297),"efe8c9",.092)
	for side in [-1.,1.]:
		hw.box(piece,Vector3(1.655*side,.095,0),Vector3(.585,.277,1.412),hw.SILVER,.136)
	if cracked:
		for i in 3:
			hw.box(piece,Vector3(.082*(i%2),.229,-.467+i*.472),Vector3(.096,.019,.561),"443223").rotation.y=.41 if i%2 else -.41
	else: label(piece,Vector3.UP*.238,"0R0",.473,INK)
	return piece

static func contact_strip(board:Node3D,at:Vector3,dirty:bool,casefile:Dictionary)->ShaderMaterial:
	var finish:=ShaderMaterial.new()
	finish.shader=Fingers
	finish.set_shader_parameter("exposed",dirty)
	finish.set_shader_parameter("sample_id",float(casefile.get("serial",1)%41))
	var skin:=MeshInstance3D.new()
	var face:=PlaneMesh.new()
	face.size=FINGERS_SIZE
	skin.mesh=face
	skin.material_override=finish
	skin.position=at
	skin.name="P1"
	skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.add_child(skin)
	return finish

func _underside(deck:Node3D):
	var metal:=block(deck,Vector3(-5.531,0,0),24.308,16.13,"132d28")
	var board:Node3D=hw.group(metal,Vector3.UP*.306)
	var k:=preload("res://bench/return_side.gd").new()
	k.build_board(board,kind)
	k.locator(metal,kind)
	label(metal,Vector3(k.CALLOUT.x,.082,k.CALLOUT.y),"B",.453,GOLD)
	var title:=label(metal,Vector3(3.16,.082,-7.232),Deep.part_label(r,"td_main").to_upper(),.505,SAGE)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var tab:=plate(metal,Vector3(-5.742,.354,-7.232),"REFIT    /    PCB",7.113,"8c542e",.515)
	hw.hit(tab,"td_main",Vector3.UP*.11,Vector3(7.216,1.031,1.346))
	hw.models.td_main=board
	hw.hit(board,"td_main",Vector3(0,.104,0),Vector3(20.889,.271,12.351))
	var unlatched:bool=r.teardown.unlock
	var card_out:=Deep.is_out(r,"td_card")
	var link_out:=Deep.is_out(r,"td_link")
	var swapped:bool="card" in r.teardown.work
	var repaired:bool="link" in r.teardown.work
	var dirty:bool="contacts" in Deep.required(r) and "contacts" not in r.teardown.work
	var broken:bool="link" in Deep.required(r) and not repaired
	var cradle:Node3D=block(deck,Vector3(12.486,0,0),10.733,16.123,"263633")
	label(cradle,Vector3(0,.09,-7.269),"BENCH  KIT",.635,PAPER)
	for i in 2:
		var spare:=i==1
		var id:="td_new_card" if spare else "td_card"
		if spare and swapped: continue
		var card:Node3D=hw.group(cradle if spare or card_out else board,
			Vector3(0,.182,-4.442 if spare else -.146) if spare or card_out else Vector3(-4.551,.641,-.646))
		k.add_card(card)
		if card_out and not spare:
			card.scale=Vector3.ONE*.45
			label(cradle,Vector3(3.313,.146,-.121),"OUT",.426,MINT)
		hw.models[id]=card
		hw.hit(card,id,Vector3.UP*.26,Vector3(7.82,.688,4.36))
	var retainer:Node3D=hw.group(board,Vector3(-4.485,.909,1.831))
	hw.models.td_gate=retainer
	for side in [-1.,1.]:
		hw.disk(retainer,Vector3(2.484*side,0,0),.256,.347,BRASS)
	hw.box(retainer,Vector3.ZERO,Vector3(5.841,.208,.447),"b86835",.117)
	hw.box(retainer,Vector3(0,.085,-.242),Vector3(2.516,.229,.677),"e2a34e",.213)
	if unlatched: retainer.rotation.x=2.386
	hw.hit(board,"td_gate",Vector3(-4.485,1.084,1.949),Vector3(5.954,.876,1.209))
	label(board,Vector3(-4.518,.418,3.041),"K1",.448)
	stud(board,"stud_card_0",Vector3(-4.551,.456,-3.748))
	label(board,Vector3(-7.996,.423,-3.837),"C1",.557)
	hw.box(board,Vector3(5.262,.354,-2.557),Vector3(5.136,.286,2.075),"222829",.259)
	for dir in [-1.,1.]:
		hw.box(board,Vector3(7.526 if dir>0 else 3.017,.59,-2.557),Vector3(.478,.267,1.694),BRASS,.117)
	label(board,Vector3(5.257,.409,-4.179),"L1",.631)
	var link:=_link(cradle if link_out else board,Vector3(3.627,.345,1.781) if link_out else Vector3(5.249,.717,-2.557),broken,Deep.soldered(r))
	if link_out:
		link.scale=Vector3.ONE*.734
		label(cradle,Vector3(3.534,.145,3.257),"OUT",.426,MINT)
	hw.models.td_link=link
	hw.hit(link,"td_link",Vector3.UP*.132,Vector3(4.386,.93,1.826))
	if not repaired:
		var spare:=_link(cradle,Vector3(-2.212,.277,1.794),false,Deep.soldered(r))
		hw.models.td_new_link=spare
		hw.hit(spare,"td_new_link",Vector3.UP*.183,Vector3(4.386,.911,1.856))
	label(board,Vector3(5.254,.393,.537),"P1",.577)
	film=contact_strip(board,FINGERS_AT,dirty,r.casefile)
	dry()
	hw.hit(board,"td_edge",Vector3(5.267,.556,3.476),Vector3(7.178,.834,4.138))
	var cleaner:Node3D=hw.group(cradle,Vector3(-.095,.543,5.359))
	stock.pen(cleaner)
	hw.hit(cleaner,"td_clean",Vector3.UP*.149,Vector3(7.981,1.24,2.031))
	label(cradle,Vector3(0,.157,-1.711),"C1   /   "+("FITTED" if swapped else "$5.50"),.501,SAGE)
	label(cradle,Vector3(-2.033,.146,3.258),"L1   /   "+("FITTED" if repaired else "$1.75"),.486,SAGE)
	label(cradle,Vector3(0,.153,6.889),"CONTACT PEN   /   $0.80",.481,SAGE)

func _carry(f:float,part:Node3D,from:Transform3D,to:Transform3D,pivot:Vector3,clearance:float):
	# Lift clear vertically, move the centre of mass (not the imported
	# mesh origin), then lower the component squarely into its seat.
	var travel:=smoothstep(.228,.79,f)
	var height:=smoothstep(0.,.31,f)-smoothstep(.702,1.,f)
	var pose:=from.interpolate_with(to,travel)
	var at:Vector3=(from*pivot).lerp(to*pivot,travel)
	at.y=lerpf(at.y,clearance,height)
	pose.origin=at-pose.basis*pivot
	part.global_transform=pose

func respond(id:String,powered:bool,refresh:=Callable()):
	if Deep.is_stud(id) and id in hw.models:
		var fastener:Node3D=hw.models[id]
		var start:=fastener.rotation.y+(-4.981 if Deep.state(r,id) in [0,-1] else 4.981)
		var duration:=.149 if powered else .239
		var tween:=fastener.create_tween().set_trans(Tween.TRANS_SINE)
		holders[id].spin=tween
		tween.tween_property(fastener,"rotation:y",fastener.rotation.y,duration).from(start)
	if Deep.is_stud(id): return
	if id=="td_main" and not r.teardown.damage:
		# New projections have different geometry. Settle the whole board and
		# its attached parts onto the felt without stretching either mesh.
		var board:Node3D=hw.models.td_main
		var settle:=board.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		settle.tween_property(board,"position:y",board.position.y,.293).from(board.position.y+1.914)
		_track(settle,.293,refresh)
		return
	for item in motions:
		var obj:Node3D=item[0]
		if obj==hw.models.get("td_main") or obj==hw.models.get("td_wire"): continue
		var tween:=obj.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var start:Transform3D=item[1]
		var pose:Transform3D=item[2]
		if obj==hw.models.get("td_card") or obj==hw.models.get("td_link"):
			var arc:=start.interpolate_with(pose,.5)
			arc.origin.y+=1.474
			tween.tween_property(obj,"transform",arc,.18).from(start).set_ease(Tween.EASE_IN)
			_track(tween,.18,refresh)
			tween.tween_property(obj,"transform",pose,.18).set_ease(Tween.EASE_OUT)
			_track(tween,.18,refresh)
		elif fitted.parts.has(id) and obj==hw.models.get(id):
			var base:Transform3D=obj.get_parent().global_transform
			var bounds:=Components.bounds(obj)
			var pivot:=bounds.get_center()
			var from:=base*start
			var to:=base*pose
			var clearance:=maxf((from*pivot).y,(to*pivot).y)+1.963
			if kind=="pc":clearance=maxf(clearance,7.74)
			obj.transform=start
			tween.tween_method(_carry.bind(obj,from,to,pivot,clearance),.0,1.,.414).set_trans(Tween.TRANS_LINEAR)
			_track(tween,.414,refresh)
		else:
			tween.tween_property(obj,"transform",pose,.237).from(start)
			_track(tween,.237,refresh)


const TAB:=Rect2(1162,338,118,52)
const TabTheme=preload("res://ui/meters/after_hours.gd")
var tab_font:SystemFont
var tab_key:SystemFont
var bg:StyleBoxFlat
var key_bg:StyleBoxFlat

func draw_tab(b):
	if not tab_font:
		tab_font=SystemFont.new()
		tab_font.font_names=PackedStringArray(["Segoe UI","Arial"])
		tab_font.font_weight=700
		tab_key=SystemFont.new()
		tab_key.font_names=PackedStringArray(["Consolas","Courier New"])
		tab_key.font_weight=700
		bg=StyleBoxFlat.new()
		bg.set_corner_radius_all(8)
		bg.set_border_width_all(1)
		bg.shadow_size=3
		bg.shadow_offset=Vector2(0,2)
		bg.shadow_color=Color("07181741")
		key_bg=StyleBoxFlat.new()
		key_bg.set_corner_radius_all(4)
		key_bg.bg_color=TabTheme.WELL
		key_bg.set_border_width_all(1)
		key_bg.border_color=TabTheme.HAIR
	var hot:bool=b.hover=="parts"
	bg.bg_color=TabTheme.RAISED if hot else TabTheme.PANEL
	bg.border_color=TabTheme.ACCENT if hot else TabTheme.HAIR
	var tone:=TabTheme.ACCENT if hot else TabTheme.TEXT
	var draw:Control=b.pointer
	var at:=TAB.position+Vector2(9.,4.)
	var text:String=b.Lesson.key(b,KEY_V)
	var cap:=34. if text.length()>1 else 27.
	var px:=13 if text.length()>3 else 16
	draw.draw_style_box(bg,Rect2(at,Vector2(121,44)))
	draw.draw_style_box(key_bg,Rect2(at+Vector2(12,10),Vector2(cap,25)))
	draw.draw_string(tab_key,at+Vector2(12,28),text,HORIZONTAL_ALIGNMENT_CENTER,cap,px,tone)
	draw.draw_string(tab_font,at+Vector2(22+cap,28),"Back" if b.parts else "Parts",HORIZONTAL_ALIGNMENT_LEFT,57,17,tone)
