"""哥哥的地圖：走到哥哥家的路。一條直路經過每一位客人留在路邊的東西，盡頭是一間門口亮著燈的小房子。

每一種大小的 # 固定是一位客人的東西，見 PLACES。前半段是冷的雨夜，越走越暖；9×1、10×1、11×1 是屋裡的三面牆。
物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。"""
import bus,office,poles,road
from models import *
from hospital import face,clock
CREAM,TRIM,WOOD,OAK='e6d2ac','f2e4c8','9a6a48','6e4a38'
WALL='c08a68'
WARM,COLD='ffd48a','bfe0f4'
ME=dict(mat='METAL',rough=.3,metal=.6)
def place(m,parts,dx=0,dy=0,dz=0,k=None):
    """把別張地圖做好的東西搬過來。"""
    for q in parts:
        q=q.copy();d=np.array((dx,dy,dz))
        q['c']+=d
        if q['type']==2: q['a']+=d;q['b']+=d
        if q['type']==0: q['pl'][:,3]+=q['pl'][:,:3]@d
        m.L.append(q)
def swap(m):
    """沿對角線翻面：地塊會這樣翻，圖要跟著翻。"""
    for q in m.L:
        q['c'][:2]=q['c'][1::-1].copy()
        for f in('a','b'): q[f][:2]=q[f][1::-1].copy()
        q['pl'][:,:2]=q['pl'][:,1::-1].copy()
def shoe(m,x,y,z,c,a=0,s=1):
    q=lambda u,v:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a));m.ball((*q(0,2*s),z+1.6*s),(2.6*s,3.6*s,2*s),c,rough=.7);m.ball((*q(0,-3*s),z+1.4*s),(2.3*s,2.8*s,1.8*s),dk(c,.9),rough=.7)
def ines(m,lit,doors):
    """空的病床、點滴架、拉到一半的簾子。"""
    k=dict(mat='METAL',rough=.25,metal=.7);S='d6e6ea'
    m.box(2,126,1,4,0,58,'9fc0c4',rough=.8);m.box(2,126,1,5,56,60,S);m.box(30,98,3.4,5,46,53,COLD,'WINDOW',emis=1);lit.append([1,64,40,30,12]) # 牆上的長燈
    for x in(26,104):
        for y in(9,27): m.cyl((x,y,2),(x,y,14),1.2,1.2,'9fb0b8',**k);m.ball((x,y,2),2.2,'2a3440')
    m.box(22,108,7,29,12,15,'8fa4ae',**k);m.box(24,106,8,28,15,20,'eef4f4',rough=.95);m.box(52,107,7,29.4,17,21.6,'7fb8b0',rough=.95);m.box(50,56,7,29.6,18,22.6,'f4f8f8',rough=.95) # 摺好的被子
    m.ball((34,18,22),(8,8,3.4),'f6fafa',rough=.95);m.box(20,23,7,29,10,34,'a8bcc4',**k);m.box(107,110,7,29,10,28,'a8bcc4',**k);m.box(60,96,28.6,30,20,25,'a8bcc4',weight=1.6,**k)
    m.cyl((12,20,2),(12,20,64),1.2,1,'c4d0d6',**k);m.cyl((5,20,63),(19,20,63),.9,.9,'c4d0d6',**k)
    for a in range(4): t=a*1.57+.5;m.cyl((12,20,3),(12+math.cos(t)*8,20+math.sin(t)*8,1.4),.9,.8,'c4d0d6',**k)
    m.ball((6,20,53),(3.8,2,6),'d8f0f4','GLASS',rough=.05);m.box(3.4,8.6,19,21.8,48,53,'a8e0e8','WINDOW',emis=.6);poles.wire(m,(6,20,47),(36,24,24),8,'d8f0f4',7,.55)
    for i in range(5): m.box(112+i*2.8,114.2+i*2.8,5,28-i,4,54,dk('8fc0b8',1-.12*(i%2)),rough=.95)
def paul(m,lit,doors):
    """一扇公寓的門，門口一箱手電筒。"""
    c='6a7894';m.box(0,96,2,10,0,62,c,'BRICK',rough=.85);m.box(-1,97,1,12,60,65,dk(c,1.3));m.box(0,96,9.4,11,0,6,dk(c,.7))
    m.box(24,56,9,12,0,52,TRIM);m.box(27,53,9,13,1,49.4,'3f6480','PLANK',ra=99,rough=.4)
    for z,q in((6,16),(27,16)): m.box(31,49,12.6,13.8,z,z+q,'34546c')
    m.ball((49.6,14.4,25),1.6,'e8c868','METAL',metal=.9,rough=.2,weight=3);m.cyl((40,13,38),(40,14.6,38),1.6,1.6,'20303c',weight=3);m.box(26,54,13,27,0,1.6,'8a7a5c',rough=.95)
    m.box(66,88,10,12,28,50,TRIM);m.box(68,86,10,12.6,30,48,'a8c8e0','WINDOW',emis=.85);m.box(76.4,77.6,10,13.2,30,48,TRIM,weight=2);lit.append([1,77,30,9,18])
    m.box(62,86,14,29,0,14,'b98f62',rough=.9);m.box(63,85,15,28,12.6,14.4,'4a3a34')
    for i in range(5): x=65.6+i*4.2;m.cyl((x,18+i%2*4,8),(x,18+i%2*4,19),1.7,1.7,'e0b040','PAINT',rough=.3);m.cyl((x,18+i%2*4,19),(x,18+i%2*4,22),1.9,2.6,'e0b040','PAINT',rough=.3)
    m.cyl((58,28,2.6),(47,30,2.6),2,2,'e0b040','PAINT',rough=.3);m.cyl((47,30,2.6),(44,30.6,2.8),2.2,3.2,'e0b040','PAINT',rough=.3);m.cyl((44,30.6,2.8),(43.2,30.7,2.8),2.8,2.8,'fff6d8','GLOW',emis=1,weight=3)
