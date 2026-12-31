extends RefCounted
## Simulated bench standards. Every scale and instrument belongs to the story.
## Records tie the actual stimulus, readout, pass band and labelling together.
## 0 department, 1 label, 2 customer note, 3 stimulus, 4 settings, 5 units,
## 6 healthy outputs, 7 units, 8 modules, 9 repair tooling, 10 signal dependencies.
const DATA:={
	"loop":[1,"Velvet Loop deck",
		"I cue up a set and the whole thing drags. Even with a fresh reel.",
		"Turn the speed wheel and watch the reels.",
		[3,5,7],"ips",[30,50,70],"rpm",
		["Capstan","Servo","Pulse head"],["drive","ribbon","bridge"],[3,5,6]],
	"glow":[1,"Glow Arc light",
		"The sign looks right in the shop window. On stage a colour drops out.",
		"Press the three colour keys and compare the light.",
		[1,2,3],"RGB",[86,92,78],"lx",
		["Emitter","Diffuser","Ballast"],["bridge","clean","drive"],[3,6,5]],
	"vista":[1,"Vista Pocket viewer",
		"On the box they promised bright pictures. Half my slides look like dusk.",
		"Slide a frame into the gate and compare its projection.",
		[1,2,3],"frame",[36,64,80],"lm",
		["Focus rail","Shutter","Light pipe"],["ribbon","drive","clean"],[5,6,3]],
	"gust":[2,"Gust field vane",
		"The retired weather mast logged a breeze during a gale. Please check the cups.",
		"Move the air gate and compare cup speed with the reference.",
		[2,4,6],"gate",[48,96,144],"rpm",
		["Bearing","Pick-up","Counter"],["clean","ribbon","bridge"],[6,3,4]],
	"level":[2,"Ridge inclinometer",
		"We set out a hillside walk and the slopes barely moved the needle.",
		"Tilt the cradle onto its stops and compare the pointer.",
		[10,25,40],"°",[10,25,40],"°",
		["Gimbal","Scale","Damping"],["ribbon","bridge","drive"],[5,2,6]],
	"pen":[2,"Sleet barograph",
		"The paper chart went almost flat through last week's storm.",
		"Compress the bellows and compare the pen's travel.",
		[1,2,3],"stroke",[12,24,36],"mm",
		["Bellows","Linkage","Stylus"],["clean","drive","ribbon"],[2,5,3]],
	"iris":[3,"Iris star camera",
		"Bright stars look faint on the alignment stand. Could you check our return?",
		"Turn the iris stop and compare the star field.",
		[4,8,12],"mm",[18,72,162],"counts",
		["Baffle","Sensor","Preamp"],["clean","bridge","drive"],[1,6,4]],
	"halo":[3,"Halo sample wheel",
		"Sample codes and the windows under the scanner stopped lining up.",
		"Index the sample ring and compare the witness marks.",
		[60,120,180],"°",[60,120,180],"°",
		["Indexer","Coupler","Encoder"],["drive","ribbon","clean"],[3,2,4]],
	"sun":[3,"Solstice wing",
		"The training satellite's arrays are making less power under the test sun.",
		"Unfold the panel to its stops and compare the output.",
		[30,60,90],"°",[45,78,90],"mA",
		["Bias rail","Wing bus","Junction"],["drive","bridge","ribbon"],[6,1,2]],
	"whorl":[4,"Whorl",
		"The rings turn when the moon rises. Some shadows land short.",
		"Turn the pearl ring to cast its shadow on a moon.",
		[1,2,3],"moon",[3,5,7],"arcs",
		["Shell","Tide","Eye"],["orbit","weave","chorus"],[3,4,2]],
	"reef":[4,"Singing reef",
		"A shell from the crater. Someone heard three voices once. It's quieter now.",
		"Wake the three spires and count the answering lights.",
		[1,2,3],"spire",[4,6,8],"lights",
		["Seed","Chorus","Funnel"],["weave","chorus","orbit"],[1,4,6]],
	"atlas":[4,"Moving atlas",
		"The points move like stars. The copy on the chamber wall shows more of them.",
		"Drag the wandering star to a gate and compare the sky.",
		[1,2,3],"gate",[5,7,9],"stars",
		["Meridian","Crown","Path"],["chorus","orbit","weave"],[2,5,1]],
	"beacon":[4,"Pine beacon",
		"All three chambers wake together. The other end of the line is waiting.",
		"Align the returning glints with the three horizons.",
		[1,2,3],"horizon",[3,6,9],"stars",
		["Whorl","Reef","Atlas"],["orbit","weave","chorus"],[3,4,2]]
}
const ORDER:=[
	[],["loop","glow","vista"],["gust","level","pen"],
	["iris","halo","sun"],["whorl","reef","atlas"]
]
const TOOLS:=["","Spectral reader","Thermal camera","Dark-field scope","Interference scope"]
const CODES:=["A","B","C"]
const QUANTITIES:=["","Peak","Rise","Scatter","Phase"]
const OBS_UNITS:=["","nm","°C","pt","°"]
const BANDS:=[0,6,3,4,9]
const LIMIT:=2000000000

