"""Lena 的地圖：一直往上的電線桿。腳下是鷹架和窄木板，再下面什麼都沒有。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。每一層都掛著兩頂安全帽，其中一頂積了灰。"""
from models import *
NAVY,DEEP,STEEL,ZINC='34466e','222e4c','5a6d94','9fb0c6'
RUST,COPPER='a8603a','d08a4e'
WOOD,OAK='9a7a58','6e5644'
COLD='e4f6ff'
HAT,DUST='f2c23c','a69c8a'
ME=dict(mat='METAL',rough=.35,metal=.6)
def turn(axis): return (lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]))
def helmet(m,x,y,z,dusty,s=1):
    """安全帽。沒有人戴的那一頂是灰的，帽頂還有落下來的灰。"""
    c=DUST if dusty else HAT;k=dict(mat='PAINT',rough=.9 if dusty else .22)
    m.cyl((x,y,z),(x,y,z+1.2*s),6.8*s,6.6*s,dk(c,.86),**k);m.ball((x,y,z+1*s),(5.6*s,5.6*s,6.2*s),c,**k);m.box(x-1*s,x+1*s,y-5.2*s,y+5.2*s,z+4*s,z+7.6*s,dk(c,1.14),weight=2,**k)
    m.box(x-2.2*s,x+2.2*s,y+4.6*s,y+6*s,z+1.6*s,z+4*s,'f4f0e4' if not dusty else 'c4bcaa',weight=2.5)
    if dusty:
        for a,b in((-3,2),(2.6,-1),(3,3)): m.ball((x+a*s,y+b*s,z+5.4*s),(1.6*s,1.4*s,.8*s),'cfc6b2',weight=2)
def wire(m,a,b,sag,c='1a2136',n=7,r=.6):
    p=[tuple(a[i]+(b[i]-a[i])*t/n for i in(0,1))+(a[2]+(b[2]-a[2])*t/n-sag*4*(t/n)*(1-t/n),) for t in range(n+1)]
    for u,v in zip(p,p[1:]): m.cyl(u,v,r,r,c,weight=2.4)
def insulator(m,x,y,z):
    m.cyl((x,y,z),(x,y,z+7),.8,.8,ZINC,weight=2)
    for i in range(3): m.cyl((x,y,z+2+i*2.4),(x,y,z+3.6+i*2.4),2.7-.4*i,1.6-.2*i,'cfe0ea','PAINT',rough=.12)
def arm(m,x,y,z,n=2,L=22,wires=0,r=2.2):
    """一支橫擔，兩端是礙子。wires：垂下來的電線有多長。"""
    m.box(x-L,x+L,y-r,y+r,z,z+4.6,OAK,'PLANK',ra=99,rough=.8)
    for s in(-1,1):
        m.cyl((x+s*L*.55,y+r,z+1),(x,y+r,z-12),.8,.8,RUST,weight=2,**ME)
        for i in range(n):
            u=x+s*(L-3-i*9);insulator(m,u,y,z+4.6)
            if wires: wire(m,(u,y,z+11),(u,y+(-1 if i%2 else 1)*wires,z+4-i*6),7)
def rungs(m,x,y,z0,z1,R):
    for i,z in enumerate(range(int(z0),int(z1),9)): a=(-1,1)[i%2];m.cyl((x+a*R*.6,y+R*.6,z),(x+a*(R+5),y+R*.6,z),.9,.9,RUST,weight=2,**ME)
def trunk(m,x,y,h,R=5,c='6c5a58'):
    m.cyl((x,y,0),(x,y,h),R,R*.8,c,'BARK',rough=.95)
    for z in range(16,int(h),34): m.cyl((x,y,z),(x,y,z+2.4),R+.7,R+.6,ZINC,weight=2,**ME)
