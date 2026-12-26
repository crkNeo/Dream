"""第六到第十晚的王。和 kings.py 一樣，每隻有自己的身體；動作名稱、格數和時間點沿用 boss.py，遊戲的招式才對得上。
stomp 在 0.60 到 0.64 落地，sweep 在 0.44 到 0.55 掃到，trip 的最後一格接 down，cower 從 bar 的第一格開始。
執行：python3 late_kings.py 輸出資料夾 hands、mishap、ground、lights 或 call"""
import math,sys,numpy as np
import boss,hero as H
V=H.V;c_,s_=math.cos,math.sin;PI=math.pi
WARM,CORE='ffc868','ffe7a8' # 破綻時透出來的光
# ---------------------------------------------------------------- 共用的小工具
def unit(v): v=np.array(v,float);return v/max(np.linalg.norm(v),1e-6)
def key(k,*frames):
    """關鍵格：(時間, 姿勢) 一格一格排好，每個數字各自平滑地過去。前一格沒寫到的沿用。"""
    full=[];last={}
    for t,p in frames: last={**last,**p};full.append((t,last))
    xs=[t for t,_ in full];out={}
    for n in full[0][1]:
        a=np.array([np.ravel(np.array(p[n],float)) for _,p in full]);v=[H.ease(k,xs,a[:,i]) if len(xs)>1 else a[0,i] for i in range(a.shape[1])];out[n]=v[0] if np.isscalar(full[0][1][n]) else V(*v)
    return out
def tube(r,g,P,ra,rb,col,**k):
    n=len(P)-1
    for i in range(n): r.cone(g,P[i],P[i+1],ra+(rb-ra)*i/n,ra+(rb-ra)*(i+1)/n,col,**k)
def quad(r,g,A,B,C,D,rad,col,n=7,**k):
    """歪著也可以的板子：從 AB 邊排到 DC 邊。"""
    A,B,C,D=(np.array(p,float) for p in(A,B,C,D))
    for i in range(n): u=i/(n-1);r.cone(g,A+(D-A)*u,B+(C-B)*u,rad,rad,col,k=rad*.8,**k)
def ring(r,g,c,e1,e2,R,w,col,n=16,**k):
    for i in range(n): a,b=i*2*PI/n,(i+1)*2*PI/n;r.cone(g,c+(e1*c_(a)+e2*s_(a))*R,c+(e1*c_(b)+e2*s_(b))*R,w,w,col,**k)
def turn(yaw,pitch=0,pivot=(0,0,0),roll=0,shift=(0,0,0),scale=1,spin=0):
    """和 hero.turn 一樣，多一個 spin：王自己在原地多轉的角度。"""
    m=H_TURN(0,pitch,pivot,roll,shift);R,T=m[:9].reshape(3,3),m[9:];c=V(*pivot);S=H_TURN(spin)[:9].reshape(3,3);T=c+S@(T-c);Z=H_TURN(yaw)[:9].reshape(3,3);return np.concatenate([(Z@S@R).ravel(),Z@T])
H_TURN=H.turn
# ---------------------------------------------------------------- 第六晚：還記得怎麼包花的手
SKIN,SKIN2,NAIL='b87d58','a86f4e','ecc3a4';RIB,RIB2='e9dff0','bfa6d6';LAV,LAV2,LAV3='8d74d8','a994ea','6b55b4';STEM='5f7d5a'
def bouquet(r,at,up,glow=0):
    u=unit(up);e=unit(np.cross(u,V(0,1,0)) if abs(u[1])<.9 else V(1,0,0));f=np.cross(u,e);p=lambda a,b,h:at+e*a+f*b+u*h
    for i in range(6): a=i*1.047;r.cone(2,p(2.4*c_(a),2.4*s_(a),0),p(1.0*c_(a),1.0*s_(a),14),1.1,1.1,STEM)
    r.cone(3,p(0,0,12),p(0,0,27),4.0,9.0,'e4d6bb',k=1);r.cyl(4,p(0,0,13.2),p(0,0,16.4),5.4,6.0,RIB2) # 包花紙和緞帶
    for s in(1,-1): r.cone(4,p(5,0,15),p(8,s*6,18),1.0,2.0,RIB2);r.cone(4,p(5,0,15),p(8.5,s*3,8),1.0,1.4,RIB2)
    for i in range(13): # 一穗一穗的薰衣草
        a=i*2.4;q=0 if i==0 else 3.2+1.35*(i%5);b=p(q*c_(a),q*s_(a),26);t=p(q*1.9*c_(a),q*1.9*s_(a),47-q*.9-(i%3)*2.4);m=(b+t)/2;c=(LAV,LAV2,LAV3)[i%3];g=5 if i%2 else 6;r.cone(g,b,m,2.0,2.9,c,k=.5);r.cone(g,m,t,2.9,1.1,LAV2 if i%3!=1 else 'c3b4f6',k=.5)
    if glow>.02: r.ell(28,p(0,0,34),(8*glow,8*glow,9*glow),WARM)
def hand(r,g,s,P,d,w,curl,spread,thumb,arm,phase,lift,ground):
    """一隻大手。P 掌心，d 手指方向，w 拇指那一側；curl 是手指彎多少。ground 為真時自己往上抬，讓最低的指尖剛好踩在地上。"""
    d=unit(d);w=unit(w-d*(w@d));n=s*np.cross(d,w);L=[];tips=[]
    for j in range(4): # 食指到小指：三節
        a=(1.5-j)*spread;b=unit(d*c_(a)+w*s_(a));l=(16.5,18.5,17,13.5)[j];K=P+d*(11.5-abs(j-1.2)*1.3)+w*(1.5-j)*7.4;ph=phase+j*2.1+(s>0)*1.57;c=curl[j if len(curl)>1 else 0]+lift*.42*s_(ph);x=max(0,c_(ph))*lift*.55
        q=[K];t=0
        for i,(m,o) in enumerate(((.62,1.0),(.95+x*.6,.88),(.5+x*.5,.66))): t+=c*m+(x*.25 if i==0 else 0);q.append(q[-1]+(b*c_(t)+n*s_(t))*l*o)
        L.append(q);tips.append(q[-1][2]-3.6)
    b0=P-d*7+w*10;T=[b0];t=0;b=unit(w*.75+d*.62+n*.35)
    for i,l in enumerate((14,13,9)): t=thumb*(.35,.75,1.2)[i];T.append(T[-1]+unit(b*(1-t*.4)+n*t*.7+(d*.5-w*.9)*t*.5)*l)
    tips.append(T[-1][2]-3.8);dz=V(0,0,-min(tips)*ground);P=P+dz;W=P-d*15
    for j,q in enumerate(L):
        q=[x+dz for x in q];r.cone(g,W,q[0],8.2,6.0,SKIN,k=4);G=g+1+j%2
        r.cone(G,q[0],q[1],5.6,4.8,SKIN,k=1.5);r.cone(G,q[1],q[2],4.9,4.2,SKIN,k=1.5);r.cone(G,q[2],q[3],4.2,3.4,SKIN,k=1.5);u=unit(q[3]-q[2]);o=unit(-n-u*(-n@u));r.ell(g+4,q[3]+o*2.5-u*.6,(2.4,2.4,2.0),NAIL);r.ell(G,q[1]-n*1.4,(4.5,4.5,4.0),SKIN2,k=2.4)
    T=[x+dz for x in T];r.cone(g,W,T[0],8.0,7.0,SKIN,k=4);r.cone(g+3,T[0],T[1],6.6,5.6,SKIN,k=2);r.cone(g+3,T[1],T[2],5.6,4.8,SKIN,k=2);r.cone(g+3,T[2],T[3],4.8,3.6,SKIN,k=2)
    f=unit(arm);r.cone(g,W,W+f*12,8.4,8.0,SKIN,k=4);r.cyl(g+3,W+f*15,W+f*22,9.6,11.4,'fbf4e2');r.cyl(g+1,W+f*20,W+f*36,10.2,12.4,'e2d6bc');r.cyl(g+4,W+f*35.4,W+f*36.6,10.4,10.6,'2a1c30') # 捲起來的袖子，裡面什麼都沒有
    # 手腕上綁著緞帶
    B=W+f*11;e=unit(np.cross(f,V(0,1,0)));h=np.cross(f,e);r.cyl(38-(s>0),B-f*2.4,B+f*2.4,9.6,9.8,RIB)
    o=unit(-e*.9+f*.2) if e[2]<0 else unit(e*.9+f*.2);K=B+o*10;G=38-(s>0)
    for z in(1,-1): r.cone(G,K,K+h*z*9+o*5,1.6,4.6,RIB,k=.5);r.cone(G,K,K+h*z*7-V(0,0,11)+o*2,1.4,2.4,RIB2 if z>0 else RIB)
    r.ell(G,K,(2.8,2.8,2.8),RIB2);return B,dz
