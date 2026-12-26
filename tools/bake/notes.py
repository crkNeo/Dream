"""Theo 的地圖：貼滿便條的家。爸爸認不得的東西都貼了名字，款式越後面字越少，最後一款全是空白。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。"""
from models import *
from hospital import face,plant
PAPER=('f2d45c','f2d45c','f6e08a','e8b84a','f0a87c','a8cfa0','eea6b0')
WALLS=(('66789a','5b6c8d'),('7b7396','6e6788'),('5f8088','54747c'))
WOOD,TRIM,INK='8a6248','e4dccb','4a4260'
WORDS=3
def paper(r): return dk(r.choice(PAPER),r.uniform(.9,1.05))
def flat(m,x,y,z,s,a,c,words=0,curl=1.2):
    """平躺的便條，一角翹起來。"""
    q=lambda u,v,h:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a),z+h)
    m.hexa([q(-s,-s,0),q(s,-s,0),q(s,s,0),q(-s,s,0)],[q(-s,-s,.5),q(s,-s,.5),q(s,s,.5+curl),q(-s,s,.6)],c,'PLAIN',rough=.85,weight=2)
    for i in range(words): m.cyl(q(-s*.6,-s*.5+i*s*.5,.9),q(s*(.6-.4*(i%2)),-s*.5+i*s*.5,1.0),.45,.45,INK,weight=3)
def pin(m,wb,s,u,z,k,c,words,o=2.4):
    """貼在牆上的便條。words 是上面還有幾行字。"""
    wb(s,u-k,u+k,z-k,z+k,-1,o,c,'PLAIN',rough=.85,weight=2);wb(s,u-k,u+k,z+k-1.3,z+k,-1,o+.15,dk(c,.86),weight=2)
    for i in range(words): wb(s,u-k+1.2,u+k-1.2-1.8*(i%2),z+k-3.4-i*2.3,z+k-2.5-i*2.3,-1,o+.4,INK,weight=3)
def note_on(m,x,y,z,c='f2d45c',words=2,k=3.4,side=1):
    """貼在家具朝下（1）或朝右（2）那一面。"""
    b=(lambda u0,u1,z0,z1,o,c_,**q:m.box(x+u0,x+u1,y-.5,y+o,z+z0,z+z1,c_,**q)) if side==1 else (lambda u0,u1,z0,z1,o,c_,**q:m.box(x-.5,x+o,y+u0,y+u1,z+z0,z+z1,c_,**q))
    b(-k,k,-k,k,.9,c,rough=.85,weight=2)
    for i in range(words): b(-k+1,k-1-1.6*(i%2),k-2.6-i*2.2,k-1.8-i*2.2,1.3,INK,weight=3)
