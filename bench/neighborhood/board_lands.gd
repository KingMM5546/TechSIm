extends "res://bench/neighborhood/board_layout.gd"
## Copper exposed when a module is lifted. These marks belong to the fixed
## A-side laminate, in cm above the mask. No extra mounting hardware, labels,
## colliders or individual instances travel with them.
const TIN:="b2aa8c"
const CONTACT:="c69c55"
const PLOT:="a7b69d"

# A circle of screen ink or mask with optional clear breaks. One flat ribbon
# keeps the edge clean without adding cylindrical parts to the jig.
func _ring_print(x:float,z:float,r:float,stroke:float,tint:String,divisions:=36,breaks:=0,y:=.009) -> void:
	var a:=Vector2(x+r,z)
	for i in divisions:
		var b:=Vector2(x,z)+Vector2.from_angle(TAU*(i+1)/divisions)*r
		if not breaks or i%breaks!=0:_strip(a,b,stroke,y,Color(tint))
		a=b

# Uncovered castellations or flat connector tails. Pin one has a wider toe.
func _pins(x:float,z:float,width:float,n:int,depth:=.211,vertical:=false,level:=.0095) -> void:
	var pitch:=width/n
	for i in n:
		var s:=(i-(n-1)*.5)*pitch
		var w:=pitch*(.84 if not i else .621)
		_swatch(x if vertical else x+s,z+s if vertical else z,depth if vertical else w,
			w if vertical else depth,level,CONTACT if not i else TIN,METAL)

func _bearing(x:float,z:float,r:float,code:String,wires:=2) -> void:
	push(x,z)
	_ring_print(0.,0.,r*.947,.051,PLOT,40,10)
	_ring_print(0.,0.,r*.709,.115,_pad_shadow,32)
	_ring_print(0.,0.,r*.633,.035,_etched_return,32)
	for i in 4:
		var ray:=Vector2.from_angle(TAU*(i+.5)/4.)
		_strip(ray*r*.736,ray*r*.863,.131,.011,Color(TIN),METAL)
	_strip(Vector2(-r*.153,0.),Vector2(r*.153,0.),.028,.0087,Color(PLOT))
	_strip(Vector2(0.,-r*.153),Vector2(0.,r*.153),.028,.0087,Color(PLOT))
	if wires:_pins(0.,r*.458,minf(.926,r*.536),wires,.241)
	else:_ring_print(0.,0.,r*.239,.048,TIN,20)
	_stamp(0.,-r*.369,code,minf(.25,r*.126),.010,PLOT)
	pop()

# Two removable adhesive lanes leave a fine key and hatching in the keepout.
# Keep them inside the pouch, including under the shallow .009 tablet packs.
func _tray(x:float,z:float,w:float,d:float,code:String,dry:=false) -> void:
	push(x,z)
	_corners(0.,0.,w-.349,d-.349,minf(.671,d*.17),.0084,PLOT)
	var along:=w>d
	var a:=maxf(w,d)
	var b:=minf(w,d)
	push(0.,0.,0.,0. if along else PI*.5)
	for u in [-1.,1.]:
		var track:float=u*b*.304
		var lane:=b*.138
		_swatch(0.,track,a*.767,lane,.0076,_pad_shadow)
		var n:=ceili(a*1.771)
		for i in n:
			var p:=(i-(n-1)*.5)*a*.713/n
			_strip(Vector2(p-lane*.232,track+lane*.394),Vector2(p+lane*.232,track-lane*.394),
				.041,.0084,Color(_etched_return))
		_swatch(a*.31,track,a*.065,lane*.56,.0087,PLOT)
	pop()
	_stamp(0.,0.,code,minf(.286,minf(w,d)*.093),.0084,PLOT)
	if dry:
		_pins(-w*.421,0.,d*.576,2,.241,true,.0086)
		for u in [-1.,1.]:_swatch(w*.264*u,0.,.308,.056,.0086,PLOT)
		_swatch(w*.264,0.,.056,.308,.0086,PLOT)
	else:
		_pins(0.,-d*.426,minf(.984,w*.296),4,minf(.229,d*.079),false,.0086)
	pop()

