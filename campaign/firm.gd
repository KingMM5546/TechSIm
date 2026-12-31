extends RefCounted
## The same business owns three addresses. There is one account, one
## calendar and one set of claims. Signing a deed never resets a shift.
const Route=preload("res://shop/route.gd")
const Growth=preload("res://shop/workshop.gd")
const Supply=preload("res://shop/supply.gd")
const Streets=preload("res://campaign/streets.gd")
const Survey=preload("res://campaign/survey.gd")
const Line=preload("res://campaign/line.gd")
const Orders=preload("res://campaign/orders.gd")
const Devices=preload("res://specialists/catalog.gd")
const SITES=["Home garage","Pine & Third","Tramworks"]
const SITE_COST=[0,69500,258000]
const OPTICS=["","Spectral reader","Thermal camera","Dark-field microscope","Interference scope"]
const GEAR_PRICE=[0,16500,56500,265000,1580000]
const LAB=[
	"",
	"Separate the response of three channels on recovered port electronics. Opens the bonded cases.",
	"Read the heat trail after a test. Adds military-grade weather and survey instruments from a retired field unit.",
	"Catch tiny defects in an angled beam of light. Required to inspect the space program’s flight hardware.",
	"Compare overlapping light patterns. The only way to read the parts in the crater samples."]
const PLACES=[
	"Where Bean sleeps. Your garage, your bench and the first set of tools you ever owned.",
	"An independent computer store. Adds a specialist bench, countertop automation and an insured shipping address.",
	"A converted tram depot with a glass lab. Adds flight instruments and three upgrades for the production floor."]
const COLLECTIONS={"deeds":SITES,"machines":Line.NAMES,"optics":OPTICS}
const PRICES={"deeds":SITE_COST,"machines":Line.COST,"optics":GEAR_PRICE}
const ABOUT={"deeds":PLACES,"machines":Line.TASK,"optics":LAB}
const PLATES=["","freight","range","orbit","arrival"]
const INSTRUCTIONS=["spec1","spec1_check","spec2","spec2_check","spec3","spec3_check","spec4","spec4_check",
	"spec_loop","spec_glow","spec_vista","spec_gust","spec_level","spec_pen",
	"spec_iris","spec_halo","spec_sun","spec_whorl","spec_reef","spec_atlas",
	"spec_beacon","spec_drive","spec_ribbon","spec_clean","spec_bridge","spec_orbit",
	"spec_weave","spec_chorus","spec_release","spec_uncover","spec_modules","spec_compare",
	"spec_lift","spec_reader","spec_read","spec_seat","spec_set","spec_done",
	"spec_more","spec_off","spec_lower","spec_secure","spec_on","spec_review"
]
const PICTURES=["corner","freight","range","works","orbit","arrival","signal","home"]
const NUMBERS=["site","deeds","machines","optics","cycles","today","income","expenses","neighbors","personal","perfect","collected"]

static func join(d:Dictionary)->void:
	if not d.has("skill") or d.has("career"):return
	d.career={
		"edition":1,"site":0,"deeds":0,"machines":0,"optics":0,"homecoming":false,
		"active":{},"done":{},"personal":0,"perfect":0,"collected":0,"slips":[],
		"cycles":0,"today":0,"income":0,"expenses":0,"neighbors":0,
		"output":[0,0,0,0],"records":[],"pending":[],"lot":{},"pool":-1,
		"auto":false,"counter":false,"load":0.0,"festivals":[0,0,0,0,0,0,0,0,0,0],
		"heard":{},"treat":{"packed":0,"given":0}}
	for book in [d.books,d.day_start,d.week_start]:
		for key in Route.SHOP_ACCOUNTS:book[key]=0

static func biscuit(d:Dictionary)->bool:
	var treat:Dictionary=d.get("career",{}).get("treat",{})
	return treat.get("packed",0)>treat.get("given",0)

static func take_biscuit(d:Dictionary)->String:
	if d.get("career",{}).get("site",0)!=1 or d.phase=="ended":return "The jar is at Pine & Third."
	if biscuit(d):return "You already have one in your pocket."
	if not d.career.has("treat"):d.career.treat={"packed":0,"given":0}
	if d.career.treat.given==d.day:return "One a day. Save the next one for tomorrow."
	d.career.treat.packed=d.day
	return ""

