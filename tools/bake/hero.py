"""主角：代班掌櫃。可擺姿勢的立體模型，轉成大圖或像素動作圖。"""
import ctypes,numpy as np,math,random,os
from PIL import Image
import cv2
import native
lib=native.load('sdf');cf=ctypes.c_float
DT=np.dtype([('type','i4'),('grp','i4'),('op','i4'),('mat','i4'),('a','f4',3),('b','f4',3),('ra','f4'),('rb','f4'),('k','f4'),('onion','f4'),('col','f4',3),('col2','f4',3)]);assert DT.itemsize==lib.sz()
hx=lambda h:[int(h[i:i+2],16)/255 for i in(0,2,4)]
V=lambda *a:np.array(a,float)
LOOKS={'camel':dict(C='c8995c',C2='b28348',LN='2f6a6c',TIE='a8383c',SH='efe8dc',PA='474a5e',BO='6e4836'),
       'teal':dict(C='4f7f78',C2='41695f',LN='c05c3c',TIE='d8973a',SH='efe8dc',PA='4b4753',BO='744f3d')}
SKIN='eec3a0';HAIR,HAIR2_='4e3a3a','6d5148'
class Rig:
    def __init__(s): s.L=[];s.T=None
    def add(s,t,g,a,b,ra,rb,c,k=0,op=0,on=0,mat=0,col2=(0,0,0),T=None):
        T=T or s.T;yaw=0
        if T: a,yaw=T(a);b=T(b)[0] if t in(0,3) else b
        if t==2: rb+=yaw
        q=np.zeros(1,DT)[0]
        for n,v in zip(DT.names,(t,g,op,mat,a,b,ra,rb,k,on,hx(c) if isinstance(c,str) else c,col2)):q[n]=v
        s.L.append(q)
    def cone(s,g,a,b,ra,rb,c,**k): s.add(0,g,a,b,ra,rb,c,**k)
    def cyl(s,g,a,b,ra,rb,c,**k): s.add(3,g,a,b,ra,rb,c,**k)
    def ell(s,g,a,r,c,**k): s.add(1,g,a,r,0,0,c,**k)
    def box(s,g,a,h,r,c,yaw=0,**k): s.add(2,g,a,h,r,yaw,c,**k)
def ik(a,b,l1,l2,pole):
    """兩節肢體的中間關節。"""
    a,b=np.array(a,float),np.array(b,float);d=b-a;D=np.linalg.norm(d);D2=min(D,(l1+l2)*.999);u=d/max(D,1e-6);x=(l1*l1-l2*l2+D2*D2)/(2*D2);h=math.sqrt(max(l1*l1-x*x,0));p=np.array(pole,float);p=p-u*(p@u);p/=max(np.linalg.norm(p),1e-6);return a+u*x+p*h,a+u*D2
