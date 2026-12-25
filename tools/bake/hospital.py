"""Ines 的地圖：走不到底的夜班醫院。物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。"""
from models import *
CREAM,TEAL,STEEL='c9c4b2','4f7f82','aab4c0'
CURTAIN=('7fa9a6','a9b48c','8c9cc0','b99aa6')
def face(m,X,Y):
    """在朝下（1）或朝右（2）的牆上放東西：沿牆位置、高度、凸出多少。"""
    def wb(side,u0,u1,z0,z1,o0,o1,col,mat='PLAIN',**k):
        return m.box(u0,u1,Y+o0,Y+o1,z0,z1,col,mat,**k) if side==1 else m.box(X+o0,X+o1,u0,u1,z0,z1,col,mat,**k)
    return wb,(lambda side,u,o,z:(u,Y+o,z) if side==1 else (X+o,u,z))
def clock(m,wb,at,side,u,z):
    """每一座都停在同一個時間。"""
    m.cyl(at(side,u,-1,z),at(side,u,2,z),6,6,'39414f',weight=2);m.cyl(at(side,u,-1,z),at(side,u,2.5,z),4.9,4.9,'f2efe2','GLOW',emis=.75)
    m.cyl(at(side,u,2.8,z),at(side,u,2.8,z+3.8),.55,.55,'20242e',weight=4);m.cyl(at(side,u,2.8,z),at(side,u+3,2.8,z-.4),.6,.6,'20242e',weight=4)