def house(w,h,v):
    """家裡的一間房。屋頂的瓦也是便條。v 越大，還認得的東西越少。"""
    r=random.Random(w*59+h*31+v*17);m=Model(w*5+h*3+v);X,Y=w*32,h*32;H=66;wb,at=face(m,X,Y);lit=[];doors=[];words=max(0,WORDS-v);wc,wd=WALLS[(w+h)%3]
    if v==4: wc,wd='8a8a98','7f7f8e'
    m.box(0,X,0,Y,0,H,wc,'STUCCO',rough=.85)
    for s,n in((1,X),(2,Y)):
        wb(s,-.5,n+1,0,5,-1,1.6,TRIM,rough=.5);wb(s,0,n,5,22,-1,.8,wd,rough=.7);wb(s,0,n,22,24,-1,1.5,TRIM,rough=.5);wb(s,-1,n+2,H-4,H,-1,2.6,TRIM,rough=.5)
        for u in range(16,n,16): wb(s,u-.5,u+.5,5,22,-1,1.2,dk(wd,.8))
        for i in range(n//32):
            u=i*32+16
            if i==(0 if s==1 else n//32-1): # 房門，每一扇都寫著是哪裡
                c=dk(WOOD,r.uniform(.9,1.1));wb(s,u-12,u+12,0,49,-1,2,TRIM,rough=.5);wb(s,u-9.6,u+9.6,1,46.6,-1,2.6,c,'PLANK',ra=99,rough=.45)
                for z,q in((5,13),(22,8)): wb(s,u-7,u+7,z,z+q,-1,3.1,dk(c,.84))
                m.ball(at(s,u+7.4,3.8,22),1.4,'e8c868','METAL',rough=.2,metal=.9,weight=3);pin(m,wb,s,u,38,5.6,PAPER[0],words,3.4)
                g=u+17;m.ball(at(s,g,3.6,41),2.6,'ffedc0','GLOW',emis=1,weight=3);m.cyl(at(s,g,3.6,43),at(s,g,3.6,46),3.4,1.4,TRIM);doors.append([s,round(g,1)])
            elif i%2 or r.random()<.45:
                W,z,Hh=10,28,23;on=r.random()<.62-.07*v;wb(s,u-W-2,u+W+2,z-2,z+Hh+2,-1,2,TRIM,rough=.5);wb(s,u-W-3,u+W+3,z-3.4,z-1.4,-1,4,TRIM)
                if on:
                    wb(s,u-W,u+W,z,z+Hh,-1,2.3,'ffd890','WINDOW',emis=1);k=r.choice(('b8705a','6f8f7c','a88a50'))
                    for d in(-1,1): a,b=sorted((u+d*W,u+d*(W-4)));wb(s,a,b,z,z+Hh,-1,2.6,k,'WINDOW',emis=.75)
                    if r.random()<.6: # 有個人背對窗戶坐著
                        wb(s,u-4,u+4,z,z+8,-1,2.5,'4a3444','WINDOW',emis=.6);m.ball(at(s,u,2.3,z+11),(2.9,2.9,3.2),'4a3444','WINDOW',emis=.6)
                    lit.append([s,round(u,1),z,W,Hh])
                else: wb(s,u-W,u+W,z,z+Hh,-1,2.3,'28344c','GLASS',rough=.06,metal=.8)
                wb(s,u-.5,u+.5,z,z+Hh,-1,3,TRIM,weight=2.5);wb(s,u-W,u+W,z+12,z+13,-1,3,TRIM,weight=2.5)
                for _ in range(2): pin(m,wb,s,u+r.uniform(-W,W),z+r.uniform(2,Hh-3),2.7,paper(r),min(words,1),3.4)
            else: # 全家福，到後面只剩空的相框
                wb(s,u-9,u+9,31,50,-1,2.2,'b08a4c','PLANK',ra=99,rough=.4);wb(s,u-7.4,u+7.4,32.6,48.4,-1,2.5,'d8ccb0' if v<4 else 'a8a4a8')
                for a,z,c in((-3.4,39,'5a4a6a'),(3.2,37,'8a5444')):
                    if v>3 or (v>1 and a>0): continue
                    wb(s,u+a-2.8,u+a+2.8,32.6,z,-1,2.8,c,weight=2);m.ball(at(s,u+a,2.6,z+2.4),(2.3,1,2.6) if s==1 else (1,2.3,2.6),'dcae8c' if v<2 else 'd8ccb0',weight=2)
                pin(m,wb,s,u+1,27.4,3,PAPER[0],min(words,2),2.8)
        for _ in range(n//(7 if v<4 else 5)): # 剩下的牆也貼滿了
            pin(m,wb,s,r.uniform(5,n-5),r.uniform(9,H-10) if v<4 else r.uniform(8,H-7),r.choice((2.7,3.2,3.6)),paper(r) if v<4 else dk('f2e6b0',r.uniform(.92,1.04)),min(words,2),2.2)
    # 屋頂：便條一張疊一張
    along=X>=Y;L,D=(X,Y) if along else (Y,X);rise=D*.42;e=4;Q=(lambda a,b,z:(a,b,z)) if along else (lambda a,b,z:(b,a,z));top=H+rise
    for sgn in(-1,1): m.hexa([Q(-e,D/2,H),Q(L+e,D/2,H),Q(L+e,D/2+sgn*(D/2+e),H-1),Q(-e,D/2+sgn*(D/2+e),H-1)],[Q(-e,D/2,top),Q(L+e,D/2,top),Q(L+e,D/2+sgn*(D/2+e),H+1),Q(-e,D/2+sgn*(D/2+e),H+1)],'8a6a4a',rough=.9)
    n=max(3,int((D/2+e)/7.4));z_at=lambda b:H+1+(D+e-b)*(rise-1)/(D/2+e)
    for j in range(n):
        b0,b1=D+e-j*(D/2+e)/n,D+e-(j+1.25)*(D/2+e)/n;b1=max(b1,D/2)
        for i in range(int((L+2*e)/8)+1):
            a=-e+i*8-(j%2)*4;a0,a1=max(a,-e),min(a+7.5,L+e)
            if a1-a0<2: continue
            c=dk(r.choice(PAPER[:4]),r.uniform(.8,1.02)) if v<4 else dk('e6dcae',r.uniform(.84,1.02));l=r.uniform(.8,2.4)
            if r.random()<.05: continue
            m.hexa([Q(a0,b0,z_at(b0)-.6),Q(a1,b0,z_at(b0)-.6),Q(a1,b1,z_at(b1)-.6),Q(a0,b1,z_at(b1)-.6)],[Q(a0,b0,z_at(b0)+l),Q(a1,b0,z_at(b0)+l+r.uniform(-.6,1.4)),Q(a1,b1,z_at(b1)+.5),Q(a0,b1,z_at(b1)+.5)],c,rough=.85)
            if words and r.random()<.3: m.cyl(Q(a0+1.4,(b0+b1)/2,z_at((b0+b1)/2)+l*.6+.7),Q(a1-1.6,(b0+b1)/2,z_at((b0+b1)/2)+l*.6+.7),.5,.5,INK,weight=2)
    m.cyl(Q(-e,D/2,top),Q(L+e,D/2,top),1.7,1.7,TRIM)
    if min(w,h)>1: # 煙囪
        a,b=Q(L*.72,D*.36,0)[:2];m.box(a-6,a+6,b-6,b+6,H,top+13,'8c6a66','BRICK',rough=.85);m.box(a-7,a+7,b-7,b+7,top+12,top+15,TRIM);note_on(m,a,b+6,top+5,words=min(words,2))
    return m,dict(X=X,Y=Y,H=H,top=int(top)+18,lit=lit,doors=doors)
def lamp():
    """廚房的吊燈，掛在彎彎的桿子上。燈泡位置和路燈一樣。"""
    m=Model(1);k=dict(mat='PAINT',rough=.3);c='6f9c90'
    m.cyl((0,0,0),(0,0,3),7,6,c,**k);m.cyl((0,0,3),(0,0,74),1.5,1.3,c,weight=1.6,**k);P=[(0,0,74),(1.6,-1.6,82),(6,-6,87),(10.6,-10.6,85),(12.5,-12.5,79)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.2,1.2,c,weight=1.6,**k)
    x,y=12.5,-12.5;m.cyl((x,y,76),(x,y,80),2.4,1.8,TRIM);m.cyl((x,y,66),(x,y,76.4),11,2.6,c,**k);m.cyl((x,y,65),(x,y,66.4),11.2,11.2,TRIM,weight=1.6);m.ball((x,y,63.6),3.8,'fff2c8','GLOW',emis=1)
    note_on(m,0,1.4,34,k=4.2);m.cyl((x+5,y+5,66),(x+5,y+5,52),.35,.35,TRIM,weight=2);m.box(x+4.4,x+5.8,y+2.4,y+7.6,46,52,PAPER[0],weight=2);return m
def sofa(axis,c):
    """爸爸坐了三十年的沙發，寫著「坐這裡」。"""
    m=Model(3);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(rough=.9)
    for x in(-24,24):
        for y in(-11,13): m.box(x-1.6,x+1.6,y-1.6,y+1.6,0,5,'5a3f34')
    m.box(-28,28,-14,16,4,12,dk(c,.8),**k);m.box(-28,28,-17,-9,4,34,c,**k)
    for x in(-27,21): m.box(x,x+6,-15,16,4,22,dk(c,1.06),**k);m.cyl((x+3,-14,22),(x+3,16,22),3.4,3.4,dk(c,1.1),**k)
    for a in(-20.4,.4): m.box(a,a+20,-9,15.4,11,17,dk(c,1.12),**k);m.box(a+.6,a+19.4,-11,-7.4,17,32,dk(c,1.04),**k)
    m.box(-9,9,-9.6,-6.2,24,35,'c8b48c',rough=.95);m.ball((12,-3,20),(5.6,4,4.6),'c9785a',rough=.95) # 鉤針蓋布和靠枕
    note_on(m,-9,16,8,k=3.4);note_on(m,10,-6.8,27,k=3,c=PAPER[4],words=1);flat(m,-9,4,17,3.4,.3,PAPER[0],2);return m
def table(axis,c):
    """飯桌：兩副碗筷，一副沒有動過。"""
    m=Model(4);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(mat='PLANK',ra=99,rough=.45)
    for x in(-23,23):
        for y in(-10,12): m.box(x-1.7,x+1.7,y-1.7,y+1.7,0,20,dk(c,.7))
    m.box(-27,27,-14,16,20,23,c,**k);m.box(-14,14,-14.2,16.4,22.4,23.6,'d8d0b8',rough=.95)
    for x in(-19,19):
        m.cyl((x,1,23),(x,1,24.4),5.4,6,'f0ece0','PAINT',rough=.2);m.cyl((x,1,24),(x,1,25),4,4,'c98a50' if x<0 else 'e8e0c8',weight=1.5);m.box(x+7,x+7.8,-4,6,23,24,'c8ccd4','METAL',metal=.8,rough=.2,weight=2);m.cyl((x-1,-8,23),(x-1,-8,28.6),2,2.3,'8fc0c8','GLASS',rough=.08)
        m.box(x-5,x+5,18,26,11,13.4,dk(c,.9));m.box(x-5,x+5,24.4,26.6,13,30,dk(c,.95))
        for a in(-4,4): m.box(x+a-.9,x+a+.9,18.6,20.4,0,11,dk(c,.7));m.box(x+a-.9,x+a+.9,24,25.8,0,13,dk(c,.7))
    m.cyl((0,-2,23),(0,-2,31),2.2,1.5,'e8b0a0','PAINT',rough=.2)
    for a,b,q in((-2,0,'f0d070'),(2,1,'e8b0c0'),(0,-2,'f2efe2')): m.cyl((0,-2,30),(a,-2+b,37),.5,.5,'5a8a58',weight=2);m.ball((a,-2+b,38),(2,2,1.7),q,weight=2)
    for x,y,a in((-9,8,.2),(9,8,-.3),(0,11,.1)): flat(m,x,y,23.6,3.1,a,PAPER[0],2)
    note_on(m,-19,26.6,22,k=3,words=2);note_on(m,19,26.6,22,k=3,words=1);return m
def cupboard(v):
    """擋視線的東西：衣櫃、冰箱、書架。"""
    r=random.Random(v+21);m=Model(60+v)
    if v==0: # 衣櫃，門沒關好，夾著一截外套
        c='7a5642';m.box(-14,14,-10,10,2,66,c,'PLANK',ra=99,rough=.5);m.box(-15,15,-11,11,64,68,dk(c,1.2),'PLANK',ra=99);m.box(-15,15,-11,11,0,4,dk(c,.8))
        for a in(-13,.6): m.box(a,a+12.4,9.4,11.4,6,62,dk(c,1.14),'PLANK',ra=99,rough=.45);m.box(a+2,a+10.4,11,12,34,58,dk(c,.92));m.box(a+2,a+10.4,11,12,10,30,dk(c,.92))
        for a in(-2,2): m.ball((a,12.6,33),1.3,'e8c868','METAL',metal=.9,rough=.2,weight=3)
        m.box(-1.4,1.4,10.6,13.4,8,22,'b0563c',rough=.95);m.box(-9,3,-7,7,68,75,'a98458');note_on(m,-7,12,47,k=4.4,words=3);note_on(m,7,12,20,k=3,c=PAPER[4]);note_on(m,14,2,40,k=3.6,side=2)
    elif v==1: # 冰箱
        c='d8dcd0';m.box(-13,13,-10,10,2,62,c,'PAINT',rough=.25);m.box(-13.4,13.4,-8,11.4,40.6,42,'5a6470');m.box(-13,13,9,12,2.6,40,dk(c,1.05),'PAINT',rough=.25);m.box(-13,13,9,12,42.4,61.6,dk(c,1.05),'PAINT',rough=.25)
        for z0,z1 in((24,37),(45,54)): m.box(9,10.8,12,14.4,z0,z1,'aab4c0','METAL',metal=.8,rough=.2,weight=2)
        for _ in range(13): note_on(m,r.uniform(-9.6,6),12,r.uniform(8,57),paper(r),r.randrange(3),r.choice((2.6,3.2,3.6)))
        for _ in range(7): note_on(m,13,r.uniform(-6,7),r.uniform(9,56),paper(r),r.randrange(2),3,2)
    else: # 書架，書背都遮住了
        c='8a6248';m.box(-14,14,-8,8,0,64,dk(c,.6));m.box(-14.6,14.6,-8.6,8.6,62,65,c,'PLANK',ra=99)
        for a in(-14.4,12.6): m.box(a,a+1.8,-8.4,9,0,63,c,'PLANK',ra=9)
        for z in(2,17,32,47):
            m.box(-13,13,-8,9,z-1.6,z,c,'PLANK',ra=99);a=-12.4
            while a<11: q=r.uniform(1.8,3.4);t=r.uniform(9,13);m.box(a,min(a+q,12.6),2,8.4,z,z+t,r.choice(('8a4a4c','4f6f86','6f7f5a','a88a50','6a5a7c')),rough=.8);a+=q+.25
            for _ in range(2): note_on(m,r.uniform(-10,10),8.6,z+r.uniform(4,9),paper(r),r.randrange(3),2.7)
        note_on(m,14.4,0,30,k=3.6,side=2)
    return m
def phone():
    """一直在響的電話，旁邊貼著一個號碼。"""
    m=Model(9);c='6a4a3c'
    for x in(-9,9):
        for y in(-9,9): m.box(x-1.3,x+1.3,y-1.3,y+1.3,0,26,c)
    m.box(-12,12,-12,12,26,29,'8a6448','PLANK',ra=99,rough=.4);m.box(-10,10,-10,10,8,10,c);m.box(-7,7,-6,6,10,15,'e4dccb',rough=.9)
    m.hexa([(-8,-7,29),(8,-7,29),(8,7,29),(-8,7,29)],[(-5.4,-6,37),(5.4,-6,37),(6.6,3,33),(-6.6,3,33)],'c23f3c','PAINT',rough=.15);m.cyl((0,1.6,34.4),(0,3,36),4.4,4.2,'f0ece0','PAINT',rough=.2);m.cyl((0,2.4,35.4),(0,3.4,36.6),1.7,1.7,'c23f3c',weight=2)
    m.cyl((-7,-5,40.4),(7,-5,40.4),1.7,1.7,'d8504a','PAINT',rough=.15)
    for x in(-7.4,7.4): m.cyl((x,-5,37),(x,-5,41.6),2.9,2.6,'d8504a','PAINT',rough=.15)
    for a in(-1,1): m.cyl((a*12,-a*12,43),(a*16,-a*16,47),.7,.7,'ffd890','GLOW',emis=1,weight=3);m.cyl((a*13,-a*13,38),(a*18,-a*18,38),.7,.7,'ffd890','GLOW',emis=1,weight=3)
    m.ball((0,-5,44),(1.8,1.8,1.5),'ffb070','GLOW',emis=1,weight=2);note_on(m,-3,12,20,k=5,words=3);note_on(m,12,2,20,k=4,side=2,c=PAPER[4]);return m
def armchair():
    m=Model(8);c='6f7f5a'
    for x in(-9,9):
        for y in(-7,8): m.box(x-1.2,x+1.2,y-1.2,y+1.2,0,4,'5a3f34')
    m.box(-12,12,-10,10,3,11,dk(c,.85),rough=.9);m.box(-12,12,-12,-6,4,31,c,rough=.9);m.box(-8,8,-6,10.4,10,15,dk(c,1.15),rough=.9)
    for x in(-13,8.4): m.box(x,x+4.6,-10,10.6,4,20,dk(c,1.08),rough=.9)
    m.hexa([(-7,-5.8,15),(9,-5.8,15),(8,11,15),(-6,11,15)],[(-7,-6.4,29),(4,-6.4,31),(8,11.6,16.6),(-6,11.6,16.6)],'b0563c',rough=.95);note_on(m,0,11.2,9,k=3.2);return m
def pots():
    m=Model(17);m.box(-9,9,-8,8,0,14,'d8dcd0','PAINT',rough=.3);m.box(-9.6,9.6,-8.6,8.6,14,15.6,'8a6448','PLANK',ra=99);m.cyl((-3,0,15.6),(-3,0,22),5,5,'b0563c','PAINT',rough=.2);m.cyl((-3,0,22),(-3,0,23.4),5.2,4,'c8705a','PAINT',rough=.2);m.ball((-3,0,24.4),1.2,'2a2438',weight=2);m.cyl((6,3,15.6),(6,3,21),2,2,'8fc0c8','GLASS',rough=.1);note_on(m,-2,8.4,7,k=3.6);note_on(m,9.4,0,8,k=3,side=2);return m
def clock():
    """老時鐘，寫著現在是白天還是晚上。"""
    m=Model(11);c='7a5642';m.box(-7,7,-6,6,0,6,c);m.box(-5,5,-4.4,4.4,6,30,dk(c,1.1),'PLANK',ra=9);m.box(-7,7,-6,6,30,46,c);m.prism([(-8,-6.4,46),(8,-6.4,46),(0,-6.4,52)],(0,12.8,0),dk(c,1.15));m.cyl((0,5,38),(0,6.6,38),5.6,5.6,'f2efe2','GLOW',emis=.55)
    m.cyl((0,7,38),(0,7,42),.55,.55,'20242e',weight=4);m.cyl((0,7,38),(3,7,37),.6,.6,'20242e',weight=4);m.box(-3,3,4,5,9,27,'2c2430');m.cyl((0,5,25),(0,5,14),.4,.4,'e8c868',weight=2);m.ball((0,5.2,13),2,'e8c868','METAL',metal=.9,rough=.2,weight=2);note_on(m,7,0,38,k=3.4,side=2);return m
def pills():
    m=Model(12)
    for x in(-6,6):
        for y in(-5,5): m.cyl((x,y,0),(x*.8,y*.8,18),1,1,'8a6448')
    m.box(-8,8,-7,7,18,20,'a97a54','PLANK',ra=99);[m.box(-6.8+i*2,-5+i*2,-3,3,20,22.4,('e8a05c','8fc0c8')[i%2],'GLASS',rough=.1,weight=2) for i in range(7)];m.cyl((3,4.6,20),(3,4.6,25),1.7,1.7,'8fc0c8','GLASS',rough=.08);note_on(m,0,7,16,k=3);return m
def easel():
    """小黑板：今天是星期幾，後面沒有寫。"""
    m=Model(13)
    for x in(-9,9): m.cyl((x,4,0),(x*.7,-2,46),1.1,1.1,'8a6448',weight=1.6)
    m.cyl((0,-10,0),(0,-3,44),1,1,'6a4a3c');m.box(-12,12,1,3,18,42,'8a6448');m.box(-10.6,10.6,2.4,3.8,19.6,40.4,'2f4a46',rough=.9)
    for z,a in((36,7),(32,3)): m.box(-8,a,3.6,4.4,z-.6,z+.6,'e8ecdc',weight=2)
    m.box(-8,-3,3.6,4.4,26,27.2,'e8ecdc',weight=2);note_on(m,5,3.8,26,k=3.6,words=0);return m
def walker():
    m=Model(14);k=dict(mat='METAL',rough=.25,metal=.7);c='b4bcc8'
    for x in(-9,9):
        for y in(-8,8): m.cyl((x,y,0),(x*.86,y*.7,27),1.1,1.1,c,weight=1.8,**k);m.ball((x,y,1.4),1.9,'d8c85a')
        m.cyl((x*.86,-6,27),(x*.86,6,27),1.5,1.5,'3a3440',weight=1.8);m.cyl((x*.94,-7,14),(x*.94,7,14),.8,.8,c,weight=2,**k)
    m.cyl((-8,-6,24),(8,-6,24),1,1,c,weight=1.8,**k);m.cyl((-8.4,-7,13),(8.4,-7,13),.9,.9,c,weight=1.8,**k);m.box(-5,5,-6,-1,13,22,'b0563c',rough=.9);note_on(m,0,-1,18,k=3);return m
def albums():
    r=random.Random(9);m=Model(18);z=0
    for i,c in enumerate(('8a4a4c','4f6f86','a88a50','6a5a7c')): a=r.uniform(-1.6,1.6);m.box(-10+a,10+a,-7,7,z,z+5,c,rough=.7);m.box(-9.4+a,10.4+a,-6.2,7.4,z+.9,z+4.1,'ece4d0');m.box(-10+a,10+a,-7,7,z+4.4,z+5.2,c);z+=5.4
    flat(m,-2,0,z,4,.2,'f0ece0',0);flat(m,5,2,z+.6,3,-.4,PAPER[0],2);note_on(m,0,7.4,8,k=3);return m
def heap(v):
    """掉下來的便條，和沒放回去的東西。"""
    m=Model(300+v);r=m.r
    if v==1: # 左右腳不一樣的拖鞋
        for x,c in((-4,'4f6f86'),(4,'b0563c')): m.ball((x,0,1.2),(2.8,5.6,1.4),dk(c,.8));m.ball((x,2.6,3),(3,3.2,2.4),c,rough=.95)
        return m
    if v==2: m.cyl((0,0,0),(0,0,6.4),3,3.4,'e8e0cc','PAINT',rough=.2);m.cyl((0,0,6),(0,0,6.6),2.8,2.8,'6a4438');m.cyl((3,1,3.4),(5.4,1.8,3.6),.8,.8,'e8e0cc');flat(m,-7,3,0,3,.5,PAPER[0],2);return m
    for i in range(5 if v else 4): flat(m,r.uniform(-7,7),r.uniform(-6,6),i*.7,r.uniform(2.6,3.6),r.random()*3,paper(r),r.randrange(3),2.4)
    return m
def gate(axis,v=0):
    """怕他半夜走出去，加的矮門。"""
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));c='e4dccb'
    for z in(3,21): m.box(-16,16,-13,-11.4,z,z+2.2,c,'PAINT',rough=.4)
    for i in range(6): m.box(-15.4+i*5.4,-13.8+i*5.4,-13,-11.4,1,23 if not(v and i==3) else 12,c,'PAINT',rough=.4,weight=1.6)
    if v: note_on(m,4,-11.2,13,k=3.6)
    return m
def front_door(is_open):
    """家門。寫著「不要出去」，一張蓋過一張。"""
    m=Model(10);r=random.Random(3);m.box(-24,24,-10,10,0,2.4,'8a6448','PLANK',ra=99);m.box(-15,15,2,9,2.4,3.4,'b0563c',rough=.95)
    for x in(-19,15): m.box(x,x+4,-4,4,2.4,62,TRIM,rough=.5)
    m.box(-21,21,-5,5,60,65,TRIM,rough=.5);m.box(-14.6,14.6,-2,1,52,59,'ffcf80','WINDOW',emis=1);m.prism([(-23,-6,65),(23,-6,65),(0,-6,78)],(0,12,0),'d8b048',rough=.85)
    for i in range(6): x=-15+i*6;m.box(x-2.6,x+2.6,6,7,66.6,71.4 if 1<=i<=4 else 68.4,paper(r),weight=2)
    if is_open: m.box(-14.6,14.6,-3,-1,2.4,51,'fff0c8','WINDOW',emis=1);m.T=lambda p:(-14+(p[2]*0)+p[1]*.96+1,2+(p[0]+14.6)*.96,p[2])
    m.box(-14.6,14.6,-1.4,1.6,2.6,51,'5f7f8c','PLANK',ra=99,rough=.4);m.ball((11.4,3,25),1.8,'e8c868','METAL',metal=.9,rough=.2,weight=3)
    if not is_open:
        for i in range(16): note_on(m,r.uniform(-11,8.6),1.6+i*.06,r.uniform(9,46),paper(r),2 if i%3 else 0,r.choice((3,3.8,4.6)))
    m.T=None;return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];m.L+=(armchair() if v==0 else lamp() if v==1 else cupboard(1)).L;return m