REST=dict(z=0,lean=.05,tw=0,hp=.10,hy=0,legs=((1.6,0),(-1.2,0)),RH=(3.6,-10.0,24.0),LH=(1.6,9.8,22.8),flap=0,sway=0,swing=(0,0,-1),blink=0,pocket=0)
def build(look='camel',game=False,**pose):
    """面向 +x，左手邊是 +y，腳底 z=0，身高約 58。game 為真時把細線加粗，縮小才看得到。"""
    K=LOOKS[look];C,C2,LN,TIE,SH,PA,BO=(K[k] for k in('C','C2','LN','TIE','SH','PA','BO'));q=dict(REST,**pose);z=q['z'];r=Rig()
    cl,sl=math.cos(q['lean']),math.sin(q['lean'])
    def chest(p):
        x,y,h=p;w=min(max((h-26)/9,0),1);a=q['tw']*w;x,y=x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a);return V(x*cl+(h-26)*sl,y,26-x*sl*.6+(h-26)*cl+z),a
    def pelvis(p):
        x,y,h=p;d=max(0,(28-h)/18);return V(x-q['flap']*d+(h-26)*sl*.5*(h>26),y+q['sway']*d,h+z),0
    N0=V(2.2,0,45.5);ch,sh=math.cos(q['hp']),math.sin(q['hp']);hb=1.1 if game else 1.0
    def headT(p):
        d=(V(*p)-N0)*hb;x=d[0]*ch+d[2]*sh;zz=-d[0]*sh+d[2]*ch;a=q['hy'];return chest(tuple(N0+V(x*math.cos(a)-d[1]*math.sin(a),x*math.sin(a)+d[1]*math.cos(a),zz)))[0],q['tw']+a
    # --- 腿與靴子
    for s,(fx,fz) in zip((1,-1),q['legs']):
        hip=V(0,s*2.9,26+z);kn,an=ik(hip,V(fx,s*3.9,4.6+fz),11.0,10.8,(1,s*.1,.1));r.cone(1,hip,kn,3.7,2.95,PA,k=1.2,mat=4);r.cone(1,kn,an+V(0,0,.3),2.95,2.7,PA,k=1.2,mat=4)
        r.cyl(35,an+V(0,0,1.7),an+V(.1,0,-1.0),2.95,3.15,PA) # 褲腳反摺
        t=min(fz*.09,.6);f=lambda x,y,h:V(fx+x*math.cos(t)+h*math.sin(t),s*4+y*s,fz+h*math.cos(t)-x*math.sin(t)+1.5*math.sin(t))
        r.cone(2,f(-1.0,0,2.9),f(.9,.2,2.9),2.05,2.1,BO,k=1);r.cone(2,f(.9,.2,2.7),f(3.2,.55,2.0),2.05,1.55,BO,k=1);r.cone(2,f(3.0,-.25,1.8),f(4.4,.1,1.65),1.35,1.15,BO,k=.8);r.cone(2,f(3.0,1.0,1.8),f(4.3,1.2,1.65),1.35,1.1,BO,k=.8)
        r.ell(29,f(-.6,.1,.7),(1.9,2.0,.8),'2a2027',k=.6);r.ell(29,f(2.6,.55,.65),(3.0,2.15,.72),'2a2027',k=.6)
        if not game:
            for i in range(3): r.cone(37,f(1.3+i*.85,-.75,4.5-i*.42),f(1.5+i*.85,1.1,4.5-i*.42),.2,.2,'d9c7a6')
    # --- 襯衫、領帶、皮帶
    r.T=chest;r.cone(3,(0,0,27),(1,0,39),5.2,5.5,SH,k=2,mat=4);r.ell(3,(.9,0,39.5),(4.5,6.9,3.3),SH,k=2);r.cone(3,(2.6,2.6,27.5),(3.4,2.4,24.6),2.4,1.5,SH,k=1) # 一角沒塞好
    r.cone(7,(1.3,0,42),(2.4,0,46.2),2.15,2.05,SKIN,k=.6)
    for s in(1,-1): r.cone(20,(2.9,s*1.4,43.9),(5.9,s*2.5,41.5),.95,.55,'fffaf1',k=.4);r.cone(20,(2.9,s*1.4,43.9),(-.6,s*2.6,44.6),.95,.9,'fffaf1',k=.4)
    r.cone(21,(5.9,.5,40.9),(6.5,.6,39.2),.95,.75,TIE,k=.3);r.cone(21,(6.5,.6,39.2),(6.6,1.5,30),.72,1.3,TIE,k=.3);r.cone(21,(6.6,1.5,30),(6.4,1.6,28.4),1.3,.35,TIE,k=.3);r.cone(38,(5.4,.2,42.0),(4.2,-1.7,43.6),.42,.42,TIE);r.cone(38,(5.4,.8,42.0),(4.2,2.2,43.6),.42,.42,TIE)
    if not game:
        for h in(38,34.6,31.2): r.ell(39,(6.3-.03*(39-h),-.9,h),(.3,.34,.34),'c9bfae')
    r.T=pelvis
    for i in range(20): a,b=i*.3142,(i+1)*.3142;f=lambda t:(5.15*math.cos(t),5.0*math.sin(t),26.6);r.cone(40-1,f(a),f(b),.8,.8,'5b3b30',k=.1)
    r.box(38,(5.9,-.2,26.6),(.25,1.1,.9),.2,'d9b45e')
    # --- 大衣：上身、下襬、內裡
    G=4;st=max(abs(q['legs'][0][0]-q['legs'][1][0])-3,0)*.16
    r.T=chest;r.cone(G,(.1,0,39.5),(-.4,0,27),6.8,7.4,C,k=1.5,mat=3,col2=(0,z,0));r.ell(G,(-.3,0,40.2),(5.1,8.4,3.4),C,k=2.2)
    r.T=pelvis;r.cone(G,(-.4,0,28),(-1.7,0,12.5),7.4,10.0+st,C,k=2.2,mat=3,col2=(0,z,0));r.box(G,(0,0,-9.6),(40,40,21),.1,LN,op=1)
    r.T=chest;r.cone(G,(.1,0,37),(-.4,0,26),5.7,6.5,LN,op=1);r.cone(G,(7.0,0,46),(8.2,0,33),2.9,2.5,LN,op=1);r.cone(G,(8.2,0,33),(8.9,0,26),2.5,3.4,LN,op=1)
    r.T=pelvis;r.cone(G,(-.4,0,28),(-1.4,0,6),6.45,9.6+st,LN,op=1);r.cone(G,(8.6,0,27),(10,0,20),3.3,4.2,LN,op=1);r.cone(G,(10,0,20),(12.4,0,4),4.2,6.8,LN,op=1);r.cone(G,(-10.6,0,19),(-12.6,0,6),.2,1.5,LN,op=1) # 後開衩
    # 內裡：比外層小一圈的薄殼，只在開口與下襬看得到
    r.cone(5-0+27,(-.4,0,28),(-1.6,0,12.9),6.55,8.95+st,LN,k=1.5);r.cone(32,(-.4,0,28),(-1.5,0,6),6.1,8.75+st,LN,op=1);r.box(32,(0,0,-9.2),(40,40,21.2),.1,LN,op=1);r.cone(32,(8.4,0,30),(9.6,0,20),3.6,4.4,LN,op=1);r.cone(32,(9.6,0,20),(12.0,0,4),4.4,7.0,LN,op=1);r.cone(32,(-10.4,0,19),(-12.4,0,6),.2,1.6,LN,op=1);r.box(32,(0,0,40),(40,40,13),.1,LN,op=1)
    for s in(1,-1): # 口袋
        r.box(30,(5.0,s*6.9,20.6),(.42,2.3,.95),.4,C2,yaw=s*.95);r.box(33,(4.9,s*6.8,18.4),(.2,2.05,1.9),.25,C,yaw=s*.95)
    r.box(30,(-8.3,0,28.2),(.3,3.2,.75),.35,C2)
    for s in(1,-1): r.ell(22,(-8.75,s*2.5,28.2),(.45,.6,.6),'5b4030') # 背後的腰帶
    r.T=chest
    for s in(1,-1): # 大翻領，左右不太對稱
        o=.5 if s>0 else 0;r.cone(18,(5.2,s*3.4,42.5),(7.0,s*(4.1+o*.4),37.6),1.15,1.4,C2,k=.7);r.cone(18,(7.0,s*(4.1+o*.4),37.6),(7.8,s*2.9,31.6),1.4,.45,C2,k=.7)
        r.cone(34,(4.6,s*3.3,43.3+o),(1.2,s*4.6,45.0+o),1.25,1.45,C2,k=.7);r.cone(34,(1.2,s*4.6,45.0+o),(-2.8,s*3.6,45.6+o*.6),1.45,1.6,C2,k=.7);r.cone(34,(4.6,s*3.3,43.3+o),(6.1,s*4.9,40.8),1.2,.6,C2,k=.6)
    r.cone(34,(-2.8,3.6,45.6),(-2.8,-3.6,45.6),1.6,1.6,C2,k=.7)
    for h in(29.6,): r.ell(22,(7.6,-4.7,h),(.6,.85,.85),'5b4030')
    r.T=pelvis
    for h in(24.6,19.8): r.ell(22,(7.6-(24.6-h)*-.13,-5.3-(24.6-h)*.13,h),(.6,.85,.85),'5b4030')
    r.T=chest
    k_=1.25 if game else 1;r.box(16,(6.95,6.35,37.2),(.16,1.3*k_,1.75*k_),.1,'fbf3df',yaw=.72) # 當票
    if not game: r.box(17,(7.07,6.42,38.1),(.12,.95,.16),.03,'b0413c',yaw=.72);r.box(17,(7.07,6.42,37.5),(.12,.95,.09),.03,'8b8378',yaw=.72)
    r.box(30,(6.6,6.1,35.4),(.35,1.6,.34),.3,C2,yaw=.72)
    # --- 手臂
    S0={s:chest((-.1,s*7.0,40.0))[0] for s in(1,-1)};r.T=None;hands={}
    for s,key in((1,'LH'),(-1,'RH')):
        S,h=S0[s],V(*q[key]);el,h=ik(S,h,10.2,9.6,(-1,s*.45,-.2));hands[s]=h;u=(h-el)/max(np.linalg.norm(h-el),1e-6);c0=el+(h-el)*.62
        r.cone(6,S,el,3.35,3.15,C,k=1.5,mat=4);r.cone(6,el,c0,3.15,3.0,C,k=1.5,mat=4);r.ell(6,S+V(0,0,-.2),(3.5,3.3,3.3),C,k=1.4)
        r.cyl(19,el+(h-el)*.36,c0+u*.3,3.4,3.6,LN,k=.2);r.cyl(19,c0-u*.6,c0+u*4,2.75,2.9,LN,op=1) # 反摺袖
        r.cone(24,c0-u*.8,c0+u*1.6,2.25,2.05,SH,k=.3);r.cone(8+17,c0+u*1.2,h,1.55,1.35,SKIN,k=.5)
        g=25;r.ell(g,h+u*.8,(1.5,1.35,1.6),SKIN,k=.5)
        if not(s>0 and q['pocket']):
            for j in range(4): r.cone(g,h+u*1.2+V(.9-.55*j,0,0),h+u*2.6+V(1.1-.62*j,-s*.55,-.1),.5,.42,SKIN,k=.25)
            r.cone(g,h+V(.7,-s*.8,0),h+u*1.7+V(1.3,-s*1.35,0),.5,.42,SKIN,k=.3)
    # --- 頭
    r.T=headT;c=V(3.0,0,51.0);p=lambda x,y,zz:tuple(c+V(x,y,zz))
    r.ell(7,p(0,0,.7),(5.25,4.65,5.6),SKIN,k=.8);r.ell(7,p(1.25,0,-3.1),(3.7,3.25,3.9),SKIN,k=2.4);r.ell(7,p(1.45,0,-4.9),(3.45,2.95,2.7),'cb9b82',k=1.7);r.cone(7,p(3.9,-.7,-5.9),p(3.9,.7,-5.9),1.0,1.0,'cb9b82',k=1.2)
    r.cone(7,p(4.85,0,.4),p(5.95,0,-1.45),.42,.75,SKIN,k=.7);r.ell(26,p(5.55,0,-1.95),(.5,.6,.25),'c98f78')
    for s in(1,-1):
        r.ell(7,p(-.6,s*4.85,-.4),(1.15,.7,1.5),SKIN,k=.4);r.ell(26,p(-.45,s*5.35,-.4),(.55,.25,.8),'d39c82')
        pass
        if not game:
            r.ell(9,p(4.55,s*2.0,-.2),(.5,.95,.72),'f1e9e0');r.ell(10,p(4.88,s*1.9,-.25),(.36,.56,.62),'4a5a60');r.ell(11,p(5.08,s*1.9,-.25),(.25,.3,.36),'1f1a22');r.ell(12,p(5.3,s*1.9+.2,.05),(.1,.15,.15),'ffffff')
            r.cone(13,p(4.92,s*1.1,.42),p(4.4,s*2.95,.18),.46,.40,'dca78c',k=.2);r.cone(14,p(5.18,s*1.15,.12),p(4.62,s*3.05,-.12),.15,.15,'3a2a2c');r.cone(26,p(4.78,s*1.3,-1.28),p(4.3,s*2.8,-1.12),.22,.18,'bd8c8a')
            r.cone(15,p(5.0,s*1.05,2.15),p(4.25,s*3.35,1.75),.36,.22,HAIR)
    if not game: r.cone(14,p(5.0,-1.15,-3.92),p(5.27,-.1,-3.62),.17,.17,'7d4842');r.cone(14,p(5.27,-.1,-3.62),p(5.03,1.0,-3.82),.17,.17,'7d4842');r.ell(26,p(4.95,0,-4.55),(.35,.8,.22),'b07c68')
    # 頭髮：從髮旋往外長的一束一束
    HAIR2=('8a6352' if game else HAIR2_);gs=1.14 if game else 1.0;rn=random.Random(11);r.ell(8,p(-1.0,0,1.6),(5.75,5.5,5.5),HAIR,k=.5);r.box(8,p(5.4,0,-2.0),(2.7,7,4.0),.3,HAIR,op=1);r.ell(8,p(-3.5,0,-1.6),(3.1,4.0,3.8),HAIR,k=1)
    def lock(a,b,w,cc,t=.18): m=(V(*a)+V(*b))/2+V(.2,0,.5);r.cone(8,p(*a),p(*m),w,w*.72,cc,k=.55);r.cone(8,p(*m),p(*b),w*.72,t,cc,k=.35)
    # 瀏海往一邊撥，露出額頭和眉毛
    for a,b,w,cc in(((2.6,-1.2,6.2),(5.6,1.2,4.0),1.5,HAIR),((2.8,-1.6,6.0),(5.7,-1.4,3.4),1.35,HAIR2),((2.2,-2.6,5.6),(4.9,-3.6,3.0),1.45,HAIR),((2.8,-.6,6.4),(5.2,3.0,3.1),1.4,HAIR),((2.0,.6,6.4),(4.2,4.5,1.9),1.4,HAIR2),((3.2,-1.0,6.0),(6.15,.1,2.2),.85,HAIR),((1.4,-3.4,5.0),(3.4,-5.1,1.2),1.35,HAIR),((.6,2.6,5.8),(2.2,5.3,.6),1.4,HAIR)): lock(a,b,w,cc)
    for s in(1,-1): lock((-1.6,s*4.3,3.2),(.1,s*5.15,.6),1.2,HAIR);lock((-3.2,s*3.9,2.2),(-2.9,s*4.7,-2.0),1.35,HAIR2 if s>0 else HAIR)
    for a in range(13): t_=.9+a*.36;x,y=math.cos(t_+.6),math.sin(t_+.6);lock((-1.2+x*2.0,y*2.1,6.0),(-1.5+x*rn.uniform(5.2,6.8)*gs,y*rn.uniform(5.4,6.8)*gs,rn.uniform(2.4,7.6)),1.5,HAIR2 if a%3==1 else HAIR)
    for a,b,w,cc in(((-1.2,.6,6.4),(-3.6,2.2,8.9),1.05,HAIR2),((.2,-1.0,6.4),(2.0,-3.0,8.5),1.0,HAIR),((.8,1.0,6.6),(2.6,2.6,8.2),.95,HAIR)): lock(a,b,w,cc,.12)
    for i_,y in enumerate((-3.4,-1.8,-.2,1.5,3.2)): lock((-5.0,y*.9,-.6),(-5.9+abs(y)*.3,y*1.2+rn.uniform(-.5,.5),-5.2-rn.uniform(0,1.8)),1.45,HAIR2 if i_%2 else HAIR);lock((-5.2,y*.95,2.6),(-6.7+abs(y)*.35,y*1.25,-1.6+rn.uniform(-.6,.6)),1.3,HAIR if i_%2 else HAIR2)
    # --- 提燈，用捲電話線吊著
    r.T=None;h=hands[-1];w=V(*q['swing']);w/=np.linalg.norm(w);e1=np.cross(w,V(0,1,0));e1/=max(np.linalg.norm(e1),1e-6);e2=np.cross(w,e1);B,B2='c39a52','8f6c36';o=h+V(.5,0,-1.2);ln=4.2 if game else 6.4;big=1.22 if game else 1.0
    if game: r.cone(12+28-1-0,o,o+w*ln,.62,.62,'2b2732')
    else:
        P=[o+w*(i*ln/46)+e1*.8*math.cos(i*1.15)+e2*.8*math.sin(i*1.15) for i in range(47)]
        for a,b in zip(P,P[1:]): r.cone(23,a,b,.3,.3,'2b2732')
        P=[h+V(-.4,-.6,-.8)+V(-.9,-.7,-1)*(i*.09)+V(.55*math.cos(i*1.2),.55*math.sin(i*1.2),-.05*i) for i in range(22)]
        for a,b in zip(P,P[1:]): r.cone(23,a,b,.26,.26,'2b2732')
    t=o+w*(ln+.2);L=lambda d,a=0,rr=0:t+w*d*big+(e1*math.cos(a)+e2*math.sin(a))*rr*big
    n=16
    for i in range(n): u=i*2*math.pi/n;r.cone(27,t+w*.5+(e2*math.cos(u)+w*math.sin(u))*.85*big,t+w*.5+(e2*math.cos(u+.4)+w*math.sin(u+.4))*.85*big,.24,.24,B2)
    def ring(d,rr,w,cc):
        for i in range(18): r.cone(27,L(d,i*.349,rr),L(d,(i+1)*.349,rr),w*big,w*big,cc)
    r.cyl(27,L(1.3),L(2.1),.55*big,1.15*big,B);r.cyl(27,L(2.1),L(3.3),1.15*big,2.75*big,B);r.cyl(27,L(3.3),L(3.75),3.05*big,3.05*big,B2);r.cyl(28,L(3.75),L(8.4),2.05*big,2.2*big,'ffd98a');r.cyl(27,L(8.4),L(9.0),3.0*big,3.0*big,B);r.cyl(27,L(9.0),L(10.0),2.7*big,2.2*big,B2)
    for i in range(6 if not game else 4): u=i*(1.0472 if not game else 1.571)+.5;r.cone(27,L(3.5,u,2.65),L(8.6,u,2.65),.24*big,.24*big,B2)
    if not game: ring(6.1,2.68,.17,B2);r.cone(31,L(7.7),L(5.0),1.0,.25,'fffbe6')
    eyes=[(headT(p(5.0,s*1.95,-.25))[0],headT(p(6.0,s*2.35,-.25))[0]-headT(p(5.0,s*1.95,-.25))[0]) for s in(1,-1)]
    return r,L(6.1),eyes
