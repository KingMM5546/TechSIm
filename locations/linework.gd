extends "res://locations/joinery.gd"
## Indexed powered beds, guarded service bays and uncommitted staging
## furniture. All sizes are metres. The roller plane is local Y +0.927.
const LIP:="748586"
const RESIN:="e8e2cc"
const HONEY:="d98a3e"
const AQUA:="8ef7de"
const LIME:="d0f2a6"
const STRIP:="646964"
const GLASS:="87a39f"
const NAME:="16332e"
const UNIT:="e2bc79"
const BED:=.896
const BELT:=.038
const CUT:=.055
const MARKS:=[.0,.16,.32,.5,.69,.881]
const SCENES:=["TRANSFER","PRECISION","FLIGHT"]
const ACCENTS:=[LAUREL,"3b636c","5c625a"]

func stand(w:float):
	box(.0,.107,.0,w-.088,.157,1.114,IRON,METAL,.01)
	box(.0,.472,.0,w-.028,.673,1.139,BOTTLE,METAL,.016)
	box(.0,.814,.0,w,.112,1.217,"7c8880",METAL,.009)
	box(.0,.878,.0,w-.017,.036,1.203,"424c4a",METAL,.006)
	for side in SIDES:
		push(0.,0.,0.,PI if side<0 else .0)
		for j in 4:
			var p:=w*((j+.5)*.25-.5)
			var tint:=JADE if j%2==0 else LAUREL
			box(p,.458,.573,w*.25-.024,.544,.044,DEEP,PAINT,.011)
			box(p,.458,.594,w*.25-.064,.503,.014,tint,PAINT,.006)
			handle(p,.611,.601,.263)
			for i in 5:box(p,.278+.022*i,.602,.389,.008,.004,"172b26",INK)
		box(.0,.849,.612,w-.066,.037,.019,BRONZE,BRASS,.003)
		for s in SIDES:
			var x:=s*(w*.5-.105)
			post(x,.0,.497,.069,.18,LIP,METAL,10)
			post(x,.0,.497,.076,.037,COAL,BLACK,10)
			box(x,.502,.586,.062,.632,.072,LIP,METAL,.006)
			rivet(x,.778,.626,.012)
			rivet(x,.237,.626,.012)
		pop()

func jacks():
	for j in 3:
		push((j-1)*3.41,.0,.0)
		stand(3.403)
		pop()

	for u in SIDES:
		push(u*5.095,.0,.0,u*PI*.5)
		# Removable motor-end cover, grille and a protected service pull.
		box(0.,.483,.0,1.054,.584,.048,IRON,METAL,.014)
		box(0.,.483,.018,.992,.523,.029,LAUREL,PAINT,.009)
		box(.215,.467,.034,.369,.347,.019,DEEP,PAINT,.009)
		for i in 9:box(.215,.342+i*.032,.048,.297,.016,.021,LIP,METAL,.004)
		box(-.24,.523,.036,.372,.189,.026,"102222",BLACK,.006)
		handle(-.241,.551,.041,.297)
		for i in 4:box(-.319+.048*i,.336,.038,.034,.014,.012,BRONZE,BRASS)
		for j in SIDES:
			rivet(j*.459,.682,.037,.012,LIP)
			rivet(j*.459,.278,.037,.012,LIP)
		pop()