static func offer_biscuit(d:Dictionary)->String:
	if not biscuit(d) or d.career.site!=0 or d.phase=="ended":return "Pick up a biscuit at Pine & Third."
	if d.carried:return "Leave the customer device on its shelf first."
	d.career.treat.given=d.day
	return ""

static func reserve(d:Dictionary)->int:
	return Route.BILL+Supply.tab(d)

static func charge(d:Dictionary,j:Dictionary,slip:Dictionary)->int:
	var extra:=Streets.featured(d,j,slip)
	if extra:
		d.career.festivals[Streets.festival(d,j.day)]+=1
		d.books.sponsor+=extra
		d.cents+=extra
	return extra

static func chapter(d:Dictionary)->int:
	var c:Dictionary=d.career
	if c.homecoming:return 8
	if c.done.has(Orders.LAST):return 7
	if c.optics==4:return 6
	if c.optics==3:return 5
	if c.deeds==2:return 4
	if c.optics>=2:return 3
	if c.deeds>=1:return 2
	return 1

static func gallery(c:Dictionary)->Array:
	var keys:=[]
	if c.deeds:keys.append("corner")
	if c.optics:keys.append("freight")
	if c.optics>1:keys.append("range")
	if c.deeds>1:keys.append("works")
	if c.optics>2:keys.append("orbit")
	if c.optics>3:keys.append("arrival")
	if c.done.has(Orders.LAST):keys.append("signal")
	if c.homecoming:keys.append("home")
	return keys

static func plate(category:String,n:int)->String:
	if category=="deeds":return "corner" if n==1 else "works"
	if category=="optics":return PLATES[n]
	return ""

static func missing(c:Dictionary,tier:int)->String:
	var model_names:=PackedStringArray()
	for id in Devices.models(tier):
		if not c.done.has(id):model_names.append(Devices.label(id))
	return ", ".join(model_names)

static func prerequisites(d:Dictionary,key:String,n:int)->Array:
	# Use the same checks and counts in the store and in the purchase.
	var c:Dictionary=d.career
	var need:=[]
	if key=="deeds" and n==1:
		need=[
			["Repair and return devices",d.books.paid,12],
			["Different models",d.counts.size(),6],
			["Workshop level",Growth.level(d),4],
			["Restore the garage",d.home.tier,1],
			["Pay Rosa for a week",int(d.paid_through>=7),1]]
	elif key=="deeds" and n==2:
		need=[
			["Install the counter cobot",c.machines,2],
			["Field models restored by hand",Orders.breadth(c,2),3]]
	elif key=="optics":
		need=[["Buy "+SITES[1 if n<=2 else 2],c.deeds,1 if n<=2 else 2]]
		if n>1:
			var arm:int=[0,0,1,3,4][n]
			need.append(["Install the "+Line.NAMES[arm].to_lower(),c.machines,arm])
			need.append([Orders.TIERS[n-1]+" models restored by hand",Orders.breadth(c,n-1),3])
	elif key=="machines":
		var depot:int=Line.SITES[n]
		need=[["Buy "+SITES[depot],c.deeds,depot]]
		if n>=2:need.append(["Install the "+OPTICS[n-1].to_lower(),c.optics,n-1])
		if n==4:need.append(["Flight model restored by hand",Orders.breadth(c,3),1])
		if n==5:need.append(["Alien instrument restored by hand",Orders.breadth(c,4),1])
	return need

static func locks(d:Dictionary,key:String,n:int)->Array:
	return prerequisites(d,key,n).filter(func(need):return need[1]<need[2])

static func error(d:Dictionary,key:String,n:int)->String:
	if d.phase=="ended":return "This lease has ended."
	if not PRICES.has(key) or n<1 or n>=PRICES[key].size() or d.career[key]+1!=n:return "Check the next upgrade."
	var unmet:=locks(d,key,n)
	if unmet:
		var requirement:Array=unmet.front()
		var suffix:="" if requirement[2]==1 else "   %d / %d"%[requirement[1],requirement[2]]
		return requirement[0]+suffix
	var shortfall:int=PRICES[key][n]+reserve(d)-d.cents
	if shortfall>0:return "Save another "+Route.cash(shortfall)+" beyond the house reserve."
	return ""

