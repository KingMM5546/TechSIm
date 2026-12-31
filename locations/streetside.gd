extends "res://locations/joinery.gd"
## Shops occupy the same street frontage as the garage. Side paving sits
## over the verge beyond the courier lanes. All original ground stays intact.
const Block=preload("res://garage/block.gd")
const Pieces=preload("res://garage/pieces.gd")
const LEDGE:=.087
const LIMIT:=3.121
const PAVERS:=["aca58f","bab19d","bbb197","b6ad92"]
const COPPER:="b87239"
const ASH:="978d79"
const BLOCK:="b48b63"
const TEAK:="7b5736"
const SHADOW:="266051"
const DRAIN:="404542"
const WIRE:="574b38"

func build(room):
	var plan:Plan=room.plan
	install(room,"Kerbs "+str(plan.index),_kerbs.bind(plan.works))
	if not plan.works:
		install(room,"Station facing",_facing)
		install(room,"Side lane",_lane)
		# The return window looks onto a residential side street. Continue
		# the existing houses with their original local axes and dimensions.
		var house:=Pieces.attach(room,"Residence",Vector3(12.844,.0,8.527),Block.ROWAN)
		house.rotation.y=-PI*.5
		house.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fence:=Pieces.attach(room,"Hedge",Vector3(4.982,.0,6.273),Block.VERGES)
		fence.rotation.y=.588
		fence.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tree:=Pieces.attach(room,"Birch",Vector3(6.487,.0,6.089),Block.VERGES)
		tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree.scale=Vector3.ONE*.786

func _kerbs(depot:bool):
	for side in SIDES:
		# Crisp limestone borders clear of the grounded NPC trajectories.
		var end:=7.672 if depot else (5.806 if side>0. else 4.639)
		var length:=end-LIMIT
		var n:=ceili(length/.747)
		for i in n:
			var z:=side*(LIMIT+length*(i+.5)/n)
			for j in 4:
				var x:float=-5.917-.839*j
				box(x,.004,z,.836,.166,length/n-.003,PAVERS[(i*3+j)%4],STONE,.003)
		box(-8.938,-.015,(LIMIT+end)*side*.5,.176,.204,length,ASH,STONE,.008)
		box(-7.256,.016,side*(LIMIT-.054),3.498,.136,.106,ASH,STONE,.008)
		for j in 5:
			box(-8.742,.089,side*(LIMIT+.437+j*.047),.162,.004,.032,DRAIN,METAL,.001)
	if depot:return
	for i in 13:
		for j in 2:
			box(-5.132+.731*i,.004,4.611+.795*j,.728,.166,.792,PAVERS[(i+2*j)%4],STONE,.003)

func _lane():
	box(.493,-.094,6.616,12.011,.176,1.758,"938b7d",STONE)
	box(.497,.024,5.887,11.997,.122,.171,"bfb8a7",STONE,.005)
	# A continuous ground plane closes the horizon behind the return.
	box(8.676,-.203,8.257,27.12,.116,16.486,"65724e",INK)
	box(5.921,-.084,9.162,8.117,.124,6.101,"87847c",STONE)
	for x in [-4.291,-3.162]:
		push(x,.089,5.614,PI*.5)
		_pipe_rail()
		pop()
	for k in 3:
		var x:float=-4.74+.389*k
		box(x,.091,5.767,.232,.009,.128,DRAIN,METAL,.004)
		for j in 4:box(x+(j-1.5)*.05,.096,5.771,.014,.002,.088,"202726",INK)
	for k in 3:
		var x:=4.762+k*2.416
		post(x,.0,5.871,.041,1.29,IRON,METAL,10)
		post(x,1.256,5.871,.058,.067,BRONZE,BRASS,14,.043)
	for y in [.361,.933,1.227]:pipe(Vector3(4.762,y,5.871),Vector3(9.595,y,5.871),.021,DEEP,METAL)

func _pipe_rail():
	hose([Vector3(-.334,.0,.0),Vector3(-.334,.646,.0),Vector3(-.28,.713,.0),
		Vector3(.278,.713,.0),Vector3(.334,.646,.0),Vector3(.334,.0,.0)],.026,BOTTLE,METAL,5,9)
	for side in SIDES:
		post(side*.334,0.,0.,.067,.032,DRAIN,METAL,14)
		post(side*.334,.342,0.,.029,.072,BRONZE,BRASS,12)

