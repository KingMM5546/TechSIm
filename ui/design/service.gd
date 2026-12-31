extends RefCounted
## Temporary physical state of the studio test rig. The commission owns the
## six part choices and measurements. Moving a part changes neither. The
## enclosure is the workpiece, exchanged only when all its bays are clear.
const CPU:=0
const BOARD:=1
const RAM:=2
const CASE:=3
const PSU:=4
const COOLER:=5
const BAYS:=[COOLER,CPU,RAM,PSU,BOARD]
const DEPENDS:={COOLER:[CPU], CPU:[BOARD], RAM:[BOARD], PSU:[BOARD]}
const LABEL:=["CPU","mainboard","memory","case","power supply","cooler"]
var out:Array=[]

func exposed(i:int)->bool:
	return i in range(6) and (i!=CPU or COOLER in out or CPU in out)

func blocked(i:int)->int:
	if i in out:
		for parent in DEPENDS.get(i,[]):
			if parent in out:return parent
	else:
		for child in BAYS:
			if child in out:continue
			if i==CASE or i in DEPENDS.get(child,[]):return child
	return -1

func action_for(i:int)->int:
	# One visible next action is enough even if multiple parts cross
	# the selected seat. Any other independent seat still works.
	while i>=0:
		var next:=blocked(i)
		if next<0:return -1 if i==CASE else i
		i=next
	return -1

func refit()->int:
	return action_for(out.back()) if out else -1

func verb(i:int)->String:
	if i<0:return ""
	return ("Refit " if i in out else "Lift ")+LABEL[i]

func move(i:int)->bool:
	if i not in BAYS or blocked(i)>=0:return false
	if i in out:out.erase(i)
	else:out.append(i)
	return true

func ready_to_change(i:int)->bool:
	return out.size()==BAYS.size() if i==CASE else i in out