def house(w,h,v):
    """一排病房。從走廊看是門和窗，從上面看是天花板。"""
    r=random.Random(w*71+h*43+v*11);m=Model(w*7+h*3+v);X,Y=w*32,h*32;H=62;wb,at=face(m,X,Y);lit=[];doors=[];sd=m.r.random()*50
    m.box(0,X,0,Y,0,H,CREAM,'PLAIN',seed=sd,rough=.7)
    for s,n in((1,X),(2,Y)):
        wb(s,-.5,n+1,0,4,-1,1.4,'333a4a',rough=.6);wb(s,0,n,4,24,-1,.8,TEAL,rough=.35)
        for u in range(8,n,8): wb(s,u-.4,u+.4,4,24,-1,.95,dk(TEAL,.8),weight=1.2)
        wb(s,0,n,14,14.7,-1,.95,dk(TEAL,.8),weight=1.2);wb(s,0,n,24,25.4,-1,1.4,dk(TEAL,1.35))
    def window(s,u,on):
        W,z,Hh=11,29,22;wb(s,u-W-1.8,u+W+1.8,z-1.8,z+Hh+1.8,-1,2,'5e6a7a','METAL',rough=.4,metal=.4)
        if on:
            c=r.choice(CURTAIN);wb(s,u-W,u+W,z,z+Hh,-1,2.3,'ffe0a0','WINDOW',emis=1);wb(s,u-W,u+W,z,z+4,-1,2.35,'e6b878','WINDOW',emis=1)
            q=r.random()
            if q<.5: # 病床上的人，和吊著的點滴
                wb(s,u-8,u+8,z,z+5,-1,2.5,'5a4a52','WINDOW',emis=.7);m.ball(at(s,u-5,2.3,z+7),(2.6,2.6,2.6),'3a2c3a','WINDOW',emis=.6);wb(s,u+6,u+6.8,z,z+17,-1,2.5,'5a4a52','WINDOW',emis=.7);wb(s,u+4.6,u+8,z+12,z+17,-1,2.6,'a8d8d0','WINDOW',emis=1)
            elif q<.7: # 站在床邊
                wb(s,u-2.6,u+2.6,z,z+13,-1,2.5,'3a2c3a','WINDOW',emis=.6);m.ball(at(s,u,2.3,z+15.4),(2.7,2.7,3),'3a2c3a','WINDOW',emis=.6)
            for a in range(3): wb(s,u-W+a*2.6,u-W+a*2.6+2.2,z,z+Hh,-1,2.7+a%2*.4,dk(c,1-.12*(a%2)),'WINDOW',emis=.7)
            lit.append([s,round(u,1),z,W,Hh])
        else:
            wb(s,u-W,u+W,z,z+Hh,-1,2.2,'26364a','GLASS',rough=.06,metal=.8)
            for a in range(6): wb(s,u-W,u+W,z+Hh-2.6*a-2,z+Hh-2.6*a-.6,-1,2.5,'8796a0','PLANK',ra=99,rough=.6)
        wb(s,u-.5,u+.5,z,z+Hh,-1,3,'5e6a7a',weight=2.5)
    def door(s,u):
        c=r.choice(('5f8f97','a08a5e','7a86ad'))
        wb(s,u-14,u+14,0,50,-1,1.8,'e2ddcc',rough=.6)
        for d in(-1,1):
            a,b=sorted((u+d*.4,u+d*12));wb(s,a,b,1,47,-1,2.4,c,'PLAIN',rough=.4);wb(s,a+1,b-1,2,9,-1,3,STEEL,'METAL',rough=.25,metal=.8);wb(s,min(u+d*1.6,u+d*3),max(u+d*1.6,u+d*3),16,26,-1,4.4,STEEL,'METAL',rough=.2,metal=.9,weight=2.5)
            q=u+d*6.4;m.cyl(at(s,q,-1,36),at(s,q,3,36),4.6,4.6,dk(c,.7));m.cyl(at(s,q,-1,36),at(s,q,3.4,36),3.5,3.5,'ffe6b0','WINDOW',emis=1)
        wb(s,u-9,u+9,51,55,-1,2.6,'22303c');wb(s,u-7.6,u+7.6,52,54,-1,3,'9ff0e0','GLOW',emis=.9);m.ball(at(s,u+17,2.6,49),2.7,'ffc060','GLOW',emis=1,weight=3);doors.append([s,round(u+17,1)])
    for s,n in((1,w),(2,h)):
        d=0 if s==1 else(h-1 if w==1 else 1 if h>3 else -1)
        for i in range(n):
            u=i*32+16 if s==1 else Y-i*32-16
            if i==d or (s==1 and n>4 and i==n-2): door(s,u)
            elif i%3==2 and r.random()<.6:
                clock(m,wb,at,s,u,43)
                for a in range(3): wb(s,u-9+a*6.4,u-4+a*6.4,28,34,-1,1.6,r.choice(('e8e2d0','cfe0dc','ead9a8')),weight=1.5)
            else: window(s,u,r.random()<.55)
    # 天花板：輕鋼架，少了幾塊，燈管還亮著
    m.box(-1.4,X+1.6,-1.4,Y+1.6,H,H+4,'3b4458',rough=.6);m.box(2,X-2,2,Y-2,H+3,H+4.4,'565f74',rough=.8)
    for x in range(0,w*2):
        for y in range(0,h*2):
            q=r.random();a,b=x*16,y*16;c=dk('6d778a',r.uniform(.88,1.1))
            if q<.09: m.box(a+2.6,a+13.4,b+2.6,b+13.4,H+4,H+4.7,'1a1e2c');m.cyl((a+3,b+8,H+5),(a+13,b+8,H+5),1.4,1.4,'8a7a6e','METAL',metal=.4,rough=.5)
            elif q<.2: m.box(a+1,a+15,b+4,b+12,H+4,H+6,'9aa6b4');m.box(a+2,a+14,b+5,b+7.4,H+5,H+6.5,'dcfaff','GLOW',emis=1);m.box(a+2,a+14,b+8.6,b+11,H+5,H+6.5,'dcfaff','GLOW',emis=1)
            else: m.box(a+.7,a+15.3,b+.7,b+15.3,H+4,H+5.2+r.uniform(-.2,.2),c,'STUCCO' if 0 else 'PLAIN',rough=.85)
    if min(w,h)>=2:
        a,b=X*.62,Y*.4;m.box(a-13,a+13,b-9,b+9,H+4,H+15,'7e899c','METAL',rough=.45,metal=.4)
        for k in range(5): m.box(a-11+k*4.6,a-8.4+k*4.6,b+8.6,b+9.8,H+6,H+13,'3b4458')
        m.cyl((a+13,b,H+9),(X-4,b,H+9),3.4,3.4,'8f9aac','CORRUG',rough=.4,metal=.5)
    if v in(1,4): # 掛在牆外的十字燈箱
        a=X-16;m.box(a-10,a+10,Y+1,Y+5,H-3,H+19,'dfe6e4');m.box(a-2.6,a+2.6,Y+4,Y+5.8,H+1,H+15,'53e0c8','GLOW',emis=1,weight=2);m.box(a-7,a+7,Y+4,Y+5.8,H+5.4,H+10.6,'53e0c8','GLOW',emis=1,weight=2)
    return m,dict(X=X,Y=Y,H=H,top=H+22,lit=lit,doors=doors)