EM=(28,31)
def shoot(r,S,W,H,ox,oy,RT,el):
    A=np.array(r.L,DT);o=np.zeros((H,W,13),'f4');RT=np.array(RT,'f4');lib.render(A.ctypes.data_as(ctypes.c_void_p),len(A),W,H,cf(ox),cf(oy),cf(S),RT.ctypes.data_as(ctypes.POINTER(cf)),cf(el),o.ctypes.data_as(ctypes.POINTER(cf)));return o
def turn(yaw,pitch=0,pivot=(0,0,0),roll=0,shift=(0,0,0),scale=1):
    """整個人的旋轉：先翻滾，再轉向。回傳 9+3 個數。"""
    cy,sy=math.cos(yaw),math.sin(yaw);cp,sp=math.cos(pitch),math.sin(pitch);cr,sr=math.cos(roll),math.sin(roll);Z=np.array([[cy,-sy,0],[sy,cy,0],[0,0,1]]);Y=np.array([[cp,0,sp],[0,1,0],[-sp,0,cp]]);X=np.array([[1,0,0],[0,cr,-sr],[0,sr,cr]]);M=Y@X;c=np.array(pivot,float);R=Z@M;T=Z@(c-M@c+np.array(shift,float));return np.concatenate([R.ravel(),T])
