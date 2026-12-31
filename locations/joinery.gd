extends "res://locations/stock.gd"
## A small family of workshop cabinets. Unfinished stock, the teller line
## and production furniture are cut from the same oak and enamel as home.
const Plan=preload("res://locations/plan.gd")
const EDGE:="ac7542"
const WALNUT:="b38365"
const SAND:="e3bc93"
const PINE:="f7d9ae"
const RUSK:="b44d24"
const LINEN:="e9dfc8"
const LAUREL:="2e6556"
const IRONS:="424b42"
const SHINE:="f7cc67"
const SHADE:="101918"
const HIDE:="40281c"

func top(w:float,d:float,y:float,tint:=PINE):
	box(0.,y-.074,0.,w-.037,.057,d-.031,WALNUT,OAK,.007)
	box(0.,y-.048,0.,w-.017,.021,d-.016,GOLD,BRASS,.004)
	box(0.,y-.022,0.,w,.044,d,tint,OAK,.009)
	box(0.,y-.057,d*.5-.007,w-.066,.009,.009,EDGE,BRASS,.002)

func drawer(x:float,y:float,z:float,w:float,h:float,tint:=BOTTLE,kind:=PAINT):
	box(x,y,z,w,h,.041,tint,kind,.005)
	if h>.24:
		box(x,y,z+.021,w-.049,h-.041,.006,DEEP if kind==PAINT else WALNUT,kind,.003)
		box(x,y,z+.024,w-.075,h-.064,.008,tint,kind,.003)
	handle(x,y+h*.207,z+.027,clampf(w*.563,.125,.516))
	if h>.156:
		box(x,y-.081*h,z+.032,.132,.04,.015,BRONZE,BRASS,.003)
		box(x,y-.081*h,z+.041,.108,.026,.003,LINEN,INK)
		box(x-.012,y-.079*h,z+.043,.063,.003,.001,"63584e",INK)

func base(w:float,d:float,h:float,cols:int,rows:int,paint:=BOTTLE,oak:=false):
	var step:=(w-.12)/cols
	var height:=(h-.253)/rows
	var rim:=d*.5-.086
	box(0.,.063,.0,w-.114,.126,d-.12,COAL,BLACK,.009)
	box(0.,.104,.0,w-.096,.037,d-.1,BRONZE,BRASS,.006)
	box(0.,(h+.002)*.5,-.029,w-.046,h-.214,d-.124,DEEP,PAINT,.011)
	box(0.,h*.5,rim-.051,w-.063,h-.225,.033,SHADE,INK)
	for i in cols:
		var at:float=(i+.5-cols*.5)*step
		for j in rows:
			drawer(at,.129+height*(j+.5),rim-.01,step-.018,height-.014,paint,OAK if oak else PAINT)
	for side in SIDES:
		box(side*(w*.5-.045),.49*h,rim-.004,.044,h-.214,.068,paint,OAK if oak else PAINT,.006)
		for y in [.123,h-.169]:
			box(side*(w*.5-.046),y,rim,.056,.083,.072,BRONZE,BRASS,.004)
			rivet(side*(w*.5-.046),y,rim+.036,.008,GOLD)
	top(w,d,h)