def theo(m,lit,doors):
    """玄關：兩件雨衣，一個傘架，一把黃傘。"""
    c='6f7c84';m.box(0,96,0,40,0,8,WOOD,'PLANK',ra=99,rough=.5);m.box(0,96,38,41,0,8.6,OAK,'PLANK',ra=99);m.box(0,96,0,6,8,64,c,rough=.85);m.box(0,6,0,40,8,64,dk(c,.9),rough=.85);m.box(-1,97,-1,8,63,67,TRIM);m.box(-1,8,-1,41,63,67,TRIM)
    m.box(30,92,6,8.4,44,47,OAK,'PLANK',ra=99)
    for x,s,col in((42,1,'d8a83c'),(66,.74,'5a7a94')): # 一大一小
        m.cyl((x,8,45),(x,11,45),1,1,'e8c868','METAL',metal=.8,rough=.2);m.hexa([(x-9*s,7,45-32*s),(x+9*s,7,45-32*s),(x+9*s,14,45-32*s),(x-9*s,14,45-32*s)],[(x-5*s,7,44),(x+5*s,7,44),(x+5*s,12,44),(x-5*s,12,44)],col,rough=.6)
        for d in(-1,1): m.cyl((x+d*6*s,10,42),(x+d*10*s,11,42-20*s),2.6*s,2.2*s,dk(col,.88),rough=.6)
        m.ball((x,11.4,43),(4.6*s,2.6,3.6*s),dk(col,1.1),rough=.6)
    m.box(7,9,12,30,30,52,TRIM);m.box(8,9.6,14,28,32,50,'a8c8e0','WINDOW',emis=.8)
    m.cyl((82,24,8),(82,24,28),7,7.8,'4a5a68','METAL',rough=.4,metal=.4);m.cyl((82,24,27.6),(82,24,28.6),6.4,6.4,'181c26')
    for a,b,col in((-3,2,'3a4a6a'),(3,3,'5a4a5a')): m.cyl((82+a*.4,24+b*.4,12),(82+a*1.6,24+b*1.4,42),2.2,1,col,weight=1.6);m.cyl((82+a*1.6,24+b*1.4,42),(82+a*1.9,24+b*1.6,49),.8,.8,OAK,weight=2)
    m.cyl((82,22,14),(84,18,48),3,1.6,'f2c43c',weight=1.4);m.cyl((84,18,48),(84.6,17,56),.9,.9,OAK,weight=2)
    for x,col in((20,'5a4438'),(29,'5a4438'),(46,'d8a83c'),(53,'d8a83c')): shoe(m,x,50,0,col,.1 if x%2 else -.1,1.1 if x<40 else .85)
    m.box(14,58,42,58,0,.6,'5a6a70',rough=.95);lit.append([1,26,30,9,18])
def grace(m,lit,doors):
    """辦公椅，椅背上還披著那件綠外套。"""
    m.box(2,62,1,4,4,52,'66789a','GLASS',rough=.1,metal=.4);m.box(0,64,0,5,50,54,'8a9ab8',**ME);m.box(0,64,0,5,0,5,'4a5878',**ME);m.box(8,56,3.4,5,40,47,COLD,'WINDOW',emis=1);lit.append([1,32,66,22,5]) # 燈放得比椅背高，影子才不會有雜點
    place(m,office.chair().L,24,20);m.box(46,60,8,26,0,24,'5a6888','PAINT',rough=.4);m.box(45,61,7,27,24,26,office.DESK,'PLANK',ra=9);[m.box(48,58,26,27,6+i*8,7.4+i*8,'cdd6e2',weight=2) for i in range(2)]
    m.cyl((54,14,26),(54,14,40),.9,.9,'cdd6e2',**ME);m.cyl((54,14,40),(50,19,43),.9,.9,'cdd6e2',**ME);m.cyl((50,19,38),(50,19,43),5,2,'3f8a5c','PAINT',rough=.3);m.cyl((50,19,37),(50,19,38.4),4,4,'fff2c8','GLOW',emis=1);doors.append([1,50])
def walt(m,lit,doors):
    """停在站牌邊等人的公車，門邊的燈亮著。"""
    d=[];bus.coach(m,146,50,'2f6f5c',seed=12,people=0,x0=3,y0=6,doors=d);place(m,bus.lamp().L[:8],154,64);doors+=[[1,30],[1,84],[1,d[0][1]]]
