extends "res://locations/stock.gd"
## A small brass-backed route card. The three stops are engraved, and a
## movable pin identifies the current address in the same order as travel.
const Plan=preload("res://locations/plan.gd")
const HOME:=Vector3(4.169,1.879,-4.311)
const HOME_XZ:=Vector2(HOME.x,HOME.z)

func hang(parent:Node3D,index:int,at:=HOME,yaw:=0.)->MeshInstance3D:
	return install(parent,"Service route "+str(index),_card.bind(index),at,yaw)

func _card(index:int):
	box(0.,0.,-.045,.716,.756,.089,"dcb897",OAK,.009)
	box(0.,0.,-.004,.692,.736,.038,BRONZE,BRASS,.01)
	box(0.,0.,.014,.679,.719,.018,BOTTLE,PAINT,.006)
	box(0.,-.036,.026,.605,.465,.016,"f7ead0",CLOTH,.003)
	stamp(0.,.276,.031,"LOCATIONS",.088,MILK)
	stamp(0.,-.304,.031,"PINE   /   TRAM  LINE",.032,"f2cb8b")
	box(-.223,-.036,.035,.009,.284,.004,JADE,INK)
	for i in 3:
		var y:=.107-i*.143
		push(-.223,y,.036,0.,PI*.5)
		post(0.,0.,0.,.026,.008,DEEP,PAINT,18)
		post(0.,.008,0.,.013,.007,"e0bf66",BRASS,16)
		if index==i:
			post(0.,.012,0.,.036,.009,IRON,PAINT,24)
			post(0.,.021,0.,.027,.013,TEAL,LIGHT,24,.021)
		pop()
		stamp(.042,y+.001,.041,Plan.NAMES[i].to_upper(),.051,"183a31")
	for side in SIDES:
		for v in SIDES:rivet(side*.318,v*.331,.024,.012,GOLD)
		box(side*.118,.185,.039,.057,.054,.026,GOLD,BRASS,.006)
		box(side*.118,.171,.054,.042,.007,.004,BRONZE,BRASS)
