extends "res://bench/geometry.gd"

const TOOLS=["driver","pick","tweezers","insert"]
const FOAM="323031"
const SPOT="5d7063"
const NUT="704527"

func build(parent):
	# Oak top and the enamel carcass
	box(parent,Vector3(0,-1.31,-6),Vector3(92,2.11,42),OAK,.55)
	var wood=mat(OAK)
	var grain:=FastNoiseLite.new()
	grain.frequency=.051
	grain.fractal_octaves=4
	var tex:=NoiseTexture2D.new()
	tex.width=512
	tex.height=512
	tex.noise=grain
	tex.seamless=true
	tex.color_ramp=Gradient.new()
	tex.color_ramp.set_color(0,Color("714433"))
	tex.color_ramp.set_color(1,Color("d99654"))
	wood.albedo_texture=tex
	wood.albedo_color=Color.WHITE
	wood.uv1_triplanar=true
	wood.uv1_scale=Vector3(.011,.38,.16)
	box(parent,Vector3(0,-15,-5),Vector3(92,25,38),GREEN,.36)
	box(parent,Vector3(0,7,-28),Vector3(92,15,1),GREEN,.19)
	box(parent,Vector3(0,-.15,-.5),Vector3(61,.25,27),MAT,.71)
	for i in range(-29,30):
		box(parent,Vector3(i,-.015,-.5),Vector3(.027,.017,25),SPOT if i%5==0 else "3e5e50")
		box(parent,Vector3(i,.004,12.27),Vector3(.055,.017,.59 if i%5==0 else .33),"8a9679")
	for i in range(-13,13): box(parent,Vector3(0,-.01,i),Vector3(59,.018,.027),SPOT if i%5==0 else "3e5e50")
	tray(parent,Vector3(-18.5,0,.8),Vector2(18.7,11.92))
	tray(parent,Vector3(-19,0,-9.5),Vector2(23,6.3))
	tray(parent,Vector3(11,0,-9.5),Vector2(8,6.3))
	for i in 4:
		var x=(i-1.5)*3.45
		tray(parent,Vector3(x,0,-9.48),Vector2(3.29,3.53))
		label(parent,Vector3(x,.01,-7.2),str(i+1),.7)
	label(parent,Vector3(-18.5,.021,7.82),"H O U S I N G",.57,"bfbda1")
	label(parent,Vector3(21.62,.021,7.82),"S T A G I N G",.57,"bfbda1")
	label(parent,Vector3(0,.021,10.54),"A R C   /   S E R V I C E      +      M A T    0 1",.49,"bfbda1")
	lamp(parent)
	scope(parent)
	equipment(parent)

func tray(parent,p:Vector3,size:Vector2):
	box(parent,p+Vector3.UP*.25,Vector3(size.x,.52,size.y),SILVER,.63)
	box(parent,p+Vector3.UP*.511,Vector3(size.x-.24,.067,size.y-.24),"5d574d",.52)
	box(parent,p+Vector3.UP*.54,Vector3(size.x-.5,.089,size.y-.5),"aba18c",.47)

func lamp(parent):
	var g=group(parent,Vector3(-36,0,-9))
	disk(g,Vector3.ZERO,5.3,1.38,"d3851f",4.61)
	disk(g,Vector3.UP*.71,1.82,.76,BLACK)
	var joints=[Vector3.UP*.53,Vector3(-2.81,8,-4),Vector3(3.71,10.2,-6)]
	for i in 2:
		for z in [-.63,.63]: rod(g,joints[i]+Vector3(0,0,z),joints[i+1]+Vector3(0,0,z),.37,"d3851f")
		rod(g,joints[i]-Vector3(0,0,1.27),joints[i]+Vector3(0,0,1.27),.48,BLACK)
	var hood=group(g,joints[2])
	hood.rotation_degrees=Vector3(-27,0,23)
	disk(hood,Vector3.UP*.7,1.54,3.1,"d3851f")
	disk(hood,Vector3.DOWN*2,4.45,3.67,"efa827",1.53)
	disk(hood,Vector3.DOWN*3.87,4.27,.12,"ffe9a1")