def paint(o,m):
    """大圖用的上色：分階明暗、提燈暖光、背後冷光、粗細不同的墨線。"""
    n=o[...,4:7];p=o[...,10:13];a=o[...,3]>0;g=np.round(o[...,8]).astype(int);alb=o[...,:3]**2.0;st=lambda x,lo,hi:np.clip((x-lo)/(hi-lo),0,1)
    k=V(-.42,.60,.68);k/=np.linalg.norm(k);d=n@k;ao=o[...,9];tone=.40+.36*st(d*(.55+.45*ao),.0,.13)+.24*st(d*ao,.50,.60)
    way=m-p;dist=np.linalg.norm(way,axis=-1);ld=(n*way).sum(-1)/np.maximum(dist,1e-3);warm=(st(ld,-.05,.15)*.7+.3*st(ld,-.5,.6))*np.clip(1-dist/36,0,1)**1.25
    rim=st(n@V(.80,-.45,.38),.55,.70)*st(1-np.abs(n[...,1]),.35,.6);h=k+V(0,.98,.2);h/=np.linalg.norm(h);sp=st((n@h)**40,.35,.55)*((g==27)|(g==2)|(g==38))
    col=alb*(tone[...,None]*V(.90,.93,1.08)*1.08*(.55+.45*ao[...,None])+warm[...,None]*V(1.35,.72,.28)*.95)+rim[...,None]*V(.10,.15,.30)*.75+sp[...,None]*V(.16,.14,.12)
    em=np.isin(g,EM);col=np.where(em[...,None],alb*1.2+.1,col);col=np.clip(col,0,1)**.5
    z=np.where(a,o[...,7],999);ink=np.zeros(a.shape);soft=np.isin(g,(7,8,9,10,11,12,13,14,15,26))
    for dy,dx in((0,1),(1,0),(0,-1),(-1,0),(1,1),(-1,-1),(1,-1),(-1,1)):
        z2=np.roll(z,(dy,dx),(0,1));g2=np.roll(g,(dy,dx),(0,1));n2=np.roll(n,(dy,dx),(0,1));ink=np.maximum(ink,((z2-z>.9)&a)*np.where(soft,.75,.9));ink=np.maximum(ink,((g2!=g)&a&(z2>=z-.05)&(z2<900))*np.where(soft,.30,.6));ink=np.maximum(ink,(a&(g2==g)&((n*n2).sum(-1)<.72))*.35)
    ink=np.where(em,ink*.3,ink);col=col*(1-ink[...,None])+V(.11,.07,.12)*ink[...,None];return np.dstack([col,a.astype(float)])
