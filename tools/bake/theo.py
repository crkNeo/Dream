"""Theo：照顧爸爸的兒子。骨架和 Paul 一樣，壯一點，圓臉、短捲髮、落腮鬍，穿鐵鏽色工作外套和連帽衫，拿一把黃傘。"""
import math,numpy as np
import hero as H
from hero import V,Rig,ik
import ines as I
SKIN,SK2='96603f','6e4430';HAIR,HAIR2='241c20','3c3236';CO,CO2='a8553a','7a3a30';SH,TIE,TIE2='7f8c94','6a767e','58636c';PA,BO='35415a','4a3a34';CASE,CASE2='f2c53a','b8862a'
REST=dict(z=0,lean=.02,tw=0,hp=.10,hy=0,legs=((1.2,0),(-1.0,0)),RH=(1.8,-10.6,22.4),LH=(5.6,7.6,24.0),flap=0,sway=0,eyes='open',mouth=0,sit=0)
def build(look='theo',game=False,**pose):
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
    r.T=chest;r.cone(3,(.2,0,27),(.8,0,38.4),5.3,5.0,SH,k=2,mat=4);r.ell(3,(1.8,0,31.4),(5.2,6.2,6.0),SH,k=2);r.ell(3,(.8,0,38.6),(4.4,6.8,3.2),SH,k=2)
    r.T=pelvis;r.cone(1,(0,0,27.5),(0,0,23),6.0,5.6,PA,k=1);r.T=chest
    r.cone(7,(.9,0,41),(1.9,0,45),1.9,1.85,SKIN,k=.6);r.ell(20,(-2.6,0,42.6),(3.4,5.0,2.3),SH,k=1)
    for s in(1,-1): r.cone(20,(1.4,s*2.7,43.0),(5.8,s*1.5,39.6),.9,.6,SH,k=.3) # 領子敞著
    for q_ in(1,-1): r.cone(16,(5.6,q_*1.5,40.2),(7.0,q_*1.7,33.6),.36,.36,'d8dce0',k=.2) # 帽繩
    # 工作外套，中間敞開；下襬比 Ines 的短
    G=4;r.cone(G,(-.3,0,38.4),(.2,0,26),7.3,8.4,CO,k=1.0,mat=7,col2=(0,z,0));r.ell(G,(1.2,0,30.5),(7.5,8.5,6.8),CO,k=2);r.ell(G,(-.5,0,39.0),(5.3,8.8,3.4),CO,k=2)
    r.T=pelvis;r.cone(G,(.2,0,28),(-.6,0,19.5),8.4,8.5,CO,k=1.0,mat=7,col2=(0,z,0));r.box(G,(0,0,-2),(40,40,20),.1,CO2,op=1)
    r.T=chest;r.cone(G,(6.6,0,45),(8.6,0,33),2.9,3.7,CO2,op=1);r.cone(G,(8.6,0,33),(10.4,0,22),3.7,5.4,CO2,op=1);r.cone(G,(0,0,37),(.4,0,25),6.4,7.4,CO2,op=1)
    r.T=pelvis;r.cone(G,(.2,0,29),(-.4,0,14),7.4,7.5,CO2,op=1);r.cone(G,(9.6,0,28),(10.4,0,14),5.2,6.6,CO2,op=1)
    r.T=chest
    for s in(1,-1): r.cone(18,(3.6,s*3.2,42.4),(7.2,s*4.0,34),1.05,.95,CO2,k=.6) # 翻領
    r.box(17,(7.3,4.4,35.4),(.3,1.5,1.5),.2,'f2d45c') # 口袋上貼著便條
    S0={s:chest((-.3,s*7.0,39.0))[0] for s in(1,-1)}
    r.T=None
    for s,key in((1,'LH'),(-1,'RH')):
        S,h=S0[s],V(*q[key]);el,h=ik(S,h,9.8,9.2,(-1,s*.6,-.3));u=(h-el)/max(np.linalg.norm(h-el),1e-6);c0=el+(h-el)*.78
        r.cone(6,S,el,3.0,2.7,CO,k=.7,mat=8);r.cone(6,el,c0,2.7,2.4,CO,k=.7,mat=8);r.ell(6,S,(3.1,2.8,2.7),CO,k=.9);r.cyl(19,c0-u*.4,c0+u*.7,2.1,2.1,SH)
        r.cone(25,c0+u*.6,h,1.5,1.35,SKIN,k=.5);r.ell(25,h+u*.8,(1.55,1.45,1.6),SKIN,k=.5)
        if s<0: # 黃傘：站著拿在手上，坐下就靠在腿邊
            t=V(7.5,-9.5,1.2) if q['sit'] else h+V(2.6,-.4,-17.5);g=V(-3.0,-10.5,27) if q['sit'] else h+V(-.8,0,2.6);d=(g-t)/np.linalg.norm(g-t)
            r.cone(36,t+d*2,t+d*14,.75,2.1,CASE,k=.4);r.cone(36,t+d*14,t+d*16.5,2.1,1.0,CASE,k=.3);r.cone(37,t,t+d*3,.4,.5,CASE2);r.cone(38,t+d*16,g,.55,.55,'6a4a34');r.cyl(37,t+d*10.4,t+d*11.4,2.05,2.1,CASE2)
            r.cone(38,g,g+V(-1.8,0,1.2),.6,.6,'6a4a34');r.cone(38,g+V(-1.8,0,1.2),g+V(-2.8,0,-.6),.6,.5,'6a4a34')
    # 頭：圓臉、短捲髮、落腮鬍
    r.T=headT;c=V(2.5,0,49.6);p=lambda x,y,zz:tuple(c+V(x,y,zz))
    r.ell(7,p(0,0,.6),(5.2,5.0,5.4),SKIN,k=.8);r.ell(7,p(1.3,0,-3.0),(3.9,4.1,3.4),SKIN,k=2.4);r.cone(7,p(4.8,0,.3),p(5.7,0,-1.2),.5,.95,SKIN,k=.6)
    r.ell(26,p(1.2,0,-4.6),(4.6,4.5,2.7),HAIR,k=.8) # 鬍子包住下巴，連到耳朵前面
    for s in(1,-1):
        r.cone(26,p(5.2,s*.2,-2.5),p(4.4,s*2.3,-3.5),.5,.6,HAIR,k=.4);r.cone(26,p(1.6,s*4.4,-3.6),p(.6,s*4.7,-.6),.9,.6,HAIR,k=.5)
        r.ell(7,p(-.6,s*5.05,-.4),(1.1,.7,1.4),SKIN,k=.4);r.cone(15,p(5.0,s*.9,1.8),p(4.2,s*3.2,1.7),.5,.32,HAIR)
        if not game and q['eyes']=='open': r.ell(11,p(5.0,s*1.95,-.2),(.3,.4,.45),'140c10')
    r.cone(27,p(5.6,-1.0,-3.7),p(5.6,1.0,-3.7),.32,.32,'8a4c3e')
    r.ell(8,p(-1.0,0,2.3),(5.7,5.5,5.0),HAIR,k=.5);r.box(8,p(5.4,0,-1.2),(2.8,7,5.0),.3,HAIR,op=1);r.ell(8,p(-3.0,0,-1.0),(3.0,4.4,3.6),HAIR,k=1)
    for i in range(22): # 一小撮一小撮的捲髮
        u=i*2.399;w=.25+.75*((i+.5)/22);x,y=5.2*w*math.cos(u)-1.0,5.2*w*math.sin(u);r.ell(8,p(x,y,2.4+4.9*math.sqrt(max(1-w*w,.02))),(1.25,1.25,1.05),HAIR2 if i%3==0 else HAIR,k=.35)
    e=[(headT(p(5.0,s*2.0,-.2))[0],headT(p(6.0,s*2.4,-.2))[0]-headT(p(5.0,s*2.0,-.2))[0]) for s in(1,-1)] if q['eyes']=='open' else []
    return r,V(0,0,20),e
