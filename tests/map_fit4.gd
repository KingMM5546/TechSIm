extends "res://tests/build2.gd"
## Editor --fixture only (inherited guard). The real planner, fonts, projection,
## station availability and viewport clicks. Isolated in-memory shop, no routes
## or save writes. Compress address ownership, calendar waits and walking only.
const Floor=preload("res://ui/floor_plan.gd")
const Zone=Rect2(12.,55.,618.,384.)
const Shared=["intake","shelf","bench","pickup","phone","door","upgrades","radio","career"]
var layouts:=0
var labels:=0
var pairs:=0
var clearances:=0
var live_targets:=0
var crowded:=0

# Flags describe the two requests, not the icons. The handoff point is shared,
# so when both are due Kit occupies it until the parcel is collected.
func stations(flags:int)->Array:
	var ids:=Shared.duplicate()
	ids.append_array(["automation","specialist"] if game.garage.site else ["sofa","coffee"])
	if flags&1:ids.append("delivery")
	elif flags&2:ids.append("rent")
	return ids

func geometry(m,ids:Array)->String:
	layouts+=1
	var room=game.garage
	var feet:Vector3=room.body.position
	var anchors:Dictionary=room.location_floor().stations
	var scale2:Vector2=m.world_to_map
	var origin:Vector2=m.base
	if m.person.distance_to(origin+Vector2(feet.x,feet.z)*scale2)>.01:return "player projection"
	if m.pins.size()!=ids.size() or m.plan.size()!=ids.size() or m.areas.size()!=ids.size():
		return "stations "+str(m.areas.keys())+" expected "+str(ids)
	var keep:=Rect2(m.person-Vector2(19,19),Vector2(38,38))
	var seen:=[]
	for id in ids:
		labels+=1
		var title:String=game.station_title(id)
		if m.plan.get(id)!=title or not m.areas.has(id) or not m.pins.has(id):return "missing "+title
		var tag:Rect2=m.areas[id]
		var pin:Vector2=m.pins[id]
		var need:Vector2=game.ui.heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15)
		if tag.size.x+.01<need.x+16. or tag.size.y<need.y:return "text clipped "+title
		if not Zone.encloses(tag):return "%s outside plan %s"%[title,tag]
		if pin.distance_to(origin+anchors[id]*scale2)>.01:return "anchor drift "+title
		if tag.intersects(keep):return "%s %s over player %s"%[title,tag,m.person]
		if m.target(tag.get_center())!=id or m.target(pin)!=id:return "wrong hit "+title
		for other in seen:
			pairs+=1
			if tag.grow(3.).intersects(m.areas[other],true):return "%s too close to %s"%[title,other]
		seen.append(id)
		for other in m.pins:
			clearances+=1
			var p:Vector2=m.pins[other]
			var gap:Vector2=(p-p.clamp(tag.position,tag.end)).abs()
			if maxf(gap.x,gap.y)<8.:return "%s covers pin %s"%[title,other]
	return ""

# Convert a live label centre back into metres. Prefer actual shop walk space
# to positions inside display cases, including the offset physics islands.
func near_label(m,id:String)->Vector3:
	var tag:Rect2=m.areas[id]
	var aim:Vector2=(tag.get_center()-m.base)/m.world_to_map
	var room=game.garage
	if room.site:
		var plan=room.locations.current.plan
		var local:Vector2=aim-plan.shift
		aim=plan.anchors[id].approach+plan.shift
		for radius in range(9):
			for ray in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var pt:Vector2=local+ray*radius*.25
				if plan.open(pt):return Vector3(pt.x+plan.shift.x,.002,pt.y+plan.shift.y)
	else:
		aim=aim.clamp(Vector2(-4.10,-3.),Vector2(3.80,3.))
	return Vector3(aim.x,.002,aim.y)

func sweep(m,ids:Array):
	var body:CharacterBody3D=game.garage.body
	var start:=body.position
	var pinned:String=game.ui.pinned
	var local_hits:=0
	for id in ids:
		body.position=near_label(m,id)
		for mark in ["",id]:
			game.ui.pinned=mark
			var probe:=Floor.new()
			probe.setup(game.desk)
			var issue:=geometry(probe,ids)
			if m.areas[id].has_point(probe.person):local_hits+=1
			probe.free()
			expect(not issue,"%s at %s near %s pin '%s'"%[issue,body.position,id,mark])
			if errors:break
		if errors:break
	body.position=start
	game.ui.pinned=pinned
	crowded+=local_hits
	expect(local_hits>0,"exercise actual label hotspots")

