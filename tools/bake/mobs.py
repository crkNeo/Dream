"""每張地圖自己的怪，和地上可以打開的三樣東西。
每隻有自己的身體；函式收 (動作, 進度 0~1)，回傳 (零件, 整隻的轉動[, 要記進 lamps 的點[, 那個點朝哪]])。模型面向 +x，左手邊是 +y。
執行：python3 mobs.py 輸出資料夾 [名字……]"""
import functools,json,math,sys,cv2,numpy as np
from pathlib import Path
from PIL import Image
import hero as H,late_kings as K
from hero import V,Rig,ik,ease
from late_kings import unit,key,tube,quad,ring
c_,s_=math.cos,math.sin;PI=math.pi
AMBER,HOT='ffb540','fff0c8'
bez=lambda A,B,C,n=5:[(1-u)**2*A+2*u*(1-u)*B+u*u*C for u in np.linspace(0,1,n)]
# ---------------------------------------------------------------- 被追卻跑不動：長了腿的行人號誌
def signal(act,k):
    a=k*2*PI;P1,P2,HS,HS2,FACE='8b96ab','6c778e','d8a23c','b9832c','262536'
    ST=dict(z=0,fl=0,fr=0,hl=0,hr=0,w=5.5,pit=0,nod=.05,rl=0,on=0,sh=0)
    if act=='idle': q=dict(ST,z=.5*s_(a),rl=.03*s_(a),nod=.05+.03*s_(a+1))
    if act=='walk': q=dict(ST,fl=6.5*s_(a),fr=-6.5*s_(a),hl=max(0,c_(a))*4,hr=max(0,-c_(a))*4,z=.9*abs(c_(a)),rl=.15*c_(a),pit=.05,nod=.10)
    if act=='windup': q=key(k,(0,dict(ST)),(.3,dict(z=-4,w=9,nod=.2,on=0)),(.5,dict(z=2,w=9,nod=-.05,on=1)),(1,dict(z=2,w=9,nod=0,on=1)))
    if act=='strike': q=key(k,(0,dict(ST,z=2,w=9,on=2)),(.35,dict(z=4,nod=-.22,on=2)),(.5,dict(on=1)),(1,dict(z=0,nod=.05,on=1,w=7)))
    if act=='stagger': q=key(k,(0,dict(ST,pit=-.30,nod=-.4,rl=.18,fl=5,fr=-4,sh=-3)),(1,dict(pit=-.08,nod=.25,rl=-.05,fl=1,fr=-1,sh=0)))
    r=Rig();z=q['z'];hip=V(0,0,23+z)
    for s,f,h in((1,q['fl'],q['hl']),(-1,q['fr'],q['hr'])): # 兩條鐵管腿，腳尖朝外
        A=hip+V(0,s*3,0);B=V(f,s*q['w'],3+h);kn,B=ik(A,B,11.5,11.5,(.5,s*1.0,.1));r.cone(1,A,kn,2.1,1.9,P1);r.cone(1,kn,B,1.9,1.7,P1);r.ell(2,kn,(2.5,2.5,2.5),P2)
        d=V(c_(.75),s*s_(.75),0);r.cone(3 if s>0 else 4,B+V(0,0,-.6)-d*1.5,B+V(0,0,-1.0)+d*5.5,2.4,2.2,'3c3f55');r.cone(3 if s>0 else 4,B+d*3+V(0,0,-1.8),B+d*6+V(0,0,-1.8),1.2,1.2,'7d86a0')
    r.cyl(5,hip-V(0,0,2.5),hip+V(0,0,2.5),4.4,4.0,P2);r.cyl(1,hip,hip+V(0,0,17),2.3,2.3,P1);r.box(6,hip+V(2.6,0,9),(2.0,2.8,4.2),.6,HS2);r.ell(7,hip+V(5.0,0,9),(1.0,1.7,1.7),'dfe4ec') # 按鈕盒
    n=q['nod'];C=hip+V(0,0,17);p=lambda x,y,h:C+V(x*c_(n)+h*s_(n),y,-x*s_(n)+h*c_(n)) # 燈箱會自己點頭
    def slab(g,x0,x1,y,h0,h1,rad,col,m=5):
        for i in range(m): h=h0+rad+(h1-h0-2*rad)*i/(m-1);r.cone(g,p(x0,-y+rad,h),p(x0,y-rad,h),rad,rad,col,k=1);r.cone(g,p(x1,-y+rad,h),p(x1,y-rad,h),rad,rad,col,k=1)
    slab(8,-3.4,1.2,9.6,1,27.5,3.4,HS)
    for j,h in enumerate((8.3,20.3)): # 兩格燈：下面是走路的人，上面是站著的人
        lit=q['on']>=1.5 or(q['on']>.45 and j==1);col=HOT if q['on']>=1.5 else AMBER
        g=(28 if lit else 9)
        for i in range(5): u=h-3.8+i*2;r.cone(g,p(4.8,-5.6,u),p(4.8,5.6,u),1.5,1.5,col if lit else FACE,k=.8)
        for s in(1,-1): r.cone(10,p(4.6,s*7.6,h+4.8),p(4.8,s*7.6,h-4),.9,.8,HS2)
        r.cone(10,p(4.6,-7.6,h+6),p(4.6,7.6,h+6),1.0,1.0,HS2);r.cone(10,p(6.8,-7.2,h+6.2),p(6.8,7.2,h+6.2),.8,.8,HS2)
        m='3a2333' if lit else '59607a';x=6.2;r.ell(16,p(x,0,h+2.9),(.8,1.2,1.1),m);r.cone(16,p(x,0,h+.8),p(x,0,h-1.0),.9,.8,m)
        for s in(1,-1): r.cone(16,p(x,s*.5,h-1.2),p(x,s*(2.3 if j==0 else .6),h-4),.65,.6,m)
    r.cone(11,p(-1,0,29),p(-1,0,31),2.2,1.6,HS2);w=2*s_(a);T=bez(p(-1,0,31),p(-9,w,33),p(-13,w*1.6,21),5);tube(r,12,T,1.0,.7,'2c2b3e');r.ell(12,T[-1],(1.2,1.2,1.2),'c98a4a') # 頭頂斷掉的電線
    return r,dict(pitch=q['pit'],roll=q['rl'],shift=(q['sh'],0,0))
# ---------------------------------------------------------------- 夜班：空輪床
def gurney(act,k):
    a=k*2*PI;SH,SH2,FR,FR2='e3e9ee','c3d0da','a9b5c8','76829a';MAT='8fb7bd'
    q=dict(roll=0,pit=0,z=0,blow=0,spin=0,pole=.0,bag=.10*s_(a),x=0,lift=0)
    if act=='idle': q.update(pole=.02*s_(a),bag=.12*s_(a+.6))
    if act=='walk': q.update(spin=a,z=.5*abs(s_(2*a)),pole=.05*s_(a),bag=.28*s_(a+.8),blow=.25,roll=.02*s_(2*a))
    if act=='windup': b=ease(k,[0,.45,1],[0,1,1]);q.update(x=-9*b,pit=.20*b,pole=-.20*b+.06*s_(k*31),bag=-.5*b+.2*s_(k*31),spin=-3*b,z=.4*abs(s_(k*31)),blow=-.15*b)
    if act=='strike': q.update(spin=2*a,z=.8*abs(s_(2*a)),pole=-.22+.03*s_(2*a),bag=-.75+.12*s_(2*a),blow=1,pit=.03,roll=.03*s_(a))
    if act=='stagger': b=1-k;q.update(roll=.30*b*c_(k*9),pit=-.10*b,pole=.30*b*c_(k*8),bag=.7*b*c_(k*7),x=-4*b,blow=.1)
    if act=='tilt': q.update(roll=.34+.02*s_(a),pole=.10+.02*s_(a),bag=.35+.18*s_(a),spin=a,lift=1)
    r=Rig();B=20;bl=q['blow'];wv=lambda t,m=0:s_(a*(2 if act=='strike' else 1)+t+m)
    for sx in(1,-1): # 四個小輪子
        for sy in(1,-1):
            c=V(sx*19,sy*9.5,3.6);r.cone(1,V(sx*19,sy*9.5,B-3),c+V(0,0,4),1.3,1.1,FR2);r.cyl(2,c-V(0,1.4,0),c+V(0,1.4,0),3.7,3.7,'33364a');r.cyl(3,c-V(0,1.9,0),c+V(0,1.9,0),1.7,1.7,'c5cedb')
            e=V(c_(q['spin']),0,-s_(q['spin']));r.cone(4,c+e*2.5-V(0,1.9,0),c+e*2.5+V(0,1.9,0),.8,.8,'dfe6ee')
    for sy in(1,-1): r.cone(1,V(-19,sy*9.5,8),V(19,sy*9.5,14),.9,.9,FR2);r.cone(1,V(-24,sy*10,B-1),V(24,sy*10,B-1),1.5,1.5,FR)
    r.box(5,(0,0,B+2),(24,10.5,2.6),1.2,MAT);r.box(6,(0,0,B+4.4),(23,11.2,1.2),1.4,SH) # 床墊和床單
    r.ell(6,(6,0,B+6),(9,6.5,1.8),SH,k=3);r.ell(7,(-17,0,B+7.2),(5.4,8.6,3.2),'f3f6f7') # 有人躺過的皺摺、枕頭
    for sy in(1,-1): # 拖到地上的床單
        n=11
        for i in range(n):
            u=i/(n-1);x=-21+42*u;dr=(14.5+3.0*s_(i*2.1+1))*(.92 if act!='tilt' else 1);T=V(x,sy*12,B+4.4);b=1.5*wv(i*.9);E=V(x-bl*13*(1.2-u*.5),sy*(13.5+1.6*s_(i*1.7)+b*.5+3*abs(bl)),max(B+4.4-dr*(1-.35*max(bl,0))+b*.3,2.2));r.cone(8 if sy>0 else 9,T,E,2.9,2.6,SH if i%2 else SH2,k=2.4)
    for i in range(5): y=-9+i*4.5;L=6+16*max(bl,0);b=2.2*wv(i*1.1);r.cone(10,V(-23,y,B+4.4),V(-24-L*.5,y+b*.3,B+4-6*(1-max(bl,0))+b*.6),3.0,3.0,SH if i%2 else SH2,k=2.4);r.cone(10,V(-24-L*.5,y+b*.3,B+4-6*(1-max(bl,0))+b*.6),V(-24-L,y+b*.6,B+2-14*(1-max(bl,0))+b*1.5+3*max(bl,0)),3.0,2.3,SH if i%2 else SH2,k=2.4)
    r.cone(11,V(24.5,-10,B),V(24.5,-10,B+10),1.2,1.2,FR);r.cone(11,V(24.5,10,B),V(24.5,10,B+10),1.2,1.2,FR);r.cone(11,V(24.5,-10,B+10),V(24.5,10,B+10),1.3,1.3,FR) # 床尾的把手
    t=q['pole'];o=V(-22,-10.5,B);d=V(s_(t),.10*s_(a),c_(t));d/=np.linalg.norm(d);T=o+d*38;r.cone(12,o-V(0,0,8),T,1.15,.95,'cfd7e2') # 點滴架
    r.cone(12,T+V(0,-5,1.5),T,.8,.9,'cfd7e2');r.cone(12,T,T+V(0,5.5,1.5),.9,.8,'cfd7e2');g=q['bag'];h=T+V(0,5.5,1);e=V(s_(g),.1,-c_(g));r.cone(13,h,h+e*3,.7,.9,'cfd7e2');r.cone(14,h+e*4.5,h+e*10,2.5,3.0,'e9f4ee',k=.5);r.cone(15,h+e*8,h+e*11,3.1,2.6,'e8cf84');tube(r,13,bez(h+e*13,h+e*24+V(3,0,0),V(-14,4,B+7),6),.75,.6,'dfeee8')
    return r,dict(roll=q['roll'],pivot=(0,9.5 if q['lift'] else 0,0),pitch=q['pit'],shift=(q['x'],0,q['z']))