func staging(number:int):
	for i in 3:
		var x:float=(i-1)*3.41
		push(x,.0,.0)
		box(.0,.913,.0,3.401,.034,1.196,PINE,OAK,.006)
		box(.0,.935,.0,3.227,.02,.936,"284740",LEATHER,.004)
		if (number+i)%3==0:
			crate(-.589,.945,.0,1.184,.431,.741,LAUREL,true)
			crate(-.625,1.376,-.028,.797,.245,.554,ORANGE,true)
			for j in 3:bin(.373+j*.371,.945,.027,.339,.243,.49,ORANGE if j%2 else JADE,i*3+j)
		elif (number+i)%3==1:
			for j in 2:
				crate(-1.166+j*.539,.946,-.198,.498,.314,.421,BOTTLE)
				crate(-1.166+j*.539,.946,.239,.498,.223,.373,ORANGE,true)
			_manual_clamp(.341,-.125)
			crate(1.106,.946,.066,.606,.317,.608,IRON)
		else:
			crate(-1.189,.946,.073,.686,.31,.547,HONEY,true)
			_manual_clamp(-.436,-.066)
			for j in 3:
				var at:=.244+j*.396
				crate(at,.946,.0,.381,.271,.684,JADE)
				if j%2==0:crate(at,1.217,.0,.381,.243,.684,DEEP)
		for u in SIDES:
			push(0.,0.,0.,.0 if u>0 else PI)
			label_strip(.0,.772,.639,.981,"BAY  %02d  /  %s"%[i+1,SCENES[number]])
			pop()
		pop()

func _manual_clamp(x:float,z:float):
	box(x,.967,z,.591,.041,.478,LIP,METAL,.006)
	box(x,.998,z,.56,.034,.419,COLD3,BLACK)
	for u in SIDES:
		box(x+.228*u,1.037,z,.052,.082,.318,IRON,METAL,.007)
		box(x+.228*u,1.081,z,.053,.024,.298,GOLD,BRASS,.003)
		post(x+.228*u,1.097,z,.024,.057,STEEL3,METAL,10)

const COLD3:="202e30"
const STEEL3:="a0aba7"

func powered(length:float,pairs:int,row:int):
	# Work carriers are wider than the roller opening and sit on the belt.
	var accent:String=ACCENTS[row]
	var wide:=length>4.
	var ends:=length*.5
	box(.0,BED+.011,.089,length,.027,.564,"405453",METAL)
	box(.0,BED+.024,.089,length-.016,.021,.441,"202b2b",BLACK)
	for v in SIDES:
		box(.0,BED+.036,.089+.247*v,length-.031,.053,.046,LIP,METAL,.006)
		box(.0,BED+.068,.089+.249*v,length-.051,.011,.02,CHROME3,METAL)
		for i in (39 if wide else 12):
			var px:=length*((i+.5)/(39. if wide else 12.)-.5)
			box(px,BED+.056,.089+.279*v,.042,.029,.029,IRON,METAL)
	for u in SIDES:
		var x:float=(ends-.141)*u
		box(x,.967,.095,.251,.134,.614,accent,PAINT,.017)
		box(x,1.016,.095,.233,.063,.59,RESIN,PAINT,.015)
		for j in 3:box(x+.04*(j-1),1.049,.095,.015,.006,.407,IRON,METAL)
		for j in 4:
			var px:float=(ends-.38-j*.123)*u
			post(px,.898,-.463,.049,.148,IRON,METAL,12)
			post(px,1.043,-.463,.046,.021,BRONZE,BRASS,12)
	if not pairs:
		_parcel_portal(0.,false,0)
		return
	for i in pairs:
		var cx:=((i-1)*3.41 if wide else .0)
		push(cx,.0,.0)
		if wide:
			_guarded_cell(row,i)
		else:
			_guarded_corner()
		pop()
	if wide:
		for i in 2:_parcel_portal((i-.5)*3.41,true,i)

const CHROME3:="bcbeb4"