def lamp():
    """走廊的手術燈。燈頭的位置要和路燈一樣，光才會對上。"""
    m=Model(1);k=dict(mat='METAL',rough=.3,metal=.5);c='8f9db0'
    for a in range(5):
        t=a*1.257;m.cyl((0,0,3),(math.cos(t)*9,math.sin(t)*9,2),1.1,.9,c,**k);m.ball((math.cos(t)*9,math.sin(t)*9,1.4),1.6,'2a3040')
    m.cyl((0,0,2),(0,0,74),1.5,1.2,c,weight=1.5,**k);m.cyl((0,0,30),(0,0,40),2.4,2.4,'dfe6e4',**k);m.ball((0,0,75),2.2,c,**k)
    x,y=12.5,-12.5;m.cyl((0,0,75),(7,-7,81),1.2,1.2,c,weight=1.6,**k);m.cyl((7,-7,81),(x,y,74),1.2,1.2,c,weight=1.6,**k)
    m.cyl((x,y,68),(x,y,73),9,4,'dfe6e4','PAINT',rough=.25);m.cyl((x,y,66.8),(x,y,68.4),8.4,9,'b9c6cc',**k);m.cyl((x,y,65.8),(x,y,67),7,7.4,'e8ffff','GLOW',emis=1)
    return m
def bed(axis,c):
    """四格大的病床。被子的顏色不同，枕頭都還凹著。"""
    m=Model(3);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(mat='METAL',rough=.3,metal=.6)
    for x in(-24,24):
        for y in(-11,11): m.cyl((x,y,0),(x,y,3),2.4,2.4,'2a2f3c','RUBBER');m.cyl((x,y,3),(x,y,11),1.1,1.1,STEEL,weight=1.6,**k)
    m.box(-28,28,-13,13,9,12,'7c8798',**k);m.box(-27,27,-12.4,12.4,12,17,'e6e2d6',rough=.8);m.box(-6,27.6,-13.2,13.2,11,18.4,c,rough=.85)
    m.hexa([(-9,-13,17),(-3,-13,17),(-3,13,17),(-9,13,17)],[(-8,-12.6,19.4),(-3.6,-12.6,19.8),(-3.6,12.6,19.8),(-8,12.6,19.4)],'f2eee2',rough=.85)
    for a,b in((4,-7),(12,5),(20,-3)): m.ball((a,b,18),(5.4,4,1.9),dk(c,1.1),rough=.9,grp=700)
    m.ball((-18,0,18.4),(5.6,8.4,3),'f7f4ea',rough=.9);m.ball((-18,0,21),(3,4.6,1),'dcd6cc',rough=.9)
    for x,z in((-29,31),(28,23)):
        m.box(x-1.2,x+1.2,-13,13,12,z,'cfd8d6',rough=.4)
        m.box(x-1.8,x+1.8,-14,14,z-1.4,z+1.2,STEEL,weight=1.5,**k)
    for s in(-1,1):
        for z in(20,24): m.cyl((-12,s*13.8,z),(10,s*13.8,z),.7,.7,STEEL,weight=2.2,**k)
        for x in(-12,-1,10): m.cyl((x,s*13.8,12),(x,s*13.8,24),.7,.7,STEEL,weight=2.2,**k)
    m.cyl((-26,-17,0),(-26,-17,41),.8,.8,STEEL,weight=2.2,**k);m.cyl((-26,-21,41),(-26,-13,41),.7,.7,STEEL,weight=2.2,**k);m.box(-27.6,-24.4,-22,-18,29,40,'bfeae2','GLOW',emis=.45);m.cyl((-26,-20,29),(-20,-9,20),.35,.35,'bfeae2',weight=3)
    return m
