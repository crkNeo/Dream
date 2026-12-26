"""第二晚以後的王。每隻有自己的身體，不共用骨架：站在一起，只看黑影也要分得出來。
動作的時間沿用 boss.py 的 pose()，手的位置也一樣，遊戲裡的招式才對得上。
執行：python3 kings.py 輸出資料夾 returns、stranger 或 roster"""
import math,sys,numpy as np
import boss,hero as H
V=H.V;c_,s_=math.cos,math.sin
def bend(base,lean,tw,z,top,squash=1.0):
    """base 以上的身體往前彎；越上面轉得越多。"""
    def f(x,y,h):
        d=h-base;w=min(max(d/(top-base),0),1);a=tw*w;x,y=x*c_(a)-y*s_(a),x*s_(a)+y*c_(a)
        if d<=0: return V(x,y,h+z*max(h/base,0))
        return V(x*c_(lean)+d*s_(lean)*squash,y,base+z-x*s_(lean)+d*c_(lean))
    return f
def arm(r,g,S,h,l1,l2,s,c1,c2,skin,ra=5.4,claw=0,size=1.0):
    el,h=H.ik(S,h,l1,l2,(-.8,s*.5,-.1));r.cone(g,S,el,ra*1.1,ra*.85,c1,k=2,mat=4);r.cone(g,el,h,ra*.85,ra,c2,k=2,mat=4)
    d=h-el;d/=max(np.linalg.norm(d),1e-6);e=np.cross(d,V(0,0,1));e=e/np.linalg.norm(e) if np.linalg.norm(e)>.1 else V(0,1,0);e2=np.cross(e,d);p=h+d*4*size
    r.cone(14,h,p,3*size,3.8*size,skin,k=1)
    for j in range(4):
        u=(j-1.5)*2.2*size;q=p+d*5.4*size+e*u*(1.3+claw*.5);r.cone(14,p+e*u*.9,q,1.7*size,1.3*size,skin,k=.6);r.cone(14,q,q+d*(6.4-claw*2.6)*size+e*u*.35-e2*(1.2+claw*4)*size,1.3*size,.6*size,skin,k=.6)
    q=p+e*(-s)*4.4*size+d*2*size;r.cone(14,h+d*2,q,1.6*size,1.3*size,skin,k=.6);r.cone(14,q,q+d*4*size,1.3*size,.6*size,skin,k=.6)
    return h
