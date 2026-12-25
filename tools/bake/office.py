"""Grace 的地圖：沒有牆的辦公室。凌晨兩點，全是玻璃，裡面的人都背對你。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。"""
from models import *
from hospital import face
FRAME,SLAB,TRIM='39465c','55627c','cdd6e2'
DESK,CARD='b9a48c','b98f62'
COAT,COAT2='3f8a5c','2f6a4a' # 他忘在椅子上的外套，整張地圖只有它是綠的
SHIRT=('8a93b8','a08aa6','7f9aa6','9a9484')
def paper(m,x,y,z,a,k=3.2,lines=3,cross=True):
    """一張名單。cross：最上面那一行劃掉了。"""
    q=lambda u,v,h:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a),z+h)
    K=k*1.3;m.hexa([q(-k,-K,0),q(k,-K,0),q(k,K,0),q(-k,K,0)],[q(-k,-K,.5),q(k,-K,.5),q(k,K,.5),q(-k,K,.5)],'eef1f4',rough=.85,weight=2)
    for i in range(lines): m.cyl(q(-k*.65,-K*.6+i*k*.62,.8),q(k*(.6-.4*(i%2)),-K*.6+i*k*.62,.8),.45,.45,'3a4056',weight=3)
    if cross and lines: m.cyl(q(-k*.8,-K*.6,1.1),q(k*.8,-K*.6+.5,1.1),.55,.55,'2f6fd0',weight=4)
def plant(m,x,y,z,s=1,c='5f8f6a'):
    r=random.Random(int(x*7+y*3+z));m.cyl((x,y,z),(x,y,z+8*s),3.4*s,4.4*s,'e4e6e8','PAINT',rough=.3)
    for i in range(9): a=i*2.4;d=r.uniform(3,6)*s;h=r.uniform(9,16)*s;m.cyl((x,y,z+7*s),(x+math.cos(a)*d,y+math.sin(a)*d,z+h),.7*s,.4*s,dk(c,.8),weight=1.6);m.ball((x+math.cos(a)*d,y+math.sin(a)*d,z+h),(2.4*s,2.4*s,1.5*s),dk(c,r.uniform(.85,1.2)),rough=.8)