def tube(m,a,b,c=ZINC,r=1.2): m.cyl(a,b,r,r,c,weight=1.6,**ME)
def giant(m,v):
    """穿過這一層的大電線桿。上面還有，看不到頂。"""
    x=y=32;m.box(3,61,3,61,0,4,STEEL,'METAL',rough=.5,metal=.4);m.cyl((x,y,0),(x,y,11),20,17,NAVY,'METAL',rough=.45,metal=.4)
    for a in range(8): t=a*.785+.2;m.cyl((x+math.cos(t)*18,y+math.sin(t)*18,4),(x+math.cos(t)*18,y+math.sin(t)*18,13),1.6,1.6,COPPER,weight=2,**ME)
    trunk(m,x,y,186,12);rungs(m,x,y,20,180,12)
    arm(m,x,y+11,100,3,40);arm(m,x,y+10,146,3,34)
    m.cyl((x+20,y+15,52),(x+20,y+15,82),9.4,9.4,STEEL,'METAL',rough=.4,metal=.5);m.cyl((x+20,y+15,82),(x+20,y+15,86),10.6,8,ZINC,**ME);m.cyl((x+20,y+15,49),(x+20,y+15,52),7,9.6,DEEP) # 變壓器
    for a in(-4,4): insulator(m,x+20+a,y+15,86);wire(m,(x+20+a,y+15,94),(x+a*4,y+14,110),4)
    for i in range(5): m.box(x+11+i*4.4,x+12.6+i*4.4,y+23,y+26,56,79,dk(STEEL,.8),weight=1.4)
    m.box(x-9,x+9,y+11,y+13.6,30,44,'e8dcc0','PAINT',rough=.4) # 桿號牌：沒亮的燈，打了叉
    lamp_icon(m,x,y+13.6,37,v%2==0)
def lamp_icon(m,x,y,z,cross=True,s=1):
    for a,b in(((-4,-5),(-4,4)),((-4,4),(1,5)),((1,5),(3,3))): m.cyl((x+a[0]*s,y,z+a[1]*s),(x+b[0]*s,y,z+b[1]*s),.7,.7,'34405e',weight=3)
    if cross: m.cyl((x-6*s,y+.4,z-5*s),(x+6*s,y+.4,z+5*s),.7,.7,'2f6fb0',weight=4);m.cyl((x-6*s,y+.4,z+5*s),(x+6*s,y+.4,z-5*s),.7,.7,'2f6fb0',weight=4)
def cabinet(m,v):
    """變電箱。有的門沒關好，裡面的燈還亮著。"""
    m.box(1,63,3,29,0,5,DEEP);m.box(3,61,4,28,5,46,NAVY,'PAINT',rough=.4,metal=.2);m.box(1,63,2,30,46,50,STEEL,'METAL',rough=.4,metal=.4);m.box(3,61,27.4,28.8,39,41.6,COPPER,weight=1.6)
    for i,x in enumerate((5,24,43)):
        on=i==v%3 and v<3
        m.box(x,x+16,28,29.8,8,38,dk(NAVY,1.16),'PAINT',rough=.4)
        if on: m.box(x+1.6,x+14.4,29,30.4,10,36,DEEP);[m.ball((x+4+j*4,31,30-k*7),1.3,('8ff0d0',COLD,'8fc8ff')[(j+k)%3],'GLOW',emis=1,weight=3) for j in range(3) for k in range(3)];wire(m,(x+4,31,12),(x+13,31,20),3,COPPER,4)
        else:
            for k in range(4): m.box(x+3,x+13,29.4,30.6,26+k*2.6,27.2+k*2.6,DEEP,weight=2)
            m.prism([(x+4,30.4,13),(x+12,30.4,13),(x+8,30.4,20.4)],(0,1,0),HAT,weight=2);m.box(x+7.4,x+8.6,30.8,31.8,15,18,'2a2a34',weight=3)
    for a in(12,32,52): insulator(m,a,15,50)
    wire(m,(12,15,59),(32,15,59),5);wire(m,(32,15,59),(52,15,59),5)
