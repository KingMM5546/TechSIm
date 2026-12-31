extends "res://bench/neighborhood/mold.gd"
## Bench-only fittings. All dimensions are cm. Mold caches immutable surfaces
## across redraws. Hit volumes, stock labels, and movable parts stay with the
## bench and never enter this cache.
const OAK:="9f5a2d"
const ENAMEL:="183e35"

# A continuous swept cross-section, with a soft reflection at the roll
# and a darker shoulder where the metal turns down to meet the pan.
func _roll(x:float,z:float,w:float,d:float,y:float):
	var b:=_bucket(METAL)
	var start:=b.points.size()
	var profile:=[
		Vector3(.395,-.213,.0),Vector3(.471,-.109,.0),
		Vector3(.494,-.042,.26),Vector3(.487,-.011,.93),
		Vector3(.462,0.,PI*.5),Vector3(.422,-.001,1.76),
		Vector3(.39,-.02,2.59),Vector3(.355,-.091,2.84),
		Vector3(.316,-.125,2.12),Vector3(.28,-.129,1.61)
	]
	var tints:=[.39,.88,.95,1.,1.,.88,.67,.33,.44,.56]
	_rim(b,Vector3(x,y,z),Vector2(w,d)*.5-Vector2.ONE*.494,6,profile,Color("f0e8db"),false)
	var width:=int((b.points.size()-start)/float(profile.size()))
	for ring in profile.size():
		var tint:Color=Color("f0e8db").darkened(1.-float(tints[ring]))
		for j in width:b.colors[start+width*ring+j]=tint

func _pin(x:float,z:float,y:float,r:float,angle:float):
	disk(x,z,r,"97612d",y,.029,METAL,12)
	disk(x,z,r*.8,"e7ba77",y+.022,.021,METAL,12)
	var v:=Vector2.from_angle(angle)*r*.59
	line(x-v.x,z-v.y,x+v.x,z+v.y,r*.27,"362415",y+.044,.006,METAL)

# Four numbered cups on a narrow steel spine. The live pitch and length
# stamps sit on the enamel tabs. The selection ring clears the retaining lip.
func fasteners(parent:Node3D):
	part(parent,"Screw rail",_cups)

func _cups():
	slab(0.,0.,3.988,16.008,"121d1b",-.156,.133,.444,SOFT)
	slab(0.,0.,3.956,15.976,ENAMEL,-.057,.204,.428,RESIN)
	slab(0.,0.,3.87,15.887,"9c7542",.108,.052,.392,METAL)
	for i in 4:
		var z:=(i-1.5)*3.876
		slab(0.,z,3.646,3.71,"665345",.137,.093,.458,METAL)
		_roll(0.,z,3.756,3.796,.372)
		slab(0.,z,3.363,3.392,"beb09b",.219,.051,.299,METAL)
		slab(-.825,z-1.061,1.491,.868,"b28142",.261,.047,.14,METAL)
		slab(-.825,z-1.061,1.412,.779,ENAMEL,.306,.043,.105,RESIN)
		# Small die-stamped bay number, separate from the thread code.
		var segments:int=[6,91,79,102][i]
		for j in 7:
			if not (segments & (1<<j)):continue
			var p:Vector2=[Vector2(0,-1),Vector2(1,-.5),Vector2(1,.5),Vector2(0,1),Vector2(-1,.5),Vector2(-1,-.5),Vector2.ZERO][j]
			var width:=.233 if not p.x else .052
			var depth:=.227 if p.x else .052
			slab(1.073+p.x*.119,z-1.071+p.y*.212,width,depth,"584737",.273,.006,0.,METAL)

func carrier(parent:Node3D,kind:String,half_width:float,depth:float,large:bool):
	part(parent,"Panel return "+kind,_stand.bind(half_width,depth,large))

func _stand(half_width:float,depth:float,large:bool):
	var w:=2.*half_width
	var floor_y:=.24 if large else .182
	var rail:=3.743 if large else half_width-.378
	var height:=.76 if large else .371
	var width:=.63 if large else .48
	var channel:=2.*rail-width
	slab(0.,0.,w,depth,"17201d",-floor_y,floor_y*.62,.482,SOFT)
	slab(0.,0.,w-.046,depth-.042,OAK,-floor_y*.525,floor_y*1.11,.453,RESIN)
	slab(0.,0.,w-.116,depth-.103,"c59959",floor_y*.495,floor_y*.203,.424,METAL)
	slab(0.,0.,w-.204,depth-.187,ENAMEL,floor_y*.615,floor_y*.277,.391,RESIN)
	slab(0.,0.,channel-.064,depth-.454,"25221f",floor_y*.771,floor_y*.227,.211,SOFT)
	slab(0.,0.,channel-.174,depth-.603,"3b3733",floor_y*.908,floor_y*.106,.162,SOFT)
	# End ferrules wrap the rounded oak runners. Rubber strips face inwards.
	for side:float in [-1.,1.]:
		var rx:=side*rail
		slab(rx,0.,width,depth-.417,OAK,floor_y*.55,height+floor_y*.45,.212,RESIN)
		slab(rx+side*.018,0.,width*.79,depth-1.379,"ca9054",floor_y+height-.055,.066,.137,RESIN)
		slab(rx-side*width*.38,0.,width*.31,depth-1.016,"242823",floor_y*.855,height+.046,.071,SOFT)
		for end:float in [-1.,1.]:
			var z:=end*(depth*.5-.539)
			slab(rx,z,width+.062,.681,"ce9854",floor_y*.63,height+floor_y*.37+.028,.156,METAL)
			_pin(rx,z,floor_y+height+.026,.14 if large else .112,side*.851+end*.11)
		# Shallow friction ribs molded into the lining at each end.
		for j in 3:
			var z:=side*(depth*.5-.59-j*.184)
			slab(0.,z,channel-.553,.073,"514c44",floor_y,.024,.036,SOFT)

