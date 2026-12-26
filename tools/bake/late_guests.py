"""第六到第十晚的客人：Mara、Oscar、Lena、前任掌櫃、哥哥。長相照 docs/生圖提示詞.md。
骨架和動作時間沿用 ines.py；五個人共用這裡的身體，體型、衣服、頭髮和手上的東西各自畫。"""
import math,numpy as np
import hero as H,ines as I
from hero import V,Rig,ik
from types import SimpleNamespace as NS
REST=dict(z=0,lean=.04,tw=0,hp=.12,hy=0,legs=((1.2,0),(-1.0,0)),RH=(6.6,-3.0,25.5),LH=(6.9,2.6,26.6),flap=0,sway=0,eyes='open',sit=0,ear=0,off=0)
def body(q,skin,pants,shoe,shoe2,top,cuff,wide=1.0,belly=0,sleeve=.70,arm=1.0,leg=1.0,glove=None,coat=None):
    """腿、上身、手臂、光頭。回傳各部位的座標，衣服和頭髮再往上加。"""
    z=q['z'];r=Rig();cl,sl=math.cos(q['lean']),math.sin(q['lean'])
    def chest(p):
        x,y,h=p;w=min(max((h-26)/9,0),1);a=q['tw']*w;x,y=x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a);return V(x*cl+(h-26)*sl,y,26-x*sl*.6+(h-26)*cl+z),a
    def pelvis(p):
        x,y,h=p;d=max(0,(28-h)/18);return V(x-q['flap']*d+(h-26)*sl*.5*(h>26),y+q['sway']*d,h+z),0
    N0=V(1.7,0,44.3);ch,sh=math.cos(q['hp']),math.sin(q['hp'])
    def head(p):
        d=(V(*p)-N0)*1.04;x=d[0]*ch+d[2]*sh;zz=-d[0]*sh+d[2]*ch;a=q['hy'];return chest(tuple(N0+V(x*math.cos(a)-d[1]*math.sin(a),x*math.sin(a)+d[1]*math.cos(a),zz)))[0],q['tw']+a
    for s,(fx,fz) in zip((1,-1),q['legs']):
        hip=V(0,s*2.9*wide,25+z);kn,an=ik(hip,V(fx,s*3.6*wide,4.4+fz),10.8,10.4,(1,s*.1,.5 if q['sit'] else .1));r.cone(1,hip,kn,3.4*leg,2.8*leg,pants,k=.9,mat=4);r.cone(1,kn,an+V(0,0,.3),2.8*leg,2.6*leg,pants,k=1.4,mat=4)
        t=min(fz*.09,.6);f=lambda x,y,h:V(fx+x*math.cos(t)+h*math.sin(t),s*3.7*wide+y*s,fz+h*math.cos(t)-x*math.sin(t)+1.5*math.sin(t))
        r.cone(2,f(-1.0,0,2.0),f(1.0,.1,2.2),2.0,2.05,shoe,k=1);r.cone(2,f(1.0,.1,2.2),f(3.7,.4,1.7),2.05,1.6,shoe,k=1);r.ell(29,f(1.1,.2,.6),(3.8,2.1,.75),shoe2,k=.5)
    G=4;r.T=chest;r.cone(G,(-.2,0,38.4),(0,0,26),6.0*wide,6.5*wide,top,k=1);r.ell(G,(-.4,0,38.9),(4.8,7.4*wide,3.1),top,k=2)
    if belly: r.ell(G,(2.0,0,29),(5.6+belly,6.6+belly,6.6),top,k=2)
    r.T=pelvis;r.cone(G,(0,0,28),(-.5,0,21.5),6.5*wide,6.9*wide,top,k=1);r.T=chest;r.cone(7,(.9,0,41),(1.9,0,45),1.95*wide,1.9*wide,skin,k=.6)
    S0={s:chest((-.3,s*6.3*wide,38.8))[0] for s in(1,-1)};r.T=None;hs={};us={}
    for s,n in((1,'LH'),(-1,'RH')):
        S,h=S0[s],V(*q[n]);t=q['ear']*(s>0);el,h=ik(S,h,9.8,9.2,V(-1,s*.6,-.3)*(1-t)+V(.7,.45,-1.6)*t);u=(h-el)/max(np.linalg.norm(h-el),1e-6);hs[s],us[s]=h,u;g=6;sl_=coat or top
        if sleeve>.5: c0=el+(h-el)*sleeve;r.cone(g,S,el,2.6*arm,2.3*arm,sl_,k=.7,mat=8);r.cone(g,el,c0,2.3*arm,2.15*arm,sl_,k=.7,mat=8);r.cyl(19,c0-u*1.2,c0+u*.4,2.35*arm,2.45*arm,cuff);r.cone(25,c0+u*.3,h,1.45,1.3,glove or skin,k=.5)
        else: c0=S+(el-S)*.72;r.cone(g,S,c0,2.7*arm,2.8*arm,sl_,k=.7);r.cone(25,c0,el,1.75,1.6,skin,k=.6);r.cone(25,el,h,1.6,1.25,skin,k=.6) # 短袖
        r.ell(g,S,(2.8*arm,2.6*arm,2.6*arm),sl_,k=.9);r.ell(25,h+u*.8,(1.5,1.4,1.6),glove or skin,k=.5)
    r.T=head;c=V(2.5,0,49.6);p=lambda x,y,zz:tuple(c+V(x,y,zz))
    e=[(head(p(4.9,s*1.9,-.2))[0],head(p(5.9,s*2.3,-.2))[0]-head(p(4.9,s*1.9,-.2))[0]) for s in(1,-1)] if q['eyes']=='open' else []
    return r,NS(chest=chest,pelvis=pelvis,head=head,p=p,h=hs,u=us,eyes=e,z=z,q=q)