def bay(m,v):
    """一座兩層的鷹架，帆布只剩半邊。"""
    for x in(4,48,92):
        for y in(4,28): m.box(x-3,x+3,y-3,y+3,0,2,DEEP);tube(m,(x,y,0),(x,y,86))
    for z in(26,50,80):
        for y in(4,28): tube(m,(0,y,z),(96,y,z),r=1)
        for x in(4,48,92): tube(m,(x,2,z),(x,30,z),r=1)
    for a,b in((4,48),(92,48)): tube(m,(a,29,3),(b,29,48),RUST,.9)
    for i in range(3): m.box(0,96,5+i*8,12.4+i*8,51,53.4,dk(WOOD,1-.08*(i%2)),'PLANK',ra=99,rough=.7)
    m.hexa([(50,29.4,54),(94,29.4,54),(94,30.4,54),(50,30.4,54)],[(50,29.4,79),(94,29.4,79),(94,30.4,79),(50,30.4,79)],'48689a',rough=.95)
    for x in(18,26): tube(m,(x,31,0),(x,31,56),COPPER,1)
    for z in range(6,54,7): tube(m,(18,31,z),(26,31,z),COPPER,.8)
    helmet(m,60+v%2*8,17,53.4,False);helmet(m,78,16,53.4,True)
def house(w,h,v):
    """2×2 是穿過去的大電線桿，2×1 是變電箱，3×1 是鷹架。"""
    m=Model(w*7+h*5+v);m.T=turn(w<h);top={4:206,2:66,3:92}[w*h]
    {4:giant,2:cabinet,3:bay}[w*h](m,v);m.T=None;return m,dict(X=w*32,Y=h*32,H=40,top=top,lit=[],doors=[])
def lamp():
    """架在三腳架上的工作燈。燈的位置和路燈一樣。"""
    m=Model(1)
    for a in range(3): t=a*2.094+.5;tube(m,(0,0,34),(math.cos(t)*12,math.sin(t)*12,0),HAT,1.1);m.ball((math.cos(t)*12,math.sin(t)*12,1),1.8,DEEP)
    tube(m,(0,0,30),(0,0,72),ZINC,1.3);tube(m,(0,0,72),(12.5,-12.5,72),ZINC,1.2);m.box(-3,3,-3,3,30,36,DEEP)
    for d in(-6.6,6.6):
        x,y=12.5+d*.7,-12.5+d*.7;m.box(x-5,x+5,y-5,y+5,63,72,HAT,'PAINT',rough=.3);m.box(x-4,x+4,y-4,y+5.6,60.6,66,COLD,'GLOW',emis=1);m.box(x-4,x+5.6,y-4,y+4,63.6,70,COLD,'GLOW',emis=1)
    wire(m,(0,0,32),(-9,6,.6),8,'d8863c',5,.8);return m
def bench():
    """護欄上的兩個鉤子，兩頂安全帽。"""
    m=Model(8)
    for x in(-15,15): tube(m,(x,-3,0),(x,-3,33),ZINC,1.4);m.box(x-4,x+4,-6,0,0,2,DEEP)
    m.box(-18,18,-4.6,-1.6,26,31,OAK,'PLANK',ra=99,rough=.7);tube(m,(-15,-3,12),(15,-3,12),ZINC,1)
    for x in(-8.4,8.4): tube(m,(x,-2,28),(x,3,27),COPPER,.9)
    helmet(m,-8.4,3,19,False,1.12);helmet(m,8.4,3,19,True,1.12)
    m.box(-12.4,-4.4,-1.8,-.8,31.4,34.6,'f0e8d4',weight=2);m.box(4.4,12.4,-1.8,-.8,31.4,34.6,'8f8878',weight=2);return m