def house(w,h,v):
    """一間玻璃會議室。裡面的人都背對窗戶，沒有人轉頭。v 越大，空位越多。"""
    r=random.Random(w*61+h*37+v*13);m=Model(w*7+h*5+v);X,Y=w*32,h*32;H=64;wb,at=face(m,X,Y);lit=[];doors=[]
    m.box(1,X-1,1,Y-1,0,H,'2a3448',rough=.6)
    for s,n in((1,X),(2,Y)):
        wb(s,-.5,n+1,0,5,-1,2,FRAME,'METAL',rough=.4,metal=.5);wb(s,-1,n+2,H-6,H,-1,2.6,FRAME,'METAL',rough=.4,metal=.5)
        k=n//32
        for i in range(k):
            u=i*32+16;is_door=i==(0 if s==1 else k-1);on=r.random()<.72-.09*v;W=15
            wb(s,u-16.4,u-15,5,H-6,-1,2.2,FRAME,'METAL',rough=.35,metal=.6)
            if is_door: # 玻璃門，旁邊一個刷卡的燈
                wb(s,u-W,u+W,5,H-6,-1,.8,'34445e','GLASS',rough=.06,metal=.7);wb(s,u-10,u+10,1,48,-1,1.8,'9fc4d8','WINDOW',emis=.42);wb(s,u-11.2,u-9.8,0,50,-1,2.8,TRIM);wb(s,u+9.8,u+11.2,0,50,-1,2.8,TRIM);wb(s,u-11.2,u+11.2,48.6,50.4,-1,2.8,TRIM)
                wb(s,u+6.6,u+7.8,17,31,-1,4.2,'e6ecf2','METAL',rough=.2,metal=.8,weight=2.5);wb(s,u-10,u+10,26,28,-1,2.2,'e8f2f6','WINDOW',emis=.5)
                g=u+14;wb(s,g-1.8,g+1.8,22,28,-1,3.4,'1e2638');m.ball(at(s,g,3.6,26.4),1.3,'8ff0c8','GLOW',emis=1,weight=3);doors.append([s,round(g,1)]);continue
            z,Hh=7,H-14
            if on:
                wb(s,u-W,u+W,z,z+Hh,-1,1,'cfe6f2','WINDOW',emis=.9);wb(s,u-W,u+W,z+Hh-7,z+Hh-5,-1,1.4,'ffffff','WINDOW',emis=1)
                # 背對著你坐，或背對著你站。後腦勺，沒有臉
                for a in((-7,6) if r.random()<.75-.1*v else (r.choice((-6,5)),)):
                    c=dk(r.choice(SHIRT),.62);hair=r.choice(('2c2834','3d3038','4a4046'))
                    if r.random()<.5: wb(s,u+a-3.6,u+a+3.6,z,z+24,-1,1.7,c,'WINDOW',emis=.6);wb(s,u+a-4.6,u+a+4.6,z+12,z+23,-1,1.8,c,'WINDOW',emis=.6);m.ball(at(s,u+a,1.6,z+28),(3.3,1.2,3.8) if s==1 else (1.2,3.3,3.8),hair,'WINDOW',emis=.5)
                    else: wb(s,u+a-4.4,u+a+4.4,z,z+13,-1,2,'39415a','WINDOW',emis=.6);wb(s,u+a-3.8,u+a+3.8,z+12,z+16,-1,1.7,c,'WINDOW',emis=.6);m.ball(at(s,u+a,1.6,z+20),(3.1,1.2,3.6) if s==1 else (1.2,3.1,3.6),hair,'WINDOW',emis=.5)
                wb(s,u-W,u+W,z+31,z+33.6,-1,2.1,'f4fbff','WINDOW',emis=.8) # 玻璃上的霧面條
                lit.append([s,round(u,1),z,W,Hh])
            else:
                wb(s,u-W,u+W,z,z+Hh,-1,1,'2c3a54','GLASS',rough=.05,metal=.85);wb(s,u-W,u+W,z+31,z+33.6,-1,1.5,'7f93ac','GLASS',rough=.3)
                if r.random()<.6: # 收到一半的百葉
                    for a in range(5): wb(s,u-W,u+W,z+Hh-2.6-a*2.6,z+Hh-1.2-a*2.6,-1,2,'93a0b4',rough=.6)
            wb(s,u-.5,u+.5,z,z+Hh,-1,2.2,FRAME,weight=2.5)
    # 屋頂：輕鋼架，日光燈管一排一排，只亮幾支
    m.box(-1.6,X+1.8,-1.6,Y+1.8,H,H+4,FRAME,'METAL',rough=.5,metal=.4);m.box(2,X-2,2,Y-2,H+3,H+4.2,'46526a',rough=.8)
    for x in range(w*2):
        for y in range(h*2):
            q=r.random();a,b=x*16,y*16
            if q<.24:
                on=r.random()<.5;m.box(a+1,a+15,b+3,b+13,H+4,H+5.8,TRIM)
                for d in(4.4,8.8): m.box(a+2,a+14,b+d,b+d+2.8,H+5,H+6.4,'eefbff' if on else '8794a6','GLOW' if on else 'PLAIN',emis=1 if on else 0)
            elif q<.3: m.box(a+3,a+13,b+3,b+13,H+4,H+5.6,'2c3548');[m.box(a+3.6+i*2.4,a+4.8+i*2.4,b+4,b+12,H+5,H+6,'5c6880') for i in range(4)]
            else: m.box(a+.6,a+15.4,b+.6,b+15.4,H+4,H+5+r.uniform(-.2,.2),dk(SLAB,r.uniform(.88,1.12)),rough=.85)
    if min(w,h)>=2: # 冷氣主機
        a,b=X*.6,Y*.42;m.box(a-14,a+14,b-10,b+10,H+4,H+16,'8a96aa','METAL',rough=.45,metal=.4);m.cyl((a-4,b,H+16),(a-4,b,H+17.4),7,7,'2c3548');m.cyl((a-4,b,H+17),(a-4,b,H+18),2,2,TRIM)
        for i in range(4): m.box(a+6,a+12.6,b+10,b+11,H+6+i*2.4,H+7.2+i*2.4,'3b4458')
    return m,dict(X=X,Y=Y,H=H,top=H+20,lit=lit,doors=doors)
