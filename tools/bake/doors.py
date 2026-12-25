"""Paul 的地圖：敲不完的門。牆上全是門，沒有一扇窗；箱子都被退回來。物件名稱沿用街區那套的位置。"""
from models import *
from hospital import face,plant
DOORS=('4f7f86','a8783a','6f5f8c','5f7f56','8c5a48','3f5f84','b09050')
PAPER=(('6f7f72','667568'),('8c7f62','827558'),('6a7088','61677e'))
BOX,TAPE='a98458','d8c08c'
def bulb(m,x,y,z,s,tip=0,g=950):
    """一顆小燈泡，還有一點點亮。tip 是倒向哪一邊。"""
    T=lambda p:(x+s*(p[0]*math.cos(tip)+p[2]*math.sin(tip)),y+s*p[1],z+s*(p[2]*math.cos(tip)-p[0]*math.sin(tip)))
    m.cyl(T((0,0,0)),T((0,0,3)),1.7*s,1.7*s,'a8a4b4','METAL',metal=.8,rough=.25,grp=g);m.cyl(T((0,0,3)),T((0,0,4.6)),1.8*s,2.8*s,'e0a850','GLASS',rough=.08,emis=.2,grp=g)
    m.ball(T((0,0,6.4)),3.3*s,'ffcc60','GLASS',rough=.06,emis=.45,grp=g)
def torch(m,x,y,z,s,turn=0,on=False,g=955):
    """一支退回來的手電筒，躺著。on 是還有一點亮。"""
    T=lambda a,h=0:(x+s*a*math.cos(turn),y+s*a*math.sin(turn),z+s*(2.4+h))
    m.cyl(T(-8),T(3),2.1*s,2.1*s,'3f5f84','METAL',metal=.4,rough=.3,grp=g);m.cyl(T(3),T(7),2.2*s,3.6*s,'8fa0b4','METAL',metal=.7,rough=.25,grp=g)
    m.cyl(T(7),T(7.9),3.6*s,3.6*s,'ffe0a0' if on else '5a5668','GLOW' if on else 'GLASS',emis=.8 if on else 0,rough=.1,grp=g);m.box(x-1.3*s,x+1.3*s,y-1.1*s,y+1.1*s,z+4*s,z+5.2*s,'c83e44',weight=2)
def parcel(m,x,y,z,w,d,h,r,g=0):
    c=dk(BOX,r.uniform(.85,1.12));m.box(x-w,x+w,y-d,y+d,z,z+h,c,'PLAIN',rough=.85);m.box(x-w-.1,x+w+.2,y-1.2,y+1.2,z,z+h+.3,TAPE,rough=.5,weight=1.4)
    if h>8: # 退回的箭頭
        q=z+h*.5;m.box(x-w*.5,x+w*.45,y+d,y+d+.4,q-.7,q+.7,'3f5f84',weight=2);m.prism([(x-w*.75,y+d,q),(x-w*.4,y+d,q+2.6),(x-w*.4,y+d,q-2.6)],(0,.4,0),'3f5f84',weight=2)