def pole(v):
    """擋視線的東西：小電線桿、爬梯、直立的橫擔。"""
    m=Model(60+v)
    if v==0: trunk(m,0,0,104,4.4);rungs(m,0,0,12,86,4.4);arm(m,0,4,88,2,24,20);m.cyl((0,0,0),(0,0,4),9,8,STEEL,**ME)
    elif v==1:
        for x in(-7,7): tube(m,(x,0,0),(x,0,96),COPPER,1.5)
        for z in range(6,96,8): tube(m,(-7,0,z),(7,0,z),COPPER,1)
        for z in(40,62,84):
            for a in range(6): t=a*.52+.26;q=lambda t:(math.cos(t)*12,math.sin(t)*14,z);tube(m,q(t),q(t+.52),ZINC,.9)
        for a in(-9,0,9): tube(m,(a,11.6,40),(a,11.6,84),ZINC,.8)
        m.box(-13,13,-6,6,0,3,STEEL,'METAL',rough=.5,metal=.4)
    else:
        trunk(m,0,0,92,4.4);rungs(m,0,0,12,60,4.4);m.cyl((0,0,0),(0,0,4),9,8,STEEL,**ME)
        P=[(0,4,80),(8,4,92),(20,4,93),(26,4,86)]
        for a,b in zip(P,P[1:]): tube(m,a,b,NAVY,1.7)
        m.cyl((26,4,79),(26,4,87),7,2.4,NAVY,**ME);m.cyl((26,4,77.6),(26,4,79),5.4,5.6,'46505e','GLASS',rough=.1,metal=.5) # 沒亮的燈
    return m