# Gull-wing lands line up with the lead pitch and chamfer on the fitted
# package. Only the two long sides are bonded on the narrow audio chips.
func _lead_pads(x:float,z:float,w:float,d:float,code:String) -> void:
	push(x,z)
	var narrow:=maxf(w,d)>1.52*minf(w,d)
	for side in 4:
		var span:=w if side%2==0 else d
		if narrow and span<maxf(w,d):continue
		var out:=(d if side%2==0 else w)*.5
		push(0.,0.,0.,side*PI*.5)
		var n:=maxi(4,roundi((span-.194)/(.199 if narrow else .157)))
		_pins(0.,out+.112,span-.194,n,.241)
		pop()
	_corners(0.,0.,w-.096,d-.096,.203,.0094,PLOT)
	_stamp(0.,0.,code,minf(.212,d*.133),.01,PLOT)
	pop()

func _lead_pair(x:float,z:float) -> void:
	_corners(x,z+.092,.652,.659,.139,.0092,PLOT)
	_pins(x,z+.123,.484,2,.356,true,.0106)

func _matrix_pads(x:float,z:float,w:float,d:float,n:int,rows:int) -> void:
	_corners(x,z,w*.978,d*.964,minf(w,d)*.135,.0092,PLOT)
	for row in rows:
		for col in n:
			if row==0 and col==0:continue
			if row>2 and row<rows-3 and col>2 and col<n-3:continue
			var px:=x+(col-(n-1)*.5)*w*.835/n
			var pz:=z+(row-(rows-1)*.5)*d*.824/rows
			var s:=minf(w/n,d/rows)*.518
			_swatch(px,pz,s,s,.0096,"b99b64",METAL)

func _shield_print(x:float,z:float,w:float,d:float,code:String) -> void:
	_corners(x,z,w-.32,d-.32,minf(w,d)*.136,.01,PLOT)
	for u in [-1.,1.]:
		_pins(x,z+d*.374*u,w*.631,maxi(3,roundi(w*1.156)),.159)
		_pins(x+w*.383*u,z,d*.53,maxi(2,roundi(d*.817)),.154,true)
	_stamp(x,z,code,minf(.251,minf(w,d)*.137),.009,PLOT)

func _thermal(x:float,z:float,w:float,d:float) -> void:
	_corners(x,z,w-.543,d-.544,.766,.0094,PLOT)
	# Cross-shaped relief between the four paste windows, two thermal
	# paths to each bank, and stitching through the exposed copper.
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var px:float=x+sx*w*.137
			var pz:float=z+sz*d*.137
			_swatch(px,pz,w*.246,d*.236,.009,"99815f",METAL)
			for j in 3:
				for k in 3:_via(px+(j-1)*w*.069,pz+(k-1)*d*.069,.063,.013,"957244")
		_pins(x,z+d*.396*sx,w*.622,12,.209)
		_pins(x+w*.396*sx,z,d*.619,12,.209,true)

