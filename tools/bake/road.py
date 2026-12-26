"""前任掌櫃的地圖：那條沒有燈的路。很窄的雙線道，一邊護欄一邊草，路燈都在，沒有一盞是亮的。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。整張地圖不放會亮的東西，光只有主角自己帶的。"""
import models
from models import *
RAIL,POST,IRON='8e98a4','d8d6cc','3a4250'
GRASS=('1f2f30','2a4038','3a5644','56735a')
CONCRETE,SIGN='7c8088','2f5e52'
AMBER='d89a48'
ME=dict(mat='METAL',rough=.35,metal=.6)
def turn(axis): return (lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]))
def grass(m,n,R,h,seed=0,x0=0,y0=0,dry=.15):
    """一叢很久沒有人割的草，往同一邊倒。"""
    r=random.Random(seed+9)
    for _ in range(n):
        a=r.random()*6.283;d=R*r.random()**.6;x,y=x0+math.cos(a)*d,y0+math.sin(a)*d;l=h*r.uniform(.5,1.1)*(1.15-.5*d/R);i=min(3,int(r.random()*2.4+l/h*1.4));c='8a7c58' if r.random()<dry else GRASS[i]
        m.cyl((x,y,0),(x+r.uniform(-1,5),y+r.uniform(-4,2),l),1,.3,c,'LEAF',rough=.85,sway=.35,grp=1000+i,weight=2)
def dead(v):
    """沒亮的路燈。水泥桿，燈罩是黑的。"""
    m=Model(60+v);m.cyl((0,0,0),(0,0,3),7,6.4,CONCRETE);m.cyl((0,0,2),(0,0,104),3.4,2.2,CONCRETE,rough=.9);m.box(-2.6,2.6,2.4,4.2,12,22,IRON,'PAINT',rough=.5)
    P=[(0,0,102),(4,2,109),(14,6,113),(26,12,112)] if v==0 else [(0,0,102),(-1,5,109),(4,15,113),(10,26,112)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.6,1.6,IRON,weight=1.6,**ME)
    x,y,z=P[-1];d=(5,2) if v==0 else (2,5);m.hexa([(x-5,y-4,z-4),(x+6+d[0],y-4,z-4),(x+6+d[0],y+4+d[1],z-4),(x-5,y+4+d[1],z-4)],[(x-3,y-2,z+3),(x+4+d[0],y-2,z+2),(x+4+d[0],y+2+d[1],z+2),(x-3,y+2+d[1],z+3)],IRON,**ME)
    m.box(x-3,x+4+d[0],y-2,y+2+d[1],z-5.4,z-3.8,'4a5560','GLASS',rough=.12,metal=.5);grass(m,26,11,9,v);return m
def bare():
    """路邊的枯樹。"""
    m=Model(66);r=random.Random(12);c='4a4448'
    def twig(p,a,l,w,k):
        q=(p[0]+math.cos(a)*l*.5,p[1]+math.sin(a)*l*.5,p[2]+l*.85);m.cyl(p,q,w,w*.66,c,'BARK',rough=.95)
        if k:
            for s in(-1,1): twig(q,a+s*r.uniform(.5,1.1),l*r.uniform(.6,.8),w*.62,k-1)
    m.cyl((0,0,0),(2,-2,32),5,3.6,c,'BARK',rough=.95)
    for a in(.4,2.4,4.5): twig((2,-2,30),a,24,2.8,3)
    grass(m,30,13,10,5);return m
def milestone():
    """里程碑：數字磨掉了，只剩三條線。"""
    m=Model(11);m.box(-6.4,6.4,-4,4,0,18,POST,'STONE',rough=.8);m.cyl((0,-4,18),(0,4,18),6.4,6.4,POST,'STONE',rough=.8);m.box(-6.6,6.6,3.6,4.6,16,21,SIGN,'PAINT',rough=.5)
    for i in range(3): m.box(-3.6,3.6-1.6*i,4,5,5+i*3.4,6.4+i*3.4,'5a5e66',weight=2)
    grass(m,22,10,8,3);return m
def marker():
    """反光桿。"""
    m=Model(17);m.hexa([(-2.6,-1.6,0),(2.6,-1.6,0),(2.6,1.6,0),(-2.6,1.6,0)],[(-2.2,-1.4,30),(2.2,-1.4,33),(2.2,1.4,33),(-2.2,1.4,30)],POST,'PAINT',rough=.5);m.box(-2.7,2.7,-1.7,1.9,20,26,'2a2e38');m.box(-1.4,1.4,1.4,2.4,21,25,AMBER,'GLOW',emis=.35,weight=2);m.box(2,3,-1,1,21,25,AMBER,'GLOW',emis=.35,weight=2);grass(m,20,9,8,4);return m