def leaf(wb,m,at,s,u,z,c,r,lit,H=42,awake=True):
    """一扇門：每扇顏色不同，門上的氣窗亮著代表有人在家。"""
    on=r.random()<.55
    wb(s,u-12.6,u+12.6,z,z+H+11,-1,2,'d8ccb4','PLANK',ra=99,rough=.6);wb(s,u-10,u+10,z,z+H,-1,2.8,c,'PLANK',ra=99,rough=.4)
    k=r.randrange(3)
    for a in((-8,1.2) if k else (-7.4,)):
        for zz,q in(((4,13),(26,13)) if k==1 else ((4,9),(24,6),(32,7)) if k==2 else ((5,12),(27,12))): wb(s,u+a,u+a+(6.8 if k else 14.8),z+zz,z+zz+q,-1,3.4,dk(c,.8),rough=.4)
    wb(s,u-9.4,u+9.4,z+H+2,z+H+8.6,-1,2.4,'ffcf80' if on else '263048','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.1,metal=0 if on else .8)
    for a in(-3.2,3.2): wb(s,u+a-.5,u+a+.5,z+H+2,z+H+8.6,-1,3,'d8ccb4',weight=2)
    if on: lit.append([s,round(u,1),round(z+H+2,1),9,7])
    wb(s,u-5,u+5,z+18,z+22.4,-1,3.9,'c9a850','METAL',rough=.25,metal=.8);wb(s,u-3.8,u+3.8,z+19.2,z+21.2,-1,4.1,'1a1420')
    if on and r.random()<.5: # 信箱縫裡有人往外看
        for e in(-1.6,1.6): wb(s,u+e-.7,u+e+.7,z+19.6,z+20.9,-1,4.4,'fff2c8','GLOW',emis=1,weight=4)
    m.ball(at(s,u+7.6,4,z+23),1.5,'e8c868','METAL',rough=.2,metal=.9,weight=3);m.ball(at(s,u,3.4,z+35),1.3,'ffe6a0' if on else 'c9a850','GLOW' if on else 'METAL',emis=1 if on else 0,weight=3)
    wb(s,u+13.6,u+16,z+22,z+27,-1,2.6,'c9a850','METAL',rough=.25,metal=.8,weight=2);m.ball(at(s,u+14.8,2.8,z+24.4),.9,'ffb060','GLOW',emis=1,weight=4)
def house(w,h,v):
    r=random.Random(w*67+h*41+v*13);m=Model(w*5+h*9+v);X,Y=w*32,h*32;two=v in(1,3) and min(w,h)>1;H=122 if two else 64;wb,at=face(m,X,Y);lit=[];doors=[];pa,pb=PAPER[(v+w)%3]
    m.box(0,X,0,Y,0,H,pa,rough=.85)
    for s,n in((1,X),(2,Y)):
        for u in range(4,n,8): wb(s,u,u+3.4,0,H,-1,.35,pb,rough=.85)
        for z in((0,58) if two else (0,)):
            wb(s,-.5,n+.8,z,z+14,-1,1,'6a4a3c','PLANK',ra=8,rough=.5);wb(s,-.8,n+1.2,z+13,z+15,-1,1.8,'8a6448',rough=.5)
        wb(s,-1,n+2,H-5,H,-1,3,'8a6448',rough=.5);wb(s,-1,n+1.4,H-7.4,H-5,-1,1.8,'6a4a3c')
        for z in((0,58) if two else (0,)): # 樓上的門前面沒有地板
            for i in range(n//32):
                u=i*32+15;c=r.choice(DOORS);leaf(wb,m,at,s,u,z+(1 if z==0 else 2),c,r,lit)
                if z==0:
                    if r.random()<.8: wb(s,u-9,u+9,0,1.2,3,11,r.choice(('8a7a4a','4f6a62','7a5a6a')),rough=.95);wb(s,u-7.4,u+7.4,1,1.5,4.4,9.6,'c9b070',rough=.95,weight=1.4)
                    q=r.random()
                    if q<.3: p=at(s,u+(-9 if s==1 else 9),9,0);parcel(m,p[0],p[1],0,5.4,4.6,9,r)
                    elif q<.42: p=at(s,u-8,9,0);torch(m,p[0],p[1],1.6,.85,1.2,True)
                    if i==0 and s==1 or i==n//32-1 and s==2:
                        g=u+16.6 if n>32 else u-14;m.ball(at(s,g,4,42),2.7,'fff0c0','GLOW',emis=1,weight=3);m.cyl(at(s,g,4,44.6),at(s,g,4,47),3.6,1.2,'6a4a3c');m.cyl(at(s,g,0,45),at(s,g,4,46),.8,.8,'6a4a3c',weight=2);doors.append([s,round(g,1)])
                else: wb(s,u-9,u+9,z,z+1.6,2,8,'6a4a3c','PLANK',ra=99)
    # 屋頂上也是門，平躺著
    m.box(-1.6,X+1.8,-1.6,Y+1.8,H,H+3,'6a4a3c','PLANK',ra=99,rough=.6);m.box(2,X-2,2,Y-2,H+2,H+3.6,'4a3f4c',rough=.9)
    for i in range(w):
        for j in range(h):
            x,y=i*32+16,j*32+16;c=r.choice(DOORS);o=r.random()
            m.box(x-13,x+13,y-9.6,y+9.6,H+3,H+5,'c9bca4','PLANK',ra=99,rough=.7)
            if o<.16: m.box(x-11,x+11,y-7.6,y+7.6,H+4,H+5.4,'ffcf80','WINDOW',emis=1);m.hexa([(x-11,y-8,H+5),(x+11,y-8,H+5),(x+11,y-6.4,H+5),(x-11,y-6.4,H+5)],[(x-11,y-13,H+19),(x+11,y-13,H+19),(x+11,y-11.4,H+19),(x-11,y-11.4,H+19)],c,'PLANK',ra=99,rough=.4)
            else:
                m.box(x-11,x+11,y-7.6,y+7.6,H+4,H+6.4,c,'PLANK',ra=99,rough=.45)
                for a in(-9,1.4): m.box(x+a,x+a+7.6,y-5.6,y-.8,H+6,H+7,dk(c,.82));m.box(x+a,x+a+7.6,y+.8,y+5.6,H+6,H+7,dk(c,.82))
                m.ball((x+9.4,y+6,H+7.4),1.3,'e8c868','METAL',rough=.2,metal=.9,weight=3)
    return m,dict(X=X,Y=Y,H=H,top=H+22,lit=lit,doors=doors)
def tower(v):
    """退貨堆成的塔。"""
    r=random.Random(v+81);m=Model(80+v)
    if v==1: # 樣品箱疊成的
        z=0
        for i,c in enumerate(('7a5238','4f6f6a','8c6a3a','5f4a62','7a5238')):
            w,d,h=14-i*.9,8.6-i*.4,12.5;x,y=r.uniform(-1.6,1.6),r.uniform(-1.6,1.6);m.box(x-w,x+w,y-d,y+d,z,z+h,c,'PLAIN',rough=.4);m.box(x-w-.4,x+w+.4,y-d-.4,y+d+.4,z+6,z+7.2,dk(c,.6),weight=1.3)
            for a in(-w*.55,w*.55): m.box(x+a-1.2,x+a+1.2,y+d,y+d+.9,z,z+h,dk(c,.7),weight=1.5);m.box(x+a-1.4,x+a+1.4,y+d+.8,y+d+1.5,z+5.4,z+8,'d8b860','METAL',metal=.8,rough=.2,weight=2.5)
            m.box(x-3,x+3,y+d+.6,y+d+2,z+9,z+10.4,dk(c,.6),weight=2);z+=h+.4
        torch(m,0,0,z,1.5,.6,True);return m
    z=0
    for i in range(5 if v else 6):
        k=1-.06*i;h=r.uniform(11,15) if v else r.uniform(9,13);parcel(m,r.uniform(-2.4,2.4),r.uniform(-2.4,2.4),z,13*k,11*k,h,r);z+=h
    parcel(m,11,13,0,5,4,8,r) if v==0 else torch(m,12,13,0,1.1,2.2)
    return m
def lamp():
    """客廳的立燈，站在走廊裡。燈泡位置和路燈一樣。"""
    m=Model(1);k=dict(mat='METAL',rough=.3,metal=.7);c='b8923e'
    m.cyl((0,0,0),(0,0,2.6),7.4,6.6,'4a3a34');m.cyl((0,0,2.6),(0,0,5),3,2,c,**k);m.cyl((0,0,4),(0,0,72),1.3,1.1,c,weight=1.6,**k)
    P=[(0,0,72),(2.4,-2.4,80),(7,-7,83.6),(11,-11,82),(12.5,-12.5,77)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.1,1.1,c,weight=1.6,**k)
    x,y=12.5,-12.5;m.cyl((x,y,64),(x,y,76),9.4,4.6,'d8a850','WINDOW',emis=.75,rough=.8);m.cyl((x,y,62.4),(x,y,64.4),9.9,9.6,'8a5a3c',weight=1.6)
    for a in range(12): t=a*.5236;m.cyl((x+math.cos(t)*9.6,y+math.sin(t)*9.6,62.6),(x+math.cos(t)*9.6,y+math.sin(t)*9.6,59.4),.6,.4,'d8b860',weight=2)
    m.ball((x,y,62),2.6,'fff0bc','GLOW',emis=1);return m
def case(axis,c):
    """打開的大樣品箱，一格一格的手電筒、燈泡和電池。"""
    m=Model(3);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));r=random.Random(int(c,16))
    m.box(-28,28,-13,18,0,15,c,'PLAIN',rough=.4);m.box(-26,26,-11,16,14,15.6,'3a2a3c',rough=.95)
    m.box(-28.4,28.4,-13.4,18.4,6,8,dk(c,.6),weight=1.3)
    for a in(-17,17): m.box(a-2,a+2,18,19.4,0,15,dk(c,.65),weight=1.5);m.box(a-2.4,a+2.4,19,20.4,8,12.4,'d8b860','METAL',metal=.8,rough=.2,weight=2.5)
    m.box(-7,7,18.4,21,8.6,10.6,dk(c,.6),weight=2)
    m.hexa([(-28,-14,14),(28,-14,14),(28,-11,14),(-28,-11,14)],[(-28,-22,34),(28,-22,34),(28,-19,35),(-28,-19,35)],c,rough=.4)
    m.hexa([(-25.6,-12,15.6),(25.6,-12,15.6),(25.6,-10.6,15.6),(-25.6,-10.6,15.6)],[(-25.6,-19.6,32.6),(25.6,-19.6,32.6),(25.6,-18.4,33),(-25.6,-18.4,33)],'7a5a72',rough=.95)
    for i in range(4):
        for j in range(2):
            x,y=-19+i*12.6,-4+j*13;q=r.random();m.box(x-5.4,x+5.4,y-5,y+5,15.4,16.2,'6a4a66',rough=.95)
            if q<.3: bulb(m,x,y,16,.95,r.uniform(-.3,.3),960+i*2+j)
            elif q<.55: torch(m,x,y,16,.62,r.uniform(-.5,.5),r.random()<.5,960+i*2+j)
            elif q<.8: m.cyl((x,y,16),(x,y,23),2.4,2.4,r.choice(('4f9a8c','c9903c','7a6ab0')),rough=.3);m.cyl((x,y,23),(x,y,24.4),1.1,1.1,'d8d4dc','METAL',metal=.8,rough=.2)
    return m