def scissors(r,at,d,side,open_):
    """包花的大剪刀。d 是刀尖方向，side 是張開的方向。"""
    d,side=unit(d),unit(side)
    for z in(1,-1):
        a=open_*z;q=unit(d*c_(a)+side*s_(a));e=unit(side*c_(a)-d*s_(a));r.cone(32,at-q*4,at+q*17,3.6,3.4,'dfe6ee');r.cone(32,at+q*17,at+q*48,3.4,.8,'dfe6ee');c=at-q*16-e*z*1+e*z*-5;ring(r,33,c,q,e,6.4,1.9,'4f8f86',12);r.cone(33,at-q*3,at-q*10-e*z*3,2.2,2.0,'4f8f86')
    r.ell(34,at,(2.6,2.6,2.6),'8a94a2')
HOLD=dict(LP=V(-4,33,50),Ld=V(.86,.10,-.12),Lw=V(0,-1,.12),RP=V(-4,-33,50),Rd=V(.86,-.10,-.12),Rw=V(0,1,.12),Lc=.92,Rc=.92,sp=.30,th=.45,La=V(-.55,.12,.85),Ra=V(-.55,-.12,.85),fl=V(12,0,16),fu=V(.12,0,1),lift=0,gl=1,gr=1,glow=0,cut=0,open=.1,dz=0)
OPEN=dict(LP=V(6,45,54),Ld=V(-.05,.16,1),Lw=V(.1,-1,.1),RP=V(6,-45,54),Rd=V(-.05,-.16,1),Rw=V(.1,1,.1),Lc=.10,Rc=.10,sp=.34,th=.05,La=V(-.15,.1,-1),Ra=V(-.15,-.1,-1),fl=V(6,0,14),fu=V(.05,0,1),lift=0,gl=0,gr=0,glow=0,cut=0,open=.1,dz=0)
FLAT=dict(LP=V(0,30,9),Ld=V(1,-.10,.02),Lw=V(.1,1,.0),RP=V(0,-30,9),Rd=V(1,.10,.02),Rw=V(.1,-1,.0),Lc=.26,Rc=.26,sp=.24,th=.15,La=V(-1,.15,.28),Ra=V(-1,-.15,.28),fl=V(10,-25,19),fu=V(.10,1,.02),lift=0,gl=0,gr=0,glow=1,cut=0,open=.1,dz=0)
def hands(act,k):
    a=k*2*PI;s=s_
    if act=='idle': q=dict(HOLD,dz=1.2*s(a),fu=V(.12+.03*s(a),.05*s(a+1),1),Lc=.92+.03*s(a),Rc=.92+.03*s(a));ph=0
    if act=='walk': ph=2*a;b=2.0*s(2*a);q=dict(HOLD,lift=.75,LP=V(-2+6*s(a),31,46+b),RP=V(-2-6*s(a),-31,46-b),fl=V(12,1.5*s(a),18+abs(b)*.5),fu=V(.2,.10*s(a),1))
    if act=='run': ph=2*a;q=dict(HOLD,lift=1.35,LP=V(2+17*s(a),30,40),RP=V(2-17*s(a),-30,40),Ld=V(.86,.05,-.28),Rd=V(.86,-.05,-.28),La=V(-.95,.15,.55),Ra=V(-.95,-.15,.55),fl=V(8,2*s(a),22+3*abs(s(a))),fu=V(-.45,.15*s(a),1),gl=1,gr=1)
    if act in('trip','down'):
        ph=0;tip=dict(HOLD,LP=V(0,38,44),RP=V(0,-38,44),fl=V(12,-4,26),fu=V(.15,.35,1));side=dict(FLAT,LP=V(0,34,24),RP=V(0,-34,24),Ld=V(1,0,-.1),Rd=V(1,0,-.1),Lw=V(.0,-.05,1),Rw=V(.0,.05,1),glow=.2,fl=V(12,-18,24),fu=V(.1,.8,.6))
        q=key(1 if act=='down' else k,(0,HOLD),(.28,tip),(.62,side),(1,FLAT))
        if act=='down': b=.6*s(a);q.update(dz=b*.5,Lc=.26+.04*s(a),Rc=.26+.04*s(a+.6),glow=1+.10*s(a+1))
    if act=='bar': ph=0;q=key(k,(0,OPEN),(.5,dict(LP=V(8,40,34),RP=V(8,-40,34),Ld=V(.5,.1,.8),Rd=V(.5,-.1,.8),Lc=.3,Rc=.3,La=V(-.6,.1,-.6),Ra=V(-.6,-.1,-.6))),(1,dict(FLAT,glow=0,fl=V(14,0,2),fu=V(.05,0,1))))
    if act=='cower': ph=0;q=key(k,(0,OPEN),(1,dict(LP=V(4,23,28),RP=V(4,-23,28),Ld=V(.55,-.35,.75),Rd=V(.55,.35,.75),Lw=V(.75,.1,-.3),Rw=V(.75,-.1,-.3),Lc=.95,Rc=.95,sp=.05,th=.9,La=V(-1,.35,-.10),Ra=V(-1,-.35,-.10),fl=V(8,0,1))))
    if act=='stomp': # 兩手張到最開，合掌拍到地上
        ph=0;up=dict(LP=V(-4,46,68),RP=V(-4,-46,68),Ld=V(.10,.10,1),Rd=V(.10,-.10,1),Lw=V(-1,0,.1),Rw=V(-1,0,.1),Lc=.06,Rc=.06,sp=.26,th=.1,La=V(-.35,.25,-1),Ra=V(-.35,-.25,-1),gl=0,gr=0,fl=V(-12,0,14),fu=V(-.1,0,1))
        hit=dict(LP=V(26,10,12.5),RP=V(26,-10,12.5),Ld=V(1,-.06,-.02),Rd=V(1,.06,-.02),Lw=V(0,.10,1),Rw=V(0,-.10,1),Lc=.02,Rc=.02,sp=.10,La=V(-1,.25,.45),Ra=V(-1,-.25,.45),fl=V(-16,0,6),fu=V(-.3,0,1))
        q=key(k,(0,HOLD),(.34,up),(.52,dict(up,LP=V(-8,47,71),RP=V(-8,-47,71))),(.62,hit),(.78,hit),(1,HOLD))
    if act=='sweep': # 右手抄起剪刀，從右邊剪到左邊
        ph=0;ws=lambda e,R,z:dict(RP=V(c_(e)*R,s_(e)*R,z),Rd=V(c_(e),s_(e),-.05),Rw=V(-s_(e)*.2,c_(e)*.2,1),Rc=.9,Ra=V(-c_(e)*.8,-s_(e)*.8,.35),gr=0,cut=1,LP=V(-10,26,46),fl=V(-2,10,20))
        q=key(k,(0,dict(HOLD,cut=1)),(.20,dict(ws(-1.7,22,46),open=.35)),(.42,dict(ws(-1.75,24,30),open=.62)),(.56,dict(ws(.10,19,22),open=.5)),(.66,dict(ws(.95,18,22),open=.02)),(.80,dict(ws(1.0,19,24),open=.02)),(1,dict(HOLD,cut=1)))
    r=H.Rig();lz=V(0,0,q['dz']);L,_=hand(r,10,1,q['LP']+lz,q['Ld'],q['Lw'],(q['Lc'],),q['sp'],q['th'],q['La'],ph,q['lift'],q['gl']);R,_=hand(r,16,-1,q['RP']+lz,q['Rd'],q['Rw'],(q['Rc'],),q['sp'],q['th'] if q['cut']<.5 else .8,q['Ra'],ph,q['lift'],q['gr'])
    F=q['fl'];bouquet(r,F,q['fu'],q['glow']);T=F+unit(q['fu'])*15
    for A in(L,R): # 緞帶把花和兩隻手腕綁在一起，花才不會掉
        P=[A+(T-A)*u-V(0,0,min(12,.5*np.linalg.norm(T-A)*.5)*4*u*(1-u)) for u in np.linspace(0,1,7)];P=[V(p[0],p[1],max(p[2],1.6)) for p in P];tube(r,35,P,1.5,1.5,RIB2)
    if q['cut']>.5 and act=='sweep': d=unit(q['Rd']);w=unit(q['Rw']);n=-np.cross(d,w);scissors(r,q['RP']+lz+d*24+n*6,d,np.cross(d,V(0,0,1)),q['open'])
    return r,{}