def drum(m,x,y,z,R,L,c=COPPER):
    m.cyl((x-L,y,z+R),(x-L+3,y,z+R),R,R,WOOD,'PLANK');m.cyl((x+L-3,y,z+R),(x+L,y,z+R),R,R,WOOD,'PLANK');m.cyl((x-L+3,y,z+R),(x+L-3,y,z+R),R*.72,R*.72,c,rough=.5)
    for i in range(int(L*2-6)//3): m.cyl((x-L+4+i*3,y,z+R),(x-L+5.2+i*3,y,z+R),R*.76,R*.76,dk(c,.7),weight=1.2)
    m.cyl((x+L,y,z+R),(x+L+1,y,z+R),R*.25,R*.25,DEEP)
def load(axis,v):
    """搬到一半的東西：電纜盤、木板、橫擔、礙子箱。"""
    m=Model(4+v);m.T=turn(axis);r=random.Random(v+3)
    if v==0: drum(m,-6,0,0,21,17);wire(m,(6,15,8),(26,20,1),2,COPPER,5,1)
    elif v==1:
        for x in(-20,16): m.box(x,x+4,-14,16,0,4,OAK)
        for z in range(4):
            for i in range(4-z//2): a=r.uniform(-3,3);m.box(-28+a,28+a,-13+i*7.4,-6.4+i*7.4,4+z*3,6.7+z*3,dk(WOOD,r.uniform(.86,1.1)),'PLANK',ra=99,rough=.75)
        helmet(m,8,2,16,True)
    elif v==2:
        for x in(-18,14): m.box(x,x+4,-14,16,0,5,DEEP)
        for i in range(3): arm(m,0,-9+i*10,5+(i%2)*1.5,2,27)
    else:
        for x,y in((-24,-13),(2,-13),(-12,3)):
            m.box(x,x+22,y,y+14,0,15,WOOD,'PLANK',ra=4)
            for i in range(3): insulator(m,x+4.6+i*6.4,y+7,13)
    return m
def bucket():
    m=Model(12);m.cyl((0,0,0),(0,0,15),6,7.6,STEEL,**ME);m.cyl((0,0,14.6),(0,0,16),8.2,8.2,ZINC,**ME);m.cyl((0,0,15),(0,0,16.4),6.4,6.4,DEEP)
    m.cyl((-2,0,12),(-6,-3,30),1.6,1.6,COPPER,weight=2);m.cyl((2,1,12),(6,2,26),1.3,1.3,ZINC,weight=2);m.box(4,9,.4,3.6,24,28,ZINC,'METAL',metal=.7,weight=2);wire(m,(3,6,15),(13,11,1),1,'d8863c',5,1);return m
def fuse():
    m=Model(11);tube(m,(0,0,0),(0,0,30),ZINC,1.6);m.cyl((0,0,0),(0,0,2),6,6,STEEL,**ME);m.box(-8,8,-4,4,18,38,NAVY,'PAINT',rough=.4);m.box(-9,9,-5,5,37,40,STEEL,**ME);m.box(-6,6,4,5.4,20,35,dk(NAVY,1.2));m.ball((-3,6,31),1.5,'8fd8ff','GLOW',emis=1,weight=3);m.box(0,4.4,5,6,24,32,COPPER,weight=2);return m
def stack():
    m=Model(17);m.cyl((0,0,0),(0,0,2),7,7,DEEP)
    for i in range(4): m.cyl((0,0,2+i*6),(0,0,6+i*6),6.6-.5*i,3.6,'cfe0ea','PAINT',rough=.12)
    m.cyl((0,0,25),(0,0,31),1.6,1.6,ZINC,**ME);return m
def board():
    """派工牌：畫著一盞燈，打了叉。"""
    m=Model(13)
    for x in(-12,12): tube(m,(x,0,0),(x,0,52),ZINC,1.3)
    m.box(-15,15,-1.4,1.4,22,52,NAVY,'PAINT',rough=.4);m.box(-12,12,1,2.2,25,49,'e8dcc0','PAINT',rough=.6);lamp_icon(m,1,2.4,37,True,1.6);return m
def barrier():
    m=Model(14)
    for x in(-14,14): tube(m,(x,-5,0),(x,0,24),ZINC,1.1);tube(m,(x,5,0),(x,0,24),ZINC,1.1)
    for i in range(6): m.box(-18+i*6,-12+i*6,-1,1.2,15,22,HAT if i%2 else '2c3450','PAINT',rough=.4)
    m.ball((14,0,26),2.4,COLD,'GLOW',emis=1);return m
def toolbox():
    m=Model(18);m.box(-13,9,-8,6,0,13,'48689a','PAINT',rough=.4);m.box(-13.6,9.6,-8.6,6.6,12,15,ZINC,**ME);tube(m,(-8,-1,19),(4,-1,19),DEEP,1.3)
    for x in(-8,4): tube(m,(x,-1,15),(x,-1,19),DEEP,1)
    m.box(-4,0,6,7.4,8,12,COPPER,weight=2);m.cyl((13,6,0),(13,6,4),7,7,COPPER,rough=.5);m.cyl((13,6,4),(13,6,4.4),3.6,3.6,DEEP);helmet(m,-3,-1,15,False,.9);return m
def phone():
    m=Model(9);trunk(m,0,0,78,4);m.box(-8,8,3,11,30,56,'48689a','PAINT',rough=.3);m.box(-5.6,5.6,11,12.4,33,52,DEEP);m.cyl((-3,13,36),(-3,13,50),1.6,1.6,ZINC,**ME);m.ball((4,12,48),2.2,COLD,'GLOW',emis=1);wire(m,(-3,13,36),(3,13,34),8,DEEP);return m
def bits(v):
    m=Model(300+v);r=m.r
    if v==0:
        for _ in range(5): x,y=r.uniform(-7,7),r.uniform(-6,6);m.cyl((x,y,0),(x,y,1.6),1.8,1.8,COPPER,**ME);m.cyl((x,y,1),(x+r.uniform(-5,5),y+3,1.2),.7,.7,ZINC,weight=2)
    elif v==1:
        for a in range(10): t=a*.628;R=6+a*.2;m.cyl((math.cos(t)*R,math.sin(t)*R,1+a*.12),(math.cos(t+.63)*R,math.sin(t+.63)*R,1.1+a*.12),.9,.9,'d8863c',weight=1.6)
    elif v==2: m.ball((0,0,1.6),(4.6,3.2,1.8),COPPER);[m.cyl((3,-2+i*1.4,1.6),(7.4,-3+i*2,1),1,.8,COPPER) for i in range(4)] # 一隻手套
    else: m.cyl((-6,-3,1.2),(6,3,1.2),1.1,1.1,ZINC,**ME);m.cyl((6,3,1.2),(8.6,4.4,1.2),2.4,2.4,ZINC,**ME)
    return m
def rail(axis,v):
    """鷹架邊上的管子和踢腳板。"""
    m=Model(axis+v*5);m.T=turn(axis)
    for x in(-16,16): tube(m,(x,-13,-3),(x,-13,34),ZINC,1.3);m.cyl((x,-13,19),(x,-13,23),2,2,RUST,weight=2,**ME)
    tube(m,(-16,-13,32),(16,-13,32),HAT if v==0 else ZINC,1.2);tube(m,(-16,-13,21),(16,-13,21),ZINC,1.1);m.box(-16,16,-14,-12.4,0,6,dk(WOOD,.9),'PLANK',ra=99)
    if v: wire(m,(-14,-12,32),(12,-12,32),14,'d8863c',6,1)
    return m
def lift(is_open):
    """吊人的籠子。開了，裡面的燈就亮。"""
    m=Model(10);m.box(-21,21,-12,11,0,4,STEEL,**ME)
    for x in(-19,19):
        for y in(-10,9): tube(m,(x,y,4),(x,y,66),HAT,1.7)
    m.box(-22,22,-13,12,64,70,NAVY,'PAINT',rough=.4);tube(m,(0,0,70),(0,0,90),ZINC,1.4);m.cyl((-4,0,72),(4,0,72),4.6,4.6,COPPER,**ME)
    for z in(24,44): tube(m,(-19,-10,z),(19,-10,z),ZINC,1);tube(m,(19,-10,z),(19,9,z),ZINC,1)
    m.box(-17,17,-9.4,-8,5,63,'f2fbff' if is_open else DEEP,'WINDOW' if is_open else 'PLAIN',emis=1 if is_open else 0)
    if is_open: m.box(-15,15,-8,8,60,63,COLD,'GLOW',emis=1);[tube(m,(-18+i*2,10,5),(-18+i*2,10,62),COPPER,.8) for i in range(3)]
    else:
        for i in range(6): a=-17+i*5.7;tube(m,(a,10,5),(a+5.7,10,62),COPPER,.9);tube(m,(a+5.7,10,5),(a,10,62),COPPER,.9)
        m.box(-4,4,10.6,12.6,28,38,HAT,'PAINT',rough=.3)
    return m
def island(v):
    """遠處別的電線桿，也看不到底；還有很下面的地面，只剩幾點燈火。"""
    m=Model(40+v);h=(34,46,24)[v]
    if v==2:
        r=random.Random(4)
        for i in range(34): # 沿著兩條街，越外面越稀
            a=r.gauss(0,1)*30;b=r.choice((-9,9,0))+r.gauss(0,1)*(3 if i%3 else 14);x,y=(a,b) if i%2 else (b,a);m.ball((x,y,-10),.75 if i%4 else 1.1,r.choice(('e89a4a','f0b860','c87a3c',COLD)),'GLOW',emis=.75,weight=3)
        return m;m.cyl((0,0,-116),(0,0,h),4.6,3.6,'5a4c50','BARK',rough=.95);rungs(m,0,0,-100,h-14,4.2)
    arm(m,0,4,h-14,2,22,24);arm(m,0,4,h-34,2,16)
    if v==1: m.cyl((9,6,-22),(9,6,-2),6,6,STEEL,**ME);m.cyl((9,6,-2),(9,6,1),6.8,5,ZINC,**ME)
    return m
def sheet(k=9):
    """派工單：一盞路燈，打了叉。"""
    m=Model(42);a=.42;q=lambda u,v,h:(u*math.cos(a)-v*math.sin(a),u*math.sin(a)+v*math.cos(a),h);K=k*.78
    m.hexa([q(-k,-K,0),q(k,-K,0),q(k,K,0),q(-k,K,0)],[q(-k,-K,.5),q(k,-K,.5),q(k,K,.5),q(-k,K,1.4)],'ece4cc',rough=.9,weight=2)
    L=lambda P,c,w: [m.cyl(q(u[0]*k,u[1]*k,1.2),q(v[0]*k,v[1]*k,1.2),w,w,c,weight=3) for u,v in zip(P,P[1:])]
    L([(-.35,.6),(-.35,-.45),(.05,-.55),(.3,-.35)],'34405e',.8);m.ball(q(.32*k,-.2*k,1.2),(1.5,1.5,.8),'34405e',weight=3);L([(-.6,.6),(.6,-.62)],'2f6fb0',.8);L([(-.6,-.62),(.6,.6)],'2f6fb0',.8);return m
def scraps(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(7): x,y=r.gauss(0,1)*11,r.gauss(0,1)*7;m.cyl((x,y,.3),(x+r.uniform(-3,3),y+r.uniform(-3,3),.4),.6,.6,r.choice((COPPER,'d8863c',ZINC,WOOD)),weight=2)
    return m
def stencil(up):
    """噴在鋼板上的字樣：往上的箭頭，或一段警戒線。"""
    m=Model(36);L=lambda a,b,w=1.7:m.cyl((*a,.2),(*b,.2),w,w,'d8c27a',rough=.8,weight=1.5)
    if up: L((8,8),(-10,-10));L((-10,-10),(-10,0));L((-10,-10),(0,-10));return m
    for i in range(9): m.hexa([(-45+i*10,-4,0),(-40+i*10,-4,0),(-36+i*10,4,0),(-41+i*10,4,0)],[(-45+i*10,-4,.3),(-40+i*10,-4,.3),(-36+i*10,4,.3),(-41+i*10,4,.3)],'b89a4c' if i%2==0 else '39435c',rough=.8)
    return m
def relic():
    """桿頂：一盒沒有拆的燈泡，旁邊兩頂安全帽。"""
    m=Model(41);c='c89a66';m.box(-15,8,-9,8,0,17,c,rough=.9);m.box(-15.3,8.3,-1.6,.8,0,17.4,'e8dcc0',weight=2);m.box(-14,7,7.6,8.6,3,14,'f0e8d4',weight=1.6)
    m.ball((-3.5,8.8,10.4),(3.8,.8,3.8),'ffc85a','GLOW',emis=.8,weight=2);m.box(-5,-2,8.4,9.8,4.4,7.4,STEEL,weight=3) # 紙箱上畫著一顆燈泡
    m.box(8,8.8,-7,6,3,14,'f0e8d4',weight=1.6);m.ball((8.8,-.6,10.4),(.8,3.6,3.8),'ffc85a','GLOW',emis=.8,weight=2);m.box(8.4,9.8,-2,1,4.4,7.4,STEEL,weight=3)
    helmet(m,18,-6,0,False,1.25);helmet(m,15,10,0,True,1.25);return m
def ground(kind,G):
    """窄木板是一條一條的舊鷹架板，平台是有孔的鋼板。"""
    G.cliff=cliff # 別的地圖底下都是土，只有這張是空的，所以烤的時候換掉斷崖的畫法
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    if kind=='brick':
        G.base(ex,'DIRT','10151f',-3,.95)
        for b in range(16):
            o=r.choice((0,64,96,32))
            for a in range(2):
                c=dk(r.choice(('a08058','8a6e50','94785c','7c664e')),r.uniform(.84,1.08));x=o+a*128;y=b*16;t=[r.uniform(-.5,.4) for _ in range(4)]
                m.hexa([(x+.6,y+.8,-4),(x+127.4,y+.8,-4),(x+127.4,y+15.2,-4),(x+.6,y+15.2,-4)],[(x+.6,y+1,t[0]),(x+127.4,y+1,t[1]),(x+127.4,y+15,t[2]),(x+.6,y+15,t[3])],c,'PLANK',rough=.8,**L)
                for e in(4,122): m.box(x+e,x+e+2.6,y+1,y+15,0,.7,ZINC,'METAL',rough=.4,metal=.5,**L)
        return m,ex
    G.base(ex,'PLAIN','2f3a54',-.6,.55)
    for a in range(4):
        for b in range(4):
            x,y=a*64,b*64;c=dk('47536f',r.uniform(.9,1.08));m.box(x+.8,x+63.2,y+.8,y+63.2,-3,r.uniform(-.2,.2),c,'PLAIN',rough=.5,**L)
            for i in range(7):
                for j in range(7): u,v_=x+8+i*8,y+8+j*8;m.box(u-2.4,u+2.4,v_-.8,v_+.8,-1,.65,dk(c,1.24),'PLAIN',rough=.45,**L) if (i+j)%2 else m.box(u-.8,u+.8,v_-2.4,v_+2.4,-1,.65,dk(c,1.24),'PLAIN',rough=.45,**L)
            for u in(3.4,60.6):
                for w in(3.4,60.6): m.ball((x+u,y+w,.2),(1.5,1.5,.9),COPPER,rough=.4,**L)
    for _ in range(9): x,y=r.random()*256,r.random()*256;m.cyl((x,y,-.5),(x,y,.35),r.uniform(3,8),r.uniform(3,7),'7a5240',rough=.95,**L) # 鏽斑
    return m,ex
GROUND=('brick','walk')
CLIFF={}
def cliff(side,_look):
    """邊緣底下不是土，是一層一層的鷹架，中間看得到下面的燈火。"""
    m=Model(9+side);m.T=turn(side);D=92
    m.box(-300,600,-4,0,-5,0,dk(WOOD,.8),'PLANK',ra=99,rough=.8);m.box(-300,600,-6,-2,-9,-5,NAVY,'METAL',rough=.4,metal=.4)
    for z in(-13,-52): tube(m,(-300,-3,z),(600,-3,z),ZINC,1.5)
    for i in range(-6,13):
        x=i*64+10;tube(m,(x,-2,-8),(x,-2,-120),ZINC,1.7)
        for z in(-13,-52): m.box(x-3,x+3,-5,1,z-3,z+3,RUST,**ME)
        if i%2==0: tube(m,(x,-4,-13),(x+64,-4,-52),RUST,1.2);tube(m,(x+64,-4,-52),(x,-4,-91),RUST,1.2)
    m.box(-300,600,-6,-1,-55,-53,dk(WOOD,.6),'PLANK',ra=99,rough=.9)
    o,_=render(m,760,560,330,150,ss=4,ao=24,aolen=16,bk=.6,ground=0);out=np.zeros((D,256,13),'f4')
    for v in range(D):
        for u in range(256): a,b=(u+.5,0) if side==0 else (0,u+.5);out[v,u]=o[int((a+b)/2+v+.5+150),int(a-b+330)]
    out[...,3]=out[...,3]>.5;out[...,:3]*=(1-.45*np.linspace(0,1,D)**1.4)[:,None,None];return out
FRAMES=dict(bench=(68,66,34,48),sign=(64,84,32,70),mailbox=(44,60,22,48),crates=(68,60,34,42),bins=(52,60,24,42),tree_0=(116,150,58,122),tree_1=(84,136,42,116),tree_2=(84,130,38,112),relic=(92,66,42,38),door_open=(88,124,44,102),door_shut=(88,124,44,102),
    fence_0_0=(60,74,30,56),fence_0_1=(60,74,30,56),fence_1_0=(60,74,30,56),fence_1_1=(60,74,30,56),island_0=(120,186,60,74),island_1=(120,196,60,84),island_2=(190,110,95,46),booth=(60,110,30,96))
def parts():
    a=dict(lamp=lamp(),booth=phone(),bins=bucket(),mailbox=fuse(),bench=bench(),hydrant=stack(),sign=board(),barrier=barrier(),crates=toolbox(),door_open=lift(True),door_shut=lift(False),bush_0=bucket(),bush_1=stack())
    for v in range(3): a[f'tree_{v}']=pole(v);a[f'island_{v}']=island(v);a[f'decal_litter_{v}']=scraps(v)
    for v in range(4): a[f'tuft_{v}']=bits(v)
    for x in(0,1):
        for i in range(4): a[f'car_{x}_{i}']=load(x,i)
        for v in(0,1): a[f'fence_{x}_{v}']=rail(x,v)
    a.update(relic=relic(),decal_trace=sheet(),decal_paper=sheet(6),decal_chalk=stencil(True),decal_hopscotch=stencil(False));return a