def returns(z=0,lean=.1,tw=0,legs=((6,0,0),(-6,0,0)),RH=(8,-25,52),LH=(6,25,52),flap=0,sway=0,glow=0,lace=0,claw=0,**_):
    """Paul：一座會走路的退貨箱山。又矮又寬，雨布蓋不住，最上面那個箱子在看人。"""
    r=H.Rig();B=20;f=bend(B,lean*.9,tw,z*.5,96,.95);GR,GR2,TAPE,INK='3f6a5c','31564c','e2c98e','3f78c0'
    for s,(fx,fz,pt) in zip((1,-1),legs): # 短腿、雨靴
        a=V(fx*.6,s*15,10+fz*.45);r.cone(1,V(0,s*13,B+8+z*.5),a,8,7,'3a3446',k=2);g=2 if s>0 else 3
        r.cyl(g,a+V(0,0,4),a-V(0,0,4),8.2,7.6,'5c443a');r.cone(g,a+V(0,0,-4),a+V(12,s,-5),7,6,'5c443a',k=2);r.ell(29 if s>0 else 30,a+V(5,0,-8.4),(12,8,2.6),'2a2027')
    def box(x,y,h,q,col,g,yaw=0,tape=True,mark=False):
        u=min(max((h-B)/76,0),1);w=yaw+tw*u;o=f(x,y,h);p=lambda a,b,c:o+V(a*c_(w)-b*s_(w),a*s_(w)+b*c_(w),c)
        r.box(g,o,q,.8,col,yaw=w)
        if tape: r.box(34,p(0,0,q[2]*.25),(q[0]+.4,q[1]*.16,q[2]*.76),.2,TAPE,yaw=w);r.box(34,p(0,0,q[2]),(q[0]+.4,q[1]*.16,.5),.2,TAPE,yaw=w)
        if mark:
            for k in(1,-1):
                r.box(37,p(k*(q[0]+.4),-q[1]*.55,-q[2]*.1),(.4,q[1]*.26,1.2),.1,INK,yaw=w)
                for i in range(4): r.box(37,p(k*(q[0]+.4),-q[1]*.55+q[1]*.3+i*1.2,-q[2]*.1),(.4,.7,4.2-i*1.2),.1,INK,yaw=w)
        return p,w
    box(0,0,B+17,(23,29,16),'a87e4e',33,mark=True)
    box(-5,-13,B+43,(15,15,10),'bd9360',36,yaw=.18);box(-7,17,B+41,(12,11,8),'96704a',39,yaw=-.25,mark=True)
    box(-15,2,B+58,(8,12,7),'a87e4e',5,yaw=.1)
    n=15 # 雨布：蓋在背後和兩邊，前面露出箱子
    for i in range(n):
        a=.75+(2*math.pi-1.5)*i/(n-1);ca,sa=c_(a),s_(a);top=f(ca*20-3,sa*25,B+50-3*abs(sa));mid=f(ca*27-1,sa*33,B+31);bot=V(ca*30-flap*.8-2,sa*36+sway*.7,9+4*(i%3)+z*.3)
        c=GR if i%2 else GR2;r.cone(4,top,mid,6.0,5.6,c,k=3);r.cone(4,mid,bot,5.6,3.4,c,k=3)
    for s in(1,-1): r.cone(4,f(-10,s*4,B+53),f(-3,s*25,B+47),6,6,GR,k=4)
    p,w=box(4,1,B+66,(14,16,11),'c69a64',32,yaw=.06,tape=False) # 頭：打開的箱子
    r.box(35,p(0,0,11.2),(12.4,14.4,.5),.1,'2a1c1e',yaw=w)
    for s in(1,-1): r.box(38,p(0,s*21,13.4),(13,5.4,.8),.3,'d8ae78',yaw=w)
    r.box(38,p(-18.4,0,14),(4.8,15,.8),.3,'d8ae78',yaw=w);r.box(34,p(14.3,0,-6),(.5,16.2,1.6),.2,TAPE,yaw=w)
    for s in(1,-1): r.ell(31 if glow>0 else 28,p(14.4,s*6.8,2.4),(1.4,3.8,3.2),'ffd070')
    if glow>0: r.ell(28,p(0,0,13),(9*glow+.1,11*glow+.1,5*glow+.1),'ffc868')
    for s,h in((-1,RH),(1,LH)):
        h=V(min(h[0]+10,54),min(max(h[1]*1.55,-60),60),h[2]*.72+2);arm(r,10 if s<0 else 11,f(4,s*31,B+34),h,27,28,s,GR2,GR,'cfa98c',6.4,claw,1.35)
    return r