# ---------------------------------------------------------------- 第七晚：已經發生的事
WOOD,WOOD2,FRAME,PANEL,BRASS,BRASS2,GLASS='c99a5e','a67a46','3f7f83','ecd9a4','d8ac58','a87f3a','2c3a66'
BALLS=('f4ead0','e9b84a','56a8a6','b59ae0','e58a4e','8fc46a','f4ead0')
def ladder(r,g,a,b,wa,wb,side,col,rungs=6):
    """一片梯子，a 是頂、b 是腳。"""
    e=unit(side)
    for s in(1,-1): r.cone(g,a+e*s*wa,b+e*s*wb,2.5,2.8,col)
    for i in range(rungs): u=(i+.6)/rungs;o=a+(b-a)*u;w=wa+(wb-wa)*u;r.cone(g+1,o-e*w,o+e*w,1.8,1.8,WOOD2 if col==WOOD else BRASS2)
def board(r,g,c,n,w,h,tilt,pattern):
    """招牌：c 中心，n 朝向（水平），tilt 歪多少。空白的，只有框、燈泡和一個大圖案。"""
    n=unit(V(n[0],n[1],0));e=V(-n[1],n[0],0);u=V(0,0,1)*c_(tilt)+e*s_(tilt);f=e*c_(tilt)-V(0,0,1)*s_(tilt);p=lambda x,y,d=0:c+f*x+u*y+n*d
    quad(r,g,p(-w,-h),p(w,-h),p(w,h),p(-w,h),1.7,FRAME,max(int(h*2/2.6),4));quad(r,g+1,p(-w+2.6,-h+2.6,1.1),p(w-2.6,-h+2.6,1.1),p(w-2.6,h-2.6,1.1),p(-w+2.6,h-2.6,1.1),1.2,PANEL,max(int(h*2/2),4))
    if pattern: # 一顆星
        for i in range(5): a=i*1.2566+PI/2;r.cone(22,p(0,0,2.4),p(8*c_(a),8*s_(a),2.3),2.3,.7,'d08a3c',k=.6)
    else:
        for y in(3.4,-.6,-4.4): r.cone(22,p(-w*.55,y,2.4),p(w*.55*(1 if y>0 else .3),y,2.4),.9,.9,'5a8f92')
    for i in range(5): r.ell(23,p(-w+i*w/2,h+1.2,.6),(1.6,1.6,1.6),'ffe9b0')