# ---------------------------------------------------------------- 敲不完的門：沒人收的包裹
def parcel(act,k):
    a=k*2*PI;C,C2,IN,TP='a98458','95734b','2e1c2c','d8c08c';W,D,HH=12.6,11.8,20
    q=dict(open=.35,z=6,feet=1,x=0,pit=0,roll=0,st=0,tongue=0)
    if act=='shut': q.update(open=0,z=0,feet=0,pit=0,st=0);HH+=.9*(.5-.5*c_(a))
    if act=='idle': q.update(open=.40+.12*s_(a),z=6+.6*s_(a+1))
    if act=='walk': q.update(open=.30+.22*abs(s_(a)),z=6.5+1.8*abs(s_(2*a)),st=1,pit=.08+.05*s_(2*a),roll=.06*s_(a))
    if act=='windup': q=key(k,(0,q),(.35,dict(open=.1,z=4,pit=.12)),(.75,dict(open=1.45,z=5,pit=-.30,x=-5,tongue=1)),(1,dict(open=1.6,z=5,pit=-.36,x=-6)))
    if act=='strike': q=key(k,(0,dict(q,open=1.6,z=8,pit=-.2,x=0,tongue=1)),(.35,dict(open=1.5,z=13,pit=.42,x=9)),(.55,dict(open=0,z=7,pit=.5,x=11,tongue=0)),(1,dict(open=.2,z=5,pit=.1,x=5)))
    if act=='stagger': q=key(k,(0,dict(q,open=1.2,pit=-.5,z=7,x=-5,roll=.2)),(1,dict(open=.5,pit=-.05,z=5,x=0,roll=0)))
    r=Rig();z=q['z'] if q['feet'] else 0
    r.box(1,(0,0,z+HH/2),(W,D,HH/2),.35,C);r.box(1,(0,0,z+HH),(W-1.3,D-1.3,6 if q['open']>.03 else .1),.1,IN,op=1);r.box(2,(0,0,z+HH-7),(W-1.1,D-1.1,.6),.1,IN)
    r.box(3,(W+.1,0,z+HH/2),(.35,1.5,HH/2-.2),.1,TP);r.box(3,(-W-.1,0,z+HH/2),(.35,1.5,HH/2-.2),.1,TP) # 封箱膠帶
    r.box(4,(W+.2,-6.4,z+HH*.62),(.35,3.4,3.0),.2,'f4efe2');r.box(5,(W+.6,-6.9,z+HH*.70),(.25,2.0,.35),.1,'5b5468');r.box(5,(W+.6,-6.4,z+HH*.58),(.25,2.4,.35),.1,'5b5468') # 沒有人簽收的單子
    r.box(6,(1,D+.3,z+10),(6,.3,.6),.1,'3f5f84');r.cone(6,V(-5,D+.4,z+12.4),V(-8.6,D+.4,z+10),.7,.7,'3f5f84');r.cone(6,V(-5,D+.4,z+7.6),V(-8.6,D+.4,z+10),.7,.7,'3f5f84') # 和場上的箱子一樣，畫著退回的箭頭
    o=q['open'];n=8
    # 蓋子：整片往後掀，前緣是撕開的膠帶，像牙齒
    hg=V(-W,0,z+HH);e=V(c_(o),0,s_(o));up=V(-s_(o),0,c_(o));L=2*W+.6
    if o<.03: r.box(7,(0,0,z+HH+.3),(W+.4,D+.4,.7),.3,C2);r.box(3,(0,0,z+HH+.8),(W+.5,1.5,.5),.1,TP)
    else:
        quad(r,7,hg+V(0,-D,0),hg+V(0,D,0),hg+e*L+V(0,D,0),hg+e*L+V(0,-D,0),1.0,C2,12);quad(r,3,hg+V(0,-1.5,0)+up*.6,hg+V(0,1.5,0)+up*.6,hg+e*L+V(0,1.5,0)+up*.6,hg+e*L+V(0,-1.5,0)+up*.6,.8,TP,14)
        for i in range(5): y=-D+1.5+i*(2*D-3)/4;t=hg+e*L+V(0,y,0);r.cone(8,t,t-up*4.8+e*.6,1.9,.35,'fff3d0');
        for i in range(4): y=-D+4+i*(2*D-8)/3;r.cone(8,V(W-.4,y,z+HH-.5),V(W+.6,y,z+HH+3.8),1.8,.35,'fff3d0')
        for s in(1,-1): r.ell(28,V(-W*.1,s*4.4,z+HH-3.2+2.6*min(o,1)),(1.9,1.8,1.9),'ffe9b8')
        if q['tongue']>.1: T=bez(V(-2,0,z+HH-5),V(8,0,z+HH+5),V(W+6*q['tongue'],2*s_(k*9),z+HH-4),6);tube(r,9,T,2.6,1.7,'d9c9a6') # 舌頭是一條包裝紙
    if q['feet']:
        for i,(x,y) in enumerate(((8,9.5),(8,-9.5),(-8,9.5),(-8,-9.5),(0,11),(0,-11))):
            ph=a*2+(i%2)*PI+(i//2)*.9;st=q['st'];f=V(x+3.5*st*s_(ph)+1.5,y*1.12,1.6+2.6*st*max(0,c_(ph)));r.cone(10,V(x,y*.9,z+1),f,2.2,1.6,'5a4038');r.cone(11,f,f+V(3.0,0,-.2),1.7,1.4,'3f2c30')
    return r,dict(pitch=q['pit'],roll=q['roll'],pivot=(0,0,z),shift=(q['x'],0,0))
# ---------------------------------------------------------------- 便條的家：便條紙群
NOTES=('f4de86','f0a9b8','a4cfe6','bfe0a0','fbf3dc')
def paper(r,g,c,e,f,h,col,line=True):
    """一張小便條。e、f 是兩個邊的方向，h 是半邊長。"""
    e=unit(e);f=unit(f-e*(e@f));n=np.cross(e,f)
    for i in range(6): u=(i/5-.5)*2*(h-.8);w=n*(1-(u/h)**2)*h*.18;r.cone(g,c+f*u-e*(h-.8)+w,c+f*u+e*(h-.8)+w,.95,.95,col,k=.8)
    if line: r.cone(20+g%2,c+e*(-h*.5)+f*h*.3+n*1.1,c+e*h*.5+f*h*.3+n*1.1,.55,.55,'6a6078');r.cone(20+g%2,c+e*(-h*.5)-f*h*.2-n*.9,c+e*h*.4-f*h*.2-n*.9,.55,.55,'6a6078')
def slips(act,k):
    a=k*2*PI;r=Rig()
    if act=='cling': # 貼在主角胸口那麼高的一小張，邊角在翹
        for i,(y,z,t) in enumerate(((0,0,.10),(3.4,2.6,-.35))): w=.25*s_(a+i*2);paper(r,1+i,V(8+i*.9,y,27+z),V(w*.6,c_(t),s_(t)),V(.25*s_(a+i),-s_(t),c_(t)),4.2,NOTES[i*2])
        return r,{}
    n=17
    for i in range(n):
        lv=i/(n-1);h=lv*2-1;ph=i*2.4;R=16.5*math.sqrt(max(1-h*h*.8,0));sp=1 if i%3 else 2;C=V(0,0,29+17*h);j=ph+a*sp
        c=C+V(R*c_(j),R*s_(j),2.2*s_(a+i*1.7));sz=4.7+(i%3)*.5
        if act=='walk': c=C*V(1,1,.9)+V(5+R*.8*c_(j)-7*(1-lv)-3*(i%4),R*.75*s_(j),3*s_(a+i*1.7)+2)
        if act=='windup': b=ease(k,[0,.8,1],[0,1,1]);j=ph+a*1.5;R2=R*(1-.62*b);c=V(-6*b,0,29+17*h*(1-.45*b)+4*b)+V(R2*c_(j),R2*s_(j),0)
        if act=='strike': b=ease(k,[0,.45,1],[0,1,.55]);j=ph+a*.5;u=(i/(n-1));c=V(-6+34*b*u-8*b*(1-u),0,31-6*b*u)+V(0,(4+9*(1-u)*b)*c_(j),(5+7*(1-u)*b)*s_(j))
        if act=='stagger': b=ease(k,[0,.4,1],[.2,1,.6]);c=C+V(R*c_(j)*(1+.55*b)-4*b,R*s_(j)*(1+.55*b),0);c[2]=max(4,c[2]*(1-.30*b)+3*s_(i))
        t=a*(1 if i%2 else -1)+i;e=V(-s_(j),c_(j),.4*s_(t));f=V(.5*c_(j)*s_(t),.5*s_(j)*s_(t),1);paper(r,1+i,c,e,f,sz,NOTES[i%5])
    return r,{}
# ---------------------------------------------------------------- 沒有牆的辦公室：影印機
def copier(act,k):
    a=k*2*PI;W,W2,DK,DK2='c9ccd6','a7adbd','4b5168','363b50';LT='dff4ff'
    ST=dict(lid=.10,z=0,fl=0,fr=0,hl=0,hr=0,pit=0,rl=0,scan=-1,pap=.25,x=0,fl2=0)
    if act=='idle': q=dict(ST,lid=.12+.10*max(0,s_(a)),z=.5*s_(a),pap=.25+.10*s_(a))
    if act=='walk': q=dict(ST,fl=5*s_(a),fr=-5*s_(a),hl=max(0,c_(a))*3.5,hr=max(0,-c_(a))*3.5,rl=.11*c_(a),z=.8*abs(c_(a)),lid=.12+.14*abs(s_(a)),pap=.3)
    if act=='windup': q=key(k,(0,ST),(.22,dict(lid=1.05,z=-1,pit=-.10,pap=0)),(1,dict(lid=1.15,pit=-.05)));q['scan']=(k-.22)/.78 if k>=.22 else -1
    if act=='strike': q=key(k,(0,dict(ST,lid=1.15,pit=-.05,pap=0)),(.3,dict(lid=.9,pit=.05,pap=.4)),(.55,dict(lid=0,pit=.16,pap=1.3,x=2)),(1,dict(lid=.10,pit=0,pap=.8,x=0)));q['scan']=9 if k<.4 else -1
    if act=='stagger': q=key(k,(0,dict(ST,lid=.75,pit=-.28,rl=.14,x=-4,pap=.9,fl=4,fr=-3)),(1,dict(lid=.25,pit=.03,rl=-.03,x=0,pap=.5,fl=1,fr=-1)))
    r=Rig();z=15+q['z'];X,Y=10.5,13
    for s,f,h in((1,q['fl'],q['hl']),(-1,q['fr'],q['hr'])): kn,an=ik(V(0,s*6.5,z+1),V(f,s*7,4+h),7,7,(1,s*.4,0));r.cone(1,V(0,s*6.5,z+1),kn,2.8,2.4,DK2);r.cone(1,kn,an,2.4,2.1,DK2);r.cone(2 if s>0 else 3,V(f-1,s*7,2.2+h),V(f+4.5,s*7.4,2.0+h),2.4,2.2,DK)
    r.box(4,(0,0,z+14),(X,Y,14),1.0,W);r.box(5,(0,0,z+5.2),(X+.35,Y+.35,5.2),.8,DK);r.box(6,(X+.6,0,z+7.4),(.5,Y-1.5,.5),.2,W2);r.box(6,(X+.6,0,z+2.8),(.5,Y-1.5,.5),.2,W2) # 紙匣
    r.box(7,(X-.3,1,z+16.5),(1.2,Y-4,2.6),.3,'20222f') # 出紙口，也是嘴
    p=q['pap']
    if p>.03: T=bez(V(X-1,1,z+15.8),V(X+7*p,1,z+16.5+2*p),V(X+11*p,1,z+15-11*p),13);[r.cone(8,t+V(0,-6.5,0),t+V(0,6.5,0),.9,.9,'fbfbf4',k=.6) for t in T];r.cone(9,T[5]+V(.4,-4,1.0),T[5]+V(.4,3,1.0),.55,.55,'7e86a0');r.cone(9,T[9]+V(.9,-4,.6),T[9]+V(.9,1,.6),.55,.55,'7e86a0')
    r.box(10,(X-1,-1,z+24.6),(2.8,Y-1.5,1.4),.5,DK);r.ell(31,(X+1.3,-9.5,z+25.6),(1.0,1.2,.9),'8ff0c0')
    for i in range(3): r.ell(11,(X+1.2,-5+i*3.2,z+25.7),(.8,.9,.8),'e4e8f0')
    r.box(12,(-.8,0,z+28.2),(X-1.6,Y-1.6,.4),.2,'2c3c52')
    sc=q['scan'];o=q['lid'];hg=V(-X+.5,0,z+29.0);e=V(c_(o),0,s_(o));up=V(-s_(o),0,c_(o));L=2*X-1
    quad(r,13,hg-V(0,Y-1.2,0)+up*1.2,hg+V(0,Y-1.2,0)+up*1.2,hg+e*L+V(0,Y-1.2,0)+up*1.2,hg+e*L-V(0,Y-1.2,0)+up*1.2,1.5,W,9);quad(r,14,hg-V(0,Y-3,0)-up*.5,hg+V(0,Y-3,0)-up*.5,hg+e*(L-2)+V(0,Y-3,0)-up*.5,hg+e*(L-2)-V(0,Y-3,0)-up*.5,.8,'eef3f8',11) # 蓋子和裡面的白板
    if sc>=0:
        if sc>=5: r.box(28,(-.8,0,z+29),(X-2,Y-2,.9),.3,LT);quad(r,28,hg-V(0,Y-4,0)-up*1.6,hg+V(0,Y-4,0)-up*1.6,hg+e*(L-3)+V(0,Y-4,0)-up*1.6,hg+e*(L-3)-V(0,Y-4,0)-up*1.6,.8,LT,11)
        else: y=Y-3-(2*Y-6)*sc;r.box(28,(-.8,y,z+29),(X-1.8,2.2,1.0),.3,LT);u=[hg+e*t+V(0,y,0)-up*1.6 for t in(2,L-3)];[r.cone(28,u[0]+V(0,d,0),u[1]+V(0,d,0),.9,.9,LT) for d in(-1.6,0,1.6)]
    r.box(15,(-2,Y+1.6,z+20),(5,1.8,.6),.3,W2);r.box(16,(-2,Y+2.4,z+21),(4.2,2.0,.4),.2,'fbfbf4') # 側邊的出紙盤
    return r,dict(pitch=q['pit'],roll=q['rl'],pivot=(0,0,4),shift=(q['x'],0,0))
# ---------------------------------------------------------------- 末班車：站著的乘客
def rider(act,k):
    a=k*2*PI;C,C2,C3,DK='66758f','55637d','7d8ca6','232233';SK='a9a6bd'
    ST=dict(lean=.05,z=0,fl=1.5,fr=-1.0,hl=0,hr=0,head=.95,rh=V(5,-7,93),lh=V(2.5,8.5,28),sw=0,flap=0,eye=0,x=0,rl=0)
    if act=='idle': q=dict(ST)
    if act=='walk': q=dict(ST,lean=.20,fl=13*s_(a),fr=-13*s_(a),hl=max(0,c_(a))*5,hr=max(0,-c_(a))*5,z=-1.5+1.4*abs(c_(a)),rh=V(10,-7,92),lh=V(-7-3*s_(a),9,31),sw=-.35+.12*s_(2*a),flap=5)
    if act=='windup': q=key(k,(0,ST),(.4,dict(head=.35,eye=0,rh=V(2,-7,95),lh=V(8,8,44))),(1,dict(head=-.12,eye=1,lean=-.10,rh=V(-7,-8,93),lh=V(-3,11,88),sw=.3,z=1.5)))
    if act=='strike': q=key(k,(0,dict(ST,head=-.1,eye=1,lean=-.10,rh=V(-7,-8,93),lh=V(-3,11,88),sw=.3,z=1.5)),(.4,dict(lean=.55,head=.1,rh=V(33,-6,34),lh=V(34,6,32),sw=1.0,z=-5,fl=11,fr=-9,flap=4,x=4)),(1,dict(lean=.42,head=.5,rh=V(28,-7,28),lh=V(28,7,27),sw=.1,z=-4,eye=1)))
    if act=='stagger': q=key(k,(0,dict(ST,lean=-.34,head=-.5,rh=V(6,-10,92),lh=V(-14,16,48),rl=.10,fl=7,x=-5,flap=-4)),(1,dict(lean=.08,head=.6,rh=V(5,-7,93),lh=V(2,9,30),rl=0,fl=2,x=0,flap=0)))
    r=Rig();z=q['z'];L=q['lean'];ch=lambda x,y,h:V(x*c_(L)+(h-34)*s_(L),y,34-x*s_(L)+(h-34)*c_(L)+z)
    for s,f,h in((1,q['fl'],q['hl']),(-1,q['fr'],q['hr'])): kn,an=ik(V(0,s*2.4,35+z),V(f,s*2.7,4+h),16.5,16,(1,s*.05,.1));r.cone(1 if s>0 else 2,V(0,s*2.4,35+z),kn,2.7,2.2,'3c3f56');r.cone(1 if s>0 else 2,kn,an,2.2,1.9,'3c3f56');r.cone(3 if s>0 else 4,V(f-1,s*2.8,1.9+h),V(f+4,s*3.0,1.7+h),2.0,1.7,'2a2634')
    r.cone(5,ch(-.2,0,68),ch(0,0,46),4.6,4.7,C,k=1);r.ell(5,ch(-.4,0,68.5),(3.8,6.6,3.0),C,k=2);fl=q['flap'] # 又長又窄的大衣
    r.cone(5,ch(0,0,46),V(-fl*.5,0,24+z),4.7,5.6,C,k=2,mat=3);r.cone(5,V(-fl*.5,0,24+z),V(-fl,0,17+z),5.6,6.0,C2,k=1.5,mat=3)
    for h in(62,54,46): r.ell(16,ch(5.0,0,h),(.7,.8,.8),'cfd6e2')
    for s in(1,-1): r.cone(6,ch(2.2,s*2.4,70.5),ch(4.7,s*1.2,63),1.2,.9,C3)
    n=q['head'];N=ch(.8,0,71);hd=lambda x,y,h:N+V(x*c_(n+L)+h*s_(n+L),y,-x*s_(n+L)+h*c_(n+L)) # 頭一直低著
    r.cone(7,N,hd(.5,0,4),1.7,1.6,SK);r.ell(8,hd(.8,0,8.0),(4.3,3.7,5.2),SK);r.ell(9,hd(-.7,0,9.8),(4.7,4.2,4.6),DK);r.cone(9,hd(-3.0,0,8),hd(-3.4,0,3),3.0,2.2,DK,k=1);r.ell(10,hd(4.0,0,7.0),(1.4,3.1,3.0),'1d1a2a')
    if q['eye']>.5:
        for s in(1,-1): r.ell(28,hd(5.0,s*1.6,7.6),(1.0,.95,1.0),'fff4da')
    hs={}
    for s,k_ in((1,'lh'),(-1,'rh')):
        S=ch(0,s*6.2,67.5);el,hh=ik(S,q[k_]+V(0,0,z),18,17.5,(-.3,s*1.0,-.25));hs[s]=hh;g=11 if s>0 else 12;r.cone(g,S,el,2.5,2.0,C2);r.cone(g,el,hh,2.0,1.7,C2);u=unit(hh-el);r.cone(13 if s>0 else 14,hh,hh+u*3.4,1.5,1.3,SK)
        if act in('windup','strike') and s>0 or act=='strike':
            for j in(-1,0,1): r.cone(13 if s>0 else 14,hh+u*3,hh+u*8+V(0,j*2.0,0),.95,.5,SK)
    # 從車上拆下來的吊環，帶子斷在半空
    w=q['sw'];g=hs[-1]+unit(V(s_(w),0,c_(w)))*2.2;u=unit(V(s_(w),0,c_(w)));e=V(0,1,0);A,B,T=g-e*4.8,g+e*4.8,g+u*8.6
    r.cone(38,A,B,1.05,1.05,'f0e6c8');r.cone(38,A,T,1.05,1.05,'f0e6c8');r.cone(38,B,T,1.05,1.05,'f0e6c8');r.cone(15,T,T+u*9+V(1.6*s_(w*2),.6,0),1.6,1.6,'c98f4e');r.cone(15,T+u*9+V(1.6*s_(w*2),.6,0),T+u*10.5+V(1.6*s_(w*2),2.2,0),1.4,.7,'c98f4e')
    return r,dict(roll=q['rl'],shift=(q['x'],0,0))
# ---------------------------------------------------------------- 花店：花苞
def bud(act,k):
    a=k*2*PI;PU,PU2,PU3='7d5bb8','9474d2','c4a8f2';GR,GR2='5d8a58','466f4a';POT,POT2='b9724e','9a5a40'
    if act=='walk': act='idle'
    q=dict(o=.0,bend=.06*s_(a),bz=0,sq=1+.025*s_(a),cur=0)
    if act=='windup': q=key(k,(0,dict(o=0,bend=0,bz=0,sq=1,cur=0)),(.35,dict(o=-.06,bz=-4,sq=.93,bend=0)),(.7,dict(o=.34,bz=-1,sq=1.02)),(1,dict(o=.46,bz=0,sq=1.0)))
    if act=='strike': q=key(k,(0,dict(o=.46,bend=0,bz=0,sq=1,cur=0)),(.3,dict(o=1.05,bz=3)),(.6,dict(o=1.0,bz=1)),(1,dict(o=.55,bz=0)))
    if act=='stagger': q=key(k,(0,dict(o=.12,bend=-.55,bz=-3,sq=.95,cur=1)),(1,dict(o=.02,bend=.12,bz=0,sq=1,cur=0)))
    r=Rig();r.cyl(1,V(0,0,1.5),V(0,0,13),8.2,11.2,POT);r.cyl(2,V(0,0,12.6),V(0,0,16.6),12.4,12.8,POT2);r.cyl(3,V(0,0,14),V(0,0,17.0),10.6,10.6,'3b2a2c')
    for i in range(6): # 根從盆裡爬出來，抓著地
        t=i*PI/3+.35+(i%2)*.25;w=1.2*s_(a+i*1.3);d=V(c_(t),s_(t),0);n_=V(-s_(t),c_(t),0);R=19+4*((i*5)%3)/2;P=bez(V(0,0,17)+d*8,V(0,0,20)+d*18+n_*w,d*(13.5)+V(0,0,3)+n_*w,4)+bez(d*13.5+V(0,0,2.6)+n_*w,d*(R-3)+V(0,0,4.6)+n_*2*(1 if i%2 else -1),d*R+V(0,0,1.0)+n_*(3+w)*(1 if i%2 else -1),4)[1:];tube(r,4+i%2,P,2.1,.8,'8a6a4c' if i%2 else '765840',k=.8)
    be=q['bend'];S=bez(V(0,0,16),V(-5*be,0,25),V(14*be,0,33+q['bz']),5);tube(r,6,S,3.6,4.0,GR,k=1);B=S[-1];ax=unit(V(s_(be*1.6),0,c_(be*1.6)));ex=unit(V(c_(be*1.6),0,-s_(be*1.6)));ey=V(0,1,0);sq=q['sq']
    f=lambda rr,t,h:B+(ex*c_(t)+ey*s_(t))*rr/sq+ax*h*sq
    for i in range(2): t=PI/2+i*PI+.5;L=bez(S[1],S[1]+V(9*c_(t),9*s_(t),6),S[1]+V(17*c_(t),17*s_(t),-1+s_(a+i)),5);[r.cone(7,L[j],L[j+1],(1.0,3.2,3.4,2.0)[j],(3.2,3.4,2.0,.5)[j],GR2,k=1) for j in range(4)]
    o=q['o'];op=max(o,0)
    if op>.2: # 打開才看得到的花心
        r.ell(9,f(0,0,8),(6.5,6.5,5),'5a3a86')
        for i in range(7): t=i*.9;r.cone(9,f(1.5,t,9),f(3.4+2*op,t,17+3*(i%2)),.9,.8,PU3);r.ell(28,f(3.6+2*op,t,18+3*(i%2)),(1.5,1.5,1.5),'ffe39a')
    for ringi,(m,R0,H0,off) in enumerate(((6,13.4,43,0),(6,11.4,47,PI/6))): # 外圈六片對著六個方向，內圈墊在縫裡
        for i in range(m):
            t=off+i*2*PI/m;ob=op*(1.0 if ringi==0 else .72);pr=[]
            for u in np.linspace(0,1,7):
                rc=R0*math.sin(PI*min(u*.93+.05,1))**.8*(1-.10*ringi);hc=H0*u # 閉合：蛋形，尖端收在一起
                th=.30+1.35*u*ob+.25*ob;ro=5+H0*.92*u*s_(min(th,1.75));ho=H0*.92*u*c_(min(th,1.75))+7*u*(1-u)
                tw=t+.35*u*(1-op);b=min(ob,1);pr.append(f(rc*(1-b)+ro*b,tw,hc*(1-b)+ho*b))
            wd=(3.4,5.6,6.8,6.8,5.6,3.7,1.2);g=(10+i%3) if ringi==0 else 13+i%3
            for j in range(6): r.cone(g,pr[j],pr[j+1],wd[j]*.80,wd[j+1]*.80,((PU,PU,PU,PU2,PU2,PU3) if (i+ringi)%2 else ('6b4ba6','6b4ba6',PU,PU,PU2,PU2))[j],k=1.6)
    for i in range(5): t=i*1.257+.3;r.cone(18,f(3.5,t,-1.5),f(10.5+3*op,t,8-5*op),2.6,.9,GR2,k=.8) # 花萼
    return r,{}
# ---------------------------------------------------------------- 彩券行：開獎球。肚子上的數字由程式畫在 lamps 那一點
def ball(act,k):
    a=k*2*PI;BO,BO2,W='e59a3c','c97c2c','fbf6e6';RR=14.5
    q=dict(z=0,sx=1,sz=1,pit=0,x=0,fl=0,fr=0,hl=0,hr=0,roll=0,em=0,feet=1)
    if act=='idle': q.update(sz=1+.03*s_(a),sx=1-.02*s_(a),pit=-.08,roll=.05*s_(a))
    if act=='walk': q.update(pit=a,z=2.2*abs(s_(a)),feet=2)
    if act=='windup': b=ease(k,[0,.5,1],[0,1,1]);q.update(sz=1-.16*b,sx=1+.12*b,pit=-.30*b,x=-3*b,roll=.05*s_(k*40)*b)
    if act=='strike': q=key(k,(0,dict(q,sz=.84,sx=1.12,pit=-.3)),(.35,dict(sz=1.12,sx=.94,pit=.30,x=8,z=8)),(.7,dict(sz=.92,sx=1.06,pit=.10,x=6,z=0)),(1,dict(sz=1,sx=1,pit=-.05,x=0)))
    if act=='stagger': q=key(k,(0,dict(q,pit=-.85,x=-5,z=3,roll=.25,fl=3,fr=-2)),(1,dict(pit=-.05,x=0,z=0,roll=-.05,fl=0,fr=0)))
    if act=='blink': b=.5+.5*s_(2*a);q.update(sz=1.05+.07*b,sx=1.05+.07*b,pit=-.10,roll=.07*s_(3*a),em=1 if s_(2*a)>0 else 0)
    r=Rig();sx,sz=q['sx'],q['sz'];C=V(0,0,4.2+RR*sz);p=lambda x,y,h:C+V(x*sx,y*sx,h*sz)
    r.ell(28 if q['em'] else 1,C,(RR*sx,RR*sx,RR*sz),HOT if q['em'] else BO)
    for i in range(20): t,u=i*PI/10,(i+1)*PI/10;RS=RR*.99;r.cone(28 if q['em'] else 2,p(-RS*.42,RS*.907*c_(t),RS*.907*s_(t)),p(-RS*.42,RS*.907*c_(u),RS*.907*s_(u)),1.5,1.5,AMBER if q['em'] else W) # 後面一圈白條
    hh=RR*.60 # 白面：球面上的一塊圓
    r.ell(3,p(RR*.52,0,0),(RR*.52*sx,hh*1.16*sx,hh*1.16*sz),W);ring(r,4,p(RR*.76,0,0),V(0,sx,0),V(0,0,sz),RR*.665,.95,BO2,18)
    for s,f in((1,q['fl']),(-1,q['fr'])):
        if q['feet']==2: A=p(-2,s*6,-RR*.94);r.cone(5,A,A+V(3.5,s*.6,-1.8),2.6,2.2,'4a3a52')
        else: r.cone(5,V(-1,s*6,4.6),V(f-.5,s*6.2,2.4),2.4,2.4,'5b4660');r.cone(5,V(f-.5,s*6.2,2.2),V(f+4,s*6.8,2.0),2.4,2.0,'4a3a52')
    L=p(RR*1.02,0,0);return r,dict(pitch=q['pit'],roll=q['roll'],pivot=tuple(C),shift=(q['x'],0,q['z'])),L,V(1,0,0)
# ---------------------------------------------------------------- 電線桿：抓著斷電線的大黑鳥
def bird(act,k):
    a=k*2*PI;B1,B2,B3='4b5178','3a3f5e','7680ac';BK,LG='d0a24e','b08a4a'
    q=dict(z=0,pit=.0,w=0,up=0,hd=0,hx=0,bk=0,x=0,roll=0,fl=0,hl=0,ruf=0,wire=0)
    if act=='idle': q.update(z=.4*s_(a),hd=.10*s_(a),hx=.35*(1 if .45<k<.85 else 0),wire=.6*s_(a))
    if act=='walk': j=abs(s_(a));q.update(z=7*j,w=.25+.40*j,up=.5*s_(2*a),pit=.14-.1*j,wire=2*s_(a),fl=2*s_(a))
    if act=='windup': b=ease(k,[0,.5,1],[0,1,1]);q.update(w=b,up=.75*b+.06*s_(k*40)*b,pit=-.20*b,hd=-.25*b,bk=.7*b,z=1.5*b,ruf=b)
    if act=='strike': q=key(k,(0,dict(q,w=1,up=.75,pit=-.2,hd=-.25,bk=.7,z=1)),(.4,dict(w=1,up=-.45,pit=.35,hd=.25,bk=1,x=4,z=3)),(1,dict(w=.3,up=-.1,pit=.05,hd=0,bk=.1,x=0,z=0)))
    if act=='stagger': q=key(k,(0,dict(q,w=.75,up=.25,pit=-.42,hd=-.4,roll=.25,x=-5,z=4,bk=.8)),(1,dict(w=.12,up=0,pit=.05,hd=.2,roll=-.05,x=0,z=0,bk=0)))
    if act=='fall': q=key(k,(0,dict(q,w=.8,up=.9,pit=-.7,z=26,bk=.6)),(.45,dict(w=1,up=.5,pit=-1.50,z=4,x=-2)),(.6,dict(up=.05,z=7,w=1)),(.8,dict(up=.12,z=0,pit=-1.53,bk=.3)),(1,dict(up=.10,w=.95)))
    down=act=='fall';r=Rig();z=13;bp=lambda x,y,h:V(x,y,z+h)
    r.cone(1,bp(-6,0,5),bp(5,0,15),7.2,7.6,B1,k=2);r.ell(1,bp(4.5,0,12),(7.8,7.4,8.4),B1,k=2);r.ell(2,bp(7.5,0,8.5),(5.6,5.8,6.4),B3,k=1) # 身體和蓬起來的胸口
    for i in range(3): r.cone(3,bp(-9,(i-1)*2.4,4),bp(-23,(i-1)*4.4,-1.5-abs(i-1)),3.0,2.1,B2,k=1) # 尾羽
    h,hx=q['hd'],q['hx'];N=bp(7.5,0,18);f=lambda x,y,u:N+V((x*c_(hx)-y*s_(hx))*c_(h)+u*s_(h),x*s_(hx)+y*c_(hx),-(x*c_(hx)-y*s_(hx))*s_(h)+u*c_(h))
    r.cone(1,bp(5,0,15),N,6.6,5.6,B1,k=2);r.ell(4,f(1.5,0,5),(6.4,5.6,5.6),B1);bk=q['bk']
    r.cone(5,f(6,0,5.4),f(16.5,0,3.8+1.6*bk),2.5,.7,BK);r.cone(6,f(6,0,3.6-.4*bk),f(13.5,0,2.4-4.0*bk),1.8,.6,'a87c38')
    for i in range(3): r.cone(7,f(-2-i,(i-1)*1.6,9),f(-6-i*1.5,(i-1)*3.2,12.5+3*q['ruf']),1.6,.5,B3) # 頭頂翹起來的羽毛
    for s in(1,-1): r.ell(28,f(4.6,s*4.4,6.6),(1.5,1.3,1.5),'f4f0dc')
    for s in(1,-1): # 翅膀：收起來貼著身體，張開是一大片
        w=q['w'];u=q['up'];S=bp(3,s*6.4,15);e1=V(-.15,s*c_(u*1.1),s_(u*1.1));A0=bp(-7,s*7.6,9);T0=bp(-17,s*5.0,3);E1=S+e1*17+V(2,0,3);T1=E1+V(-6,s*c_(u*.6)*18,s_(u*.6)*18);E=A0*(1-w)+E1*w;T=T0*(1-w)+T1*w;g=8 if s>0 else 10
        r.cone(g,S,E,4.2-.9*w,3.6-.8*w,B2,k=1);r.cone(g,E,T,3.4-.6*w,1.7,B2,k=1)
        for i in range(7):
            v=i/6;O=(S*(1-v*2)+E*v*2) if v<.5 else(E*(2-v*2)+T*(v*2-1));L=(13+3*s_(v*PI))*w+4*(1-w);r.cone(g+1,O,O+V(-L*(1-.55*w)*(1-.2*v),s*L*.35*v*w,-L*(.22+.62*w)-2*(1-w)),3.0,1.3,B3 if i%2 else B2,k=.6)
    foot=lambda P,g:[r.cone(g,P,P+V(*d),1.1,.7,LG) for d in((4.4,0,-.5),(3.4,2.8,-.5),(3.4,-2.8,-.5),(-3,0,-.4))]
    if down: A=bp(12,-4,3);r.cone(12,bp(1,-3.5,3),A,1.5,1.2,LG);foot(A,12);Q=bp(11,5,1);r.cone(13,bp(1,3.5,3),Q,1.5,1.2,LG);foot(Q,13)
    else: A=V(10.5+q['fl'],-4.5,10.5);kn=V(3.5,-4.4,9);r.cone(12,bp(1,-3.5,3),kn,1.9,1.4,B2);r.cone(12,kn,A,1.3,1.1,LG);foot(A,12);Q=V(1.5-q['fl'],3.6,1.6+q['hl']);r.cone(13,bp(0,3.5,3),V(-1,3.6,9),1.9,1.4,B2);r.cone(13,V(-1,3.6,9),Q,1.3,1.1,LG);foot(Q,13)
    w=q['wire'];G=A+V(1.5,0,-.6);tube(r,14,bez(G+V(0,4.5,1.0),G,G+V(2,-6,-3),4),1.25,1.25,'23232f');T=bez(G+V(2,-6,-3),G+V(4,-11+w,-9),G+V(-3,-13+w,-8.2 if not down else 2),5);tube(r,14,T,1.25,1.1,'23232f') # 斷掉的電線
    for i in range(3): r.cone(15,T[-1],T[-1]+V(-3.0,(i-1)*1.8,1.2*(i%2)),.6,.4,'e0a058')
    return r,dict(pitch=q['pit'],roll=q['roll'],pivot=(0,0,10 if not down else 8),shift=(q['x'],0,q['z'])),G
# ---------------------------------------------------------------- 沒有燈的路：路邊的眼睛
def eyes(act,k):
    a=k*2*PI;D,D2,D3,AN='1e1d2c','181722','2a283c','3d394f'
    ST=dict(z=0,neck=0,hx=0,pit=0,x=0,roll=0,ear=0,L=(0,0,0,0),U=(0,0,0,0),sp=0)
    ph=(0,PI,PI,0) # 前左、前右、後左、後右
    if act=='idle': q=dict(ST,neck=.04*s_(a),z=.4*s_(a),ear=.5 if .55<k<.75 else 0)
    if act=='walk': q=dict(ST,neck=.16+.04*s_(2*a),L=tuple(7*s_(a+p) for p in ph),U=tuple(max(0,c_(a+p))*4 for p in ph),z=.6*s_(2*a))
    if act=='windup': b=ease(k,[0,.12,.55,1],[0,0,.15,1]);q=dict(ST,neck=-.14+1.35*b,z=-3*b,pit=.08*b,x=-4*b,L=(4*b,-3*b,-3*b,-6*b),ear=-b,U=(0,3*max(0,s_(k*19))*(b>.4),0,0))
    if act=='strike': q=dict(ST,neck=1.18+.05*s_(a),pit=.05+.10*s_(a),z=2+3.0*s_(a),L=(13*s_(a),13*s_(a-.5),13*s_(a+PI),13*s_(a+PI-.5)),U=tuple(max(0,c_(a+p))*6 for p in(0,-.5,PI,PI-.5)),ear=-1)
    if act=='stagger': b=1-k;q=dict(ST,neck=.45-.3*b+.25*s_(k*12)*b,roll=.24*b,x=-4*b,z=-3*b,L=(8*b,-7*b,4*b,-7*b),ear=-b)
    r=Rig();z=27+q['z']
    r.cone(1,V(10,0,z+1),V(-11,0,z),8.0,7.4,D,k=2);r.ell(1,V(9,0,z+.5),(8,7,9),D,k=2);r.ell(1,V(-12,0,z+.5),(7.4,6.8,8.2),D,k=2);r.cone(2,V(-18,0,z+4),V(-21,0,z-1),2.2,1.0,'55526a') # 短尾巴
    for i,(x,s) in enumerate(((10,1),(10,-1),(-13,1),(-13,-1))):
        f=V(x+q['L'][i]+(1 if i<2 else -1),s*4.6,2.0+q['U'][i]);A=V(x,s*4.4,z-4);kn,f=ik(A,f,11.5,12.5,(1 if i<2 else -1,0,.2));r.cone(3+i,A,kn,3.8 if i>1 else 3.2,1.8,D,k=1);r.cone(3+i,kn,f,1.6,1.3,D2);r.cone(3+i,f,f+V(1.2,0,-1.2),1.6,1.6,'1c1a28')
    n=q['neck'];Q=V(14,0,z+5);t=.42+n;d=V(s_(t),0,c_(t));P=Q+d*17;r.cone(7,V(9,0,z+3),P,6.0,3.6,D,k=2) # 脖子，低頭就往前
    t2=1.35+n*.38;hd=V(s_(t2),0,c_(t2));up=V(-c_(t2),0,s_(t2));f=lambda x,y,u:P+hd*x+V(0,y,0)+up*u
    r.cone(8,f(-.5,0,1.5),f(10.5,0,-.6),4.0,2.3,D3,k=1);r.ell(9,f(12.4,0,-.4),(1.3,1.6,1.4),'15131f')
    for s in(1,-1):
        r.cone(10,f(-1.5,s*3.4,3.2),f(-4-1.5*q['ear'],s*10.5,5.0+2.0*q['ear']),1.7,.7,D3);r.ell(28,f(3.6,s*3.55,2.6),(1.75,1.35,1.75),'fff0b8')
        # 很大的角：一根主枝往後彎，四根叉往前往上
        W=lambda x,y,u:f(x,s*y,u);M=bez(W(-1,2.2,4.5),W(-13,13,13),W(-3,20,31),7);tube(r,11 if s>0 else 12,M,1.75,1.0,AN,k=.4)
        for j,e in((1,(7,1.5,7)),(3,(6,-1,11)),(4,(8,-3,10)),(5,(-6,2,7))): r.cone(11 if s>0 else 12,M[j],M[j]+hd*e[0]+V(0,s*e[1],0)+up*e[2],1.25,.55,AN)
    return r,dict(pitch=q['pit'],roll=q['roll'],pivot=(0,0,20),shift=(q['x'],0,0)),f(3.6,0,2.6)
# ---------------------------------------------------------------- 凍住的夢。怪夾在 amber_back 和 amber 兩張中間
# 晶體一律純灰階，遊戲再染色；石頭有彩度，染不到。直接照平面算，稜線才會利。
def noise(q,s=0):
    """三維的值雜訊，0~1。"""
    q=np.asarray(q,float)+s*17.31;i=np.floor(q).astype(np.int64);f=q-i;f=f*f*(3-2*f);o=0
    for c in range(8):
        d=np.array([c&1,c>>1&1,c>>2]);j=i+d;h=(j[...,0]*374761393+j[...,1]*668265263+j[...,2]*2147483647)&0xffffffff;h=((h^(h>>13))*1274126177)&0xffffffff;h^=h>>16
        o=o+(h&0xffffff)/16777216*np.prod(np.where(d,f,1-f),-1)
    return o
def spin3(ax,t): # 繞 ax 轉 t
    x,y,z=unit(V(*ax));K_=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]);return np.eye(3)+s_(t)*K_+(1-c_(t))*K_@K_
