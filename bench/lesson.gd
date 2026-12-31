extends RefCounted
## Every visible instruction and keyboard-assist goal reads the live repair.
## The paper HUD renders this data. The scene draws only unobtrusive target
## marks, a temporary result and the physical gesture itself.
const Teardown=preload("res://bench/teardown.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Fit=preload("res://bench/service.gd")
const Rules=preload("res://bench/repair.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const Catalog=preload("res://shop/catalog.gd")
const Layout=preload("res://bench/organizer.gd")
const Bindings=preload("res://ui/bindings.gd")
const HONEY=Color("b9edce")
const MINT=Color("ecfff0")
const INK=Color("0d2b2a")
const STEPS={
	"diagnose":[1,"Check the fault"], "isolate":[1,"Cut power"],
	"loosen":[2,"Open the case"], "inside":[3,"Repair"],
	"tighten":[4,"Close the case"], "test":[5,"Test the repair"]
}
const HOT={
	"order":Rect2(40,30,309,72), "status":Rect2(936,18,324,47),
	"guide":Rect2(1091,634,151,64), "rack":Rect2(41,628,236,51), "caption":Rect2(286,602,708,96),
	"tests":Rect2(1162,276,118,52), "parts":Rect2(1162,338,118,52), "notice":Rect2(344,10,592,90)
}
const TOOL_KEYS={"driver":KEY_1,"pick":KEY_2,"tweezers":KEY_3,"meter":KEY_4,"hand":KEY_SPACE}
var mode:=0
var stamp_at:=Vector2.ZERO
var remaining:=0.
var accepted:=true

static func goal(b)->String:
	var r:Dictionary=b.r
	match r.stage:
		"diagnose","isolate","test": return b.next_check()
		"inside":
			if Teardown.engaged(r):
				if not explains(b): return ""
				var optional:=Teardown.suggest(r,b.tool)
				if optional:
					if not b.parts and Teardown.handles(optional): return "parts"
					return optional
				if b.parts: return "parts"
			if b.wide: return "cover" if Fit.done(r) else Fit.current(r)[0]
			if r.removed: return "board" if "board" in r.removed else r.removed[0]
			return "plug" if not r.connected else ("lead" if not r.routed else "cover")
		"loosen","tighten": return Fasteners.target(b)
	return ""

static func needed(b)->String:
	var task:=goal(b)
	if task=="parts": return "hand"
	if Teardown.handles(task): return Teardown.tool_for(b.r,task)
	if not task: return "hand"
	if b.wide and b.r.stage=="inside" and not Fit.done(b.r): return Fit.current(b.r)[1]
	if task.begins_with("screw") or task.begins_with("slot"): return "driver"
	if task in ["rear","lead"]: return "pick"
	if task=="plug": return "tweezers"
	return "hand"

static func required_home(b)->int:
	return Layout.effective(b.slots,b.wide and "UP40" not in b.upgrades).get(needed(b),-1)

static func drag_end(b,id:String)->String:
	if id=="td_wire" and Teardown.is_out(b.r,id): return "td_socket"
	if b.wide: return Fit.drag_target(b.r.kind,id)
	return "socket" if id=="plug" and not b.r.connected else ""

static func key(b,code:int)->String:
	return Bindings.label(b.bindings,code)

static func _task(b,text:String,action:=0,detail:="",turn:=0)->Dictionary:
	return {"task":text,"action":key(b,action) if action>0 else "","detail":detail,"turn":turn}

static func _drawer(b)->Dictionary:
	var desired:=needed(b)
	if b.tool==desired or desired=="hand":
		return _task(b,"Return to the device.",KEY_X,"Choose another tool to swap.")
	var slot:=required_home(b)
	if slot>=8: return _task(b,"Find the "+Layout.item_name(desired).to_lower()+" on the mat.",KEY_T)
	if slot<0: return _task(b,"Return to the device.",KEY_X)
	if slot>>2!=b.drawer:
		return _task(b,"Open the other drawer.",KEY_Q,Layout.item_name(desired)+"  /  "+Layout.name_of(slot))
	return _task(b,"Pick up the "+Layout.item_name(desired).to_lower()+".",0,Layout.name_of(slot))

static func _tester(b)->Dictionary:
	if b.complete():
		if b.dock_open: return _task(b,"All checks passed. Finish testing.")
		if b.view=="table": return _task(b,"Leave the bench.",KEY_ESCAPE)
		return _task(b,"Back out to the whole bench.",KEY_ESCAPE,"All checks passed.")
	if b.r.stage=="test" and Diagnosis.has(b.r) and true in b.r.casefile.after.values():
		return _task(b,"Reopen the housing to investigate the failed test.",KEY_U,"A reading is still outside tolerance.")
	if not b.has_tester():
		if b.tester_ordered:
			return _task(b,"Collect the "+b.tester_name().to_lower()+" at drop-off.",KEY_ESCAPE,"Tests require the equipment in hand.")
		return _task(b,"Borrow or buy the "+b.tester_name().to_lower()+".",KEY_ESCAPE,"Use the yellow phone, then collect it at drop-off.")
	if not b.dock_open:
		return _task(b,"Open Tests to verify the repair." if b.r.stage=="test" else "Open Tests to check the fault.",KEY_G,b.tester_name()+" available")
	if b.testing:
		return _task(b,"Running the check…",0,"Esc to cancel")
	var id:String=b.next_check()
	match id:
		"connect": return _task(b,"Connect the "+b.tester_name().to_lower()+".")
		"observe":
			return _task(b,"Choose a test and record the reading." if b.r.stage=="diagnose" else "Retest the repaired circuit.")
		"isolate": return _task(b,"Disconnect power before opening." if b.r.stage=="isolate" else "Restore power to the device.")
		"power": return _task(b,"Run the power check.")
		"load","signal": return _task(b,"Run "+Fit.anchor_name(b.r.kind,id).to_lower()+".")
		"led": return _task(b,"Check the status light.")
		"left","right":
			if b.tech and not b.assist:
				return _task(b,"Drag the "+Rules.NAMES[id].to_lower()+" to all four edges.")
		"dpad","buttons":
			if b.tech and not b.assist:
				return _task(b,"Press every arm of the D-pad." if id=="dpad" else "Press each of the four face keys.")
	return _task(b,"Check the "+str(Rules.NAMES.get(id,"control")).to_lower()+".")

static func _driver(b,id:String)->Dictionary:
	var r:Dictionary=b.r
	var out:=Fasteners.loosens(r,id)
	if id.begins_with("slot"):
		return _task(b,"Pick up a screw from the tray.",0,"Match the length and thread code.")
	var note:=""
	if b.selected>=0:
		note=Fasteners.code(r,b.selected)+"   /   "+Fasteners.describe(r,b.selected)
	elif Teardown.is_stud(id): note=Teardown.part_label(r,id)
	elif r.has("partial") and r.stage=="inside" and not Fit.done(r):
		note=Fit.current(r)[2]+"."
	elif r.stage=="tighten" and not b.tech: note="Choose a screw, or use the matching one."
	if b.powered: return _task(b,"Click to loosen the screw." if out else "Click to tighten the screw.",0,note)
	if b.assist: return _task(b,"Click or press Enter for a half turn.",0,note)
	var label:="Hold a screw and turn counterclockwise." if out else "Hold a screw and turn clockwise."
	if b.drag.has("dial"):
		if b.drag.dial.finished(): label="Release the mouse."
		elif b.drag.dial.reversed(): label="Turn counterclockwise to loosen." if out else "Turn clockwise to tighten."
		elif b.drag.dial.committed: label="Halfway. Keep circling."
	elif b.selected>=0: label="Hold a matching hole and turn clockwise."
	if not note: note="Circle while holding the left mouse button."
	return _task(b,label,0,note,-1 if out else 1)

static func instruction(b)->Dictionary:
	var r:Dictionary=b.r
	if b.view=="arrange":
		if b.organizer.confirm>=0: return _task(b,"Reset this drawer?",KEY_ENTER,"Esc keeps the arrangement.")
		if b.arranged: return _task(b,"Choose a free slot.",0,"Esc cancels.")
		return _task(b,"Drag a tool or divider into a free slot.",0,key(b,KEY_A)+" to finish")
	if b.view=="drawer": return _drawer(b)
	if r.stage in ["diagnose","isolate","test"]: return _tester(b)
	if b.dock_open: return _task(b,"Close Tests and finish reassembly.",KEY_G)
	if Teardown.engaged(r) and not explains(b):
		if r.teardown.damage: return _task(b,"Straighten the bent clip with tweezers.")
		if b.drag.has("dial") and Teardown.is_stud(b.drag.id): return _driver(b,b.drag.id)
		if b.tool=="driver" and Teardown.is_stud(b.hover): return _driver(b,b.hover)
		var action:="Inspect the circuit and test your diagnosis."
		if Teardown.lifted(r): action="Inspect the underside and the service kit."
		if b.parts and not Teardown.lifted(r): action="Inspect the assembly or lift a part by hand."
		if b.parts and b.tool=="meter": action="Probe a connector, card or contact pad."
		if b.force_target: action="The clip is under strain. Check the retainers."
		return _task(b,action,0,key(b,KEY_H)+" for a hint")
	var target:=goal(b)
	var desired:=needed(b)
	if target=="parts": return _task(b,"Return to the repair bench." if b.parts else "Open the parts tray.",KEY_V)
	if desired in Catalog.ITEMS and b.stock.get(desired,0)<1:
		return _task(b,"Order "+Catalog.TITLE[desired].to_lower()+" at the yellow phone.",KEY_ESCAPE,"Your work is saved.")
	if target=="cover" and not b.wide and b.view!="table":
		return _task(b,"Show the whole bench to find the cover.",KEY_T,"The rear shell is in the left tray.")
	if not b.wide and not b.parts and target in r.removed and b.view!="table":
		return _task(b,"Show the tray with the removed parts.",KEY_T)
	if not b.wide and not b.parts and target=="plug" and not r.connected and b.view!="scope" and b.coach and b.tool!="tweezers":
		return _task(b,"Focus the microscope on the loose plug.",KEY_C,"A closer look makes small parts easier.")
	if b.parts and target=="plug" and r.connected and b.tool=="tweezers":
		return _task(b,"Disconnect the battery at the PACK tab.")
	if target=="td_clean": return _task(b,Teardown.detail(r,target,false))
	if b.tool!=desired:
		if desired in Catalog.ITEMS:
			return _task(b,"Choose "+Catalog.TITLE[desired].to_lower()+" from Supplies.",KEY_B)
		var copy:String={"driver":"Pick up the "+("electric" if b.powered else "manual")+" driver.",
			"pick":"Pick up the nylon pick.","tweezers":"Pick up the tweezers.",
			"hand":"Put the tool down."}.get(desired,"Select the required tool.")
		var where:=required_home(b)
		return _task(b,copy,TOOL_KEYS.get(desired,KEY_B),Layout.name_of(where) if where>=0 else "")
	if not b.drag and target and not b.target_at(target).is_finite():
		if b.view=="scope": return _task(b,"Leave the microscope to reach the part.",KEY_C)
		if b.zoom!=1. or b.offset!=Vector3.ZERO or b.tilt or b.spin or b.table_look!=Vector2.ZERO:
			return _task(b,"Recenter the view to see the next part.",KEY_R,"Right-drag toward the part to pan.")
		if b.view=="device": return _task(b,"Show the whole bench to reach the part.",KEY_T)
		return _task(b,"Focus on the device.",KEY_X)
	if desired=="driver": return _driver(b,target)
	if Teardown.handles(target): return _task(b,Teardown.detail(r,target,b.tech and not b.assist))
	match target:
		"rear": return _task(b,b.pick_motion.task(b),0,b.pick_motion.detail(b))
		"cover": return _task(b,"Refit the cover from the left tray.")
	if b.wide:
		var step:=Fit.current(r)
		var destination:=drag_end(b,target)
		if b.tech and not b.assist:
			if destination:
				var part:=Fit.anchor_name(r.kind,target).to_lower()
				var goal_name:=Fit.anchor_name(r.kind,destination).to_lower()
				return _task(b,"Drag the "+part+" to the "+goal_name+".",0,step[2]+".")
			if desired=="swab": return _task(b,"Swipe over the "+Fit.anchor_name(r.kind,target).to_lower()+".",0,step[2]+".")
		return _task(b,step[2]+".")
	if target in Rules.MODULES:
		if target not in r.removed: return _task(b,"Lift the "+Rules.NAMES[target].to_lower()+".")
		return _task(b,"Refit the "+Rules.NAMES[target].to_lower()+" from its tray.")
	if target=="plug":
		if r.connected: return _task(b,"Disconnect the battery plug.")
		return _task(b,"Drag the white plug into its socket." if b.tech and not b.assist else "Click the loose white plug.")
	if target=="lead": return _task(b,"Clip the wire into the cable guide.")
	return _task(b,"Inspect the highlighted component.")

static func zone_overlap(b)->Array:
	if b.dock_open or b.view=="arrange": return []
	var ids:=[]
	var rack:bool=b.view=="drawer"
	if rack: ids.append_array(Rules.TOOLS)
	elif b.r.stage in ["loosen","tighten"]:
		var out:bool=b.r.stage=="loosen"
		for hole in 4:
			if b.r.turns[hole]!=(0 if out else 2): ids.append("screw"+str(hole))
			if not out and Fasteners.loose(b.r,hole): ids.append("slot"+str(hole))
		if out and not ids: ids.append("rear")
	elif b.r.stage=="inside":
		if Teardown.enabled(b.r):
			for target in b.model.targets:
				if target[1] not in ["inside","frame","board"] and not target[1].begins_with("slot"):
					ids.append(target[1])
		var id:=goal(b)
		ids.append(id)
		var end:=drag_end(b,id)
		if end: ids.append(end)
	else: return []
	var zones:=[]
	var screen:Rect2=b.get_viewport().get_visible_rect()
	var targets:Array=b.racks.targets if rack else b.model.targets
	for t in targets:
		if t[1] not in ids: continue
		var point:Vector2=b.camera.unproject_position(t[0].to_global(t[2].get_center()))
		if not screen.has_point(point): continue
		for area in HOT:
			if area=="parts" and not Teardown.engaged(b.r): continue
			if area not in zones and HOT[area].grow(15.).has_point(point): zones.append(area)
	return zones

func toggle(b):
	mode=-1 if showing(b) else 1
	b.instrument=mode==1
	b.sound.emit("guide")
	b.feedback.emit("Target guide on." if b.instrument else "Target guide off.",true)
	if Teardown.engaged(b.r) and not b.tech and not b.wide and not b.parts: b.draw_controller()
	b.pointer.queue_redraw()

func showing(b)->bool:
	if Diagnosis.has(b.r): return explains(b)
	return mode==1 or (mode==0 and (b.coach or not b.tech or b.assist))

func update(b,dt:float):
	var active:=remaining>0.
	remaining=maxf(0.,remaining-dt)
	if active and remaining==0.: b.pointer.queue_redraw()

func mark(point:Vector2,_id:String,ok:bool):
	remaining=.44 if ok else .60
	accepted=ok
	stamp_at=point

func clear():
	remaining=0.

func draw(b):
	if b.dock_open or b.drag.has("dial") or b.drag.has("right"): return
	var c:Control=b.pointer
	var id:=needed(b) if b.view=="drawer" else goal(b)
	if b.drag and b.drag.precision: id=drag_end(b,b.drag.id)
	if id and showing(b) and not b.testing and not (b.tool=="driver" and Fasteners.is_thread(b.hover)):
		var wanted:Vector2=b.target_at(id)
		if wanted.is_finite():
			var size:=18. if id!="rear" else 25.
			if not b.reduced: size+=1.4*sin(b.marker_time*3.3)
			var color:=MINT if b.hover==id else HONEY
			for q in 4:
				var x:=q*PI*.5
				c.draw_arc(wanted,size,x-.46,x+.46,10,Color("173028b0"),4.5,true)
				c.draw_arc(wanted,size,x-.46,x+.46,10,color,2.15,true)
	if remaining>0. and stamp_at.is_finite():
		var tint:=HONEY if accepted else Color("ff976d")
		var radius:=19. if b.reduced else 19.+remaining*18.
		c.draw_arc(stamp_at,radius,0,TAU,48,INK,4.8,true)
		c.draw_arc(stamp_at,radius,0,TAU,48,tint,2.6,true)
		var sign_at:=stamp_at+Vector2(radius,-radius*.76)
		c.draw_circle(sign_at,10.,INK)
		if accepted:
			c.draw_polyline(PackedVector2Array([sign_at+Vector2(-5,0),sign_at+Vector2(-1,4),sign_at+Vector2(5,-4)]),MINT,2.,true)
		else:
			for direction in [Vector2(4,4),Vector2(-4,4)]:
				c.draw_line(sign_at-direction,sign_at+direction,tint,2.,true)

static func explains(b)->bool:
	if b.lesson.mode!=0: return b.lesson.mode==1
	# Guided testing belongs to the ticket. Cozy placement also helps on later
	# repairs, unless the player skipped coaching for this visit.
	return b.assist or not Diagnosis.has(b.r) or Diagnosis.guided(b.r) or (not b.tech and b.coach)