def bell():
    """門鈴。響個不停，沒有人來開。"""
    m=Model(9);m.box(-11,11,-11,11,0,4,'6a4a3c','PLANK',ra=99);m.box(-7,7,-7,7,4,44,'8a6448','PLANK',ra=99,rough=.5);m.box(-9,9,-9,9,44,48,'6a4a3c')
    for s in(1,2):
        q=(lambda a,b,z0,z1,o,c,**k:m.box(a,b,7,7+o,z0,z1,c,**k)) if s==1 else (lambda a,b,z0,z1,o,c,**k:m.box(7,7+o,a,b,z0,z1,c,**k));q(-5,5,18,38,1.4,'c9a850',mat='METAL',metal=.8,rough=.25)
        p=(0,9,29) if s==1 else (9,0,29);m.ball(p,(3.6,3.6,3.6),'ff9a58','GLOW',emis=1,weight=2)
    m.cyl((0,0,48),(0,0,52),2,2,'6a4a3c');m.ball((0,0,54),(9,9,9),'d8b048','METAL',rough=.18,metal=.85);m.cyl((0,0,51),(0,0,54),10.4,9.6,'b88c34','METAL',rough=.2,metal=.8);m.ball((0,0,64),2.4,'e8c868','METAL',rough=.2,metal=.9)
    for a in(-1,1): m.cyl((a*13,-a*13,58),(a*16,-a*16,61),.7,.7,'ffd890','GLOW',emis=1,weight=3);m.cyl((a*13.6,-a*13.6,53),(a*17.4,-a*17.4,53),.7,.7,'ffd890','GLOW',emis=1,weight=3)
    return m