class Bit:
    """一塊凸多面體。q 是還沒移動以前的位置，紋路照 q 畫才會黏在上面。"""
    def __init__(b,n,d,c,kind='gem',ax=(0,0,1),base=None,L=1,seed=0,al=.95,col=None):
        b.n,b.d,b.c,b.kind,b.ax,b.L,b.seed,b.al,b.col=np.array(n,float),np.array(d,float),V(*c),kind,unit(V(*ax)),L,seed,al,col;b.base=b.c if base is None else V(*base);b.R,b.t,b.k=np.eye(3),V(0,0,0),1.
    def at(b,t=(0,0,0),R=None,k=1.): # 移動過的複本
        o=Bit(b.n,b.d,b.c,b.kind,b.ax,b.base,b.L,b.seed,b.al,b.col);o.t=V(*t);o.R=np.eye(3) if R is None else R;o.k=k;return o
    def world(b): n=b.n@b.R.T;return n,(b.d-b.n@b.c)*b.k+n@(b.c+b.t)
    def cut(b,planes): # 用更多平面再切一刀
        n,d=zip(*planes);o=b.at();o.n=np.vstack([b.n,n]);o.d=np.concatenate([b.d,d]);return o
def spire(seed,base,ax,w,L,m=6,**k):
    """一根水晶：每一面的肩膀高低不同，尖端偏一邊。"""
    R=np.random.RandomState(seed);base,ax=V(*base),unit(V(*ax));x=unit(np.cross(V(.13,1,.07),ax));y=np.cross(ax,x);T=base+ax*L+(x*R.uniform(-.3,.3)+y*R.uniform(-.3,.3))*w;n,d=[],[];o=R.uniform(0,2)
    for i in range(m):
        t=o+(i+R.uniform(-.24,.24))*2*PI/m;u=x*c_(t)+y*s_(t);r=w*R.uniform(.78,1.06);q=unit(u+ax*-.035);n.append(q);d.append(q@(base+u*r))
        P=base+u*r+ax*(L-w*R.uniform(1.0,2.6));e=T-P;q=unit(e*-(u@e)/(ax@e)*0+u*(ax@e)-ax*(u@e));n.append(q);d.append(q@T)
    n.append(-ax);d.append(-ax@(base-ax*8));return Bit(n,d,base+ax*L*.5,'gem',ax,base,L,seed,**k)
