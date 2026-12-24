"""立體模型轉像素角色：主角與怪物，8 方向，輸出顏色圖與法線圖。"""
import numpy as np,math
from PIL import Image
t=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],float)
C30,S30=math.cos(math.pi/6),.5
class Rig:
    def __init__(s): s.p=[]
    def cone(s,a,b,ra,rb,col,tag=0): s.p.append(('c',np.array(a,float),np.array(b,float),ra,rb,col,tag))
    def ball(s,c,r,col,tag=0,sq=(1,1,1)): s.p.append(('b',np.array(c,float),np.array(sq,float),r,0,col,tag))
    def box(s,c,h,r,col,tag=0,yaw=0): s.p.append(('x',np.array(c,float),np.array(h,float),r,yaw,col,tag))
    def spin(s,f): # 對所有點做變換
        for i,q in enumerate(s.p):
            q=list(q);q[1]=f(q[1])
            if q[0]=='c':q[2]=f(q[2])
            s.p[i]=tuple(q)
def dist(p,q):
    k=q[0]
    if k=='c':
        a,b,ra,rb=q[1:5];ab=b-a;L=max(ab@ab,1e-6);u=np.clip((p-a)@ab/L,0,1);return np.linalg.norm(p-a-u[:,None]*ab,axis=1)-(ra+(rb-ra)*u)
    if k=='b':
        return (np.linalg.norm((p-q[1])/q[2],axis=1)-q[3])*q[2].min()
    d=p-q[1]
    if q[4]:
        c,s_=math.cos(-q[4]),math.sin(-q[4]);d=np.stack([d[:,0]*c-d[:,1]*s_,d[:,0]*s_+d[:,1]*c,d[:,2]],1)
    d=np.abs(d)-q[2];return np.linalg.norm(np.maximum(d,0),axis=1)+np.minimum(d.max(1),0)-q[3]
CELL=[88,44,70] # 邊長、原點 x、原點 y
def render(rig,yaw,wobble=None):
    W=H=CELL[0];ox,oy=CELL[1:]
    c,s=math.cos(yaw),math.sin(yaw);R=np.array([[c,-s,0],[s,c,0],[0,0,1]])
    yy,xx=np.mgrid[0:H,0:W];px=(xx+.5-ox).ravel();py=(yy+.5-oy).ravel()
    up=np.array([0,-S30,C30]);f=np.array([0,-C30,-S30]) # x 右、y 朝畫面下方
    o=px[:,None]*np.array([1.,0,0])-py[:,None]*up-f*130
    L=(R.T@o.T).T;F=R.T@f   # 進到模型座標（面向 +x）
    T=np.zeros(len(L));alive=np.ones(len(L),bool)
    def field(p):
        ds=np.stack([dist(p,q) for q in rig.p]);
        if wobble is not None: ds=ds+wobble(p)
        return ds
    for _ in range(46):
        if not alive.any():break
        p=L[alive]+T[alive,None]*F;d=field(p).min(0);T[alive]+=d*.85;idx=np.where(alive)[0];alive[idx[(d<.05)|(T[idx]>260)]]=False
    p=L+T[:,None]*F;ds=field(p);hit=(ds.min(0)<.5)&(T<255);who=ds.argmin(0)
    e=.35;n=np.stack([field(p+np.eye(3)[i]*e).min(0)-field(p-np.eye(3)[i]*e).min(0) for i in range(3)],1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6)
    nw=(R@n.T).T
    col=np.array([q[5] for q in rig.p])[who];tag=np.array([q[6] for q in rig.p])[who]
    # 固定的立體感：朝上亮、朝下暗，分 4 階
    sh=.80+.2*nw[:,2]+.10*(-nw[:,0]*.6+nw[:,1]*.5);sh=np.round(sh*9)/9
    col=np.clip(col*sh[:,None]*np.where(sh<.8,1,1)[:,None],0,255)
    A=np.zeros((H*W,4));A[hit,:3]=col[hit];A[hit,3]=255
    D=np.where(hit,T,999).reshape(H,W);wi=np.where(hit,who,-1).reshape(H,W);A=A.reshape(H,W,4)
    # 前後交界的內線
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
        D2=np.roll(D,(dy,dx),(0,1));w2=np.roll(wi,(dy,dx),(0,1));m=(D-D2>2.6)&(D2<900)&(D<900)&(w2!=wi);A[m,:3]*=.72
    g=np.stack([(nw[:,0]+nw[:,1])/math.sqrt(2),(nw[:,1]-nw[:,0])/math.sqrt(2),nw[:,2]],1) # 地面座標的法線
    N=np.zeros((H*W,3));N[hit]=np.clip(g[hit]*.5+.5,.02,1)*255;N[hit&(tag==1)]=0
    return A.round().astype('uint8'),N.reshape(H,W,3).round().astype('uint8'),R