def lamp():
    """立在走道的感應燈。人走過才亮。燈的位置和路燈一樣。"""
    m=Model(1);k=dict(mat='METAL',rough=.3,metal=.6);c='8c9ab0'
    m.box(-7,7,-5,5,0,2.4,c,**k);m.cyl((0,0,2),(0,0,80),1.5,1.3,c,weight=1.6,**k)
    x,y=12.5,-12.5;m.cyl((0,0,79),(x,y,72),1.2,1.2,c,weight=1.6,**k)
    m.box(x-10,x+10,y-5,y+5,67,70.5,'dfe6ee','PAINT',rough=.3)
    for d in(-3.6,.6): m.box(x-9,x+9,y+d,y+d+3,65.6,67.6,'f2fcff','GLOW',emis=1)
    m.box(-2.4,2.4,1,3,40,46,'1e2638');m.ball((0,3.2,43),1.2,'8ff0c8','GLOW',emis=1,weight=3);return m
def desk(axis,packed):
    """兩張併在一起的桌子。packed：東西收進紙箱，螢幕關了。"""
    m=Model(4+packed);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(rough=.5)
    for x in(-26,24): m.box(x,x+2,-13,15,0,20,FRAME,'METAL',rough=.4,metal=.5)
    m.box(-28,28,-15,17,20,22.6,DESK,'PLANK',ra=99,rough=.45);m.box(-28,28,-1,.8,22,33,'7c8aa4',rough=.9);m.box(-28.6,28.6,-1.3,1.1,32.4,33.8,TRIM)
    m.box(12,24,3,14,3,20,'aab4c4','PAINT',rough=.4)
    for z in(8.6,14): m.box(15,21,14,14.8,z,z+1.2,FRAME,weight=2)
    for x in(-14,14):
        on=not packed or x<0 and packed==2
        m.box(x-1,x+1,3,4.6,22.6,28,FRAME);m.box(x-7,x+7,3.6,5,27,38,'252d40');m.box(x-6.2,x+6.2,4.8,5.6,28,37.2,'bfe6ff' if on else '1c2436','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.1)
        if on: [m.box(x-5,x-5+q,5.4,6,30+i*2.2,31+i*2.2,'5a86b0','WINDOW',emis=.8,weight=2) for i,q in enumerate((6,9,4))]
        m.box(x-5,x+5,9,12.4,22.6,23.6,'dfe4ec' if not packed else dk(DESK,.92),weight=1.5)
    if packed: # 一箱自己的東西
        m.box(-23,-7,6,16,22.6,32,CARD,rough=.9);m.box(-22,-8,7,15,31,32.4,'4a3a34');m.box(-19,-13,8.4,10,30,39,'e4dccb');m.box(-18.2,-13.8,9.6,10.4,31.4,37.8,'7f9ab0',weight=2);plant(m,-10.4,11,29,.55);m.cyl((-20,13,31),(-20,13,35),1.8,1.8,'d8a24a','PAINT',rough=.3)
    else:
        for x,a in((-24,.2),(4,-.25)): paper(m,x,11,22.7,a,2.8)
        m.cyl((23,11,22.6),(23,11,26.6),1.8,2,'e8ecf0','PAINT',rough=.3)
    for x in(-14,14): # 椅子背
        m.cyl((x,24,0),(x,24,10),1.1,1.1,FRAME);m.box(x-6,x+6,19,28,10,12.6,'4d5a78',rough=.9);m.box(x-5.6,x+5.6,27,29,13,28,'5a6888',rough=.9)
        for a in range(5): t=a*1.257;m.cyl((x,24,2),(x+math.cos(t)*5.4,24+math.sin(t)*5.4,1.2),.8,.7,FRAME)
    return m
def chair():
    """一張椅子，椅背上披著他的外套。"""
    m=Model(8)
    for a in range(5): t=a*1.257+.3;m.cyl((0,0,3),(math.cos(t)*10,math.sin(t)*10,2),1.3,1,FRAME);m.ball((math.cos(t)*10,math.sin(t)*10,1.3),1.5,'20283a')
    m.cyl((0,0,2),(0,0,13),1.7,1.7,'8c9ab0','METAL',metal=.6,rough=.3);m.box(-10,10,-9,10,12,16,'4d5a78',rough=.9);m.box(-9,9,-12,-8.6,17,38,'5a6888',rough=.9)
    # 外套：披在椅背，兩隻袖子垂下來，領口縫著名牌
    m.hexa([(-12,-13.4,14),(12,-13.4,14),(13,-5.4,13),(-13,-5.4,13)],[(-9.6,-13,39),(9.6,-13,39),(9.6,-6.6,39),(-9.6,-6.6,39)],COAT,rough=.95)
    m.cyl((-9,-9.6,38),(9,-9.6,38),3,3,dk(COAT,1.12),rough=.95);m.box(-.7,.7,-6.4,-4.8,14,37,COAT2,weight=2);m.box(-4,4,-6.8,-5,34,38,COAT2,weight=2);m.box(-1.8,1.8,-5.4,-4.5,34.6,37,'f2ead8',weight=3)
    for s in(-1,1): m.cyl((s*10,-9.4,36),(s*13.4,-8,18),3.4,2.6,dk(COAT,.94),rough=.95);m.cyl((s*13.4,-8,18),(s*13.6,-7.8,16),2.8,2.8,COAT2)
    return m
def tall(v):
    """擋視線的東西：檔案櫃、影印機、落地盆栽。"""
    m=Model(60+v);r=random.Random(v+5)
    if v==0:
        for x in(-14,.4):
            m.box(x,x+13.6,-9,9,0,62,'8f9cb4','PAINT',rough=.4)
            for i in range(4): m.box(x+1,x+12.6,9,10.4,2+i*15,15.4+i*15,dk('a3b0c6',r.uniform(.94,1.06)),'PAINT',rough=.4);m.box(x+4.4,x+9.2,10,11.4,10+i*15,11.4+i*15,FRAME,weight=2);m.box(x+4,x+9.6,10,10.9,5.4+i*15,8+i*15,'eef1f4',weight=2)
        m.box(14,15.4,-8,8,40,54,'eef1f4',weight=2);m.box(-10,2,-6,6,62,70,CARD,rough=.9);m.box(4,12,-5,5,62,66,'eef1f4')
    elif v==1: # 影印機一直在印名單
        m.box(-14,14,-11,11,0,34,'c4ccd8','PAINT',rough=.4);m.box(-14.6,14.6,-11.6,11.6,34,38,'6a7890','PAINT',rough=.4);m.box(-14,14,-11,6,38,44,'c4ccd8','PAINT',rough=.4)
        for z in(4,13): m.box(-12,12,11,12.2,z,z+7.6,'aab4c4');m.box(-4,4,12,13.2,z+3,z+4.4,FRAME,weight=2)
        m.box(-11,11,6,12.4,24,31,'1c2436');m.box(-9,9,7,17,24.6,26,'eef1f4');m.box(5,13,6.4,10,38,41,'252d40');m.box(6,12,9.4,10.4,38.6,40.6,'8ff0c8','GLOW',emis=.9,weight=2)
        for i in range(5): paper(m,r.uniform(-9,9),r.uniform(17,24),.4+i*.5,r.uniform(-.7,.7),3)
        m.box(-9,9,-8,4,44,45,'ffffff','GLOW',emis=.6)
    else:
        m.cyl((0,0,0),(0,0,16),8,10,'dfe4ec','PAINT',rough=.3);m.cyl((0,0,14),(0,0,16.4),9,9,'4a3a34');m.cyl((0,0,15),(1,-1,44),1.6,1.1,'7a5a46',weight=1.6)
        for i in range(26): a=i*2.399;z=30+i*1.25;d=13*math.sin((i+4)/31*math.pi);m.ball((math.cos(a)*d,math.sin(a)*d,z),(5.4,5.4,2.6),dk('5f8f7a',r.uniform(.8,1.2)),rough=.8)
    return m
def phone():
    """一直在響的分機，沒有人接。"""
    m=Model(9);m.box(-12,12,-11,11,0,29,'8f9cb4','PAINT',rough=.4)
    for z in(3,16): m.box(-10.6,10.6,11,12.2,z,z+11,'a3b0c6','PAINT',rough=.4);m.box(-3.4,3.4,12,13.2,z+6,z+7.4,FRAME,weight=2)
    m.hexa([(-9,-7,29),(9,-7,29),(9,7,29),(-9,7,29)],[(-9,-7,36),(9,-7,36),(9,7,31.6),(-9,7,31.6)],'252d40','PAINT',rough=.3);m.box(-1,7.6,-5,-1,34.6,36.4,'bfe6ff','WINDOW',emis=1,weight=2)
    for i in range(3):
        for j in range(3): m.box(0+i*2.8,2+i*2.8,.4+j*2.2,1.8+j*2.2,32.4-j*.9,34.4-j*.9,TRIM,weight=2)
    m.cyl((-5.4,-7,38.6),(-5.4,7,34.4),1.8,1.8,'39465c','PAINT',rough=.2)
    for y,z in((-6.4,38),(6.4,34)): m.cyl((-5.4,y,z-2),(-5.4,y,z+1.6),2.7,2.7,'39465c','PAINT',rough=.2)
    m.ball((6.6,-6,38),1.9,'ffc060','GLOW',emis=1,weight=3)
    for a in(-1,1): m.cyl((a*12,-a*12,43),(a*16,-a*16,47),.7,.7,'ffd890','GLOW',emis=1,weight=3);m.cyl((a*13,-a*13,38),(a*18,-a*18,38),.7,.7,'ffd890','GLOW',emis=1,weight=3)
    return m
def shredder():
    m=Model(17);r=random.Random(2);m.box(-9,9,-7,7,0,20,'5a6880','PAINT',rough=.4);m.box(-10,10,-8,8,20,25,'252d40','PAINT',rough=.3);m.box(-7,7,-.8,.8,24.6,25.6,'0c1018');m.box(-5.4,5.4,-.5,.5,25,33,'eef1f4',weight=2);m.cyl((-4,-.8,30),(4,-.8,30),.4,.4,'2f6fd0',weight=3);m.box(-6,6,7,7.8,4,14,'9fb0c8','GLASS',rough=.1);m.ball((7,7.6,22.6),1.1,'8ff0c8','GLOW',emis=1,weight=3)
    for _ in range(14): a=r.random()*6.3;d=r.uniform(8,13);x,y=math.cos(a)*d,math.sin(a)*d;m.cyl((x,y,.5),(x+r.uniform(-4,4),y+r.uniform(-4,4),1),.5,.5,'dfe4ec',weight=2)
    return m
def cooler():
    m=Model(11);m.box(-7,7,-7,7,0,30,'dfe4ec','PAINT',rough=.3);m.box(-5,5,6.4,7.8,16,25,'39465c');m.box(-3.4,-1.4,7,9.4,21,23,'5f9fe0',weight=2);m.box(1.4,3.4,7,9.4,21,23,'e0a04a',weight=2);m.cyl((0,0,30),(0,0,33),3,5.4,'8fc4e0','GLASS',rough=.05);m.cyl((0,0,33),(0,0,50),6.2,6.2,'8fc4e0','GLASS',rough=.05);m.cyl((0,0,34),(0,0,44),5.6,5.6,'bfe6ff','WINDOW',emis=.3);m.box(-5,5,6.8,10,12.4,13.6,'aab4c4');return m
def bin_():
    m=Model(12);r=random.Random(6);m.cyl((0,0,0),(0,0,17),5.6,7.4,'6a7890','METAL',rough=.4,metal=.3);m.cyl((0,0,16),(0,0,17.6),7,7,'252d40')
    for i in range(6): a=i*1.05;m.ball((math.cos(a)*3.6,math.sin(a)*3.6,18+i%2*1.6),2.5,dk('e8ecf0',r.uniform(.88,1)),rough=.9)
    m.ball((10,6,2),2.3,'dfe4ec',rough=.9);return m
def board():
    """白板上的名單，一行一行劃掉。"""
    m=Model(13)
    for x in(-15,15): m.cyl((x,0,3),(x,0,50),1.2,1.2,'8c9ab0','METAL',metal=.6,rough=.3,weight=1.6);m.cyl((x,-7,1.4),(x,7,1.4),1.3,1.3,'8c9ab0')
    m.box(-19,19,-1.4,1.4,19,54,'aab4c4','METAL',metal=.5,rough=.3);m.box(-17.4,17.4,1,2.2,20.6,52.4,'f2f6fa','PAINT',rough=.2)
    for i in range(7):
        z=48-i*4;W=(26,20,24,17,22,19,12)[i];m.box(-14,-14+W,1.8,2.7,z,z+1.3,'3a4056',weight=2.5)
        if i<4: m.box(-15,-12+W,2,3.1,z+.2,z+1.1,'2f6fd0',weight=3.5)
    m.box(-10,10,1.4,4,17.6,19,'8c9ab0');return m
def cart():
    """文件推車，走道走不過去。"""
    m=Model(14);c='8c9ab0'
    for x in(-14,14):
        for y in(-6,6): m.cyl((x,y,3),(x,y,30),1.1,1.1,c,'METAL',metal=.6,rough=.3,weight=1.8);m.ball((x,y,1.7),1.9,'20283a')
    for z in(7,21): m.box(-15,15,-7,7,z,z+1.6,'aab4c4');[m.box(-13+i*5.4,-8.6+i*5.4,-5,5,z+1.6,z+9+(i*7)%4,('5a6f9a','8a7aa0','5f8f8a','a08a6a','6a7890')[i]) for i in range(5)]
    return m
def box_():
    """收好的紙箱：相框、杯子、一盆小植物。"""
    m=Model(18);m.box(-11,11,-8,8,0,15,CARD,rough=.9);m.box(-10,10,-7,7,14,15.4,'4a3a34');m.box(-4,4,8,8.6,9,12,'4a3a34')
    for a in(-1,1): m.hexa([(-11,a*8,14),(11,a*8,14),(11,a*8.6,14),(-11,a*8.6,14)],[(-12,a*12,18),(12,a*12,18),(12,a*12.6,18),(-12,a*12.6,18)],dk(CARD,1.1))
    m.box(-8,-1,-2,-.6,13,24,'e4dccb');m.box(-7,-2,-.8,.2,14.6,22.6,'7f9ab0',weight=2);plant(m,5,2,12,.8);m.cyl((3,-5,13),(3,-5,18),2,2,'d8a24a','PAINT',rough=.3);return m
def loose(v):
    m=Model(300+v);r=m.r
    if v==1: # 員工證，繩子繞了一圈
        for i in range(12): a=i/12*5.6;b=(i+1)/12*5.6;m.cyl((math.cos(a)*5-3,math.sin(a)*4,.6),(math.cos(b)*5-3,math.sin(b)*4,.6),.6,.6,'4f8fd0',weight=2.5)
        m.box(1,8,-5,5,0,1.2,'eef1f4',weight=2);m.box(2.4,6.6,-3.6,.4,.8,1.6,'7f9ab0',weight=2.5);return m
    if v==2: m.cyl((0,0,0),(0,0,6.4),2.4,3.2,'f2f4f6','PAINT',rough=.3);m.cyl((0,0,5.6),(0,0,6.8),3.3,3.3,'5a4438');paper(m,-7,3,0,.6,2.6);return m
    for i in range(3+v): paper(m,r.uniform(-7,7),r.uniform(-6,6),i*.6,r.random()*3,r.uniform(2.4,3),3)
    if v==3: m.ball((7,5,2),2.2,'dfe4ec',rough=.9)
    return m
def screen(axis,v=0):
    """辦公桌隔板。"""
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]))
    m.box(-16,16,-13.6,-11,2,26,'7c8aa4',rough=.95);m.box(-16,16,-14,-10.6,25,27,TRIM)
    for x in(-15.6,14.2): m.box(x,x+1.4,-14,-10.6,0,26,FRAME)
    if v: m.box(-9,-2,-11,-10.2,12,21,'eef1f4',weight=2);m.box(2,8,-11,-10.2,10,18,'f2d45c',weight=2);m.box(-8,-3,-10.6,-9.8,17,18,'2f6fd0',weight=3)
    return m