def rock(seed,c,r,flat=1.,tilt=None,m=11,**k):
    R=np.random.RandomState(seed);n,d=[V(0,0,1),V(0,0,-1)],[r*.8*flat]*2;o=R.uniform(0,6)
    for i in range(m): # 一圈側面；石頭再多削幾刀上緣
        t=o+(i+R.uniform(-.3,.3))*2*PI/m;q=unit(V(c_(t),s_(t),R.uniform(-.2,.35)));n.append(q);d.append(r*R.uniform(.72,1.))
        if i%2 or flat>.5: q=unit(V(c_(t),s_(t),R.uniform(.7,1.5)));n.append(q);d.append(r*(.62 if flat>.5 else .60+.25*flat)*R.uniform(.95,1.15))
    return Bit(n,d,(0,0,0),'stone',seed=seed,**k).at(c,tilt)
def hull(P,u,v):
    """凸多面體的正射投影：每個像素的前面、後面各是哪一面。P 是 (法線, 距離)。"""
    n,d=P;e=V(0,c_(PI/6),.5);p=np.stack([u,v*.5,-v*.866],-1);a=p@n.T-d;b=n@e;t=-a/np.where(abs(b)<1e-6,1e-6,b)
    f=np.where(b>1e-6,t,1e9);g=np.where(b<-1e-6,t,-1e9);i,j=f.argmin(-1),g.argmax(-1);hi,lo=f.min(-1),g.max(-1);return hi>lo,i,j,hi
def planes(seed,c,ax,wide,tall,m=7):
    """一塊歪歪的晶體：一圈側面，上面削成尖。"""
    R=np.random.RandomState(seed);ax=unit(V(*ax));x=unit(np.cross(V(0,1,0),ax));y=np.cross(ax,x);n=[];d=[]
    for i in range(m):
        t=(i+R.uniform(-.28,.28))*2*PI/m;s=x*c_(t)+y*s_(t);q=unit(s-ax*R.uniform(.02,.16));n.append(q);d.append(q@(c+s*wide*R.uniform(.86,1.05)))
        if i%2==0 or i==m-2: z=t+R.choice([-1,1])*R.uniform(.22,.42);q=unit(x*c_(z)+y*s_(z)+ax*R.uniform(.55,1.0));n.append(q);d.append(q@(c+ax*tall*R.uniform(.66,.80)+s*wide*.62))
    q=unit(ax+x*.35-y*.2);n.append(q);d.append(q@(c+ax*tall));n.append(V(0,0,-1));d.append(0.);return np.array(n),np.array(d)
KEY=unit(V(-.55,.35,.76));EYE=V(0,c_(PI/6),.5)
def paint(bits,P,ox,oy,k,core=None,hot=0.):
    """一疊多面體畫成 RGBA 和法線。core 是中間那塊透的，另外疊上去。"""
    A=np.zeros((P,P,4));N=np.zeros((P,P,3));Z=np.full((P,P),-1e9);T=np.full((P,P),-1)
    def cast(b):
        n,d=b.world();c=b.c+b.t;return n,d
    def tone(b,n,f,g,hit,q,u,v):
        nf,nb=n[f],n[g];fid=np.take(np.random.RandomState(b.seed+99).uniform(-1,1,64),f%64);bid=np.take(np.random.RandomState(b.seed+7).uniform(-1,1,64),g%64);L=nf@KEY
        w=(q-b.base)@b.ax/b.L;t=np.clip(.40+.52*L,0,1)**1.35+.12*fid+.12*bid*(.4+.6*np.clip(w,0,1)) # 每一面明暗差很大，背面的稜再透一點上來
        t*=.42+.72*np.clip(w*1.25,0,1);fr=(q-b.base)-w[...,None]*b.L*b.ax
        st=noise(np.stack([fr[...,0]*.55+f*3.1,fr[...,1]*.55,w*b.L*.035],-1),b.seed);t+=np.where(st>.68,.13,0)+np.where(st<.27,-.09,0) # 直的內紋
        sh=((q@unit(V(.6,.5,.62))*.052+fid*3+w*2)%1);t+=np.where((sh<.20)&(noise(q*.09,b.seed+3)>.46),.17,0) # 折射錯開的亮塊
        t+=np.clip((w-.80)*1.5,0,.24);return np.minimum(t,.84),w # 面最亮到這裡，留給稜線燒到白
    for i,b in enumerate(bits):
        n,d=cast(b);c=b.c+b.t;rad=(b.L*.62+16 if b.kind=='gem' else 30)*b.k+4;cx,cy=ox+c[0],oy+c[1]*.5-c[2]*.866;x0,x1=int(max(cx-rad,0)),int(min(cx+rad,P));y0,y1=int(max(cy-rad,0)),int(min(cy+rad,P))
        if x1-x0<2 or y1-y0<2: continue
        v,u=np.mgrid[y0:y1,x0:x1].astype(float)+.5;u-=ox;v-=oy;hit,f,g,t=hull((n,d),u,v);p=np.stack([u,v*.5,-v*.866],-1)+np.where(hit,t,0)[...,None]*EYE;hit&=p[...,2]>-.6;t=np.where(hit,t,-1e9)
        q=((p-b.c-b.t)@b.R)/b.k+b.c;sl=(slice(y0,y1),slice(x0,x1));w_=hit&(t>Z[sl]);nf=n[f];ed=lambda F:(F!=np.roll(F,1,0))|(F!=np.roll(F,1,1));e=ed(np.where(hit,f,-1));rim=hit&~(np.roll(hit,1,0)&np.roll(hit,-1,0)&np.roll(hit,1,1)&np.roll(hit,-1,1))
        if b.kind=='gem':
            c3,ww=tone(b,n,f,g,hit,q,u,v);lit=(nf@KEY)>.25;c3=np.where(ed(np.where(hit,g,-1)),c3+.13,c3);ph=(k+b.seed*.37)%1;run=np.abs(ww-(ph*1.7-.3))<.07
            c3=np.where(e&~rim,np.where(lit,.97,.62),c3);c3=np.where(rim,np.where(lit,.86,.30),c3);c3=np.where(e&run,1.35,c3);c3=c3+hot*.38;c3=np.round(np.clip(c3,.045,1.35)*14)/14;C=np.repeat(np.clip(c3,0,1)[...,None],3,-1);al=np.full(hit.shape,b.al);glow=c3>1.2
        else:
            L=np.clip(.26+.98*(nf@KEY),.16,1.25);r=noise(q*.42,b.seed)*.5+noise(q*1.1,b.seed)*.3;c3=L*(.66+.62*r);c3=np.where(e&(nf[...,2]>.1),c3*1.5,c3);C=c3[...,None]*np.array(H.hx(b.col or '6f5a86'));fz=noise(q*.22,5)+.25*nf[...,2]+.22*noise(q*.9,9)-.012*np.hypot(p[...,0],p[...,1])
            fr=(fz>.38)&(nf[...,2]>.35);C=np.where(fr[...,None],np.clip(.30+.55*(nf@KEY)+.14*(noise(q*2,3)>.6),0,1)[...,None],C);al=np.ones(hit.shape);glow=np.zeros(hit.shape,bool) # 朝上的面結霜
        for X,Y in((A,np.concatenate([np.clip(C,0,1),al[...,None]],-1)),(N,np.where(glow[...,None],0,np.stack([(nf[...,0]+nf[...,1])/2**.5,(nf[...,1]-nf[...,0])/2**.5,nf[...,2]],-1)*.5+.5)),(Z,t),(T,np.full(hit.shape,i))): X[sl][w_]=Y[w_]
    for dy,dx in((0,1),(1,0),(0,-1),(-1,0)): # 前後兩塊之間壓一道暗線
        z2=np.roll(Z,(dy,dx),(0,1));e=(T>=0)&(np.roll(T,(dy,dx),(0,1))!=T)&(z2-Z>2.5)&(z2>-1e8);A[e,:3]*=.38;N[e&(N.sum(-1)==0)]=.6
    if core is not None:
        n,d=cast(core);v,u=np.mgrid[:P,:P].astype(float)+.5;u-=ox;v-=oy;hit,f,g,t=hull((n,d),u,v);p=np.stack([u,v*.5,-v*.866],-1)+np.where(hit,t,0)[...,None]*EYE;hit&=p[...,2]>-.6;q=((p-core.c-core.t)@core.R)/core.k+core.c;nf=n[f]
        c3,ww=tone(core,n,f,g,hit,q,u,v);D=cv2.distanceTransform(hit.astype('uint8'),cv2.DIST_L2,5);ed=lambda F:(F!=np.roll(F,1,0))|(F!=np.roll(F,1,1));fid=np.take(np.random.RandomState(4).uniform(0,1,64),f%64)
        al=.13+.10*fid+.74*np.exp(-(D-1)/6.)+.30*np.clip(1-ww*5.5,0,1);c3=c3*.8+.12 # 邊緣濃，越往中間越透
        sh=(q@unit(V(.72,.25,.62))*.034+fid*4)%1;pt=(sh<.16)&(noise(q*.06,8)>.5);al=np.where(pt,al+.17,al);c3=np.where(pt,.93,c3) # 折射的亮塊
        e=ed(np.where(hit,g,-1));al=np.where(e,np.maximum(al,.40),al);c3=np.where(e,.70,c3)
        M_=np.zeros((P,P),'uint8');R=np.random.RandomState(12)
        for x,y,a,l in((-20,-62,1.2,30),(17,-84,2.0,26),(22,-34,-2.3,24),(-10,-22,-.5,20)): # 內部的裂紋
            z=[(x,y)]
            for _ in range(5): a+=R.uniform(-.7,.7);x+=c_(a)*l/5;y+=s_(a)*l/5;z.append((x,y))
            for A0,A1 in zip(z,z[1:]): cv2.line(M_,(int(ox+A0[0]),int(oy+A0[1])),(int(ox+A1[0]),int(oy+A1[1])),1)
            j=R.randint(1,4);b_=a+R.choice([-1,1])*1.1;cv2.line(M_,(int(ox+z[j][0]),int(oy+z[j][1])),(int(ox+z[j][0]+c_(b_)*7),int(oy+z[j][1]+s_(b_)*7)),1)
        m=(M_>0)&hit;al[m]=np.maximum(al[m],.74);c3[m]=.98;m2=np.roll(m,1,0)&~m&hit;al[m2]=np.maximum(al[m2],.42);c3[m2]=.2
        for x,y,r in((-14,-40,2),(-9,-47,1),(12,-58,2),(8,-68,1),(18,-52,1),(-17,-78,1),(3,-26,2),(-4,-90,1)): # 氣泡
            z=(u-x)**2+(v-y)**2;m=(z<(r+.6)**2)&(z>=(r-.5)**2)&hit;al[m]=.62;c3[m]=.80;m=(np.abs(u-x+r*.5)<.6)&(np.abs(v-y+r*.5)<.6);al[m]=1;c3[m]=1
        e=(ed(np.where(hit,f,-1))|(D<=1.5))&hit;lit=((nf@KEY)>.1)|(D<=1.5);run=np.abs(ww-(k*1.7-.3))<.05;al=np.where(e,.93,al);c3=np.where(e,np.where(lit,1.,.72),c3);gl=e&run;e2=(np.roll(e,1,1)|np.roll(e,1,0))&~e&hit;al=np.where(e2,np.maximum(al,.55),al);c3=np.where(e2,c3*.45,c3) # 亮稜旁邊壓一道暗，才會利
        if hot>0: # 從中間裂出白光
            r=np.hypot(u,(v+52)*.8);w=np.clip(hot*78-r,0,1e9)>0;an=np.arctan2(v+52,u);ray=np.zeros((P,P),'uint8');R=np.random.RandomState(3)
            for i in range(11):
                a=i*.571+R.uniform(-.2,.2);x,y=0.,-52.
                for j in range(9): x2,y2=x+c_(a)*8,y+s_(a)*8;cv2.line(ray,(int(ox+x),int(oy+y)),(int(ox+x2),int(oy+y2)),1,2 if j<3 and hot>.5 else 1);x,y=x2,y2;a+=R.uniform(-.55,.55)
            m=(ray>0)&w&hit;al=np.where(hit,np.clip(al+hot*.35*np.exp(-r/36),0,1),al);c3=np.where(hit,c3+hot*.7*np.exp(-r/34),c3);al[m]=1;c3[m]=2;gl|=m|(hit&(r<hot*13))
            al[hit&(r<hot*13)]=1;c3[hit&(r<hot*13)]=2
        c3=np.round(np.clip(c3,.04,1)*14)/14;al=np.clip(al,0,1)*hit*(t>Z);un=A[...,3]*(1-al);o=al+un;A[...,:3]=np.where(o[...,None]>0,(c3[...,None]*al[...,None]+A[...,:3]*un[...,None])/np.maximum(o,1e-6)[...,None],0);A[...,3]=o
        m=al>.3;N=np.where(m[...,None],np.where((gl)[...,None],0,np.stack([(nf[...,0]+nf[...,1])/2**.5,(nf[...,1]-nf[...,0])/2**.5,nf[...,2]],-1)*.5+.5),N);m=(al>0)&(N.sum(-1)==0)&~gl;N[m]=(.66,.66,.6)
    a=A[...,3]>.5;m=np.zeros_like(a)
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): m|=np.roll(a,(dy,dx),(0,1))
    m&=~(A[...,3]>.05);A[m]=(.05,.05,.05,.9);N[m]=(.66,.66,.6);return A,N