def outline(A,N): # OUTLINE
    a=A[...,3]>0;e=np.zeros_like(a)
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): e|=np.roll(a,(dy,dx),(0,1))
    e&=~a;A[e]=(30,20,44,235);N[e]=(168,168,150)
    return A,N
def dot(A,N,R,p,col,w=1,h=2,emis=False,face=None):
    """在表面點上小像素（眼睛）。face 是表面朝向，背對鏡頭就不畫。"""
    q=R@np.array(p,float);f=np.array([0,C30,S30])
    if face is not None and (R@np.array(face,float))@f<.12:return
    ox,oy=CELL[1:];x=ox+int(math.floor(q[0]));y=int(oy)+int(math.floor(q[1]*S30-q[2]*C30))
    if 0<=x<A.shape[1]-w and 0<=y<A.shape[0]-h and A[y,x,3]:
        A[y:y+h,x:x+w,:3]=col
        if emis:N[y:y+h,x:x+w]=0
COAT,COAT2,LINE=t('5f80dc'),t('4c69c6'),t('3f56a6');SCARF=t('e8434f');SKIN=t('f4cfae');HAIR=t('6b4a5c');PANT=t('4a4866');BOOT=t('8a5a4c');BRASS=t('a8824e');FIRE=t('ffdf8c');BAG=t('8f6a4e')
def rot(v,a): c,s=math.cos(a),math.sin(a);return np.array([v[0]*c-v[1]*s,v[0]*s+v[1]*c,v[2]])
def hero(anim,k):
    """k 是 0~1 的進度。模型面向 +x，左手邊是 +y。"""
    r=Rig();bob=0;lean=0;tw=0;legs=[(0,0),(0,0)];la=(6,8,17);crouch=0;ra=None;flap=0;head=0
    if anim=='idle': bob=.7*math.sin(k*6.283);ra=(9,-9,20+bob);flap=math.sin(k*6.283)*.8
    if anim=='walk':
        a=k*6.283;bob=1.3*abs(math.sin(a));lean=2.2;tw=.16*math.sin(a);legs=[(7*math.sin(a),max(0,math.cos(a))*4),(-7*math.sin(a),max(0,-math.cos(a))*4)];ra=(9+2.5*math.sin(a),-9,20+bob);la=(2-6*math.sin(a),9,19+abs(math.sin(a))*2);flap=3+1.5*math.sin(a*2)
    if anim in('atk1','atk2'):
        s=1 if anim=='atk1' else -1;e=np.interp(k,[0,.18,.42,.62,1],[-2.0,-2.25,1.5,1.75,1.45]);a=-s*e if s>0 else e;a=e*(1 if s>0 else -1);tw=a*.32;crouch=2.5*math.sin(min(k*2,1)*3.14);lean=4
        ra=(math.cos(a)*19,math.sin(a)*19,25-3*math.cos(a));la=(-4,8,20);legs=[(-6,0),(7,0)];flap=4*math.sin(k*3.14)
    if anim=='atk3':
        e=np.interp(k,[0,.3,.5,.62,1],[1.9,2.25,.0,-.35,-.25]);ra=(math.cos(e)*19+2,-3,29+math.sin(e)*21);crouch=np.interp(k,[0,.3,.5,1],[0,-2,6,4]);lean=np.interp(k,[0,.3,.5,1],[-2,-4,9,6]);la=(np.interp(k,[0,.3,.5,1],[8,6,10,8]),5,26);legs=[(-7,0),(9,0)];flap=np.interp(k,[0,.3,.6,1],[0,-2,6,2])
    if anim=='dodge': crouch=9;lean=12;ra=(12,-7,14);la=(10,7,12);legs=[(-7,3),(5,2)];flap=7
    if anim=='down': lean=-3-5*k;crouch=9*min(k*1.6,1);ra=(8,-12,16-10*k);la=(4,12,15-9*k);legs=[(3,0),(-3,0)];flap=-2*k;head=3*k
    if anim=='hurt': lean=-7*(1-k*.6);ra=(4,-13,27);la=(3,12,27);head=-3;legs=[(5,0),(-3,0)];flap=-3
    z=bob-crouch
    hip=17+z
    for sgn,(fx,fz) in zip((1,-1),legs):
        r.cone((0,sgn*3.4,hip),(fx*.55+1,sgn*3.6,9+fz*.6+z*.3),3.1,2.7,PANT);r.cone((fx*.55+1,sgn*3.6,9+fz*.6+z*.3),(fx,sgn*3.7,3.5+fz),2.7,2.6,PANT)
        r.cone((fx,sgn*3.7,5+fz),(fx+.3,sgn*3.7,2.4+fz),3.1,3,BOOT);r.cone((fx,sgn*3.7,2+fz),(fx+4,sgn*3.7,1.9+fz),2.7,2.3,BOOT)
    ch=np.array([lean*.75,0,34+z]);wa=np.array([lean*.25,0,23+z])
    r.cone(ch,wa,6.6,6.4,COAT);
    for i in range(7): # 大衣下襬
        a=2*math.pi*i/7+tw*.5;b=rot((8.4,0,0),a);dx=-flap*(1 if b[0]<2 else .35);r.cone(wa+rot((3.2,0,0),a),(b[0]*.92+dx,b[1]*.92,10.5+z*.6+(flap*.35 if b[0]<0 else 0)),4.6,3.5,COAT if i%2 else COAT2)
    r.cone(wa+(3.5,-1,3),wa+(6.3,-1.2,-8),2.3,1.6,LINE)
    r.box((wa[0],0,wa[2]+2.5),(6.2,6.2,.7),.9,BAG)
    r.box((wa[0]-2,9.2,wa[2]-3),(3.4,1.4,3),1,BAG)
    sh=lambda s:ch+rot((0,s*6.8,1.5),tw)
    ra=np.array(ra,float)+np.array([lean*.6,0,z*.6])*(anim not in('idle','walk'));la=np.array(la,float)+np.array([lean*.6,0,z*.6])
    for s,hnd in((-1,ra),(1,la)):
        S=sh(s);el=(S+hnd)/2+np.array([-2.5,s*2.2,-2.2]);r.cone(S,el,3.4,3,COAT);r.cone(el,hnd,3,2.6,COAT2);r.cone(hnd,hnd+(hnd-el)*.12,2.4,2.2,SKIN)
    # 提燈
    dirn=np.array([0,0,-1.]);
    if anim.startswith('atk'):
        q=ra-(ch+(0,-4,0));q/=np.linalg.norm(q);dirn=q*.8+np.array([0,0,-.45]);dirn/=np.linalg.norm(dirn)
    if anim=='walk': dirn=np.array([-.25*math.cos(k*6.283),0,-1.]);dirn/=np.linalg.norm(dirn)
    top=ra+dirn*4;mid=ra+dirn*9.5;bot=ra+dirn*14
    r.cone(ra,top,.8,.8,BRASS);r.cone(top,top+dirn*1.6,1.6,3.6,BRASS);r.cone(mid-dirn*2.6,mid+dirn*2.6,3.4,3.4,FIRE,1);r.cone(bot-dirn*1,bot,3.8,3.8,BRASS)
    # 頭
    hd=ch+np.array([1.2+lean*.25+head*.4,0,13.2]);r.cone(ch+(0,0,4.5),ch+(.6,0,6.5),5.6,5.2,SCARF);r.ball(hd,7.4,SKIN,0,(1,1,1.02))
    r.ball(hd+(-1.6,0,1.9),7.9,HAIR,0,(1,1.02,1));r.ball(hd+(3.0,2.8,5.3),3.6,HAIR);r.ball(hd+(3.4,-2.2,5.6),3.4,HAIR);r.ball(hd+(-5,0,-3.2),4.6,HAIR);r.cone(hd+(-1,0,8.4),hd+(-4.5,1.5,11),2,.8,HAIR)
    for s in(1,-1): r.ball(hd+(.5,s*6.7,-2),2.8,HAIR)
    n=ch+(-4.5,2.5,4.5);r.cone(n,n+(-5-flap*.8,1.5,-6+abs(flap)*.5),2.8,2.3,SCARF);r.cone(n+(-5-flap*.8,1.5,-6+abs(flap)*.5),n+(-9-flap*1.7,2.5+math.sin(k*6.283)*1.2,-10+abs(flap)*1.1),2.3,1.7,SCARF)
    if anim=='dodge':
        a=k*6.283;c0=np.array([3,0,17.])
        def f(p):
            d=p-c0;cc,ss=math.cos(-a),math.sin(-a);return c0+np.array([d[0]*cc-d[2]*ss,d[1],d[0]*ss+d[2]*cc])*.86
        r.spin(f);mid=f(mid)
        return r,hd,mid,None
    if anim=='down' and k>.35: # 往旁邊倒下
        a=-1.45*min((k-.35)/.5,1);c0=np.array([-3,0,3.])
        def f(p):
            d=p-c0;cc,ss=math.cos(a),math.sin(a);return c0+np.array([d[0],d[1]*cc-d[2]*ss,d[1]*ss+d[2]*cc])
        r.spin(f);mid=f(mid);return r,hd,mid,None
    return r,hd,mid,[(hd+np.array([6.9,s*2.7,-.4]),np.array([1,s*.35,0])) for s in(1,-1)]