def mara(m,lit,doors):
    """花桶排成三層，最前面一束包好的薰衣草。"""
    r=random.Random(7);FL=('f0a8b8','f6d06a','f4f0e6','e88a6a','c8a0e0','f2b85a')
    for i,(y,z) in enumerate(((12,26),(28,14),(44,3))):
        m.box(4,124,y-8,y+8,0,z,dk(WOOD,1-.08*i),'PLANK',ra=99,rough=.7)
        for j in range(7):
            x=14+j*16.6+r.uniform(-1.5,1.5);b=('6f8f9a','a8b0a8','8a7a9a')[(i+j)%3];m.cyl((x,y,z),(x,y,z+11),5,6.4,b,'METAL',rough=.35,metal=.4);f=FL[(i*2+j)%6]
            for _ in range(20):
                a=r.random()*6.28;d=r.random()**.5*8;h=z+20+r.uniform(-3,5)-d*.5
                if r.random()<.35: m.cyl((x,y,z+10),(x+math.cos(a)*d,y+math.sin(a)*d,h),.7,.5,'4f7a52',weight=1.5)
                else: m.ball((x+math.cos(a)*d,y+math.sin(a)*d,h),(2,2,1.6),dk(f,r.uniform(.88,1.08)),'LEAF',grp=1500+j,crown=(math.cos(a)*.4,math.sin(a)*.4,.9),weight=1.6)
    for x in(6,122): m.cyl((x,3,0),(x,3,70),1.6,1.6,TRIM);m.cyl((x,50,0),(x,50,58),1.4,1.4,TRIM)
    for i in range(12): a=i*10.8-1;m.hexa([(a,-1,66),(a+10.8,-1,66),(a+10.8,56,54),(a,56,54)],[(a,-1,68.4),(a+10.8,-1,68.4),(a+10.8,56,56.4),(a,56,56.4)],'8fae8a' if i%2 else 'f4ecd8',rough=.9)
    m.hexa([(80,53,0),(98,53,0),(92,60,0),(86,60,0)],[(74,46,17),(104,46,17),(100,58,17),(80,58,17)],'e8dcc4',rough=.95);m.box(82,96,58,60,6,8.6,'b8a0d8',weight=2)
    for _ in range(46): a,b=r.uniform(-13,13),r.uniform(-5,4);m.cyl((89+a*.6,52+b*.5,15),(89+a,52+b,r.uniform(23,30)),1.2,.9,r.choice(('9a7ac8','8468b4','b49ae0')),'LEAF',weight=1.6)
    doors+=[[1,20],[1,64],[1,110]]
def oscar(m,lit,doors):
    """彩券行的櫃台，號碼球還沒開。"""
    G,A='d8a03c','4a7a6a';m.box(4,156,4,27,0,26,A,'PLANK',ra=99,rough=.5);m.box(2,158,2,30,26,29.4,G,'PLANK',ra=99,rough=.4);m.box(2,158,27,29,0,4,OAK)
    for i in range(6): m.box(9+i*24.4,29+i*24.4,27,28.4,6,22,'f6ead0' if i%2 else 'e8c878',rough=.8);[m.box(12+i*24.4,26+i*24.4-j*4,28,29,17-j*4,18.6-j*4,'8a6a4c',weight=2) for j in range(3)]
    for x in(5,155): m.cyl((x,5,28),(x,5,74),1.6,1.6,OAK)
    m.box(4,156,3,6,44,72,'6a4a5c',rough=.7);r=random.Random(3)
    for i in range(12): m.ball((14+i*12,7,58),(4.6,1.6,4.6),('f6ead0','f0c050','8fc0b0','e8a070')[i%4],'PAINT',rough=.2);m.box(12.6+i*12,15.4+i*12,8,9,56.6,59.6,'4a3a44',weight=3)
    for i in range(16): a=i*10-1;m.hexa([(a,2,74),(a+10,2,74),(a+10,34,64),(a,34,64)],[(a,2,76.4),(a+10,2,76.4),(a+10,34,66.4),(a,34,66.4)],G if i%2 else 'f6ead0',rough=.9)
    m.cyl((36,16,29),(36,16,33),9,8,G,**ME);m.ball((36,16,45),(11,11,11),'cfe8ec','GLASS',rough=.04,metal=.2)
    for _ in range(20): a=r.random()*6.28;d=r.random()*8;m.ball((36+math.cos(a)*d+3,16+math.sin(a)*d+3,40+r.random()*8),2.6,r.choice(('f0c050','f6ead0','8fc0b0','e8a070')),'PAINT',rough=.2,weight=2)
    m.box(84,110,10,24,29,31,'f6ead0');[m.box(88+i*6,92+i*6,12,22,31,31.6,('e8c878','8fc0b0','e8a070')[i],weight=2) for i in range(3)];m.cyl((130,16,29),(130,16,38),3.6,4.2,'8a6a9a','PAINT',rough=.3);[m.cyl((130+a,16,36),(130+a*2,15,46),.6,.6,c,weight=2) for a,c in((-1,G),(1,'5a7a9a'))]
    for i in range(9): m.ball((8+i*18,33.4,62-(i%2)),2,'ffe6a8','GLOW',emis=1,weight=2)
    doors+=[[1,24],[1,80],[1,136]]
