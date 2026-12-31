extends "res://bench/neighborhood/detail.gd"
## Reusable detailing shared by both sides of every assembly.
const Devices = preload("res://shop/new_devices.gd")

func slots(x:float,z:float,n:int,spacing:float,length:float,width:float,y:float,col:=VOID,turn:=false) -> void:
	push(x,z,y,PI*.5 if turn else 0.)
	for i in n:
		var center := (i-(n-1)*.5)*spacing
		var sw:=minf(width*.22, .033)
		# A deep, unlit slit with opposed return edges. Facets pick up the
		# lamp on the lower shoulder even when the casing itself is dark.
		slab(center,0.,width,length,col,0.,.009,width*.45,INK)
		if not low_detail:
			slab(center+width*.5-sw*.35,.0,sw,length-width*.73,"817d72",.001,.012,.0,METAL)
			slab(center-width*.5+sw*.25,.0,sw*.69,length-width*.8,"181a1c",.003,.009,.0,SOFT)
	pop()

func dot_grid(x:float,z:float,n:int,m:int,pitch:float,r:float,y:float,col:=VOID,round_radius:=-1.) -> void:
	var b := _bucket(INK)
	var tint := Color(col)
	var rimdark:=tint.darkened(.28)
	var edge:=tint.lerp(Color("dedcca"),.37)
	var rim:Batch=_bucket(METAL) if not low_detail else null
	var normal := normal_frame.y.normalized()
	for j in m:
		for i in n:
			var a := (i-(n-1)*.5 + (.25 if j%2 else -.25))*pitch
			var c := (j-(m-1)*.5)*pitch*.86
			if round_radius>0. and Vector2(a,c).length()>round_radius: continue
			var v := Vector3(a+x,y,c+z)
			var base := b.points.size()
			for k in 8:
				var theta := k*TAU/8.
				b.vert(frame*(v+Vector3(cos(theta)*r,0.,sin(theta)*r)),normal,tint)
				if k>1: b.tri(base,base+k-1,base+k)
			if low_detail:continue
			var root:=rim.points.size()
			for k in 8:
				var theta := k*TAU/8.
				var ray:=Vector3(cos(theta),0.,sin(theta))
				var inner:=(normal_frame*(Vector3.UP-ray)).normalized()
				rim.vert(frame*(v+ray*(r*.868)+Vector3.UP*.002),inner,rimdark)
				rim.vert(frame*(v+ray*r+Vector3.UP*.009),normal,edge)
				var a0:=root+k*2
				var c0:=root+((k+1)%8)*2
				rim.tri(a0,a0+1,c0+1)
				rim.tri(a0,c0+1,c0)

func dial(x:float,z:float,r:float,y:float,h:float,col:String,accent:=CREAM,angle:=.53,knurl:=true) -> void:
	disk(x,z,r*1.10,VOID,y,h*.24,SOFT,28)
	disk(x,z,r,col,y+h*.19,h*.77,RESIN,32,r*.95)
	disk(x,z,r*.9,col,y+h*.95,h*.09,RESIN,32,r*.82)
	if knurl and not low_detail:
		for i in 20:
			var theta := PI*.1*i
			push(x,z,y+h*.27,theta)
			slab(0.,r*.959,r*.067,r*.094,VOID,0.,h*.55,0.,SOFT)
			pop()
	push(x,z,y+h*1.038,angle)
	slab(0.,-r*.52,r*.105,r*.56,accent,0.,h*.038,0.,INK)
	pop()

func wheel(x:float,z:float,r:float,y:float,col:String,hub:String,spokes:int) -> void:
	disk(x,z,r,VOID,y,.12,RESIN,36)
	band(x,z,r*.98,r*.16,col,y+.11,.15,METAL)
	disk(x,z,r*.6,col,y+.1,.12,RESIN,28)
	for i in spokes:
		push(x,z,y+.17,TAU*i/spokes)
		slab(0.,r*.59,r*.14,r*.54,col,0.,.088,0.,METAL)
		pop()
	disk(x,z,r*.41,hub,y+.20,.09,METAL,24)
	disk(x,z,r*.20,VOID,y+.29,.03,SOFT,16)
	disk(x,z,r*.115,STEEL,y+.315,.09,METAL,12)