def distance():
    """里程牌：下一個地方還有多遠，沒有寫。"""
    m=Model(13)
    for x in(-13,13): m.cyl((x,0,0),(x,0,54),1.3,1.3,RAIL,**ME)
    m.box(-19,19,-1.2,1.2,28,56,SIGN,'PAINT',rough=.45);m.box(-17.6,17.6,.8,1.8,29.4,30.4,POST,weight=2);m.box(-17.6,17.6,.8,1.8,53.6,54.6,POST,weight=2)
    for x in(-17.6,16.6): m.box(x,x+1,.8,1.8,29.4,54.6,POST,weight=2)
    for i,w in enumerate((18,12)): m.box(-14,-14+w,1,2,46-i*9,49-i*9,POST,weight=2);m.box(9,13.4,1,2,46-i*9,49-i*9,POST,weight=2)
    grass(m,20,15,9,6);return m
def broken():
    """被撞彎又扶正過的一段護欄。"""
    m=Model(8)
    for x,t in((-14,-2),(12,6)): m.box(x-1.6,x+1.6,-4,-1,0,17,RAIL,**ME)
    P=[(-20,0,13),(-6,1,14),(4,7,11),(18,3,14)]
    for a,b in zip(P,P[1:]):
        for z in(-3,0,3): m.cyl((a[0],a[1]+(1 if z==0 else 0),a[2]+z),(b[0],b[1]+(1 if z==0 else 0),b[2]+z),1.9,1.9,RAIL if z else dk(RAIL,.7),weight=1.4,**ME)
    grass(m,34,16,9,7);return m
def clump(axis,v):
    """一大片草，裡面躺著別的東西。"""
    m=Model(4+v);m.T=turn(axis);r=random.Random(v+3)
    for i in range(6): grass(m,60,14,21+v*2,i*7+v,r.uniform(-17,17),r.uniform(-14,14),.12+.06*v)
    if v==1: m.ball((4,6,5),(12,9,9),CONCRETE,'STONE',rough=.9)
    if v==2: [m.cyl((x,8,8),(x+5,8,8),8,8,'1c1e24','RUBBER',rough=.9) for x in(-14,-7)]
    if v==3: m.cyl((-20,10,8),(18,10,8),9,9,CONCRETE,rough=.9);m.cyl((18,10,8),(18.6,10,8),6.6,6.6,'14161c')
    return m
def bush(v):
    m=Model(30+v);grass(m,90,13,19+v*5,v+40);return m
def rail(axis,v):
    """護欄。隔一段有一顆反光片。"""
    m=Model(axis+v*5);m.T=turn(axis);m.box(-3,0,-15,-12.4,0,20,RAIL,**ME)
    for z,q in((19,2.2),(16,1.4),(13,2.2)): m.cyl((-16,-11.6-(z==16),z),(16,-11.6-(z==16),z),q,q,RAIL if z!=16 else dk(RAIL,.6),weight=1.2,**ME)
    if v: m.box(-3,0,-9.8,-8.8,15,19,AMBER,'GLOW',emis=.4,weight=3)
    return m
def trailer(m,v):
    """停在路邊的貨車車斗。車頭不在。"""
    c=('5f6c86','6a6474','58707a','6e6a62','4f5a74')[v];m.box(6,124,8,56,14,18,IRON)
    m.box(4,126,6,58,18,74,c,'CORRUG',rough=.6,metal=.2);m.box(3,127,5,59,72,76,dk(c,1.2),**ME);m.box(3,127,5,59,17,21,dk(c,.6),**ME)
    for x in(20,34,98): m.cyl((x,50,8),(x,58,8),8,8,'16181e','RUBBER',rough=.9);m.cyl((x,57,8),(x,59,8),4,3.4,RAIL,**ME)
    for a in(8,32.6): m.box(125,127.6,a,a+23.6,21,71,dk(c,1.1),'PAINT',rough=.5);m.cyl((128.4,a+18,24),(128.4,a+18,68),.9,.9,RAIL,weight=2,**ME)
    for y in(9,50): m.box(126,128,y,y+5,14,17,'7a4a30','GLASS',rough=.2) # 尾燈沒亮
    m.box(44,86,57.4,59,38,56,dk(c,1.35),weight=1.4);m.box(48,72,58.4,59.6,48,51,dk(c,.7),weight=2);m.box(48,64,58.4,59.6,42,44.6,dk(c,.7),weight=2)
    for x in(6,8.6): m.box(x+100,x+102,20,22,0,14,RAIL,**ME)
