"""Populate the ImageGen board pattern with machined plated holes, surface mounts,
a keyed battery socket, a matching latch and a separate pair of removable motors.
Centimetres in the bench frame. The same board mesh is seen through the microscope.
"""
from arc_common import *
import sys

SX,SZ=.00579,.00608
def point(u,v):return ((u-960)*SX,(v-410)*SZ-.92)
def xy(u,v):return np.asarray(point(u,v))
def cub(u,v):return [*point(u,v)]
def board_uv(coords):return (coords[:,[0,2]]-[0,-.92])/[SX*1920,SZ*819]+[.5,410/819]
def chip_label(f,key,text,w=256,h=256):
    return labelmat(f,key,(w,h),'2d2e31','ddd9c2',text,.41,'consolab',.66)

class Devices:
    def __init__(self):
        f=self.f=File()
        self.gold=f.material('ENIG finish','f2b848',.796,.241,normal=pebbles(128,.22))
        self.solder=f.material('SAC305','ded8cf',.82,.247,normal=pebbles(197,.167))
        self.pin=f.material('Formed tin','c5c3bc',.856,.245)
        self.jet=f.material('Black epoxy','252629',.034,.551,normal=pebbles(216,.358))
        self.plastic=f.material('PA66','f8efd6',.012,.394,normal=pebbles(197,.24))
        self.shadow=f.material('Contact relief','342e28',.095,.63)
        self.warm=f.material('Polyamide internal','be9c65',.08,.542)
        self.char=f.material('Ferrite','49494a',.061,.639,normal=pebbles(181,.31))
        self.tan=f.material('MLCC ceramic','c98e4a',.101,.43)
        self.earth=f.material('Laminate edge','b49551',.17,.51)
        self.mask=f.material('Solder mask','12513a',.018,.451)
        self.dark=f.material('Unlit via','101615',.04,.84)
        self.alu=f.material('Brushed alloy','c8bda9',.776,.398,normal=satin(256))
        self.tape=f.material('Polyimide','c88015',.52,.21,normal=pebbles(196,.24))
        self.battery=f.material('Sleeve','27272a',.155,.48,normal=pebbles(221,.512))
        self.tread=f.material('Mount sleeve','343433',.012,.71,normal=pebbles(162,.78))
        self.red=f.material('Positive','d33927',.023,.39)
        self.e1=chip_label(f,'Current shunt','221',178,92)
        self.e2=chip_label(f,'Pull up','103',178,92)

    def mount(self,p,u,v,w,d,mat,number=0):
        # Reflowed capacitors and resistors are built in their principal axis.
        x,z=point(u,v)
        L,B=w*SX,d*SZ
        rot=None
        if B>L:L,B,rot=B,L,ry(pi/2)
        base=p.sub((x,.597,z),rot)
        h=min(B*.68,.126)
        for k in [-1,1]:
            base.box(self.solder,(k*L*.379,h*.179,0),(L*.251,h*.371,B*1.051),min(.026,L*.061))
            base.box(self.pin,(k*L*.318,h*.531,0),(L*.198,h*.972,B*.899),min(.026,L*.078))
        if mat==self.jet:h*=.72
        base.box(mat,(0,h*.61,0),(L*.575,h,B*.863),min(.025,h*.17))
        if number and L>.202:base.plate(self.e1 if number%2 else self.e2,(0,h*1.119,0),L*.485,B*.57)

    def package(self,p,u,v,w,d,leads,rows=2,tall=.182,metal=False,id=None):
        x,z=point(u,v)
        g=p.sub((x,.598,z))
        W,D=w*SX,d*SZ
        bevelrect(g,self.alu if metal else self.jet,(0,.057+tall*.5,0),(W,tall,D),min(.043,W*.09),.028,steps=4,top=id)
        if not metal:
            g.cyl(self.dark,(-W*.349,.058+tall,D*.361),min(.052,.077*W),.006,24,.002)
            g.cyl(self.char,(-W*.349,.062+tall,D*.361),min(.043,.064*W),.005,24,.001)
        for side in range(rows):
            a=g.sub(R=ry(side*pi if rows==2 else side*pi*.5))
            wide,deep=(W,D) if rows==2 or side%2==0 else (D,W)
            pitch=.91*deep/leads
            width=.476*pitch
            for i in range(leads):
                q=a.sub((wide/2-.021,0,(i-(leads-1)*.5)*pitch))
                toe=.19 if leads<=6 else .138
                q.box(self.solder,(toe*.732,.02,0),(toe*.775,.046,width*1.345),.017)
                # Gull-wing lead bent from the package and seated in a raised solder fillet.
                y=.054+tall*.43
                contact=[[0,y],[toe*.36,y],[toe*.495,y-.009],[toe*.608,.071],[toe*.777,.056],[toe,.055]]
                for (x0,y0),(x1,y1) in zip(contact,contact[1:]):
                    q.box(self.pin,((x0+x1)*.5,(y0+y1)*.5,0),(math.hypot(x1-x0,y1-y0)+.008,.025,width),.003 if leads<=6 else 0,rz(math.atan2(y1-y0,x1-x0)))
    def pcb(self,source):
        p=Part(self.f,'PCB')
        tex=self.f.material('R1 mask artwork','ffffff',.136,.396,albedo=source,normal=pebbles(1024,.22),normal_scale=.36,quality=98)
        # Board contour follows the routed castellations, edge connector and mounting clearances.
        path=[(25,470),(45,467),(57,455),(66,440),(65,422),(55,408),(40,400),(78,289),(85,278),(95,273),(122,272),(141,264),(149,253),(180,156),(190,136),(214,111),(235,100),(275,94),(324,90),(434,90),(447,94),(459,109),(470,121),(485,126),(501,124),(516,116),(524,95),(538,80),(608,80),(624,76),(635,64),(642,54),(795,54),(802,44),(802,25),(1121,25),(1121,46),(1129,55),(1275,55),(1285,61),(1296,77),(1310,81),(1380,81),(1392,90),(1401,114),(1411,122),(1428,125),(1441,122),(1454,114),(1467,94),(1484,90),(1597,90),(1659,94),(1693,108),(1718,128),(1731,147),(1767,251),(1777,266),(1793,271),(1817,271),(1835,282),(1875,399),(1860,411),(1852,428),(1855,447),(1869,462),(1891,468),(1891,605),(1887,613),(1854,648),(1845,652),(1820,655),(1801,660),(1786,675),(1746,726),(1727,741),(1712,744),(1553,744),(1542,738),(1538,722),(1526,709),(1507,704),(1490,709),(1479,723),(1475,739),(1462,744),(1234,744),(1212,741),(1198,730),(1155,659),(1134,629),(1112,610),(1092,600),(1053,591),(856,591),(828,596),(803,606),(781,620),(759,648),(708,728),(696,739),(680,744),(451,744),(441,738),(435,718),(420,707),(405,706),(390,713),(382,729),(377,741),(368,744),(205,744),(188,741),(170,727),(140,686),(122,670),(101,658),(68,653),(30,616),(25,601)]
        outline=[point(*q) for q in path]
        mounts=[(250,155),(1674,155),(518,686),(1398,686)]
        holes=[circle(*point(u,v),.095,32) for u,v in mounts]
        p.extrude(self.earth,outline,.409,.594,holes,tex,board_uv,self.mask,smooth=True)
        for u,v in mounts:
            x,z=point(u,v)
            p.lathe(self.gold,(x,.594,z),[(.193,-.003),(.183,.015),(.115,.018),(.096,.01),(.096,-.184),(.12,-.195),(.18,-.198)],40)
        for u,v in [(188,686),(191,206),(750,602),(869,388),(889,390),(870,409),(889,408),(942,195),(960,195),(980,195),(1108,371),(1108,390),(1125,371),(1125,391),(1073,261),(1091,261),(1219,470),(1256,515),(1378,541),(1396,541),(1381,566),(1399,565),(1551,303),(1612,584),(1788,297),(1811,297),(1790,325),(1810,325),(1827,395),(1744,458),(1598,680),(1445,724),(1453,487),(1607,397),(1122,567),(1082,191),(875,556),(856,558),(965,558),(983,558),(996,558),(1013,558),(711,704),(499,223),(562,240),(574,236),(592,286),(527,485),(585,689),(432,608),(334,540),(196,492),(273,425)]:
            x,z=point(u,v)
            p.cyl(self.gold,(x,.597,z),.037,.009,16,.003)
            p.cyl(self.dark,(x,.602,z),.019,.011,16,.003)
        for i in range(19):
            x,z=point(834+14.167*i,54)
            p.box(self.gold,(x,.603,z),(.057,.022,.331),.006)
        drive=Image.new('RGB',(512,512),'#252629')
        pen=ImageDraw.Draw(drive)
        for y,text,sz in [(120,'A R C',67),(216,'MX4F1816',48),(285,'CANOPY  03',35),(349,'Z48 237  11',26)]:
            pen.text((256,y),text,anchor='mm',font=font(sz),fill='#968e80')
        die=self.f.material('Laser etch','ffffff',rough=.622,albedo=drive,normal=pebbles(256,.26))
        self.package(p,667,367,213,222,20,4,.153,id=die)
        self.package(p,1652,385,89,125,4,2,.175)
        self.package(p,1565,595,45,78,3,2,.148)
        self.package(p,318,314,137,156,8,4,.219,True)
        self.package(p,475,281,81,74,6,4,.118)
        self.package(p,392,571,67,56,2,2,.108)
        self.package(p,279,687,69,49,3,2,.094)
        for u,v,tag in [(1668,564,'1R0'),(193,548,'2R2')]:
            id=chip_label(self.f,'Shielded inductor '+tag,tag)
            x,z=point(u,v)
            p.box(self.solder,(x,.641,z),(.547,.111,.532),.042)
            bevelrect(p,self.char,(x,.764,z),(.486,.286,.498),.09,.031,top=id)
        for u,v,w,h in [(84,557,42,67),(156,458,64,34),(182,247,23,47),(222,248,25,49),(278,533,46,72),(376,645,84,59),(472,571,45,69),(416,377,30,58),(323,124,20,40),(346,124,19,40),(398,153,56,84),(491,170,29,35),(550,171,22,37),(574,172,22,37),(621,152,20,42),(729,77,54,27),(627,651,36,67),(522,627,50,22),(171,626,19,48),(1300,185,29,25),(1166,95,25,38),(1109,235,44,25),(1352,160,46,80),(1427,153,52,28),(1465,248,88,43),(1586,264,71,47),(1666,269,78,46),(1538,399,28,58),(1259,454,36,61),(1299,487,19,39),(1297,590,40,23),(1356,619,57,34),(1284,647,38,67),(1451,618,87,46),(1482,573,48,23),(1648,655,54,28),(1742,557,42,73),(1833,553,45,66),(1787,579,23,41),(1774,628,22,35),(1711,663,20,36),(1660,698,40,22),(1744,637,23,50),(1422,513,24,42),(1093,556,18,33),(970,487,15,36),(991,487,15,36)]:
            self.mount(p,u,v,w,h,self.tan)
        for i,(u,v,w,h) in enumerate([(1726,219,42,19),(1656,215,55,29),(1538,149,115,74),(1334,229,45,25),(1283,146,49,27),(1226,95,26,47),(1113,197,44,24),(1598,492,44,24),(1573,532,44,21),(1573,651,45,27),(1486,520,55,29),(1430,565,22,34),(1324,654,17,46),(1215,663,39,24),(778,568,46,29),(713,650,23,47),(530,573,54,27),(472,519,38,20),(398,441,43,22),(389,515,61,29),(446,655,23,43),(328,577,25,44),(123,619,47,22),(215,642,24,46),(350,186,24,40),(566,114,24,44),(300,222,15,39)]):
            self.mount(p,u,v,w,h,self.alu if i==2 else self.jet,i)
        # Two exposed test points, separate from the plug, on the battery side of the circuit.
        for u,k in [(1181,'+'),(1246,'-')]:
            x,z=point(u,282)
            p.cyl(self.gold,(x,.607,z),.083,.026,24,.01)
            p.cyl(self.solder,(x,.618,z),.056,.017,24,.006)
        for s in [-1,1]:
            x,z=point(1396+s*97,372)
            for d in [-.207,.207]:
                p.box(self.solder,(x,.671,z+d),(.154,.139,.272),.034)
                p.box(self.pin,(x,.742,z+d),(.137,.065,.194),.022)
        for side in [-1,1]:
            for i in [0,1]:
                p.cyl(self.gold,(side*(4.14+i*.254),.613,.956),.089,.043,24,.013)
        self.socket(p)
        p.flush()
    def socket(self,p):
        x,z=point(1396,372)
        c=p.sub((x,.991,z))
        s=self.plastic
        bevelrect(c,s,(0,-.316,0),(1.03,.138,.825),.064,.029)
        c.box(self.warm,(0,-.241,0),(.789,.017,.682),.008)
        c.box(s,(0,-.01,-.349),(1.026,.664,.143),.044)
        c.box(s,(0,.244,-.179),(1.022,.138,.439),.046)
        c.box(s,(0,.314,-.291),(.296,.137,.241),.043)
        c.box(s,(0,.241,.024),(.393,.101,.151),.024)
        for a in [-1,1]:
            bevelrect(c,s,(.451*a,-.009,.013),(.135,.642,.838),.048,.037)
            c.box(s,(.414*a,.237,.169),(.159,.129,.367),.026)
            c.box(self.warm,(.379*a,-.08,.055),(.014,.303,.368),.007)
            c.box(self.gold,(.178*a,-.043,-.001),(.069,.103,.582),.014)
            c.box(self.gold,(.178*a,-.05,.29),(.057,.087,.05),.017)
            c.box(self.pin,(.446*a,-.36,-.466),(.238,.071,.173),.016)
            c.box(self.solder,(.453*a,-.328,-.492),(.172,.075,.167),.031)
    def plug(self):
        g=Part(self.f,'Plug')
        s=self.plastic
        bevelrect(g,s,(0,-.027,.038),(.701,.384,.584),.059,.028)
        g.box(s,(0,.156,-.01),(.12,.073,.459),.027)
        g.box(s,(0,.198,.011),(.113,.035,.222),.016)
        for a in [-1,1]:
            g.box(s,(.267*a,.161,.003),(.098,.042,.446),.014)
            g.box(self.warm,(.168*a,.165,-.098),(.079,.022,.165),.012)
            g.box(self.shadow,(.178*a,-.037,-.257),(.117,.138,.019),.009)
            g.box(self.gold,(.178*a,-.043,-.266),(.048,.075,.009))
        g.box(s,(0,.003,.254),(.777,.467,.138),.034)
        for a in [-1,1]:
            g.box(self.shadow,(.168*a,-.038,.332),(.194,.203,.019),.009)
            g.cyl(self.warm,(.168*a,-.038,.347),.093,.029,24,.007,rx(pi/2))
        g.flush()
    def motor(self):
        p=Part(self.f,'Motor')
        q=p.sub(R=rx(pi/2))
        q.lathe(self.alu,(0,0,0),[(0,-1.126),(.674,-1.126),(.75,-1.097),(.776,-1.05),(.776,.907),(.751,.965),(.687,1.006),(.673,1.008),(0,1.008)],48)
        for z in [-.984,.864]:
            q.cyl(self.pin,(0,z,0),.781,.075,42,.018)
        q.cyl(self.tread,(0,-.061,0),.787,.592,48,.019)
        q.cyl(self.pin,(0,-1.155,0),.404,.126,32,.047)
        q.cyl(self.char,(0,-1.238,0),.257,.069,28,.022)
        q.cyl(self.solder,(0,-1.576,0),.094,.712,28,.013)
        q.cyl(self.alu,(0,-1.68,0),.257,.429,28,.023)
        # Offset stamped inertia weight; a full cylinder would not vibrate.
        q.lathe(self.alu,(0,-1.68,0),[(.186,-.207),(.66,-.207),(.708,-.168),(.708,.17),(.661,.208),(.183,.208)],36,angle=pi,start=.26)
        for a in [.26,pi+.26]:
            q.box(self.alu,(.427*cos(a),-1.68,.427*sin(a)),(.521,.384,.038),.016,ry(-a))
        q.cyl(self.jet,(0,1.049,0),.673,.18,40,.042)
        q.cyl(self.solder,(0,1.14,0),.152,.104,24,.023)
        for side in [-1,1]:
            q.cyl(self.warm,(.419*side,1.124,0),.138,.098,20,.021)
            q.cyl(self.gold,(.419*side,1.227,0),.067,.188,22,.024)
            q.box(self.gold,(side*.412,1.281,.117),(.12,.081,.263),.025)
        p.flush()
    def battery_pack(self):
        p=Part(self.f,'Pack')
        im=Image.new('RGB',(1104,667),'#28292b')
        d=ImageDraw.Draw(im)
        pale='#dedbcf';dim='#b9b8af'
        def line(x,y,s,n,bold=False):
            d.text((x,y),s,font=font(n,'arialbd' if bold else 'consola'),fill=pale if bold else dim)
        line(69,52,'A R C',71,True)
        line(461,65,'R1   /   LP 653448',49,True)
        d.line((69,159,1029,159),width=2,fill=dim)
        line(69,187,'3.7 V     950 mAh     3.52 Wh',55,True)
        line(71,279,'RECHARGEABLE LI-ION POLYMER CELL',37)
        line(71,352,'Do not bend, puncture or short.',32)
        line(71,398,'Use approved charger only.',32)
        line(842,322,'Li-ion',53,True)
        line(855,395,'+   −',47,True)
        bar(d,72,489,754,76,pale,'AR1S 091 324 009136')
        line(71,575,'AR1S    091  324  009136',33)
        tex=self.f.material('LP653448 print','ffffff',.08,.548,im,normal=pebbles(513,.25))
        bevelrect(p,self.battery,(-.079,0,0),(4.852,.758,2.902),.224,.152)
        p.rounded(tex,(-.112,.377,0),(4.266,.013,2.566),.142,steps=8,top=tex)
        bevelrect(p,self.tape,(2.245,.002,0),(.371,.745,2.831),.112,.099)
        for z in [-1.1,-.886,-.417,.069,.492,.651,1.14]:
            p.box(self.tape,(2.244,.367,z),(.266,.019,.042),.009)
        for s in [-1,1]:
            p.cyl(self.gold,(2.206,.382,-.378+s*.198),.087,.038,24,.01)
            p.cyl(self.pin,(2.206,.402,-.378+s*.198),.05,.017,24,.005)
        p.box(self.jet,(2.402,0,.977),(.15,.319,.43),.064)
        p.flush()
    def run(self,src):
        self.pcb(src)
        self.plug()
        self.battery_pack()
        self.motor()
        self.f.save(DEVICE/'power.glb')
if __name__=='__main__':
    Devices().run(Path(sys.argv[1])/'R01-board.png')