func scope(parent):
	var g=group(parent,Vector3(23.7,0,-10))
	box(g,Vector3(0,.56,0),Vector3(8.21,1.54,6.46),BLACK,1)
	box(g,Vector3(0,1.12,0),Vector3(7.68,1.22,6.28),WHITE,.82)
	disk(g,Vector3(-.93,1.86,0),1.65,.25,BLACK)
	disk(g,Vector3(-.93,2.01,0),1.28,.14,SILVER)
	box(g,Vector3(2,4,0),Vector3(2.26,7.14,2.26),WHITE,.44)
	rod(g,Vector3(3,5,0),Vector3(4,5,0),1.16,BLACK)
	box(g,Vector3(.67,7.1,0),Vector3(5.97,1.8,2.67),WHITE,.68)
	disk(g,Vector3(-1,5.7,0),1.19,1.17,BLACK,.91)
	disk(g,Vector3(-1,5.03,0),.79,.37,BRASS)
	rod(g,Vector3(-1,7.91,0),Vector3(-1,10.84,2.14),1.24,WHITE)
	rod(g,Vector3(-1,10.84,2.14),Vector3(-1,12.69,3.49),1.,BLACK)
	rod(g,Vector3(-1,12.7,3.49),Vector3(-1,12.78,3.55),.67,"3d5e65")
	hit(g,"scope",Vector3(0,5.8,.51),Vector3(8.3,13,7.51))

func equipment(parent):
	var meter=group(parent,Vector3(-19,2.5,-19))
	meter.rotation_degrees.x=31
	box(meter,Vector3.ZERO,Vector3(6.71,1.52,10.12),GOLD,.59)
	box(meter,Vector3.UP*.8,Vector3(6.12,.27,9.43),BLACK,.52)
	box(meter,Vector3(0,.95,-2.72),Vector3(5.18,.12,2.15),"abb198",.19)
	label(meter,Vector3(0,1.03,-2.68),"0.00",1.11,BLACK)
	disk(meter,Vector3(0,1.17,1.19),1.74,.61,"4c5150")
	box(meter,Vector3(0,1.64,1.19),Vector3(.74,.47,3.52),BLACK,.14).rotation.y=.47
	for i in [-1,1]: disk(meter,Vector3(1.68*i,1,3.64),.46,.73,RED if i>0 else BLACK)
	for x in [-8,11]:
		var bob=group(parent,Vector3(x,0,-18))
		disk(bob,Vector3.UP*2.15,1.71,4.52,SILVER)
		for i in 16: disk(bob,Vector3.UP*(i*.27),1.75,.14,"909392")
		for y in [.1,4.37]: disk(bob,Vector3.UP*y,2.22,.3,WHITE)
		disk(bob,Vector3.UP*4.53,1,.12,BLACK)
	var iron=group(parent,Vector3(35,0,-10))
	box(iron,Vector3.UP*.53,Vector3(6.33,1.77,10.66),BLACK,.5)
	box(iron,Vector3(0,1.49,2.3),Vector3(5,.34,3.6),GOLD,.33)
	rod(iron,Vector3(0,.95,-2),Vector3(0,6.68,-4),1.35,SILVER)
	rod(iron,Vector3(0,6.68,-4),Vector3(0,11.15,-5.48),.95,"ad6639")