def face(r,b,skin,shade,brow,jaw=1.0,cheek=0,ear=1.0,thick=.34):
    p=b.p;r.T=b.head;r.ell(7,p(0,0,.7),(5.0,4.6,5.3),skin,k=.8);r.ell(7,p(1.3,0,-3.0),(3.6,3.2*jaw+cheek,3.6),skin,k=2.4);r.ell(7,p(2.2,0,-5.0),(2.0,1.8*jaw,1.4),skin,k=1.6);r.cone(7,p(4.8,0,.3),p(5.8,0,-1.4),.42,.8,skin,k=.7);r.ell(26,p(5.4,0,-1.9),(.45,.6,.25),shade)
    for s in(1,-1): r.ell(7,p(-.6,s*4.8,-.4),(1.1*ear,.7*ear,1.4*ear),skin,k=.4);r.cone(15,p(4.95,s*.95,2.0),p(4.2,s*3.2,1.8),thick,thick*.7,brow)
def lavender(r,o,u,n=7):
    """一小把乾的薰衣草，束著空白的紙籤。"""
    u=u/np.linalg.norm(u);e=np.cross(u,V(0,1,0));e/=np.linalg.norm(e);f=np.cross(u,e)
    r.cone(36,o-u*4.2,o+u*2,1.0,1.1,'6d8a62');r.cyl(16,o-u*.8,o+u*.8,1.6,1.6,'efe2f4')
    for i in range(n): a=i*2.4;q=.9+.35*i;d=(e*math.cos(a)+f*math.sin(a))*q;r.cone(37 if i%2 else 33,o+u*1.8+d*.4,o+u*(8.4-q*.6)+d*1.15,1.15,.75,('8d74d8','b39cf0')[i%2],k=.3)
