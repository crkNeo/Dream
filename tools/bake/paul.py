"""Paul：上門推銷員。骨架和 Ines 一樣，換成胖一點的身形、舊西裝、鬆領帶、梳過去的頭髮和樣品箱。"""
import math,numpy as np
import hero as H
from hero import V,Rig,ik
import ines as I
SKIN,SK2='dba47c','b9805e';HAIR,HAIR2='6a584a','8f7c69';CO,CO2='4a7876','315556';SH,TIE,TIE2='efe3c4','d29a35','a87324';PA,BO='3d3748','4b3228';CASE,CASE2='8a5631','5e3a24'
REST=dict(z=0,lean=.02,tw=0,hp=.10,hy=0,legs=((1.2,0),(-1.0,0)),RH=(1.8,-10.6,22.4),LH=(5.6,7.6,24.0),flap=0,sway=0,eyes='open',mouth=0,sit=0)
def build(look='paul',game=False,**pose):
    q=dict(REST,**pose);z=q['z'];r=Rig();cl,sl=math.cos(q['lean']),math.sin(q['lean'])
    def chest(p):
        x,y,h=p;w=min(max((h-26)/9,0),1);a=q['tw']*w;x,y=x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a);return V(x*cl+(h-26)*sl,y,26-x*sl*.6+(h-26)*cl+z),a
    def pelvis(p):
        x,y,h=p;d=max(0,(28-h)/18);return V(x-q['flap']*d+(h-26)*sl*.5*(h>26),y+q['sway']*d,h+z),0
    N0=V(1.7,0,44.3);ch,sh=math.cos(q['hp']),math.sin(q['hp']);hb=1.06 if game else 1.
    def headT(p):
        d=(V(*p)-N0)*hb;x=d[0]*ch+d[2]*sh;zz=-d[0]*sh+d[2]*ch;a=q['hy'];return chest(tuple(N0+V(x*math.cos(a)-d[1]*math.sin(a),x*math.sin(a)+d[1]*math.cos(a),zz)))[0],q['tw']+a
    for s,(fx,fz) in zip((1,-1),q['legs']): # 寬褲管和舊皮鞋
        hip=V(0,s*3.0,25+z);kn,an=ik(hip,V(fx,s*3.9,4.4+fz),10.8,10.4,(1,s*.1,.5 if q['sit'] else .1));r.cone(1,hip,kn,3.9,3.1,PA,k=.9,mat=4);r.cone(1,kn,an+V(0,0,.2),3.1,2.8,PA,k=1.4,mat=4)
        t=min(fz*.09,.6);f=lambda x,y,h:V(fx+x*math.cos(t)+h*math.sin(t),s*4.0+y*s,fz+h*math.cos(t)-x*math.sin(t)+1.5*math.sin(t))
        r.cone(2,f(-1.0,0,1.9),f(1.0,.1,2.0),1.95,2.0,BO,k=1);r.cone(2,f(1.0,.1,2.0),f(4.0,.4,1.5),2.0,1.5,BO,k=1)
    # 襯衫和肚子
    r.T=chest;r.cone(3,(.2,0,27),(.8,0,38.4),5.9,5.4,SH,k=2,mat=4);r.ell(3,(2.6,0,30.4),(5.6,6.3,6.2),SH,k=2);r.ell(3,(.8,0,38.6),(4.4,6.8,3.2),SH,k=2)
    r.T=pelvis;r.cone(1,(0,0,27.5),(0,0,23),6.0,5.6,PA,k=1);r.T=chest
    r.cone(7,(.9,0,41),(1.9,0,45),2.4,2.3,SKIN,k=.6)
    for s in(1,-1): r.cone(20,(1.4,s*2.7,43.0),(5.8,s*1.5,39.6),.9,.6,SH,k=.3) # 領子敞著
    # 領帶拉鬆，結在胸口上面一點
    r.ell(16,(6.2,.2,38.4),(1.1,1.35,1.2),TIE,k=.2);r.cone(16,(6.9,.3,37.4),(8.2,.6,30.6),.75,1.5,TIE,k=.2);r.cone(16,(8.2,.6,30.6),(7.7,.7,26.4),1.5,.5,TIE2 if not game else TIE,k=.2)
    # 西裝外套，中間敞開；下襬比 Ines 的短
    G=4;r.cone(G,(-.3,0,38.4),(.2,0,26),6.7,7.7,CO,k=1.0,mat=7,col2=(0,z,0));r.ell(G,(1.2,0,30.5),(6.9,7.7,6.8),CO,k=2);r.ell(G,(-.5,0,39.0),(4.9,8.2,3.2),CO,k=2)
    r.T=pelvis;r.cone(G,(.2,0,28),(-.6,0,19.5),7.7,8.0,CO,k=1.0,mat=7,col2=(0,z,0));r.box(G,(0,0,-2),(40,40,20),.1,CO2,op=1)
    r.T=chest;r.cone(G,(6.6,0,45),(8.6,0,33),2.9,3.7,CO2,op=1);r.cone(G,(8.6,0,33),(10.4,0,22),3.7,5.4,CO2,op=1);r.cone(G,(0,0,37),(.4,0,25),5.8,6.7,CO2,op=1)
    r.T=pelvis;r.cone(G,(.2,0,29),(-.4,0,14),6.7,7.0,CO2,op=1);r.cone(G,(9.6,0,28),(10.4,0,14),5.2,6.6,CO2,op=1)
    r.T=chest
    for s in(1,-1): r.cone(18,(3.6,s*3.2,42.4),(7.2,s*4.0,34),1.05,.95,CO2,k=.6) # 翻領
    r.ell(17,(7.5,4.6,36.6),(.4,.8,.8),'f3ead8') # 空白的別針
    S0={s:chest((-.3,s*7.0,39.0))[0] for s in(1,-1)}
    r.cone(28+2,(1.2,-6.4,41.6),(3.2,-8.2,30),.8,.8,CASE,k=.2) if q['sit'] else r.cone(30,(2.6,-5.6,41.8),(4.6,-8.0,28),.85,.85,CASE,k=.2)
    r.T=None
    for s,key in((1,'LH'),(-1,'RH')):
        S,h=S0[s],V(*q[key]);el,h=ik(S,h,9.8,9.2,(-1,s*.6,-.3));u=(h-el)/max(np.linalg.norm(h-el),1e-6);c0=el+(h-el)*.78
        r.cone(6,S,el,3.0,2.7,CO,k=.7,mat=8);r.cone(6,el,c0,2.7,2.4,CO,k=.7,mat=8);r.ell(6,S,(3.1,2.8,2.7),CO,k=.9);r.cyl(19,c0-u*.4,c0+u*.7,2.1,2.1,SH)
        r.cone(25,c0+u*.6,h,1.5,1.35,SKIN,k=.5);r.ell(25,h+u*.8,(1.55,1.45,1.6),SKIN,k=.5)
        if s<0: # 樣品箱：站著提在手上，坐下就放在腳邊
            c=V(5.0,-11.5,5.4) if q['sit'] else h+V(.4,-.6,-6.6)
            r.box(36,tuple(c),(6.2,2.0,4.4),.5,CASE);r.box(37,tuple(c+V(0,0,1.0)),(6.45,2.25,.42),.1,CASE2)
            for e in(1,-1): r.box(38,tuple(c+V(e*3.2,-2.2,1.0)),(.55,.35,.95),.1,'e2c06a')
            r.cyl(37,c+V(-1.8,0,5.2),c+V(1.8,0,5.2),.55,.55,CASE2)
    # 頭：圓臉、雙下巴、高額頭
    r.T=headT;c=V(2.5,0,49.6);p=lambda x,y,zz:tuple(c+V(x,y,zz))
    r.ell(7,p(0,0,.9),(5.1,4.9,5.5),SKIN,k=.8);r.ell(7,p(1.4,0,-2.9),(3.9,4.0,3.5),SKIN,k=2.4);r.ell(7,p(1.6,0,-5.2),(3.1,3.3,1.7),SKIN,k=1.4);r.cone(7,p(4.8,0,.4),p(6.1,0,-1.4),.5,.95,SKIN,k=.6)
    r.cone(26,p(4.9,-1.5,-3.5),p(5.35,0,-3.95),.2,.26,'8d4a42');r.cone(26,p(5.35,0,-3.95),p(4.9,1.5,-3.5),.26,.2,'8d4a42') # 抿著嘴的笑
    for s in(1,-1):
        r.ell(7,p(-.7,s*5.0,-.4),(1.15,.75,1.5),SKIN,k=.4);r.cone(15,p(4.9,s*.9,2.0),p(4.1,s*3.2,1.8),.42,.25,HAIR)
        if not game and q['eyes']=='open': r.ell(11,p(4.9,s*1.85,-.1),(.3,.4,.5),'1f1218')
        # 兩側和後面還有頭髮
        r.ell(8,p(-1.6,s*3.5,1.0),(3.7,2.1,3.3),HAIR,k=.9)
    r.ell(8,p(-3.3,0,.4),(2.9,4.3,4.2),HAIR,k=1)
    for i in range(6): # 頭頂只剩幾束，全部梳向同一邊
        u=i/5;r.cone(8,p(.3-3.6*u,-4.4,3.8),p(.5-3.6*u,-.4,6.45),.8,.7,HAIR2 if i%2 else HAIR,k=.4);r.cone(8,p(.5-3.6*u,-.4,6.45),p(-.4-3.2*u,4.2,3.7),.7,.4,HAIR2 if i%2 else HAIR,k=.4)
    e=[(headT(p(4.9,s*1.9,-.2))[0],headT(p(5.9,s*2.3,-.2))[0]-headT(p(4.9,s*1.9,-.2))[0]) for s in(1,-1)] if q['eyes']=='open' else []
    return r,V(0,0,20),e