func cross_pad(x:float,z:float,r:float,y:float,col:=INK_DARK) -> void:
	disk(x,z,r*1.04,VOID,y,.08,SOFT,32)
	for i in 4:
		push(x,z,y,PI*.5*i)
		slab(0.,r*.52,r*.64,r*.87,col,.06,.26,.105)
		line(-.13*r,.61*r,0.,.73*r,.043,STEEL,.321)
		line(.13*r,.61*r,0.,.73*r,.043,STEEL,.321)
		pop()
	disk(x,z,r*.34,col,y+.11,.22,RESIN,24)

func key(x:float,z:float,r:float,y:float,col:String,h:=.18) -> void:
	disk(x,z,r*1.14,VOID,y,h*.41,SOFT,20)
	disk(x,z,r,col,y+h*.19,h,RESIN,20,r*.91)

func motor(x:float,z:float,r:float,y:float) -> void:
	disk(x,z,r,INK_DARK,y,.15,RESIN,36)
	band(x,z,r,.11,STEEL,y+.12,.2,METAL)
	disk(x,z,r*.85,"cf8349",y+.13,.16,METAL,28)
	band(x,z,r*.79,r*.32,"aa582c",y+.24,.12,METAL)
	for i in 8:
		push(x,z,y+.34,i*TAU/8)
		slab(0.,r*.56,r*.19,r*.49,COPPER,0.,.082,.063,METAL)
		pop()
	disk(x,z,r*.4,STEEL,y+.23,.29,METAL,28)
	disk(x,z,r*.17,BRASS,y+.5,.2,METAL,14)

func fan(x:float,z:float,r:float,y:float,hub_col:String,blades:=9) -> void:
	disk(x,z,r,VOID,y,.1,SOFT,36)
	band(x,z,r,.17,INK_DARK,y+.085,.37,RESIN,36)
	if not low_detail:
		push(x,z,y)
		turbine(r,blades)
		band(.0,.0,r*.984,.065,"525961",.393,.041,RESIN,44)
		pop()
	else:
		for i in blades:
			push(x,z,y+.15,TAU*i/blades)
			push(r*.135,r*.554,0.,.49,-.08,.09)
			slab(0.,0.,r*.276,r*.74,"3a4148",0.,.19,r*.135)
			slab(r*.116,0.,r*.048,r*.58,"4b535d",.16,.05,.04)
			pop()
			pop()
	disk(x,z,r*.35,RUBBER,y+.1,.39,RESIN,32,r*.33)
	disk(x,z,r*.244,hub_col,y+.49,.041,METAL,28)
	disk(x,z,r*.144,INK_DARK,y+.53,.019,INK,20)
	if not low_detail:
		band(x,z,r*.201,.031,"575956",y+.528,.012,METAL,28)
		band(x,z,r*.092,.021,"747671",y+.546,.01,METAL,24)
		disk(x,z,r*.067,"484e52",y+.545,.012,RESIN,24)
		for i in 11:
			push(x,z,y+.467,TAU*i/11.)
			slab(0.,r*.292,r*.042,r*.062,"444b4e",.0,.026,.012,RESIN)
			pop()

func loudspeaker(x:float,z:float,r:float,y:float,accent:String) -> void:
	disk(x,z,r,"1c1f23",y,.19,SOFT,40)
	band(x,z,r,r*.078,accent,y+.135,.142,METAL,48)
	disk(x,z,r*.91,"303338",y+.148,.164,SOFT,40,r*.83)
	disk(x,z,r*.78,RUBBER,y+.285,.146,SOFT,40,r*.42)
	disk(x,z,r*.45,"3b4046",y+.41,.162,RESIN,36,r*.33)
	band(x,z,r*.337,r*.04,INK_DARK,y+.544,.049,SOFT,36)
	if not low_detail:
		for i in 4:
			var d:=.594+.044*i
			band(x,z,r*d,.034,"44464b",y+.248+.053*(4-i),.036,SOFT,44)
		for i in 24:
			push(x,z,y+.272,TAU*i/24.)
			slab(.0,r*.943,.039,.082,"928975",0.,.017,0.,METAL)
			pop()