def pose(act,k):
    a=k*2*math.pi;s=math.sin
    if act=='idle': b=.4*s(a);return dict(z=b,RH=(1.8,-10.6,22.4+b*.5),LH=(5.6,7.6,24+b),flap=.2*s(a+1),hp=.10+.03*s(a)),{}
    if act=='walk':
        st=6.6*s(a);b=.9*abs(math.cos(a))-.8;return dict(z=b,lean=.07,tw=.10*s(a),legs=((st,max(0,math.cos(a))*2.6),(-st,max(0,-math.cos(a))*2.6)),RH=(1.6+2.4*s(a),-10.8,22.4+b),LH=(1-5.5*s(a),9.6,23.5+b),flap=1.1+.4*s(2*a),sway=.5*s(a),hp=.06),{}
    # 說話時抓著後頸，不太看人
    if act=='talk': b=.4*s(a);u=.5-.5*math.cos(a);return dict(z=b,RH=(1.8,-10.6,22.4+b*.5),LH=(-1.6+.8*u,6.6,44.5+1.6*u+b),hp=.24+.05*s(a),hy=-.10+.06*s(a)),{}
    if act=='sleep': b=.35*s(a);return dict(z=-11.5,lean=-.10+.012*s(a),sit=1,legs=((12.5,0),(11.5,0)),RH=(9.2,-2.4,18+b),LH=(9.6,2.6,17.2+b),hp=.55+.04*s(a),hy=-.14,eyes='shut',flap=-1.0),{}
def sprite(act,k,yaw,cell=(104,52,82)):
    a,b=I.build,I.pose;I.build,I.pose=build,pose
    try: return I.sprite(act,k,yaw,cell)
    finally: I.build,I.pose=a,b