def pose(act,k):
    a=k*2*math.pi;s=math.sin
    if act=='idle': b=.4*s(a);return dict(z=b,RH=(1.8,-10.6,22.4+b*.5),LH=(5.6,7.6,24+b),flap=.2*s(a+1),hp=.10+.03*s(a)),{}
    if act=='walk':
        st=6.6*s(a);b=.9*abs(math.cos(a))-.8;return dict(z=b,lean=.07,tw=.10*s(a),legs=((st,max(0,math.cos(a))*2.6),(-st,max(0,-math.cos(a))*2.6)),RH=(1.6+2.4*s(a),-10.8,22.4+b),LH=(1-5.5*s(a),9.6,23.5+b),flap=1.1+.4*s(2*a),sway=.5*s(a),hp=.06),{}
    # 推銷員說話手勢大
    if act=='talk': b=.4*s(a);u=.5-.5*math.cos(a);return dict(z=b,RH=(1.8,-10.6,22.4+b*.5),LH=(9.5+1.5*u,7.5+2.5*u,29+6*u+b),tw=-.06*u,hp=.02+.05*s(a),hy=.08*s(a)),{}
    if act=='sleep': b=.35*s(a);return dict(z=-11.5,lean=-.10+.012*s(a),sit=1,legs=((12.5,0),(11.5,0)),RH=(9.2,-2.4,18+b),LH=(9.6,2.6,17.2+b),hp=.55+.04*s(a),hy=-.14,eyes='shut',flap=-1.0),{}
def sprite(act,k,yaw,cell=(104,52,82)):
    a,b=I.build,I.pose;I.build,I.pose=build,pose
    try: return I.sprite(act,k,yaw,cell)
    finally: I.build,I.pose=a,b