def lena(m,lit,doors):
    """電線桿和沒有亮的那盞燈，梯子還靠著，燈泡在下面。"""
    x,y=26,24;m.cyl((x,y,0),(x,y,5),12,10,road.CONCRETE);poles.trunk(m,x,y,124,5.4);poles.rungs(m,x,y,54,112,5.4);poles.arm(m,x,y+5,104,2,24,18)
    P=[(x,y+5,82),(x+12,y+8,92),(x+26,y+12,92),(x+31,y+13,85)]
    for a,b in zip(P,P[1:]): poles.tube(m,a,b,poles.NAVY,1.8)
    e=P[-1];m.cyl((e[0],e[1],76),(e[0],e[1],86),9,3,poles.NAVY,**ME);m.cyl((e[0],e[1],74),(e[0],e[1],76),6.4,7,'46505e','GLASS',rough=.1,metal=.5)
    for d in(0,9): poles.tube(m,(x+13+d,y+28,0),(x+1+d,y+8,78),poles.COPPER,1.4)
    for i in range(10): t=i/10+.05;f=lambda d:(x+13+d-12*t,y+28-20*t,78*t);poles.tube(m,f(0),f(9),poles.COPPER,1)
    m.box(46,62,34,50,0,13,'c89a66',rough=.9);m.ball((54,50.6,7),(3.2,.8,3.4),'ffc85a','GLOW',emis=.9,weight=2);poles.helmet(m,54,42,13,False,1.1);doors.append([1,54])
def former(m,lit,doors):
    """一段護欄，那盞燈還是沒有亮，草裡一支手電筒。"""
    k=dict(mat='METAL',rough=.35,metal=.6)
    for x in range(10,190,34): m.box(x-1.8,x+1.8,9,12,0,20,road.RAIL,**k)
    for z,q in((20,2.4),(16.6,1.5),(13.2,2.4)): m.cyl((2,13,z),(190,13,z),q,q,road.RAIL if z!=16.6 else dk(road.RAIL,.6),weight=1.2,**k)
    for x in range(27,190,34): m.box(x-1.6,x+1.6,14.6,15.8,15,19,road.AMBER,'GLOW',emis=.5,weight=3)
    place(m,road.dead(0).L,150,4)
    for i in range(8): road.grass(m,26,12,11,i,12+i*24,22)
    m.cyl((78,30,3),(92,31,3),2.6,2.6,'c8a048','PAINT',rough=.3);m.cyl((92,31,3),(98,31.4,3.4),2.8,4.6,'c8a048','PAINT',rough=.3);m.cyl((98,31.4,3.4),(99.4,31.5,3.4),4,4,'fff6d0','GLOW',emis=1)
    m.ball((44,13,24),(6.4,6,3.6),'2c3a58',rough=.8);m.cyl((44,15,21.6),(44,15,22.6),6.8,6.8,'2c3a58',rough=.8);m.ball((44,20,22),(5,4,1),'161c2c','PAINT',rough=.3) # 他的司機帽
    doors.append([1,98])
