"""Walt 的地圖：開不完的末班車。牆就是一輛一輛停著的公車，車裡的人都睡著了；站牌一站接一站，長椅上都有一張剪過的車票。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。"""
import numpy as np
from models import *
from hospital import face
CREAM,STEEL,IRON,WOOD='e6dabd','a9b6b4','33444a','9a6a44'
BODY=('2f6f5c','a8483c','35648a','8a7a3a','6a4a6e')
SEAT=('3f7f72','a85a48','4f6f9a','8f8248')
AMBER='ffb648'
def ticket(m,x,y,z,a,k=3.2,cut=True,c='f4e6c0'):
    """一張車票。cut：右上角剪掉一塊。"""
    q=lambda u,v,h:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a),z+h)
    K=k*.62;P=[(-k,-K),(k*.35,-K),(k*.35,0),(k,0),(k,K),(-k,K)] if cut else [(-k,-K),(k,-K),(k,K),(-k,K)]
    if cut: R=[(-k,-K,k*.35,K),(k*.35,0,k,K)]
    else: R=[(-k,-K,k,K)]
    for u0,v0,u1,v1 in R: m.hexa([q(u0,v0,0),q(u1,v0,0),q(u1,v1,0),q(u0,v1,0)],[q(u0,v0,.6),q(u1,v0,.6),q(u1,v1,.6),q(u0,v1,.6)],c,rough=.85,weight=2.5)
    m.cyl(q(-k*.7,-K*.2,.8),q(k*.1,-K*.2,.8),.4,.4,'b0483c',weight=3);m.cyl(q(-k*.7,K*.45,.8),q(k*.5,K*.45,.8),.35,.35,'6a5a50',weight=3)
