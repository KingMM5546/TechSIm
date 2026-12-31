extends SceneTree
## Exercise the same factory clock used by the campaign plus a fine-grained
## mechanical sweep of the two rigid manipulators. No player save is loaded.
const Production=preload("res://locations/production.gd")
const Plan=preload("res://locations/plan.gd")
const Arm=preload("res://locations/cobot.gd")
const Factory=preload("res://campaign/line.gd")
const Kit=preload("res://garage/service_props.gd")
class FloorMock extends Node3D:
	var plan
var checks:=0
var errors:=0
var sampled:=0
var room:FloorMock
var line:Production

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,note:String):
	checks+=1
	if ok:return
	if errors<16:printerr("FAIL ",note)
	errors+=1

func vertices(item:MeshInstance3D)->PackedVector3Array:
	var out:=PackedVector3Array()
	for i in item.mesh.get_surface_count():
		var stream:PackedVector3Array=item.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		out.append_array(stream)
	return out

func mechanical_sweep(machine:Arm):
	var cache:={}
	for segment in machine.arms:
		for mesh in [segment.link,segment.forearm,segment.fingers]:cache[mesh]=vertices(mesh)
	var first:=true
	var envelope:=AABB()
	var gap:=INF
	var centre:=INF
	var link_error:=0.
	for level in 9:
		for step in 48:
			machine.pose(level*.125,TAU*step/48.)
			for segment in machine.arms:
				var elbow:Vector3=segment.forearm.position
				var wrist:Vector3=segment.fingers.position
				var shoulder:Vector3=segment.shoulder
				link_error=maxf(link_error,absf(elbow.distance_to(shoulder)-Arm.HUMERUS))
				link_error=maxf(link_error,absf(elbow.distance_to(wrist)-Arm.ULNA))
				for mesh in [segment.link,segment.forearm,segment.fingers]:
					var at:Transform3D=machine.rig.transform*mesh.transform
					var side:float=segment.side
					for p:Vector3 in cache[mesh]:
						var world:=at*p
						if first:
							envelope=AABB(world,Vector3.ZERO)
							first=false
						envelope=envelope.expand(world)
						centre=minf(centre,side*(world.x-machine.rig.position.x))
						if absf(world.z-.089)<.221:
							gap=minf(gap,world.y-(Production.BED+Production.BELT+.035+.119))
						sampled+=1
					check(mesh.transform.basis.is_conformal(),"orthogonal servo")
					check(absf(mesh.transform.basis.determinant()-1.)<.0001,"no mirrored link")
	print("Arm ",machine.rig.scale," swept ",envelope," centre ",centre," payload clearance ",gap," link error ",link_error)
	check(link_error<.00001,"link tolerance")
	check(centre>.023,"opposed wrists clear centre")
	check(gap>.009,"tools clear maximum load")
	check(envelope.end.y<2.076 and envelope.position.y>.913,"base and overhead clearance")
	check(envelope.position.z>-.532 and envelope.end.z<.51,"window clearance")
	machine.pose(0.,0.)

func specimen(id:String,tier:int)->Dictionary:
	return {"id":id,"owner":"","roll":91,"tier":tier,"day":12,"fault":1 if not tier else 0}

func contract(tier:int)->Dictionary:
	return specimen(["pad","loop","gust","iris"][tier],tier)