func review(flags:int):
	var ids:=stations(flags)
	var m=game.desk.map
	context="site %d requests %d pinned '%s'"%[game.garage.site,flags,game.ui.pinned]
	expect(game.mode=="board" and m.is_visible_in_tree(),"directions visible")
	var issue:=geometry(m,ids)
	expect(not issue,issue)
	if errors:return
	var rows:={}
	for b in game.ui.modal.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.accessibility_name:rows[b.text]=b
	for id in ids:
		var title:String=game.station_title(id)
		var row:Button=rows.get(title)
		expect(row and row.accessibility_name==title+", "+game.garage.guidance(id),"missing direction row "+title)
		if errors:return
		var box:Rect2=m.areas[id]
		box.position+=m.global_position
		expect(box.position.x>row.get_global_rect().end.x+3.,"distance column intrusion "+title)
		for at in [box.get_center(),m.global_position+m.pins[id]]:
			motion(at)
			expect(root.gui_get_hovered_control()==m and m.hot==id,"live pointer "+title+" at "+str(at))
			live_targets+=1
	var hits_before:=crowded
	sweep(m,ids)
	if errors:return
	print("MAP ",context," labels=",ids.size()," covered positions=",crowded-hits_before)
	if capture and flags in [0,3]:
		motion(Vector2(5,5))
		await frames(2)
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		var name:="%d-%s.png"%[game.garage.site,"kit-sunday" if flags else "directions"]
		expect(shot!=null and shot.save_png(folder+name)==OK,"capture "+name)

func directions(flags:int):
	await key(KEY_TAB)
	await button("Change destination" if game.ui.pinned else "Pin a destination")
	if not errors:await review(flags)

func visit(site:int):
	context="open site "+str(site)
	expect(game.shop.begin(true,game.Bench.new_layout(),1229,true,true)=="","fixture shop")
	game.d=game.shop.data
	game.d.career.deeds=2
	game.d.day=6
	game.d.story=true
	game.ui.pinned=""
	if site:expect(game.Firm.visit(game.d,site)=="","travel")
	game.walk()
	await frames(2)
	expect(game.garage.site==site,"wrong store")
	await directions(0)
	if errors:return
	var m=game.desk.map
	var near_switch:=near_label(m,"door")
	var switch_at:Vector2=m.global_position+m.areas.door.get_center()
	await click(switch_at,m.global_position+m.areas.bench.get_center())
	expect(game.mode=="board" and game.ui.pinned=="","drag across two labels must cancel")
	await click(switch_at)
	expect(game.mode=="walk" and game.ui.pinned=="door","switch label click")
	game.garage.body.position=near_switch
	game.d.phase="open"
	expect(game.Supply.order(game.d,{"swab":1},false)=="","Saturday order")
	game.d.day=7
	game.sync_world()
	await directions(3)
	if errors:return
	m=game.desk.map
	await click(m.global_position+m.pins.delivery)
	expect(game.mode=="walk" and game.ui.pinned=="delivery" and game.goal()[0]=="delivery","Kit pin click")
	expect(game.Supply.collect(game.d)=="","parcel handoff")
	game.sync_world()
	expect(not game.ui.pinned,"remove obsolete Kit pin")
	await directions(2)
	if errors:return
	await button(game.station_title("rent"))
	expect(game.mode=="walk" and game.ui.pinned=="rent","Rosa direction row")
	expect(game.Supply.order(game.d,{"tape":1},true)=="","same-day order")
	game.sync_world()
	expect(not game.ui.pinned,"Kit replaces Rosa at the shared counter")
	game.d.day=8
	game.sync_world()
	await directions(1)
	if errors:return
	m=game.desk.map
	await click(m.global_position+m.pins.bench)
	expect(game.mode=="walk" and game.ui.pinned=="bench","bench pin click")
	await key(KEY_TAB)
	await button("Change destination")
	await button("Follow ticket guidance")
	expect(game.mode=="walk" and not game.ui.pinned and game.goal()[0]=="delivery","back to automatic directions")

func run():
	if capture and DisplayServer.get_name()=="headless":
		printerr("--capture needs a rendered window")
		quit(2)
		return
	folder="res://build/four/map_fit4/"
	if capture:expect(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"capture folder")
	game=Scene.instantiate()
	root.add_child(game)
	await frames(5)
	expect(game.fixture and game.shop.save_path==SAVE,"editor test profile")
	game.set_process(false) # no production timer or autosave on projected days
	game.garage.set_physics_process(false)
	for site in [2,1,0]:
		await visit(site)
		if errors:return
	expect(layouts==294 and live_targets==282,"all addresses and station states exercised")
	print("PASS MAP ",layouts," layouts, ",labels," labels, ",pairs," pair gaps, ",clearances," pin gaps, ",live_targets," live targets, ",crowded," hotspot positions")
	game.cues.shutdown()
	for i in 25:
		OS.delay_msec(8)
		await process_frame
	game.free()
	await frames(3)
	quit()