func crate(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,clasps:=false,readable:=false):
	var radius:=minf(.011,h*.117)
	var front:=z+d*.5
	box(x,y+h*.46,z,w-.009,h*.92,d-.009,tint,PAINT,radius)
	box(x,y+h*.761,z,w,h*.051,d,IRON,BLACK,.003)
	box(x,y+h*.875,z,w,h*.25,d,tint,PAINT,radius)
	if clasps:
		for v in SIDES:
			for i in 3:box(x+v*(w*.404-i*.027),y+h,z,.011,.008,d*.831,tint,PAINT,.003)
			box(x+v*w*.284,y+h*.75,front,w*.125,h*.426,.009,IRON,METAL,.002)
			box(x+v*w*.284,y+h*.663,front+.007,w*.103,h*.211,.018,"989786",METAL,.003)
			box(x+v*w*.123,y+h*.382,front,.024,.032,.037,DUSK,BLACK)
		box(x,y+h*.381,front+.025,w*.29,.025,.023,PAD,BLACK,.004)
	else:
		box(x,y+h*.477,front,w*.46,h*.28,.012,BRONZE,BRASS,.003)
		box(x,y+h*.476,front+.007,w*.396,h*.177,.004,LINEN,INK)
		box(x-w*.046,y+h*.488,front+.01,w*.251,h*.03,.002,"846242",INK)
		if readable:
			box(x-w*.092,y+h*.451,front+.01,w*.159,h*.013,.002,"846242",INK)
			box(x+w*.141,y+h*.472,front+.01,w*.044,h*.101,.002,EDGE,INK)

func bin(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,seed3:int):
	# The low front edge and the open mouth let the parts be seen while
	# standing over the rack. No stock count is represented by these bins.
	var front:=z+.5*d
	box(x,y+h*.143,z,w,h*.286,d,tint,PAINT,.004)
	box(x,y+h*.52,z-.453*d,w,h*.955,.083*d,tint,PAINT,.002)
	for side in SIDES:
		var u:=x+side*w*.468
		box(u,y+h*.502,z-d*.111,.065*w,h*.983,d*.772,tint,PAINT)
		box(u,y+h*.51,z+d*.316,.065*w,h*.613,d*.331,tint,PAINT)
		box(u,y+h,z-.108*d,.084*w,.016,d*.776,tint,PAINT,.002)
	box(x,y+h*.301,z,w*.886,.009,d*.833,"312d27",INK)
	for i in 5:
		var xx:float=x+w*(.088*sin(seed3+i*.88)+.124*(i-2))
		var zz:float=z+.19*d*cos(2.04*i+seed3)
		var high:float=h*(.207+(.231 if (i+seed3)%3==0 else .124))
		box(xx,y+h*.34+high*.47,zz,w*.132,high,d*.246,["6e685e","73583d","d2975a","474b45"][i%4],METAL)
	box(x,y+h*.375,front,w*.986,h*.443,.019,tint,PAINT,.003)
	box(x,y+h*.534,front+.013,w*.983,.021,.025,tint,PAINT,.003)
	box(x,y+h*.365,front+.012,w*.677,h*.129,.01,LINEN,INK)
	box(x-w*.067,y+h*.374,front+.018,w*.39,.005,.002,"6f675b",INK)

func volumes(x:float,y:float,z:float,amount:int,pitch:float,height:float):
	for i in amount:
		var h:float=height*(.887+.071*cos((i+7)*1.372))
		var xx:=x+(i-(amount-1)*.5)*pitch
		push(xx,y,z+.018*sin(i*.646))
		var spine:String=[JADE,DEEP,"ae662c","b69767","964633","475661"][i%6]
		box(0.,h*.5,.0,pitch*.961,h,.269,spine,CLOTH,.002)
		box(0.,h-.004,.0,pitch*.802,.009,.225,"d6bb89",INK)
		box(0.,h*.705,.135,pitch*.737,h*.263,.004,"d8bb88",INK)
		box(0.,h*.746,.139,pitch*.545,.005,.002,"6f5235",INK)
		box(0.,h*.676,.139,pitch*.37,.004,.002,"6f5235",INK)
		for m in 2:box(0.,.057+m*.012,.135,pitch*.99,.005,.003,GOLD,BRASS)
		pop()