def lift(is_open):
    """電梯。關著的時候，上面的數字停在 2。"""
    m=Model(10);m.box(-24,24,-10,10,0,2.4,'6a7890','METAL',rough=.4,metal=.4)
    for x in(-21,15): m.box(x,x+6,-5,5,2.4,60,'aab4c4','METAL',rough=.25,metal=.8)
    m.box(-22,22,-6,6,58,72,'8c9ab0','METAL',rough=.3,metal=.7);m.box(-8,8,5.4,7,61,69,'141a28');m.box(-2.6,2.6,6.4,7.8,67,68.4,'ffc060','GLOW',emis=1);m.box(1.4,2.8,6.4,7.8,65,68,'ffc060','GLOW',emis=1);m.box(-2.6,2.6,6.4,7.8,64.4,65.6,'ffc060','GLOW',emis=1);m.box(-2.8,-1.4,6.4,7.8,62,65,'ffc060','GLOW',emis=1);m.box(-2.6,2.6,6.4,7.8,61.6,63,'ffc060','GLOW',emis=1)
    if is_open:
        m.box(-15,15,-4,-2,2.4,58,'fff0cc','WINDOW',emis=1);m.box(-15,15,-3,5,56,58,'fff8e0','GLOW',emis=1)
        for x in(-15,11.6): m.box(x,x+3.4,-1,1.6,2.6,57,'c8d0dc','METAL',rough=.2,metal=.8)
    else:
        for x in(-14.8,.4): m.box(x,x+14.4,-1.4,1.6,2.6,57,'b4becc','METAL',rough=.22,metal=.8);m.box(x+1.4,x+3,1.2,2.2,4,55,'d4dce6','METAL',rough=.2,metal=.8,weight=2)
        m.box(-.6,.6,.8,2,2.6,57,'1c2436',weight=2)
    m.box(17,20,5,6.6,26,33,'39465c');m.ball((18.5,7,30),1.3,'ffc060','GLOW',emis=1,weight=3);return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];m.L+=(chair() if v==0 else lamp() if v==1 else tall(1)).L;return m