def house(w,h,v):
    m=Model(w*7+h*5+v);m.T=turn(w<h);trailer(m,v);m.T=None;return m,dict(X=w*32,Y=h*32,H=74,top=80,lit=[],doors=[])
def sos():
    m=Model(9);m.cyl((0,0,0),(0,0,46),2,2,RAIL,**ME);m.box(-8,8,-6,6,28,52,'2f4f86','PAINT',rough=.4);m.box(-5.6,5.6,6,7,31,49,'1a2234');m.ball((0,0,55),3,'8fb8ff','GLOW',emis=.6);return m
def tollbooth(is_open):
    """收費亭。人回來了，裡面的燈才亮。"""
    m=Model(10);m.box(-23,23,-13,11,0,4,CONCRETE,rough=.9);m.box(-19,19,-10,8,4,64,SIGN,'PAINT',rough=.5);m.box(-23,23,-14,13,64,70,POST,'PAINT',rough=.5);m.box(-23.4,23.4,-14.4,13.4,66,68,SIGN)
    m.box(-17,-8,7,9.4,24,54,'ffe2a4' if is_open else '28323e','WINDOW' if is_open else 'GLASS',emis=1 if is_open else 0,rough=.06);m.box(18,20,-7,5,24,54,'ffe2a4' if is_open else '28323e','WINDOW' if is_open else 'GLASS',emis=1 if is_open else 0,rough=.06)
    m.box(-6,14,7,9,3,57,POST);m.box(-4,12,7,10,4,55,'fff0c8' if is_open else '39706a','WINDOW' if is_open else 'PAINT',emis=1 if is_open else 0,rough=.4)
    if is_open: m.box(11,13,9,19,4,55,'39706a','PAINT',rough=.4)
    else: m.box(-2,10,9.4,10.8,32,50,'28323e','GLASS',rough=.06);m.ball((9.6,11,27),1.4,'d8b060','METAL',metal=.8,rough=.2,weight=3)
    return m
def island(v):
    m=models.island(v);m.L=m.L[:3];m.L+=(dead(0) if v==0 else milestone() if v==1 else clump(0,0)).L;return m
def crack(v):
    r=random.Random(v+20);m=Model(31+v);p=(-20,r.uniform(-4,4))
    for i in range(8): q=(p[0]+5,p[1]+r.uniform(-4,4));m.cyl((*p,.1),(*q,.1),.8,.8,'14161d',weight=1.4);p=q
    return m
