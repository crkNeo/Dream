"""王「只聽得到腳步聲的東西」：巨大的紅皮鞋、過長的腿、沒有頭的大衣。
同一副骨架加上頭，就是 Theo 夢裡「認不得的人」：穿 Theo 的外套，臉上貼一張空白便條。
再換一套西裝，就是 Grace 夢裡「念名單的人」：手上的名單拖到地上，從哪邊看都是後腦勺。
換成淋濕的雨衣，就是 Paul 夢裡「來退貨的人」：頭是一個被退回來的紙箱，裡面的燈泡還亮著。
執行：python3 boss.py 輸出資料夾 [stranger、roster 或 returns]"""
import math,sys,numpy as np
from pathlib import Path
from PIL import Image
import hero as H
V=H.V
COAT,COAT2,LINING='51447c','443868','8a2f4a'
SHOE,TOE,SOLE,LACE='9a2a36','a83440','241a26','f2e6c8'
PANTS,HAND,VOID='38325a','d3c6da','120c1e'
HIP=60
FACE=False # 有沒有頭
LIST=False # 是不是念名單的人
PARCEL=False # 頭是不是紙箱
def stranger():
    """換成 Theo 的外套，身上貼滿空白的便條。"""
    global COAT,COAT2,LINING,SHOE,TOE,LACE,PANTS,HAND,FACE
    COAT,COAT2,LINING='a8553a','8a4334','7f8c94';SHOE,TOE,LACE='4a3a44','5a4650','f2d45c';PANTS,HAND,FACE='35415a','d8b49a',True
def roster():
    """西裝、白襯衫、名牌。鞋帶換成拖在地上的名單。"""
    global COAT,COAT2,LINING,SHOE,TOE,LACE,PANTS,HAND,LIST
    COAT,COAT2,LINING='46557e','384468','e4e8ee';SHOE,TOE,LACE='262a3c','343a52','eef1f4';PANTS,HAND,LIST='2e3550','e0bc9a',True
def returns():
    """淋濕的深綠雨衣。鞋帶換成拖在地上的封箱膠帶。"""
    global COAT,COAT2,LINING,SHOE,TOE,LACE,PANTS,HAND,PARCEL
    COAT,COAT2,LINING='3f6a5c','31564c','e0b04a';SHOE,TOE,LACE='4a3530','5c443a','e2c98e';PANTS,HAND,PARCEL='3a3446','cfa98c',True