def front(m,lit,doors):
    """哥哥家。門口的燈亮著，門由擺設程式放在正中間。"""
    X,Y,H=192,128,64;wb,at=face(m,X,Y);r=random.Random(5)
    m.box(-2,X+2,-2,Y+2,0,7,'8a7a72','ROCKW',rough=.9);m.box(0,X,0,Y,6,H,CREAM,'SIDING',rough=.8);m.box(80,112,Y-1,Y+1,0,58,'4a3430') # 門後的暗處
    for a in(78,111): wb(1,a,a+3,0,60,-1,3,TRIM)
    wb(1,76,116,58,62,-1,4,TRIM)
    for s,u in((1,36),(1,156),(2,36),(2,92)):
        wb(s,u-15,u+15,20,50,-1,2.4,TRIM);wb(s,u-12.6,u+12.6,22.4,47.6,-1,3,WARM,'WINDOW',emis=1)
        for d in(-1,1): a,b=sorted((u+d*12.6,u+d*7));wb(s,a,b,22.4,47.6,-1,3.4,'d88a5a','WINDOW',emis=.8)
        wb(s,u-.7,u+.7,22.4,47.6,-1,4,TRIM,weight=2);wb(s,u-12.6,u+12.6,35,36.2,-1,4,TRIM,weight=2);wb(s,u-15,u+15,13,19,-1,7,OAK,'PLANK',ra=99)
        for _ in range(30): p=at(s,u+r.uniform(-14,14),r.uniform(2,8),19+r.random()*5);m.ball(p,(1.9,1.9,1.5),r.choice(('5f8a58','7aa066','f0b8a0','f6dc9a')),'LEAF',grp=1600,weight=1.4)
    e=9;md=Y/2;rh=46;c='8a4f48'
    m.prism([(X-1,0,H),(X-1,Y,H),(X-1,md,H+rh)],(1,0,0),CREAM,'SIDING')
    for s in(1,-1):
        y1=md+s*(md+e);z1=H-e*rh/md;m.hexa([(-e,md,H+rh),(X+e,md,H+rh),(X+e,y1,z1),(-e,y1,z1)],[(-e,md,H+rh+4),(X+e,md,H+rh+4),(X+e,y1,z1+4),(-e,y1,z1+4)],c,'SHINGLE',rough=.6);m.hexa([(X+e-.5,md,H+rh-2),(X+e+1.6,md,H+rh-2),(X+e+1.6,y1,z1-2),(X+e-.5,y1,z1-2)],[(X+e-.5,md,H+rh+5),(X+e+1.6,md,H+rh+5),(X+e+1.6,y1,z1+5),(X+e-.5,y1,z1+5)],TRIM)
    m.cyl((-e,md,H+rh+4),(X+e+1,md,H+rh+4),2.8,2.8,dk(c,1.2));m.box(28,46,38,56,H,H+rh+16,'8a5a50','BRICK');m.box(26,48,36,58,H+rh+14,H+rh+18,TRIM)
    m.cyl((X,md,H+18),(X+2,md,H+18),8,8,TRIM);m.cyl((X,md,H+18),(X+2.6,md,H+18),6,6,WARM,'WINDOW',emis=1)
    # 門廊的小屋簷和兩盞燈
    m.hexa([(72,Y-1,66),(120,Y-1,66),(120,Y+17,60),(72,Y+17,60)],[(72,Y-1,71),(120,Y-1,71),(120,Y+17,63),(72,Y+17,63)],c,'SHINGLE',rough=.6)
    for x in(70,122): m.box(x-3,x+3,Y+1,Y+7,37,48,OAK);m.box(x-2.4,x+2.4,Y+1.6,Y+8,38,46,'fff0c0','GLOW',emis=1);doors.append([1,x])
    doors+=[[1,36],[1,156],[2,64]]