func _guarded_cell(row:int,i:int):
	# Polycarbonate viewing panel sits outside the swept tool volume.
	var tint:String=ACCENTS[row]
	for u in SIDES:
		var x:=1.312*u
		for v in SIDES:
			var z:=v*.645
			box(x,1.491,z,.047,1.284,.052,LIP,METAL,.005)
			box(x,1.458,z+v*.028,.023,1.141,.012,tint,PAINT)
			box(x,.951,z,.082,.207,.081,tint,PAINT,.006)
			box(x,2.071,z,.085,.139,.079,IRON,METAL,.009)
			pipe(Vector3(x,1.814,z),Vector3(x,2.064,z-.25*v),.016,STEEL3,METAL)
		box(x,2.104,.0,.054,.064,1.346,LIP,METAL,.006)
	for side in SIDES:
		var z:=side*.642
		box(.0,2.107,z,2.614,.072,.051,CHROME3,METAL,.005)
		box(.0,.943,z,2.591,.054,.049,tint,METAL,.005)
		face(Vector3(-1.294,.977,z),Vector3(1.294,.977,z),Vector3(1.294,2.085,z),Vector3(-1.294,2.085,z),BACK,GLASS,CLEAR)
		for u in SIDES:
			for h in [1.066,1.986]:
				box(u*1.242,h,z,.118,.066,.018,CHROME3,METAL,.003)
				box(u*1.242,h,z+.015,.033,.016,.019,IRON,METAL,.002)
		box(.0,2.064,z-.025*side,2.416,.018,.03,"c1f8eb",LIGHT)
	# Machine identifiers and operation stations remain legible at arm's reach.
	box(-.733,2.071,.668,.927,.187,.041,tint,PAINT,.009)
	var process:String=["INBOUND","REPAIR","VERIFY"][i]
	stamp(-.733,2.071,.693,"%s  /  %d%d"%[process,row+1,i+1],.068,MILK)
	_tower(-1.31,2.116,-.635)
	for u in SIDES:
		var x:=u*1.068
		box(x,1.222,-.47,.294,.584,.241,tint,METAL,.011)
		box(x,1.226,-.342,.25,.519,.028,IRON,PAINT,.006)
		for j in 7:box(x,1.194+.037*j,-.324,.192,.016,.009,"6e8178",METAL)
		dial(x,1.078,-.332,.066,u*.23)
		for j in 3:post(x+.069*(j-1),1.508,-.473,.023,.126,BRONZE,BRASS,12)
	# Colour-coded return totes outside the window on the service end.
	if row==1:
		# Collimated verification gate for the field instruments.
		for u in SIDES:
			post(u*.82,.906,.364,.048,.619,STEEL3,METAL,14)
			post(u*.82,1.519,.364,.067,.11,tint,METAL,16)
			box(.821*u,1.563,.366,.157,.127,.219,RESIN,PAINT,.009)
			pilot(.821*u,1.576,.476,.026,AQUA)
	elif row==2:
		# Vacuum line for the orbital instrument cradle.
		for u in SIDES:
			push(.94*u,1.827,-.426)
			ring(.0,-.196,.0,.11,.024,.052,BRONZE,BRASS,20)
			post(.0,-.155,.0,.078,.301,LIP,METAL,16)
			for j in 5:ring(.0,-.113+j*.057,.0,.095,.022,.027,IRON,METAL,16)
			hose([Vector3(.0,.134,.0),Vector3(.0,.18,-.097),Vector3(-.083*u,.202,-.171),
				Vector3(-.254*u,.239,-.174)],.018,HONEY,BLACK,4)
			pop()

func _guarded_corner():
	for u in SIDES:
		var x:=u*1.179
		box(x,1.492,-.51,.062,1.163,.074,BRONZE,BRASS,.004)
		box(x,1.548,.539,.048,1.256,.053,LIP,METAL,.004)
		box(x,2.102,.012,.061,.081,1.097,BOTTLE,METAL,.005)
		box(x,.953,.538,.089,.12,.067,IRON,METAL,.005)
	box(0.,2.104,.538,2.408,.087,.064,JADE,METAL,.005)
	box(0.,2.059,.519,2.21,.024,.058,"fff4bd",LIGHT)
	face(Vector3(-1.18,.99,.537),Vector3(1.18,.99,.537),Vector3(1.18,2.061,.537),
		Vector3(-1.18,2.061,.537),BACK,GLASS,CLEAR)
	_tower(-1.178,2.127,-.537)

func _tower(x:float,y:float,z:float):
	post(x,y,z,.049,.139,IRON,METAL,12)
	post(x,y+.129,z,.093,.112,BOTTLE,PAINT,16)
	post(x,y+.236,z,.078,.062,AMBER3,LIGHT,16)
	post(x,y+.302,z,.081,.041,IRON,METAL,16,.069)

