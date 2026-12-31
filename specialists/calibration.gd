extends RefCounted
## Portable puzzle mechanics. No animations, input focus, time or payout here.
## One compact int encodes the installed calibration of each module. Reuse the
## actual mechanism during practice and acceptance, including cross-coupling.
const Kit=preload("res://specialists/instruments.gd")
const TITLES:={
	"drive":"Servo trim", "ribbon":"Flex alignment", "clean":"Contact polish",
	"bridge":"Bond relay", "orbit":"Tidal rings", "weave":"Light path", "chorus":"Phase choir"
}
const WEAVE:=[
	[2,0,5,3,1,6,4],[4,1,5,2,6,3,0],[1,4,0,3,6,2,5],[3,5,0,2,4,6,1],
	[6,1,3,5,0,2,4],[2,6,3,0,4,1,5],[0,3,6,2,5,1,4],[4,2,0,5,3,1,6]
]
const BRIDGE:=[
	[0,1,4,3,2],[0,3,1,2,4],[2,1,0,4,3],[2,3,4,1,0],
	[4,3,0,1,2],[3,4,1,2,0],[1,0,3,4,2],[1,2,3,4,0]
]

static func sequence(s:Dictionary,p:int)->Array:
	var pick:=Kit.draw(s.id,s.roll,85+p,8)
	return (WEAVE[pick] if Kit.repair(s.id,p)=="weave" else BRIDGE[pick]).duplicate()

static func radix(tool:String)->int:
	return 4 if tool=="chorus" else 6

static func digit(code:int,channel:int,base:=6)->int:
	return int(float(code)/float([1,base,base*base][channel]))%base

static func write(code:int,channel:int,v:int,base:=6)->int:
	return code+(v-digit(code,channel,base))*int([1,base,base*base][channel])

static func shift(code:int,channel:int,step:int,base:int)->int:
	return write(code,channel,posmod(digit(code,channel,base)+step,base),base)

static func target(s:Dictionary,p:int)->int:
	var tool:=Kit.repair(s.id,p)
	match tool:
		"drive":return 2+Kit.draw(s.id,s.roll,68+p,9)
		"clean":return 7
		"bridge":return 5
		"weave":return 7
	var base:=radix(tool)
	var goal:=0
	for channel in 3:
		goal=write(goal,channel,1+Kit.draw(s.id,s.roll,71+4*p+channel,base-1),base)
	return goal

static func ceiling(tool:String)->int:
	match tool:
		"drive":return 11
		"bridge":return 5
		"weave","clean":return 7
		"chorus":return 63
	return 215

static func move(s:Dictionary,p:int,handle:int,value:int)->String:
	var tool:=Kit.repair(s.id,p)
	var code:int=s.work[p]
	if handle<0 or handle>=3:return "Touch a control on the lifted part."
	if value<0 or value>=12:return "Stay inside the scale."
	match tool:
		"drive":
			if handle!=0:return "Turn the brass adjuster."
			code=value
		"ribbon":
			if value>=6:return "Choose a detent on the flex guide."
			code=write(code,handle,value)
		"clean":
			if value!=1:return "Sweep across the whole strip."
			code|=1<<handle
		"bridge","weave":
			if handle!=0:return "Work from the first point on the trace."
			var path:=sequence(s,p)
			if code>=path.size():return "The trace is complete. Check the joint."
			if value>=path.size():return "Choose a point on the trace."
			if value==path[code]:
				code+=1
			elif code>0 and value==path[code-1]:
				return "Move along to the next point."
			else:
				code=0
				s.slips|=1<<p
		"orbit","chorus":
			# The first wheel pulls the next, the second pulls the last.
			# An upper triangular drive leaves every configuration reachable.
			var base:=radix(tool)
			if value>=base:return "Choose a detent on the ring."
			var step:=value-digit(code,handle,base)
			code=write(code,handle,value,base)
			if handle<2:code=shift(code,handle+1,-step if tool=="orbit" else step,base)
		_:return "No tool fits that part."
	s.work[p]=code
	return ""