def hero_frame(anim,k,yaw):
    r,hd,mid,eyes=hero(anim,k);A,N,R=render(r,yaw)
    if eyes:
        for p,f in eyes: dot(A,N,R,p,t('33202c'),1,2,False,f/np.linalg.norm(f))
    outline(A,N);q=R@mid;return A,N,(q[0],q[1],q[2])
CL=t('5b4c86');CL2=t('4b3f74');CL3=t('6d5c9a')
def shade(anim,k,big=1.):
    r=Rig();a=k*6.283;lean=2;up=0;fl=0;sway=math.sin(a)
    if anim=='walk':lean=4;fl=2
    if anim=='wind':up=k;lean=-3*k
    if anim=='strike':up=1-k;lean=-3+15*min(k*2.2,1)
    if anim=='stag':lean=-8*(1-k*.5)
    H=39;r.cone((lean,0,H-9),(lean*.3,0,18),7.2,8.4,CL)
    r.ball((lean*1.2+1,0,H-1.5),7.6,CL);r.cone((lean*1.2-2,0,H+4),(lean*1.2-7,sway,H+7),4,1.4,CL3)
    for i in range(9):
        b=rot((8.6,0,0),6.283*i/9);w=1.4*math.sin(a+i*1.9);r.cone((lean*.3+b[0]*.5,b[1]*.5,19),(b[0]*1.08-fl+w*.6,b[1]*1.08+w*.5,3.5+1.8*math.sin(i*2.4+a)),5,2.0,[CL,CL2,CL3][i%3])
    for s in(1,-1):
        S=np.array([lean,s*7,H-11]);h=np.array([5+lean*.6,s*13+w*.3,13+sway*s*1.5]) if up<=0 and anim!='strike' else np.array([5+lean,s*12,13+(H+10-13)*up]) if anim!='strike' else np.array([8+16*min(k*2.2,1),s*(12-8*min(k*2.2,1)),(H+8)*(1-min(k*2.2,1))+13])
        e=(S+h)/2+np.array([-1.5,s*4,1]);r.cone(S,e,3,2.2,CL2);r.cone(e,h,2.2,1.8,CL2)
        for j in(-1,0,1):
            d=h-e;d/=np.linalg.norm(d);r.cone(h,h+d*6+np.array([0,j*2.2,-.6]),1.4,.7,CL3)
    r.ball((lean*1.2+4.2,0,H-2.5),5.0,t('1a1428'))
    ey=[(np.array([lean*1.2+9.2,s*2.4,H-1.6]),np.array([1,s*.25,.1])) for s in(1,-1)]
    return r,ey