const AMBER3:="c58b42"

func _parcel_portal(x:float,wide:bool,_index:int):
	var h:=1.478 if wide else 1.678
	var w:=.129 if wide else .312
	for u in SIDES:
		if not wide and u>0.:continue
		var z:=.085+u*.417
		box(x,(h+.907)*.5,z,w,h-.894,.112,LIP,METAL,.009)
		box(x,(h+.938)*.5,z+u*.069,w-.036,h-1.071,.039,JADE,PAINT,.009)
		box(x,h-.063,z,w+.036,.125,.161,IRON,METAL,.009)
		box(x,h-.028,z+.091*u,w-.009,.015,.025,AQUA,LIGHT)
	box(x,h,.092,w+.028,.142,.979,RESIN,PAINT,.017)
	box(x,h-.07,.092,w-.026,.026,.75,AQUA,LIGHT)
	if not wide:
		# Cantilevered label reader faces the technician. Its open side
		# leaves a clear view of the item crossing the weighing bed.
		for u in SIDES:
			beam(Vector3(x+.091*u,h-.351,-.299),Vector3(x+.091*u,h-.062,.011),.037,.038,LIP,METAL,.004)
		box(x,h-.029,.582,.302,.189,.091,BOTTLE,PAINT,.017)
		box(x,h-.026,.636,.263,.118,.026,IRON,BLACK,.007)
		for j in 8:box(x+(j-3.5)*.024,h-.021,.651,.014,.064 if j%3 else .041,.006,AQUA if j!=5 else HONEY,LIGHT)
		post(x,h-.14,.09,.107,.079,IRON,METAL,22)
		post(x,h-.166,.09,.085,.034,"275257",POLISH,22)
		ring(x,h-.17,.09,.067,.012,.011,AQUA,LIGHT,20)
		box(x,h+.069,.08,.203,.099,.524,LAUREL,PAINT,.009)
		for i in 5:box(x,h+.119,.08+.048*(i-2),.177,.014,.022,LIP,METAL)

func ridges(length:float):
	var n:=floori(length/.142)
	for i in n:box((i-n*.5)*.142,.932,.089,.022,.003,.428,"6f7772",METAL)

func skid():
	box(0.,.009,.0,.509,.018,.414,IRON,METAL,.006)
	box(0.,.022,.0,.491,.014,.399,"485453",METAL,.004)
	box(0.,.031,.0,.462,.008,.354,"292f2a",BLACK,.003)
	for u in SIDES:
		for v in SIDES:
			box(u*.216,.041,v*.151,.045,.029,.048,HONEY,PAINT,.004)
			post(u*.216,.054,v*.151,.009,.006,IRON,METAL,8)
	box(.0,.019,.208,.254,.017,.014,AQUA,LIGHT)

func instrument_case(tier:int):
	# A shock-insulated transit case for the insured carrier, in each
	# department's finish. The open bench never creates a second copy.
	var tint:String=["264c43","c36426","496462","c8ab62"][tier]
	box(.0,.068,.0,.393,.068,.268,tint,PAINT,.009)
	box(.0,.106,.0,.389,.015,.261,COAL,BLACK,.005)
	box(.0,.125,.0,.395,.037,.269,tint,PAINT,.006)
	for u in SIDES:
		for i in 3:box(u*(.184-i*.016),.14,.0,.008,.021,.224,IRON,METAL,.002)
		box(u*.123,.093,.136,.039,.054,.008,CHROME3,METAL,.003)
	box(.0,.145,.0,.198,.004,.124,"eddab5",INK)
	for i in 10:box(-.073+i*.016,.149,.009,.008 if i%2 else .003,.004,.056,COAL,INK)

