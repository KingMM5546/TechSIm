extends RefCounted
## After the homecoming, share the lab with Pine Street's school.
## The project watches actual service returns. It owns no second queue.
## A campaign predating the observatory only acquires state on first payment.
const Orders=preload("res://campaign/orders.gd")
const Streets=preload("res://campaign/streets.gd")
const Lab=preload("res://specialists/catalog.gd")
const Route=preload("res://shop/route.gd")
const Supply=preload("res://shop/supply.gd")
const PRICES=[750000,1100000,1350000,1500000,1750000,2250000]
const COUNT=6
const LIMIT=300000
const X=132
const Y=88
const ROLL=18
const RADIUS=214.
const TITLE=["The key","Bean","The last tram","Morning coffee","The pine","On the air"]
const STORY=[
	"Rosa sees my first house key. The kids see a handle on the night sky. We wrote both on the back.",
	"The class wanted to name a star after Bean. They found a tail, a pair of ears and four little feet instead.",
	"Kit says the last tram ran empty. Someone in the front row counted three people in the lit windows.",
	"The print was upside down. We turned it over just as the coffee finished brewing.",
	"The tree outside my garage blocks half the sky. Tonight we found the rest of it.",
	"The kid next door brought the radio back. He fixed the tuner himself. We listened until the last star came out."]
const LETTER=[
	"Rosa lent the school her binoculars. Let’s get a camera under the dome for tonight’s print.",
	"The kids voted on a name for the new telescope. Bean won by eleven votes.",
	"The survey team found a box of old negatives at Tramworks. They want to take the same shot again.",
	"An early start this time. Kit has a thermos ready for the first parents through the door.",
	"The weather station is moving to the tallest hill on Pine Street. We finally have a clear view north.",
	"The radio club picked up another signal. The class gets one night to photograph its source."]

# A tour visits all six fields in a seeded order. Give each returning class
# new mail without drawing from the generator that books the actual jobs.
const RETURN_MAIL=[
	[
		"Rosa brought a ring of old keys. The class wants to know which one fits the stars.",
		"Bean stood still long enough to get one paw in the class photo. They’ve saved him a seat.",
		"An old driver spotted our tram print in Kit’s shop. She wants a copy for the depot.",
		"Kit’s filling the thermos again. The kids asked for cocoa this time.",
		"A little pine is growing outside the science room. They’re measuring it against the sky.",
		"The radio club recorded the whole night. We get to match one photograph to the sound."],
	[
		"Someone slipped a tiny brass key into the telescope case. It opens the school roof hatch.",
		"The dog on the wall has a name tag now. A student made it from a broken circuit board.",
		"Kit found a roll of tram tickets in a drawer. The class is using them as photo labels.",
		"The parents have a bet on who can spot the cup before the coffee gets cold.",
		"Last week’s wind took a branch off the old pine. Tonight we can see past it.",
		"The kids built an antenna from scrap. The first thing they heard was our weather report."],
	[
		"The class put a keyhole in a cardboard sky. Tonight we find out which stars fit inside.",
		"Bean keeps looking up when the telescope moves. The kids think he can hear the gears.",
		"A bell rang under the old platform. The kids found a bicycle locked to the sign.",
		"Rosa painted little stars on the mugs. The kids turn them until they match the sky.",
		"Kit lent us a ladder. Even the shortest kid in the class can reach the eyepiece now.",
		"The radio club has a new night shift. They’ve asked us to leave the porch light on."]]

static func letter(p:Dictionary)->String:
	var tour:=floori(float(p.index)/COUNT)
	if tour==0:return LETTER[p.field]
	return RETURN_MAIL[(tour-1)%RETURN_MAIL.size()][p.field]

static func count(c:Dictionary)->int:
	return c.get("survey",{}).get("prints",0)

static func paid(c:Dictionary)->bool:
	return not c.get("survey",{}).get("job",{}).is_empty()

static func cost(index:int)->int:
	# A second tour needs replacement optics and more time at the array.
	return PRICES[index%COUNT]+(250000 if index>=COUNT else 0)

static func invested(total:int)->int:
	var cycles:=floori(float(total)/COUNT)
	var amount:=maxi(0,total-COUNT)*250000
	for i in COUNT:amount+=PRICES[i]*(cycles+int(i<total%COUNT))
	return amount

static func field(seed_value:int,index:int)->int:
	# Each set of six shows the whole sky once. Keep the same opening
	# subject across tours so a boundary can never repeat a picture.
	var order:=range(COUNT)
	var first:=Streets.random_stream(seed_value,1,41888).randi_range(0,5)
	order[0]=first
	order[first]=0
	var rng:=Streets.random_stream(seed_value,floori(float(index)/COUNT),749399)
	for i in range(5,1,-1):
		var at:=rng.randi_range(1,i)
		var n:int=order[i]
		order[i]=order[at]
		order[at]=n
	return order[index%COUNT]

static func plan(d:Dictionary)->Dictionary:
	var i:=count(d.career)
	var rng:=Streets.random_stream(d.seed_value,i,749191)
	var fields:=Lab.models(4)
	var id:String=fields[(i+Streets.random_stream(d.seed_value,3,47983).randi_range(0,2))%3]
	var tier:=rng.randi_range(1,3)
	var qty:=rng.randi_range(2,4)+int(d.tech)
	return {"id":id,"field":field(d.seed_value,i),"index":i,"tier":tier,"qty":qty,"price":cost(i)}