def star(A,N,x,y,r): # 尖端一閃：四角星
    x,y=int(x),int(y)
    for i in range(-r,r+1):
        for X,Y in((x+i,y),(x,y+i)):
            if 0<Y<len(A)-1 and 0<X<len(A)-1: A[Y,X]=(1,1,1,1 if abs(i)<=r*.6 else .6);N[Y,X]=0
    if r>2:
        for X,Y in((x+1,y+1),(x-1,y-1),(x+1,y-1),(x-1,y+1)):
            if 0<Y<len(A)-1 and 0<X<len(A)-1: A[Y,X]=(1,1,1,.85);N[Y,X]=0
SPIRES=dict(back=[(1,(-9,-17,0),(-.13,-.1,1),13,151),(2,(17,-19,0),(.25,-.12,1),10.5,130),(3,(-28,-13,0),(-.44,-.05,1),9.5,112),(4,(33,-11,0),(.62,0,1),8.5,94),(5,(-41,-5,0),(-.9,.1,1),7,76),(6,(47,-3,0),(1.1,.1,1),6,60),(7,(4,-29,0),(.07,-.25,1),7.5,139),(8,(-19,-27,0),(-.27,-.25,1),5.5,132),(9,(28,-25,0),(.42,-.2,1),5,112),(10,(-54,-4,0),(-1.1,.1,1),4,34),(11,(57,2,0),(.8,.2,1),4.5,30)],
    front=[(21,(-37,15,0),(-.55,.3,1),9.5,60),(22,(-23,27,0),(-.3,.45,1),7,36),(23,(38,14,0),(.6,.3,1),8.5,54),(24,(24,29,0),(.35,.5,1),6.5,32),(25,(3,36,0),(.05,.6,1),5,19),(26,(-50,12,0),(-.95,.25,1),5,36),(27,(53,14,0),(.9,.3,1),4.5,30),(28,(-8,33,0),(-.12,.55,1),3.6,24),(29,(12,33,0),(.2,.6,1),3.4,16)])
def ground(side):
    """掀起來的地面和一圈碎石。"""
    R=np.random.RandomState(6);B=[]
    for ring_,(m,r0,big) in enumerate(((13,50,1.),(17,64,.55))): # 被頂起來的石板，內側高、往外倒，像花瓣一樣疊著
        for i in range(m):
            t=(i+.5*ring_)*2*PI/m+R.uniform(-.13,.13);r=r0+R.uniform(-4,4);x,y=c_(t)*r*1.13,s_(t)*r*.74;w=R.uniform(12,19)*big;tl=spin3((-s_(t),c_(t),0),R.uniform(.30,.80));sd=40+i+ring_*20
            if (y<0)==(side=='back'): B.append(rock(sd,(x,y,R.uniform(1,5)*big),w,.22,tl@spin3((0,0,1),R.uniform(0,3)),5,col=('5f536c','68576a','534b67','6c5c69')[(i+ring_)%4]))
    for i in range(60):
        t=R.uniform(0,2*PI);r=R.uniform(52,80);x,y=c_(t)*r*1.10,s_(t)*r*.72;z=R.choice([1.3,1.8,2.4,3.4,4.6])
        if (y<0)==(side=='back'): B.append(rock(80+i,(x,y,z*.4),z,1,spin3(R.normal(size=3),R.uniform(0,1)),5,col=('5f536c','6c5c69','534b67')[i%3]))
    return B
def dirt(A,N,P,ox,oy): # 後面那張最底下：地上的裂縫和霜
    v,u=np.mgrid[:P,:P].astype(float)+.5;u-=ox;v-=oy;x,y=u,v*2;r=np.hypot(x/84,y/62);q=np.stack([x*.16,y*.16,x*0],-1);f=noise(q,2)*.6+noise(q*3,4)*.4;m=(r<1)&(f>.40+.42*r)&(A[...,3]==0);A[m]=(.62,.62,.62,.55);m2=m&(noise(q*5,6)>.62);A[m2]=(.95,.95,.95,.85)
    M_=np.zeros((P,P),'uint8');R=np.random.RandomState(9)
    for i in range(13):
        a=i*2*PI/13+R.uniform(-.2,.2);X,Y=c_(a)*30,s_(a)*24
        for j in range(R.randint(4,7)): X2,Y2=X+c_(a)*10,Y+s_(a)*8;cv2.line(M_,(int(ox+X),int(oy+Y*.5)),(int(ox+X2),int(oy+Y2*.5)),1);X,Y=X2,Y2;a+=R.uniform(-.5,.5)
    m3=(M_>0)&((A[...,3]==0)|m);A[m3]=(.10,.06,.16,.9);N[m|m3]=(.5,.5,1)
def amber(act,k,side='front'):
    P,ox,oy=MOBS['amber'][0];f=round(k*11) if act=='crack' else 0;loose=act=='rest' or f>=4;u=1. if act=='rest' else max(0,(f-3)/8);R=np.random.RandomState(31 if side=='front' else 57);kk=k if act!='crack' else 0.;bits=ground(side);dots=[];tips=[]
    hot=0. if act!='crack' or loose else (.25,.6,.9,1.25)[f];swell=1+.035*hot*hot
    def fly(b,x,y,z,turn_,up,size): # 炸開：拋物線飛到落點
        e=1-(1-u)**1.7;to=V(x,y,z);return b.at((to-b.c)*e+V(0,0,up*4*u*(1-u)),spin3(R.normal(size=3),turn_*e),1+(size-1)*e)
    for i,(s,base,ax,w,L) in enumerate(SPIRES[side]):
        b=spire(s,base,ax,w,L)
        if not loose: bits.append(b.at((0,0,0),None,1+.02*hot));tips.append((b.base+b.ax*L*(1+.01*hot),s))
        if loose:
            h=min(max(L*R.uniform(.20,.34),8),30);jag=[(unit(b.ax+unit(V(*R.normal(size=3)))*.75),0) for _ in range(4)];jag=[(n,n@(b.base+b.ax*(h+R.uniform(-2,3)))) for n,_ in jag];stub=b.cut(jag);stub.L=h*1.5;bits.append(stub) # 斷掉的根留在原地
            if L>26:
                m=2 if L<70 else 4;ys=(-58,-8) if side=='back' else (24,56)
                for j in range(m):
                    z0,z1=h+(L-h)*j/m,h+(L-h)*(j+1)/m;c=b.cut([(-b.ax,-b.ax@(b.base+b.ax*z0)),(b.ax,b.ax@(b.base+b.ax*z1))]);c.c=b.base+b.ax*(z0+z1)/2;x=np.clip(base[0]*1.2+R.uniform(-34,34)+np.sign(base[0])*14,-82,82);y=R.uniform(*ys);gone=j%2==1
                    if not(gone and u>=1): bits.append(fly(c,x,y,w*.7,R.uniform(1.5,5),R.uniform(24,60),.02 if gone else .72))
    n,d=[],[];cr=planes(5,V(0,2,0),(.03,-.02,1),32,137,8);core=Bit(*cr,(0,2,56),'gem',(0,0,1),(0,2,0),118,5)
    if side=='front':
        if not loose: core=core.at((0,0,0),None,swell)
        else:
            sd=np.stack([R.uniform(-24,24,16),R.uniform(-20,20,16),np.linspace(6,108,16)],1)
            for i,q in enumerate(sd):
                o=np.delete(sd,i,0);c=core.cut([(unit(w-q),unit(w-q)@((w+q)/2)) for w in o]);c.c=q;c.al=.88;c.L=60;c.base=q-V(0,0,30);t=R.uniform(0,2*PI);gone=i%3!=0;x,y=c_(t)*R.uniform(44,80),12+abs(s_(t))*42
                if not(gone and u>=1): bits.append(fly(c,x,y,4,R.uniform(2,6),R.uniform(20,70),.02 if gone else .5))
            core=None
    else: core=None
    if act=='idle' or (act=='crack' and not loose):
        for i in range(4): # 繞著慢慢浮的碎晶
            s=(300 if side=='front' else 400)+i;t=(.12,.5,PI-.5,PI-.12)[i]+(0 if side=='front' else PI)+.16*s_(kk*2*PI+i*2);r=55+6*(i%2);z=(30,74,96,48)[i]+3.5*s_(kk*2*PI+i*1.7);b=spire(s,(0,0,-5),(.2,.1,1),3.2+.5*(i%3),11+2*(i%2),5);b.c=V(0,0,0);bits.append(b.at((c_(t)*r*1.05,s_(t)*r*.6,z),spin3((.3,.5,1),i+.5*s_(kk*2*PI+i))))
    A,N=paint(bits,P,ox,oy,kk,core,hot if act!='crack' or f<4 else max(0,.36-.16*(f-4)))
    if side=='back': dirt(A,N,P,ox,oy)
    if act=='crack': # 白粉往外噴
        Q=np.random.RandomState(77);w=max(0,(f-2.4)/8.6)
        if f>=4 and f<11:
            for _ in range(90 if side=='front' else 40):
                a,r,z=Q.uniform(0,2*PI),Q.uniform(30,88),Q.uniform(10,110);e=1-(1-w)**2;X,Y=int(ox+c_(a)*r*e),int(oy+s_(a)*r*.4*e-(z*(1-w*w)+34*w*(1-w)*2)*.866);b=Q.uniform(.6,1)
                if 0<=X<P and 0<=Y<P and Q.uniform()>w*.8: A[Y,X]=(b,b,b,1);N[Y,X]=0
        if f==3 and side=='front': star(A,N,ox,oy-52,40);star(A,N,ox,oy-53,26);star(A,N,ox-1,oy-52,26)
    for b,s in tips: # 每根尖端輪流閃
        g=s_(PI*np.clip(((kk*1.0+s*.29)%1)/.34,0,1))
        if act=='idle' and g>.25 and s%2: star(A,N,ox+b[0],oy+b[1]*.5-b[2]*.866+2,1+int(g*3.2))
    if act=='rest': b=SPIRES[side][int(k*2)];star(A,N,ox+b[1][0]+3,oy+b[1][1]*.5-14,2)
    return (np.clip(A,0,1)*255).astype('uint8'),(np.clip(N,0,1)*255).astype('uint8')
def amber_back(act,k): return amber(act,k,'back')
# ---------------------------------------------------------------- 保險箱和櫃台共用：光線追蹤的零件，照明暗挑色階，像手工上色的像素圖
RAMP={k:np.array([H.hx(c) for c in v.split()]) for k,v in dict(
    iron='0d0f17 1b212c 2d3744 45535f 65798a 9cb2bd e6f2f0',steel='14161d 2c333d 4c5862 76868f a9b9bf dde9ea ffffff',brass='24140e 55300f 8f5a1a c78a2a edbb4c ffe48a fffbe0',gold='4a2608 96560e d8941c ffc638 ffe272 fff6bc ffffff',
    rust='1c100c 3d2115 653a1f 8f5a2e b77e45 d3a468',wood='170c0d 2f1916 4d2a1f 6d3f2a 8f5a39 b57d4f d9a873',dark='0f090d 21131a 382128 523234 6f4841 94685a',paper='4a3d3c 85735f b8a585 dccda8 f2e9cb fffbea',leaf='6b5a44 a8946e d6c597 f3e8c2 fffbe6',
    teal='0c1a20 16323a 235058 34727a 57a09f 9fd6c8',olive='15170e 2b2f19 484e27 6b7238 959c56',ink='0c0a16 1c1a34 343062 52508e 8584c0',velvet='150a22 2a1442 47246c 6a3a96 9561c0 c698e2',green='04180f 0a3a24 13623c 24935a 58c987 b9f6cf',skin='2a1820 5a3436 96605a c8948a e6beb0 f6dcd0',
    rug='1a0e1c 32193a 4e2a50 6b3f66 8d5b80',rug2='2a1a10 5a3a1e 8f6630 c0944a e2c07a',rug3='0c1c24 17363f 285a60 418486',black='07060c 0d0b14 15121d',hot='7a3a08 c8680c f49a1e ffc648 fff0b4 ffffff',glow='a85c10 ea9a20 ffce4e ffeb9c ffffff',eye='ffffff ffffff',lamp='ffd070 fff0b8 ffffff').items()}
LIT=('hot','glow','eye','lamp');SHINE=dict(iron=.35,steel=.8,brass=.9,gold=1.,green=.6,wood=.22,dark=.18,velvet=.1,ink=.15,teal=.12)
SUN=unit(V(.58,.40,.71));IEYE=unit(V(1,1,1));HALF=unit(SUN+IEYE)
class Fr:
    """一個座標框：x 往畫面右、y 往外（朝玩家）、z 往上。"""
    def __init__(f,O,A): f.O,f.A=V(*O),A
    def p(f,*q): return f.O+f.A@V(*q)
    def sub(f,o,ax=(0,0,1),t=0.): return Fr(f.p(*o),f.A@spin3(ax,t))