# All regions sit within the corresponding component's mounting area in
# boards.gd. There is no wear, damage or state encoded in these marks.
func _lands(kind:String) -> void:
	if low_detail:return
	match kind:
		"radio":
			_bearing(-5.319,-.502,3.339,"SP1")
			_bearing(5.558,.096,1.42,"VR1",3)
			_tray(3.84,3.377,8.786,2.849,"B1",true)
			_lead_pair(-3.01,2.043)
			_lead_pair(-.769,1.246)
			for u in [-1.,1.]:_pins(7.56*u,-4.391,.872,2,.334,true)
		"mouse":
			_tray(-.019,3.63,3.311,2.531,"B1")
			_lead_pair(-1.286,2.55)
			_lead_pair(-2.461,1.563)
			_lead_pads(-1.024,.731,1.449,1.714,"U1")
		"router":
			_shield_print(0.,.834,6.276,4.052,"RF3")
			_matrix_pads(0.,.834,3.424,2.228,14,10)
			for i in 4:
				var x:=-6.651+i*3.099
				_corners(x,5.263,2.494,1.454,.172,.01)
				_pins(x,5.003,2.091,8,.319)
				_pins(x,5.582,2.091,8,.319)
		"player":
			# Cassette housing has the lowest plate in the kit.
			push(0.,0.,-.006)
			_bearing(-2.018,-4.256,1.466,"T1",0)
			_bearing(2.018,-4.256,1.466,"T2",0)
			pop()
			_bearing(2.317,2.521,1.426,"M1")
			_bearing(-1.987,.968,1.898,"FW",0)
		"camera":
			_matrix_pads(-2.66,-.037,4.74,3.824,18,15)
			_shield_print(5.711,1.99,1.312,1.905,"J4")
		"keyboard":
			# Both pads under each key align with the actual switch pins.
			for row in 3:
				for col in 15:
					var x:=(col-7)*1.961
					var z:=-4.394+row*2.055
					_ring_print(x,z,.306,.119,_pad_shadow,12,0,.008)
					for u in [-1.,1.]:
						_swatch(x+.625*u,z-.302*u,.249,.249,.0081,CONTACT,METAL)
						_swatch(x+.625*u,z-.302*u,.126,.126,.0086,_pad_shadow)
						_swatch(x+.448*u,z+.491*u,.476,.056,.008,PLOT)
			_shield_print(11.773,3.552,3.895,2.919,"J1")
		"speaker":
			_bearing(-6.161,0.,3.796,"SP1")
			_bearing(6.161,0.,3.796,"SP2")
		"reader":
			_matrix_pads(-1.275,-5.79,3.616,1.89,16,8)
			_shield_print(-1.261,.061,8.832,6.808,"EPD1")
			_pins(-1.261,-1.169,5.681,21,.441)
			_pins(-1.261,1.424,5.681,21,.441)
			_tray(-1.263,5.846,8.737,4.16,"B1")
			_lead_pair(-4.792,4.581)
			_lead_pair(-5.933,2.817)
		"phone":
			_shield_print(-1.341,-5.347,3.396,2.311,"CAM1")
			_shield_print(1.854,-5.176,1.905,2.739,"J2")
			_tray(-.621,-.283,5.357,6.611,"B1")
			_pins(.0,5.217,2.776,12,.393)
			_corners(.0,5.217,3.427,1.354,.237,.01)
		"tablet":
			_tray(-3.737,2.513,7.524,14.871,"B1")
			_tray(3.108,2.514,5.461,14.878,"B2")
		"arcade":
			_lead_pads(0.,-5.214,4.038,2.481,"U2")
			_bearing(0.,1.612,2.722,"J1",5)
			_tray(0.,6.781,7.476,1.897,"B1",true)
		"handheld":
			_tray(-1.593,0.,7.794,7.045,"B1")
			_lead_pair(-5.069,-2.724)
			_lead_pair(-6.441,-3.875)
			_bearing(-9.123,-1.389,1.656,"JS1",5)
		"synth":
			for i in 15:
				var x:=(i-7)*2.035
				for row in 2:
					var z:=3.956+row*1.48
					_ring_print(x,z,.503,.063,PLOT,16,8)
					_pins(x,z,.558,2,.233)
			for u in [-1.,1.]:
				_shield_print(13.931*u,-2.776,2.36,4.225,"J5" if u>0. else "J4")
				_lead_pads(9.441*u,-2.886,4.469,2.421,"U4" if u>0. else "U2")
				for i in 4:
					var x:float=(i*1.179+7.543)*u
					_pins(x,-5.69,.506,2,.217)
					_ring_print(x,-5.69,.339,.052,PLOT,14,7)
		"laptop":
			for u in [-1.,1.]:
				_bearing(10.663*u,-4.322,4.117,"FAN2" if u>0. else "FAN1",4)
				_matrix_pads(12.829*u,1.338,3.848,1.829,16,8)
				_pins(10.52*u,-8.791,6.281,15,.483)
			for i in 37:
				if i in [11,12]:continue
				_swatch(-3.952+i*.2194,-2.163,.126,.396,.009,CONTACT,METAL)
			_tray(0.,6.123,24.581,6.415,"BAT1")
		"mini":
			_bearing(-3.645,-.786,3.187,"FAN1",3)
			_thermal(3.264,-.884,6.68,6.42)
		"gpu":
			_thermal(-6.322,-.036,8.484,7.769)
			for i in 3:
				_matrix_pads(9.305,-3.299+i*3.367,2.621,2.318,12,10)
				_shield_print(11.983,-2.357+i*2.386,1.249,1.833,"L"+str(i+1))