def build(z=0,lean=.10,tw=0,legs=((6,0,0),(-6,0,0)),RH=(8,-25,52),LH=(6,25,52),flap=0,sway=0,glow=0,lace=0,spread=1,claw=0):
    """面向 +x，左手邊是 +y。legs 是（前後, 高度, 鞋尖上翹）。lean 是上身前傾的弧度。"""
    r=H.Rig();cl,sl=math.cos(lean),math.sin(lean);hz=HIP+z
    def chest(p):
        x,y,h=p;w=min(max((h-HIP)/22,0),1);a=tw*w;x,y=x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a);d=h-HIP
        return V(x*cl+d*sl,y,hz-x*sl+d*cl)
    # --- 腿和鞋
    for s,(fx,fz,pt) in zip((1,-1),legs):
        cp,sp=math.cos(pt),math.sin(pt)
        f=lambda x,y,h:V(fx+x*cp-h*sp,s*9.5+y*s,fz+x*sp+h*cp)
        hip=V(0,s*6.5,hz+2);an=f(-3,0,13);kn,an=H.ik(hip,an,31,30,(1,s*.12,.15))
        r.cone(1,hip,kn,8.2,5.8,PANTS,k=2,mat=4);r.cone(1,kn,an,5.8,5.4,PANTS,k=2,mat=4)
        r.cyl(35,an+V(0,0,1),an+V(-.2,0,-4),6.2,7.0,PANTS)
        G=2 if s>0 else 3
        r.cone(G,f(-7,0,7.0),f(0,.2,7.6),6.2,6.4,SHOE,k=3);r.cone(G,f(0,.2,7.2),f(12,.8,5.6),6.3,6.2,SHOE,k=3)
        r.cone(G,f(12,.8,5.4),f(20,1.2,4.8),6.4,5.6,TOE,k=2.2);r.cyl(G,f(-4,0,8),f(-4.6,0,14),6.0,6.6,SHOE,k=2)
        r.ell(15,f(17,-1.6,9.6),(3.4,1.5,1.0),'f3a6a2');r.ell(15,f(-9.6,-2.5,9.5),(1.2,1.6,2.6),'d9777c') # 皮鞋的反光
        r.ell(29 if s>0 else 30,f(-7,0,1.0),(6.6,6.2,1.8),SOLE,k=1);r.ell(29 if s>0 else 30,f(9,.7,.9),(15.5,7.0,1.5),SOLE,k=1)
        for i in range(4): # 鞋帶
            u=2.4+i*3.1;h=13.0-i*1.15;r.cone(37,f(u,-3.6,h-1.1),f(u+1.2,3.9,h-1.1),1.0,1.0,LACE)
        a0=f(2.2,2.6,12.6)
        if s<0: # 散掉的那隻，兩條帶子拖在地上
            for q,(dx,dy) in enumerate(((13,9),(-8,13))):
                P=[a0+V(dx*u*(1+lace*.6),dy*u*s*-1*(1 if q else -.8),-min(max(0,a0[2]-1.0),25)*min(u*1.9,1)+1.5*math.sin(u*9+lace*6)*u*(1-u)) for u in np.linspace(0,1,8)]
                for a,b in zip(P,P[1:]): r.cone(38,a,b,.95,.95,LACE)
        else:
            for q in(1,-1):
                r.cone(38,a0,a0+V(3.6,q*4.6,1.4),.9,1.7,LACE);r.cone(38,a0+V(3.6,q*4.6,1.4),a0+V(1.0,q*5.4,-2.2),1.7,.8,LACE)
    # --- 大衣
    M=dict(mat=3,col2=(0,HIP-34,0))
    r.cone(4,chest((0,0,HIP-4)),chest((0,0,HIP+22)),13.5,14.5,COAT,k=4);r.cone(4,chest((0,0,HIP+22)),chest((-1.5,0,HIP+44)),14.5,15.5,COAT,k=4)
    for s in(1,-1): r.cone(4,chest((-1,s*7,HIP+45)),chest((-1.5,s*15.5,HIP+44)),9.0,8.2,COAT,k=5)
    n=13
    for i in range(n): # 下襬：一條一條，長短不一，邊緣破爛
        a=2*math.pi*(i+.5)/n;ca,sa=math.cos(a),math.sin(a)
        if abs(a if a<math.pi else a-2*math.pi)<.28: continue # 前面開襟
        ln=HIP-20-7*math.sin(i*2.3)-4*math.cos(i*4.1);top=V(ca*9.5,sa*10,hz+1);bx=ca*(16.5+4*spread);by=sa*(17.5+4*spread)
        bot=V(bx-flap*(1.0 if ca<.2 else .45),by+sway,hz-ln);c=COAT if i%2 else COAT2
        r.cone(4,top,(top+bot)/2+V(ca*2,sa*2,0),7.6,6.6,c,k=3.5);r.cone(4,(top+bot)/2+V(ca*2,sa*2,0),bot,6.6,3.0,c,k=3.0)
        r.cone(5,top*.9+V(0,0,hz*.1),bot*.93+V(0,0,(hz-ln)*.07+3),5.0,3.4,LINING,k=2)
    for s in(1,-1): # 翻領和扣子
        r.cone(6,chest((14.2,s*2.4,HIP+18)),chest((12.6,s*7.8,HIP+44)),2.2,3.6,LINING,k=1.5);r.cone(6,chest((12.6,s*7.8,HIP+44)),chest((9.5,s*10,HIP+53)),3.6,3.0,LINING,k=1.5)
    for h in(4,12): r.ell(36,chest((14.6,-3.2,HIP+h)),(1.5,2.0,2.0),'d9b45e')
    n=22
    for i in range(n): # 立起來的領子圍成一圈，裡面什麼都沒有
        a=2*math.pi*(i+.5)/n;ca,sa=math.cos(a),math.sin(a);hh=17-9*max(ca,0)**1.5-2.5*abs(sa)**6
        lo=chest((ca*8.6-1.5,sa*10.4,HIP+47));hi=chest((ca*12.4-3.0,sa*14.6,HIP+49+hh));r.cone(9,lo,hi,3.0,1.7,COAT2,k=2.6)
        if ca<.86: r.cone(16,hi,hi+(hi-lo)*.02,1.75,1.75,LINING,k=.8)
    if glow<.3: r.ell(8,chest((-1.6,0,HIP+58)),(9.8,12.0,3.6),VOID);r.ell(8,chest((3.6,0,HIP+53)),(7.0,8.6,5.0),VOID,k=2)
    if glow>0: # 破綻：領口和胸口亮起來
        r.ell(28,chest((0,0,HIP+58.5)),(8.4*glow+.1,10.2*glow+.1,5.4*glow+.1),'ffc868');r.ell(31,chest((14.6,0,HIP+33)),(2.6*glow+.1,4.6*glow+.1,6.4*glow+.1),'ffe7a8')
    if FACE: # 頭髮和 Theo 一樣亂，臉的地方只有一張便條
        hd=lambda x,y,h:chest((x+1.5,y,HIP+66+h));r.cone(27,chest((0,0,HIP+48)),hd(0,0,-6),5.2,5.0,HAND,k=1);r.ell(27,hd(0,0,0),(8.6,8.2,10),HAND,k=1);r.ell(32,hd(-1.8,0,2.6),(8.8,9.0,9.0),'2f2836',k=1)
        for i in range(9):
            y=-7.6+i*1.9;r.cone(32,hd(-1,y*.8,9.4-abs(y)*.4),hd(6.6-abs(y)*.3,y+(1.6 if i%2 else -.8),6.4-(i%3)*1.3),2.0,.6,'4a3f4e' if i%3==1 else '2f2836',k=.6)
        r.box(33,hd(9.0,0,-2.4),(.7,5.6,6.2),.3,'f6e49a' if glow<=0 else 'ffe7a8');r.box(33,hd(9.3,0,2.6),(.7,5.6,1.2),.2,'e0c060')
        for a,b,h in((14.6,7,12),(13.4,-8,24),(12.8,9,30)): r.box(34,chest((a,b,HIP+h)),(.6,3,3),.2,'f2d45c')
    if LIST: # 梳得很整齊的頭髮包住整顆頭，沒有臉
        hd=lambda x,y,h:chest((x+1.0,y,HIP+65+h));r.cone(27,chest((0,0,HIP+48)),hd(0,0,-7),4.8,4.6,HAND,k=1);r.ell(32,hd(0,0,0),(9.0,8.6,10.4),'2a2736',k=1);r.ell(32,hd(0,0,-6),(8.6,8.8,6.4),'2a2736',k=2)
        for i in range(14):
            a=i*2*math.pi/14;r.cone(32,hd(1.6*math.cos(a),1.6*math.sin(a),10.4),hd(9.1*math.cos(a),8.8*math.sin(a),-7.6),1.5,1.7,'403c54' if i%2 else '2a2736',k=.8)
        for s in(1,-1): r.cone(33,chest((13.4,s*4.4,HIP+42)),chest((15.6,0,HIP+24)),.9,.9,'4f8fd0')
        r.box(34,chest((16.2,0,HIP+19)),(.7,3.4,4.6),.2,'eef1f4');r.box(34,chest((16.8,0,HIP+20.4)),(.5,1.8,1.8),.2,'7f9ab0')
        h=V(*LH);n=9 # 名單從手上一路拖到地上，前面幾行劃掉了
        for i in range(n):
            u=i/(n-1);x=h[0]+7+10*u*u;y=h[1]+2+3*math.sin(u*5+sway*.3);zz=max(h[2]-4-(h[2]+6)*u*1.25,1.2+i*.12);r.box(36,V(x,y,zz),(1.1 if zz>3 else 4.4,5.4,4.4 if zz>3 else .8),.3,'f2f5f8',k=.5)
            if zz>4: r.box(37,V(x+1.4,y,zz),(.5,3.8,.9),.1,'2f6fd0' if i<4 else '4a5270')
    if PARCEL: # 紙箱：蓋子翻開，正面是藍色的退回箭頭，縫裡有兩顆燈泡在看人
        # 整個箱子一起轉，不跟著上身斜，邊才不會錯開
        o=chest((2.0,0,HIP+58))+V(0,0,4);ct,st=math.cos(tw),math.sin(tw);hd=lambda x,y,h:o+V(x*ct-y*st,x*st+y*ct,h);b=lambda x,y,h,q,c,g=33,w=.3: r.box(g,hd(x,y,h),q,w,c,yaw=tw)
        r.cone(27,chest((0,0,HIP+48)),hd(0,0,-9),5.0,5.0,HAND,k=1);n=5
        for i in range(n): b(0,0,-8+i*4,(11,12,2.6),'b48a58' if i%2 else 'ae8454',w=.6)
        for s in(1,-1): r.box(32,hd(0,s*15.6,11.4),(10.4,4.2,.8),.3,'c89c66',yaw=tw)
        r.box(32,hd(-13.6,0,12.0),(3.6,11.4,.8),.3,'c89c66',yaw=tw);b(0,0,9.8,(9.6,10.6,.6),'2a1c1e',g=36)
        b(11.4,0,-7,(.5,12.2,1.3),'e2c98e',g=34);b(11.6,-1,-1.6,(.5,6.0,1.3),'3f78c0',g=37)
        for i in range(4): b(11.6,5.0+i*1.2,-1.6,(.5,.7,4.4-i*1.3),'3f78c0',g=37)
        for s in(1,-1): r.ell(31 if glow>0 else 28,hd(11.4,s*5.2,5.2),(1.2,2.2,1.7),'ffd070')
        if glow>0: r.ell(28,hd(0,0,11),(8*glow+.1,9*glow+.1,4*glow+.1),'ffc868')
    # --- 手臂和手
    for s,h in((-1,RH),(1,LH)):
        S=chest((-1,s*17.5,HIP+42));h=V(*h);el,h=H.ik(S,h,30,31,(-.8,s*.35,-.1));g=10 if s<0 else 11
        r.cone(g,S,el,7.4,6.0,COAT2,k=3,mat=4);r.cone(g,el,h,6.0,6.6,COAT,k=3,mat=4);r.cyl(g+2,h-(h-el)*.06,h+(h-el)*.03,6.9,7.3,LINING)
        d=(h-el);d/=max(np.linalg.norm(d),1e-6);e1=np.cross(d,V(0,0,1));e1=e1/np.linalg.norm(e1) if np.linalg.norm(e1)>.1 else V(0,1,0);e2=np.cross(e1,d);p=h+d*4.6;r.cone(14,h+d*1.5,p,3.2,3.9,HAND,k=1.5)
        for j in range(4):
            u=(j-1.5)*2.2;q1=p+d*(5.4-abs(j-1.4)*.5)+e1*u*(1.3+claw*.5);q2=q1+d*(6.6-claw*2.6)+e1*u*.35-e2*(1.2+claw*4.2);r.cone(14,p+e1*u*.9,q1,1.75,1.35,HAND,k=.7);r.cone(14,q1,q2,1.35,.55,HAND,k=.7)
        q1=p+e1*(-s)*4.6+d*2;r.cone(14,h+d*2.6,q1,1.7,1.4,HAND,k=.7);r.cone(14,q1,q1+d*4.4-e2*1.5,1.4,.6,HAND,k=.7)
    return r