def mara(q):
    S,PL,PL2,CR='b07a52','7d4468','643453','efe4cb';r,b=body(q,S,'453a52','3a2c38','8a7568',CR,'d8c9aa',1.04,1.5,.55);r.T=b.pelvis
    if q['sit']: # 坐著時圍裙鋪在大腿上
        r.T=None
        for s in(1,-1): r.cone(5,V(2,s*2.6,25+b.z),V(11,s*3.6,24.2+b.z),4.4,4.4,PL,k=2)
        r.cone(5,V(12,-3.4,22+b.z),V(12.5,-3.4,14+b.z),3.2,3.0,PL2,k=2);r.cone(5,V(12,3.4,22+b.z),V(12.5,3.4,14+b.z),3.2,3.0,PL2,k=2)
    else: r.cone(5,(.5,0,27.5),(.2,0,9.5),7.4,9.0,PL,k=1.5,mat=3,col2=(0,b.z,0));r.box(5,(0,0,-13),(40,40,20),.1,PL2,op=1);r.box(35,(8.3,0,18.6),(.7,4.2,2.6),.5,PL2);r.cone(38,(9.0,-2.6,21.2),(9.4,-3.4,19.0),.8,.6,'c9a6dc')
    r.T=b.chest;r.ell(5,(2.6,0,30.4),(6.6,7.2,5.6),PL,k=1.5);r.box(5,(6.4,0,36.4),(1.2,3.7,3.0),.7,PL,k=1.5)
    for s in(1,-1): r.cone(18,(6.6,s*3.2,38.6),(-.5,s*4.0,42.0),.75,.75,PL2,k=.3)
    r.cone(18,(-6.6,-3.4,28.6),(-6.8,3.4,28.6),1.0,1.0,PL2);r.ell(18,(-7.4,1.5,28.2),(.9,2.2,1.4),PL2);r.ell(18,(-7.4,-1.5,28.2),(.9,2.2,1.4),PL2)
    face(r,b,S,'8c5a3c','2a2026',1.12,.35);p=b.p;HA,SI='2c2430','c9c4cc'
    r.ell(8,p(-1.1,0,1.6),(5.6,5.2,5.2),HA,k=.5);r.box(8,p(5.2,0,-2.0),(2.6,7,4.4),.3,HA,op=1);r.ell(8,p(-2.6,0,-1.2),(3.4,4.2,3.6),HA,k=1)
    for s in(1,-1): r.cone(8,p(3.0,s*.4,5.4),p(-.8,s*4.7,1.4),1.1,1.2,HA,k=.6);r.ell(38,p(-.1,s*5.3,-1.9),(.6,.5,.6),'e8c05a')
    r.cone(37,p(3.4,.9,5.2),p(-1.4,4.9,1.2),.7,.6,SI)
    # 一條粗辮子，從後面繞到左肩前面
    A=b.head(p(-4.4,2.8,-2.6))[0];B=b.chest((.6,7.6,41.2))[0];C=b.chest((6.0,5.8,35.6))[0];D=b.chest((8.4,5.0,27.6))[0];r.T=None
    P=[(1-u)**3*A+3*u*(1-u)**2*B+3*u*u*(1-u)*C+u**3*D for u in np.linspace(0,1,9)]
    for i,x in enumerate(P): r.ell(32 if i%2 else 34,x,(2.05-.06*i,)*3,SI if i%3==1 else HA)
    r.ell(38,P[-1]-V(0,0,1.3),(1.2,1.2,.8),'e2cfe8');r.ell(32,P[-1]-V(0,0,2.9),(1.1,1.1,1.7),HA)
    h=b.h[1];lavender(r,h+V(1.6,-1.0,1.4),V(.25,-.12,1) if not q['sit'] else V(.3,-1,.25));return r,b,.94
def oscar(q):
    S,MU,TE='d39a72','cf9a35','2f7f80';r,b=body(q,S,'3c4a5a','4a3428','2a2027',MU,TE,.93,1.2,.3);r.T=b.chest
    r.ell(3,(4.7,0,39.6),(1.6,2.0,2.6),'f2ecdf');r.ell(7,(4.6,0,41.4),(1.3,1.5,1.5),S,k=.4)
    for s in(1,-1): r.cone(20,(1.2,s*3.0,42.8),(5.6,s*2.9,38.6),1.05,.8,TE,k=.3)
    for i in range(12): # 花襯衫：兩圈青綠色的菱形
        a=i*.5236+(i%2)*.1;h=34.6 if i%2 else 28.4;x,y=math.cos(a),math.sin(a);R=(6.3,6.2) if i%2 else (8.4 if x>0 else 7.0,7.4);r.ell(39-1 if i%2 else 21,(x*R[0]+(.4 if x<0 else .8),y*R[1],h),(1.0+.6*abs(y),1.0+.8*abs(x),1.7),TE)
    r.cone(16,(6.6,-3.6,34.2),(6.7,-3.6,37.2),.5,.5,'e9eef4') # 口袋上的筆
    face(r,b,S,'aa7450','6e4a3e',1.02,.35,1.55,.4);p=b.p;r.ell(7,p(-.7,0,2.2),(5.2,4.7,5.6),S,k=1) # 蛋形的光頭
    r.ell(26,p(1.8,-1.6,7.3),(1.5,1.0,.5),'f0c49c')
    for s in(1,-1): # 推到額頭上的黑框老花眼鏡
        for i in range(8): t,v=i*.7854,(i+1)*.7854;g=lambda t:p(4.6-.5*abs(math.cos(t)),s*2.2+1.7*math.cos(t),5.6+1.2*math.sin(t));r.cone(22,g(t),g(v),.42,.42,'2f2733')
        r.ell(17,p(4.35,s*2.2,5.6),(.4,1.6,1.1),'b9ccd8')
        r.cone(22,p(4.0,s*3.8,5.6),p(-.6,s*4.9,1.6),.45,.45,'221c26')
    r.cone(22,p(4.9,-.6,5.7),p(4.9,.6,5.7),.45,.45,'221c26');r.T=None
    h=b.h[1];r.box(16,h+V(1.5,-.9,1.0),(.35,2.0,2.6),.15,'f2b9c8',yaw=-.15);return r,b,.93