func corner_cupboards():
	base(3.071,1.215,.896,4,3,BOTTLE)
	box(.0,1.596,-.571,3.028,1.436,.068,"b1845c",OAK,.008)
	box(.0,2.299,-.302,3.046,.119,.584,"d8b082",OAK,.008)
	for u in SIDES:
		box(u*1.491,1.739,-.423,.059,1.731,.332,BOTTLE,PAINT,.009)
		box(u*1.431,1.487,-.437,.109,1.089,.122,"604530",OAK,.005)
	box(.0,2.243,-.097,2.879,.016,.061,"ffd792",LIGHT)
	for j in 5:
		var x:float=(j-2)*.578
		crate(x,2.363,-.287,.542,.301,.441,ORANGE if j==4 else JADE,j in [0,4])
	signboard(0.,2.349,.031,2.064,.239,"AUTOMATION",BOTTLE,MILK,.543)
	for side in SIDES:
		for i in 2:
			bin((.838+i*.283)*side,1.811,-.449,.267,.262,.197,ORANGE if i%2 else LAUREL,i)
		box(1.014*side,1.77,-.436,.627,.048,.231,DEEP,PAINT,.005)

func corner_idle():
	box(0.,.915,.0,2.751,.038,.869,BOTTLE,LEATHER,.006)
	crate(-.749,.936,-.047,.836,.381,.632,ORANGE,true)
	crate(-.766,1.319,-.038,.682,.258,.523,LAUREL,true)
	bin(.167,.938,-.248,.577,.259,.334,BOTTLE,2)
	crate(.892,.938,-.012,.493,.339,.551,DEEP)
	_manual_clamp(.038,.19)

func controls(pine:bool):
	if not pine:
		base(1.69,.838,.906,2,3,COLD3)
		box(0.,1.448,-.143,1.552,1.112,.373,BOTTLE,METAL,.031)
		box(.0,1.569,.041,1.457,.974,.049,COLD3,METAL,.02)
		signboard(.0,2.131,-.116,1.586,.261,"AUTOMATION",DEEP,MILK)
		for side in SIDES:
			box(.732*side,1.493,.037,.065,.856,.046,LIP,METAL,.005)
			for h in [1.123,1.831]:rivet(.736*side,h,.067,.011)
		push(0.,1.576,.056)
	else:
		# Hold the readout in front of the service table and below the
		# viewing window, clear of the actual payload and command arms.
		push(.0,.811,.603)
	box(.0,.0,.0,1.341,.521,.064,RESIN,PAINT,.019)
	box(.0,.0,.036,1.293,.488,.027,DEEP,PAINT,.012)
	box(.0,.0,.064,1.22,.442,.046,"0b201f",POLISH,.008)
	box(.0,.031,.093,1.118,.004,.001,"5a887a",INK)
	box(.0,-.152,.089,1.142,.049,.008,"314b42",INK)
	pop()
	if pine:return
	box(.0,1.064,.203,1.454,.167,.341,BONE,PAINT,.026)
	for j in 6:
		var x:float=(j-2.5)*.143
		box(x,1.144,.234,.112,.064,.139,COLD3,PAINT,.009)
		box(x,1.183,.234,.096,.024,.123,ORANGE if j==5 else LAUREL,PAINT,.006)
		box(x,1.196,.241,.038,.005,.043,BONE,INK)
		box(x,1.081,.369,.106,.061,.013,DEEP,PAINT,.006)
		for k in 2:box(x+(k-.5)*.037,1.078,.377,.027,.008,.005,BRONZE,BRASS)
	for side in SIDES:
		box(.591*side,.894,.093,.113,.282,.116,LIP,METAL,.009)
		rivet(.606*side,.949,.149,.017,CHROME3)
		box(.606*side,1.324,.077,.112,.108,.117,IRON,METAL,.012)
	knob(-.577,1.071,.369,.073,.459,CHROME3)
	knob(.577,1.071,.369,.073,.581,CHROME3)

func lamp():
	box(.0,.0,.0,1.127,.029,.004,AQUA,LIGHT)

func beacon():
	post(.0,.244,.0,.083,.055,AQUA,LIGHT,16)
	post(.0,.151,.0,.091,.082,AQUA,LIGHT,16)