def stranger(z=0,lean=.1,tw=0,legs=((6,0,0),(-6,0,0)),RH=(8,-25,52),LH=(6,25,52),flap=0,sway=0,glow=0,lace=0,claw=0,**_):
    """Theo：又高又瘦，從頭到腳貼滿空白便條。頭垂著，臉也是一張便條。"""
    r=H.Rig();B=46;f=bend(B,lean,tw,z,112);PAP=('f6ecd0','eec4cc','b9d6e6','f0dc92','d6c6e4');SC='a8553a'
    for s,(fx,fz,pt) in zip((1,-1),legs): # 室內拖鞋
        a=V(fx*.8,s*8,3+fz*.6);r.cone(1,V(0,s*4,B-6+z),a+V(-2,0,5),4,3.2,'5b5062',k=1);r.cone(2 if s>0 else 3,a+V(-4,0,0),a+V(9,s,0),4.4,5.2,'7c6a78',k=2)
    R=lambda h:9.5+13*max(1-h/104,0)**1.15 # 肩膀窄、下襬寬
    def hem(x,y,h):
        u=max(1-h/B,0);p=f(x,y,h);return p+V(-flap*1.1*u+(legs[0][0]*.10 if y>0 else legs[1][0]*.10)*u,sway*u,0)
    for a,b in((10,B),(B,76),(76,104)): r.cone(4,hem(0,0,a),hem(0,0,b),R(a)-3,R(b)-3,'a89a86',k=2)
    rows=12
    for j in range(rows):
        h=8+j*8.4;rr=R(h);n=max(int(2*math.pi*rr/8.6),7)
        for i in range(n):
            a=2*math.pi*(i+.5*(j%2))/n+.13*s_(j*2.1);q=(i*3+j*2)%5;o=hem(c_(a)*rr,s_(a)*rr,h+1.4*s_(i*2.7+j));w=a+tw*min(max((h-B)/66,0),1)+.12*s_(i*4.3+j)
            if j==0: o=o+V(0,0,-2.4*((i*7)%3)) # 最下面一排長短不一
            if (i*5+j*7)%11==0: o=o+V(c_(a)*3.4,s_(a)*3.4,1.5);w+=.45 # 有幾張快要掉了
            r.box((33,36,39)[(i+j)%3],o,(.8,4.1,5.4+1.2*((i+j)%2)),.2,PAP[q],yaw=w)
    for i in range(10): # 圍巾，和 Theo 的外套同一個顏色
        a,b=i*.6283,(i+1)*.6283;g=lambda t:f(9*c_(t)-1,10*s_(t),107+1.5*c_(t));r.cone(6,g(a),g(b),3.6,3.6,SC,k=1)
    r.cone(6,f(-7,-6,106),f(-13-flap,-9+sway,82),3.4,4.2,SC,k=1);r.cone(6,f(-13-flap,-9+sway,82),f(-15-flap*2,-9+sway*2,64),4.2,3.6,'8a4334',k=1)
    nk=f(1,0,108);hd=f(9,0,121);r.cone(27,nk,hd,3.4,3.4,'d8b49a');r.ell(27,hd+V(0,0,1),(7.4,7.0,8.6),'d8b49a',k=1);r.ell(32,hd+V(-2.4,0,3.4),(7.4,7.6,7.6),'6a6270',k=1)
    for i in range(7): y=-6+i*2;r.cone(32,hd+V(-3,y*.8,8),hd+V(-9+(i%2)*2,y*1.7,9+3*((i+1)%2)),2,.6,'857c8a',k=.6)
    # 臉：一張比頭還大的便條
    fw=tw;r.box(33,hd+V(8.4*c_(fw),8.4*s_(fw),-.5),(.8,8.6,9.4),.3,'fff3c4' if glow<=0 else 'ffe7a8',yaw=fw);r.box(34,hd+V(8.9*c_(fw),8.9*s_(fw),7.6),(.8,8.6,1.6),.2,'d9bd62',yaw=fw)
    if glow>0: r.ell(28,f(R(84)+1,0,84),(3*glow+.1,6*glow+.1,8*glow+.1),'ffc868');r.ell(31,f(R(84)+2,0,84),(3*glow+.1,3.4*glow+.1,5*glow+.1),'ffe7a8')
    for s,h in((-1,RH),(1,LH)): # 手很細，袖子也是紙
        S=f(0,s*10,101);h=arm(r,10 if s<0 else 11,S,V(*h),33,34,s,'dcd2e2','f4ecd6','d8b49a',3.6,claw)
    return r