def curtain(v):
    """擋視線的東西：隔簾、點滴架、藥櫃。"""
    r=random.Random(v+61);m=Model(60+v);k=dict(mat='METAL',rough=.3,metal=.6)
    if v==2:
        m.box(-13,13,-9,9,0,64,'c4cdc8',rough=.4);m.box(-13.6,13.6,-9.6,9.6,63,66,'8a96a2')
        for a in(-12,.8): m.box(a,a+11.2,8.6,10,26,61,'2c3c4e','GLASS',rough=.06,metal=.7)
        for z in(30,41,52):
            m.box(-12,12,9,10.4,z-1,z,'e2e6de',weight=2)
            for a in range(9): u=-11+a*2.6;m.box(u,u+1.8,9,10.6,z,z+r.uniform(3,7),r.choice(('d9a860','8fd0c4','e8e2d0','8a9cd0','c78fa6')),weight=2,emis=.12)
        for a in(-12,.8): m.box(a,a+11.2,8.6,10.4,3,24,'a9b6b2');m.box(a+4,a+7,10,11.4,14,16,STEEL,**k)
        m.box(13,13.8,-8,8,3,61,'b3beb9');return m
    for x,y in((-15,8),(15,8),(-15,-8),(15,-8)): m.cyl((x,y,0),(x,y,60),1.1,1.1,STEEL,weight=1.5,**k);m.ball((x,y,1.4),1.9,'2a3040')
    for a,b in(((-15,8),(15,8)),((-15,-8),(-15,8)),((15,-8),(15,8)),((-15,-8),(15,-8))): m.cyl((*a,60),(*b,60),1,1,STEEL,weight=1.5,**k)
    c=CURTAIN[v]
    for i in range(16): # 有皺摺的布
        x=-15+i*2;o=8+math.sin(i*1.9)*1.7;lo=9+(6 if i>12 and v else 0);m.cyl((x,o,lo),(x,8+math.sin(i*1.9)*.8,59),1.8,1.35,dk(c,1.06-.16*(i%2)),rough=.9,grp=800+i%2,sway=.05)
    for i in range(9): y=-8+i*2;o=15+math.sin(i*2.1)*1.4;m.cyl((o,y,9),(15+math.sin(i*2.1)*.7,y,59),1.7,1.3,dk(c,.98-.16*(i%2)),rough=.9,grp=802+i%2,sway=.05)
    for x in(9,): m.box(x-3,x-.6,9,11.6,3,6,'b8434c',weight=2) # 簾子下面露出一隻紅鞋
    return m
def plant(v,pot='cfd6cf'):
    """探病的花，放到謝了。"""
    m=Model(70+v);r=m.r;m.cyl((0,0,0),(0,0,11),5.4,7,pot,'PAINT',rough=.3);m.cyl((0,0,11),(0,0,12.4),7.6,7.6,dk(pot,1.1))
    for _ in range(150):
        a=r.random()*6.28;d=r.random()**.6*11;m.ball((math.cos(a)*d,math.sin(a)*d,14+r.random()*(13-d*.6)),(1.9,1.9,1.5),LEAFP[0][r.randrange(1,4)],'LEAF',grp=1500+r.randrange(4),crown=(math.cos(a)*.5,math.sin(a)*.5,.8),sway=.15)
    for _ in range(12): a=r.random()*6.28;d=r.random()*9;m.ball((math.cos(a)*d,math.sin(a)*d,24+r.random()*4-d*.3),2.2,r.choice(('f0ece0','e8c48c','c8b0dc') if v else ('f0ece0','a8c8e8')),'LEAF',grp=1600,crown=(.2,.2,.9),weight=2,sway=.15)
    return m
def small(v):
    """走廊邊的小東西。她丟掉的紅鞋，每次都還在。"""
    m=Model(300+v)
    if v==0:
        for x,a in((-3.6,.2),(3.6,-.3)):
            t=lambda p,x=x,a=a:(x+p[0]*math.cos(a)-p[1]*math.sin(a),p[0]*math.sin(a)+p[1]*math.cos(a),p[2]);m.T=t
            m.ball((0,2.4,2),(2.5,4.2,2),'c23f48','PAINT',rough=.2);m.ball((0,-3,2.6),(2.2,2.8,2.6),'c23f48','PAINT',rough=.2);m.ball((0,-2.4,4.2),(1.5,2.2,1),'3a1a26');m.box(-1.9,1.9,-1,.6,3.4,4.2,'d9636a',weight=2)
        m.T=None
    elif v==2: # 打翻的紙杯
        m.cyl((-4,0,2.2),(3,1,2.8),1.8,2.6,'e8e4d8','PLAIN');m.cyl((2.8,1,2.8),(3.2,1,2.8),2.2,2.2,'6a7a84');m.ball((8,2,.1),(4,2.4,.3),'8a7458','PAINT',rough=.1,weight=.6)
    elif v==1: m.box(-5,5,-6.5,6.5,0,1,'8a6a4c');m.box(-4.2,4.2,-5.4,5.8,1,1.5,'f0ece0');m.box(-2,2,-7,-5,1,2.4,STEEL,'METAL',metal=.8,rough=.2);[m.box(-3,3-i%2*2,-3.4+i*1.9,-2.8+i*1.9,1.4,1.8,'7a8a9a',weight=2) for i in range(5)]
    else:
        m.cyl((-3,1,0),(-3,1,7),2,2,'e0a050','GLASS',rough=.1,metal=.2);m.cyl((-3,1,7),(-3,1,9),2.2,2.2,'f0ece0')
        for i in range(7): m.ball((m.r.uniform(-1,7),m.r.uniform(-4,5),.8),(1.2,.8,.7),('f0ece0','8fd0c4')[i%2],weight=3)
    return m