# Pressed, capped laths lock into the drilled carriage on the existing
# half-pitch. Empty positions remain visibly available for real tools.
func partition(parent:Node3D,twin:bool,upgraded:bool):
	part(parent,"Divider %d %d"%[int(twin),int(upgraded)],_separator.bind(twin,upgraded))

func _separator(twin:bool,upgraded:bool):
	var edge:="2c7764" if twin else "ae5721"
	var enamel:="6aa997" if twin else "e39642"
	slab(0.,0.,5.535,.297,edge,-.571,1.186,.077,RESIN)
	slab(0.,0.,5.491,.16,enamel,.61,.03,.073,RESIN)
	for d:float in [-1.,1.]:
		if twin or (upgraded and d>0.):
			slab(0.,d*2.981,.253,5.722,edge,-.56,1.16,.083,RESIN)
			slab(0.,d*2.981,.14,5.722,enamel,.595,.034,.063,RESIN)
			slab(0.,d*5.611,.446,.457,"c6924b",.217,.444,.099,METAL)
			_pin(0.,d*5.611,.66,.11,d*.642)
		slab(d*2.515,0.,.565,.739,"864d24",-.486,1.102,.126,METAL)
		slab(d*2.515,0.,.567,.735,"edbe76",.597,.094,.136,METAL)
		_pin(d*2.515,0.,.685,.18,d*.611)
		if upgraded:
			# Pass over the top of the longitudinal rail. It must not split
			# the live name and count printed on a stocked divider.
			slab(0.,d*2.835,4.839,1.526,"d5a865",.522,.147,.172,METAL)
			slab(0.,d*2.835,4.698,1.386,ENAMEL,.648,.056,.129,RESIN)
			for x:float in [-2.138,2.138]:_pin(x,d*2.835,.699,.083,x)

func indexing(parent:Node3D):
	part(parent,"Key collar",_collar).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _collar():
	slab(-2.056,-4.998,1.35,1.287,"ae7c42",.347,.033,.218,METAL)
	slab(-2.056,-4.998,1.227,1.164,"163932",.373,.029,.172,RESIN)

# Shallow molded corrugation on the empty trays. The insert remains vacant.
func lining(parent:Node3D):
	part(parent,"Tray liner",_ribs).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ribs():
	for side:float in [-1.,1.]:
		for j in 4:
			var z:=side*(3.52+j*.371)
			var w:=4.14-j*.163
			slab(0.,z,w,.151,"ac8960",-.305,.042,0.,SOFT)
			slab(0.,z,w-.022,.089,"d8b889",-.285,.036,0.,SOFT)

func index_tabs(parent:Node3D,pitch:float):
	var key:="Positions "+str(roundi(pitch*1000.))
	part(parent,key,_bay_numbers.bind(pitch)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _bay_numbers(pitch:float):
	for i in 4:
		var x:float=(i-1.5)*pitch
		slab(x,5.712,1.089,.742,"b18d57",.345,.37,.193,METAL)
		slab(x,5.712,.966,.623,ENAMEL,.666,.078,.165,RESIN)

# Wide chassis move the lamp to the far end of a rubber slide mat. Keep
# the surface level under the base and the shallow drip channels at right.
func lamp_mat(parent:Node3D,lead:Vector3) -> MeshInstance3D:
	return part(parent,"Lamp underlay" if lead.is_zero_approx() else "Lamp underlay TV",_slide_mat.bind(lead))

func _slide_mat(lead:Vector3):
	slab(-42.791,-7.17,23.77,12.26,"13221d",-.283,.081,.76,SOFT)
	slab(-42.791,-7.17,23.46,11.95,"274335",-.226,.026,.645,SOFT)
	slab(-42.791,-7.17,23.28,11.77,"183026",-.222,.023,.562,SOFT)
	for j in 5:
		var x:float=-36.56+j*1.031
		slab(x,-7.17,.903,10.23,"10241b",-.206,.011,.339,SOFT)
		slab(x,-7.17,.808,10.12,"203b30",-.198,.021,.312,SOFT)
	if not lead.is_zero_approx():
		# Extra slack when the arm is turned clear of the largest panel.
		# Join the molded plug's strain relief without crossing the chest.
		wire([lead+Vector3(-.062,0.,.098),lead+Vector3(.365,-.101,-.737),
			lead+Vector3(.11,-.28,-1.284),Vector3(-35.723,-.087,-26.627),
			Vector3(-39.314,-.088,-26.738),Vector3(-40.709,-.067,-27.407),
			Vector3(-41.024,-.116,-27.965)],.17,"1d1b1c",SOFT,5,10)