def pose(act,k):
    I=lambda xs,ys:float(np.interp(k,xs,ys));a=k*2*math.pi;s=math.sin;c=math.cos
    if act=='idle': b=1.0*s(a);return dict(z=b-1,lean=.13+.02*s(a),flap=1.5*s(a+1),RH=(9,-24+s(a),43+b),LH=(6,24,44+b),claw=.3)
    if act=='walk':
        st=23*s(a);u1=max(0,c(a))*13;u2=max(0,-c(a))*13;b=-3+2.6*abs(c(a));return dict(z=b,lean=.24,tw=.20*s(a),legs=((st,u1,.30*max(0,c(a))-.10*(s(a)>.4)),(-st,u2,.30*max(0,-c(a))-.10*(s(a)<-.4))),RH=(9+15*s(a),-24,45+b),LH=(7-15*s(a),24,45+b),flap=5+2.5*s(2*a),sway=1.6*s(a),lace=s(a),claw=.4)
    if act=='run':
        st=31*s(a);u1=max(0,c(a))*24;u2=max(0,-c(a))*24;b=-9+5*abs(c(a));return dict(z=b,lean=.66,tw=.26*s(a),legs=((st,u1,.55*max(0,c(a))),(-st,u2,.55*max(0,-c(a)))),RH=(-4+20*s(a),-29,50+b),LH=(-6-20*s(a),29,50+b),flap=15+3*s(2*a),sway=2.5*s(a),lace=1,claw=1)
    if act=='stomp': # 右腳高高抬起，重重踩下
        u=I([0,.5,.58,.64,1],[0,1,1,0,0]);d=I([0,.5,.64,.75,1],[0,-.16,.40,.34,.16]);return dict(z=I([0,.5,.64,.8,1],[-1,3,-9,-7,-2]),lean=d,legs=((-9,0,0),(8+22*min(u*1.4,1)+I([0,.6,.64,1],[0,0,14,10]),50*u,.42*u)),RH=(14-16*u,-32,56+16*u),LH=(12+10*u,30,54+22*u),flap=I([0,.5,.64,1],[0,-3,10,1]),lace=u,claw=.4+.6*u)
    if act=='sweep': # 雙手往外一掃
        e=I([0,.42,.62,1],[0,-1.25,1.35,.7]);R=I([0,.42,.62,1],[16,30,52,34]);z=I([0,.42,.62,1],[-1,-3,-10,-4]);return dict(z=z,lean=I([0,.42,.62,1],[.12,.05,.46,.22]),tw=e*.75,legs=((13,0,0),(-14,0,0)),RH=(c(e-.5)*R,s(e-.5)*R-6,58+z),LH=(c(e+.45)*R,s(e+.45)*R+4,64+z),flap=I([0,.42,.62,1],[0,-2,9,1]),sway=-I([0,.42,.62,1],[0,6,-13,0]),claw=1)
    if act in('trip','down'): # 踩到自己的鞋帶，往前撲倒，跪在地上
        w=k;k=1 if act=='down' else k;I=lambda xs,ys:float(np.interp(k,xs,ys));b=1.0*s(w*2*math.pi) if act=='down' else 0
        return dict(z=I([0,.25,.6,1],[-2,3,-26,-34])+b,lean=I([0,.25,.6,1],[.2,.5,1.12,1.22]),tw=I([0,.25,.6,1],[0,.35,.15,.05]),legs=((I([0,.3,.7,1],[14,18,-14,-20]),I([0,.3,.7,1],[0,3,1,0]),I([0,.3,.7,1],[0,.2,-.35,-.45])),(I([0,.3,.7,1],[-14,-8,-24,-28]),I([0,.3,.7,1],[0,8,2,1]),I([0,.3,.7,1],[0,-.3,-.5,-.55]))),RH=(I([0,.25,.6,1],[10,30,58,60]),-24,I([0,.25,.6,1],[50,66,14,9])),LH=(I([0,.25,.6,1],[8,22,56,57]),25,I([0,.25,.6,1],[50,72,18,9])),flap=I([0,.25,.6,1],[1,-3,8,5]),spread=I([0,1],[1,1.5]),glow=I([0,.45,.8,1],[0,0,.9,1])*(1+.10*s(w*2*math.pi+1) if act=='down' else 1),lace=1,claw=.2)