def grow(r,s):
    q=[]
    for p in r.p:
        p=list(p);p[1]=p[1]*s
        if p[0]=='c':p[2]=p[2]*s;p[3]*=s;p[4]*=s
        elif p[0]=='b':p[3]*=s
        q.append(tuple(p))
    r.p=q
def shade_frame(anim,k,yaw,angry=False,size=1.):
    r,ey=shade(anim,k)
    if size!=1.: grow(r,size);ey=[(p*size,f) for p,f in ey]
    A,N,R=render(r,yaw)
    for p,f in ey: dot(A,N,R,p,t('ff5c58') if angry else t('fff4da'),2 if size==1. else 4,2 if size==1. else 4,True,f/np.linalg.norm(f))
    return outline(A,N)
TH,TH2,TH3=t('4a7480'),t('3d606d'),t('5f8f99');SACK,ROPE=t('8a6a4c'),t('c9a878');RED,RED2=t('a83040'),t('d0606a')
def shoe(r,p,d,up,s=1.): # 一隻皮鞋：p 是鞋跟，d 是鞋尖方向
    p=np.array(p,float);d=np.array(d,float);d/=np.linalg.norm(d);up=np.array(up,float);up/=np.linalg.norm(up)
    r.cone(p+up*2*s,p+d*5*s+up*1.6*s,2.6*s,2.6*s,RED);r.cone(p+d*5*s+up*1.4*s,p+d*9*s+up*1.0*s,2.6*s,2.2*s,RED2);r.cone(p+up*2*s,p+up*6*s,2.5*s,2.7*s,RED)