def trolley():
    m=Model(6);k=dict(mat='METAL',rough=.25,metal=.7)
    for x in(-11,11):
        for y in(-7,7): m.cyl((x,y,0),(x,y,28),.9,.9,STEEL,weight=1.8,**k);m.ball((x,y,1.6),1.8,'2a3040')
    for z in(7,17,27): m.box(-12,12,-8,8,z,z+1.6,'b8c4cc',**k)
    for a,c in((-9,'8fd0c4'),(-5,'e8c070'),(-1,'f0ece0')): m.cyl((a,2,28.6),(a,2,35),1.5,1.5,c,'GLASS',rough=.1);m.cyl((a,2,35),(a,2,36.6),1,1,'39414f')
    m.box(2,10,-4,5,28.6,31,'dfe6e4',**k);m.box(-9,3,-5,5,18.6,23,'f2eee2',rough=.9);m.box(-8,8,-5,4,8.6,13,'a9b48c',rough=.9);return m
def water():
    m=Model(7);m.box(-6.5,6.5,-6,6,0,25,'dfe6e4','PAINT',rough=.3);m.box(-4.6,4.6,5.6,6.8,13,22,'6f8694');m.box(-3.4,-1.6,6,8.4,18,20,'5aa0e0',weight=3);m.box(1.6,3.4,6,8.4,18,20,'e0a050',weight=3)
    m.cyl((0,0,25),(0,0,27),3.4,5,'8fc8e0','GLASS',rough=.06);m.cyl((0,0,27),(0,0,38),5.6,5.6,'8fc8e0','GLASS',rough=.06,emis=.15);m.ball((0,0,38),(5.6,5.6,2),'a8daf0','GLASS',rough=.06);m.cyl((0,0,31),(0,0,32),5.9,5.9,'70b0d0',weight=2);return m
def chairs():
    m=Model(8);k=dict(mat='METAL',rough=.3,metal=.6);m.box(-18,18,-1,1.6,9,11,'59657a',**k)
    for x in(-15,15): m.cyl((x,0,0),(x,0,9),1.2,1.2,'59657a',**k);m.cyl((x,-7,.8),(x,7,.8),1.1,1.1,'59657a',**k)
    for i,c in enumerate(('6f9c9a','6f9c9a','c9a24a')): x=-12+i*12;m.box(x-5.2,x+5.2,-5,6.4,11,13.2,c,'PAINT',rough=.35);m.hexa([(x-5.2,-6.4,13),(x+5.2,-6.4,13),(x+5.2,-4,13),(x-5.2,-4,13)],[(x-4.8,-8.4,27),(x+4.8,-8.4,27),(x+4.8,-6.4,27),(x-4.8,-6.4,27)],dk(c,1.08),'PAINT',rough=.35)
    m.ball((-12,1,16),(4,3.4,3.2),'c8b0a0',rough=.9);return m
def station():
    """護理站的呼叫鈴。一直亮，沒有人接。"""
    m=Model(9);k=dict(mat='PAINT',rough=.3);a=13;m.box(-a-2,a+2,-a-2,a+2,0,3,'39414f');m.box(-a,a,-a,a,3,30,'5f8f8c',**k);m.box(-a-1.4,a+1.4,-a-1.4,a+1.4,30,33,'e6e2d6',**k)
    for s in(0,1):
        q=(lambda x0,x1,y0,y1,z0,z1,c,**kk:m.box(x0,x1,y0,y1,z0,z1,c,**kk)) if s==0 else (lambda x0,x1,y0,y1,z0,z1,c,**kk:m.box(y0,y1,x0,x1,z0,z1,c,**kk))
        for i in range(3):
            for j in range(2): on=(i+j*2+s)%4==0;q(-10+i*7.2,-4.8+i*7.2,a-1,a+.9,8+j*10,15+j*10,'ff8a5a' if on else '2c3a48',mat='GLOW' if on else 'PLAIN',emis=1 if on else 0)
    m.cyl((-6,-6,33),(-6,-6,58),1.6,1.6,STEEL,'METAL',metal=.6,rough=.3);m.cyl((-6,-6,58),(-6,-6,66),4.6,4,'ff6a4a','GLOW',emis=1);m.cyl((-6,-6,66),(-6,-6,68),5,3,'39414f')
    m.box(-1,9,0,8,33,36,'2a3040');m.cyl((-2,4,38),(10,4,38),1.6,1.6,'2a3040',weight=2);m.ball((-2,4,37),2.4,'2a3040');m.ball((10,4,37),2.4,'2a3040');return m