func tools(parent,slots:Dictionary,equipped:String,powered:bool,open:int,arrange:bool):
	targets=[]
	models={}
	if arrange:
		box(parent,Vector3(0,1.11,-6),Vector3(80,.6,55),MAT,.5)
		label(parent,Vector3(-15,1.56,-12),"S T A G I N G",.76)
	for row in 3:
		var drawer=group(parent)
		if row<2:
			drawer.position=Vector3(0,-4.7-row*5,14.2+(13 if open==row else 0))
			box(drawer,Vector3.ZERO,Vector3(43,4.84,1.1),GREEN,.34)
			box(drawer,Vector3(0,0,.73),Vector3(11.28,1.8,.66),BRASS,.29)
			box(drawer,Vector3(0,.15,1.29),Vector3(9.51,.89,1.44),NUT,.38)
			label(drawer,Vector3(-9,0,.58),"0"+str(row+1),1.28,WHITE,0)
			hit(drawer,"drawer"+str(row),Vector3(0,0,.69),Vector3(42,4.82,1.71))
			if row!=open and not arrange: continue
			if arrange:
				drawer.position=Vector3(-14+row*29,3.7,.4)
				for child in drawer.get_children(): child.visible=false
				targets.pop_back()
				label(drawer,Vector3(0,0,8.47),"D R A W E R    0"+str(row+1),.72)
			else:
				drawer.position.z-=6.59
				for child in drawer.get_children(): child.position.z+=6.59
				targets[-1][2].position.z+=6.59
			box(drawer,Vector3(0,-1.3,0),Vector3(27.7 if arrange else 42,1.21,12.85),OAK,.15)
		for i in 4:
			var idx=row*4+i
			var origin=Vector3((i-1.5)*(6.71 if arrange else 10.25),-.56,0) if row<2 else Vector3(16.1+i*3.72,.11,.8)
			if arrange and row==2: origin=Vector3((i-1.5)*4,3.3,-12.91)
			var slot=group(drawer,origin)
			var w=6.39 if arrange else 9.88
			if row==2: w=3.42
			box(slot,Vector3.ZERO,Vector3(w,.33,11.6),"594e45" if row<2 else "426150",.47)
			box(slot,Vector3.UP*.16,Vector3(w-.3,.126,11.24),FOAM if row<2 else GREEN,.42)
			if row<2:
				for i2 in 9:
					disk(slot,Vector3(-w*.5+.36,.226,i2-4),.095,.04,"171819")
			var key=slots.find_key(idx)
			var id="bay"+str(idx)
			if key!=null and key!=equipped:
				models[key]=slot
				tool(slot,key,powered)
				if not arrange and row<2:
					label(slot,Vector3(-2.7,.24,-4.46),["01","02","03","KIT"][TOOLS.find(key)],.59,"ac9273")
				id=key
			elif key!=null:
				label(slot,Vector3.UP*.24,"•",1.,GOLD)
			if arrange or key!=null: hit(slot,id,Vector3.UP*.56,Vector3(w,1.35,11.6))
			if arrange: label(slot,Vector3(0,.25,5.17),str(i+1),.55,"cfbb8d")

func tool(parent,key:String,powered:bool):
	var g=group(parent,Vector3.UP*.69)
	match key:
		"driver":
			rod(g,Vector3(0,0,-5),Vector3(0,0,-.92),.16,SILVER)
			rod(g,Vector3(0,0,-1.47),Vector3(0,0,3.95),.66,BRASS)
			rod(g,Vector3(0,0,-.76),Vector3(0,0,3.45),.73,GOLD if powered else "266956")
			for i in 9:
				var z=i*.25+.2
				rod(g,Vector3(0,0,z),Vector3(0,0,z+.13),.75,BLACK)
			rod(g,Vector3(0,0,3.93),Vector3(0,0,4.51),.79,BLACK)
		"pick":
			disk(g,Vector3(0,0,-2),1.44,.19,"459f76",1.34)
			box(g,Vector3(0,0,1.41),Vector3(1.21,.36,5.95),"49c994",.53)
		"tweezers":
			for i in [-1,1]:
				rod(g,Vector3(.73*i,0,-3.62),Vector3(.18*i,0,4.46),.19,"635f5a")
				rod(g,Vector3(.73*i,0,-3.62),Vector3(.17*i,0,-4.9),.131,SILVER)
				for j in 7:
					var p=Vector3((.416+j*.019)*i,0,1.-j*.29)
					rod(g,p,p+Vector3(0,0,.11),.22,BLACK)
		"insert":
			box(g,Vector3.ZERO,Vector3(3,.92,9.51),NUT,.38)
			for i in 8:
				rod(g,Vector3(-.92,.56,i-3.5),Vector3(.81,.56,i-3.5),.28,SILVER)
				rod(g,Vector3(.81,.56,i-3.5),Vector3(1.3,.56,i-3.5),.12,SILVER)