def front(phi): return Fr((0,0,0),np.array([[s_(phi),c_(phi),0],[-c_(phi),s_(phi),0],[0,0,1.]]))
class Kit:
    def __init__(k_): import rt;k_.rt=rt;k_.m=rt.Model(3);k_.name=['']
    def _g(k_,mat): k_.name.append(mat);return len(k_.name)-1
    def _add(k_,ty,mat,tex,grp,**k):
        g=grp or k_._g(mat);k_.m._add(ty,'999999',tex,.5,0,1. if mat in LIT else 0.,0,g,k.pop('weight',1.),**k);return g
    def planes(k_,f,n,d,c,br,mat,tex='PLAIN',grp=None,**k):
        n=np.array(n,float)/np.linalg.norm(n,axis=1)[:,None];N=n@f.A.T;pl=np.zeros((12,4));pl[:len(n),:3]=N;pl[:len(n),3]=np.array(d)+N@f.O;return k_._add(0,mat,tex,grp,pl=pl,np=len(n),c=f.p(*c),br=br,**k)
    def box(k_,f,x,y,z,mat,bev=0.,tex='PLAIN',edge='body',**k):
        c=V(sum(x)/2,sum(y)/2,sum(z)/2);h=V(x[1]-x[0],y[1]-y[0],z[1]-z[0])/2;n=[(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)]
        if bev: n+=[(1,1,0),(-1,1,0),(1,-1,0),(-1,-1,0),(0,1,1),(-1,0,1)] if edge=='body' else [(1,1,0),(-1,1,0),(0,1,1),(0,1,-1)] if edge=='front' else [(1,0,1),(-1,0,1),(1,0,-1),(-1,0,-1)]
        d=[]
        for q in n: u=unit(V(*q));d.append(np.abs(u)@h+u@c-(bev*.7071 if np.abs(q).sum()>1 else 0))
        return k_.planes(f,n,d,c,np.linalg.norm(h)+.05,mat,tex,**k)
    def cyl(k_,f,a,b,ra,mat,rb=None,tex='PLAIN',grp=None,**k): a,b=f.p(*a),f.p(*b);rb=ra if rb is None else rb;return k_._add(2,mat,tex,grp,a=a,b=b,ra=ra,rb=rb,c=(a+b)/2,br=np.linalg.norm(a-b)/2+max(ra,rb)+.05,**k)
    def ball(k_,f,c,r,mat,grp=None,**k): r=(r,r,r) if np.isscalar(r) else r;return k_._add(1,mat,'PLAIN',grp,b=r,c=f.p(*c),br=max(r)+.05,a=(0,0,1),**k)
    def pipe(k_,f,P,ra,mat,rb=None):
        g=None;rb=ra if rb is None else rb;n=len(P)-1
        for i in range(n): r0,r1=ra+(rb-ra)*i/n,ra+(rb-ra)*(i+1)/n;g=k_.cyl(f,P[i],P[i+1],r0,mat,r1,grp=g);k_.ball(f,P[i+1],r1,mat,grp=g)
        return g
    def ring(k_,f,c,e1,e2,R,w,mat,n=12,a0=0.,a1=2*PI):
        c,e1,e2=V(*c),V(*e1),V(*e2);return k_.pipe(f,[c+(e1*c_(a0+(a1-a0)*i/n)+e2*s_(a0+(a1-a0)*i/n))*R for i in range(n+1)],w,mat)
    def coin(k_,f,c,tilt=0.,az=0.,r=2.3,mat='gold'): n=V(s_(tilt)*c_(az),s_(tilt)*s_(az),c_(tilt))*.45;c=V(*c);k_.cyl(f,c-n,c+n,r,mat)
    def shoot(k_,P,ox,oy,wear=(),shine=None,warm=0.,body=None,mid=(0,0),spots=(),dim=1.):
        """算圖、照明暗挑色。shine 是一道反光走到哪裡（0~1）；wear 是會生鏽、刮花的材質；warm 是燒熱的程度。"""
        o,ids=k_.rt.render(k_.m,P,P,ox,oy,4,48,22,.55);a=o[...,3]>0;v,u=np.mgrid[:P,:P].astype(float)+.5;u-=ox;v-=oy;z=o[...,7];q=np.stack([v+z+u/2,v+z-u/2,z],-1);n=o[...,4:7];ao=o[...,8];tx=o[...,1]/.6
        d=np.clip(n@SUN,0,1);sp=np.clip(n@HALF,0,1);A=np.zeros((P,P,4));N=np.zeros((P,P,3));names=np.array(k_.name)
        for name in sorted(set(k_.name[1:])):
            m=a&(names[np.maximum(ids,0)]==name)
            if not m.any(): continue
            R=RAMP[name];Q=q[m];gl=SHINE.get(name,0.)
            if name=='glow': t=1.06-np.hypot(u[m]-mid[0],(v[m]-mid[1])*1.1)/40 # 裡面的光，中間最亮
            elif name=='hot': t=.22+.45*d[m]
            elif name in LIT: t=np.clip(.35+.55*d[m]+.25*n[m][:,2]*0+.3*(ao[m]-.4),0,1)
            else:
                t=(.05+.66*d[m]*(.40+.60*ao[m])+.25*ao[m])*np.clip(tx[m],.55,1.35);t+=gl*(.50*sp[m]**30+.12*sp[m]**6)*(.4+.6*ao[m]);t-=.13*(name=='brass')+.17*(name=='gold')
                if gl>=.3: # 金屬照出來的地平線：一條亮、一條暗
                    e=n[m]*2*(n[m]@IEYE)[:,None]-IEYE;t+=gl*.16*np.sign(np.sin(e[:,2]*7+e[:,0]*3))*np.clip(1-abs(n[m][:,2]),0,1)*.8
                if shine is not None and gl>=.3: w=(u[m]*.9+v[m]*.55)/150+.42;t+=.55*gl*np.exp(-((w-shine)/.030)**2)+.25*gl*np.exp(-((w-shine-.075)/.012)**2)
            c0=None
            if name in wear:
                pit=noise(Q*1.1,4);t+=.10*(pit-.5)
                sc=noise(np.stack([Q@V(.9,.1,.45)*.10,Q@V(-.4,.3,1.2)*1.5,Q[:,0]*.0],-1),6);t+=np.where(sc>.86,.22,0)-np.where((sc>.82)&(sc<=.86),.12,0) # 刮痕：一道亮、旁邊一道暗
                ru=noise(Q*.13,8)*.6+noise(Q*.5,3)*.4+.25*(.75-ao[m])+.10*np.clip(1-Q[:,2]/26,0,1);r=ru>(.62 if name=='iron' else .70);t2=np.clip(t*1.1+.12+.25*(noise(Q*1.6,2)-.5),0,1);c0=(r,RAMP['rust'][np.clip((np.round(t2*10)/10*5).astype(int),0,5)])
            t=np.clip(t,0,1);f=np.round(t*(len(R)-1)*2)/2;i=np.floor(f).astype(int);j=np.minimum(i+1,len(R)-1);C=R[i]*(1-(f-i))[:,None]+R[j]*(f-i)[:,None]
            if c0: C[c0[0]]=c0[1][c0[0]]
            if warm and name in('iron','brass','steel'): # 鐵皮燒熱：靠近門縫先變金、再變橘
                L=(Q-body.O)@body.A;r=np.abs(np.maximum(np.abs(L[:,0])/21,np.abs(L[:,2]-37.5)/22.5)-1)*22+np.maximum(0,14-L[:,1])*.5+(noise(Q*.22,2)-.5)*7;h=np.clip(warm*1.25-r/13,0,1);h=(np.round(h*6)/6)[:,None];C=C*V(.62,.56,.56)*(1-h)+(C*V(.75,.42,.16)+V(.62,.27,.03)*(.55+.55*h))*h
            if name not in LIT:
                C=C*dim
                for at,far,col,pw in spots if name!='green' else (): r=np.linalg.norm(Q-at,axis=1);w_=np.clip(1-r/far,0,1)**1.3*pw*(.35+.65*np.clip(((at-Q)*n[m]).sum(1)/(r+1e-6),0,1));w_=(np.round(w_*8)/8)[:,None];C=np.minimum(C*(1+w_*V(*col)*.75)+V(*col)*w_*.13,.93)
            A[m]=np.concatenate([np.clip(C,0,1),np.ones((len(C),1))],1);N[m]=0 if name in LIT else np.stack([(n[m][:,0]-n[m][:,1]*0),n[m][:,1],n[m][:,2]],-1)*.5+.5
        dp=2*(v+oy)+z*3
        for dy,dx in((0,1),(1,0),(0,-1),(-1,0)): # 後面的東西靠近邊界時壓暗，一件一件才分得開
            g2=np.roll(ids,(dy,dx),(0,1));e=a&np.roll(a,(dy,dx),(0,1))&(g2!=ids)&(np.roll(dp,(dy,dx),(0,1))-dp>7)&(N.sum(-1)>0);A[e,:3]*=.52
        gd=np.isin(names[np.maximum(ids,0)],('gold',))&a
        for dy,dx in((1,0),(0,-1)): e=gd&np.roll(gd,(dy,dx),(0,1))&(np.roll(ids,(dy,dx),(0,1))!=ids);A[e,:3]=A[e,:3]*.45+V(.10,.03,0)
        m=np.zeros_like(a)
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): m|=np.roll(a,(dy,dx),(0,1))
        m&=~a;A[m]=(.055,.04,.08,.95);N[m]=(.66,.66,.6);return A,N
def puff(A,N,x,y,r,c,al): # 一團煙
    v,u=np.mgrid[:len(A),:len(A)]+.5;w=(u-x)**2+(v-y)**2<r*r;b=A[w,3:];o=al+b*(1-al);A[w,:3]=(V(*c)*al+A[w,:3]*b*(1-al))/o;A[w,3:]=o;e=w&(N.sum(-1)==0);A[e,:3]=V(*c)*.36
def dot(A,N,x,y,c,al=1.):
    x,y=int(round(x)),int(round(y))
    if 0<x<len(A)-1 and 0<y<len(A)-1: A[y,x]=(*c,al);N[y,x]=0
def twinkle(A,N,x,y,r,c=(1,.93,.6)):
    for i in range(-r,r+1): dot(A,N,x+i,y,c if i else (1,1,1));dot(A,N,x,y+i,c if i else (1,1,1))
# ---------------------------------------------------------------- 保險箱：四種外觀
def strongbox(act,k,twist=''):
    P,ox,oy=MOBS['safe'][0];a=k*2*PI;K_=Kit();R=np.random.RandomState(8);calm=act in('idle','shut');opening=act=='open';b=s_(a)
    j=s_(a*3) if act=='shake' else 0.;hop=abs(s_(a*2)) if act=='shake' else 0.;wob=(1-min(k*3,1))*s_(k*40) if opening else 0.
    B=front(.47).sub((0,0,2.2*hop),(0,1,0),.045*j+.02*wob).sub((0,0,0),(1,0,0),-.03*s_(a*2) if act=='shake' else 0.)
    ajar=.60 if twist=='owner' else 0.;th=ajar
    if act=='shake': th+=.13*abs(s_(a*2.0))
    if calm and twist=='owner': th+=.03*b
    if opening: th=ease(k,[0,.10,.34,.5,.62,1],[ajar,ajar+.02,2.25,1.90,2.05,2.02])
    lit=opening and k>.08 or (act=='shake' and twist not in('owner',));inn='glow' if lit else 'black';W,D,Z0,Z1=25,17,9,66
    # 箱體是空的：五面牆
    K_.box(B,(-W,W),(-D,-D+4),(Z0,Z1),'iron',2.5,'METAL');K_.box(B,(-W,-W+5),(-D,D),(Z0,Z1),'iron',2.5,'METAL');K_.box(B,(W-5,W),(-D,D),(Z0,Z1),'iron',2.5,'METAL');K_.box(B,(-W+1,W-1),(-D,D-.5),(Z1-6,Z1),'iron',0,'METAL');K_.box(B,(-W+1,W-1),(-D,D-.5),(Z0,Z0+6),'iron',0,'METAL')
    lid=2.6*hop;K_.box(B.sub((0,0,lid)),(-W-2.2,W+2.2),(-D-2,D+2.4),(Z1-.5,Z1+3.6),'iron',2.2,'METAL');K_.box(B,(-W+1,W-1),(-D,D),(Z1-1,Z1-1+lid),'hot' if twist=='hot' else 'glow') if lid>.6 and twist!='owner' else None;K_.box(B,(-W-1.2,W+1.2),(-D-1,D+1.4),(Z1-2.4,Z1-.4),'brass',.6);K_.box(B,(-W-2,W+2),(-D-2,D+2.4),(Z0-3,Z0+1.6),'iron',1.8,'METAL');K_.box(B,(-W-1.2,W+1.2),(-D-1,D+1.4),(Z0+1.6,Z0+3.4),'brass',.6)
    if lit or opening or twist=='owner': K_.box(B,(-W+5,W-5),(-D+4,-D+5.4),(Z0+6,Z1-6),inn);K_.box(B,(W-6,W-5),(-D+4,D-6),(Z0+6,Z1-6),inn);K_.box(B,(-W+5,W-5),(-D+4,D-6),(Z0+6,Z0+6.8),inn)
    for x in(-1,1): # 正面框：黃銅浮雕邊、角花、一排鉚釘
        K_.box(B,(x*22.6-1.1,x*22.6+1.1),(D,D+1.2),(Z0+4,Z1-3),'brass',.5,edge='front')
        for i in range(7): K_.ball(B,(x*24.2,D+.2,Z0+7+i*7.6),1.35 if twist=='hot' else 1.05,'hot' if twist=='hot' else 'steel')
        for i in range(5): K_.ball(B,(-W+.2,-12+i*6,Z0+8 if x<0 else Z1-7),1.0,'steel') # 側面的鉚釘
    K_.box(B,(-23.6,23.6),(D,D+1.2),(Z1-5.2,Z1-3.2),'brass',.5,edge='front');K_.box(B,(-23.6,23.6),(D,D+1.2),(Z0+3.4,Z0+5.4),'brass',.5,edge='front')
    K_.box(B,(-W-.7,-W),(-11,11),(Z0+13,Z1-13),'iron',.6,'METAL');K_.box(B,(-W-1.1,-W-.5),(-8,8),(Z0+17,Z1-17),'dark',.3) # 側板
    for x in(-1,1): # 獅爪
        for y in(-1,1):
            q=(x*20,y*13);K_.cyl(B,(q[0],q[1],Z0-1),(q[0]+x*1.5,q[1]+y*1.5,3.5),4.2,'brass',2.6);K_.ball(B,(q[0]+x*2,q[1]+y*2,2.6),(3.6,3.6,2.6),'brass')
            for t in(-1,0,1): K_.ball(B,(q[0]+x*2+t*2.4,q[1]+y*2+3.2,1.5),1.7,'brass')
    # 門
    G=B.sub((20.6,D-1.4,0),(0,0,1),0);G=Fr(G.O,G.A@spin3((0,0,1),-th));X=-20.6
    K_.box(G,(-41.0,0),(-1.5,2.6),(Z0+6.2,Z1-6.2),'iron',1.6,'METAL',edge='front');K_.box(G,(-38.4,-2.6),(2.4,3.5),(Z0+8.8,Z1-8.8),'iron',.8,'METAL',edge='front')
    for x0,x1,z0,z1 in((-38.8,-2.2,Z1-10,Z1-8.6),(-38.8,-2.2,Z0+8.6,Z0+10),(-38.8,-37.4,Z0+8.6,Z1-8.6),(-3.6,-2.2,Z0+8.6,Z1-8.6)): K_.box(G,(x0,x1),(2.6,4.3),(z0,z1),'brass',.4,edge='front')
    for x in(-1,1): # 門角的花
        for z in(-1,1):
            c=V(X+x*14.6,4.0,37.6+z*15.0)
            for t,r in((0,2.6),(.9,1.9),(-.9,1.9)): u=V(-x*c_(.785+t),0,-z*s_(.785+t));K_.ball(G,c+u*(2.4 if t==0 else 4.2)*(0 if t==0 else 1),r,'brass')
            K_.pipe(G,[c+V(-x*3,0,0),c+V(-x*7,0,z*.6),c+V(-x*9.5,0,-z*1.2)],.95,'brass',.5);K_.pipe(G,[c+V(0,0,-z*3),c+V(x*.6,0,-z*7),c+V(-x*1.2,0,-z*9.5)],.95,'brass',.5)
    K_.box(G,(-41,-39.4),(-7,-1.5),(Z0+12,Z1-12),'steel');[K_.cyl(G,(-39,-4,z),(-43 if not opening or k<.1 else -44.5,-4,z),1.8,'steel') for z in((22,37,52) if th>.2 else ())] # 門閂
    K_.box(G,(-37,-4),(-2.3,-1.5),(Z0+9,Z1-9),'brass',.4);K_.box(G,(-34.6,-6.4),(-2.8,-2.0),(Z0+11.4,Z1-11.4),'dark',.3);K_.box(G,(-27,-14),(-5.4,-2.4),(30,45),'brass',.8);K_.ball(G,(-20.5,-5.6,37.5),3.2,'steel') # 門的內側
    for z in(22,37,52): K_.cyl(G,(-39,-3.8,z),(-15,-3.8,z),1.25,'steel')
    K_.cyl(G,(-20.5,-3.8,20),(-20.5,-3.8,55),1.25,'steel')
    for z in(19,56): K_.cyl(G,(.4,1.6,z-4),(.4,1.6,z+4),2.2,'brass');K_.ball(G,(.4,1.6,z+4.6),1.8,'brass');K_.ball(G,(.4,1.6,z-4.6),1.8,'brass')
    c=V(X,5.2,52);K_.box(G,(X-8,X+8),(3.4,4.4),(c[2]+2.2,c[2]+3.6),'brass',.3);[K_.ball(G,c+V(*q),(3.05,3.05,3.05),'gold') for q in((-5.2,0,-.4),(5.2,0,-.4),(0,.6,-3.6))] # 三顆金球
    turn_=ease(k,[0,.12],[0,2.6]) if opening else .10*j if act=='shake' else (.04*b if twist!='owner' else 0)
    c=V(X+7.5,4,32);K_.cyl(G,c,c+V(0,2.2,0),4.6,'brass');K_.cyl(G,c,c+V(0,5.4,0),2.3,'steel');h=c+V(0,4.6,0)
    for i in range(3): t=turn_+PI/2+i*2*PI/3;e=h+V(c_(t),0,s_(t))*8.8;K_.cyl(G,h,e,1.35,'steel',1.05);K_.ball(G,e,2.1,'brass') # 三根轉輪把手
    K_.ring(G,h,(1,0,0),(0,0,1),6.0,.8,'brass',14);K_.ball(G,h+V(0,1.4,0),2.0,'brass')
    c=V(X-9.5,4,33);K_.cyl(G,c,c+V(0,1.6,0),6.4,'brass');K_.cyl(G,c,c+V(0,2.4,0),5.0,'black') # 密碼盤
    for i in range(10): t=i*PI/5+turn_*2;K_.ball(G,c+V(c_(t)*4.2,2.5,s_(t)*4.2),.55,'paper')
    K_.cyl(G,c,c+V(0,4.4,0),2.3,'steel');t=.8+turn_*2;K_.cyl(G,c+V(0,4.4,0),c+V(c_(t)*2.2,4.6,s_(t)*2.2),.7,'paper')
    K_.box(G,(X-7,X+7),(3.4,4.6),(18.6,22.4),'brass',.5,edge='front');K_.box(G,(X-5,X+5),(4.4,5.0),(19.7,21.3),'dark') # 銘牌
    if twist=='hot' and not opening or act=='shake' and twist!='owner': # 門縫透光
        e='hot' if twist=='hot' else 'glow';s=1.0+.35*b if calm else 1.4
        for x in(-21.0,21.0): K_.box(B,(x-s*.8,x+s*.8),(D-.5,D+1.9),(Z0+6,Z1-6),e)
        for z in(Z0+6.2,Z1-6.2): K_.box(B,(-21,21),(D-.5,D+1.9),(z-s*.8,z+s*.8),e)
    # 頂上：帳本、一疊當票、銅鎮紙
    T=B.sub((0,0,Z1+3.6+(5*hop+lid if act=='shake' else 0)),(0,0,1),0.);z=0
    for i,(w,d_,h_,t,m) in enumerate(((13,9.5,3.4,.18,'teal'),(12,9,2.8,-.14,'dark'),(10.5,8,3.0,.30,'olive'))):
        F=T.sub((8+i*.5,-3,z+(i*1.6*hop if act=='shake' else 0)),(0,0,1),t);K_.box(F,(-w,w),(-d_,d_),(0,h_),m);K_.box(F,(-w+.8,w+.05),(-d_+.8,d_+.2),(.7,h_-.7),'paper');K_.box(F,(-w-.3,-w+2),(-d_-.1,d_+.3),(-.05,h_+.1),m);K_.box(F,(-w*.55,-w*.05),(-3,2.4),(h_,h_+.25),'paper') if i==2 else None;K_.box(F,(w*.2,w*.2+1.4),(-d_-.05,d_+.35),(-.02,h_+.12),'brass');z+=h_+.1
    F=T.sub((-15,2,0),(0,0,1),-.25);[K_.box(F.sub((0,0,i*.55+(i*1.1*hop if act=='shake' else 0)),(0,0,1),(i%3-1)*.10),(-6.5,6.5),(-9,9),(0,.5),'leaf' if i%2 else 'paper') for i in range(5)];z=2.8+(5*hop if act=='shake' else 0)
    K_.box(F,(-4.6,4.6),(4.2,5.2),(z,z+.25),'velvet');K_.box(F,(-4.6,1.5),(1.6,2.3),(z,z+.25),'ink');K_.box(F,(-4.6,3),(-.4,.3),(z,z+.25),'ink')
    K_.cyl(F,(1,-3.5,z),(1,-3.5,z+3),3.1,'brass',2.5);K_.ball(F,(1,-3.5,z+4.2),1.7,'brass')
    f_=front(.47);K_.planes(B,[(0,1,.05),(0,-1,-.05),(1,0,.12),(-1,0,-.12),(0,0,1),(0,0,-1)],[D+3.3,-D-2.8,-10.6+7.8,18.6-7.6,Z1+4.0,-Z1+7.5],(-14,D+3,Z1-2),13,'paper') # 垂在邊上的一張
    # 腳邊原本就有的金幣和票根
    for i in range(15): t=R.uniform(-1.3,1.5);r=R.uniform(29,43);K_.coin(f_,(s_(t)*r*1.05,8+c_(t)*r*.62,.6+(2.4*hop*R.uniform() if act=='shake' else 0)+(1.0 if i%4==0 else 0)),R.uniform(0,.35),R.uniform(0,6),R.uniform(1.8,2.4))
    for i,(x,y,t,m) in enumerate(((-27,25,.4,'paper'),(20,33,-.5,'leaf'),(-6,36,1.2,'paper'),(33,14,.9,'leaf'))): F=f_.sub((x,y,.2),(0,0,1),t);K_.box(F,(-3.6,3.6),(-2.2,2.2),(0,.5),m);K_.box(F,(-2.6,1.6),(-.3,.4),(.4,.62),'ink');K_.box(F,(2.2,2.8),(-2.2,2.2),(.4,.62),'velvet')
    if twist=='locks': chains(K_,B,f_,act,k,j,b)
    if twist=='owner' and not(opening and k>.32): keeper_hand(K_,B,G,act,k,a,D)
    if opening: # 湧出來
        [K_.ball(B,(-2+x,-5,14),r,'gold') for x,r in((-10,8.5),(0,11),(10,8.5))]
        n=78;v=max(0,(k-.16)/.84);Q=np.random.RandomState(5)
        for i in range(150): a_,h_=Q.uniform(-.35,PI+.35),Q.uniform(.02,1);w=math.sqrt(1-h_*h_);K_.coin(B,(-2+19*w*c_(a_),-4+10*w*s_(a_),14.5+13*h_),(1-h_)*1.1+Q.uniform(-.2,.2),math.atan2(s_(a_)*1.9,c_(a_)),Q.uniform(1.9,2.6))
        for i in range(n):
            t0=Q.uniform(0,.45);u=np.clip((v-t0)/(1-t0)*1.55,0,1);S_=V(Q.uniform(-15,12),12,Q.uniform(18,36));t=Q.uniform(-1.25,.95);r=Q.uniform(24,47)*(.75+.25*Q.uniform());E=V(s_(t)*r*1.08-3,15+c_(t)*r*.60,.6);L=max(0,1-r/40)*Q.uniform(0,7);h_=Q.uniform(8,30);tl,az=Q.uniform(0,.5),Q.uniform(0,6);tr=Q.uniform()
            if u<=0 or v<=0: continue
            c=S_*(1-u)+E*u;c[2]=S_[2]*(1-u)**1.0+E[2]*u+h_*4*u*(1-u)*.8+L*(u>=1);bounce=3*abs(s_((v*9+i)))*max(0,1-v*1.2) if u>=1 else 0;c[2]+=bounce
            if i%7==0: F=f_.sub(c,(.3,.6,1),az+(1-u)*8);K_.box(F,(-3.4,3.4),(-2.1,2.1),(-.25,.25),'paper');K_.box(F,(-2.4,1.4),(-.3,.4),(.2,.4),'ink')
            else: K_.coin(f_,c,tl if u>=1 else tr*6+u*9,az,Q.uniform(1.9,2.5))
    glow_=min(max(0,(k-.1)*4),1) if opening else 0.
    A,N=K_.shoot(P,ox,oy,('iron','brass','steel'),shine=(-.15+1.5*k if act=='shut' else None),warm=(0. if twist!='hot' else .66+.16*b if calm else .95 if act=='shake' else max(.35,.95-k)),body=B,mid=(lambda p:(p[0]-p[1],(p[0]+p[1])/2-p[2]))(B.p(-2,-8,33)))
    e=lambda *q:(lambda p:(ox+p[0]-p[1],oy+(p[0]+p[1])/2-p[2]))(B.p(*q))
    if act=='shake': # 鉚釘彈出來
        for i in range(6): t=(k+i/6)%1;x,y=e(-20+i*8,D+2,24+i*7%38);dx=(i-2.5)*9;dot(A,N,x+dx*t,y-34*t*(1-t)*2+18*t*t,(1,.95,.7));dot(A,N,x+dx*t+1,y-34*t*(1-t)*2+18*t*t,(.8,.55,.25))
    if glow_:
        x,y=e(-1,D,37)
        Q=np.random.RandomState(int(k*11)+3)
        for _ in range(int(16*glow_)): x2,y2=x+Q.normal()*20,y+Q.uniform(-44,26);dot(A,N,x2,y2,(1,.95,.62))
        for i in range(4): x2,y2=e(-14+i*9,D+8+i*5,22-i*5);g=s_(PI*((k*3+i*.27)%1));twinkle(A,N,x2,y2,1+int(g*3))
    if act=='shut' and twist!='owner': # 三顆金球輪流亮一下
        for i,(x,z) in enumerate(((-5.2,53.5),(5.2,53.5),(0,50))):
            g=s_(PI*np.clip((k*1.5-.45-i*.12)*4,0,1));x2,y2=e(X+20.6+x-1,D+5,z);twinkle(A,N,x2,y2-1,int(g*3)) if g>.3 else None
    if twist=='hot':
        for i in range(8): # 煙往上飄
            t=((0 if act=='idle' else k)+i*.375)%1;x,y=e(-23+i*6.6,D+2-(i%3)*7,Z1+4);x+=4*s_(t*5+i)+t*5;r=2.4+4.6*t;puff(A,N,x,y-t*30-3,r,(.62,.48,.40) if i%2 else(.72,.58,.48),.80*(1-t)+.12);puff(A,N,x-r*.3,y-t*30-3-r*.3,r*.5,(.86,.74,.64),.62*(1-t)+.16)
        for i in range(8): t=(k*2+i*.37)%1;x,y=e(-22+i*6.2,D+2,Z0+8+(i*17%46));dot(A,N,x+4*s_(i+t*6),y-t*22,(1,.78,.3) if t<.6 else(.95,.5,.1))
    return tuple((np.clip(q,0,1)*255).astype('uint8') for q in(A,N))