func plate(x:float,z:float,w:float,d:float,y:float,col:=STEEL) -> void:
	slab(x,z,w,d,"323c45",y,.105,.149,SOFT)
	slab(x,z,w-.069,d-.069,col,y+.065,.167,.135,METAL,.047)
	# Folded RF shield with a recessed centre and intermittent solder feet.
	bezel(x,z,w-.075,d-.075,.126,.086,y+.194,.066,col)
	slab(x,z,w-.31,d-.302,col,y+.219,.04,.079,METAL)
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var px:float=x+(w*.5-.231)*u
			var pz:float=z+(d*.5-.231)*v
			disk(px,pz,.071,"555a5a",y+.255,.021,METAL,10)
			disk(px,pz,.044,"999990",y+.267,.012,METAL,10)
		for j in clampi(floori(w*.817),1,6):
			var count:=clampi(floori(w*.817),1,6)
			slab(x+(j-(count-1)*.5)*w/(count+.187),z+u*(d*.5-.03),.176,.106,"a8aa9b",y+.011,.119,.018,METAL)

func cell(x:float,z:float,w:float,d:float,y:float,capacity:String,vertical:=false) -> void:
	push(x,z,y,PI*.5 if vertical else 0.)
	pack(w,d,capacity)
	pop()

func port(x:float,z:float,y:float,w:float,d:float,col:=VOID) -> void:
	if low_detail:
		slab(x,z,w+.128,d+.109,STEEL,y,.101,.115,METAL)
		slab(x,z,w,d,VOID,y+.092,.036,.094,SOFT)
		return
	# A rolled nickel shroud sits proud of the edge. A dark well behind
	# the connector tongue keeps the upper and lower contacts distinct.
	push(x,z,y)
	var r:=minf(d*.43,.173)
	slab(0.,0.,w+.112,d+.092,"171e24",.0,.049,r,SOFT)
	bezel(0.,0.,w+.128,d+.109,r,.072,0.,.137,"bfc1ba",METAL)
	slab(0.,d*.101,w*.79,d*.329,col,.057,.075,minf(.047,d*.12),RESIN)
	var n:=5 if w<2. else 11
	for i in n:
		var s:=(i-(n-1)*.5)*w*.66/n
		slab(s,d*.041,w*.25/n,d*.247,"d2ac64",.122,.036,0.,METAL)
	for u in [-1.,1.]:
		slab(u*w*.425,-d*.013,w*.037,d*.237,"807c76",.054,.045,0.,METAL)
	pop()

func battery_cover(x:float,z:float,w:float,d:float,y:float,col:String,accent:String) -> void:
	slab(x,z,w,d,VOID,y,.048,.27,SOFT)
	slab(x,z,w-.125,d-.125,col,y+.023,.094,.218)
	bezel(x,z,w-.201,d-.201,.196,.034,y+.096,.026,"6c533b",RESIN)
	if not low_detail:
		for side in [-1.,1.]:
			slab(x+side*w*.311,z-d*.46,w*.094,.046,"4c4039",y+.082,.051,.016,SOFT)
			slab(x+side*w*.311,z-d*.46,w*.066,.029,accent,y+.132,.009,0.,RESIN)
	for i in 3:
		slab(x,z+d*.268+i*.151,w*.258,.068,accent,y+.111,.042,.027)
	slab(x,z-d*.471,w*.31,.16,VOID,y+.107,.024,.068,SOFT)
	line(x-.23,z-d*.066,x,z-d*.066+.22,.07,accent,y+.118)
	line(x+.23,z-d*.066,x,z-d*.066+.22,.07,accent,y+.118)

func serial(x:float,z:float,y:float,w:float,kind:String,dark:=false) -> void:
	var f := "e5e1d2" if dark else "2f3738"
	var bg := "272b2e" if dark else "dfdccb"
	var index:=Devices.IDS.find(kind)+1
	slab(x,z,w,w*.311,bg,y,.026,.066,INK)
	if not low_detail:
		var subline:="a5a99e" if dark else "585550"
		lot_bars(x+w*.302,z-w*.016,w*.291,w*.19,y+.033,f,index)
		slab(x-w*.145,z+.006,w*.468,.012,subline,y+.026,.008,0.,INK)
		slab(x+w*.108,z,.015,w*.189,subline,y+.026,.008,0.,INK)
		mark(x+w*.302,z+w*.082,y+.036,"P %04d   •   %03d"%[2911+93*index,504+11*index],w*.0175,f)
		mark(x-w*.15,z-w*.057,y+.034,Devices.MODEL[kind],w*.055,f)
		mark(x-w*.15,z+w*.055,y+.034,"MODEL  %02d     /     REV  B"%index,w*.025,f)
	else:
		mark(x-w*.138,z-w*.05,y+.032,Devices.MODEL[kind],w*.061,f)