def plaster(m,L):
    m.box(0,L,0,9,0,72,WALL,rough=.9);[m.box(8+i*16,9.4+i*16,8,9.3,28,71,dk(WALL,.93)) for i in range(L//16)];m.box(0,L,8,10.4,0,7,TRIM);m.box(0,L,8,9.8,7,26,dk(WALL,.8),'PLANK',rough=.7);m.box(0,L,8,11,26,28.4,TRIM);m.box(-1,L+1,-1,11,71,75,TRIM)
def frame(m,x,z,w,h,people=()):
    m.box(x-w-1.6,x+w+1.6,8,11,z-h-1.6,z+h+1.6,OAK,'PLANK',ra=99);m.box(x-w,x+w,8,11.6,z-h,z+h,'f0e2c4')
    for a,t,c in people: m.box(x+a-3.4,x+a+3.4,11,12,z-h,z-h+t*.62,c,weight=2);m.ball((x+a,11.8,z-h+t*.62+3),(2.6,.9,3),'dcae8c',weight=2);m.ball((x+a,11.9,z-h+t*.62+4.8),(2.8,1.1,1.8),'4a3434',weight=2)
def bulb(m,x,doors,y=11):
    m.cyl((x,8,52),(x,14,52),1.2,1.2,OAK);m.cyl((x,14,48),(x,14,58),6,3.6,'fff0c8','GLOW',emis=1);doors.append([1,x])
def hall(m,lit,doors):
    """靠門的那面牆：時鐘、掛衣服的鉤子、鞋櫃。"""
    plaster(m,288);wb,at=face(m,288,9);m.cyl((112,8,54),(112,12,54),11,11,OAK);m.cyl((112,8,54),(112,13,54),9,9,'f6eed8','GLOW',emis=.55);m.cyl((112,13.6,54),(111.6,13.6,58.6),.7,.7,'3a2c30',weight=4);m.cyl((112,13.6,54),(105.6,13.6,57.6),.45,.45,'3a2c30',weight=4) # 十一點五十分
    m.box(196,260,9,28,0,26,WOOD,'PLANK',ra=99,rough=.45);m.box(194,262,8,30,26,28.6,OAK,'PLANK',ra=99,rough=.4)
    for i in range(3): m.box(199+i*20.6,216.6+i*20.6,28,29.4,3,24,dk(WOOD,1.16),'PLANK',ra=99,rough=.45);m.ball((214+i*20.6,30,14),1.2,'e8c868','METAL',metal=.9,rough=.2,weight=3)
    m.cyl((206,18,28.6),(206,18,31),6,7,'6f8f9a','PAINT',rough=.3);m.cyl((249,18,28),(249,18,37),3,4,'d88a5a','PAINT',rough=.3);[m.ball((249+a,18+b,42+c_),(3,3,2.6),'7aa066','LEAF') for a,b,c_ in((-3,0,0),(3,1,1),(0,-2,4))]
    m.box(192,264,8,10.8,47,50,OAK,'PLANK',ra=99)
    for x in(200,218,236,254): m.cyl((x,10,48),(x,13,49),1,1,'e8c868','METAL',metal=.8,weight=2)
    m.hexa([(210,10,24),(227,10,24),(227,17,24),(210,17,24)],[(214,10,48),(223,10,48),(223,15,48),(214,15,48)],'7a6a8a',rough=.95) # 一件外套，旁邊的鉤子空著
    frame(m,40,50,13,9);m.box(28,52,11,12,42,48,'8fae9a',weight=1.6);bulb(m,72,doors);bulb(m,160,doors);bulb(m,274,doors)
    m.box(8,64,9,26,0,22,WOOD,'PLANK',ra=99,rough=.45);m.box(6,66,8,28,22,24.4,OAK,'PLANK',ra=99);m.box(14,36,12,24,24.4,32,'d8c4a0');[m.box(40+i*5,44+i*5,12,22,24.4,34+i%3*2,('8a5a5a','5a7a7a','c89a5a','6a5a7a')[i],weight=1.4) for i in range(4)]
def window(m,lit,doors):
    """另一面牆：窗外還在下雨，窗下是廚房的流理台。"""
    plaster(m,320)
    x=80 # 窗
    m.box(x-34,x+34,8,11.4,28,66,TRIM);m.box(x-31,x+31,8,12,31,63,'7aa8d0','WINDOW',emis=.6)
    for i in range(12): a=x-29+i*5.1;m.cyl((a,12,60-i*3%14),(a-2,12,50-i*5%16),.4,.4,'cfe6f6','GLOW',emis=.8,weight=2)
    m.box(x-1,x+1,8,13,31,63,TRIM,weight=2);m.box(x-31,x+31,8,13,46,47.6,TRIM,weight=2);lit.append([1,x,31,31,32])
    for s in(-1,1): a,b=sorted((x+s*24,x+s*38));m.box(a,b,10,15,18,68,'d88a5a',rough=.95);[m.box(a+2+i*4,a+3.4+i*4,14,16,18,68,dk('d88a5a',.82)) for i in range(3)]
    m.cyl((x-42,14,68),(x+42,14,68),1.3,1.3,OAK)
    m.box(150,300,9,30,0,26,'8fa08a','PLANK',ra=99,rough=.5);m.box(148,302,8,32,26,29,'d8c8a8','STONE',rough=.3)
    for i in range(6): m.box(154+i*24.4,175+i*24.4,30,31.4,3,23,dk('8fa08a',1.14));m.box(170+i*24.4,172+i*24.4,31,32.6,11,16,'e8c868','METAL',metal=.8,weight=2)
    m.box(150,220,9,20,48,66,'8fa08a','PLANK',ra=99,rough=.5);[m.box(153+i*22,173+i*22,20,21.2,50,64,dk('8fa08a',1.14)) for i in range(3)]
    m.box(240,280,12,28,28.6,30,'5a5a62');m.cyl((250,18,30),(250,18,38),6,6.4,'5a7a94','PAINT',rough=.3);m.cyl((250,18,38),(250,18,39.6),6.8,5,'5a7a94','PAINT',rough=.3);m.cyl((272,20,30),(272,20,36),4,4.4,'f0e2c4','PAINT',rough=.2) # 還溫著的湯，和一副碗
    m.box(170,200,14,26,28.8,29.4,'a8b4b8',**ME);m.cyl((185,13,29),(185,13,40),1,1,'c4ccd0',**ME);m.cyl((185,13,40),(185,20,40),1,1,'c4ccd0',**ME)
    bulb(m,132,doors);bulb(m,234,doors);bulb(m,310,doors);frame(m,14,50,9,10)
def gallery(m,lit,doors):
    """左邊的牆：書櫃，和一排相片。最大的一張有兩個人，一高一矮。"""
    plaster(m,352);r=random.Random(9)
    frame(m,120,50,18,13,((-6,15,'5a7a94'),(7,10,'c89a5a')));frame(m,160,52,8,9,((0,8,'5a7a94'),));frame(m,82,52,8,9,((0,7,'c89a5a'),))
    x=230 # 書櫃
    m.box(x,x+72,8,13,0,66,'4a3230');m.box(x-1,x+73,8,28,64,67,OAK,'PLANK',ra=99)
    for b in(x-1,x+70): m.box(b,b+3,8,28,0,66,OAK,'PLANK',ra=99)
    for z in(4,24,44):
        m.box(x+2,x+70,10,27,z-2,z,WOOD,'PLANK',ra=99);a=x+4
        while a<x+64: q=r.uniform(3,5.4);m.box(a,a+q,16,26,z,z+r.uniform(11,16),r.choice(('8a5a5a','5a7a7a','c89a5a','6a5a7a','d8c4a0')),weight=1.2);a+=q+.3 if r.random()>.14 else 8
    m.box(24,64,9,28,0,24,WOOD,'PLANK',ra=99,rough=.45);m.box(28,60,14,24,24,46,'2c2c38');m.box(30,58,24,24.8,26,44,'3a4660','GLASS',rough=.05,metal=.6) # 關著的電視
    for x in(48,190,328): bulb(m,x,doors)
PLACES={(4,1):(ines,64),(3,1):(paul,70),(3,2):(theo,72),(2,1):(grace,60),(5,2):(walt,92),(4,2):(mara,76),(5,1):(oscar,82),(2,2):(lena,134),(6,1):(former,124),(6,4):(front,136),(9,1):(hall,80),(10,1):(window,80),(11,1):(gallery,80)}
def house(w,h,v):
    a,b=max(w,h),min(w,h);build,top=PLACES[a,b];m=Model(a*7+b*5);lit=[];doors=[];build(m,lit,doors)
    if w<h: swap(m);lit=[[3-q[0]]+q[1:] for q in lit];doors=[[3-q[0]]+q[1:] for q in doors]
    return m,dict(X=w*32,Y=h*32,H=60,top=top,lit=lit,doors=doors)
def lamp():
    """布燈罩的立燈。最後幾段路邊就有了，屋裡也是同一種。燈的位置和路燈一樣。"""
    m=Model(1);k=dict(mat='METAL',rough=.3,metal=.7);c='b08848'
    m.cyl((0,0,0),(0,0,3),8,7,c,**k);m.cyl((0,0,3),(0,0,76),1.5,1.3,c,weight=1.6,**k);x,y=12.5,-12.5
    for a,b in(((0,0,76),(5,-5,82)),((5,-5,82),(x,y,80))): m.cyl(a,b,1.3,1.3,c,weight=1.6,**k)
    m.cyl((x,y,62),(x,y,78),10.4,6,'ffe2a4','GLOW',emis=1);m.cyl((x,y,61),(x,y,62.6),10.8,10.6,'c88a4c');m.cyl((x,y,77.4),(x,y,79),6.4,6,'c88a4c');return m
def table():
    """矮桌，中間一支手機。螢幕亮著，沒有人接。"""
    m=Model(8)
    for x in(-19,19):
        for y in(-9,11): m.box(x-1.6,x+1.6,y-1.6,y+1.6,0,13,OAK)
    m.box(-23,23,-13,15,13,16,WOOD,'PLANK',ra=99,rough=.35);m.T=lambda p:(p[0]*.92-p[1]*.38,p[0]*.38+p[1]*.92+1,p[2])
    m.box(-4.6,4.6,-8,8,16,17.6,'20202c','PAINT',rough=.2);m.box(-3.8,3.8,-6.8,6.8,17.2,18.1,'bfe4ff','WINDOW',emis=1);m.ball((0,2.6,18.2),(2,2,.5),'5ad08a','GLOW',emis=1,weight=3);m.box(-2.6,2.6,-4.6,-2.8,17.8,18.5,'4a6a8a','WINDOW',emis=.8,weight=3)
    m.T=None;m.cyl((-15,-6,16),(-15,-6,22),3,3.4,'d8c4a0','PAINT',rough=.3);m.cyl((-15,-6,21.6),(-15,-6,22.2),2.7,2.7,'5a3a2c');return m
def sofa(axis):
    m=Model(3);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));c='8a6a5c';k=dict(rough=.95)
    for x in(-25,25):
        for y in(-11,13): m.box(x-1.6,x+1.6,y-1.6,y+1.6,0,5,OAK)
    m.box(-29,29,-14,16,4,12,dk(c,.8),**k);m.box(-29,29,-17,-8,4,33,c,**k)
    for x in(-29,22): m.box(x,x+7,-15,16,4,21,dk(c,1.08),**k)
    for a in(-21.4,.4): m.box(a,a+21,-9,15.4,11,17,dk(c,1.14),**k)
    m.box(4,21,-6,17,17,19,'7a94a0',**k);m.hexa([(4,15,8),(21,15,8),(21,18,8),(4,18,8)],[(4,15,19),(21,15,19),(21,18,19),(4,18,19)],'7a94a0',**k);m.ball((-13,-4,21),(6,4,5.4),'e0a860',**k);return m # 毯子還攤著，剛剛有人睡在這裡