static func allowed(id:String,roll:int)->bool:
	return DATA.has(id) and roll>=1 and roll<=LIMIT

static func tier(id:String)->int:
	return DATA[id][0] if DATA.has(id) else 0

static func module(id:String,p:int)->String:
	return DATA[id][8][p]

static func repair(id:String,p:int)->String:
	return DATA[id][9][p]

static func input(id:String,p:int)->int:
	return DATA[id][4][p]

static func mark(id:String,p:int)->String:
	match id:
		"glow":return ["Red","Green","Blue"][p]
		"vista","pen","gust","whorl","reef","atlas","beacon":
			return DATA[id][5].capitalize()+" "+str(input(id,p))
		"level","halo","sun":return str(input(id,p))+"°"
	return "%d %s"%[input(id,p),DATA[id][5]]

static func unit(id:String)->String:
	return DATA[id][7]

static func display_unit(id:String,n:int)->String:
	var u:=unit(id)
	if absi(n)==1 and u in ["counts","arcs","lights","stars"]:return u.trim_suffix("s")
	return u

static func standard(id:String,p:int)->int:
	return DATA[id][6][p]

static func path(id:String,p:int)->int:
	return DATA[id][10][p]

static func codes(bits:int)->String:
	var ids:=PackedStringArray()
	for n in 3:
		if bits & (1<<n):ids.append(CODES[n])
	return " + ".join(ids)

static func count(bits:int)->int:
	var total:=0
	while bits>0:
		total+=bits&1
		bits>>=1
	return total

# A repeatable mixer for cosmetic and case variation. Inputs positive and
# bounded, no ambient random stream shared with the rest of the campaign.
static func draw(id:String,roll:int,salt:int,length:int)->int:
	var seed_value:=(roll+id.unicode_at(0)*137+id.unicode_at(id.length()-1)*127+salt*1543)%2147483647
	var x:=(seed_value*16807)%2147483647
	x=((x^((x>>7)&65535))*48271)%2147483647
	return ((x>>5)^(x>>11)^x)%length

static func pool(id:String)->Array:
	if id=="beacon":return [7]
	match tier(id):
		1:return [1,2,4]
		2:return [1,2,4,3,5,6]
		3:return [3,5,6]
		4:return [3,5,6]
	return []

static func faults(id:String,roll:int)->int:
	var deck:=pool(id)
	return deck[draw(id,roll,3,deck.size())]

static func failing(id:String,mask:int)->int:
	var hits:=0
	for p in 3:
		if (path(id,p)&mask)!=0:hits|=1<<p
	return hits

static func response(id:String,roll:int,p:int,mask:int)->int:
	var nominal:=standard(id,p)
	var load_failure:=path(id,p)&mask
	if load_failure==0:return nominal
	# A shared path still carries the second loss when one stage has been
	# restored. Refit halfway to see the gain without earning final credit.
	var stages:=count(load_failure)
	if tier(id)==4:
		var missing:=stages if count(path(id,p))>1 else 1+draw(id,roll,20+p,2)
		return maxi(1,nominal-missing)
	var gain:=.54+.04*draw(id,roll,20+p,6)
	return maxi(1,roundi(nominal*pow(gain,stages)))

# Use individual local references on the hardware. An amber (measured)
# and a mint (reference) mark are always accompanied by absolute numbers.
static func standard_scan(id:String,roll:int,p:int)->int:
	var jitter:=draw(id,roll,20+p,5)-2
	match tier(id):
		1:return [635,532,448][p]+3*jitter
		2:return [18,26,22][p]+jitter
		3:return [8,11,13][p]+jitter
	return [40,80,120][p]+5*jitter

static func reading(id:String,roll:int,p:int,mask:int)->int:
	var value:=standard_scan(id,roll,p)
	var drift:=draw(id,roll,48+p,5)-2
	if not (mask&(1<<p)):return value+drift
	return value+drift+([0,-34,19,31,90][tier(id)])

static func pole(id:String,roll:int,p:int)->int:
	# Calibration notch in 0..8. Set against a reference on the instrument.
	return 1+draw(id,roll,57+p,7)