def gravel(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(14): x,y=r.gauss(0,1)*13,r.gauss(0,1)*8;m.ball((x,y,.6),(1.4,1.2,.9),dk(CONCRETE,r.uniform(.5,1)),'STONE',weight=2) if v else m.ball((x,y,.6),(1.9,1.3,.5),r.choice(('6a5a48','7a6a4c','4a4a40')),'LEAF',weight=2)
    return m
def pawn(k=9.4):
    """空白的當票：框印好了，格子裡什麼都沒有。"""
    m=Model(42);a=.4;K=k*.72;q=lambda u,v,h=0:(u*math.cos(a)-v*math.sin(a),u*math.sin(a)+v*math.cos(a),h);P=((-k,-K),(k,-K),(k,K),(-k,K))
    m.hexa([q(*p) for p in P],[q(*p,.5) for p in P],'f0e6ca',rough=.9,weight=2);I=[(u*.82,v*.76) for u,v in P]
    for u,v in zip(I,I[1:]+I[:1]): m.cyl(q(*u,.9),q(*v,.9),.55,.55,'8a6a9a',weight=3)
    m.cyl(q(-k*.82,-K*.28,.9),q(k*.82,-K*.28,.9),.5,.5,'8a6a9a',weight=3);m.cyl(q(k*.3,-K*.28,.9),q(k*.3,K*.76,.9),.5,.5,'8a6a9a',weight=3);return m
def relic():
    """路邊一支還亮著的手電筒。旁邊的煞車痕彎了一下，就停了。"""
    m=Model(41)
    for d in(-11,11): # 兩道輪胎印。地塊會翻面，所以斜著來，路往哪邊走都說得通
        P=[(158-i*11-d+math.sin(i*.42)*9,158-i*11+d-math.sin(i*.42)*9) for i in range(11)]
        for i,(a,b) in enumerate(zip(P,P[1:])): m.cyl((*a,-1.2),(*b,-1.2),4-.18*i,3.8-.18*i,'0d0e13',rough=.95)
    m.T=lambda p:(p[0]*.86-p[1]*.5+2,p[0]*.5+p[1]*.86+2,p[2])
    m.cyl((-17,0,4),(5,0,4),3.5,3.5,'c8a048','PAINT',rough=.3,metal=.3);m.cyl((5,0,4.2),(13,0,5.4),4,6.2,'c8a048','PAINT',rough=.3,metal=.3);m.cyl((12.6,0,5.4),(14.6,0,5.6),5.4,5.4,'fff6d0','GLOW',emis=1);m.box(-6,-1,-1.4,1.4,6.8,8.6,IRON,weight=3);m.cyl((-18.6,0,4),(-16.6,0,4),3.9,3.9,IRON)
    r=random.Random(3)
    for _ in range(80): u=20+42*r.random()**1.5;v=r.gauss(0,1)*(3+(u-20)*.2);m.ball((u,v,.1),(1.2,1.2,.4),dk('e8cc84',1-(u-20)/64),'GLOW',emis=.5,weight=2) # 照亮的那一小片
    m.T=None;grass(m,30,9,9,2,-19,-13);return m
def ground(kind,G):
    """柏油補過很多次，草長到路邊。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    if kind=='road':
        G.base(ex,'ASPHALT','42444f',0,.72)
        for _ in range(5): # 補過的地方
            x,y=r.random()*256,r.random()*256;w,h=r.uniform(18,46),r.uniform(12,30);m.box(x,x+w,y,y+h,-1,.25,'30323c','ASPHALT',rough=.6,**L)
        for _ in range(11):
            x,y=r.random()*256,r.random()*256;a=r.random()*6.28
            for _ in range(7): b=(x+math.cos(a)*9,y+math.sin(a)*9);m.cyl((x,y,.1),(*b,.1),.75,.75,'181a21',rough=.4,**L);x,y=b;a+=r.uniform(-.7,.7)
        return m,ex
    G.base(ex,'DIRT','232a28',0,.95)
    for _ in range(9500):
        x,y=r.random()*256,r.random()*256;d=G.pnz(x,y);l=r.uniform(2,5.4)*(.5+d);i=min(3,int((d*.7+r.random()*.4)*3.4));a=r.random()*6.28;b=r.uniform(.4,2)
        m.cyl((x,y,0),(x+math.cos(a)*b,y+math.sin(a)*b,l),.95,.35,GRASS[i] if r.random()>.06 else '6e6648','LEAF',rough=.85,sway=.3,grp=1000+i,**L)
    return m,ex
GROUND=('road','walk','flag','grass')
CLIFF=dict(soil='2a2830',edge='2e3a36',stone=('4c4e58','3c3e48','5a5c64','34363f'),root='3e3436',grass=150)
FRAMES=dict(relic=(130,212,60,40),bins=(84,60,42,38),sign=(72,92,36,72),bench=(76,64,38,44),mailbox=(48,56,24,42),hydrant=(44,60,22,46),tree_0=(108,146,44,122),tree_1=(108,146,64,122),tree_2=(120,140,60,112),booth=(48,84,24,70),bush_0=(72,62,34,42),bush_1=(72,66,34,46))
def parts():
    a=dict(lamp=marker(),booth=sos(),bins=bush(0),mailbox=milestone(),bench=broken(),hydrant=marker(),sign=distance(),barrier=broken(),crates=bush(1),door_open=tollbooth(True),door_shut=tollbooth(False),tree_0=dead(0),tree_1=dead(1),tree_2=bare(),bush_0=bush(0),bush_1=bush(1))
    for v in range(3): a[f'island_{v}']=island(v);a[f'decal_litter_{v}']=gravel(v)
    for v in range(4): m=Model(300+v);grass(m,20,7,12,v+60);a[f'tuft_{v}']=m
    for x in(0,1):
        for i in range(4): a[f'car_{x}_{i}']=clump(x,i)
        for v in(0,1): a[f'fence_{x}_{v}']=rail(x,v)
    a.update(relic=relic(),decal_trace=pawn(),decal_paper=pawn(7),decal_manhole=crack(0),decal_grate=crack(1),decal_chalk=gravel(1),decal_hopscotch=crack(2));return a