def door(is_open):
    """家裡的門。原點在門前一步，門板貼著後面的牆。"""
    m=Model(10);y=-15;c='4f7a72';m.box(-17,17,y,y+18,0,2.4,'a89484','STONE')
    for x in(-17,13.6): m.box(x,x+3.4,y-1,y+4,2,57,TRIM)
    m.box(-18,18,y-1,y+4.6,56,61,TRIM);m.box(-10,10,y+6,y+17,2.4,3.4,'b08a5c',rough=.95)
    if is_open: m.box(-13.6,13.6,y-1,y+1,2,56,'ffe0a0','WINDOW',emis=1);m.T=lambda p:(-13+(p[0]+13)*.4-(p[1]-y)*.9,y+3+(p[0]+13)*.9+(p[1]-y)*.4,p[2])
    m.box(-13.4,13.4,y,y+2.6,2.4,56,c,'PLANK',ra=99,rough=.4)
    for a in(-10.4,1.4): m.box(a,a+9,y+2,y+3.6,7,28,dk(c,.86));m.box(a,a+9,y+2,y+3.6,33,51,'ffe6b0','WINDOW',emis=.9 if not is_open else .5)
    m.ball((10.6,y+4.6,29),1.6,'f0d080','METAL',metal=.9,rough=.2,weight=3);return m