def big_note():
    m=Model(36);flat(m,0,0,0,9,.35,PAPER[0],0,2)
    for i in range(3): m.cyl((-4+i*.9,-4+i*3.6,1.4),(4-i*2.4,-1+i*3.4,1.6),.7,.7,INK,weight=3)
    return m
def trail():
    """一路貼到廁所門口，讓他不會走錯。"""
    r=random.Random(8);m=Model(37)
    for i in range(9): flat(m,-48+i*12,math.sin(i*.9)*7,0,3.4,r.uniform(-.4,.4),PAPER[0],1 if i<5 else 0,1.6)
    return m
def arrow():
    r=random.Random(4);m=Model(38)
    for x,y in((-12,0),(-6,0),(0,0),(6,0),(12,0),(7,-6),(7,6),(2,-11),(2,11)): flat(m,x,y,0,2.8,r.uniform(-.2,.2),PAPER[3],0,1)
    return m
def loose(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(4): flat(m,r.gauss(0,1)*10,r.gauss(0,1)*7,0,r.uniform(2.3,3.3),r.random()*3,paper(r),r.randrange(2),2)
    return m
def ground(kind,G):
    """客廳是拼花木地板，廚房是格子地磚，浴室是小磁磚。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1));G.base(ex,'DIRT','2c2a38',-1.2,.9)
    def slab(x,y,w,h,c,rough,gap=.4,ra=0,mat='PLAIN'):
        z=r.uniform(-.2,.15);m.hexa([(x+gap,y+gap,-3),(x+w-gap,y+gap,-3),(x+w-gap,y+h-gap,-3),(x+gap,y+h-gap,-3)],[(x+gap+.3,y+gap+.3,z),(x+w-gap-.3,y+gap+.3,z),(x+w-gap-.3,y+h-gap-.3,z),(x+gap+.3,y+h-gap-.3,z)],c,mat,rough=rough,**L)
    if kind=='walk': # 一塊橫一塊直的拼花
        for a in range(8):
            for b in range(8):
                for i in range(4):
                    c=dk(r.choice(('a88a66','9c7e5c','b09470')),r.uniform(.88,1.08))
                    if (a+b)%2: slab(a*32,b*32+i*8,32,8,c,r.uniform(.35,.6))
                    else: slab(a*32+i*8,b*32,8,32,c,r.uniform(.35,.6))
    elif kind in('brick','flag'):
        for a in range(16):
            for b in range(16): slab(a*16,b*16,16,16,dk(('c4bca0','6f8f84')[(a+b)%2],r.uniform(.9,1.06)),r.uniform(.25,.45))
    elif kind=='lot':
        for a in range(32):
            for b in range(32): slab(a*8,b*8,8,8,dk('5f8a9a' if a%8==0 or b%8==0 else 'b8c8c8',r.uniform(.88,1.06)),r.uniform(.15,.3))
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(sign=(68,84,34,64),mailbox=(48,80,24,66))
GROUND=('walk','brick','lot','flag')
CLIFF=dict(soil='5a4c4a',edge='b09470',stone=('e8c85a','8a6448','d8b048','6a5a58'),root='8a6448',grass=0)
def relic():
    """一把撐開來晾的黃傘，還在滴水。旁邊兩雙拖鞋，一雙沒有人穿過。"""
    m=Model(41);m.ball((-1,2,.2),(17,12,.35),'5f7f9c',rough=.05);A=(.52,.52,.68);C=(-9,-9,6)
    P=lambda t:tuple(C[i]+A[i]*t for i in range(3))
    for a,b,r0,r1,c in((0,5,17,15.4,'d8a020'),(5,10,15.4,11,'ecb828'),(10,13.4,11,5.6,'f6c838'),(13.4,15,5.6,1,'ffd850')): m.cyl(P(a),P(b),r0,r1,c,rough=.45)
    m.cyl(P(14),P(19),.8,.6,'6a4a3c',weight=3)
    U=(.707,-.707,0);V=(-.48,-.48,.735)
    for i in range(8):
        t=i*math.pi/4+.2;q=lambda z,r:tuple(P(z)[k]+(U[k]*math.cos(t)+V[k]*math.sin(t))*r for k in range(3))
        m.cyl(q(.4,17),q(5,15.6),.45,.45,'9a6a10',weight=3);m.cyl(q(5,15.6),q(10,11.2),.45,.45,'9a6a10',weight=3);m.cyl(q(10,11.2),q(15,1),.45,.45,'9a6a10',weight=3)
    for x,c in((14,'5f7f8c'),(19,'5f7f8c')): m.ball((x,8,1.2),(1.9,4,1.2),c,'LEAF',rough=.9);m.ball((x,6.6,2.4),(1.8,2,1),dk(c,.8),rough=.9)
    return m
def king_umbrella(turn=0.,down=False):
    """王撐著的黃傘。turn 轉幾度，連著放就是在轉；down 是掉在地上。"""
    m=Model(43);K=1.75;A,C=((.52,.52,.68),(-12,-12,7)) if down else ((0,0,1),(0,0,50))
    U,V=((.707,-.707,0),(-.48,-.48,.735)) if down else ((1,0,0),(0,1,0));P=lambda t:tuple(C[i]+A[i]*t*K for i in range(3))
    for a,b,r0,r1,c in((0,5,17,15.4,'d8a020'),(5,10,15.4,11,'ecb828'),(10,13.4,11,5.6,'f6c838'),(13.4,15,5.6,1,'ffd850')): m.cyl(P(a),P(b),r0*K,r1*K,c,rough=.45)
    m.cyl(P(14),P(18),1.2,.8,'6a4a3c',weight=3)
    if not down: m.cyl((0,0,0),(0,0,54),1.3,1.3,'6a4a3c',weight=2);m.cyl((0,0,-3),(0,0,3),2.2,2.2,'4a3228',weight=2)
    for i in range(8):
        t=i*math.pi/4+.2+math.radians(turn);q=lambda z,r:tuple(P(z)[k]+(U[k]*math.cos(t)+V[k]*math.sin(t))*r*K for k in range(3))
        for (z0,r0),(z1,r1) in(((.4,17),(5,15.6)),((5,15.6),(10,11.2)),((10,11.2),(15,1))): m.cyl(q(z0,r0),q(z1,r1),.9,.9,'9a6a10',weight=3)
    return m
def king_note():
    """貼在腳下的便條，上面什麼都沒寫。"""
    m=Model(44);m.box(-9,9,-9,9,0,.6,'f7e27a',rough=.9);m.box(-9,9,-9,-6,.6,1,'e6c94e',rough=.9);return m
KING={**{f'king_umbrella_{i}':(lambda i=i:king_umbrella(i*11.25),92,122,46,108) for i in range(4)},'king_umbrella_down':(lambda:king_umbrella(0,True),96,84,48,60),'king_note':(king_note,44,28,22,14)}
def trace():
    """便條上畫著兩個人撐一把黃傘。"""
    m=Model(42);flat(m,0,0,0,8,.4,'f4ecd4',0)
    T=lambda x,y:(x*.92-y*.39,x*.39+y*.92,1);m.T=None
    m.cyl(T(-4.6,-1.6),T(0,-4.8),.8,.8,'e0a010',weight=4);m.cyl(T(0,-4.8),T(4.6,-1.6),.8,.8,'e0a010',weight=4);m.cyl(T(-4.6,-1.6),T(4.6,-1.6),.7,.7,'e0a010',weight=4)
    for x in(-2,2): m.ball(T(x,.6),(1,1,.5),INK,weight=4);m.cyl(T(x,1.6),T(x,5),.6,.6,INK,weight=4)
    return m
def parts():
    a=dict(lamp=lamp(),booth=phone(),bins=pots(),mailbox=clock(),bench=armchair(),hydrant=pills(),sign=easel(),barrier=walker(),crates=albums(),door_open=front_door(True),door_shut=front_door(False))
    for v in range(3): a[f'tree_{v}']=cupboard(v);a[f'island_{v}']=island(v)
    for v in range(2): a[f'bush_{v}']=plant(v,'b0563c')
    for v in range(4): a[f'tuft_{v}']=heap(v)
    for i in range(4):
        for x in(0,1): a[f'car_{x}_{i}']=table(x,('9a7048','8a5a42')[i//2]) if i%2 else sofa(x,('7a8f9c','a8806a')[i//2])
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=gate(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=big_note(),decal_hopscotch=trail(),decal_chalk=arrow(),**{f'decal_litter_{v}':loose(v) for v in range(3)})
    return a