def alone(c='6f5f8c'):
    """自己站著的一扇門，後面什麼都沒有。"""
    m=Model(13);m.box(-15,15,-4,4,0,2,'6a4a3c')
    for x in(-13,10.4): m.box(x,x+2.6,-2.4,2.4,2,48,'d8ccb4','PLANK',ra=99)
    m.box(-14,14,-3,3,48,52,'d8ccb4');m.box(-10.4,10.4,-1,1,2,48,c,'PLANK',ra=99,rough=.4)
    for z,q in((6,15),(28,15)):
        for x in(-8.6,1.2): m.box(x,x+7.4,.8,1.7,z,z+q,dk(c,.8),rough=.4)
    m.ball((8,2.4,25),1.4,'e8c868','METAL',rough=.2,metal=.9,weight=3);m.ball((0,1.6,38),1.2,'ffe6a0','GLOW',emis=1,weight=3);return m
def boxes():
    r=random.Random(5);m=Model(17);parcel(m,-6,-4,0,8,7,13,r);parcel(m,9,4,0,6,6,9,r);parcel(m,-5,-4,13,5.6,5,9,r);torch(m,-1,13,0,1,.6);return m
def bench():
    m=Model(8)
    for x in(-14,14):
        for y in(-5,5): m.box(x-1.2,x+1.2,y-1.2,y+1.2,0,11,'6a4a3c')
    m.box(-17,17,-7,7,11,13.4,'9a7048','PLANK',ra=99,rough=.5);m.box(-15,15,-5.4,5.4,3,4.4,'8a6448')
    for x,c in((-10,'3a3440'),(-4.6,'3a3440'),(6,'7a5238'),(11,'7a5238')): m.ball((x,1,6),(2,4,1.8),c,'PAINT',rough=.2);m.ball((x,-1.6,7),(1.8,2.2,2.2),c,'PAINT',rough=.2)
    m.box(-9,4,-4,4,13.4,16,'c9a850',rough=.9);m.cyl((13,0,13),(15,-6,36),.8,.8,'3a3440',weight=2);m.cyl((13,1,14),(14.4,-4,30),2.4,.8,'3f5f84',rough=.6);return m