def drops(v):
    """雨水積在地上的一小灘。"""
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(3+v): x,y=r.gauss(0,1)*9,r.gauss(0,1)*6;R=r.uniform(1.2,3.6);m.cyl((x,y,-.2),(x,y,.25),R,R,'5f7488','GLASS',rough=.05,metal=.3)
    return m
def memo():
    """便條：畫著一支鑰匙。"""
    m=Model(42);a=.4;q=lambda u,v,h=1:(u*math.cos(a)-v*math.sin(a),u*math.sin(a)+v*math.cos(a),h);P=((-8,-6),(8,-6),(8,6),(-8,6));m.hexa([q(*p,0) for p in P],[q(*p,.5) for p in P],'f4e6c0',rough=.9,weight=2)
    for i in range(8): t=i*.785;m.cyl(q(-3.6+math.cos(t)*2.4,math.sin(t)*2.4),q(-3.6+math.cos(t+.785)*2.4,math.sin(t+.785)*2.4),.55,.55,'6a5a7a',weight=3)
    for u,v in(((-1.2,0),(5.6,0)),((3,0),(3,2.6)),((5.4,0),(5.4,2.6))): m.cyl(q(*u),q(*v),.6,.6,'6a5a7a',weight=3)
    return m
def slippers():
    """鞋櫃前的一雙拖鞋，朝著門放好，沒有人穿過。"""
    m=Model(41);m.box(-14,14,-10,11,0,.8,'b08a5c',rough=.95);m.box(-12.6,12.6,-8.6,9.6,.6,1.1,'c8a474',rough=.95)
    for x in(-5,5): m.box(x-3.4,x+3.4,-7,7.4,1,2.6,'f0e2c4',rough=.9);m.ball((x,8,1.6),(3.4,1.6,1),'f0e2c4',rough=.9);m.ball((x,4.4,3),(4,4.4,3.2),'5a8a9a',rough=.95);m.cyl((x-2.4,4,6),(x+2.4,4,6),.5,.5,'e8d8b0',weight=2)
    return m
def ground(kind,G):
    """從濕的柏油，到石板、紅磚，最後是屋裡的木地板。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    def slab(x,y,w,h,c,rough,gap=.6,mat='STONE'):
        z=r.uniform(-.3,.2);m.hexa([(x+gap,y+gap,-3),(x+w-gap,y+gap,-3),(x+w-gap,y+h-gap,-3),(x+gap,y+h-gap,-3)],[(x+gap+.3,y+gap+.3,z),(x+w-gap-.3,y+gap+.3,z),(x+w-gap-.3,y+h-gap-.3,z),(x+gap+.3,y+h-gap-.3,z)],c,mat,rough=rough,**L)
    if kind=='road': G.base(ex,'ASPHALT','3a4454',0,.4);return m,ex
    G.base(ex,'DIRT',dict(walk='242c38',brick='43342c').get(kind,'3a2420'),-1.2,.95)
    if kind=='walk':
        for a in range(8):
            for b in range(8):
                if (a+b)%3: slab(a*32,b*32,32,32,dk('7f8794',r.uniform(.88,1.06)),r.uniform(.3,.6))
                else: slab(a*32,b*32,32,16,dk('8a8f98',r.uniform(.88,1.06)),.5);slab(a*32,b*32+16,32,16,dk('767e8c',r.uniform(.9,1.06)),.4)
    elif kind=='brick':
        for b in range(32):
            for a in range(16): slab(a*16+(b%2)*8,b*8,16,8,dk(r.choice(('9c7a58','8a6a4c','a88662','947254')),r.uniform(.86,1.1)),r.uniform(.5,.8),.5)
    else:
        for b in range(16):
            o=r.randrange(4)*16
            for a in range(4): slab(o+a*64,b*16,64,16,dk(r.choice(('b07a50','a87048','ba8658')),r.uniform(.9,1.06)),.38,.35,'PLANK')
    return m,ex
GROUND=('road','walk','brick','flag','grass')
CLIFF=dict(soil='4a3c40',edge='8a8088',stone=('6a6068','58505c','7c7074','4c4854'),root='5a4440',grass=70)
FRAMES=dict(bench=(72,64,36,44),relic=(56,40,28,20),door_open=(100,112,56,84),door_shut=(72,100,36,74),lamp=(72,104,26,92))
def parts():
    a=dict(lamp=lamp(),booth=table(),bench=table(),door_open=door(True),door_shut=door(False),relic=slippers(),tree_2=road.bare(),decal_trace=memo(),decal_paper=drops(3),decal_hopscotch=drops(5),decal_chalk=drops(4))
    for v in range(3): a[f'decal_litter_{v}']=drops(v)
    for v in range(4): a[f'tuft_{v}']=drops(v)
    for x in(0,1):
        for i in range(4): a[f'car_{x}_{i}']=sofa(x)
    return a
