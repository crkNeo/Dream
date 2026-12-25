"""Grace：剛升上來的主管。骨架和 Ines 一樣，換成齊下巴的直髮、眼鏡、深藍西裝和識別證，手上掛著一件不是她的綠外套。"""
import math,random,numpy as np,cv2
import hero as H
from hero import V,Rig,ik,hx
import ines as I
SKIN,SK2='e0b592','c08e70';HAIR,HAIR2='26222e','4a4658';SC,SC2='39425e','2c3349';CA,CA2='3d4a72','303a5a';RED,RED2='23202c','3a3546';BLOUSE='eceaf0';GREEN,GREEN2='3f9a62','2f744c'
REST=dict(z=0,lean=.04,tw=0,hp=.12,hy=0,legs=((1.2,0),(-1.0,0)),RH=(6.6,-3.0,25.5),LH=(6.9,2.6,26.6),flap=0,sway=0,eyes='open',mouth=0,sit=0,cup=0)
def build(look='grace',game=False,**pose):
    q=dict(REST,**pose);z=q['z'];r=Rig();cl,sl=math.cos(q['lean']),math.sin(q['lean'])
    def chest(p):
        x,y,h=p;w=min(max((h-26)/9,0),1);a=q['tw']*w;x,y=x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a);return V(x*cl+(h-26)*sl,y,26-x*sl*.6+(h-26)*cl+z),a
    def pelvis(p):
        x,y,h=p;d=max(0,(28-h)/18);return V(x-q['flap']*d+(h-26)*sl*.5*(h>26),y+q['sway']*d,h+z),0
    N0=V(1.7,0,44.3);ch,sh=math.cos(q['hp']),math.sin(q['hp']);hb=1.02 if game else 1.
    def headT(p):
        d=(V(*p)-N0)*hb;x=d[0]*ch+d[2]*sh;zz=-d[0]*sh+d[2]*ch;a=q['hy'];return chest(tuple(N0+V(x*math.cos(a)-d[1]*math.sin(a),x*math.sin(a)+d[1]*math.cos(a),zz)))[0],q['tw']+a
    for s,(fx,fz) in zip((1,-1),q['legs']): # 腿與紅鞋
        hip=V(0,s*2.7,25+z);kn,an=ik(hip,V(fx,s*3.3,4.4+fz),10.8,10.4,(1,s*.1,.5 if q['sit'] else .1));r.cone(1,hip,kn,3.25,2.5,SC,k=.9,mat=4);r.cone(1,kn,an+V(0,0,.4),2.5,2.35,SC,k=1.4,mat=4);r.cyl(35,an+V(0,0,1.4),an+V(0,0,-.4),2.4,2.5,SC2)
        t=min(fz*.09,.6);f=lambda x,y,h:V(fx+x*math.cos(t)+h*math.sin(t),s*3.4+y*s,fz+h*math.cos(t)-x*math.sin(t)+1.5*math.sin(t))
        r.cone(2,f(-1.0,0,2.2),f(1.0,.1,2.4),1.95,2.0,RED,k=1);r.cone(2,f(1.0,.1,2.4),f(3.5,.4,1.9),2.0,1.7,RED2,k=1);r.ell(29,f(1.0,.2,.6),(3.7,2.1,.75),'f1e8da',k=.5)
    r.T=chest;r.cone(3,(0,0,26),(.8,0,38.4),5.0,4.8,BLOUSE,k=2);r.ell(3,(.8,0,38.6),(4.0,6.0,3.0),BLOUSE,k=2);r.ell(3,(3.0,0,35.6),(3.4,4.6,3.0),BLOUSE,k=2)
    r.T=pelvis;r.cone(3,(0,0,28),(.2,0,20.5),5.4,6.2,SC,k=2,mat=4);r.box(3,(0,0,8.5),(40,40,11),.1,SC2,op=1)
    r.T=chest;r.cone(7,(.9,0,41),(1.9,0,45),1.8,1.75,SKIN,k=.6)
    for s in(1,-1): r.cone(20,(1.6,s*2.3,42.2),(5.3,s*.2,38.0),.62,.5,SC2,k=.3) # V 領
    r.ell(7,(4.0,0,40.2),(1.2,1.5,1.9),SKIN,k=.4)
    for s in(1,-1): r.cone(21,(1.2,s*2.8,42.4),(6.2,s*.9,34.4),.32 if game else .22,.3,'4f8fd0')
    r.box(16,(6.6,0,32.6),(.18,1.25,1.7),.1,'fbf3df');
    if not game: r.box(17,(6.8,0,33.3),(.1,.8,.5),.05,'8fb3c4');r.box(17,(6.8,0,32.0),(.1,.85,.12),.03,'8b8378')
    # 合身的西裝外套，下襬到腰
    G=4;r.cone(G,(-.3,0,38.4),(-.6,0,26),6.0,6.5,CA,k=1.0,col2=(0,z,0));r.ell(G,(-.5,0,38.9),(4.6,7.4,3.1),CA,k=2)
    r.T=pelvis;r.cone(G,(-.6,0,28),(-1.0,0,20),6.6,7.2,CA,k=1.0,col2=(0,z,0));r.box(G,(0,0,0),(40,40,20.4),.1,CA2,op=1)
    r.T=chest;r.cone(G,(6.2,0,45),(7.4,0,33),2.9,3.6,CA2,op=1);r.cone(G,(7.4,0,33),(8.4,0,24),3.6,4.6,CA2,op=1);r.cone(G,(0,0,37),(-.3,0,25),5.1,5.9,CA2,op=1)
    r.T=pelvis;r.cone(G,(-.6,0,29),(-1.2,0,12),5.9,7.0,CA2,op=1);r.cone(G,(8.0,0,30),(10,0,14),4.0,6.4,CA2,op=1)
    r.T=chest
    for s in(1,-1): r.cone(18,(3.4,s*3.0,42.2),(5.2,s*4.2,33),.95,.95,CA2,k=.6)
    S0={s:chest((-.3,s*6.3,38.8))[0] for s in(1,-1)};r.T=None
    for s,key in((1,'LH'),(-1,'RH')):
        S,h=S0[s],V(*q[key])+V(0,0,z*.0);el,h=ik(S,h,9.6,9.0,(-1,s*.6,-.3));u=(h-el)/max(np.linalg.norm(h-el),1e-6);c0=el+(h-el)*.70
        r.cone(6,S,el,2.5,2.2,CA,k=.7);r.cone(6,el,c0,2.2,2.0,CA,k=.7);r.ell(6,S,(2.7,2.5,2.5),CA,k=.9);r.cyl(19,c0-u*1.2,c0+u*.4,2.35,2.45,CA2)
        r.cone(25,c0+u*.4,h,1.35,1.2,SKIN,k=.5);r.ell(25,h+u*.8,(1.35,1.25,1.5),SKIN,k=.5)
        if not game:
            for j in range(4): r.cone(25,h+u*1.2+V(.8-.5*j,0,0),h+u*2.5+V(1.0-.58*j,-s*.6,-.1),.45,.38,SKIN,k=.25)
        if s>0: # 摺起來掛在手臂上的綠外套
            m=el*.45+c0*.55;r.cone(36,m+V(0,-1.2,.8),m+V(0,2.0,.8),2.7,2.7,GREEN,k=1);r.box(36,m+V(1.3,.4,-4.6),(1.1,2.9,5.0),.7,GREEN,k=1);r.box(36,m+V(-1.5,.4,-3.6),(1.0,2.8,4.4),.7,GREEN2,k=1);r.box(37,m+V(2.6,.6,-7.6),(.3,1.6,1.2),.2,GREEN2)
        if s<0 and q['cup']: r.cyl(16,h+V(1.2,0,-1.4),h+V(1.2,0,3.2),1.35,1.75,'f3ece0');r.cyl(17,h+V(1.2,0,.2),h+V(1.2,0,2.2),1.6,1.75,'8a5a46');r.cyl(17,h+V(1.2,0,3.1),h+V(1.2,0,3.7),1.95,1.85,'4a3a42')
    # 頭
    r.T=headT;c=V(2.5,0,49.6);p=lambda x,y,zz:tuple(c+V(x,y,zz))
    r.ell(7,p(0,0,.7),(5.0,4.5,5.3),SKIN,k=.8);r.ell(7,p(1.3,0,-3.0),(3.5,3.05,3.6),SKIN,k=2.4);r.ell(7,p(2.6,0,-5.0),(1.7,1.5,1.3),SKIN,k=1.6);r.cone(7,p(4.7,0,.3),p(5.65,0,-1.35),.38,.65,SKIN,k=.7);r.ell(26,p(5.3,0,-1.8),(.45,.55,.22),SK2)
    for s in(1,-1):
        r.ell(7,p(-.6,s*4.65,-.4),(1.05,.65,1.35),SKIN,k=.4)
        if not game:
            if q['eyes']=='open':
                r.ell(9,p(4.35,s*1.95,-.2),(.5,.98,.74),'f3ebe2');r.ell(10,p(4.68,s*1.85,-.22),(.36,.56,.64),'6a4630');r.ell(11,p(4.88,s*1.85,-.22),(.25,.3,.36),'1f1218');r.ell(12,p(5.1,s*1.85+.2,.08),(.1,.15,.15),'ffffff');r.cone(13,p(4.75,s*1.0,.5),p(4.2,s*2.95,.28),.42,.36,SK2,k=.2);r.cone(14,p(5.02,s*1.0,.22),p(4.4,s*3.15,.0),.17,.2,'2a171c')
            else:
                r.ell(13,p(4.3,s*1.95,-.15),(.62,1.05,.78),SKIN,k=.2);r.cone(14,p(5.0,s*1.05,-.55),p(4.35,s*3.1,-.6),.17,.2,'2a171c')
            r.cone(26,p(4.6,s*1.25,-1.4),p(4.1,s*2.8,-1.2),.2,.16,SK2);r.cone(15,p(4.85,s*1.0,2.1+.25*q['mouth']),p(4.1,s*3.2,1.75),.32,.18,HAIR)
    if not game:
        m=q['mouth'];r.cone(14,p(4.85,-1.1,-3.75+.25*m),p(5.1,0,-3.7-.1*m),.2,.22,'8d3f42');r.cone(14,p(5.1,0,-3.7-.1*m),p(4.85,1.1,-3.75+.25*m),.22,.2,'8d3f42');r.ell(26,p(4.85,0,-4.3),(.35,.75,.25),'b5665c')
    # 頭髮：旁分、齊下巴的直髮，髮尾一刀剪齊
    r.ell(8,p(-.8,0,1.4),(5.7,5.4,5.4),HAIR,k=.5);r.box(8,p(5.6,0,-2.0),(2.6,3.7,3.7),.6,HAIR,op=1);r.ell(8,p(-2.4,0,-1.8),(3.9,5.2,4.6),HAIR,k=1)
    for s in(1,-1):
        r.cone(8,p(-1.6,s*4.4,1.0),p(-.8,s*4.9,-4.6),2.3,1.9,HAIR,k=.8);r.cone(8,p(1.4,s*4.4,1.8),p(1.8,s*4.9,-4.4),1.5,1.3,HAIR,k=.6);r.cone(8,p(1.9,s*4.9,1.0),p(2.4,s*5.4,-4.0),.6,.55,HAIR2,k=.3)
    r.cone(8,p(3.4,-1.6,5.0),p(4.7,3.2,2.6),1.3,.9,HAIR,k=.7);r.cone(8,p(3.4,-1.8,5.0),p(4.0,-3.9,2.6),1.1,.8,HAIR2,k=.5)
    for i in range(5): y=-3.6+i*1.8;r.cone(8,p(-5.6,y,.6),p(-5.2,y,-5.4),1.5,1.3,HAIR2 if i==1 else HAIR,k=.6)
    for s in(1,-1): # 細框眼鏡
        for i in range(10): a,b=i*.6283,(i+1)*.6283;g=lambda t:p(5.35-.25*abs(math.cos(t)),s*2.0+1.55*math.cos(t),-.3+1.3*math.sin(t));r.cone(39,g(a),g(b),.24 if game else .16,.24 if game else .16,'d8b45a')
    r.cone(39,p(5.5,-.5,0),p(5.5,.5,0),.2,.2,'d8b45a')
    e=[(headT(p(4.8,s*1.9,-.2))[0],headT(p(5.8,s*2.3,-.2))[0]-headT(p(4.8,s*1.9,-.2))[0]) for s in(1,-1)] if q['eyes']=='open' else []
    return r,V(0,0,20),e