static func buy(d:Dictionary,key:String,n:int)->String:
	var problem:=error(d,key,n)
	if problem:return problem
	var amount:int=PRICES[key][n]
	d.career[key]=n
	d.books.capital+=amount
	d.cents-=amount
	if key=="machines" and n==1:d.career.auto=true
	return ""

static func travel_error(d:Dictionary,site:int)->String:
	if d.phase=="ended":return "This lease has ended."
	if site<0 or site>d.career.deeds:return "Buy this address first."
	if site==d.career.site:return "You’re already here."
	if d.carried:return "Set the device on your shelf before travelling."
	return ""

static func visit(d:Dictionary,site:int)->String:
	var problem:=travel_error(d,site)
	if problem:return problem
	d.career.site=site
	return ""

static func finish(d:Dictionary)->String:
	var c:Dictionary=d.career
	if d.phase=="ended" or c.homecoming:return "This story has already ended."
	if not c.done.has(Orders.LAST):return "Verify the beacon and file your readings first."
	if c.site or d.carried:return "Set your work down and go home."
	c.homecoming=true
	return ""

static func next(d:Dictionary)->Array:
	var c:Dictionary=d.career
	if c.active:return ["resume",c.active.ticket.tier]
	if c.done.has(Orders.LAST):
		if c.homecoming:return ["endless",0]
		return ["home",0]
	if c.deeds==0:return ["deeds",1]
	if not c.optics:return ["optics",1]
	if c.machines==0:return ["machines",1]
	if not Orders.all_models(c,1):return ["work",1]
	if c.optics==1:return ["optics",2]
	if c.machines==1:return ["machines",2]
	if not Orders.all_models(c,2):return ["work",2]
	if c.deeds==1:return ["deeds",2]
	if c.machines==2:return ["machines",3]
	if c.optics==2:return ["optics",3]
	if not Orders.all_models(c,3):return ["work",3]
	if c.machines==3:return ["machines",4]
	if c.optics==3:return ["optics",4]
	if not Orders.all_models(c,4):return ["work",4]
	if c.machines==4:return ["machines",5]
	if not c.output[3]:return ["flight",0]
	return ["signal",4]

static func valid(d:Dictionary)->bool:
	if not d.get("career") is Dictionary:return false
	var c:Dictionary=d.career
	if c.get("edition")!=1 or not c.get("homecoming") is bool:return false
	for key in NUMBERS:
		if not c.get(key) is int or c[key]<0 or c[key]>1000000000000:return false
	if c.deeds>2 or c.site>c.deeds or c.machines>5 or c.optics>4:return false
	if c.has("first_controller") and not c.first_controller is bool:return false
	if c.has("treat"):
		if not c.treat is Dictionary or c.treat.size()!=2:return false
		for event in ["packed","given"]:
			var when:Variant=c.treat.get(event)
			if not when is int or when<0 or when>d.day or (when and not c.deeds):return false
		if c.treat.given and not c.treat.packed:return false
	if not c.get("heard") is Dictionary or c.heard.size()>INSTRUCTIONS.size():return false
	for id in c.heard:
		if not id is String or id not in INSTRUCTIONS or not c.heard[id] is bool or not c.heard[id]:return false
	if not c.get("festivals") is Array or c.festivals.size()!=Streets.FESTIVALS.size():return false
	var served:=0
	var sponsor:=0
	for i in c.festivals.size():
		var count:Variant=c.festivals[i]
		if not count is int or count<0 or count>d.books.paid:return false
		served+=count
		sponsor+=count*Streets.FESTIVALS[i][3]
	if served>d.books.paid or sponsor!=d.books.sponsor:return false
	if not Line.valid(d) or not Orders.valid(d):return false
	if c.homecoming and not c.done.has(Orders.LAST):return false
	if not Survey.valid(d):return false
	var outlay:=Survey.invested(Survey.count(c)+int(Survey.paid(c)))
	for key in PRICES:
		for n in range(1,c[key]+1):
			if locks(d,key,n):return false
			outlay+=PRICES[key][n]
	return outlay==d.books.capital