def bin_():
    m=Model(11);m.cyl((0,0,0),(0,0,18),6,6.4,STEEL,'METAL',rough=.2,metal=.8);m.cyl((0,0,18),(0,0,20),6.8,5,'8d99a6','METAL',rough=.25,metal=.7);m.box(-2,2,6,9,0,1.6,'39414f');m.cyl((0,0,8),(0,0,9),6.5,6.5,'e8c050',weight=2);return m
def floorsign():
    m=Model(12);c='e8c040'
    for s in(-1,1): m.hexa([(-7,s*7-.8,0),(7,s*7-.8,0),(7,s*7+.8,0),(-7,s*7+.8,0)],[(-4,s*.6-.8,30),(4,s*.6-.8,30),(4,s*.6+.8,30),(-4,s*.6+.8,30)],c,'PAINT',rough=.35)
    m.ball((-.6,4.6,17),(1.7,.8,1.9),'2a2a36',weight=2);m.box(-2.6,2,5.6,6.6,9,12,'2a2a36',weight=2);m.box(1,3.6,6.2,7.2,6,9,'2a2a36',weight=2);return m
def wheelchair():
    m=Model(13);k=dict(mat='METAL',rough=.25,metal=.7);n=14
    for y in(-9,9):
        for a in range(n):
            p=lambda t:(-3+math.cos(t)*9.4,y,9.6+math.sin(t)*9.4);m.cyl(p(a*6.283/n),p((a+1)*6.283/n),1.1,1.1,'2a3040',grp=900,weight=1.6)
        for a in range(4): t=a*.785;m.cyl((-3+math.cos(t)*8.6,y,9.6+math.sin(t)*8.6),(-3-math.cos(t)*8.6,y,9.6-math.sin(t)*8.6),.3,.3,STEEL,weight=2.4,**k)
        m.cyl((10,y*.8,2.6),(10,y*.8+.8,2.6),2.6,2.6,'2a3040');m.cyl((-8,y*.86,12),(-10,y*.86,33),.9,.9,STEEL,weight=1.8,**k);m.cyl((-10,y*.86,33),(-14,y*.86,33.6),1.1,1.1,'2a3040');m.box(-7,7,y*.86-.9,y*.86+.9,20,22,'2a3040');m.cyl((8,y*.7,14),(13,y*.7,3),.8,.8,STEEL,weight=2,**k);m.box(11,17,y*.4-3,y*.4+3,2.6,3.8,'59657a')
    m.box(-8,8,-7.4,7.4,12.6,15,'3f6f86',rough=.6);m.hexa([(-9,-7.4,15),(-7,-7.4,15),(-7,7.4,15),(-9,7.4,15)],[(-11,-7.4,31),(-9,-7.4,31),(-9,7.4,31),(-11,7.4,31)],'3f6f86',rough=.6);return m
def tanks():
    m=Model(17);k=dict(rough=.25,metal=.3,mat='PAINT')
    for x,y,h,c in((-7,-3,30,'4f8f7c'),(4,-6,30,'4f8f7c'),(1,6,24,'8a96a2')): m.cyl((x,y,0),(x,y,h),5,5,c,**k);m.ball((x,y,h),(5,5,4.4),dk(c,1.15),**k);m.cyl((x,y,h+3),(x,y,h+8),1.4,1.4,STEEL,'METAL',metal=.8,rough=.2);m.cyl((x-3,y,h+7),(x+3,y,h+7),.9,.9,'39414f');m.cyl((x,y,h-7),(x,y,h-4),5.15,5.15,'e8e2d0',weight=2)
    return m
def rail(axis,v=0):
    """走廊扶手。"""
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));k=dict(mat='METAL',rough=.3,metal=.6)
    for x in(-12,4): m.cyl((x,-12,0),(x,-12,24),1.1,1.1,'7c8798',weight=1.6,**k)
    m.box(-16,16,-12.8,-11.2,3,15,'8fb4ae','GLASS',rough=.12,metal=.2)
    if v: m.cyl((-16,-12,24),(3,-12,24),1.8,1.8,'b08a60','PLANK');m.cyl((3,-12,24),(15,-10,12),1.8,1.8,'b08a60','PLANK')
    else: m.cyl((-16,-12,24),(16,-12,24),1.8,1.8,'b08a60','PLANK',rough=.5)
    return m