def pose(act,k):
    a=k*2*math.pi;s=math.sin
    if act=='idle': b=.3*s(a);return dict(z=b,lean=.01,RH=(1.2,-8.4,22.6+b*.5),LH=(7.4,4.6,28.4+b),flap=.1*s(a+1),hp=.06+.02*s(a)),{}
    if act=='walk':
        st=8.2*s(a);b=.9*abs(math.cos(a))-.8;return dict(z=b,lean=.07,tw=.12*s(a),legs=((st,max(0,math.cos(a))*3.0),(-st,max(0,-math.cos(a))*3.0)),RH=(1+6.5*s(a),-8.6,23.5+b),LH=(7.4,4.8,28.4+b),flap=.6+.3*s(2*a),sway=.4*s(a),hp=.05),{}
    # 說話時推一下眼鏡
    if act=='talk': b=.3*s(a);u=.5-.5*math.cos(a);return dict(z=b,RH=(5.6+1.6*u,-6.0+2.6*u,30+15.5*u+b),LH=(7.4,4.6,28.4+b),hp=.05+.04*s(a),hy=.05*s(a)),{}
    if act=='sleep': b=.35*s(a);return dict(z=-11.5,lean=-.08+.012*s(a),sit=1,legs=((12.5,0),(11.5,0)),RH=(8.5,-2.2,18+b),LH=(8.8,2.4,18.6+b),hp=.55+.03*s(a),hy=.12,eyes='shut',flap=-1.0),{}
def sprite(act,k,yaw,cell=(104,52,82)):
    a,b=I.build,I.pose;I.build,I.pose=build,pose
    try: return I.sprite(act,k,yaw,cell)
    finally: I.build,I.pose=a,b
