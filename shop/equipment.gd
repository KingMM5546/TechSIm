extends RefCounted
## Ref 37 names and order. Trial prices are in cents. A paid order has one
## immutable delivery day. Ownership is a function of that day, not a second debit.
const FAMILIES={
	"Drivers":["UP01","UP02","UP03","UP04"],
	"Optics":["UP05","UP06","UP07","UP08","UP09"],
	"Soldering":["UP10","UP11","UP12","UP13","UP14"],
	"Grounding":["UP15","UP16","UP17"],
	"Diagnostics":["UP18","UP19","UP20","UP21"],
	"Storage":["UP22","UP23","UP24","UP25","UP26"],
	"Premises":["UP27","UP28","UP29","UP30","UP31"],
	"Lounge":["UP32","UP33","UP34"],
	"Controls":["UP35","UP36","UP37","UP38"],
	"Workbench":["UP39","UP40","UP41"]
}
const STORE={
	"Oak & Brass":["Drivers","Optics","Soldering","Grounding","Diagnostics"],
	"Workshop Direct":["Storage","Premises","Lounge","Controls","Workbench"]
}
# Item, standard price, earliest level, concrete effect
const LIST={
	"UP01":["Volt 2 powered driver",2500,1,"One action per screw instead of two. Pick it up from the same recess."],
	"UP02":["Adjustable clutch",1400,2,"Set a fastening limit for delicate threads. Reduces bit wear on powered turns."],
	"UP03":["Saved torque profiles",2600,2,"Recall the right limit for each device. Required for the fastener arm."],
	"UP04":["Fastener arm",4800,3,"Use the stored screw map on both sides of an automatic repair."],
	"UP05":["Clearer glass",950,1,"Read small contact markings through a clearer lens."],
	"UP06":["Variable magnification",1575,2,"Extend the microscope zoom range for smaller components."],
	"UP07":["Steady focus arm",2000,2,"Hold focus while changing tools under the microscope."],
	"UP08":["Digital measurement",3150,3,"View the measurement overlay at the bench."],
	"UP09":["Defect scanner",4900,4,"Locate suspect contacts and catch uncertain fits at the cell."],
	"UP10":["Stable heating element",1250,1,"Dampen the temperature swing on the service iron."],
	"UP11":["Fine tips",1650,2,"Open fine-pitch jobs. Fine tips wear separately."],
	"UP12":["Heat profiles",2450,3,"Recall the heat window for each joint. Heating a pad twice still wears it."],
	"UP13":["Joint inspection",3600,3,"Check joint condition before you close the device."],
	"UP14":["Robotic solder station",6200,4,"Run a calibrated heat cycle on a prepared board with extraction active."],
	"UP15":["Grounded mat",1200,1,"Unlock sensitive board work. Connect the strap before touching exposed parts."],
	"UP16":["Full-width mat",1600,2,"Ground the parts tray and board fixture as one work area."],
	"UP17":["Ground monitor",3100,3,"Detect a disconnected strap before handling static-sensitive parts."],
	"UP18":["Continuity meter",1150,1,"Compare open and closed circuits on incoming mail repairs."],
	"UP19":["Signal scope",2200,2,"Read the signal trace on intermittent faults."],
	"UP20":["Scripted fixture",3000,3,"Replay a standard test for the selected revision."],
	"UP21":["Automatic final test",5100,4,"Verify the repaired device in the cell before transferring it to storage."],
	"UP22":["Indexed parts drawers",850,1,"Check supplies and condition by group from the bench."],
	"UP23":["Expanded ticket rack",1700,2,"Keep two mail-in repairs in separate tagged bins alongside your five walk-ins."],
	"UP24":["Lit inventory bins",2350,2,"Identify the needed supply at the bench and flag shortages on the shift board."],
	"UP25":["Tray ID reader",2600,3,"Link physical trays to the correct automatic service program."],
	"UP26":["Tray rover",5100,4,"Move tagged orders between the shelf and cell without manual carriage."],
	"UP27":["Task lighting",950,1,"Adjust the yellow lamp for fine inspection at the bench."],
	"UP28":["Built-in cabinets",2400,2,"Add workshop cabinetry and access to the engineering catalog."],
	"UP29":["Design station",5750,3,"Run product design from the phone or studio after level 4 and a profitable week."],
	"UP30":["Open the second bay",8900,4,"Walk through to the design station, shipping rack and guarded cell."],
	"UP31":["Guarded line",9500,4,"Connect service fixtures and automate repeat desktop assembly."],
	"UP32":["Coffee corner",1400,1,"Bring the pup a special cup of foam from the lounge."],
	"UP33":["Vintage exhibit",1950,1,"Show the retro computer collection under cabinet lighting."],
	"UP34":["Arcade cabinet",2350,1,"Put the tabletop arcade in a freestanding cabinet."],
	"UP35":["Precision control",1500,1,"Increase placement tolerance while working with tiny components."],
	"UP36":["Placement vision",2800,3,"Check alignment on the robotic assembly fixture."],
	"UP37":["Quality control",3400,4,"Catch uncertain work before the final test and route it for review."],
	"UP38":["Line scheduler",6400,4,"Run a queue of qualified jobs while you design the next product."],
	"UP39":["Modular drawers",1150,1,"Convert the movable dividers into labeled supply bins with direct caddy access."],
	"UP40":["Extra tray rail",1800,2,"Expand the staging area for loose parts."],
	"UP41":["Articulated mount",2700,3,"Improve working clearance when pulling the scope over a board."]
}
const LEVELS=[0,1,3,6,10,16]
const TOOLS={
	"bit00":["PH00 bit",48,350],"bit1":["PH1 bit",72,425],"tweezers":["Tweezers",32,450],
	"probes":["Probe pair",36,520],"tip":["Iron tip",16,400],"fine":["Fine tip",12,575]
}
# Display name, unit, starter quantity, pack size, price per pack.
const MATERIAL={
	"solder":["Solder","cm",24,30,290],"flux":["Flux","mg",75,100,260],
	"alcohol":["Isopropyl alcohol","ml",30,40,260],"wick":["Wick","cm",12,18,220],
	"wire":["Hookup wire","cm",30,40,195],"chips":["Service components","pcs",3,4,560],
	"ports":["Keyed headers","pcs",2,3,625],"cells":["Battery packs","pcs",1,2,880],
	"sticks":["Stick modules","pcs",1,2,620],"screws":["Fastener sets","sets",2,2,325],
	"cloth":["Lint-free cloths","pcs",4,6,170]
}