def light_patch():
    """玻璃窗落在地上的一格一格亮光。"""
    m=Model(36)
    for x in(-14,0,14): m.box(x-6,x+6,-9,9,0,.4,'aebfd4',rough=.4)
    return m
def cable():
    r=random.Random(8);m=Model(37);P=[(-50+i*10,math.sin(i*1.1)*7+r.uniform(-1,1),.8) for i in range(11)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1,1,'252d40',weight=2)
    m.box(-55,-46,-4,4,0,3,'dfe4ec');return m
def arrow():
    """地上貼的出口箭頭。"""
    m=Model(38)
    for a,b in(((-16,0,.4),(12,0,.4)),((12,0,.4),(3,-8,.4)),((12,0,.4),(3,8,.4))): m.cyl(a,b,1.7,1.7,'8ff0c8',weight=2)
    return m
def litter(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(3): paper(m,r.gauss(0,1)*11,r.gauss(0,1)*7,0,r.random()*3,r.uniform(2.3,3),3)
    return m
def ground(kind,G):
    """走道是一格一格的方塊地毯，大廳是亮面地磚，會議室是木地板。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1));G.base(ex,'DIRT','1c2232',-1.2,.9)
    def slab(x,y,w,h,c,rough,gap=.3,mat='PLAIN'):
        z=r.uniform(-.15,.1);m.hexa([(x+gap,y+gap,-3),(x+w-gap,y+gap,-3),(x+w-gap,y+h-gap,-3),(x+gap,y+h-gap,-3)],[(x+gap+.2,y+gap+.2,z),(x+w-gap-.2,y+gap+.2,z),(x+w-gap-.2,y+h-gap-.2,z),(x+gap+.2,y+h-gap-.2,z)],c,mat,rough=rough,**L)
    if kind=='walk': # 每塊轉 90 度鋪，條紋一橫一直
        for a in range(8):
            for b in range(8):
                c=dk('5c6a8c' if (a*3+b*5)%11 else '7a88ac',r.uniform(.94,1.05))
                for i in range(4):
                    q=dk(c,(1.06,.94,1.0,.9)[i])
                    if (a+b)%2: slab(a*32,b*32+i*8,32,8,q,.95,.15)
                    else: slab(a*32+i*8,b*32,8,32,q,.95,.15)
    elif kind in('brick','flag'):
        for a in range(8):
            for b in range(8): slab(a*32,b*32,32,32,dk('9aa6ba',r.uniform(.93,1.05)),r.uniform(.12,.22),.6)
    elif kind=='lot':
        for b in range(32):
            x=-r.randrange(64)
            while x<256: w=r.choice((48,64,80));x0,x1=max(x,0),min(x+w,256);x1-x0>2 and slab(x0,b*8,x1-x0,8,dk('8a7468',r.uniform(.86,1.1)),r.uniform(.35,.55));x+=w
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(sign=(76,88,38,66),mailbox=(48,80,24,62),bench=(76,84,38,60))
GROUND=('walk','brick','lot','flag')
CLIFF=dict(soil='3a4258',edge='7a88ac',stone=('8c9ab0','5a6880','aab4c4','4d5a78'),root='39465c',grass=0)
def relic():
    """他的紙箱：只放了一個杯子和一盆草，識別證擱在上面。檯燈沒有人關。"""
    m=Model(41);m.box(-14,14,-11,9,0,17,'7c8aa4','PAINT',rough=.5);m.box(-15,15,-12,10,17,19,DESK,'PLANK',ra=99,rough=.45);m.box(-10,10,9,10,4,14,dk('7c8aa4',1.12),weight=2)
    m.box(-13,3,-8,5,19,28,CARD,rough=.9);m.box(-12,2,-7,4,27.4,28.4,'4a3a34');plant(m,-8,-2,26,.5);m.cyl((-1,1,27),(-1,1,31.6),1.9,1.9,'d8a24a','PAINT',rough=.3)
    m.cyl((3,5.2,27),(-1,5.8,23),.5,.5,'3f7fd0',weight=4);m.box(-5,0,5,5.8,20,24,'f2f4f6',weight=3);m.box(-4,-2,5.8,6.2,21.4,23.2,'6a7a94',weight=3)
    m.cyl((10,-4,19),(10,-4,20),3.4,3.2,FRAME);m.cyl((10,-4,20),(11,-4,33),.8,.8,FRAME,weight=2);m.cyl((11,-4,33),(8,1,35),.8,.8,FRAME,weight=2);m.cyl((8,1,35.4),(7,3,31.6),2,4.2,'2f6a4a',rough=.3);m.cyl((7,3,31.7),(6.8,3.2,31),3.6,3.6,'ffe6b0','GLOW',emis=1);return m
def trace():
    """要交出去的名單。只寫了一個名字，圈了起來。"""
    m=Model(42);T=lambda x,y:(x*.9+y*.44,-x*.44+y*.9,.9);m.T=lambda p:(p[0]*.9+p[1]*.44,-p[0]*.44+p[1]*.9,p[2]);m.box(-6.4,6.4,-8.4,8.4,0,.5,'eef1f4');m.T=None
    m.cyl(T(-2.6,-4),T(2.4,-4),.7,.7,'3a4056',weight=4)
    for i in range(12): a,b=i*math.pi/6,(i+1)*math.pi/6;m.cyl(T(4.6*math.cos(a),-4+2.4*math.sin(a)),T(4.6*math.cos(b),-4+2.4*math.sin(b)),.45,.45,'2f6fd0',weight=4)
    for y in(1,4.4): m.cyl(T(-4.4,y),T(4.4,y),.3,.3,'a8b2c2',weight=2)
    return m
def parts():
    a=dict(lamp=lamp(),booth=phone(),bins=shredder(),mailbox=cooler(),bench=chair(),hydrant=bin_(),sign=board(),barrier=cart(),crates=box_(),door_open=lift(True),door_shut=lift(False))
    for v in range(3): a[f'tree_{v}']=tall(v);a[f'island_{v}']=island(v)
    for v in range(2): p=Model(70+v);plant(p,0,0,0,1.25+.3*v,('5f8f7a','6f9f6a')[v]);a[f'bush_{v}']=p
    for v in range(4): a[f'tuft_{v}']=loose(v)
    for i in range(4):
        for x in(0,1): a[f'car_{x}_{i}']=desk(x,(0,1,0,2)[i])
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=screen(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=light_patch(),decal_hopscotch=cable(),decal_chalk=arrow(),**{f'decal_litter_{v}':litter(v) for v in range(3)})
    return a
