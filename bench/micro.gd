extends RefCounted
## L1 training fixture. Heat, drive and wear are invented game units.
## State consists only of values that belong to this physical ticket.
## An unfinished gesture never changes this state.
const BARE:=0
const ORIGINAL:=1
const COLD:=2
const SOUND:=3
const BRIDGE:=4
const LIMIT:=1000000
const EARTH:="earth"
const STRAP:="strap"
const CLAMP:="fixture"
const SETUP:=[EARTH,STRAP,CLAMP]

static func fresh()->Dictionary:
	return {"earth":false,"strap":false,"fixture":false,"link":"original",
		"joints":[ORIGINAL,ORIGINAL],"flux":[false,false],"wear":[0,0],
		"burns":[0,0],"fatigue":[0,0],"damage":0,"verified":false}

static func grounded(m:Dictionary)->bool:
	return m.earth and m.strap and m.fixture

static func joined(m:Dictionary)->bool:
	return m.link=="new" and m.joints==[SOUND,SOUND]

static func complete(m:Dictionary)->bool:
	return m.get("verified",false)==true and joined(m)

static func valid(m:Variant)->bool:
	if not m is Dictionary or m.size()!=fresh().size() or not m.has_all(fresh().keys()):return false
	for id in ["earth","strap","fixture","verified"]:
		if not m[id] is bool:return false
	if not m.link is String or m.link not in ["original","empty","new"]:return false
	if not m.damage is int or m.damage<0 or m.damage>LIMIT*4:return false
	for field in ["joints","flux","wear","burns","fatigue"]:
		if not m[field] is Array or m[field].size()!=2:return false
	for i in 2:
		for field in ["joints","wear","burns","fatigue"]:
			if not m[field][i] is int or m[field][i]<0 or m[field][i]>LIMIT:return false
		if not m.flux[i] is bool:return false
		if m.burns[i]+m.fatigue[i]>m.wear[i]:return false
		if m.fatigue[i]>maxi(0,floori((m.wear[i]-3.)*.5)):return false
		if m.joints[i]==ORIGINAL and m.wear[i]!=0:return false
		if m.wear[i]<LIMIT and int(m.joints[i]==BARE)!=m.wear[i]%2:return false
		if m.flux[i] and (m.link!="new" or m.joints[i]!=BARE):return false
		match m.link:
			"original":
				if m.joints[i] not in [BARE,ORIGINAL]:return false
			"empty":
				if m.joints[i]!=BARE:return false
			"new":
				if m.joints[i] not in [BARE,COLD,SOUND,BRIDGE]:return false
		if m.joints[i]!=ORIGINAL and m.wear[i]<1:return false
		if m.joints[i] in [COLD,SOUND,BRIDGE] and m.wear[i]<2:return false
	if m.verified and not joined(m):return false
	return m.damage==m.burns[0]+m.burns[1]+m.fatigue[0]+m.fatigue[1]

static func toggle(m:Dictionary,id:String)->bool:
	if id not in SETUP:return false
	m[id]=not m[id]
	return true

static func loose(m:Dictionary)->bool:
	return m.joints==[BARE,BARE]

static func transfer(m:Dictionary,source:String,target:String)->bool:
	if not grounded(m) or not loose(m):return false
	if source=="board" and target=="tray" and m.link!="empty":m.link="empty"
	elif source=="tray" and target=="board" and m.link=="empty":m.link="new"
	else:return false
	m.verified=false
	m.flux=[false,false]
	return true

static func flux(m:Dictionary,pad:int)->bool:
	if not grounded(m) or pad not in [0,1] or m.link!="new" or m.joints[pad]!=BARE or m.flux[pad]:return false
	m.flux[pad]=true
	m.verified=false
	return true

static func window(cozy:bool)->Vector2i:
	return Vector2i(45,85) if cozy else Vector2i(57,76)

static func heat(pad:int,drive:int,dwell:float)->float:
	if pad not in [0,1] or drive not in range(1,10) or not is_finite(dwell):return 0.
	var speed:=14.*drive/(1. if pad==0 else 1.28)
	return clampf(dwell*speed,0.,100.)

static func accepts(m:Dictionary,tool:String,pad:int)->bool:
	if not grounded(m) or pad not in [0,1] or m.link=="empty":return false
	if tool=="wick":return m.joints[pad]!=BARE
	if tool=="solder":return m.link=="new" and m.joints[pad]==BARE
	return false

static func finish_heat(m:Dictionary,tool:String,pad:int,energy:float,cozy:bool)->String:
	if not accepts(m,tool,pad) or not is_finite(energy) or energy<0.:return "blocked"
	var goal:=window(cozy)
	if energy<24. or (tool=="wick" and energy<goal.x):return "early"
	var scorched:=energy>=(99. if cozy else 94.)
	var result:="cleared"
	if tool=="solder":
		if energy>goal.y:
			m.joints[pad]=BRIDGE
			result="bridge"
		elif energy<goal.x or not m.flux[pad]:
			m.joints[pad]=COLD
			result="cold"
		else:
			m.joints[pad]=SOUND
			result="flow"
	else:m.joints[pad]=BARE
	m.verified=false
	m.flux[pad]=false
	var wear:int=m.wear[pad]
	if wear<LIMIT:
		m.wear[pad]+=1
		if scorched:
			m.burns[pad]+=1
			m.damage+=1
		elif wear>=(6 if cozy else 4) and wear%2==0:
			m.fatigue[pad]+=1
			m.damage+=1
	return "scorch" if scorched else result

static func measure(m:Dictionary)->String:
	if m.link!="new" or BARE in m.joints:return "open"
	if BRIDGE in m.joints:return "short"
	if COLD in m.joints:return "intermittent"
	return "pass"

static func verify(m:Dictionary)->String:
	if not grounded(m):return "blocked"
	var result:=measure(m)
	m.verified=result=="pass"
	return result