def roster(z=0,lean=.1,tw=0,legs=((6,0,0),(-6,0,0)),RH=(8,-25,52),LH=(6,25,52),flap=0,sway=0,glow=0,lace=0,claw=0,**_):
    """Grace：名單長得把下半身都捲進去，肩膀上是一整群後腦勺，沒有一張臉。"""
    r=H.Rig();B=44;f=bend(B,lean,tw,z,100);PA,PB,INK='f2f5f8','d5dce6','4a5270';slip=legs[0][0]/23*.35;drop=max(-z,0)*.6
    m=64;r.cone(1,V(0,0,6),V(0,0,B-6+z*.8),26,10,'59627c',k=3)
    for i in range(m): # 一圈一圈往上捲的紙
        u=i/(m-1);a=u*2*math.pi*3.6+slip+2.4;rr=37*(1-u)**.8+9.5;h=6+(B-4+z*.8)*u**1.05;o=V(c_(a)*rr-flap*.5*(1-u),s_(a)*rr+sway*(1-u),h);w=a+.10
        r.box(33 if i%2 else 36,o,(.9,rr*.185+1.2,6.0),.2,PA if (i//2)%2 else PB,yaw=w)
        if i%2==0:
            for q in(2.2,-1.4): r.box(37,o+V(c_(a)*1.0,s_(a)*1.0,q),(.6,rr*.12,.75),.1,'2f6fd0' if i%10==0 else INK,yaw=w)
    for i in range(6): r.box(36,V(-36-i*5-flap*.4,-14+7*s_(i*.9+slip*3),1.4),(3.2,6,.8),.2,PA if i%2 else PB) # 拖在後面的尾巴
    CO,CO2='46557e','384468' # 西裝：腰很細
    r.cone(4,f(0,0,B-4),f(0,0,B+14),9.5,10.5,CO,k=2);r.cone(4,f(0,0,B+14),f(-1,0,B+42),10.5,14,CO,k=3)
    for s in(1,-1):
        r.cone(4,f(-1,s*6,B+44),f(-1,s*18,B+42),8,7,CO,k=3);r.cone(6,f(12,s*1.5,B+16),f(12.4,s*7,B+42),1.8,3.2,'e4e8ee',k=1);r.cone(38,f(13.4,s*4.6,B+42),f(14.6,0,B+26),.9,.9,'4f8fd0')
    r.box(34,f(15.4,0,B+21),(.7,3.6,5),.2,'eef1f4',yaw=tw*.5)
    HAIR=(('2a2736','403c54'),('6b4632','835a40'),('8a8794','a5a2ae'),('3a2c30','55403f'),('b08a52','c6a067'))
    for i,(x,y,h,k) in enumerate(((3,0,72,1.12),(-1,-17,62,.95),(-1,17,64,.95),(-7,-10,79,.92),(-7,11,82,.92))): # 五顆頭，全部只看得到頭髮
        o=f(x,y+sway*.3,B+h);n=f(x*.5,y*.55,B+44);A,A2=HAIR[i];r.cone(27,n,o-V(0,0,6),4.4,4,'e0bc9a',k=1);r.ell(32 if i%2 else 35,o,(9*k,8.8*k,10.6*k),A,k=1)
        for j in range(12):
            a=j*math.pi/6;r.cone(32 if i%2 else 35,o+V(1.4*c_(a),1.4*s_(a),10.6*k),o+V(9.2*k*c_(a),9*k*s_(a),-7*k),1.4,1.6,A2 if j%2 else A,k=.7)
    if glow>0: r.ell(28,f(14,0,B+34),(3*glow+.1,7*glow+.1,8*glow+.1),'ffc868');r.ell(31,f(15,0,B+34),(3*glow+.1,4*glow+.1,5*glow+.1),'ffe7a8')
    for s,h in((-1,RH),(1,LH)):
        q=arm(r,10 if s<0 else 11,f(-1,s*20,B+42),V(min(h[0]+6,46),min(max(h[1]*1.25,-66),66),h[2]+6),30,31,s,CO2,CO,'e0bc9a',5.0,claw)
        if s>0: # 念到哪裡，名單就拖到哪裡
            for i in range(10):
                u=i/9;zz=max(q[2]-4-(q[2]+4)*u*1.2,1.4);flat=zz<3;x=q[0]+6+11*u*u;y=q[1]+3*s_(u*5+slip*3);r.box(36,V(x,y,zz),(4.6 if flat else 1.1,6,.8 if flat else 4.6),.3,PA,k=.4)
                if not flat: r.box(37,V(x+1.4,y,zz),(.5,4.2,.9),.1,'2f6fd0' if i<4 else INK)
    return r
SKIP={'returns':('stomp',),'stranger':('run','stomp'),'roster':('run','stomp')} # 這隻王用不到的動作，不烤
def use(name):
    boss.build=globals()[name];boss.ACTIONS=[a for a in ALL if a[0] not in SKIP[name]]
ALL=boss.ACTIONS
if __name__=='__main__':
    use(sys.argv[2]);boss.main(sys.argv[1],sys.argv[2])