def picture(H,W,yaw,el,S,ss=3,look='camel',cx=.5,**pose):
    r,m,_=build(look,**pose);RT=turn(yaw);o=shoot(r,S*ss,W*ss,H*ss,W*ss*cx,H*ss*.955,RT,el);R=RT[:9].reshape(3,3);q=paint(o,R@m+RT[9:]);a=q[...,3].astype('uint8');e=cv2.dilate(a,np.ones((3,3),'uint8'),iterations=ss)-a;q[e>0]=(.11,.07,.12,1);q[...,:3]*=q[...,3:];return cv2.resize(q,(W,H),interpolation=cv2.INTER_AREA)
# ------------------------------------------------------------------ 動作
def ease(k,xs,ys):
    """平滑的 np.interp：經過每一個點，不會衝過頭。動作才不會一節一節的。"""
    xs,ys=np.array(xs,float),np.array(ys,float);d=np.diff(ys)/np.diff(xs);m=np.zeros(len(xs));k=min(max(k,xs[0]),xs[-1])
    for i in range(1,len(d)):
        if d[i-1]*d[i]>0: m[i]=2*d[i-1]*d[i]/(d[i-1]+d[i])
    i=min(np.searchsorted(xs,k,'right')-1,len(d)-1);h=xs[i+1]-xs[i];t=(k-xs[i])/h
    return float(ys[i]*(1+2*t)*(1-t)**2+m[i]*h*t*(1-t)**2+ys[i+1]*t*t*(3-2*t)+m[i+1]*h*t*t*(t-1))