def thrower(anim,k): # 背著一袋鞋的影子：矮、駝背、手裡永遠拿著一隻
    r=Rig();a=k*6.283;H=33;w=math.sin(a);lean=5;arm=0
    if anim=='walk':lean=7
    if anim=='wind':arm=k;lean=5-9*k
    if anim=='strike':arm=1-min(k*2.4,1);lean=-4+16*min(k*2.4,1)
    if anim=='stag':lean=-6*(1-k*.5)
    r.cone((lean,0,H-9),(lean*.3,0,15),7.0,8.6,TH);r.ball((lean*1.3+2,0,H-2),7.2,TH);r.cone((lean*1.3-1,0,H+2),(lean*1.3-8,w,H+2),4.4,1.2,TH3)
    for i in range(9):
        b=rot((8.4,0,0),6.283*i/9);q=1.3*math.sin(a+i*1.9);r.cone((lean*.3+b[0]*.5,b[1]*.5,16),(b[0]*1.1+q*.6,b[1]*1.1+q*.5,3.2+1.6*math.sin(i*2.4+a)),4.8,1.9,[TH,TH2,TH3][i%3])
    sk=np.array([lean*.3-11,2,H-11+.6*w]);r.ball(sk,10.2,SACK,0,(1,1.05,1.1));r.cone(sk+(3,0,8),sk+(5,0,12),4.2,2.4,SACK);r.cone(sk+(4,0,10),(lean+6,-5,H-10),1.1,1.0,ROPE)
    shoe(r,sk+(-1,-5,9),(-.4,-.5,1),(-1,0,0),.8);shoe(r,sk+(-3,5,8),(-.6,.5,1),(-1,0,.2),.8)
    S=np.array([lean,-7.,H-10])
    h=np.array([9+lean*.4,-9,15+w]) if anim not in('wind','strike') else np.array([lean-4-5*arm+18*(1-arm)*(anim=='strike'),-9+2*(anim=='strike'),H+9*arm-3])
    e=(S+h)/2+np.array([-2,-3,0]);r.cone(S,e,3,2.3,TH2);r.cone(e,h,2.3,2,TH2)
    if not(anim=='strike' and k>.35): shoe(r,h+(-2,0,0),(1,0,.9 if anim=='wind' else .1),(-.3,0,1),1.0)
    S=np.array([lean,7.,H-10]);h=np.array([4+lean*.5,8,20.]);r.cone(S,h,3,2,TH2)
    r.ball((lean*1.3+5.4,0,H-3),4.7,t('141c22'));return r,[(np.array([lean*1.3+10.0,s*2.3,H-2.2]),np.array([1,s*.25,.1])) for s in(1,-1)]