def coach(m,L,W,c,on=True,seed=0,people=.6,x0=0,y0=0,H=57,lit=None,doors=None,side=1):
    """一輛沿著 x 停的公車，車頭朝右下。side 是車身那一面在擺設程式裡的編號。"""
    r=random.Random(seed);B=lambda a,b,u,v,z0,z1,col,mat='PLAIN',**k:m.box(x0+a,x0+b,y0+u,y0+v,z0,z1,col,mat,**k)
    p=dict(mat='PAINT',rough=.22,metal=.2)
    B(2,L-2,2,W-2,4,9,'15181e');B(0,L,0,W,8,26,c,**p);B(0,L,0,W,26,47,dk(CREAM,.96),**p);B(.6,L-.6,.6,W-.6,47,51,c,**p)
    B(2,L-2,2,W-2,51,54.5,CREAM,**p);B(5,L-5,5,W-5,54,H,dk(CREAM,1.05),**p)
    B(-.4,L+.6,-.4,W+.8,24.4,26.4,'f0c860',weight=1.5);B(-.4,L+.6,-.4,W+.8,8,10,dk(c,.55))
    # 車身：輪子、窗、上車的門
    for x in(20,L-25):
        m.cyl((x0+x,y0+W-4,7.5),(x0+x,y0+W+.6,7.5),9.6,9.6,'10131a');m.cyl((x0+x,y0+W-3,7),(x0+x,y0+W+1.6,7),7.2,7.2,'20242c','RUBBER',rough=.85);m.cyl((x0+x,y0+W,7),(x0+x,y0+W+2.2,7),3.6,3,STEEL,'METAL',rough=.25,metal=.8)
    d=L-9;n=max(int((L-26)//17),1);w=(L-24)/n
    B(d-6.4,d+6.4,W-1,W+1.2,6,46,IRON,'METAL',rough=.4,metal=.4)
    for a in(-5.6,.4): B(d+a,d+a+5.2,W-1,W+1.7,8,44.5,'ffdc92' if on else '24343c','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.1)
    B(d-.3,d+.3,W,W+2.2,7,45,IRON,weight=2)
    if doors is not None: doors.append([side,round(y0*0+d,1)])
    for i in range(n):
        u=4+w*(i+.5);h=w/2-1.7;B(u-h-1,u+h+1,W-1,W+.9,27.6,45.6,IRON,'METAL',rough=.4,metal=.4)
        if on:
            B(u-h,u+h,W-1,W+1.4,29,44.4,'ffd58a','WINDOW',emis=.95);B(u-h,u+h,W-1,W+1.6,42,44.4,'fff2c8','WINDOW',emis=1);B(u-h,u+h,W-1,W+1.6,29,32,dk(SEAT[seed%4],.8),'WINDOW',emis=.5)
            if r.random()<people: # 睡著的人，頭歪一邊靠著窗
                e=r.choice((-1,1));k=dk(r.choice(('4a4660','5a4048','3f5058')),.8);B(u-4.4,u+4.4,W-1,W+1.8,29,35.4,k,'WINDOW',emis=.6);m.ball((x0+u+e*1.8,y0+W+1.4,38),(3.1,1.2,3.3),'2c2230','WINDOW',emis=.5)
                if r.random()<.35: B(u-3.4,u+3.4,W-1,W+2.1,39.4,41,'2c2230','WINDOW',emis=.5)
            if lit is not None and i%2==0: lit.append([side,round(u,1),29,h,15])
        else: B(u-h,u+h,W-1,W+1.4,29,44.4,'22323a','GLASS',rough=.05,metal=.8);B(u-h+1.5,u-h+3,W,W+1.7,30,43,'4a6068','GLASS',rough=.1,weight=1.5)
    for i in range(3): B(6+i*3,7.4+i*3,W,W+1,13,21,dk(c,.6),weight=1.5)
    # 車頭：大擋風玻璃、跑馬燈、兩顆頭燈
    B(L-1,L+1,3,W-3,27,44.6,'ffe0a0' if on else '1d2c36','WINDOW' if on else 'GLASS',emis=.8 if on else 0,rough=.05,metal=0 if on else .8);B(L,L+1.5,W/2-.8,W/2+.8,27,44.6,IRON,weight=2)
    if on: B(L,L+1.3,3,W-3,27,31,'6a5038','WINDOW',emis=.5);m.cyl((x0+L+1.2,y0+W*.72,32),(x0+L+1.8,y0+W*.72,32),4,4,'2c2230','WINDOW',emis=.4)
    B(L-1,L+1.6,6,W-6,45.6,51,'14171d');B(L,L+2.2,9,W-9,47,49.6,AMBER if on else '4a3a28','GLOW' if on else 'PLAIN',emis=1 if on else 0,weight=2)
    for y in(8,W-8): m.cyl((x0+L-1,y0+y,16),(x0+L+1.6,y0+y,16),4.4,4.4,STEEL,'METAL',metal=.7,rough=.25);m.cyl((x0+L,y0+y,16),(x0+L+2.2,y0+y,16),3.3,3.3,'fff2c8' if on else '8a9490','GLOW' if on else 'GLASS',emis=1 if on else 0)
    B(L-1,L+2.6,2,W-2,8,11.6,STEEL,'METAL',rough=.25,metal=.7);B(L,L+1.4,W/2-6,W/2+6,13,16.6,'f0ead8',weight=2)
    # 車頂：冷氣、天窗、號碼
    B(L*.16,L*.42,W*.2,W*.8,H,H+6,dk(CREAM,.86),**p)
    for i in range(5): B(L*.18+i*L*.045,L*.18+i*L*.045+1.6,W*.26,W*.74,H+5.6,H+6.8,'5a6660')
    B(L*.56,L*.7,W*.32,W*.68,H,H+2,dk(c,1.1),**p);B(L*.8,L*.9,W*.22,W*.78,H-.4,H+.5,AMBER,weight=2);B(L*.83,L*.87,W*.3,W*.7,H,H+1,c,weight=2.5)
def house(w,h,v):
    """停著的公車。v 越大，車裡的人越少，最後連燈都關了。"""
    m=Model(w*7+h*5+v);X,Y=w*32,h*32;lit=[];doors=[];s=1
    if w<h: m.T=lambda q:(q[1],q[0],q[2]);X,Y=Y,X;s=2
    coach(m,X-4,Y-6,BODY[(w*3+h+v*2)%5],on=v<4,seed=w*17+h*5+v,people=.85-.24*v,x0=2,y0=3,lit=lit,doors=doors,side=s)
    lit=[[a,round(u+2,1),z,W,Hh] for a,u,z,W,Hh in lit];doors=[[a,round(u+2,1)] for a,u in doors]
    if w<h: X,Y=Y,X
    m.T=None;return m,dict(X=X,Y=Y,H=57,top=70,lit=lit,doors=doors)
def lamp():
    """站牌，上面掛一盞燈。燈的位置和路燈一樣。"""
    m=Model(1);k=dict(mat='METAL',rough=.3,metal=.6)
    m.cyl((0,0,0),(0,0,3),7.6,7,'8a8f8c');m.cyl((0,0,3),(0,0,80),1.6,1.4,'3f8a72',weight=1.6,**k)
    m.cyl((-1,0,57),(1.4,0,57),9.6,9.6,'f2ead6','PAINT',rough=.3);m.cyl((-1.4,0,57),(1.8,0,57),7.8,7.8,'c8483c','PAINT',rough=.3);m.box(1.6,2.6,-5,5,54.4,59.6,'f2ead6',weight=2)
    m.box(-1.2,1.4,-6,6,24,44,'f2ead6','PAINT',rough=.3)
    for i in range(4): m.box(1.2,2,-4.6,4.6-1.6*(i%2),27+i*4,28.4+i*4,'6a7a74',weight=2)
    x,y=12.5,-12.5;m.cyl((0,0,79),(x,y,75),1.2,1.2,'3f8a72',weight=1.6,**k);m.cyl((x,y,70.5),(x,y,75),6.4,2,'3f8a72',**k);m.cyl((x,y,64),(x,y,70.5),3.4,4.8,'fff0b4','GLOW',emis=1);return m
def pole(m,x,y,h=40): m.cyl((x,y,0),(x,y,h),1.1,1.1,STEEL,'METAL',metal=.6,rough=.3,weight=1.8)
def bench():
    """候車的長椅，椅面上放著一張剪過的車票。"""
    m=Model(8);k=dict(mat='METAL',rough=.35,metal=.6)
    for x in(-13,13): m.cyl((x,-6,0),(x,-7,26),1.2,1.2,IRON,**k);m.cyl((x,6,0),(x,6,12),1.2,1.2,IRON,**k);m.box(x-1,x+1,-6,8,17,18.6,IRON,**k)
    for i,y in enumerate((-4,-.2,3.6,7)): m.box(-17,17,y-1.5,y+1.5,11.6,13.4,dk('5a9a80',1-.07*(i%2)),'PLANK',ra=99,rough=.5)
    for i,z in enumerate((16,20.6,25.2)): m.box(-17,17,-7.6-i*.4,-6-i*.4,z,z+3.4,dk('64a88c',1-.07*(i%2)),'PLANK',ra=99,rough=.5)
    ticket(m,3,2,13.6,.25,4.6);return m
def tall(v):
    """擋視線的東西：候車亭的燈箱、站牌柱、立起來的路線牌。"""
    m=Model(60+v);r=random.Random(v+5)
    if v==0: # 燈箱廣告：一片海，一張空椅子
        m.box(-15,15,-5,5,0,5,IRON);m.box(-15,15,-4,4,5,66,IRON,'METAL',rough=.4,metal=.5);m.box(-13,13,3,4.8,9,60,'9fe0d8','WINDOW',emis=.75);m.box(-13,13,4,5,9,26,'4fa098','WINDOW',emis=.8);m.ball((5,4.6,48),(4.6,.8,4.6),'fff2c0','GLOW',emis=1);m.box(-8,-1,4.4,5.6,17,19,'f2ead6','WINDOW',emis=.9,weight=2);m.box(-8,-6.8,4.4,5.6,17,28,'f2ead6','WINDOW',emis=.9,weight=2);m.box(-2.2,-1,4.4,5.6,12,19,'f2ead6','WINDOW',emis=.9,weight=2);m.box(-8,-6.8,4.4,5.6,12,19,'f2ead6','WINDOW',emis=.9,weight=2);m.box(-16,16,-6,6,62,68,'3f8a72','PAINT',rough=.3)
    elif v==1: # 四面都是時刻表，每一班都一樣
        m.cyl((0,0,0),(0,0,4),11,10,IRON);m.box(-8,8,-8,8,4,62,'e6dabd','PAINT',rough=.4);m.box(-9,9,-9,9,60,66,'c8483c','PAINT',rough=.3);m.box(-9.4,9.4,-9.4,9.4,8,10,'c8483c')
        for i in range(10):
            for a,b in((-6,-1),(1,6)): m.box(a,b,7.8,8.8,14+i*4.4,16+i*4.4,'5a5a5e',weight=1.8);m.box(7.8,8.8,a,b,14+i*4.4,16+i*4.4,'5a5a5e',weight=1.8)
        m.cyl((0,0,66),(0,0,69),5,5,'f2ead6','PAINT',rough=.3);m.cyl((0,0,69),(0,0,69.8),4,4,'fff2c8','GLOW',emis=.8)
    else: # 換下來的路線牌疊成一堆
        for i in range(7):
            a=r.uniform(-.25,.25);y=-9+i*2.8;h=r.uniform(44,62);w=r.uniform(9,13);c=(BODY+('e6dabd','c8483c'))[i];m.hexa([(-w,y,0),(w,y,0),(w,y+1.8,0),(-w,y+1.8,0)],[(-w+a*20,y-3,h),(w+a*20,y-3,h),(w+a*20,y-1.2,h),(-w+a*20,y-1.2,h)],c,'PAINT',rough=.4)
        m.box(-9,9,9.6,11.4,14,20,'f2ead6',weight=2);m.box(-9,6,9.6,11.4,26,28.4,'f2ead6',weight=2);m.box(-14,14,10,13,0,5,WOOD,'PLANK',ra=9)
    return m
def seats(axis,c,v):
    """從車上拆下來的雙人座，兩排。有的位子上還留著東西。"""
    m=Model(4+v);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));r=random.Random(v+3)
    for x in(-26,3):
        m.box(x,x+3,-13,-11,0,9,IRON,'METAL',metal=.5);m.box(x+14,x+17,-13,-11,0,9,IRON,'METAL',metal=.5);m.box(x,x+3,12,14,0,9,IRON,'METAL',metal=.5);m.box(x+14,x+17,12,14,0,9,IRON,'METAL',metal=.5)
        for y in(-14,.5):
            m.box(x,x+18,y,y+13.5,9,14,c,rough=.95);m.box(x+1,x+17,y+1,y+12.5,13.6,15,dk(c,1.18),rough=.95);m.hexa([(x-1,y,12),(x+4,y,12),(x+4,y+13.5,12),(x-1,y+13.5,12)],[(x-5,y,34),(x-1,y,34),(x-1,y+13.5,34),(x-5,y+13.5,34)],c,rough=.95);m.hexa([(x+3.4,y+2,15),(x+4.6,y+2,15),(x+4.6,y+11.5,15),(x+3.4,y+11.5,15)],[(x-.6,y+2,31),(x+.4,y+2,31),(x+.4,y+11.5,31),(x-.6,y+11.5,31)],dk(c,1.25),rough=.95)
            m.cyl((x-3,y+2,34.6),(x-3,y+11.5,34.6),1.3,1.3,STEEL,'METAL',rough=.2,metal=.8)
    if v==0: m.box(10,17,3,10,15,23,'8a5a40',rough=.7);m.cyl((13.5,3.4,23),(13.5,9.6,23),1,1,'5a3a2c',weight=2)
    if v==1: m.ball((-14,-7,17),(5,5,2.4),'c8a060');m.cyl((-14,-7,17),(-14,-7,21),3,2.6,'c8a060')
    if v==2: m.cyl((8,-11,15.6),(20,-4,15.6),1.6,1,'35648a',weight=2)
    if v==3: ticket(m,-13,7,15.2,.4,3.6)
    return m
def machine():
    """售票機，紅燈一直閃，沒有人按。"""
    m=Model(9);m.box(-10,10,-8,8,0,46,'3f8a72','PAINT',rough=.3);m.box(-11,11,-9,9,44,50,'c8483c','PAINT',rough=.3);m.box(-7.6,7.6,7,8.8,28,41,'fff0c0','WINDOW',emis=.9)
    for i in range(3): m.box(-6+i*4.4,-3+i*4.4,8,9.6,30.4,33,('c8483c','35648a','3f8a72')[i],weight=2)
    m.box(-6,6,8.4,9.4,36,38,'5a4038',weight=2);m.box(-6,6,7,9,12,19,'14171d');ticket(m,0,10,14,0,3.4,False);m.box(4,7,7.6,9,22,25,STEEL,'METAL',metal=.6);m.ball((0,0,52),(3.4,3.4,3),'ff6a50','GLOW',emis=1);return m
def farebox():
    m=Model(11);m.cyl((0,0,0),(0,0,14),2,2,STEEL,'METAL',metal=.6,rough=.3);m.cyl((0,0,0),(0,0,2),6,6,IRON);m.box(-6.4,6.4,-6,6,13,31,'c8483c','PAINT',rough=.3);m.box(-4.6,4.6,5,6.8,20,29,'cfe6e0','GLASS',rough=.05);m.box(-7,7,-6.6,6.6,31,33.6,STEEL,'METAL',rough=.25,metal=.7);m.box(-3,3,-.8,.8,33,34.2,'14171d')
    for i in range(4): m.cyl((-3+i*2,6.4,21),(-3+i*2,7.4,21),1,1,'e8c050','METAL',metal=.8,rough=.2,weight=2)
    return m
def bin_():
    m=Model(12);r=random.Random(6);m.cyl((0,0,0),(0,0,20),6,7,'3f6a60','METAL',rough=.4,metal=.3);m.cyl((0,0,19),(0,0,21),7.6,7.6,IRON);m.cyl((0,0,20.6),(0,0,21.4),5,5,'101418')
    for i in range(7): a=i*.9;ticket(m,math.cos(a)*r.uniform(9,13),math.sin(a)*r.uniform(9,13),.3,a*2,2.6)
    ticket(m,1,1,21.6,.6,2.8);return m
def cone():
    m=Model(17);m.box(-7,7,-7,7,0,2.4,'20242c');m.cyl((0,0,2),(0,0,24),5.6,1.4,'d8643c','PAINT',rough=.5)
    for z,a in((9,4.4),(16,3)): m.cyl((0,0,z),(0,0,z+3.6),a+.3,a-.7,'f2ead6','PAINT',rough=.4)
    return m
def table():
    """時刻表：每一格都寫著末班。"""
    m=Model(13)
    for x in(-15,15): pole(m,x,0,56)
    m.box(-18,18,-1.4,1.4,20,56,'3f8a72','PAINT',rough=.3);m.box(-16,16,1,2.2,22,48,'1a2622','PAINT',rough=.3);m.box(-16,16,1,2.4,50,54,'f2ead6','PAINT',weight=2)
    for i in range(5): m.box(-14,-5,2,3,25+i*4.6,27+i*4.6,AMBER,'GLOW',emis=.9 if i==2 else .45,weight=2);m.box(-1,13-3*(i%2),2,3,25+i*4.6,27+i*4.6,AMBER,'GLOW',emis=.9 if i==2 else .45,weight=2)
    return m
def rail():
    """排隊的欄杆。"""
    m=Model(14)
    for x in(-14,0,14): pole(m,x,0,26);m.cyl((x,0,0),(x,0,1.6),4,4,IRON);m.ball((x,0,27),2,'e8c050','METAL',metal=.7,rough=.2)
    for x in(-14,0):
        for i in range(5): a=i/5;b=(i+1)/5;f=lambda t:(x+14*t,0,23-9*math.sin(t*math.pi));m.cyl(f(a),f(b),1.1,1.1,'c8483c',weight=2)
    return m
def lost():
    """沒有人領的東西：皮箱、帽子、傘。"""
    m=Model(18);m.box(-12,9,-8,6,0,15,'8a5a40',rough=.6);m.box(-12.4,9.4,-8.4,6.4,6.6,8.4,'5a3a2c');[m.box(x,x+2.4,5.6,7,2,13,'c8a060','METAL',metal=.5,weight=2) for x in(-7,4)]
    m.box(-9,7,-6,4,15,26,'35648a',rough=.6);m.box(-9.4,7.4,-6.4,4.4,20,21.4,'22406a');m.cyl((-1,4.4,23.4),(3,4.4,23.4),.9,.9,'e8c050',weight=2);m.cyl((-2,-1,26),(-2,-1,27),6.4,6.4,'6a5a50');m.cyl((-2,-1,27),(-2,-1,31.6),4,3.6,'6a5a50');m.cyl((-2,-1,27),(-2,-1,28.4),4.2,4.2,'2c2230')
    m.cyl((12,8,1),(9,-2,30),1.8,.8,'2c2230',weight=2);m.cyl((9,-2,30),(7,0,33),.8,.8,WOOD,weight=2);return m
def puddle(v):
    m=Model(300+v);r=m.r
    if v==1: m.cyl((0,0,0),(0,0,.5),8,8,'5a7a80','GLASS',rough=.05);m.cyl((5,3,0),(5,3,.6),5,5,'5a7a80','GLASS',rough=.05);return m
    if v==2: m.cyl((-3,0,1.2),(5,2,1.2),1.2,1.2,'2c2230');m.box(-1,2,-2,2,0,1.4,'8a5a40');return m
    for i in range(3+v): ticket(m,r.uniform(-7,7),r.uniform(-6,6),i*.5,r.random()*6,r.uniform(2.4,3.2))
    return m
def guardrail(axis,v=0):
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(mat='METAL',rough=.35,metal=.5)
    for x in(-12,4): m.box(x,x+3,-13.4,-11,0,20,'7a8884',**k)
    m.box(-16,16,-12,-10.4,9,18,STEEL,**k);m.box(-16,16,-11,-9.8,12.4,14.6,'6a7a76',weight=1.5)
    for x in(-10,6): m.box(x,x+3,-10.4,-9.2,15,17,'ff6a50' if v else 'f0c860','GLOW',emis=.7,weight=3)
    return m
def front(is_open):
    """最後一班車的車頭，門在正中間。"""
    m=Model(10);p=dict(mat='PAINT',rough=.22,metal=.2);c='2f6f5c'
    m.box(-25,25,-10,5,8,30,c,**p);m.box(-25,25,-10,5,30,56,CREAM,**p);m.box(-24,24,-9,4,56,68,c,**p);m.box(-22,22,-10,3,68,71,CREAM,**p);m.box(-24,24,-9,4,3,9,'15181e');m.box(-25.4,25.4,-10,5.8,28.6,30.6,'f0c860',weight=1.5)
    m.box(-17,17,4,5.8,59,66,'14171d');[m.box(-14+i*7.6,-9+i*7.6,5,6.4,61,64.4,AMBER,'GLOW',emis=1,weight=2) for i in range(4)]
    for s in(-1,1): m.box(min(s*13,s*23),max(s*13,s*23),4,5.8,33,53,'ffdc92' if is_open else '22323a','WINDOW' if is_open else 'GLASS',emis=.9 if is_open else 0,rough=.05);m.cyl((s*18.5,4,17),(s*18.5,6.4,17),4.6,4.6,STEEL,'METAL',metal=.7,rough=.25);m.cyl((s*18.5,5,17),(s*18.5,7.2,17),3.4,3.4,'fff2c8' if is_open else '7f8a86','GLOW' if is_open else 'GLASS',emis=1 if is_open else 0)
    m.box(-11.6,11.6,3,6,3,55,IRON,'METAL',rough=.4,metal=.4)
    if is_open:
        m.box(-9.6,9.6,2,6.4,5,53,'fff0c4','WINDOW',emis=1);m.box(-9.6,9.6,2,7,3,8,'8a9490');m.box(-9.6,9.6,2,9,0,3.6,'8a9490')
        for s in(-1,1): m.box(min(s*8,s*10.6),max(s*8,s*10.6),5,13,5,53,'9fd0c0','GLASS',rough=.1)
    else:
        for x in(-9.6,.5): m.box(x,x+9.1,4,6.8,5,53,'2c4a4c','GLASS',rough=.06,metal=.7);m.box(x+1,x+2.2,6,7.4,8,50,'7fa8a0','GLASS',rough=.2,weight=1.5)
        m.box(-.5,.5,5,7.6,5,53,IRON,weight=2.5)
    return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];m.L+=(bench() if v==0 else lamp() if v==1 else cone()).L;return m