def link(K_,F,flat,s=1.): # 一節鏈子，沿 x 躺著
    if flat:
        for y in(-1.7,1.7): K_.cyl(F,(-2.3*s,0,y),(2.3*s,0,y),1.0,'steel')
        for x in(-1,1): K_.cyl(F,(x*2.3*s,0,-1.7),(x*3.5*s,0,0),1.0,'steel');K_.cyl(F,(x*2.3*s,0,1.7),(x*3.5*s,0,0),1.0,'steel')
    else: K_.cyl(F,(-3.0*s,0,0),(3.0*s,0,0),1.15,'steel');K_.ball(F,(0,.4,0),1.3,'steel')
def padlock(K_,F,s=1.): # 掛點在原點
    K_.ring(F,(0,0,-5*s),(1,0,0),(0,0,1),3.7*s,1.15*s,'steel',8,0,PI);[K_.cyl(F,(x*3.7*s,0,-5*s),(x*3.7*s,0,-8*s),1.15*s,'steel') for x in(-1,1)]
    K_.box(F,(-6.6*s,6.6*s),(-2.4*s,2.6*s),(-18.5*s,-7*s),'brass',1.6*s,edge='front');K_.box(F,(-5.2*s,5.2*s),(2.4*s,3.2*s),(-17.2*s,-8.4*s),'brass',.8,edge='front');K_.cyl(F,(0,2*s,-11.6*s),(0,3.8*s,-11.6*s),1.7*s,'black');K_.box(F,(-.7*s,.7*s),(2*s,3.8*s),(-15.2*s,-11.6*s),'black')
def chains(K_,B,f_,act,k,j,b):
    v=np.clip((k-.05)/.5,0,1) if act=='open' else 0.;Q=np.random.RandomState(21);D=17
    for side in(1,-1):
        A0,A1=V(-27.5,D+7.5,38+side*23),V(27.5,D+7.5,38-side*23);n=11
        for i in range(-3,n+1):
            if i<0: c=V(-27.8,D+6-(-i)*6.4,38+side*23+i*.6);ax=V(0,1,0) # 繞到側面
            else: u=(i+.5)/(n+1);c=A0*(1-u)+A1*u+V(0,1.0+(.8 if side>0 else 0),-2.4*s_(PI*u)+.7*s_(b*1.2+i)*(.5 if act!='shake' else 1.6*abs(j)));ax=unit(A1-A0)
            t=math.atan2(ax[2],ax[0]) if i>=0 else 0;R_=spin3((0,1,0),-t) if i>=0 else spin3((0,0,1),PI/2);F=Fr(B.p(*c),B.A@R_);E=V(Q.uniform(-46,40),Q.uniform(26,46),1.2);w,h=Q.normal(size=3),Q.uniform(6,24)
            if v>0:
                c2=c*(1-v)+E*v;c2[2]+=h*4*v*(1-v);F=Fr(f_.p(*c2),B.A@(spin3(w,v*7)@R_ if v<1 else spin3((0,0,1),Q.uniform(0,6))@spin3((1,0,0),PI/2)))
                if i%2==0 and v>=1 and i>4: continue
            link(K_,F,i%2==0,1.06)
    for x,z,s,r in((1.5,37,1.08,.10),(-14.5,51,.86,-.16)):
        if v>0: E=V(-20 if s<1 else 14,45 if s<1 else 48,2.6);c=V(x,D+10.5,z)*(1-v)+E*v;c[2]+=26*4*v*(1-v)*.5;F=Fr(f_.p(*c),B.A@spin3((1,0,0),-1.35*v)@spin3((0,1,0),r+(5.6 if s<1 else -5.2)*v))
        else: F=B.sub((x,D+11,z),(0,1,0),r*b*(1 if act!='shake' else 0)+.5*j*(1 if s>1 else -1))
        padlock(K_,F,s)
def keeper_hand(K_,B,G,act,k,a,D):
    out=ease(k,[0,.10,.30],[0,0,1]) if act=='open' else 0.;blink=act=='shut' and .55<k<.72
    if not(act=='open' and k>.1) and not blink: # 門縫裡的一對白眼睛
        for x in(0,5.0): K_.ball(B,(-15.2+x+(.6*s_(a) if act=='shut' else 0),9,41-x*.12+(1.5*s_(a*2) if act=='shake' else 0)),(1.5,1.5,2.1),'eye')
    for i in range(4): # 手指扣住門邊
        z=41-i*4.9;w=(1.7*max(0,s_(a-i*.8)) if act=='shut' else 1.5*abs(s_(a*2+i)) if act=='shake' else 0)+out*9;l=1.6*(i in(1,2));P=[V(-42.2,-5,z+1.2),V(-43.4-w*.25,.6,z+1),V(-41.6-w*.3,4.4+w*.3,z+.4),V(-36.6+l-w,4.8+w*.5,z-1.2)]
        if out<.9: K_.pipe(G,P,1.55,'skin',1.0);K_.ball(G,P[2]+V(0,.4,0),1.75,'skin');K_.ball(G,P[-1]+V(-.3,.7,.2),.8,'paper')