def milk():
    m=Model(11);m.box(-7.4,7.4,-6,6,0,5,'8f9db0','METAL',metal=.6,rough=.3)
    for x in(-4.6,0,4.6):
        for y in(-2.8,2.8): m.cyl((x,y,2),(x,y,11),1.9,1.9,'f4eedc','GLASS',rough=.12);m.cyl((x,y,11),(x,y,14.6),1.4,1,'f4eedc','GLASS',rough=.12);m.cyl((x,y,14.6),(x,y,15.8),1.3,1.3,'c9a850','METAL',metal=.8,rough=.2,weight=2)
    return m
def nosign():
    """謝絕推銷。"""
    m=Model(12);m.cyl((0,0,0),(0,0,32),1.4,1.4,'6a4a3c',weight=1.6);m.box(-11,11,.6,2.6,28,48,'6a4a3c','PLANK',ra=99);m.box(-9.6,9.6,2,3.4,29.4,46.6,'f0e6cc',rough=.7)
    m.box(-3.4,3.4,3.2,4,32.4,38.6,'3a3440',weight=2)
    for i in range(4): m.box(-3.4+i*1.9,-2+i*1.9,3.2,4,38.6,42.6-abs(i-1.5)*.9,'3a3440',weight=2)
    m.box(3.2,5.6,3.2,4,35,37,'3a3440',weight=2);return m
def small(v):
    m=Model(300+v);r=m.r
    if v==0: torch(m,0,0,.3,.9,.5,True)
    elif v==1: bulb(m,-3.6,-1,2,.8,1.3);bulb(m,4,2,1.8,.7,-1.2,955)
    elif v==2: # 用完的電池
        for i,(x,y,a) in enumerate(((-4,-2,.4),(3,-3,1.9),(1,3.6,-.3))):
            u,q=math.cos(a),math.sin(a);m.cyl((x-u*3.4,y-q*3.4,1.9),(x+u*2.8,y+q*2.8,1.9),1.8,1.8,('c9903c','4f9a8c','c9903c')[i],rough=.3,grp=970+i);m.cyl((x+u*2.8,y+q*2.8,1.9),(x+u*3.8,y+q*3.8,1.9),.8,.8,'d8d4dc','METAL',metal=.8,rough=.2,grp=970+i)
    else:
        for i in range(4): a=r.uniform(-.5,.5);m.T=lambda p,a=a,i=i:(p[0]*math.cos(a)-p[1]*math.sin(a),p[0]*math.sin(a)+p[1]*math.cos(a),p[2]+i*1.1);m.box(-5,5,-3.4,3.4,0,1,('e8dcc0','d8a850','e8dcc0','8fb0a8')[i])
        m.T=None
    return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];m.L+=(alone('a8783a') if v==0 else lamp() if v==1 else alone('4f7f86')).L;return m
def flyer():
    m=Model(36);m.T=lambda p:(p[0]*.8-p[1]*.6,p[0]*.6+p[1]*.8,p[2]);m.box(-6,6,-5,5,0,.5,'e8c878');m.ball((0,1,.5),(3.6,2.4,.5),'8a4a50',weight=2);[m.box(-2.6+i*1.4,-1.5+i*1.4,0,1.4,.5,1.2,'fff8e8',weight=3) for i in range(4)];m.box(-4.4,4.4,-3.8,-2.4,.4,.8,'6a4a3c',weight=2);return m