static func prerequisite(id:String)->String:
	if id in FAMILIES.Lounge: return ""
	for family in FAMILIES.values():
		var index:int=family.find(id)
		if index>0: return family[index-1]
	return ""

static func installed(d:Dictionary,id:String)->bool:
	return d.powered if id=="UP01" else d.gear.has(id) and d.gear[id].arrival<=d.day

static func active(d:Dictionary)->Array:
	var ids:Array=["UP01"] if d.powered else []
	for id in d.gear:
		if installed(d,id): ids.append(id)
	return ids

static func points(d:Dictionary)->int:
	var count:=0
	for id in active(d):
		if id not in FAMILIES.Lounge: count+=1
	return count

static func level(d:Dictionary)->int:
	var amount:=points(d)
	var rank:=1
	while rank<LEVELS.size() and amount>=LEVELS[rank]: rank+=1
	return rank

static func tier(d:Dictionary,family:String)->int:
	var value:=0
	for id in FAMILIES[family]:
		if installed(d,id): value+=1
	return value

static func price(id:String,rush:bool)->int:
	var base:int=LIST[id][1]
	return base+roundi(base*.20) if rush else base

static func requirement(d:Dictionary,id:String)->String:
	if not LIST.has(id): return "Choose a listed upgrade."
	if installed(d,id): return "Already installed."
	if d.gear.has(id) or (id=="UP01" and d.ordered): return "Paid. Arrives tomorrow morning."
	var first:=prerequisite(id)
	if first and not installed(d,first): return "Install "+LIST[first][0]+" first."
	if level(d)<LIST[id][2]: return "Available at shop level %d."%LIST[id][2]
	return ""

static func start(d:Dictionary):
	d.gear={}
	d.material={}
	for k in MATERIAL: d.material[k]=MATERIAL[k][2]
	d.life={}
	for k in TOOLS: d.life[k]=TOOLS[k][1]
	d.orders={}
	d.pending=[]
	d.bit_half=false

static func is_replacement(key:String)->bool:
	return TOOLS.has(key)

static func title(key:String)->String:
	return TOOLS[key][0] if TOOLS.has(key) else MATERIAL[key][0]

static func pack_price(key:String,rush:bool)->int:
	var base:int=TOOLS[key][2] if is_replacement(key) else MATERIAL[key][4]
	return base+roundi(base*.2) if rush else base

static func receive(d:Dictionary,key:String):
	if is_replacement(key): d.life[key]=TOOLS[key][1]
	else: d.material[key]+=MATERIAL[key][3]

static func debit(d:Dictionary,key:String,rush:bool):
	var cost:=pack_price(key,rush)
	d.cents-=cost
	if not d.orders.has(key): d.orders[key]=[0,0]
	d.orders[key][int(rush)]+=1
	if rush: receive(d,key)
	else: d.pending.append(key)

static func valid(d:Dictionary)->bool:
	for name in ["life","material","orders","gear"]:
		if not d.get(name) is Dictionary: return false
	if not d.get("bit_half") is bool or not d.get("pending") is Array: return false
	if d.life.size()!=TOOLS.size() or d.material.size()!=MATERIAL.size(): return false
	for id in d.gear:
		if not LIST.has(id) or id=="UP01": return false
		var row:Variant=d.gear[id]
		if not row is Dictionary or not row.get("placed") is int or not row.get("arrival") is int: return false
		if row.placed<1 or row.placed>d.day or row.arrival-row.placed not in [0,1]: return false
	for id in d.gear:
		var prior:=prerequisite(id)
		if prior and not installed(d,prior): return false
		if prior and prior!="UP01" and d.gear[prior].arrival>d.gear[id].placed: return false
		if level(d)<LIST[id][2]: return false
	for key in d.orders:
		if key not in TOOLS and key not in MATERIAL: return false
		if not d.orders[key] is Array or d.orders[key].size()!=2: return false
		for n in d.orders[key]:
			if not n is int or n<0 or n>100000000: return false
	for key in d.pending:
		if not d.orders.has(key) or d.pending.count(key)!=1 or d.orders[key][0]<1: return false
	for key in TOOLS:
		if not d.life.get(key) is int or d.life[key]<0 or d.life[key]>TOOLS[key][1]: return false
	for key in MATERIAL:
		var counts:Array=d.orders.get(key,[0,0])
		var received:int=counts[0]+counts[1]-int(key in d.pending)
		if not d.material.get(key) is int or d.material[key]<0 or d.material[key]>MATERIAL[key][2]+received*MATERIAL[key][3]: return false
	return true

static func gear_cost(d:Dictionary)->int:
	var sum:int=d.driver_cost
	for id in d.gear:
		sum+=price(id,d.gear[id].arrival==d.gear[id].placed)
	return sum

static func stock_cost(d:Dictionary)->int:
	var sum:=0
	for k in d.orders:
		sum+=pack_price(k,false)*d.orders[k][0]+pack_price(k,true)*d.orders[k][1]
	return sum