KP,KP2,KP3=t('6e4d74'),t('5a3e62'),t('86618c');UM,UM2,UM3=t('3a3158'),t('4c4272'),t('b8a4ff');WOOD=t('9a7350')
def keeper(anim,k): # 撐黑傘的：高、直挺挺，傘是發光的邊
    r=Rig();a=k*6.283;H=42;w=math.sin(a);lean=1;up=0;tilt=.10
    if anim=='walk':lean=3;tilt=.16
    if anim=='wind':up=k;tilt=.10-.10*k
    if anim=='strike':up=1-k*.6;tilt=0
    if anim=='swing':lean=-3+12*min(k*2,1);tilt=.3+1.1*min(k*2,1)
    if anim=='stag':lean=-6;tilt=-.5
    r.cone((lean,0,H-9),(lean*.3,0,18),7.4,9.4,KP);r.ball((lean*1.2+1,0,H-1.5),7.2,KP);r.cone((lean*1.2-2,0,H+3),(lean*1.2-6,w,H+6),4,1.4,KP3)
    for i in range(10):
        b=rot((9.4,0,0),6.283*i/10);q=1.1*math.sin(a+i*1.9);r.cone((lean*.3+b[0]*.5,b[1]*.5,19),(b[0]*1.14+q*.6,b[1]*1.14+q*.5,3.4+1.2*math.sin(i*2.4+a)),5.2,2.1,[KP,KP2,KP3][i%3])
    for i in range(3): r.cone((lean*.4+8.2-i*.2,-1.2,H-14-i*6),(lean*.4+9.0-i*.2,1.2,H-14-i*6),1.0,1.0,UM3,1)
    g=np.array([lean+9.,-5,H-13+8*up]);r.cone((lean,-7.5,H-10),(lean+4,-11,H-15+4*up),3,2.4,KP2);r.cone((lean+4,-11,H-15+4*up),g,2.4,2.2,KP2);r.cone((lean,7.5,H-10),(lean+4,10,H-16+4*up),3,2.4,KP2);r.cone((lean+4,10,H-16+4*up),g+(0,3,-3),2.4,2.0,KP2)
    ax=np.array([math.sin(tilt),0,math.cos(tilt)]);top=g+ax*(33+4*up);r.cone(g-ax*9,top,.95,.95,WOOD);r.cone(top,top+ax*4,1.0,.4,WOOD)
    e1=np.array([math.cos(tilt),0,-math.sin(tilt)]);R=21+2.5*up;n=12
    for i in range(n): # 傘面：一片一片往下彎
        u=6.283*(i+.5)/n;d=e1*math.cos(u)+np.array([0,math.sin(u),0]);m=top+d*R*.55-ax*2.6;ed=top+d*R-ax*9.0
        r.cone(top-ax*.6,m,2.2,4.6,UM if i%2 else UM2);r.cone(m,ed,4.6,3.2,UM if i%2 else UM2)
        v=6.283*(i+1.5)/n;d2=e1*math.cos(v)+np.array([0,math.sin(v),0]);r.cone(ed-ax*1.6,top+d2*R-ax*10.6,1.0+.5*up,1.0+.5*up,UM3,1)
    r.ball((lean*1.2+4.4,0,H-2.6),4.7,t('1c1226'));return r,[(np.array([lean*1.2+9.0,s*2.3,H-1.8]),np.array([1,s*.25,.1])) for s in(1,-1)]
def mob_frame(make,anim,k,yaw,angry=False):
    r,ey=make(anim,k);A,N,R=render(r,yaw)
    for p,f in ey: dot(A,N,R,p,t('ff5c58') if angry else t('fff4da'),2,2,True,f/np.linalg.norm(f))
    return outline(A,N)