def cards(v):
    r=random.Random(v+50);m=Model(33+v)
    for _ in range(3):
        x,y,a=r.gauss(0,1)*9,r.gauss(0,1)*7,r.random()*3;m.T=lambda p,x=x,y=y,a=a:(x+p[0]*math.cos(a)-p[1]*math.sin(a),y+p[0]*math.sin(a)+p[1]*math.cos(a),p[2]);c=r.choice(('b8ac94','a88a50','8a9c94'));m.box(-3,3,-1.9,1.9,0,.5,c);m.box(-2,1,-.6,0,.4,.8,'6a4a3c',weight=2)
    m.T=None
    if v!=1: bulb(m,r.uniform(-8,8),r.uniform(-6,6),1,.5,1.3)
    return m
def steps():
    """走到門口，又走回來的腳印。"""
    m=Model(37);c='b8a484'
    for i in range(6):
        for s,d in((-1,1),(1,-1)):
            x=-42+i*15+(6 if s>0 else 0);y=s*7+(2.4 if i%2 else -2.4);m.ball((x,y,0),(4,1.9,.4),c,weight=1.4);m.ball((x-d*5,y,0),(1.8,1.5,.4),c,weight=1.4)
    return m
def smile():
    m=Model(38);c='e8c860'
    for a in range(14): t=.25+a*.19;p=lambda q:(math.cos(q)*13,math.sin(q)*12-3,.1);m.cyl(p(t),p(t+.19),.8,.8,c,'STONE',weight=2)
    m.cyl((-12.4,0,.1),(12.4,0,.1),.8,.8,c,'STONE',weight=2);[m.ball((a,-8,.2),(1.7,1.7,.4),c,'STONE',weight=2) for a in(-6,6)];return m