func lens(x:float,z:float,y:float,r:float) -> void:
	disk(x,z,r*1.14,INK_DARK,y,.09,SOFT,36)
	band(x,z,r,.091,STEEL,y+.07,.065,METAL,36)
	disk(x,z,r*.87,"152534",y+.088,.063,GLASS,36)
	disk(x,z,r*.56,"273b4c",y+.149,.043,GLASS,32)
	if not low_detail:
		for i in 3:
			band(x,z,r*(.728+.061*i),.024,"192631" if i!=1 else "4b5f69",y+.145,.023,METAL,40)
		band(x,z,r*.526,minf(.042,r*.048),"34505b",y+.189,.011,GLASS,32)
		for i in 6:
			push(x,z,y+.193,TAU*i/6.)
			line(r*.017,r*.37,r*.283,r*.316,.014,"435967",.0,.009,GLASS)
			pop()
		disk(x+r*.27,z+r*.26,r*.042,"496b77",y+.22,.011,GLASS,12)
	disk(x,z,r*.36,"111a24",y+.189,.036,GLASS,28)
	disk(x-r*.31,z-r*.27,r*.176,"546d81",y+.218,.012,GLASS,20)
	disk(x-r*.45,z-r*.4,r*.068,"a5c4ca",y+.231,.009,INK,12)

func heatsink(x:float,z:float,w:float,d:float,y:float,n:int,h:=.51) -> void:
	slab(x,z,w,d,"535864",y,.152,.076,METAL)
	for i in n:
		var xx:=x+(i-(n-1)*.5)*w/n
		slab(xx,z,w*.45/n,d,STEEL,y+.135,h,.016,METAL)
		for side in [-1.,1.]:
			slab(xx,z+side*(d*.5-.118),w*.407/n,.138,"7d7b74",y+.125+h,.021,0.,METAL)
	for side in [-1.,1.]:
		slab(x,z+d*.37*side,w*.94,.097,"927a5e",y+.138,minf(.17,h*.47),.035,METAL)

func connector(x:float,z:float,w:float,y:float,col:=CREAM,occupied:=false) -> void:
	push(x,z,y)
	crown_connector(w,occupied,col)
	pop()

func grit(x:float,z:float,w:float,d:float,y:float) -> void:
	# Fibres hang together around the same eighteen deposits at every zoom.
	# This mesh is cached with the removable dirt, so cleaning clears it all.
	var rng:=RandomNumberGenerator.new()
	rng.seed=673+int(w*1002.+d*341.)
	var tones:=["594e41","8d7a62","aca18e","64584a","8b8476","ccbc9e","837662"]
	var size:=clampf(sqrt(w*d),1.17,4.95)
	for i in 18:
		var a := sin(i*3.43)*w*(.38-.013*i)
		var b := cos(i*.82)*d*(.32-.009*i)
		var center:=Vector3(x+a,y+.018+.0019*i,z+b)
		var t:=rng.randf_range(0.,TAU)
		for j in (5 if low_detail else 14+int(size*3.4)):
			var p:=center+Vector3(rng.randf_range(-.081,.081)*w,rng.randf_range(0.,.046),rng.randf_range(-.091,.091)*d)
			var brush:=t+rng.randf_range(-1.327,1.327)
			var axis:=Vector3(cos(brush),0.,sin(brush))
			var tangent:=axis.cross(Vector3.UP)
			var span:=size*rng.randf_range(.043,.141)
			var kink:=rng.randf_range(-.45,.45)*span
			var hue:String=tones[rng.randi_range(0,tones.size()-1)]
			var gauge:=rng.randf_range(.0054,.0147)*pow(size,.59)
			wire([p-axis*span,p+tangent*kink+Vector3.UP*rng.randf_range(.006,.058),
				p+axis*span*.64-tangent*kink*.27,p+axis*span+Vector3.UP*rng.randf_range(.0,.04)],
				gauge,hue,SOFT,1,4)
		for j in 3:
			var rx:=size*rng.randf_range(.012,.034)
			pill(center.x+rng.randf_range(-.07,.07)*w,center.z+rng.randf_range(-.065,.065)*d,
				rx,rx*.775,tones[(i+j)%tones.size()],center.y,.037,SOFT,7)