CELL=(176,88,134)
def frame(act,k,yaw,cell=CELL,ss=4):
    keep=H.build,H.pose,H.turn
    H.pose=lambda *_:({},{});H.build=lambda *_,**__:(build(**pose(act,k)),V(0,0,40),[])
    try: A,N,_=H.sprite(act,k,yaw,cell,ss=ss)
    finally: H.build,H.pose,H.turn=keep
    return A,N
ACTIONS=[('idle',4,True,()),('walk',8,True,()),('run',6,True,()),('stomp',10,False,()),('sweep',9,False,()),('trip',7,False,()),('down',4,True,())]
if __name__=='__main__':
    import bake_figures as B
    B.OUT=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parent.parent.parent/'art'/'figures'
    NAME=sys.argv[2] if len(sys.argv)>2 else 'steps'
    if NAME!='steps': globals()[NAME]()
    B.sheet(NAME,list(CELL),ACTIONS,frame)
    im=np.asarray(Image.open(B.OUT/f'{NAME}.png'))[...,3]>0;C=CELL[0];col=4096//C;bad=set()
    for k in range(sum(a[1] for a in ACTIONS)*8):
        y,x=k//col*C,k%col*C;c=im[y:y+C,x:x+C]
        if c[0].any() or c[-1].any() or c[:,0].any() or c[:,-1].any(): bad.add(k)
    print('碰到邊',sorted(bad))
