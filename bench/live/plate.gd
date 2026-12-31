extends "res://bench/neighborhood/board_layout.gd"
## Service viewer carrier. The framed assembly is an actual specimen; this
## substrate only fills the border that would lie outside the lens aperture.
func carrier(p:Node3D,index:int) -> void:
	part(p,"SectionStencil_"+str(index),_base.bind(index))

func _base(index:int):
	slab(0.,0.,11.84,7.694,"ab8856",-.348,.172,.186,LAMINATE)
	slab(0.,0.,11.84,7.713,"1a4b3b",-.227,.22,.193,LAMINATE)
	_foil=Color("477364")
	_groove=Color("103924")
	for side in [-1.,1.]:
		for z in [-2.652,2.662]:
			var x:=5.09*float(side)
			band(x,z,.382,.023,"c0ce98",.006,.009,INK)
			band(x,z,.329,.127,"dbac64",-.005,.043,METAL,26)
			disk(x,z,.213,"162324",-.009,.038,SOFT,24)
		if index==2:
			_fence(5.267*side,0.,13,true,.295)
		else:
			_bus(5.076*side,1.975,5.076*side,-1.952,4,3,.168)
	for i in 2:
		_smd(0.,-2.997+i*.622,6,false,.813,i)
	if index==0:
		_bus(-2.342,-2.616,-1.593,-2.057,2,3)
		_bus(2.342,-2.616,1.593,-2.057,2,3)
		_fence(0.,2.317,25,false,.347)
	elif index==1:
		_bus(-4.183,-1.908,-3.007,-1.127,2,3)
		_bus(4.147,-1.918,2.972,-1.149,3,3)
		_corners(0.,1.471,4.481,1.88,.229)
		for s in [-1.,1.]:
			_bus(s*2.278,1.433,s*4.406,1.856,2,3,.191,.092)
			_swatch(s*1.67,1.425,.797,1.671,.011,"c3a868",METAL)
		_fence(.0,2.633,21)
	else:
		for s in [-1.,1.]:
			_bus(s*4.776,2.98,s*1.283,2.98,2,3)
			_fence(.58*s,2.919,3)

