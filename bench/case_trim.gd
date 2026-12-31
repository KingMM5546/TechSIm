extends "res://bench/neighborhood/detail.gd"
## The stamped or silk-screened details stay on the same panel when lifted.
## Local dimensions follow the three original near-field meshes in gear.py.
func fit(panel:Node3D,kind:String) -> void:
	part(panel,"PanelTrim_"+kind,_draw.bind(kind))

func _draw(kind:String) -> void:
	match kind:
		"console":_arc()
		"pc":_grove()
		"tv":_lumen()

func _arc() -> void:
	# Rolled grating edge and a single turned highlight inside the large rim.
	band(-6.206,-.271,7.424,.109,"484745",6.371,.049,METAL,112)
	band(-6.206,-.271,7.352,.028,"cbc1a5",6.407,.022,METAL,112)
	band(-6.206,-.271,7.182,.066,"15181b",6.417,.026,SOFT,112)
	for a in [0.,PI,PI*.5,-PI*.5]:
		push(-6.206,-.271,6.417,a)
		slab(0.,7.394,.288,.074,"bbb29f",0.,.014,.012,METAL)
		pop()
	# Satin adhesive, fine type and a batch mark, away from the screw labels.
	var x:=7.302
	var z:=-4.38
	slab(x,z,7.11,2.708,"373735",6.34,.029,.206,SOFT)
	bezel(x,z,6.884,2.495,.144,.022,6.368,.012,"746d61",INK)
	mark(x-1.832,z-.683,6.387,"A R C     /    S 2",.388,"fff1d0")
	mark(x+1.89,z-.683,6.387,"MODEL   02",.271,"dbcbaa")
	lot_bars(x,z,5.921,.644,6.384,"eee8d5",201432)
	mark(x,z+.731,6.392,"S2   •   0 2 6 0 8 2    /    REV   B",.229,"e2d9c4")
	for side in [-1.,1.]:
		# Two shallow pads keep the enamel clear of the table when inverted.
		slab(7.6,9.94*side,5.708,.412,"928673",6.339,.045,.2,RESIN)
		slab(7.6,9.94*side,5.564,.308,"494740",6.371,.061,.15,SOFT)

func _grove() -> void:
	# Raised lips of the punched louvres. The opaque centre comes from
	# the original panel. Keep both edges open so that it still reads dark.
	for i in 19:
		var x:=(i-9)*1.206
		for j in 4:
			var z:=-.544+(j-1.5)*6.116
			slab(x-.193,z,.06,5.097,"555658",21.092,.04,.027,METAL)
			slab(x+.191,z,.051,5.094,"292a2c",21.093,.026,.024,METAL)
			slab(x-.113,z,.041,4.921,"363534",21.108,.008,0.,INK)
			for k in [-1.,1.]:
				slab(x,z+k*2.658,.18,.048,"494b4f",21.089,.024,0.,METAL)
	bezel(0.,-.544,25.48,28.238,.85,.056,21.088,.026,"51565a")
	# The lower rail belongs to the lid, directly above the four rubber feet.
	slab(0.,12.472,9.184,1.521,"1d2123",21.093,.023,.17,SOFT)
	slab(-4.264,12.472,.074,.946,"d6a06a",21.115,.01,0.,INK)
	mark(-2.193,12.415,21.143,"G R O V E",.527,"e6e4d5")
	mark(.166,12.385,21.143,"C1",.456,"e4ac6a")
	lot_bars(2.609,12.34,3.06,.572,21.129,"c7d2cd",176392)
	mark(2.617,12.929,21.146,"C1   3 7 8 8   C",.19,"cdcabc")
	for side in [-1.,1.]:
		slab(6.739*side,12.456,2.235,.16,"1b1e22",21.094,.041,.075,SOFT)
		for n in 6:
			slab((5.995+.294*n)*side,12.456,.08,.135,"77756b",21.135,.013,.016,METAL)

func _lumen() -> void:
	# Skeletal folding foot, raised finger grip and split barrel pivot.
	bezel(0.,9.566,15.448,7.438,.352,.112,4.605,.044,"575757")
	slab(0.,9.606,12.343,4.471,"24272a",4.608,.04,.561,SOFT)
	bezel(0.,9.606,12.264,4.395,.56,.077,4.642,.041,"4e5153",RESIN)
	mark(0.,9.602,4.684,"L   U   M   E   N",.741,"797d7a")
	for s in [-1.,1.]:
		for i in 2:
			push(s*(3.649+i*2.764),5.886,4.48,0.,0.,PI*.5)
			disk(0.,0.,.354,"6b7074",-.146,.292,METAL,24)
			pop()
		slab(s*5.496,12.697,3.446,.54,"16191c",4.613,.065,.203,SOFT)
		for j in 8:
			slab(s*(4.218+.362*j),12.697,.093,.352,"333539",4.671,.027,.04,SOFT)
	for i in 4:
		var x:=9.38+i*2.913
		mark(x,-.821,4.167,["HDMI 1","HDMI 2","USB","12 V"][i],.362,"dad6c9")
		slab(x,-.305,.064,.292,"bbbdb8",4.146,.017,0.,INK)
	bezel(13.751,.052,11.642,4.415,.483,.086,4.141,.067,"494a4c",RESIN)
	slab(18.113,1.576,.731,.065,"d7a571",4.143,.019,0.,INK)
	# Stamp the accessory code alongside the existing 12 V power marking.
	lot_bars(-13.51,3.943,8.071,.507,4.191,"bab6ac",224847)
	mark(-13.51,2.183,4.195,"S E R I E S    02      /      T 2 2   –   1 0 9 7 5",.21,"b3afa1")
	for k in [-1.,1.]:
		bezel(k*12.558,-7.13,15.267,3.546,.518,.088,4.139,.057,"404145",RESIN)
		for j in 28:
			slab(k*(5.61+j*.515)-.138,-7.13,.048,2.475,"565858",4.14,.046,.021,METAL)