def ward_door(is_open):
    """最後一間病房。"""
    m=Model(10);m.box(-24,24,-9,9,0,2.4,'8f9db0','STONE');m.box(-20,20,-6,6,2.4,4.6,'aab4c0','STONE')
    for x in(-19,15): m.box(x,x+4,-4,4,4.6,62,'e2ddcc',rough=.5)
    m.box(-20,20,-4.6,4.6,60,66,'e2ddcc',rough=.5);m.box(-11,11,-3,3,66,75,'22303c');m.box(-9.4,9.4,2,3.7,67.6,73.4,'53e0c8' if is_open else 'ffb060','GLOW',emis=1)
    if is_open: m.box(-15,15,-2,.4,4.6,60,'ffecc0','WINDOW',emis=1)
    for d in(-1,1):
        if is_open: m.T=lambda p,d=d:(d*15-d*p[1]*.95+p[0]*.1,p[0]*d*.0+2+p[1]*.1+(14-abs(p[0]))*.9,p[2])
        x=lambda a,b,d=d:sorted((d*a,d*b))
        m.box(*x(.5,14.6),-1.2,1.4,4.8,59,'5f8f97',rough=.4);m.box(*x(1.6,13.4),1,2,6,15,STEEL,'METAL',metal=.8,rough=.25);m.cyl((d*7.4,-1.6,42),(d*7.4,2.2,42),4.8,4.8,'3a5a64');m.cyl((d*7.4,-1.8,42),(d*7.4,2.6,42),3.7,3.7,'ffe6b0' if is_open else '7a9aa6','WINDOW',emis=1 if is_open else .35);m.box(*x(2,3.4),1.4,3.4,22,33,STEEL,'METAL',metal=.9,rough=.2,weight=2)
        m.T=None
    if not is_open: m.box(-13,13,2.4,4,27,30,'e8c040',weight=2);[m.box(-12+i*5,-9.6+i*5,2.6,4.3,27,30,'2a2a36',weight=2) for i in range(5)]
    return m
def island(v):
    import models
    m=models.island(v);n=3;m.L=m.L[:n]
    m.L+=(curtain(0) if v==0 else lamp() if v==1 else bed(0,'8fa8b8')).L;return m
def chart():
    m=Model(36);m.T=lambda p:(p[0]*.8-p[1]*.6,p[0]*.6+p[1]*.8,p[2]);m.box(-7,7,-5,5,0,.5,'e8e4d8');P=[(-6,0),(-3,0),(-1.6,-3),(0,3),(1.4,0),(6,0)]
    for a,b in zip(P,P[1:]): m.cyl((*a,.5),(*b,.5),.5,.5,'4a9a8c',weight=3)
    return m
def petals(v):
    r=random.Random(v+50);m=Model(33+v)
    for _ in range(16): a=r.random()*6.28;d=abs(r.gauss(0,1))*7;m.ball((math.cos(a)*d*1.3,math.sin(a)*d*.9,.5+r.random()),(1.6,1.2,.5),r.choice(('f0ece0','d8d0e4','e8c48c','b8a890')),'LEAF',crown=(r.uniform(-.3,.3),r.uniform(-.3,.3),1),grp=2000+r.randrange(12),weight=2)
    return m
def beat():
    """地上的心電圖，越來越平。"""
    m=Model(37);x=-50;P=[(x,0)]
    for k in(1,.8,.55,.3,.12): P+=[(x+6,0),(x+8,-9*k),(x+11,11*k),(x+13,0)];x+=16
    P.append((52,0))
    for a,b in zip(P,P[1:]): m.cyl((*a,.1),(*b,.1),.9,.9,'8fe8d8','STONE',weight=2,emis=.2)
    return m
def drain():
    m=Model(31);k=dict(mat='METAL',rough=.4,metal=.6);m.box(-6,6,-6,6,-1,.4,'2a3440');[m.box(-5,5,a-.6,a+.6,.2,.9,'7c8798',**k) for a in(-4,-1.4,1.4,4)];return m
def arrow():
    m=Model(38);c='e8c860';m.box(-12,4,-1.6,1.6,0,.3,c,'STONE',weight=1.4);m.prism([(4,-5,0),(4,5,0),(12,0,0)],(0,0,.3),c,'STONE',weight=1.4);return m