static func error(d:Dictionary,i:int)->String:
	if d.phase=="ended" or not d.get("career",{}).get("homecoming",false):return "Get home safely before starting the sky survey."
	if paid(d.career):return "You’ve already funded this exposure."
	if i<0 or i!=count(d.career) or i>=LIMIT:return "Check the school’s current request."
	var need:int=cost(i)+Route.BILL+Supply.tab(d)-d.cents
	if need>0:return "Save another "+Route.cash(need)+" beyond rent and parts."
	return ""

static func fund(d:Dictionary,i:int)->String:
	var why:=error(d,i)
	if why:return why
	var p:=plan(d)
	var c:Dictionary=d.career
	if not c.has("survey"):c.survey={"prints":0,"quality":[0,0,0,0,0,0],"wall":-1,"job":{}}
	c.survey.job={
		"day":d.day,"alien":c.done[p.id],"crew":c.output[p.tier],"lab":Orders.tally(c,p.tier),"shift":Vector3i.ZERO}
	d.books.capital+=p.price
	d.cents-=p.price
	return ""

static func supported(p:Dictionary)->bool:
	return p.manual or p.sent>=p.qty

static func progress(d:Dictionary)->Dictionary:
	var c:Dictionary=d.career
	var p:=plan(d)
	p.merge({"hand":false,"sent":0,"manual":false,"ready":false})
	if paid(c):
		var j:Dictionary=c.survey.job
		p.hand=c.done[p.id]>j.alien
		p.sent=mini(p.qty,c.output[p.tier]-j.crew)
		p.manual=Orders.tally(c,p.tier)>j.lab
		p.ready=p.hand and supported(p)
	return p

static func offset(d:Dictionary)->Vector3i:
	# Misregistration is fixed for the night, including after a reload.
	var r:=Streets.random_stream(d.seed_value,count(d.career),3118791)
	return Vector3i(r.randi_range(33,77)*(-1 if r.randi()&1 else 1),r.randi_range(14,51)*(-1 if r.randi()&1 else 1),r.randi_range(5,12)*(-1 if r.randi()&1 else 1))

static func bounded(change:Vector3i)->Vector3i:
	return change.clamp(Vector3i(-X,-Y,-ROLL),Vector3i(X,Y,ROLL))

static func drift(d:Dictionary,change:Vector3i)->float:
	# Worst displacement anywhere on the 428 px registration circle.
	var v:=offset(d)+change
	return Vector2(v.x,v.y).length()+RADIUS*2.*sin(deg_to_rad(absf(v.z))*.5)

static func tolerance(d:Dictionary)->float:
	return 1. if d.tech else 3.

static func develop(d:Dictionary,i:int,change:Vector3i)->String:
	if d.phase=="ended" or not d.has("career") or not paid(d.career):return "The exposure is no longer in the camera."
	var c:Dictionary=d.career
	var p:=progress(d)
	if i!=p.index or not p.ready:return "Return the requested instruments first."
	if bounded(change)!=change or drift(d,change)>tolerance(d):return "The two exposures are still offset."
	var s:Dictionary=c.survey
	s.quality[p.field]=maxi(s.quality[p.field],2 if change==-offset(d) else 1)
	s.prints+=1
	s.wall=p.field
	s.job={}
	return ""

static func hang(d:Dictionary,which:int)->String:
	if d.phase=="ended" or not d.get("career",{}).has("survey") or which<0 or which>=COUNT:return "Choose a finished print."
	var s:Dictionary=d.career.survey
	if not s.quality[which]:return "Develop this print first."
	s.wall=which
	return ""

static func valid(d:Dictionary)->bool:
	var c:Dictionary=d.career
	if not c.has("survey"):return true
	if not c.homecoming or not c.survey is Dictionary or c.survey.size()!=4:return false
	var s:Dictionary=c.survey
	if not s.get("prints") is int or s.prints<0 or s.prints>LIMIT:return false
	if not s.get("quality") is Array or s.quality.size()!=COUNT or not s.get("wall") is int:return false
	if not s.get("job") is Dictionary or (s.prints==LIMIT and s.job):return false
	if s.prints>Orders.tally(c,4)-3:return false
	var seen:={}
	for i in mini(COUNT,s.prints):seen[field(d.seed_value,i)]=true
	for k in COUNT:
		var rating:Variant=s.quality[k]
		if not rating is int or rating<0 or rating>2 or seen.has(k)!=(rating>0):return false
	if s.prints:
		if not seen.has(s.wall):return false
	elif s.wall!=-1 or not s.job:return false
	if not s.job:return true
	var j:Dictionary=s.job
	if j.size()!=5 or not j.get("shift") is Vector3i or bounded(j.shift)!=j.shift:return false
	for key in ["day","alien","crew","lab"]:
		if not j.get(key) is int or j[key]<0:return false
	var p:=plan(d)
	if j.day<1 or j.day>d.day or j.alien<1 or j.alien>c.done[p.id]:return false
	if j.crew>c.output[p.tier] or j.lab<3 or j.lab>Orders.tally(c,p.tier):return false
	if j.shift!=Vector3i.ZERO and not progress(d).ready:return false
	return true