def mishap(act,k):
    a=k*2*PI;s=s_;L=72 # 每片梯子的長度
    ST=dict(f1=V(17,0,0),f2=V(-17,0,0),hz=0,ball=0,settle=0,head=V(0,0,0),la=V(6,30,62),ra=V(8,-30,58),ly=.35,ry=-.35,lt=.16,rt=-.24,pitch=0,roll=.05,piv=V(0,0,0),sh=V(0,0,0),spin=0,swing=0,glow=0,free=0,w=1.0)
    if act=='idle': q=dict(ST,ball=a,roll=.05+.035*s(a),pitch=.02*s(2*a),head=V(0,1.4*s(a+.6),0),lt=.16+.05*s(a+1),rt=-.24+.05*s(a+2))
    if act=='walk': st=19*s(a);q=dict(ST,f1=V(3+st,0,max(0,c_(a))*9),f2=V(-3-st,0,max(0,-c_(a))*9),ball=2*a,roll=.15*s(a),pitch=.07,head=V(0,-3*s(a),0),la=V(6-8*s(a),31,62+3*s(a)),ra=V(8+8*s(a),-31,58-3*s(a)),lt=.16+.14*s(a+1),rt=-.24+.14*s(a+1))
    if act=='run': st=27*s(a);q=dict(ST,f1=V(3+st,0,max(0,c_(a))*17),f2=V(-3-st,0,max(0,-c_(a))*17),ball=3*a,roll=.30*s(a),pitch=.30,spin=.16*s(a+.8),head=V(4,-6*s(a),0),la=V(-14-12*s(a),33,66+6*s(a)),ra=V(-14+12*s(a),-33,66-6*s(a)),lt=.5+.3*s(a+1),rt=-.5+.3*s(a+1),ly=.6,ry=-.6)
    if act=='stomp': # 先往後仰，整台往前倒，砸在地上，再自己彈起來
        q=key(k,(0,dict(ST,piv=V(17,0,0))),(.34,dict(pitch=-.30,la=V(-8,38,80),ra=V(-8,-38,80),lt=.8,rt=-.8,roll=0,sh=V(-6,0,0))),(.52,dict(pitch=-.26,sh=V(-16,0,0))),(.62,dict(pitch=1.32,sh=V(-46,0,2),la=V(22,36,66),ra=V(22,-36,66),lt=.1,rt=-.1,f2=V(-4,0,0),head=V(0,0,-2))),(.76,dict(pitch=1.26)),(1,dict(ST,piv=V(17,0,0))));q['ball']=k*9
    if act=='sweep': # 後面那片梯子整片抽起來，從右邊甩到左邊
        q=key(k,(0,ST),(.20,dict(f1=V(3,0,0),roll=.10,swing=-1.9,free=1,la=V(-4,32,70),spin=-.3)),(.42,dict(swing=-2.15,spin=-.5,roll=.16)),(.56,dict(swing=.15,spin=.1,roll=-.10)),(.68,dict(swing=1.25,spin=.45,roll=-.18)),(.80,dict(swing=1.35,spin=.45)),(1,dict(ST,swing=PI)));q['ball']=k*7
    BR=dict(ST,la=V(12,44,52),ra=V(12,-44,52),ly=0,ry=0,lt=.05,rt=-.05,f1=V(12,0,0),f2=V(-14,0,0),roll=0,w=1.45)
    if act=='bar': q=key(k,(0,BR),(.5,dict(la=V(12,38,40),ra=V(12,-38,40),lt=.25,rt=-.25)),(1,dict(la=V(9,29,22),ra=V(9,-29,22),lt=.12,rt=-.12,w=1.0,head=V(4,0,-1))));q.update(ball=1.2*c_(k*1.57),settle=k)
    if act=='cower': q=key(k,(0,BR),(1,dict(la=V(17,11,60),ra=V(19,-11,56),lt=.3,rt=-.3,ly=.1,ry=-.1,f1=V(26,0,0),f2=V(-26,0,0),pitch=-.08,w=1.0,head=V(-2,0,-3))));q['ball']=.5*s(k*14)
    if act in('trip','down'): # 腳一滑，整台散開：梯子攤平，玻璃球滾到前面，號碼球沉下去不轉了
        w=k;q=key(1 if act=='down' else k,(0,ST),(.28,dict(f1=V(28,0,0),f2=V(-26,0,0),roll=.22,la=V(10,38,72),ra=V(8,-36,74),lt=.7,rt=-.7)),(.66,dict(f1=V(52,0,0),f2=V(-52,0,0),roll=.04,la=V(8,44,14),ra=V(-6,-46,16),lt=1.1,rt=-1.2,settle=.7,glow=.6)),(1,dict(f1=V(70.4,0,0),f2=V(-70.4,0,0),roll=0,la=V(16,42,9),ra=V(-40,-36,9),lt=1.45,rt=-1.5,ly=.9,ry=-1.2,settle=1,glow=1)))
        q['ball']=2.2*H.ease(1 if act=='down' else k,[0,.7,1],[0,1,1])
        if act=='down': q['glow']=1+.12*s(a)
    r=H.Rig();f1,f2=q['f1'],q['f2'];reach=lambda f:math.sqrt(max(L*L-f[0]**2,9**2));hz=min(reach(f1)+f1[2],reach(f2)+f2[2])
    if q['free']>.02: hz=reach(f1)*q['free']+hz*(1-q['free'])
    T=V(0,0,hz);G=2 # 兩片梯子，頂端用鉸鏈接著
    ladder(r,1,T+V(1.5,0,0),V(f1[0],0,f1[2]+2),10,17,(0,1,0),WOOD)
    sw=q['swing'] if act=='sweep' else PI;fr=q['free'];d=V(c_(sw),s_(sw),0);b2=V(f2[0],0,f2[2]+2)*(1-fr)+(T*V(1,1,.55)+d*L)*fr;t2=(T+V(-1.5,0,0))*(1-fr)+(T*V(1,1,.62)+d*10)*fr;side=V(0,1,0)*(1-fr)+(V(-d[1],d[0],0)*(1 if d[0]>0 else -1)+V(0,0,.7))*fr;ladder(r,3,t2,b2,10,16,side,BRASS)
    for s2,f in((1,f1),(1,f2)):
        for y in(17,-17):
            if f is f1 or fr<.02: r.ell(5,V(f[0],y,f[2]+2),(4.4,3.4,2.4),'4a3b46')
    low=max(0,1-hz/40);r.box(6,T+V(0,0,3),(8,12,3.4),.8,FRAME) # 台座
    if low<.4: # 掛在前面的夾板招牌
        m=V(f1[0]*.32,0,hz*.68);u=unit(T-V(f1[0],0,f1[2]));p=lambda y,z:m+V(4,y,0)+u*z;quad(r,7+2,p(-11,-13),p(11,-13),p(10,13),p(-10,13),1.6,FRAME,9);quad(r,8,p(-9,-10.6)+V(1.3,0,.5),p(9,-10.6)+V(1.3,0,.5),p(8,10.6)+V(1.3,0,.5),p(-8,10.6)+V(1.3,0,.5),1.2,PANEL,9)
        for i in range(3): r.ell(22,p(0,6-i*6)+V(2.8,0,1),(1.5,2.4,2.4),BALLS[(i+1)%6])
    # 頭：裝滿號碼球的玻璃球
    C=T+V(0,0,31)+q['head']+V(6,-42,0)*low-V(0,0,14*low);RR=25;C[2]=max(C[2],RR+1)
    r.ell(12,C,(20,20,20),GLASS);yb=(1-low)
    r.cyl(6,C-V(0,0,RR+2),C-V(0,0,RR-4),10,8.5,BRASS);r.cyl(6,C+V(0,0,RR-2),C+V(0,0,RR+3),7,6,BRASS);r.cone(6,C+V(0,0,RR+3),C+V(0,0,RR+7),3,2,BRASS2)
    n=26;st=q['settle'];t=q['ball']
    for i in range(n): # 號碼球：平常一直翻，停下來就沉到下半邊
        h=1-2*(i+.5)/n;ph=i*2.39996+t*(1 if i%2 else -1 if act in('walk','run') else 1);v=V(math.sqrt(1-h*h)*c_(ph),math.sqrt(1-h*h)*s_(ph),h);b=t*(.5 if i%3 else -.8);v=V(v[0]*c_(b)-v[2]*s_(b),v[1],v[0]*s_(b)+v[2]*c_(b));z=-.98+.98*(v[2]+1)*.5;m=math.sqrt(max(1-z*z,0))/max(math.hypot(v[0],v[1]),.05);v=v*(1-st)+V(v[0]*m,v[1]*m,z)*st;v=unit(v)
        o=C+v*17.4;c=BALLS[i%7];r.ell(13+i%3,o,(6.0,6.0,6.0),c);r.ell(16,o+v*4.9,(1.7,1.7,1.7),'4a4260')
    for e1,e2 in((V(0,1,0),V(0,0,1)),(V(1,0,0),V(0,0,1)),(V(1,0,0),V(0,1,0))): ring(r,17,C,e1,e2,RR,.95,BRASS2 if e2[2]<.5 else BRASS,22)
    for x,z,w in((.62,.66,2.6),(.44,.80,1.6)): r.ell(18,C+unit(V(x,.35,z))*23.6,(w,w,w),'eef6ff') # 玻璃反光
    if q['glow']>.02: g=q['glow'];r.ell(28,C+V(0,0,3),(21.5*min(g,1.05),21.5*min(g,1.05),16),WARM)
    # 手：兩片招牌，掛在歪掉的鐵管上
    for s2,h,yw,tl,g in((1,q['la'],q['ly'],q['lt'],10),(-1,q['ra'],q['ry'],q['rt'],20)):
        S=T+V(0,s2*10,2);h=V(*h)*V(1,1,1);h[2]=max(h[2]+min(hz-70,0)*(0 if low>0 else 1),7);el=(S+h)/2+V(-7,s2*5,-3)*(1-low);r.cone(19,S,el,2.2,2.0,BRASS2);r.cone(19,el,h-V(4,0,0),2.0,2.0,BRASS2);r.ell(19,el,(3,3,3),BRASS);board(r,g if s2>0 else 24,h,V(c_(yw),s_(yw),0),15*(1+.12*(q['w']-1)),12*q['w'],tl,s2>0)
    return r,dict(pitch=q['pitch'],pivot=q['piv'],roll=q['roll'],shift=q['sh'],spin=q['spin'])
