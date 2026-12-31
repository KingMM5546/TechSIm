extends "res://locations/linework.gd"
## Physical projection of campaign/line.gd. One insured lot, one carrier.
## Receiving and diagnosis share a bay, as do parts and repair, then
## verification and dispatch. No extra counters or simulated income.
const Factory=preload("res://campaign/line.gd")
const Props=preload("res://garage/service_props.gd")
const Arm=preload("res://locations/cobot.gd")
const LANE_LENGTH:=10.22
const SMALL:=3.074
const CENTRES:=[-3.41,.0,3.41]
const LOAD:=[.0,.106,.273,.396,.60,.746,.882,1.]
const FULL:=[-4.477,-3.41,-3.41,.0,.0,3.41,3.41,4.477]
const SHORT:=[-1.029,.0,.0,.0,.0,.0,.0,1.029]
var works:=false
var level:=-1
var lanes:=[]
var cargo:Node3D
var package:Node3D
var product:Node3D
var product_id:=""
var size:=Vector3.ZERO
var stage:Label3D
var receipt:Label3D
var caption:Label3D
var progress:MeshInstance3D
var paused:=true
var running:=false
var wanted:=.0
var shown:=.0
var selected:=-1
var remote:=false
var serial:=-1
var _percent:=-1
var _today:=-1
var _closed:=false
var _motion:=true

func build(room):
	var p:Plan=room.plan
	works=p.works
	var main:=group(room,"Line control",Vector3(p.cell.x,.0,p.cell.y),-PI*.5 if works else PI)
	var board:=group(main,"Current lot",Vector3(.0,1.576,.156) if works else Vector3(.0,.811,.704))
	install(main,"Production desk "+str(p.index),controls.bind(not works))
	caption=tag(board,Vector3(.0,.126,.0),"AUTOMATION",.069,AQUA)
	stage=tag(board,Vector3(.0,-.025,.0),"STANDBY",.058,MILK)
	receipt=tag(board,Vector3(.0,-.092,.0),"",.036,UNIT)
	progress=install(board,"Progress meter",lamp,Vector3(.0,-.152,.001))
	if works:
		for i in 3:
			var line:=group(room,"Line "+str(i+1),Vector3(Plan.LINE_X,.0,Plan.ROWS[i]))
			install(line,"Transfer table",jacks)
			lanes.append(_new(line,i,LANE_LENGTH))
		practical(main,Vector3(.0,2.127,.673),2.684,.745,"bdf8e5",1.217)
	else:
		var top3:=group(room,"Parcel bench",Vector3(p.cell.x,.0,p.cell.y),PI)
		install(top3,"Packing station",corner_cupboards)
		lanes.append(_new(top3,0,SMALL))
	cargo=group(main,"Current carrier")
	install(cargo,"Insured skid",skid)
	cargo.hide()
	package=group(cargo,"Shipment")

func _new(parent:Node3D,id:int,width:float)->Dictionary:
	var reserve:=install(parent,("Pending "+str(id)) if works else "Instructions",staging.bind(id) if works else corner_idle)
	return {"base":parent,"id":id,"width":width,"reserve":reserve,"assembly":null,"rollers":null,"series":-1,"arms":[],"signals":[]}

func _configure(next:int):
	if next==level:return
	level=next
	for lane in lanes:
		var id:int=lane.id
		# Mechanical gains in the large works never enlarge the little
		# storefront or replace its counter cobot with a distant flight line.
		var series:=0
		if not works:series=mini(level,2)
		elif level>=3+id:series=3
		elif id==0:series=mini(level,2)
		_assemble(lane,series)

func _assemble(lane:Dictionary,series:int):
	if series==lane.series:return
	var id:int=lane.id
	var base3:Node3D=lane.base
	if lane.assembly:lane.assembly.free()
	lane.arms.clear()
	lane.signals.clear()
	lane.assembly=null
	lane.rollers=null
	lane.series=series
	lane.reserve.visible=series==0
	if not series:return
	var unit:=group(base3,Factory.NAMES[series if series<3 else 3+id])
	lane.assembly=unit
	var long:=series==3
	var count:=3 if long else (1 if series==2 else 0)
	var length:=LANE_LENGTH if long else SMALL
	var key:="Assembly %s-%s"%[series,id]
	install(unit,key,powered.bind(length,count,id))
	lane.rollers=install(unit,key+" belt",ridges.bind(length))
	if works and not long:
		# The first two installations occupy the middle of the receiving
		# table. The adjacent wings remain ordinary sorting benches.
		for side in SIDES:install(unit,"Sort wing",corner_idle,Vector3(side*3.41,.0,.0))
	for i in count:
		var arm:=Arm.new()
		var center:float=CENTRES[i] if long else .0
		arm.mount(unit,Vector3(center,BED,.058),3*id+i,1. if long else .93)
		lane.arms.append(arm)
		var spot:=Vector3(center-1.31,2.116,-.635) if long else Vector3(-1.178,2.127,-.537)
		lane.signals.append(install(unit,"Cycle beacon",beacon,spot))
		practical(unit,Vector3(center,1.804,.149),1.591,.462,"b9fff5",1.277)