def painted(kind):
    m=Model(36)
    if kind=='light': m.box(-13,13,-9,9,0,.4,'c8a860',rough=.4) # 車窗落在地上的光
    if kind=='skid':
        for y in(-6,6): [m.cyl((-52+i*10,y+math.sin(i*.5)*3,.3),(-42+i*10,y+math.sin(i*.5+.5)*3,.3),1.6,1.6,'1a1f22',weight=1.6) for i in range(10)]
    if kind=='arrow':
        for a,b in(((-16,0,.4),(12,0,.4)),((12,0,.4),(3,-8,.4)),((12,0,.4),(3,8,.4))): m.cyl(a,b,1.9,1.9,'e8d8a0',weight=2)
    return m
def litter(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(4): ticket(m,r.gauss(0,1)*11,r.gauss(0,1)*7,0,r.random()*6,r.uniform(2.3,3))
    return m
def ground(kind,G):
    """車道是濕的柏油，月台是大塊水泥加一排黃色導盲磚，候車室是小方磚，停車場是舊水泥。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    if kind=='road':
        G.base(ex,'ASPHALT','3c4a50',0,.5)
        for _ in range(26): x,y=r.random()*256,r.random()*256;m.cyl((x,y,-.6),(x,y,.12),r.uniform(5,13),r.uniform(5,13),'2c3c44','GLASS',rough=.06,**L)
        return m,ex
    if kind=='lot':
        G.base(ex,'CONC','66706c',0,.75)
        for a in range(4): m.box(a*64-.6,a*64+.6,-900,900,-.5,.2,'48524e',**L);m.box(-900,900,a*64-.6,a*64+.6,-.5,.2,'48524e',**L)
        return m,ex
    G.base(ex,'DIRT','28332f',-1.2,.9)
    def slab(x,y,w,h,c,rough,gap=.5,z=None):
        z=r.uniform(-.2,.15) if z is None else z;m.hexa([(x+gap,y+gap,-3),(x+w-gap,y+gap,-3),(x+w-gap,y+h-gap,-3),(x+gap,y+h-gap,-3)],[(x+gap+.3,y+gap+.3,z),(x+w-gap-.3,y+gap+.3,z),(x+w-gap-.3,y+h-gap-.3,z),(x+gap+.3,y+h-gap-.3,z)],c,rough=rough,**L)
    if kind=='walk':
        for a in range(4):
            for b in range(8):
                if b==3 and a in(0,1,2,3): # 導盲磚
                    for i in range(4): slab(a*64+i*16,b*32,16,16,dk('c89a3c',r.uniform(.92,1.06)),.6);slab(a*64+i*16,b*32+16,16,16,dk('8f9c94',r.uniform(.92,1.04)),.6)
                    for i in range(8):
                        for j in range(2): m.ball((a*64+4+i*8,b*32+4+j*8,.2),(1.7,1.7,.9),'e0b24c',grp=60,**L)
                else: slab(a*64+(b%2)*32,b*32,64,32,dk('8f9c94',r.uniform(.9,1.05)),r.uniform(.45,.7),.8)
    else:
        for a in range(16):
            for b in range(16): slab(a*16,b*16,16,16,dk('6f9084' if (a+b)%2 else 'c4c2a8',r.uniform(.92,1.05)),r.uniform(.2,.4))
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(bench=(68,64,34,42),sign=(64,88,32,72),mailbox=(44,60,22,48),crates=(68,68,34,46))
GROUND=('road','walk','brick','lot')
CLIFF=dict(soil='2c3834',edge='8f9c94',stone=('7a8884','56645f','a0aca6','48544f'),root='33444a',grass=0)
def king_bus(axis):
    """王叫來的那一班車。原點在車子正中間。"""
    m=Model(50+axis)
    if axis: m.T=lambda q:(q[1],q[0],q[2])
    coach(m,148,50,'2f6f5c',seed=9,people=0,x0=-74,y0=-25);return m
KING={f'king_bus_{a}':(lambda a=a:king_bus(a),236,186,118,124) for a in(0,1)}
def relic():
    """終點站的椅子：她帶的便當和熱水瓶，旁邊壓著一張沒剪的票，留給別人的位子。"""
    m=Model(41);k=dict(mat='METAL',rough=.35,metal=.6)
    for x in(-15,15): m.cyl((x,-6,0),(x,-7,27),1.2,1.2,IRON,**k);m.cyl((x,6,0),(x,6,12),1.2,1.2,IRON,**k)
    for i,y in enumerate((-4,-.2,3.6,7)): m.box(-19,19,y-1.5,y+1.5,11.6,13.4,dk('8a6a4c',1-.07*(i%2)),'PLANK',ra=99,rough=.5)
    for i,z in enumerate((16,20.6,25.2)): m.box(-19,19,-7.6-i*.4,-6-i*.4,z,z+3.4,dk('96765a',1-.07*(i%2)),'PLANK',ra=99,rough=.5)
    m.box(-15,-4,-4,5,13.4,21,'c8586a',rough=.95);m.box(-15.4,-3.6,-.6,1.4,13.4,21.6,'f0d8c8',weight=2);m.box(-10.4,-8.6,-4.4,5.4,13.4,21.6,'f0d8c8',weight=2);m.ball((-9.5,.4,22.6),(3.4,2.4,1.8),'f0d8c8',weight=2)
    m.cyl((0,-1,13.4),(0,-1,24),2.9,2.9,'3f8a72','PAINT',rough=.3);m.cyl((0,-1,24),(0,-1,28),2.4,2.2,'f2ead6','PAINT',rough=.3);ticket(m,10,2,13.8,-.2,5,False,'fff4d2')
    m.cyl((22,-8,0),(22,-8,40),1.1,1.1,STEEL,weight=1.8,**k);m.cyl((22,-8,34),(22,-8,40),2.6,3.6,'ffe6b0','GLOW',emis=1);return m
def trace():
    """剪過的車票，缺了一角。"""
    m=Model(42);ticket(m,0,0,0,.45,8.6);return m
def parts():
    a=dict(lamp=lamp(),booth=machine(),bins=bin_(),mailbox=farebox(),bench=bench(),hydrant=cone(),sign=table(),barrier=rail(),crates=lost(),door_open=front(True),door_shut=front(False))
    for v in range(3): a[f'tree_{v}']=tall(v);a[f'island_{v}']=island(v)
    a['bush_0']=cone();a['bush_1']=lost()
    for v in range(4): a[f'tuft_{v}']=puddle(v)
    for i in range(4):
        for x in(0,1): a[f'car_{x}_{i}']=seats(x,SEAT[i],i)
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=guardrail(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=painted('light'),decal_hopscotch=painted('skid'),decal_chalk=painted('arrow'),**{f'decal_litter_{v}':litter(v) for v in range(3)})
    return a
def tiny(n=16,cell=(60,56)):
    """技能「公車折返」飛出去的小公車，每一格轉一個方向。"""
    from PIL import Image
    sheet=Image.new('RGBA',(cell[0]*n,cell[1]))
    for i in range(n):
        t=i*2*math.pi/n;m=Model(70);k=.29;m.T=lambda q:((q[0]*math.cos(t)-q[1]*math.sin(t))*k,(q[0]*math.sin(t)+q[1]*math.cos(t))*k,q[2]*k)
        coach(m,132,50,'c8483c',seed=9,people=0,x0=-66,y0=-25);im=shade(render(m,cell[0],cell[1],cell[0]//2,34,ground=0)[0]);sheet.paste(Image.fromarray(im),(i*cell[0],0))
    return sheet
if __name__=='__main__':
    import native
    tiny().save(native.ART/'skills/bus.png')