# ---------------------------------------------------------------- 第八晚：地面
ROAD,ROAD2,CURB,CURB2,EARTH,EARTH2,PAINT='565b72','4a4f66','a9a7b4','8c8a9a','5e4436','7a5a44','e4e0d2'
def ground(act,k):
    """一整塊路面。p 是側面看過去的六個點，從路尾排到掀起來的那一端；路燈插在第 lu 成的地方。"""
    a=k*2*PI;s=s_
    P=lambda *q:{f'p{i}':V(x,0,z) for i,(x,z) in enumerate(q)}
    # 前端要垂到爪子碰得到地，從正面看才不會像浮著
    ST=dict(P((-60,3),(-46,14),(-30,46),(-8,78),(22,78),(45,33)),paw=1.35,lt=-.42,ly=.75,lb=.9,glow=0,lu=.34,spin=0,sh=V(0,0,0),wide=1.0)
    if act=='idle': b=s(a);q={**ST,**P((-60,3),(-46,14+b),(-30,46+2*b),(-8,78+3*b),(22+b,78+3*s(a-.5)),(45+b,33+1.5*s(a-.9)))};q['lt']=-.42+.04*s(a+1)
    if act=='walk': f=lambda i,m:m*s(a-i*1.15);q={**ST,**P((-58+8*s(a),3+max(0,6*c_(a))),(-42+6*s(a-.6),14+f(0,8)),(-24+3*s(a-1),42+f(1,9)),(-2,70+f(2,8)),(27+4*s(a+2),72+f(3,7)),(48+7*s(a+2),33+max(0,f(4,14))))};q['lt']=-.42+.14*s(a+.5)
    if act=='run': f=lambda i,m:m*s(a-i*1.3);q={**ST,**P((-66,3+max(0,f(0,7))),(-44,12+f(1,9)),(-18,28+f(2,10)),(10,46+f(3,10)),(38,52+f(4,7)),(60,32+f(5,7)))};q.update(paw=1.5,lt=-.9+.12*s(a))
    if act=='stomp': # 拱得高高的，整片砸平
        up=P((-30,3),(-34,26),(-26,58),(-4,86),(24,90),(42,70));hit=P((-58,3),(-36,3),(-10,3.5),(16,3.5),(44,3),(68,3))
        q=key(k,(0,ST),(.36,{**up,'paw':1.5,'lt':-.7}),(.52,{**P((-26,3),(-34,28),(-28,62),(-6,90),(22,94),(42,76)),'lt':-.8}),(.62,{**hit,'paw':1.2,'lt':.25}),(.70,{**P((-58,3),(-36,8),(-10,12),(16,9),(44,5),(68,3)),'lt':-.1}),(.78,hit),(1,ST))
    if act=='sweep': # 身體壓低，用斷掉的路燈從右邊掃到左邊
        lo=P((-54,3),(-38,12),(-18,30),(4,40),(26,36),(38,20))
        q=key(k,(0,ST),(.20,{**lo,'lt':1.25,'ly':-1.9,'lb':.2,'lu':.52}),(.42,dict(ly=-2.25,lt=1.32,spin=-.25)),(.56,dict(ly=.1,spin=.05,lt=1.42)),(.68,dict(ly=1.35,spin=.25)),(.80,dict(ly=1.45)),(1,ST))
    WALL=dict(P((-26,3),(-8,8),(2,30),(4,54),(4,78),(8,98)),paw=1.0,lt=-.55,ly=0,lb=.9,glow=0,lu=.42,spin=0,sh=V(0,0,0),wide=1.28)
    if act=='bar': q=key(k,(0,WALL),(.5,{**P((-40,3),(-20,10),(0,28),(12,46),(24,56),(36,56)),'wide':1.1,'lt':-.4}),(1,{**P((-58,3),(-36,8),(-12,17),(14,20),(38,13),(58,4)),'wide':1.0,'lt':-.12,'lb':.5}))
    if act=='cower': q=key(k,(0,WALL),(1,{**P((-34,3),(-36,22),(-22,42),(2,46),(20,32),(16,12)),'wide':.85,'paw':.4,'lt':-1.1}))
    if act in('trip','down'): # 站不住，一點一點平下去，變回普通的路。燈亮了
        FL={**P((-64,3),(-39,3),(-13,3),(13,3),(39,3),(64,3)),'paw':0,'lt':0,'lb':.12,'lu':.40,'glow':1}
        q=key(1 if act=='down' else k,(0,ST),(.26,{**P((-52,3),(-40,22),(-22,54),(0,78),(24,82),(42,66)),'lt':-.55}),(.62,{**P((-60,3),(-38,14),(-12,24),(14,20),(38,7),(58,3)),'paw':.5,'glow':.35,'lt':-.2}),(1,FL))
        if act=='down': b=.5+.5*s(a);q.update(p2=V(-13,0,3+1.6*b),p3=V(13,0,3+1.6*b),glow=1+.10*s(a+.6))
    r=H.Rig();C=[q[f'p{i}'] for i in range(6)];xs=np.linspace(0,1,6);at=lambda u:V(H.ease(u,xs,[p[0] for p in C]),0,max(H.ease(u,xs,[p[2] for p in C]),3))
    # 照長度平均切，陡的地方才不會裂成一條一條
    M=32;fine=np.array([at(u) for u in np.linspace(0,1,241)]);far=np.r_[0,np.cumsum(np.linalg.norm(np.diff(fine,axis=0),axis=1))];pts=[V(*(np.interp(g,far,fine[:,j]) for j in range(3))) for g in np.linspace(0,far[-1],M)];tan=[unit(pts[min(i+1,M-1)]-pts[max(i-1,0)]) for i in range(M)];nor=[V(-t[2],0,t[0]) for t in tan];w=lambda i:(31+8*(i/(M-1))*min(pts[i][2]/50,1))*q['wide']
    jag=lambda i,m:2.2*s_(i*2.7+m)+1.6*s_(i*5.1+m*2)
    for i in range(M):
        p,n=pts[i],nor[i];h=w(i);end=2.5*(i in(0,M-1));r.cyl(1+i//8%2,p-V(0,h-end,0),p+V(0,h-end,0),3.6,3.6,ROAD if i//8%2 else ROAD2,k=2.5)
        d=p-n*5.2
        if d[2]>5 or p[2]>8: r.cone(3,V(d[0],-h+4+jag(i,1),max(d[2],3.4)),V(d[0],h-4+jag(i,2),max(d[2],3.4)),4.2,4.2,EARTH,k=3);
        if (d[2]>8) and i%2==0:
            for m in range(4): r.ell(4,p-n*(9+(m*i)%3)+V(0,(m-1.5)*15*q['wide']+jag(i,m)*2.4,0),(3.2,3.8,3.2),(EARTH2,'8f8478','6b4d3b')[(i//2+m)%3])
        for z in(1,-1): # 路邊石：一塊一塊的
            if i%4!=3: r.cyl(5 if i//4%2 else 6,p+n*1.0+V(0,z*(h+3.5),0),p+n*1.0+V(0,z*(h-2.5),0),4.6,4.6,CURB if i//4%2 else CURB2,k=1.5)
        if i%8 in(2,3,4,5): r.cyl(7,p+n*.75-V(0,2.8,0),p+n*.75+V(0,2.8,0),3.6,3.6,PAINT,k=1.5) # 中間的分隔線
    for y0,i0,sg in((-17,6,1),(16,15,-1),(-14,23,1)): # 裂縫
        for j in range(4): i=i0+j;A=pts[i]+nor[i]*3.5+V(0,y0+sg*j*3.4+(j%2)*4,0);B=pts[i+1]+nor[i+1]*3.5+V(0,y0+sg*(j+1)*3.4+((j+1)%2)*4,0);r.cone(8,A,B,.75,.75,'2b2c3e')
    i=9;ring(r,9,pts[i]+nor[i]*3.5+V(0,20,0),tan[i],V(0,1,0),6.2,.9,'363a50',12) # 人孔蓋
    if q['paw']>.05: # 掀起來那一端：破口的碎塊，兩邊往前伸，像爪子
        e,t,n=pts[-1],tan[-1],nor[-1];D=unit(t*.8-n*.2)
        for m in range(7):
            y=(m-3)*11*q['wide'];L=(16 if m in(0,6) else 11 if m in(1,5) else 4+3*(m%2))*q['paw'];o=e+V(0,y,0);g=(11,12)[m%2]
            f=o+D*L-n*L*.30;f[2]=max(f[2],2.4);r.cone(g,o-D*2,f,5.4,2.0,(ROAD2,ROAD)[m%2],k=1);r.cone(13,o-n*4-D*2,f-n*2.2-D*2+V(0,0,0),3.6,1.6,EARTH2)
    for i0,y0,y1,rr,c in((20,-33,20,2.6,'7f96a0'),(12,-6,33,2.2,'8f7a4e')): # 埋在路面底下的水管
        i=i0;p=pts[i]-nor[i]*10
        if p[2]>rr+2 and pts[i][2]>16: r.cyl(18,p+V(0,y0*q['wide'],0),p+V(0,y1*q['wide'],0),rr,rr,c);r.cyl(18,p+V(0,(y0+y1)/2-2.5,0),p+V(0,(y0+y1)/2+2.5,0),rr+1.2,rr+1.2,c)
    # 插在背上、斷掉的路燈
    u=q['lu'];i=int(round(u*(M-1)));b=pts[i]+nor[i]*2;lt,ly=q['lt'],q['ly'];d=unit(V(s_(lt)*c_(ly),s_(lt)*s_(ly),c_(lt)));e=unit(V(c_(lt)*c_(ly),c_(lt)*s_(ly),-s_(lt)));lb=q['lb']
    r.cyl(14,b-d*2,b+d*5,6.4,5.0,'39455c');m1=b+d*36;r.cone(14,b+d*4,m1,2.7,2.3,'4d5f78');d2=unit(d*c_(lb)+e*s_(lb));m2=m1+d2*20;r.cone(15,m1,m2,2.3,2.1,'4d5f78');r.ell(15,m1,(3.2,3.2,3.2),'39455c')
    d3=unit(e*c_(lb*1.2)-d*s_(lb*1.2)*.9);m3=m2+d3*13;r.cone(15,m2,m3,2.1,2.0,'4d5f78');dn=unit(np.cross(d3,np.cross(d,e)));dn=dn if dn[2]<0 else -dn;H0=m3+d3*5
    r.cone(16,m3,H0+d3*5,5.2,5.8,'39455c',k=1);g=q['glow'];r.ell(28 if g>.3 else 17,H0+dn*4.2,(5.6,5.6,4.6),CORE if g>.3 else 'a9bccd')
    return r,dict(spin=q['spin'],shift=q['sh']),H0+dn*4.2
# ---------------------------------------------------------------- 第九晚：以為還很遠
VAN,VAN2,CHROME,DARK,SCREEN='64799a','4a5d7c','c3c9d4','232838','33486a';BEAM,OFF='fff4dc','8e9bab'
def lights(act,k):
    """只有車頭：兩盞大燈、一片擋風玻璃。後面沒有車廂，一條一條散進黑暗裡；方向盤後面沒有人。"""
    a=k*2*PI;s=s_
    ST=dict(l=1.0,m=1.0,z=0,pitch=0,roll=0,spin=0,sh=V(0,0,0),piv=V(-8,0,12),wh=0,tail=1.0,glow=0,st=0,wave=0)
    if act=='idle': q=dict(ST,z=.7*s(2*a),roll=.012*s(3*a),pitch=.012*s(a),wave=a)
    if act=='walk': q=dict(ST,z=1.0*s(2*a),roll=.05*s(a),pitch=.03*s(2*a),wh=a,wave=a,tail=1.25,st=.25*s(a))
    if act=='run': q=dict(ST,z=1.2*abs(s(a)),pitch=-.07+.05*s(a),roll=.03*s(a),wh=3*a,wave=2*a,tail=1.7)
    if act=='stomp': q=key(k,(0,ST),(.36,dict(pitch=-.72,sh=V(-2,0,-10),tail=.8)),(.52,dict(pitch=-.88,sh=V(-6,0,-11))),(.62,dict(pitch=.10,sh=V(10,0,0),z=-3,tail=1.7)),(.72,dict(pitch=-.12,z=0)),(.84,dict(pitch=.03)),(1,ST));q.update(wh=k*9,wave=k*9)
    if act=='sweep': q=key(k,(0,ST),(.22,dict(spin=-.95,roll=-.08,sh=V(-6,0,0))),(.42,dict(spin=-1.25,roll=-.12,sh=V(-12,0,0))),(.56,dict(spin=.30,roll=.22,sh=V(8,0,0),tail=1.9)),(.68,dict(spin=1.15,roll=.16)),(.80,dict(spin=1.2,roll=-.03,tail=1.0)),(1,ST));q.update(wh=k*12,wave=k*9)
    SIDE=dict(ST,spin=PI/2,piv=V(0,0,4),sh=V(10,0,0))
    if act=='bar': q=key(k,(0,SIDE),(.55,dict(l=.75,m=.75)),(1,dict(spin=.35,sh=V(-6,0,0),l=.36,m=.36,pitch=.05,z=-2)));q['wave']=k*4
    if act=='cower': q=key(k,(0,SIDE),(1,dict(spin=2.35,sh=V(-20,0,0),roll=-.10,pitch=.08,z=-3,l=.45,m=.45,tail=.7)));q.update(wave=k*5,wh=-k*3)
    if act in('trip','down'): # 煞不住，車頭往下一沉；車燈先熄一盞，再熄一盞，車裡的小燈亮起來
        q=key(1 if act=='down' else k,(0,ST),(.22,dict(pitch=.20,sh=V(8,0,0),l=1.0,m=1.0)),(.42,dict(pitch=.05,l=.1,m=.9)),(.60,dict(l=0,m=.95,z=-3,pitch=.12)),(.82,dict(m=.05,z=-5,roll=.05,glow=.5)),(1,dict(m=0,glow=1,tail=.6,pitch=.14,z=-6,sh=V(4,0,0))));q['wave']=k*2*PI
        if act=='down': q.update(glow=1+.08*s(a),z=-6+.3*s(a))
    r=H.Rig();Z=V(0,0,q['z']);p=lambda x,y,z:V(x,y,z)+Z
    # 車身：下半、引擎蓋、柱子、一小截車頂
    r.box(1,p(10,0,23),(21,28,8),4,VAN,k=3);r.box(1,p(-4,0,36),(10,27,8),4,VAN,k=4);quad(r,1,p(8,-26,43),p(8,26,43),p(30,25,34),p(30,-25,34),4,VAN,7);r.box(2,p(9,0,14.5),(24,30.5,1.8),1.2,VAN2)
    quad(r,3,p(10,-25,46),p(10,25,46),p(-5,21,74),p(-5,-21,74),1.6,SCREEN,14)
    for y in(1,-1): r.cone(4,p(11,y*27.5,45),p(-5,y*23.5,76),2.8,2.6,VAN,k=1)
    quad(r,5,p(-5,-22,76),p(-5,22,76),p(-10,22,77),p(-10,-22,77),2.6,VAN,4);r.cone(5,p(-4,-23,76.5),p(-4,23,76.5),2.6,2.6,VAN,k=1);r.cone(4,p(11.5,-26,44),p(11.5,26,44),2.0,2.0,VAN2)
    n=unit(V(28,0,15));G=lambda y,h,d=1.9:p(10-15*h,y*(1-.16*h),46+28*h)+n*d # 玻璃上的點
    r.cone(6,G(-17,.18),G(-9,.86),1.5,1.5,'7f9cc4');r.cone(6,G(-11,.12),G(-4,.76),.9,.9,'7f9cc4')
    if q['glow']>.02: g=min(q['glow'],1.1);quad(r,28,G(-17,.12,1.3),G(17,.12,1.3),G(17,.12+.72*g,1.3),G(-17,.12+.72*g,1.3),1.5,WARM,11)
    ring(r,7,G(11,.16,2.8),V(0,1,0),unit(V(-15,0,28)),7,1.1,'151a28',14);r.cone(7,G(4.4,.16,2.8),G(17.6,.16,2.8),1.0,1.0,'151a28')
    for y in(-20,2): r.cone(8,G(y,.02,2.8),G(y+15,.30,2.8),.85,.7,DARK) # 雨刷
    # 水箱罩、保險桿、空白的車牌
    r.box(9,p(34.4,0,25),(1.0,9.5,5.5),1,DARK)
    for i in range(3): r.cone(10,p(36.2,-9,21.4+i*3.6),p(36.2,9,21.4+i*3.6),.95,.95,CHROME)
    r.cone(11,p(36,-31,12),p(39,-14,12),3.4,3.6,CHROME,k=1);r.cone(11,p(39,-14,12),p(39,14,12),3.6,3.6,CHROME,k=1);r.cone(11,p(39,14,12),p(36,31,12),3.6,3.4,CHROME,k=1);r.box(12,p(43,0,12.6),(.5,7,3),.4,'e6e2d4')
    for y,v in((1,q['l']),(-1,q['m'])): # 兩盞大燈
        c=p(34,y*20.5,29);r.cyl(13 if y>0 else 14,c-V(7,0,0),c+V(4.4,0,0),11.5,15,CHROME);on=v>.5;mix=''.join(f'{int(int(OFF[i:i+2],16)+(int(BEAM[i:i+2],16)-int(OFF[i:i+2],16))*min(max(v,0),1)):02x}' for i in(0,2,4));r.ell((28 if y>0 else 31) if on else (15 if y>0 else 16),c+V(4,0,0),(5.4,12.6,12.6),mix)
        if not on: r.ell(17,c+V(8.4,3.4,4.4),(1.4,2.6,2.2),'d5deea')
        r.cone(18,p(8,y*27,47),p(9,y*35,51),1.2,1.2,DARK);r.box(18,p(9,y*37,54),(1.4,3.4,5.6),1,VAN2) # 後照鏡
        W=V(17+4*q['st']*0,y*29,11);r.cyl(19 if y>0 else 20,W-V(0,5,0),W+V(0,5,0),11,11,'1f222e');r.cyl(21 if y>0 else 22,W+V(0,y*4.6,0),W+V(0,y*5.8,0),6,5.6,CHROME)
        for i in range(3): t=q['wh']+i*2.094;r.ell(23,W+V(4.2*c_(t),y*5.9,-4.2*s_(t)),(1.5,.8,1.5),DARK)
    # 後面沒有車廂：一條一條散掉
    for i in range(26):
        y=(-27+54*((i*7)%26)/25);z=15+58*((i*11)%26)/25;L=(17+10*((i*3)%5)/2)*q['tail'];w=2.5*s_(q['wave']+i*1.7);b=p(-9 if z<46 else min(-3-15*(z-46)/28,-6),y*(1-.14*(z>46)),z);m=b+V(-L*.5,w*.6,1.5+w*.4);e=b+V(-L,w*1.4,3+w);r.cone(24+i%3,b,m,6.6,4.4,(VAN2,'3d4a66','2c3046')[i%3],k=1.5);r.cone(24+i%3,m,e,4.4,.6,('3d4a66','2c3046','262338')[i%3],k=1.5)
    return r,dict(pitch=q['pitch'],roll=q['roll'],pivot=q['piv'],shift=q['sh'],spin=q['spin']),p(42,0,29)
# ---------------------------------------------------------------- 第十晚：響個不停的電話
BAKE,BAKE2,BAKE3,DIAL,PLATE='56628c','414b6e','7c89b8','d8ac58','f2ead6'
def coil(r,g,A,B,sag,n=22,w=3.5):
    """捲線：一節粗一節細，縮小以後看起來就是捲的。"""
    P=[A+(B-A)*u-V(0,0,sag*4*u*(1-u)) for u in np.linspace(0,1,n)]
    for i,p in enumerate(P): p=V(p[0],p[1],max(p[2],w));r.ell(g+i%2,p,(w,w,w) if i%2 else (w*.72,)*3,BAKE3 if i%2 else BAKE2)
def handset(r,c,ax,nn):
    ax=unit(ax);nn=unit(nn-ax*(nn@ax));p=lambda t,h:c+ax*t*1.16-nn*h
    P=[p(t,6.5-6.5*(t/21)**2) for t in np.linspace(-21,21,8)];tube(r,30,P,6.2,6.2,BAKE,k=1.5)
    for t in(21,-21): r.cyl(32,p(t,4.5),p(t,-5.5),9.2,11.8,BAKE);r.cyl(33,p(t,-5.2),p(t,-7.0),10,9.2,BAKE3);r.ell(34,p(t,-6.6),(4.4,4.4,4.4),BAKE2)
    r.cone(35,p(-7,11.6),p(7,11.6),1.5,1.5,'a4b0da')
def call(act,k):
    """站起來的老電話。右手是話筒，左手是插頭，中間都是捲線。"""
    a=k*2*PI;s=s_;N=V(1,0,0)
    ST=dict(z=0,pitch=0,roll=0,spin=0,sh=V(0,0,0),f=V(0,0,0),fz=V(0,0,0),RH=V(14,-46,50),ax=V(.15,-.12,1),nn=V(1,.6,0),LH=V(14,44,40),ld=V(.4,.3,-.6),sg=9,dl=0,glow=0,sit=0,tr=0)
    if act=='idle': j=s(4*a)*(1 if k<.5 else .25);q=dict(ST,roll=.035*j,z=1.0*abs(j),RH=V(14,-46+1.5*j,50+2*s(a)),LH=V(14,44+1.5*j,40+2*s(a+1)),dl=.12*j,tr=s(a)) # 響一陣、停一下
    if act=='walk': q=dict(ST,roll=.11*s(a),pitch=.05,z=2.4*abs(s(a)),f=V(9*c_(a),-9*c_(a),0),fz=V(max(0,s(a))*7,max(0,-s(a))*7,0),RH=V(14-9*s(a),-46,48+4*s(a)),LH=V(14+9*s(a),44,40-4*s(a)),dl=.25*s(a),tr=s(a))
    if act=='run': q=dict(ST,roll=.09*s(a),pitch=.38,z=5*abs(s(a)),f=V(17*c_(a),-17*c_(a),0),fz=V(max(0,s(a))*13,max(0,-s(a))*13,0),RH=V(-26-5*s(a),-40,54+6*s(a)),ax=V(1,.2,.35),nn=V(0,.2,-1),LH=V(-32+5*s(a),40,44-6*s(a)),ld=V(-1,.2,-.2),sg=3,dl=a,tr=s(a)*2.2)
    if act=='stomp': q=key(k,(0,ST),(.34,dict(RH=V(-14,-18,104),ax=V(.2,1,.25),nn=V(1,0,-.2),LH=V(-6,48,52),ld=V(-.3,.8,.3),pitch=-.20,sg=2)),(.52,dict(RH=V(-22,-14,112),pitch=-.28,z=2)),(.62,dict(RH=V(56,-2,12),ax=V(.1,1,0),nn=V(0,0,-1),LH=V(-12,46,60),pitch=.28,z=0,sg=-6)),(.76,dict(RH=V(55,-2,13),pitch=.22)),(1,ST));q['dl']=k*5
    if act=='sweep':
        w=lambda e,R,z:dict(RH=V(c_(e)*R,s_(e)*R,z),ax=V(c_(e),s_(e),.05),nn=V(-s_(e),c_(e),0))
        q=key(k,(0,ST),(.20,dict(w(-1.75,50,56),spin=-.25,sg=3)),(.42,dict(w(-2.1,56,46),spin=-.42,roll=.08,sg=2)),(.56,dict(w(.05,60,22),spin=.10,roll=-.04,sg=0)),(.68,dict(w(1.15,57,22),spin=.38,roll=-.10)),(.80,dict(w(1.3,50,28),spin=.38,sg=5)),(1,ST));q['dl']=k*6
    BR=dict(ST,RH=V(12,-56,58),ax=V(.0,-.12,1),nn=V(1,.15,0),LH=V(12,56,62),ld=V(.1,.45,1),sg=-3)
    if act=='bar': q=key(k,(0,BR),(.5,dict(RH=V(16,-46,44),LH=V(14,45,42),ld=V(.3,.3,-.3),sg=5)),(1,dict(RH=V(16,-34,18),ax=V(.5,-.2,.6),LH=V(14,33,14),ld=V(.4,.1,-1),sg=2,pitch=.07,z=-3,sit=.4)));q['dl']=.5*s(k*9)*(1-k)
    if act=='cower': q=key(k,(0,BR),(1,dict(RH=V(27,-3,40),ax=V(.1,1,.35),nn=V(-1,0,-.1),LH=V(25,14,20),ld=V(.1,-1,0),sg=7,pitch=-.16,z=-6,sit=.8)));q['dl']=.4*s(k*16)
    if act in('trip','down'): # 話筒慢慢放回去，不響了
        q=key(1 if act=='down' else k,(0,ST),(.30,dict(RH=V(12,-34,74),ax=V(.1,.7,.7),nn=V(.5,0,-1),roll=-.10,sg=6)),(.62,dict(RH=V(2,-4,91),ax=V(0,1,.08),nn=V(0,0,-1),roll=.03,LH=V(22,34,14),ld=V(1,.2,-.3),z=-4,sit=.5,glow=.2)),(1,dict(RH=V(0,0,83),ax=V(0,1,0),roll=0,LH=V(26,32,4.5),ld=V(1,.25,0),z=-8,sit=1,glow=1,sg=9)))
        if act=='down': q.update(glow=1+.10*s(a),z=-8+.3*s(a))
    r=H.Rig();Z=V(0,0,q['z']);p=lambda x,y,z:V(x,y,z)+Z
    f,fz=q['f'],q['fz']
    for i,(x,y) in enumerate(((15,19),(15,-19),(-15,-19),(-15,19))): # 四隻橡膠腳
        o=V(x+f[i%2],y,fz[i%2]);r.cone(1+i%2,p(x*.9,y*.9,18),o+V(0,0,8-q['sit']*2),5.6,5.2,BAKE2,k=1);r.cyl(3+i%2,o+V(0,0,5.5),o,6.2,7.2,'2a2436')
    for i in range(9): # 機身：下面寬、上面窄
        u=i/8;r.box(5,p(-1.5*u,0,18+u*44),(21-11*u**.8,25-9*u**.8,2.6),3,BAKE,k=5)
    r.box(6,p(0,0,15),(22.5,26.5,1.4),2,BAKE2);r.cone(6,p(23,-20,20),p(23,20,20),1.0,1.0,BAKE3)
    n=unit(V(.90,0,.43));e2=V(-n[2],0,n[0]);e1=V(0,1,0);D=p(16.5,0,42)
    r.cyl(7,D-n*4,D+n*2.0,18.5,17.6,BAKE3);r.cyl(8,D+n*1.5,D+n*3.4,16,15.4,DIAL) # 撥號盤
    for i in range(10): t=q['dl']+.9+i*.56;r.ell(9,D+n*3.2+(e1*c_(t)+e2*s_(t))*11.2,(2.7,2.7,2.7),'2c2030')
    r.cyl(10,D+n*3,D+n*4.4,6.6,6.2,PLATE);r.ell(11,D+n*4.4,(1.7,1.7,1.7),BAKE2)
    if q['glow']>.02: g=min(q['glow'],1.12);r.ell(28,D+n*3.6,(6.6*g,8.0*g,8.0*g),WARM)
    r.box(12,p(-1,0,69),(8,14,2.4),2,BAKE2) # 掛話筒的架子
    for x in(6,-7):
        for y in(1,-1): r.cone(13,p(x,y*12,70),p(x*1.25,y*17,80),2.7,2.1,BAKE3)
    for y in(1,-1): r.ell(14,p(-17,y*10,52),(6,8,8),'b99a5a',k=.5) # 背後的兩個鈴
    RH,LH=q['RH'],q['LH'];RT=unit(q['ax']);handset(r,RH,q['ax'],q['nn'])
    coil(r,15,p(2,-24,34),RH-RT*26+V(-3,0,0),q['sg'],max(int(np.linalg.norm(RH-RT*26-p(2,-24,34))/2.7),9));L=p(2,24,36);coil(r,17,L,LH,q['sg'],max(int(np.linalg.norm(LH-L)/2.7),9))
    d=unit(q['ld']);r.cone(19,LH,LH+d*9,5.2,6.2,PLATE,k=1);e=unit(np.cross(d,V(1,.2,.1)))
    for y in(1,-1): r.cone(20,LH+d*13+e*y*3.0,LH+d*21+e*y*3.0,1.4,1.2,DIAL)
    P=[V(-22-i*5.2,8*s_(i*.8+q['tr']*.8)*min(i/3,1),4.0) for i in range(9)] # 拖在後面的捲線
    for A,B in zip(P,P[1:]): coil(r,21,A,B,0,3,2.9)
    return r,dict(pitch=q['pitch'],roll=q['roll'],pivot=V(0,0,4),shift=q['sh'],spin=q['spin'])
CELLS=dict(hands=(192,96,145),mishap=(196,98,145),ground=(182,91,128),lights=(208,104,145),call=(204,102,142))
GROW=dict(lights=1.24,call=1.06)
def grow(r,g,m,z):
    for q in r.L:
        for n in('a','b','ra','k'): q[n]*=z
        if q['type']!=2: q['rb']*=z # 方塊的 rb 是角度
    return r,{n:v*z if n in('pivot','shift') else v for n,v in g.items()},[x*z for x in m]
def use(name):
    make=globals()[name]
    def frame(act,k,yaw,cell=None,ss=3): # 身上有燈的（車燈、路燈）多回傳燈的位置，存進 .tres 的 lamps
        keep=H.build,H.pose,H.turn;r,g,*m=make(act,k);r,g,m=grow(r,g,m,GROW.get(name,1));H.pose=lambda *_:({},g);H.build=lambda *_,**__:(r,m[0] if m else V(0,0,40),[]);H.turn=turn
        try: return H.sprite(act,k,yaw,CELLS[name],ss=ss)[:3 if m else 2]
        finally: H.build,H.pose,H.turn=keep
    boss.frame=frame;boss.CELL=CELLS[name];return frame
if __name__=='__main__': use(sys.argv[2]);boss.main(sys.argv[1],sys.argv[2])