def pose(act,k):
    """回傳 (姿勢, 整個人的翻滾 dict)。k 是 0~1。"""
    I=lambda xs,ys:ease(k,xs,ys);a=k*2*math.pi;s=math.sin
    if act=='idle': b=.45*s(a);return dict(z=b,RH=(3.4,-10,24+b),LH=(1.6,9.8,22.8+b),flap=.5*s(a+1),swing=(.05*s(a),.06*math.cos(a),-1),hp=.12+.03*s(a)),{}
    if act=='walk':
        st=9.0*s(a);up=max(0,math.cos(a))*3.6;up2=max(0,-math.cos(a))*3.6;b=1.1*abs(math.cos(a))-.9;return dict(z=b,lean=.13,tw=.16*s(a),legs=((st,up),(-st,up2)),RH=(3.5+3.0*s(a),-10,24.3+b),LH=(1.5-6.5*s(a),9.6,24+abs(s(a))*1.6+b),flap=2.2+1.0*s(2*a),sway=.7*s(a),swing=(-.22*math.cos(a),.05,-1),hp=.06),{}
    if act in('attack_1','attack_2'):
        e=I([0,.3,.42,.62,1],[-1.5,-2.25,.15,1.75,1.45]);d=1 if act=='attack_1' else -1;e*=d;R=I([0,.3,.42,.62,1],[13,14,18.5,17,15]);c=math.cos(e);n=s(e);z=-I([0,.3,.42,.62,1],[.8,2,3.4,2.6,1.4])
        return dict(z=z,lean=I([0,.3,.42,1],[.1,.0,.3,.2]),tw=e*.42,legs=((-5.5,0),(6.5,0)) if d>0 else ((6.5,0),(-5.5,0)),RH=(c*R+1,n*R-2.5,30+z-2.5*c),LH=(-3-2*c,10.5,27+z),flap=I([0,.3,.5,1],[0,-1,3.4,.6]),sway=-d*I([0,.3,.5,1],[0,1,-2.6,0]),swing=(c-n*d*.55*I([0,.42,1],[0,1,.2]),n+c*d*.55*I([0,.42,1],[0,1,.2]),-.35),hp=.05,hy=-e*.18),{}
    if act=='attack_3':
        e=I([0,.3,.42,.6,1],[.9,2.35,.15,-.55,-.4]);z=-I([0,.3,.42,.6,1],[0,-1.5,5,6.5,4]);R=17.5
        return dict(z=z,lean=I([0,.3,.42,.6,1],[.0,-.22,.42,.55,.35]),tw=I([0,.3,.42,1],[0,-.25,.25,.1]),legs=((8,0),(-7,0)),RH=(math.cos(e)*R+1,-4,34+z*.7+s(e)*R),LH=I and (I([0,.3,.42,1],[4,6,8,6]),7.5,27+z),flap=I([0,.3,.5,1],[0,-1.5,4.5,1]),swing=(math.cos(e),0,s(e)-.25),hp=.1),{}
    if act=='dodge': e=-2*math.pi*(k*.92+.04);return dict(z=-11,lean=.85,legs=((3.5,3),(1,3)),RH=(9,-6,12),LH=(10,6,12),flap=1,swing=(.2,.1,-1),hp=.5),dict(pitch=-e,pivot=(1.5,0,17),shift=(0,0,-1+1.5*s(k*3.14)))
    if act=='hurt': u=1-k*.7;return dict(z=-1.5,lean=-.32*u,tw=.2*u,legs=((5,0),(-4,0)),RH=(5,-14,29),LH=(6,12,31),flap=-2.6*u,swing=(.5*u,-.4*u,-1),hp=-.15*u,hy=.3*u),{}
    if act=='throw': # 左手從懷裡往外一撒
        e=I([0,.3,.42,.65,1],[-1.5,-1.75,.1,1.35,1.1]);R=I([0,.3,.42,.65,1],[7,7,17,16,12]);z=-I([0,.3,.42,1],[.5,1.5,2.6,1])
        return dict(z=z,lean=I([0,.3,.42,1],[.05,-.05,.28,.15]),tw=I([0,.3,.42,.65,1],[-.35,-.6,.1,.45,.25]),legs=((6.5,0),(-5,0)),LH=(math.cos(e)*R+1,s(e)*R+4,34+z+I([0,.3,.42,1],[0,2,1,-3])),RH=(-4,-11.5,25+z),flap=I([0,.3,.5,1],[0,-1,3.2,.8]),sway=I([0,.4,1],[0,1.6,0]),swing=(-.35,-.2,-1),hp=.05),{}
    if act=='whisper': # 左手圈在嘴邊，湊過去說悄悄話
        u=I([0,.3,.42,.75,1],[0,.75,1,1,.55]);z=-I([0,.3,.42,1],[.3,1.0,2.2,1.4])
        return dict(z=z,lean=I([0,.3,.42,.75,1],[.0,-.08,.30,.26,.12]),tw=I([0,.3,.42,1],[0,-.25,.12,.05]),legs=((6.5,0),(-5,0)),LH=(5+u*8.5,11-u*5.0,26+z+u*11.5),RH=(-5,-10,24+z),flap=I([0,.3,.42,.7,1],[0,-1,3.0,2.0,.6]),swing=(-.2,-.1,-1),hp=I([0,.42,1],[0,.10,.05])),{}
    if act=='cast': # 舉高提燈再往下一壓，影子從光底下流出去
        u=I([0,.3,.42,.7,1],[.2,1,.35,.1,.0]);z=I([0,.3,.42,1],[0,1.2,-3.2,-1.5])
        return dict(z=z,lean=I([0,.3,.42,1],[.0,-.16,.26,.16]),tw=I([0,.3,.42,1],[0,-.2,.18,.08]),legs=((5,0),(-5,0)),RH=(I([0,.3,.42,1],[6,7,16,12]),-7,30+z+u*24),LH=(I([0,.3,.42,1],[2,4,-3,0]),I([0,.3,.42,1],[11,14,16,12]),28+z+u*9),flap=I([0,.3,.42,.7,1],[0,-1.5,4.2,3.4,1]),swing=(.15,0,-1),hp=I([0,.3,.42,1],[0,-.25,.25,.2])),{}
    if act=='kneel': # 蹲下來，把燈輕輕放在地上
        z=I([0,.6,1],[0,-8.5,-10]);return dict(z=z,lean=I([0,.55,1],[0,.30,.46]),tw=I([0,1],[0,-.14]),legs=((I([0,.6,1],[1,5,5.5]),0),(I([0,.6,1],[-1,-6,-7]),I([0,.6,1],[0,1.5,1]))),RH=(I([0,.55,1],[4,9,12.5]),I([0,1],[-10,-6.5]),I([0,.55,1],[24,19,13])),LH=(I([0,1],[1.6,6.5]),I([0,1],[9.8,5.5]),I([0,1],[22.8,17.5])),flap=I([0,.5,1],[0,1.8,1]),swing=(.05,0,-1),hp=I([0,1],[.1,.42])),{}
    if act=='call': # 手機貼在耳邊，等對方接
        b=.35*s(a);return dict(z=b,lean=.03,LH=(5.6,5.6,45.5+b),RH=(2.5,-10,23.5+b),tw=.04*s(a),flap=.3*s(a+1),swing=(.04*s(a),.05*math.cos(a),-1),hp=.17+.02*s(a),hy=.05*s(a)),{}
    if act=='give': # 把東西遞出去
        u=I([0,.5,1],[0,.8,1]);return dict(z=-.8*u,lean=.03+.13*u,tw=-.16*u,legs=((3.5*u,0),(-3*u,0)),LH=(2+13*u,9.5-5.5*u,23+9*u),RH=(3,-10.5,24-u),flap=I([0,.5,1],[0,1.2,.4]),swing=(-.12*u,.05,-1),hp=.08+.12*u),{}
    if act=='down':
        z=-9*min(k/.45,1);f=max(0,(k-.4)/.6)**1.5;return dict(z=z,lean=.25+.15*min(k/.45,1),legs=((3.5,0),(-3,0)),RH=(8-2*f,-9,14-5*min(k/.45,1)),LH=(7,8,16-5*min(k/.45,1)),flap=1.5,swing=(.1,-.1,-1),hp=.25+.35*k),dict(roll=1.38*f,pivot=(0,0,3),shift=(0,3*f,1.2*f))