def lena(q):
    S,JA,JA2,BA='f0c8ac','4c5160','3a3e4b','dfe3d6';r,b=body(q,S,'3f4a5e','5a4232','2a2027',JA,JA2,1.10,0,.72,1.12,1.05,'b98a4e');r.T=b.chest
    for h,R in((35.4,6.9),(29.4,7.25)): r.cyl(21,(.1,0,h-.75),(.1,0,h+.75),R+.15,R+.2,BA) # 反光條
    for s in(1,-1): # 安全帶和一個張開的鉤子
        r.cone(18,(6.6,s*3.0,29),(4.4,s*3.6,41.6),.95,.95,'d9a23c',k=.3);r.cone(18,(4.4,s*3.6,41.6),(-5.6,s*2.6,39.4),.95,.95,'d9a23c',k=.3);r.cone(18,(-5.6,s*2.6,39.4),(-7.0,-s*2.4,28.4),.95,.95,'d9a23c',k=.3)
        r.cone(20,(1.4,s*2.8,42.6),(5.0,s*1.4,39.8),1.0,.9,JA2,k=.4)
    r.cone(18,(7.4,-3.2,33.4),(7.4,3.2,33.4),.8,.8,'d9a23c',k=.3);r.T=b.pelvis
    n=14
    for i in range(n): a,c=i*2*math.pi/n,(i+1)*2*math.pi/n;g=lambda t:(7.6*math.cos(t)-.3,7.9*math.sin(t),24.4);r.cone(30,g(a),g(c),1.15,1.15,'8a5a34')
    r.box(31-1,(1.8,-8.6,21.4),(2.5,1.3,3.0),.5,'7a4c2a');r.box(30,(1.8,8.6,21.6),(2.3,1.3,2.8),.5,'7a4c2a');r.cone(38,(.8,-8.8,24),(.6,-9.0,28.0),.6,.7,'c9d2dc');r.cone(33,(2.9,-8.8,24),(3.1,-9.0,27.4),.8,.8,'d0563a' if 0 else 'e0b03c');r.cone(38,(1.2,8.8,24),(1.0,9.2,27.6),.7,1.1,'c9d2dc')
    r.cone(38,(7.4,3.6,24),(7.8,4.0,19.4),.5,.5,'c9d2dc');r.cone(38,(7.8,4.0,19.4),(8.0,2.2,17.8),.6,.5,'c9d2dc')
    face(r,b,S,'cf9a7c','cdb489',1.14,.1);p=b.p;r.ell(8,p(-1.6,0,.2),(4.4,4.9,4.2),'e2cf9c',k=.5);r.box(8,p(5.0,0,-2.0),(3.4,7,4.4),.3,'e2cf9c',op=1)
    O,O2='f08a35','cc6a22';r.ell(35,p(-.3,0,3.4),(6.5,6.1,5.6),O);r.box(35,p(0,0,-4.6),(40,40,7.2),.1,O2,op=1);r.cyl(35,p(.2,0,2.4),p(.2,0,3.3),7.2,6.9,O,k=.5);r.ell(35,p(4.6,0,2.8),(3.6,4.2,.8),O2,k=.6) # 安全帽
    r.cone(35,p(3.6,0,7.6),p(-4.4,0,7.8),1.0,1.0,O2,k=.6);r.cyl(17,p(5.4,0,5.4),p(6.9,0,5.2),1.7,1.8,'3a3e4b');r.ell(16,p(6.9,0,5.2),(.6,1.3,1.3),'c9dbe6')
    r.cone(22,p(1.0,4.7,2.0),p(2.4,2.6,-5.6),.35,.35,JA2);r.cone(22,p(1.0,-4.7,2.0),p(2.4,-2.6,-5.6),.35,.35,JA2);r.T=None
    h=b.h[1];o=h+V(1.4,-.8,1.2);r.cyl(38,o-V(0,0,.4),o+V(0,0,1.9),1.2,1.3,'b9a06a');r.ell(16,o+V(0,0,4.7),(2.5,2.5,3.1),'bcd8e6');r.cone(33,o+V(.1,0,2.4),o+V(1.9,0,5.0),.35,.35,'5a4a55');return r,b,1.05