BR,BR2=t('57506e'),t('6f6688')
def beast(anim,k): # 衝撞的：低伏四足，長角
    r=Rig();a=k*6.283;w=1;st=0
    if anim=='wind':st=-4*k
    if anim=='rush':st=5
    if anim=='stag':st=-5+3*k
    z=16+(-3*k if anim=='wind' else 0)+(1.5*math.sin(a) if anim!='wind' else 0)
    r.cone((8+st,0,z+2),(-9+st*.4,0,z),8.2,6.2,BR);r.cone((1+st,0,z+7),(-8+st*.4,0,z+5),4.5,3,BR2)
    hd=np.array([17+st,0,z-1+(-3*k if anim=='wind' else 0)]);r.cone((8+st,0,z+2),hd,6.5,5.4,BR);r.cone(hd,hd+(6,0,-2),5,3.2,BR2)
    for s in(1,-1):
        r.cone(hd+(1,s*4,4),hd+(3,s*10,8),2,1.5,t('d8cfc0'));r.cone(hd+(3,s*10,8),hd+(11,s*10,11),1.5,.5,t('d8cfc0'))
        for x0,ph in((8,0),(-8,2.2)):
            m=6*math.sin(a+ph+(s>0)*3.14) if anim in('walk','rush') else (0 if anim!='wind' else -3);l=max(0,math.cos(a+ph+(s>0)*3.14))*3 if anim in('walk','rush') else 0
            r.cone((x0+st,s*5,z-2),(x0+m*.5-1,s*6.4,8+l),3.4,2.4,BR);r.cone((x0+m*.5-1,s*6.4,8+l),(x0+m+1,s*6.6,1.8+l),2.4,2.2,t('423c58'))
    for i in range(3): r.cone((3-i*5+st,0,z+9-i),(0-i*6+st,0,z+15-i*1.5),1.8,.4,t('423c58'))
    r.cone((-14+st*.4,0,z+1),(-23,2*math.sin(a),z+5),2.2,.8,BR)
    return r,[(hd+np.array([3.5,s*4.1,2.4]),np.array([.7,s*.7,.3])) for s in(1,-1)]
def beast_frame(anim,k,yaw,angry=False):
    r,ey=beast(anim,k);A,N,R=render(r,yaw)
    for p,f in ey: dot(A,N,R,p,t('ff5c58') if angry else t('fff4da'),2,2,True,f/np.linalg.norm(f))
    return outline(A,N)
if __name__=='__main__':
    import time;t0=time.time();S=Image.new('RGB',(88*10,88*8),(58,58,84))
    rows=[('hero',lambda y,i:hero_frame('idle',0,y)[0]),('walk',lambda y,i:hero_frame('walk',i/8,y)[0])]
    def put(A,x,y): S.paste(Image.fromarray(A),(x*88,y*88),Image.fromarray(A))
    for i in range(8):
        yaw=math.pi/2-i*math.pi/4;put(hero_frame('idle',0,yaw)[0],i,0);put(hero_frame('walk',i/8,.5)[0],i,1);put(shade_frame('idle',0,yaw)[0],i,5);put(beast_frame('walk',i/8,yaw)[0],i,6)
    for i in range(9): put(hero_frame('atk1',i/8,.4)[0],i,2);put(hero_frame('atk2',i/8,.4)[0],i,3);put(hero_frame('atk3',i/8,.4)[0],i,4)
    for i in range(5): put(shade_frame('wind',i/4,.5,1)[0],i,7);put(shade_frame('strike',i/4,.5,1)[0],i+5,7)
    put(hero_frame('dodge',.3,.4)[0],9,0);put(hero_frame('dodge',.7,.4)[0],8,0);put(hero_frame('hurt',.2,.4)[0],8,1);put(beast_frame('wind',1,.5,1)[0],8,6);put(beast_frame('rush',.2,.5,1)[0],9,6)
    S.resize((88*10*2,88*8*2),0).save('/tmp/f.png');print(time.time()-t0)