def ground(kind,G):
    """門前是木地板，中間鋪滿走廊地毯。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1));G.base(ex,'DIRT','2a2430',-1.2,.9)
    if kind=='walk':
        for row in range(32):
            for k in range(4):
                x,y=k*64+(row*23)%64,row*8;c=dk(r.choice(('8a6448','7d5a42','946e4e','86604a')),r.uniform(.86,1.1));z=r.uniform(-.25,.2);m.hexa([(x+.35,y+.35,-3),(x+63.6,y+.35,-3),(x+63.6,y+7.6,-3),(x+.35,y+7.6,-3)],[(x+.6,y+.6,z),(x+63.4,y+.6,z),(x+63.4,y+7.4,z),(x+.6,y+7.4,z)],c,'PLANK',ra=99,rough=r.uniform(.4,.65),**L)
        return m,ex
    s=4
    for a in range(64):
        for b in range(64):
            x,y=a*s,b*s;u,w=abs((x+2)%64-32),abs((y+2)%64-32);d=u+w
            if kind=='flag': c='b08a44' if (x//8+y//8)%2 else 'a07c3c'
            else: c='8f8050' if 27<=d<31 or d<5 else '3f5f64' if d<27 else '4a4a5c' if d>57 else '35525a'
            m.box(x,x+s,y,y+s,-3,r.uniform(-.25,.25),dk(c,r.uniform(.88,1.1)),'PLAIN',rough=.95,**L)
    return m,ex
def king_door(kind):
    """王的場地裡自己站著的門：shut 關著，open 門後全是光，wall 門後是一面牆。"""
    m=Model(61);H=76;c='b8863a';m.box(-19,19,-6,6,0,2.4,'6a4a3c','PLANK',ra=99)
    for x in(-18,13.6): m.box(x,x+4.4,-3.4,3.4,2.4,H,'e4dac2','PLANK',ra=99,rough=.5)
    m.box(-19.4,19.4,-4.2,4.2,H,H+5.6,'e4dac2',rough=.5);m.box(-21,21,-5,5,H+5.6,H+7.6,'c9b894',rough=.5)
    def panel(T):
        old=m.T;m.T=T;m.box(0,27.2,-1,1,2.4,H,c,'PLANK',ra=99,rough=.4)
        for z,q in((8,24),(40,28)):
            for x in(2.6,14.8): m.box(x,x+9.8,1,1.9,z,z+q,dk(c,.78),rough=.4)
        m.ball((23.6,2.8,36),1.8,'f0d070','METAL',rough=.2,metal=.9,weight=3);m.box(8,19,1,2,33.4,37.4,'1a1420',weight=2);m.T=old
    if kind=='shut': panel(lambda p:(p[0]-13.6,p[1],p[2]))
    else:
        q=math.radians(118);panel(lambda p:(-13.6+p[0]*math.cos(q)-p[1]*math.sin(q),p[0]*math.sin(q)+p[1]*math.cos(q),p[2]))
        if kind=='open': m.box(-13.6,13.6,-.8,0,2.4,H,'ffdf9a','GLOW',emis=1)
        else:
            m.box(-13.6,13.6,-1.6,-.4,2.4,H,'5a4a50',rough=.95);r=random.Random(9)
            for i in range(12):
                z=3+i*6.1
                for j in range(-2,3):
                    x=j*7.4+(3.7 if i%2 else 0)-3.4;a,b=max(x,-13.6),min(x+6.6,13.6)
                    if b-a>1: m.box(a,b,-.6,r.uniform(.4,1.1),z,min(z+5.2,H),dk('b0644c',r.uniform(.85,1.12)),rough=.9)
    return m
def king_box():
    """丟過來的退貨箱，比地圖上的大一點，才看得出擋得住人。"""
    r=random.Random(3);m=Model(62);parcel(m,0,0,0,12,11.4,20,r);m.box(-12.2,12.2,-1.2,1.2,20,20.5,TAPE,rough=.5,weight=1.4);return m
# 王的場地才有的東西：寬、高、腳下的位置
KING={**{f'king_{k}':(lambda k=k:king_door(k),92,136,46,106) for k in('shut','open','wall')},'king_box':(king_box,60,56,30,38)}
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(barrier=(68,84,34,64))
GROUND=('walk','brick','flag')
CLIFF=dict(soil='4c3a38',edge='8a6448',stone=('8a6448','6a4a3c','a98458','5f4a42'),root='8a6448',grass=0)
CAR_COLORS=('7a5238','4f6f6a','8c6a3a','5f4a62')
def relic():
    """門口的腳墊上，一支有人開著、放在那裡的手電筒。包裝盒是空的。"""
    m=Model(41);m.box(-16,16,-11,13,0,1.6,'5f4a62','PLANK',ra=2,rough=.95);m.box(-13,13,-8,10,1.4,2,'8c6a3a',rough=.95)
    m.box(-11,3,-8,2,2,15,BOX,rough=.85);m.box(-10,2,-7,1,14.6,15.2,'2a2026');m.hexa([(-11,2,14.6),(3,2,14.6),(3,3,14.6),(-11,3,14.6)],[(-11,9,17),(3,9,17),(3,10,16.4),(-11,10,16.4)],dk(BOX,1.1),rough=.85)
    m.box(-8,0,2,2.6,5,11,'f0e4c8',weight=2);m.cyl((-6,2.8,8),(-2,2.8,8),.7,.7,'c83e44',weight=3)
    m.cyl((8,6,2),(8,6,15),2.6,2.6,'3f5f84','METAL',metal=.4,rough=.3);m.cyl((8,6,15),(8,6,20),2.8,4.8,'8fa0b4','METAL',metal=.7,rough=.25);m.cyl((8,6,20),(8,6,21.4),4.6,4.4,'ffe0a0','GLOW',emis=.9);m.box(7,9,8.2,9.4,9,12,'c83e44',weight=2);return m
def trace():
    """退貨單，只有一張沒有人簽。"""
    m=Model(42);m.T=lambda p:(p[0]*.88-p[1]*.47,p[0]*.47+p[1]*.88,p[2]);m.box(-8,8,-6,6,0,.5,'f0e4c8');m.box(-8,8,-6,-3.4,.4,.8,'c83e44',weight=2)
    for y in(-1,1.2): m.cyl((-6,y,.7),(5,y,.7),.5,.5,'5a4a52',weight=3)
    m.box(-1,6.6,2.8,5,.4,.8,'fff8e4',weight=2);return m
def parts():
    a=dict(lamp=lamp(),booth=bell(),bins=boxes(),bench=bench(),hydrant=milk(),sign=nosign(),barrier=alone(),crates=boxes())
    for v in range(3): a[f'tree_{v}']=tower(v);a[f'island_{v}']=island(v)
    for v in range(2): a[f'bush_{v}']=plant(v,'a8704c')
    for v in range(4): a[f'tuft_{v}']=small(v)
    for i,c in enumerate(CAR_COLORS):
        for x in(0,1): a[f'car_{x}_{i}']=case(x,c)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=flyer(),decal_hopscotch=steps(),decal_chalk=smile(),**{f'decal_litter_{v}':cards(v) for v in range(3)})
    return a