func sync(career:Dictionary,open:bool,motion:bool,arriving:=false):
	var reset:=arriving or (_closed==open) or (_motion!=motion)
	_closed=not open
	_motion=motion
	var revision:=clampi(int(career.get("machines",0)),0,5)
	var changed:=level!=revision
	_configure(revision)
	if changed:
		selected=-1
		_percent=-1
	line_progress(career,changed or reset)

func _insert(lot:Dictionary):
	# The carrier never borrows a device from the customer's numbered
	# shelf. Its model is created only for the line's own insured work.
	var id:=str(lot.get("id",""))
	if id==product_id:return
	if product:
		product.free()
		product=null
	product_id=id
	if id=="":return
	var tier:=int(lot.get("tier",0))
	if tier>0:
		size=Vector3(.393,.114,.268)
		product=install(package,"Instrument carrier "+str(tier),instrument_case.bind(clampi(tier,1,3)))
		return
	if id not in Factory.Catalog.MODEL:return
	var key:=Props.key("",id)
	var dim:=Props.dimensions(key)
	product=Props.create(key,true)
	package.add_child(product)
	product.name="Mail "+id
	var k:=minf(1.,minf(.396/dim.x,minf(.119/dim.y,.293/dim.z)))
	size=dim*k
	product.scale=Vector3.ONE*k
	product.position.y=.035
	for child in product.find_children("*","MeshInstance3D",true,false):child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_motion(enabled:bool):
	_motion=enabled
	if not enabled:
		shown=wanted
		_position(true)

func line_progress(c:Dictionary,snap:=false):
	var lot:Dictionary=c.get("lot",{})
	var has_work:=not lot.is_empty() and level>0
	var count:=int(c.get("cycles",0))
	var today:=int(c.get("today",0))
	var tier:=int(lot.get("tier",0))
	remote=has_work and not works and tier>0
	var target_lane:=clampi(tier-1,0,2) if has_work and not remote else -1
	if target_lane>=lanes.size() or (target_lane>=0 and lanes[target_lane].series==0):target_lane=-1
	var held:bool=not c.get("auto",false) or _closed
	var started:bool=target_lane!=selected or count!=serial or held!=paused or _today!=today
	wanted=clampf(float(c.get("load",0.)),.0,1.) if has_work else 0.
	var percent:=floori(100.*wanted)
	# The shop can keep working during a specialist repair or a visit
	# elsewhere. Rejoin the clock after a long absence, and ease only
	# between adjacent progress reports in uninterrupted play.
	if absf(wanted-shown)>.033:snap=true
	if snap or started or not _motion:shown=wanted
	var id:String=lot.get("id","") if target_lane>=0 else ""
	if not snap and not started and _percent==percent and id==product_id:return
	_percent=percent
	_today=today
	paused=held
	serial=count
	selected=target_lane
	running=target_lane>=0 and not held
	if product_id!=id:_insert(lot if id else {})
	cargo.visible=selected>=0
	if cargo.visible and cargo.get_parent()!=lanes[selected].base:cargo.reparent(lanes[selected].base,false)
	var status:="INSTALL PARCEL CART"
	var headline:="AUTOMATION"
	if level>0:
		headline=Factory.NAMES[level].to_upper()
		if has_work and lot.has("tier"):
			var model:=Factory.label(lot)
			if model:headline=model.to_upper().left(24)
		if _closed:status="CLOSED"
		elif paused:status="PAUSED"
		elif not has_work:status="WAITING FOR WORK" if today<Factory.LIMIT[level] else "MAIL RUN COMPLETE"
		else:status=Factory.STAGES[mini(5,floori(wanted*6.0))].to_upper()+"   /   %d%%"%percent
	if caption.text!=headline:caption.text=headline
	if stage.text!=status:stage.text=status
	var detail:=("TRAMWORKS   /   " if remote else "")+"%04d DISPATCHED"%serial
	if receipt.text!=detail:receipt.text=detail
	progress.visible=wanted>.002
	progress.scale.x=maxf(.001,wanted)
	progress.position.x=.5635*(wanted-1.)
	_position(started or snap or not _motion)

static func sample(amount:float,full:bool)->float:
	var profile:=FULL if full else SHORT
	for i in LOAD.size()-1:
		if amount<=LOAD[i+1]:
			return lerpf(profile[i],profile[i+1],smoothstep(LOAD[i],LOAD[i+1],amount))
	return profile.back()

func _position(immediate:bool):
	for row in lanes:
		if not row.series:continue
		var full:bool=row.series==3
		if selected==row.id:
			var x:=sample(shown,full)
			cargo.position=Vector3(x,BED+BELT,.089)
			row.rollers.position.x=fposmod(x,.142)
		for i in row.arms.size():
			var arm:Arm=row.arms[i]
			var center:float=CENTRES[i] if full else .0
			var near:bool=running and row.id==selected and absf(cargo.position.x-center)<.178
			if not near and not arm.active and not immediate:continue
			if near:arm.reader.fixture(cargo.position+UP*(.035+size.y),size.x)
			if immediate or near!=arm.active:
				arm.target(near,immediate)
				row.signals[i].visible=near

func advance(dt:float):
	if not _motion or level<=0:return
	if shown!=wanted:
		shown=move_toward(shown,wanted,dt*.03)
		_position(false)
	for line in lanes:
		for arm:Arm in line.arms:arm.advance(dt)