def former(q):
    S,JA,JA2,BR='c08c66','586c92','43557a','5f4334';r,b=body(q,S,'37333e','2a2027','1c161c',JA,JA2,1.22,1.0,.72,1.22,1.12);r.T=b.chest
    r.cone(5,(3.9,0,38),(4.6,0,24.5),4.4,5.0,BR,k=1);r.cyl(3,(1.0,0,41.0),(1.9,0,44.4),3.9,3.5,BR,k=.5);r.cyl(3,(1.6,0,43.4),(1.9,0,44.8),4.1,4.0,'74543f',k=.3) # 捲領毛衣
    for s in(1,-1): r.cone(18,(4.0,s*4.6,41.6),(8.6,s*3.4,34),1.2,1.0,JA2,k=.6);r.cone(18,(8.6,s*3.4,34),(9.0,s*3.6,24),1.0,1.0,JA2,k=.6);r.box(30,(7.8,s*6.0,27.6),(.5,1.7,.7),.3,JA2,yaw=s*.6)
    r.T=b.pelvis;r.cyl(21,(-.2,0,21.4),(-.3,0,23.0),8.4,8.3,JA2)
    G,G3='8a8b94','5f606a';face(r,b,S,'96694a',G3,1.25,.35,1.1,.6);p=b.p
    r.ell(32,p(1.7,0,-4.3),(3.95,4.2,2.9),G,k=.6);r.ell(32,p(1.0,0,-3.0),(4.4,4.75,2.6),G,k=1);r.box(32,p(4.6,0,-.9),(2.2,3.0,1.1),.8,G,op=1);r.cone(32,p(5.5,-1.7,-2.9),p(5.5,1.7,-2.9),.75,.75,G3);r.cone(26,p(5.75,-.9,-3.75),p(5.75,.9,-3.75),.3,.3,'8a5548') # 修得很整齊的大鬍子
    r.ell(8,p(-1.4,0,1.3),(5.4,4.9,5.2),G,k=.5);r.box(8,p(5.0,0,-2.0),(2.9,7,5.4),.3,G,op=1);r.ell(8,p(-3.0,0,-1.0),(3.0,4.3,4.2),G,k=1)
    for i in range(3): y=-1.9+i*1.9;r.cone(8,p(2.0-.2*y*y,y*1.2,4.9-.2*y*y),p(-4.2,y*.8,4.8-.2*y*y),1.2,1.1,'999aa3',k=1.2) # 往後梳
    r.T=None;R,L=b.h[-1],b.h[1];c=(R+L)/2+V(1.6,0,-.4) if np.linalg.norm(R-L)<13 else R+V(.6,1.2,-2.6);e=.5 if np.linalg.norm(R-L)<13 else 0 # 司機帽，沒有戴，拿在手上
    r.cyl(36,c+V(-.6,0,-1.2),c+V(.9,0,2.6),3.9,4.9,'2f3242');r.cyl(37,c+V(-.8,0,-1.6),c+V(-.5,0,-.2),4.05,4.05,'8c7440');r.box(33,c+V(2.9,0,-1.6),(1.9,3.0,.45),.35,'17151d');return r,b,1.08