func _facing():
	# Return of the upstairs flat and reclaimed timber wainscot.
	push(.137,.0,4.318)
	box(0.,1.785,.0,7.421,3.524,.164,BOTTLE,PAINT)
	for i in 6:
		var x:float=(i-2.5)*1.211
		box(x,.578,.109,1.124,.783,.071,JADE,PAINT,.013)
		box(x,.581,.144,.975,.624,.027,DEEP,PAINT,.009)
		box(x,.581,.157,.939,.591,.024,JADE,PAINT,.009)
		box(x,2.016,.099,1.122,1.813,.071,"946e49",OAK,.008)
		box(x,2.016,.142,1.052,1.739,.042,"4f6355",POLISH,.004)
		box(x,2.278,.183,1.08,.067,.064,BOTTLE,PAINT,.005)
		box(x,2.013,.177,.053,1.796,.078,BOTTLE,PAINT,.005)
		box(x-.562,2.023,.152,.102,1.906,.194,JADE,PAINT,.008)
		for u in SIDES:
			beam(Vector3(x+.506*u,2.613,.176),Vector3(x+.288*u,2.885,.176),.096,.074,BOTTLE,PAINT,.006)
	for y in [.189,1.0,2.978,3.294]:
		box(0.,y,.131,7.515,.117,.252,JADE,PAINT,.009)
		box(0.,y+.037,.255,7.528,.021,.038,BRONZE,BRASS,.006)
	for u in SIDES:
		post(3.629*u,.086,.237,.051,3.344,COPPER,BRASS,18)
		for i in 3:ring(3.629*u,.286+i*1.317,.237,.068,.019,.061,RAIL4,METAL,18)
	for i in 4:
		var cx:float=(i-1.5)*1.872
		box(cx,4.769,-.014,1.355,1.714,.133,DEEP,PAINT,.005)
		box(cx,4.79,.063,1.239,1.611,.025,"72594a" if i!=2 else "a67445",POLISH,.004)
		box(cx,4.771,.088,1.274,.071,.101,JADE,PAINT)
		box(cx,4.775,.088,.062,1.634,.098,JADE,PAINT)
		box(cx,3.928,.147,1.412,.083,.241,BOTTLE,PAINT,.007)
	pop()
	# Bay mouldings and a copper drain at the corner.
	box(-4.523,.982,4.231,2.006,.094,.193,BOTTLE,PAINT,.009)
	box(-4.523,3.053,4.229,2.026,.124,.168,JADE,PAINT,.008)
	for u in SIDES:
		box(-4.523+.92*u,1.778,4.242,.133,3.441,.192,JADE,PAINT,.008)
		box(-4.523+.92*u,1.77,4.341,.023,3.419,.022,BRONZE,BRASS)
	for i in 2:
		var x:= -4.523+(i-.5)*.847
		box(x,.542,4.221,.755,.672,.056,DEEP,PAINT,.007)
		box(x,.542,4.246,.691,.614,.043,JADE,PAINT,.006)
	# Two warm wall sconces with scalloped brass shades by the counter.
	for side in SIDES:
		push(-5.583,.0,side*3.456,-PI*.5)
		post(.0,1.909,.037,.027,.517,COPPER,BRASS)
		hose([Vector3(.0,2.119,.021),Vector3(.0,2.447,.077),Vector3(.0,2.527,.282),
			Vector3(.0,2.438,.424),Vector3(.0,2.31,.434)],.026,WIRE,METAL,5)
		lathe(.0,2.091,.434,[Vector2(.038,.0),Vector2(.078,.049),Vector2(.074,.159),Vector2(.034,.194)],"ffdc84",LIGHT,18)
		lathe(.0,2.24,.434,[Vector2(.167,.0),Vector2(.161,.018),Vector2(.073,.092),Vector2(.061,.116)],JADE,PAINT,22)
		ring(.0,2.236,.434,.173,.012,.015,GOLD,BRASS,22)
		post(.0,2.086,.434,.057,.025,BRONZE,BRASS,16)
		pop()

const RAIL4:="646555"