func rack(w:float,d:float,levels:int,flavor:int,depth:=.47):
	var top_h:=.17+levels*depth+.13
	box(0.,top_h*.49,-d*.5+.038,w-.047,top_h-.104,.06,DEEP,PAINT)
	for u in SIDES:
		for v in SIDES:
			var x:=u*(w*.5-.033)
			box(x,top_h*.5,v*(d*.5-.026),.056,top_h,.061,IRON,METAL,.004)
			box(x,.068,v*(d*.5-.026),.076,.136,.079,BRONZE,BRASS,.004)
			if v>0.:
				for i in levels:rivet(x,.17+i*depth,d*.5+.005,.011)
	for i in levels+1:
		var y:=.17+i*depth
		box(0.,y-.029,0.,w-.047,.058,d-.047,PINE,OAK,.004)
		if i>0:
			box(0.,y-.072,d*.5-.093,w-.156,.039,.041,BRONZE,BRASS)
			box(0.,y-.079,d*.5-.073,w-.18,.014,.009,"ffce79",LIGHT)
		if i==levels:break
		var n:=clampi(floori(w/.344),2,8)
		if (flavor+i)%6==5:
			volumes(0.,y,0.,floori((w-.123)/.082),.082,depth*.83)
			continue
		for j in n:
			var step:=(w-.166)/n
			var xx:=(j-(n-1)*.5)*step
			if (flavor+i)%4==2:
				bin(xx,y,.025,step*.944,depth*.666,d*.832,ORANGE if (j+i)%3 else LAUREL,j+i*7)
			else:
				var k:=i+flavor+j
				crate(xx,y,.009,step*.949,depth*(.627 if k%3 else .741),d*.818,[LAUREL,BOTTLE,"aa7746",JADE][k%4],k%7==0)

func pilot(x:float,y:float,z:float,h:float,tint:String):
	push(x,y,z,0.,PI*.5)
	post(0.,0.,0.,h,.009,IRON,METAL,16)
	post(0.,.007,0.,h*.731,.012,tint,LIGHT,16,h*.577)
	pop()

func knob(x:float,y:float,z:float,r:float,theta:float,tint:=IRON):
	push(x,y,z,0.,PI*.5)
	post(0.,0.,0.,r*1.1,r*.201,BRONZE,BRASS,18)
	post(0.,r*.185,0.,r,r*.667,tint,PAINT,18,r*.921)
	push(0.,r*.851,0.,theta)
	box(0.,.001,-r*.613,.003,.002,r*.526,MILK,INK)
	pop()
	pop()

func crt(x:float,y:float,z:float,w:float,h:float,body:String):
	var d:=minf(.246,h*.729)
	box(x,y,z-d*.5,w,h,d,body,PAINT,.018)
	box(x,y,z-.011,w-.019,h-.021,.058,DEEP,BLACK,.013)
	box(x,y,z+.006,w-.047,h-.051,.048,"132625",POLISH,.012)
	box(x,y,z+.027,w-.072,h-.074,.013,"173834",POLISH,.004)
	box(x,y,z+.034,w-.083,h-.091,.005,"143c38",INK)

func dial(x:float,y:float,z:float,r:float,v:float,case_color:=IRON):
	push(x,y,z,0.,PI*.5)
	post(0.,0.,0.,r,.018,case_color,METAL,24)
	post(0.,.018,0.,r*.901,.006,"e6ce98",INK,24)
	for i in 11:
		push(0.,.024,0.,(i-5)*.342)
		box(0.,.0008,-r*.779,.004,.001,r*.145,IRON,INK)
		pop()
	push(0.,.026,0.,v)
	box(0.,.001,-r*.291,.004,.002,r*.981,"8f3a1c",INK)
	pop()
	post(0.,.026,0.,r*.112,.004,IRON,METAL,10)
	pop()

func label_strip(x:float,y:float,z:float,w:float,legend:String,tint:=BOTTLE):
	box(x,y,z,w,.128,.031,tint,PAINT,.009)
	box(x,y-.051,z+.016,w-.042,.006,.004,BRONZE,BRASS)
	stamp(x,y+.004,z+.021,legend,minf(.061,(w-.057)*1.457/legend.length()),LINEN)