def brother(q):
    S,GY,GN,GN2='eec3a0','c6c9d2','35634f','284c3d';r,b=body(q,S,'b4b7c2','6d5a78','4a3c55',GY,GN2,1.02,0,.72,1.18,1.08,None,GN);r.T=b.chest
    for z in(36.4,33.0,29.6): r.ell(20,(6.4,.5 if z<34 else .0,z),(.4,.55,.55),'8c90a0')
    for s in(1,-1): r.cone(20,(1.6,s*2.6,42.6),(5.6,s*2.2,39.8),.95,.75,'dcdfe6',k=.3)
    # 墨綠長開襟衫：敞開，垂到大腿
    G=5;r.cone(G,(-.6,0,38.4),(-.8,0,26),6.7,7.4,GN,k=1,mat=7);r.ell(G,(-.8,0,39.2),(5.0,8.0,3.3),GN,k=2);r.T=b.pelvis;r.cone(G,(-.8,0,28),(-1.6,0,13.5),7.4,8.3,GN,k=1,mat=3,col2=(0,b.z,0));r.box(G,(0,0,-8.6),(40,40,20),.1,GN2,op=1)
    r.T=b.chest;r.cone(G,(6.6,0,46),(8.2,0,33),3.6,4.4,GN2,op=1);r.cone(G,(8.2,0,33),(9.2,0,22),4.4,5.0,GN2,op=1);r.cone(G,(0,0,37),(-.3,0,25),5.7,6.5,GN2,op=1);r.T=b.pelvis;r.cone(G,(-.6,0,29),(-1.2,0,9),6.5,7.6,GN2,op=1);r.cone(G,(9.0,0,30),(10.5,0,8),5.0,6.6,GN2,op=1);r.T=b.chest
    for s in(1,-1): r.cone(18,(3.2,s*3.6,42.4),(6.0,s*5.0,33),1.15,1.05,GN2,k=.6);r.cone(18,(6.0,s*5.0,33),(6.4,s*5.2,24),1.05,1.05,GN2,k=.6)
    face(r,b,S,'cf9b82','4e3a3a',1.10,.2,1,.4);p=b.p;HA,HA2='5a4038','7a5a4c'
    r.ell(8,p(-1.0,0,1.7),(5.55,5.1,5.2),HA,k=.5);r.box(8,p(5.3,0,-2.0),(2.6,7,4.5),.3,HA,op=1);r.ell(8,p(-3.0,0,-1.0),(2.9,4.1,3.8),HA,k=1)
    for a,c,w,k in(((2.4,2.4,5.6),(4.6,-1.4,4.4),1.35,HA),((2.0,2.6,5.8),(2.6,-4.2,3.4),1.5,HA2),((1.0,2.6,6.2),(-.4,-4.8,3.0),1.5,HA),((2.2,2.8,5.4),(2.0,4.6,2.2),1.0,HA)): r.cone(8,p(*a),p(*c),w,w*.75,k,k=.5) # 旁分，梳得整齊
    r.T=None;h=b.h[1];t=q['ear'];y=.15+1.42*t;o=h+(V(1.3,-.8,2.2)*(1-t)+V(.5,-1.1,2.5)*t);d=V(math.cos(y),math.sin(y),0)
    if q['off']: r.box(36,o,(.45,1.5,2.8),.25,'20232f',yaw=y)
    else: r.box(36,o,(.45,1.55,2.9),.25,'20232f',yaw=y);r.box(28,o-d*.55,(.25,1.25,2.4),.1,'e4eeff',yaw=y) # 螢幕朝自己
    return r,b,1.02