def ground(kind,G):
    """走廊是打蠟的地磚，病房前面是大塊的米色地磚。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1));G.base(ex,'DIRT','2c3440',-1.2,.9)
    def tiles(s,pick,rough,gap=.45):
        for a in range(256//s):
            for b in range(256//s):
                x,y=a*s,b*s;c=dk(pick(a,b),r.uniform(.93,1.06) if r.random()>.03 else .82);z=r.uniform(-.12,.12);m.hexa([(x+gap,y+gap,-3),(x+s-gap,y+gap,-3),(x+s-gap,y+s-gap,-3),(x+gap,y+s-gap,-3)],[(x+gap+.3,y+gap+.3,z),(x+s-gap-.3,y+gap+.3,z),(x+s-gap-.3,y+s-gap-.3,z),(x+gap+.3,y+s-gap-.3,z)],c,'PLAIN',rough=r.uniform(*rough),**L)
    if kind=='road': tiles(16,lambda a,b:('5d8286','6d9294')[(a+b)%2],(.22,.4))
    elif kind=='walk': tiles(32,lambda a,b:'a9a898',(.4,.65))
    elif kind=='brick': tiles(16,lambda a,b:('a8a898','8fa09c')[(a//2+b//2)%2],(.35,.6))
    elif kind=='flag': tiles(16,lambda a,b:'d0b060' if (a+b)%2 else 'b8bab0',(.35,.6))
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES={}
GROUND=('road','walk','brick','flag')
CLIFF=dict(soil='4a5260',edge='a9a898',stone=('6d7684','5a6472','828c98','4c5462'),root='5c6470',grass=0)
CAR_COLORS=('8fa8b8','a9b48c','b89aa4','c4b490')
def relic():
    """病床邊的矮櫃：燈還開著，話筒沒有掛回去，底下一雙濕的鞋。"""
    m=Model(41);m.box(-13,9,-11,3,2,21,'c9d2cf','PAINT',rough=.4);m.box(-14,10,-12,4,21,23,'8c9ab0','METAL',metal=.5,rough=.3)
    for z in(4,12.6): m.box(-12,8,3,3.8,z,z+7.4,'dde4e0',rough=.4);m.box(-4,0,3.8,4.8,z+3,z+4.2,'5a6880',weight=2)
    m.cyl((-8,-6,23),(-8,-6,24.4),3.4,3,'5a6880');m.cyl((-8,-6,24),(-8,-6,32),.7,.7,'8c9ab0',weight=2);m.cyl((-8,-6,31),(-8,-6,38),5.4,3,'ffd890','GLOW',emis=.9)
    m.box(-1,8,-8,1,23,26,'e8e0cc',rough=.4);m.box(1,6,-6,-1,26,26.8,'4a5468',weight=2)
    m.cyl((8,2,23.8),(12,4.6,15),.6,.6,'3a4458',weight=3);m.cyl((12,5,15),(12,5,9),.6,.6,'3a4458',weight=3);m.cyl((12,5,9),(12,5,2.4),1.5,1.5,'e8e0cc',weight=2)
    for x in(-9,-3): m.ball((x,11,1.8),(2.3,4.6,1.9),'39415a','LEAF',rough=.25);m.ball((x,8.6,3.2),(1.7,1.9,.9),'161a28')
    m.ball((-5,12,.2),(11,8,.35),'5f7f9c',rough=.05);return m
def trace():
    """記著打了幾次電話的紙，七條槓。"""
    m=Model(42);m.T=lambda p:(p[0]*.9+p[1]*.44,-p[0]*.44+p[1]*.9,p[2]);m.box(-9,9,-6,6,0,.5,'f0ead8')
    for i in range(7): x=-6.4+i*2.1;m.cyl((x,-3.4,.7),(x+.3,2.6,.7),.55,.55,'9c3f45',weight=4)
    return m
def parts():
    """只列和街區不一樣的。"""
    a=dict(lamp=lamp(),booth=station(),bins=trolley(),mailbox=water(),bench=chairs(),hydrant=bin_(),sign=floorsign(),barrier=wheelchair(),crates=tanks(),door_open=ward_door(True),door_shut=ward_door(False))
    for v in range(3): a[f'tree_{v}']=curtain(v);a[f'island_{v}']=island(v)
    for v in range(2): a[f'bush_{v}']=plant(v)
    for v in range(4): a[f'tuft_{v}']=small(v)
    for i,c in enumerate(CAR_COLORS):
        for x in(0,1): a[f'car_{x}_{i}']=bed(x,c)
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=rail(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_manhole=drain(),decal_paper=chart(),decal_hopscotch=beat(),decal_chalk=arrow(),**{f'decal_litter_{v}':petals(v) for v in range(3)})
    return a