def sprite(act,k,yaw,cell=(96,48,76),look='camel',ss=5):
    q,g=pose(act,k);r,m,eyes=build(look,True,**q);RT=turn(yaw,**g);R=RT[:9].reshape(3,3);T=RT[9:];P,ox,oy=cell;o=shoot(r,ss,P*ss,P*ss,ox*ss,oy*ss,RT,math.pi/6)
    B=o.reshape(P,ss,P,ss,13).transpose(0,2,1,3,4).reshape(P,P,ss*ss,13);hit=B[...,3]>0;cov=hit.mean(2);g_=np.round(B[...,8]).astype(int)
    A=np.zeros((P,P,4),'uint8');N=np.zeros((P,P,3),'uint8');D=np.full((P,P),999.);G=np.full((P,P),-1)
    pr={16:2.6,28:1.5,21:1.4,22:1.8,20:1.3,39:.0,38:.7} # 小但重要的東西優先留下
    for y,x in zip(*np.where(cov>.48)):
        h=hit[y,x];gs=g_[y,x][h];u,n=np.unique(gs,return_counts=True);w=n*np.array([pr.get(int(v),1.) for v in u]);gg=u[w.argmax()];s_=B[y,x][h][gs==gg];c=s_[:,:3].mean(0)*(1.0 if gg not in(7,25) else np.array([1.07,1.16,1.24]));nn=s_[:,4:7].mean(0);nn/=max(np.linalg.norm(nn),1e-6);ao=s_[:,9].mean()
        em=gg in EM;sh=.80+.2*nn[2]+.10*(-nn[0]*.6+nn[1]*.5);sh=round(sh*(.72+.28*ao)*10)/10;sh=max(sh,.9) if gg in(7,25) else sh;A[y,x,:3]=np.clip(c*(1 if em else sh)*255,0,255);A[y,x,3]=255;D[y,x]=s_[:,7].mean();G[y,x]=gg
        N[y,x]=0 if em else np.clip(np.array([(nn[0]+nn[1])/2**.5,(nn[1]-nn[0])/2**.5,nn[2]])*.5+.5,.02,1)*255
    A2=A.copy()
    for dy,dx in((0,1),(1,0),(0,-1),(-1,0)):
        d2=np.roll(D,(dy,dx),(0,1));g2=np.roll(G,(dy,dx),(0,1));e=(G>=0)&(g2>=0)&(g2!=G)&(D-d2>1.6)&~np.isin(G,EM+(16,7));A2[e,:3]=A[e,:3]*.66
    A=A2
    for p,f in eyes: # 眼睛：直接點上去，縮小後仍看得到表情
        q3=R@p+T;ff=R@f;ff/=np.linalg.norm(ff);c30=math.cos(math.pi/6)
        if ff@V(0,c30,.5)<.22: continue
        x=ox+int(math.floor(q3[0]));y=oy+int(math.floor(q3[1]*.5-q3[2]*c30))
        if 0<x<P-1 and 0<y<P-2 and A[y,x,3] and G[y,x] in(7,26,8):
            A[y:y+2,x,:3]=(44,30,40)
            if G[y+2,x]==7:A[y+2,x,:3]=(A[y+2,x,:3]*np.array([.86,.74,.80])).astype('uint8')
    a=A[...,3]>0;e=np.zeros_like(a)
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): e|=np.roll(a,(dy,dx),(0,1))
    e&=~a;A[e]=(30,20,44,235);N[e]=(168,168,150);w=R@m+T;return A,N,(w[0],w[1],w[2])
if __name__=='__main__':
    import time,sys;t=time.time();S=np.zeros((900,1500,3))+V(.23,.24,.33)
    for i,yw in enumerate((math.pi/2-.5,math.pi/2+.55,-math.pi/2+.6)):
        q=picture(900,500,yw,.2,13.4,2,hy=(.3,-.25,0)[i]);S[:,i*500:i*500+500]=S[:,i*500:i*500+500]*(1-q[...,3:])+q[...,:3]
    Image.fromarray((np.clip(S,0,1)*255).astype('uint8')).save('/tmp/h.png');print(time.time()-t)