func dry_compound() -> void:
	# Dried paste separates in irregular islands. A bare patch on the right
	# coincides with the original chip contact and remains visible at a glance.
	var rng:=RandomNumberGenerator.new()
	rng.seed=272899
	var sites:=PackedVector2Array()
	for i in 52: sites.append(Vector2(rng.randf_range(-1.55,1.55),rng.randf_range(-1.45,1.45)))
	var edge:=PackedVector2Array()
	for i in 80:
		var u:=Vector2.from_angle(TAU*i/80.)
		var radius:=rng.randf_range(.915,1.037)
		edge.append(Vector2(signf(u.x)*pow(absf(u.x),.71)*1.646,signf(u.y)*pow(absf(u.y),.694)*1.551)*radius)
	var grout:=_bucket(SOFT)
	var normal:=normal_frame.y.normalized()
	for site in sites:
		if site.distance_to(Vector2(.62,.315))<.455: continue
		var polygon:=edge
		for neighbor in sites:
			if neighbor==site: continue
			var cut:=(neighbor-site).normalized()
			var plane:=cut.dot((site+neighbor)*.5)-rng.randf_range(.002,.012)
			var next:=PackedVector2Array()
			for i in polygon.size():
				var a:=polygon[i-1]
				var b:=polygon[i]
				var da:=a.dot(cut)-plane
				var db:=b.dot(cut)-plane
				if da*db<0.: next.append(a.lerp(b,da/(da-db)))
				if db<=0.: next.append(b)
			polygon=next
			if polygon.size()<3: break
		if polygon.size()<3: continue
		var first:=grout.points.size()
		var shade:=rng.randf_range(.902,1.107)
		var color:=Color(.61*shade,.59*shade,.564*shade)
		var h:=rng.randf_range(.047,.068)
		for p in polygon:
			grout.vert(frame*Vector3(p.x,h,p.y),normal,color)
		var faces:=Geometry2D.triangulate_polygon(polygon)
		for i in range(0,faces.size(),3):
			grout.tri(first+faces[i],first+faces[i+1],first+faces[i+2])
		for i in polygon.size():
			var p:=polygon[i-1]
			var q:=polygon[i]
			var side:=(normal_frame*Vector3(q.y-p.y,0.,p.x-q.x)).normalized()
			grout.quad(frame*Vector3(p.x,h,p.y),frame*Vector3(p.x,.001,p.y),
				frame*Vector3(q.x,.001,q.y),frame*Vector3(q.x,h,q.y),side,color.darkened(.17))
	for i in 29:
		var p:=Vector2.from_angle(i*2.39)*rng.randf_range(1.521,1.78)
		disk(p.x,p.y,rng.randf_range(.022,.089),"9b948a",.0,.036,SOFT,8)

func tape(x:float,z:float,w:float,y:float,old:bool) -> void:
	push(x,z,y,-.089 if old else 0.,.084 if old else 0.)
	slab(0.,0.,w,1.09,"ad6326" if old else "f0a141",0.,.048,.096,RESIN)
	for i in 4:
		slab(0.,-.337+i*.219,w*.913,.029,"da9142" if old else "ffd082",.048,.014,0.,INK)
	if old: slab(w*.387,0.,w*.154,1.015,"e5b562",.058,.061,.057)
	pop()

func reflection(x:float,z:float,w:float,d:float,y:float,a:String,b:String) -> void:
	var batch := _bucket(GLASS)
	var n := normal_frame.y.normalized()
	for line_index in 2:
		var tx := x+w*(-.088 if line_index==0 else .104)
		var bx := tx-w*.282
		var width := w*(.162 if line_index==0 else .048)
		var v := z-d*.5
		batch.quad(frame*Vector3(tx,y,v),frame*Vector3(tx+width,y,v),
			frame*Vector3(bx+width,y,v+d),frame*Vector3(bx,y,v+d),n,Color(a if line_index==0 else b))