WHO=dict(mara=mara,oscar=oscar,lena=lena,former=former,brother=brother)
# 每個人站著時手放哪裡、走路時哪隻手會擺、說話的手勢
HANDS=dict(
    mara=dict(RH=V(7.4,-2.6,30),LH=V(7.8,2.0,30.6),swing=(1,0),talk=(V(2.2,-5.0,4.5),V(0,0,0)),sleep=(V(9,-3,18.5),V(9,1.5,18.5)),step=6.4,lean=.03,hp=.10),
    oscar=dict(RH=V(1.0,-9.6,22.4),LH=V(7.8,1.6,34),swing=(1,0),talk=(V(7.5,1.0,15),V(0,0,.4)),sleep=(V(9,-3,18),V(8.4,1.2,20)),step=6.8,lean=.0,hp=.03),
    lena=dict(RH=V(1.4,-10.6,22.6),LH=V(8.0,4.6,31),swing=(1,0),talk=(V(7.0,-1.6,20),V(0,0,0)),sleep=(V(9.4,-3,18),V(9.6,2.6,18.6)),step=8.4,lean=.02,hp=-.10),
    former=dict(RH=V(8.6,-3.6,24.6),LH=V(8.6,3.6,24.6),swing=(1,1),talk=(V(1.6,0,2.2),V(1.6,0,2.2)),sleep=(V(9.6,-3.4,19),V(9.6,3.4,19)),step=7.0,lean=.09,hp=.17),
    brother=dict(RH=V(1.0,-9.6,22.4),LH=V(9.0,2.8,33.4),swing=(1,0),talk=(V(6.0,2.0,9),V(-.5,.6,-3)),sleep=(V(9,-2.6,18),V(9.4,2.2,18.6)),step=7.6,lean=.04,hp=.26))
def pose(who,act,k):
    o=HANDS[who];a=k*2*math.pi;s=math.sin;R,L=o['RH'],o['LH']
    if act=='idle': b=.38*s(a);return dict(z=b,lean=o['lean'],RH=R+V(0,0,b),LH=L+V(0,0,b),flap=.15*s(a+1),hp=o['hp']+.025*s(a)),{}
    if act=='walk':
        st=o['step']*s(a);b=.9*abs(math.cos(a))-.8;W=lambda free,h,y,d:V(1+d*5.8*s(a),y,23.4+b) if free else h+V(0,.3*s(a),b)
        return dict(z=b,lean=o['lean']+.06,tw=.12*s(a),legs=((st,max(0,math.cos(a))*3.0),(-st,max(0,-math.cos(a))*3.0)),RH=W(o['swing'][0],R,-10.2,1),LH=W(o['swing'][1],L,10.2,-1),flap=.9+.4*s(2*a),sway=.4*s(a),hp=o['hp']-.03),{}
    if act=='talk': b=.35*s(a);u=.5-.5*math.cos(a);d,e=o['talk'];return dict(z=b,lean=o['lean'],RH=R+d*u+V(0,0,b),LH=L+e*u+V(0,0,b),hp=o['hp']*.6+.045*s(a),hy=.07*s(a),tw=.03*s(a)),{}
    if act=='sleep': b=.35*s(a);R,L=o['sleep'];return dict(z=-11.5,lean=-.08+.012*s(a),sit=1,legs=((12.5,0),(11.5,0)),RH=R+V(0,0,b),LH=L+V(0,0,b),hp=.55+.03*s(a),hy=.12,eyes='shut',flap=-1.0,off=1),{}
    if act=='call': # 第一格低頭看著手機；往後才慢慢拿到耳邊。停在哪一格由遊戲決定
        c=H.ease(k,[0,.25,.8,1],[0,0,1,1]);return dict(z=0,lean=.05-.02*c,RH=V(1.0,-9.6,22.4),LH=V(10.4,1.4,38.5)*(1-c)+V(5.2,6.6,46.6)*c+V(1.5,3.5,0)*c*(1-c)*4,hp=.34-.22*c,hy=.05+.06*c,ear=c),{}
def sprite(who,act,k,yaw,cell=(104,52,82)):
    def build(look='',game=True,**q):
        r,b,z=WHO[who](dict(REST,**q))
        for p in r.L:
            for n in('a','b','ra','k'): p[n]*=z
            if p['type']!=2: p['rb']*=z
        return r,V(0,0,20),[(p*z,f) for p,f in b.eyes]
    a,b=I.build,I.pose;I.build,I.pose=build,lambda act,k:pose(who,act,k)
    try: return I.sprite(act,k,yaw,cell)
    finally: I.build,I.pose=a,b