def safe(act,k): return strongbox(act,k)
def safe_locks(act,k): return strongbox(act,k,'locks')
def safe_owner(act,k): return strongbox(act,k,'owner')
def safe_hot(act,k): return strongbox(act,k,'hot')
# ---------------------------------------------------------------- 沒有人的櫃台
def desk(act,k):
    P,ox,oy=MOBS['counter'][0];a=k*2*PI;K_=Kit();F=front(.62);R=np.random.RandomState(4);Z=33.
    on=dict(idle=0.,lit=1.,ring=1.).get(act,0.) if act!='gone' else ease(k,[0,.08,.14,.22,.30,.40,.46,.54,1],[1,.1,1,.9,.05,.8,.1,0,0])
    if act=='lit': on=.92+.08*s_(a*2)
    drop=ease(k,[0,.42,.80,.88,1],[0,0,1,.96,1]) if act=='gone' else 0.;sway=(1-k)**2*s_(k*9) if act=='gone' else .5*s_(a) if act in('idle','lit') else 0.;tip=s_(a+.6)*.75 if act=='lit' else .25*s_(a) if act=='idle' else (1-k)*s_(k*8)*.4
    K_.box(F,(-54,54),(-24,31),(0,.7),'rug');K_.box(F,(-51,51),(-21,28.4),(.5,.9),'rug2');K_.box(F,(-49,49),(-19,26.6),(.7,1.1),'rug') # 舊地毯
    for i in range(13): K_.planes(F,[(1,1,0),(1,-1,0),(-1,1,0),(-1,-1,0),(0,0,1),(0,0,-1)],[2.2+(-45+i*7.5+21.5)/2**.5,2.2+(-45+i*7.5-21.5)/2**.5,2.2+(45-i*7.5+21.5)/2**.5,2.2+(45-i*7.5-21.5)/2**.5,1.5,0],(-45+i*7.5,21.5,1),4,'rug3' if i%2 else 'rug2')
    for s in(-1,1):
        for i in range(16): y=-23+i*3.55;K_.cyl(F,(s*54,y,.4),(s*(56.4+.6*(i%2)),y+.3*(i%3-1),.3),.55,'rug2')
    # 高腳椅，沒有人坐
    G=F.sub((3,-21,0),(0,0,1),.35)
    for x in(-1,1):
        for y in(-1,1): K_.cyl(G,(x*8,y*7,0),(x*5.6,y*5,31),1.2,'wood',1.1)
    K_.ring(G,(0,0,12),(1,0,0),(0,1,0),8.4,.7,'brass',10);K_.cyl(G,(0,0,30.5),(0,0,32.5),8.6,'wood');K_.cyl(G,(0,0,32.5),(0,0,35.2),8.2,'velvet',7.2)
    for x in(-6.6,0,6.6): K_.cyl(G,(x,-6.4,32),(x*1.15,-8.2,57),1.1,'wood')
    K_.box(G,(-9.4,9.4),(-9.4,-7.4),(47,60),'wood',1.4,edge='front');K_.box(G,(-7,7),(-7.6,-6.6),(49,58),'velvet',.8,edge='front')
    # 櫃台本體：一格一格的雕花木板
    K_.box(F,(-49,49),(-8,11),(1,28),'wood',tex='PLANK');K_.box(F,(-51,51),(-9,13),(.8,5),'dark',1);K_.box(F,(-50.2,50.2),(-9,12.2),(5,6.4),'brass',.4,edge='front');K_.box(F,(-50.6,50.6),(-9,12.8),(26,28.4),'dark',.8);K_.box(F,(-52.5,52.5),(-10.5,15),(28.4,Z-.4),'wood',1.3,tex='PLANK');K_.box(F,(-52.9,52.9),(-10.8,15.4),(29.6,31),'brass',.4)
    K_.box(F,(-48.5,48.5),(-7,12),(Z-.6,Z),'olive') # 檯面鋪的綠絨布
    for i in range(6): x=-48.5+i*19.4;K_.box(F,(x-1.8,x+1.8),(10,13),(6,26.6),'dark',.7,edge='front');K_.ball(F,(x,12.6,23.6),1.7,'brass');K_.ball(F,(x,12.6,8.6),1.5,'brass')
    for i in range(5):
        x=-38.8+i*19.4;K_.box(F,(x-7.2,x+7.2),(10.6,11.8),(7.6,25),'dark',.4,edge='front');K_.box(F,(x-5.9,x+5.9),(11,12.5),(9,23.6),'wood',.9,edge='front');c=V(x,12.6,16.3)
        if i==2: [K_.ball(F,c+V(*q),2.35,'gold') for q in((-3,0,1.8),(3,0,1.8),(0,0,-2.6))]
        else:
            K_.ball(F,c,1.5,'brass')
            for t in range(4): u=V(c_(t*PI/2+PI/4),0,s_(t*PI/2+PI/4));K_.pipe(F,[c+u*2,c+u*4.2+V(0,.3,0),c+u*5.2+V(u[2],0,-u[0])*1.4],.95,'wood',.5)
    # 黃銅格柵窗口
    W=21
    for x in(-W,W): K_.box(F,(x-2.2,x+2.2),(-9,-4.4),(Z,75),'dark',.9,edge='front');K_.box(F,(x-2.9,x+2.9),(-9.6,-3.8),(Z,Z+3),'brass',.6);K_.box(F,(x-2.9,x+2.9),(-9.6,-3.8),(72,74.6),'brass',.6);K_.cyl(F,(x,-4.2,Z+5),(x,-4.2,70),.8,'brass')
    K_.box(F,(-W-4,W+4),(-10,-3.2),(74.6,78),'wood',1.1,tex='PLANK');K_.box(F,(-W-4.6,W+4.6),(-10.4,-2.8),(77.6,79),'brass',.5)
    K_.planes(F,[(0,1,0),(0,-1,0),(.42,0,1),(-.42,0,1),(0,0,-1)],[-4,9,80.6,80.6,-79],(0,-6,83),24,'dark');K_.ball(F,(0,-3.9,81.8),2.2,'brass');[K_.pipe(F,[(s*3,-3.8,81.5),(s*8,-3.8,82.2),(s*11,-3.8,80.4),(s*15,-3.8,80.4)],1.0,'brass',.5) for s in(-1,1)]
    z0=56.5-drop*(56.5-Z-.4);z1=z0+18.5+(3.0*drop)
    for i in range(9): x=-16.8+i*4.2;K_.cyl(F,(x,-6.6,z0+.6),(x,-6.6,z1),.62,'brass') # 一根一根的格柵
    for z in(z0,z0+6.4,z0+12.8)+((z0+19.2,) if drop>.4 else ()): K_.box(F,(-W+2,W-2),(-7.5,-5.7),(z,z+1.3),'brass',.3)
    K_.box(F,(-W+2,W-2),(-7.9,-5.3),(z0-1.2,z0+1.6),'brass',.6,edge='front');K_.box(F,(-3,3),(-5.4,-4.4),(z0-.6,z0+.9),'dark')
    if drop>.3: # 上半截還有一片，拉下來之後整個窗口是關著的
        for i in range(9): x=-16.8+i*4.2;K_.cyl(F,(x,-7,max(z1,56)),(x,-7,74.6),.62,'brass')
        K_.box(F,(-W+2,W-2),(-7.8,-6.2),(63,64.3),'brass',.3)
    if drop>.9: # 拉到底，翻出一塊休息中的木牌
        z=54+1.5*s_(k*30)*(1-k)*4;[K_.cyl(F,(x*6,-5,z+9),(x*7.6,-4.6,z+3),.4,'steel') for x in(-1,1)];K_.box(F,(-10.5,10.5),(-5.4,-4.0),(z-6.5,z+4),'brass',.8,edge='front');K_.box(F,(-9.2,9.2),(-4.6,-3.5),(z-5.2,z+2.7),'dark',.4,edge='front');K_.box(F,(-6,6),(-3.8,-3.2),(z-1.6,z-.2),'paper')
    # 彎鐵架吊著三顆金球
    K_.pipe(F,[(W,-8.5,78),(W,-8.5,96),(W-2,-8.5,103),(W-8,-8.5,108),(W-16,-8.5,109.5),(2,-8.5,108.5),(-3,-8.5,105.5),(-3.6,-8.5,102.5),(-1,-8.5,101.6)],1.35,'iron',.95);K_.pipe(F,[(W,-8.5,90),(W-6,-8.5,93.5),(W-8.5,-8.5,99),(W-7,-8.5,103),(W-4.6,-8.5,101)],.95,'iron',.6);K_.ball(F,(W,-8.5,79),2.4,'brass')
    S=F.sub((4,-8.5,108.4),(0,1,0),.16*sway);K_.cyl(S,(0,0,0),(0,0,-6),.6,'iron')
    K_.pipe(S,[(-8.6,0,-7.4),(0,0,-5.6),(8.6,0,-7.4)],1.0,'iron');[K_.cyl(S,(x,0,-6.5),(x,0,z),.55,'iron') for x,z in((-8.6,-10),(8.6,-10),(0,-17))]
    for x,z in((-8.6,-14.4),(8.6,-14.4),(0,-22.6)): K_.ball(S,(x,0,z),5.4,'gold')
    # 兩端的絲絨墊子，空的
    pads=[]
    for s in(-1,1):
        C=F.sub((s*40.5,3,Z));K_.box(C,(-9.4,9.4),(-8.4,8.4),(0,1.4),'brass',.5);K_.box(C,(-8.6,8.6),(-7.6,7.6),(1,4.6),'velvet',1.6);K_.ball(C,(0,0,3.7),(7,7,2.2),'velvet');pads.append(C.p(0,0,6))
        for x in(-1,1):
            for y in(-1,1): K_.ball(C,(x*8.6,y*7.6,3),1.35,'gold')
    # 天平
    C=F.sub((-24.5,4,Z));K_.cyl(C,(0,0,0),(0,0,1.8),4.8,'brass',3.8);K_.cyl(C,(0,0,1.8),(0,0,17),1.05,'brass');K_.ball(C,(0,0,18),1.7,'brass');t=.30*tip;L=[V(s*6.8*c_(t),0,16.6+s*6.8*s_(t)) for s in(-1,1)];K_.cyl(C,L[0],L[1],.75,'brass')
    for q in L:
        for x in(-1,1): K_.cyl(C,q,q+V(x*2.8,0,-7.6),.32,'brass')
        K_.cyl(C,q+V(0,0,-8.6),q+V(0,0,-7.4),2.3,'brass',3.6)
    # 攤開的帳本、羽毛筆和墨水瓶
    C=F.sub((-9.5,7,Z),(0,0,1),.10);K_.box(C,(-8.4,8.4),(-5.4,5.4),(0,.9),'teal',.3)
    for s in(-1,1):
        K_.planes(C,[(s*.10,0,1),(s,0,0),(-s,0,0),(0,1,0),(0,-1,0),(0,0,-1)],[2.4,7.8,-.15,4.9,4.9,0],(s*4,0,1.2),7,'paper')
        for i in range(4): K_.box(C,(min(s*1.6,s*6.6),max(s*1.6,s*6.6)),(-3.3+i*2,-2.7+i*2),(1.6,2.35-.02*i),'ink')
    C=F.sub((16.5,8.5,Z));K_.cyl(C,(0,0,0),(0,0,3.4),2.5,'ink',2.1);K_.cyl(C,(0,0,3.4),(0,0,4.6),1.3,'brass');K_.pipe(C,[(0,0,4),(1.6,-1,10),(4.2,-2,15.5)],.5,'paper',.35);K_.planes(C,[(0,1,0),(0,-1,0),(.92,0,-.39),(-.92,0,.39),(.5,0,.86),(-.4,0,-.9)],[-.9,2.0,-.65,2.9,17.8,-9.6],(3,-1.5,12),9,'paper')
    # 按鈴
    push=ease(k,[0,.2,.4,.6,1],[0,1,.1,0,0]) if act=='ring' else 0;C=F.sub((5.5,9,Z));K_.cyl(C,(0,0,0),(0,0,1.3),4.1,'dark');K_.ball(C,(0,0,1.4),(3.5,3.5,3.2),'brass');K_.cyl(C,(0,0,4),(0,0,6.2-1.5*push),.6,'steel');K_.ball(C,(0,0,6.3-1.5*push),1.05,'steel')
    # 綠罩銀行燈
    C=F.sub((24.5,3,Z));K_.cyl(C,(0,0,0),(0,0,1.8),4.8,'brass',3.6);K_.cyl(C,(0,0,1.8),(0,-1.2,15),.95,'brass');K_.ball(C,(0,-1.2,15.6),1.6,'brass');K_.cyl(C,(-7,1.4,16.2),(7,1.4,16.2),4.0,'green')
    for x in(-7.4,7.4): K_.cyl(C,(x-.5,1.4,16.2),(x+.5,1.4,16.2),4.2,'brass')
    if on>.3: K_.box(C,(-6.6,6.6),(-1.6,4.6),(11.2,12.5),'lamp')
    K_.cyl(C,(4.5,2,12),(4.5,2,8.6),.35,'brass');K_.ball(C,(4.5,2,8.4),.8,'gold')
    for i,(x,y) in enumerate(((-14,21),(9,24),(30,20),(33,22),(-36,23))): (K_.coin(F,(x,y,1.6),.1*i,i,2.1) if i%2 else K_.box(F.sub((x,y,1.1),(0,0,1),.5*i),(-3.4,3.4),(-2,2),(0,.5),'paper'))
    spots=[(F.p(24.5,6,Z+11),58,(1,.74,.36),1.0*on),(F.p(24.5,14,Z+4),44,(.35,1,.5),.5*on)] if on>.05 else []
    A,N=K_.shoot(P,ox,oy,('brass','iron'),shine=(-.1+1.3*((k*1.0)%1) if act=='idle' else None),spots=spots,dim=1-.24*ease(k,[0,.3,.8,1],[0,.4,1,1]) if act=='gone' else 1.)
    e=lambda *q:(lambda p:(ox+p[0]-p[1],oy+(p[0]+p[1])/2-p[2]))(F.p(*q))
    if on>.3: # 燈罩自己透著綠光
        x,y=e(24.5,4.4,Z+16.2);v,u=np.mgrid[:P,:P]+.5;g=A[...,1];w=(np.abs(u-x)<11)&(np.abs(v-y)<8)&(g>A[...,0]*1.25)&(g>A[...,2]*1.08)&(A[...,3]>.98);A[w,:3]=np.clip(A[w,:3]*V(.46,.62,.52)+V(.02,.10,.05)*on,0,1);N[w]=0
    if act!='gone' or k<.4:
        for i in range(12 if act=='idle' else 18): # 灰塵慢慢飄，燈亮的時候看得到更多
            q=R.uniform(-1,1,3);t=(k+R.uniform())%1;x,y=e(q[0]*46,4+q[1]*8,Z+12+q[2]*9+14*(t-.5));b=s_(PI*t)
            if b>.45: dot(A,N,x+2*s_(a+i),y,(1,.93,.70) if act!='idle' else (.80,.78,.86),.75*b)
    if act in('idle','lit'):
        x,y=S.p(-6.8,5,-12.4)[:2]@V(1,-1)+ox,0;p=S.p(-6.8,5,-12.4);y=oy+(p[0]+p[1])/2-p[2];g=s_(PI*np.clip((k-.55)*5,0,1));twinkle(A,N,x,y,int(1+g*3)) if g>.3 else None
    if act=='ring':
        x,y=e(5.5,9,Z+7);r=4+k*17;v,u=np.mgrid[:P,:P]+.5 # 鈴聲：一圈一圈散開
        for r in(4+k*20,k*20-4):
            if r>3: w=np.abs(np.hypot((u-x)*.8,(v-y)*1.15)-r)<.62;w&=v<y+2;A[w,:3]=A[w,:3]*.3*(A[w,3:]>0)+V(1,.92,.6)*.7;A[w,3]=np.maximum(A[w,3],.9*(1-k*.7));N[w]=0
    p=pads[0];return tuple((np.clip(q,0,1)*255).astype('uint8') for q in(A,N))+(((p[0]-p[1])/2**.5,(p[0]+p[1])/2**.5,p[2]),)
def counter(act,k): return desk(act,k)
# ---------------------------------------------------------------- 烤成圖
# 圖格 (邊長, 腳底 x, 腳底 y)、動作表
S=dict(idle=(10,True),walk=(12,True),windup=(10,False),strike=(8,False),stagger=(6,False))
DESK=dict(idle=(8,True),lit=(8,True),ring=(6,False),gone=(12,False))
BOX=dict(idle=(1,True),shut=(8,True),shake=(8,True),open=(12,False))
ICE=dict(idle=(12,True),crack=(12,False),rest=(2,True))
MOBS=dict(
    signal=((92,46,78),S),gurney=((116,58,82),dict(S,strike=(10,True),tilt=(10,True))),parcel=((96,48,72),dict(S,shut=(10,True))),slips=((104,52,74),dict(S,cling=(10,True))),copier=((100,50,78),S),
    rider=((132,66,112),dict(S,idle=(2,True))),bud=((132,66,96),S),ball=((72,36,54),dict(S,blink=(10,True))),bird=((120,60,80),dict(S,fall=(8,False))),eyes=((132,66,92),dict(S,strike=(10,True))),
    amber=((192,96,156),ICE),amber_back=((192,96,156),ICE),
    counter=((176,86,134),DESK),
    **{n:((160,62,114),BOX) for n in('safe','safe_locks','safe_owner','safe_hot')})
PROPS=('amber','amber_back','safe','safe_locks','safe_owner','safe_hot','counter')
@functools.lru_cache(None)
def still(name,act,k): return globals()[name](act,k)
def frame(name,act,k,yaw,ss=4): return still(name,act,k) if name in PROPS else body(name,act,k,yaw,ss)
def body(name,act,k,yaw,ss):
    r,g,*m=globals()[name](act,k);keep=H.build,H.pose
    H.pose=lambda *_:({},g);H.build=lambda *_,**__:(r,m[0] if m else V(0,0,0),[])
    try: A,N,w=H.sprite(act,k,yaw,MOBS[name][0],ss=ss)
    finally: H.build,H.pose=keep
    if not m: return A,N
    if len(m)>1: n=H.turn(yaw,**g)[:9].reshape(3,3)@m[1];w=w if n@V(0,c_(PI/6),.5)>.25 else(w[0],w[1],-1) # 轉到背面，看不到
    return A,N,w
def bake(out,name):
    import bake_figures as B
    cell,acts=MOBS[name];B.OUT=Path(out);B.ONLY=[];bad=set()
    def draw(a,k,y):
        f=frame(name,a,k,y);h=f[0][...,3]>0
        if h[0].any() or h[-1].any() or h[:,0].any() or h[:,-1].any(): bad.add((a,round(k,2),round(y/PI*4)))
        return f
    if name in PROPS: single(Path(out),name,cell,acts,draw)
    else: B.sheet(name,list(cell),[(a,n,l,()) for a,(n,l) in acts.items()],draw)
    print(name,'碰到邊',sorted(bad))
    t=Path(out)/f'{name}.tres';t.write_bytes(t.read_bytes().replace(b'\r\n',b'\n'))
def single(out,name,cell,acts,draw,col=8):
    """不會轉身的東西只存一個方向（directions = 1），不然同一張圖要在顯示記憶體裡放八份。"""
    P=cell[0];fr=[];info={};lamps={}
    for a,(n,l) in acts.items():
        info[a]=[len(fr),n,l]
        for i in range(n):
            f=draw(a,i/n if l else i/max(n-1,1),0);fr.append(f[:2])
            if len(f)>2: lamps.setdefault(a,[]).append([round(float(v),1) for v in f[2]])
    r=-(-len(fr)//col);A=np.zeros((r*P,col*P,4),'uint8');N=np.zeros((r*P,col*P,3),'uint8')
    for i,(a,n) in enumerate(fr): y,x=i//col*P,i%col*P;A[y:y+P,x:x+P]=a;N[y:y+P,x:x+P]=n
    Image.fromarray(A).save(out/f'{name}.png');Image.fromarray(N).save(out/f'{name}_normal.png');j=lambda d:'{\n'+',\n'.join(f'"{k}": {json.dumps(v)}' for k,v in d.items())+'\n}'
    (out/f'{name}.tres').write_text(f'''[gd_resource type="Resource" script_class="FigureSheet" load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/topdown/figure_sheet.gd" id="1_sheet"]
[ext_resource type="Texture2D" path="res://art/figures/{name}.png" id="2_color"]
[ext_resource type="Texture2D" path="res://art/figures/{name}_normal.png" id="3_normal"]

[resource]
script = ExtResource("1_sheet")
color = ExtResource("2_color")
normal = ExtResource("3_normal")
cell = {P}
origin = Vector2({cell[1]}, {cell[2]})
columns = {col}
directions = 1
actions = {j(info)}
lamps = {j(lamps)}
''',encoding='utf-8');print(name,A.shape,len(fr))
if __name__=='__main__':
    for n in sys.argv[2:] or MOBS: bake(sys.argv[1],n)