func load_case(c:Dictionary):
	line.sync(c,true,true)
	var old:Dictionary=c.duplicate(true)
	for i in 101:
		c.load=i*.01
		line.line_progress(c)
		for j in 12:line.advance(1./30.)
		check(is_equal_approx(c.load,i*.01),"clock remains authoritative")
		check(line.selected>=0 and line.cargo.visible,"one carrier")
		check(line.stage.text.begins_with(Factory.stage(c).to_upper()),"state text")
		var moving:=0
		for lane in line.lanes:
			for arm:Arm in lane.arms:
				if arm.active:
					moving+=1
					var tip:Vector3=arm.rig.transform*arm.reader.optic.transform*Vector3.UP
					var d:=tip-line.cargo.position
					check(absf(d.x)<.0002 and absf(d.z)<.024 and absf(d.y-line.size.y-.038)<.0005,"scanner follows cargo")
				check(arm.active==arm.reader.optic.visible,"sensor in use")
				check(arm.parked.visible==(arm.power==0.) and arm.moving.visible!=arm.parked.visible,"one pose in use")
		check(moving<=1,"only one work cell on a shipment")
		check(line.cargo.get_parent()==line.lanes[line.selected].base,"correct physical line")
		if i in [0,17,50,77]:
			c.auto=false
			line.line_progress(c)
			var at:=line.cargo.transform
			for j in 33:line.advance(.0333)
			check(line.cargo.transform==at and line.stage.text=="PAUSED","pause")
			c.auto=true
			line.line_progress(c)
	c.load=old.load
	check(old==c,"presentation read only")
	c.load=.128
	line.sync(c,true,true)
	c.load=.841
	line.line_progress(c)
	check(is_equal_approx(line.shown,c.load),"resume after hidden bench")
	c.load=.862
	line.sync(c,true,true,true)
	check(is_equal_approx(line.shown,c.load),"carry progress between addresses")
	c.load=old.load

func engine_case(c:Dictionary):
	var state:={"day":12,"phase":"open","career":c,"books":{"volume":0,"inputs":0},"cents":5200}
	c.load=.0
	c.lot=contract(0)
	var count:int=c.cycles
	var span:=Factory.duration(c)
	line.sync(c,true,false)
	for j in 24:
		var result:=Factory.step(state,span*.041668,false)
		line.line_progress(c)
		if j<23:check(result.is_empty() and line.cargo.visible,"production in progress")
		else:check(result.has("shipped") and not line.cargo.visible,"dispatch clears carrier")
	check(c.cycles==count+1 and state.cents>5200 and line.receipt.text.contains("%04d"%c.cycles),"one sale")
	check(c.records.size()==1,"one invoice")

func run():
	for index in [1,2]:
		room=FloorMock.new()
		root.add_child(room)
		room.plan=Plan.new(index)
		line=Production.new()
		line.build(room)
		var c:={"machines":0,"cycles":21,"load":.0,"auto":true,"today":0,"lot":{},"records":[],"income":0,
			"expenses":0,"output":[0,0,0,0],"neighbors":0}
		for level in [0,1,2,3,4,5]:
			c.machines=level
			c.lot={}
			line.sync(c,true,true)
			var count:=0
			for lane in line.lanes:count+=lane.arms.size()
			var expected:int=[0,0,1,3,6,9][level] if index==2 else int(level>=2)
			check(count==expected,"machine count "+str(level))
			print("Address ",index," upgrade ",level," pairs ",count)
			if not level:continue
			c.lot=contract(maxi(0,level-2) if index==2 else 0)
			load_case(c)
			if (index==1 and level==2) or (index==2 and level==3):
				mechanical_sweep(line.lanes[0].arms[0])
			if index==1 and level==5:
				c.lot=contract(3)
				line.sync(c,true,false)
				check(line.remote and not line.cargo.visible,"orbital work stays at depot")
		for id in Factory.Catalog.MODEL:
			c.lot=specimen(id,0)
			c.load=.51
			line.sync(c,true,false)
			check(line.product and line.product.is_visible_in_tree(),"project model "+id)
			var dim:=Kit.dimensions(Kit.key("",id))*line.product.scale
			check(dim.x<=.397 and dim.y<=.12 and dim.z<=.294,"carrier fit "+id)
			var pose:Transform3D=line.lanes[0].arms[0].arms[0].link.transform
			line.advance(2.)
			check(pose==line.lanes[0].arms[0].arms[0].link.transform,"reduced motion")
		engine_case(c)
		c.machines=0
		line.sync(c,false,false)
		check(not line.cargo.visible,"uninstall")
		room.free()
		line=null
	await process_frame
	print("PASS" if not errors else "FAIL"," production ",checks," checks ",sampled," sampled arm vertices ",errors," errors")
	quit(int(errors>0))
