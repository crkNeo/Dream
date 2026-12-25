"""地面材質：全部用立體零件算，直接烤成螢幕上的像素，每 512×256 重複。"""
import sys,time
from models import *
W,H=512,256
def tile(m,p=256):
    """把零件複製到四周，讓邊界接得起來。"""
    A=m.arr();out=[]
    for i in range(-2,3):
        for j in range(-2,3):
            B=A.copy();B['c'][:,0]+=i*p;B['c'][:,1]+=j*p
            for t in(2,): k=B['type']==t;B['a'][k,0]+=i*p;B['a'][k,1]+=j*p;B['b'][k,0]+=i*p;B['b'][k,1]+=j*p
            k=B['type']==0;B['pl'][k,:,3]+=B['pl'][k,:,0]*i*p+B['pl'][k,:,1]*j*p
            sx=B['c'][:,0]-B['c'][:,1];sy=(B['c'][:,0]+B['c'][:,1])/2;q=(sx>-40)&(sx<W+40)&(sy>-40)&(sy<H+40);out.append(B[q])
    class T: pass
    t=T();A=np.concatenate(out);t.arr=lambda:A;t.n=len(A);return t
def base(m,mat,col,z=0,rough=.9): m.box(-900,900,-900,900,-20,z,col,mat,rough=rough,grp=1)
def bake(kind,place=None):
    if place: return finish(*place.ground(kind,sys.modules[__name__]))
    r=random.Random(hash(kind)%997 if 0 else sum(map(ord,kind)));m=Model(5);L=dict(col2=(1,1,1));ex=Model(6)
    if kind=='road': base(ex,'ASPHALT','4b4c5c',0,.8);weeds(m,r,26,'crack')
    if kind=='lot': base(ex,'CONC','75737f',0,.8);weeds(m,r,40,'joint64')
    if kind=='sand':
        base(ex,'SAND','b39a80',0,.95)
        for _ in range(90): x,y=r.random()*256,r.random()*256;m.ball((x,y,0),(r.uniform(.8,2),r.uniform(.8,2),1),r.choice(['8a7f80','c9bca8','70666c']),'STONE',grp=50+r.randrange(20),**L)
    if kind=='grass':
        base(ex,'DIRT','3c4038',0,.95)
        for _ in range(15000):
            x,y=r.random()*256,r.random()*256;d=pnz(x,y);l=r.uniform(2.2,5.6)*(.55+.9*d);a=r.random()*6.28;b=r.uniform(.5,2.2);sh=min(3,int((d*.7+r.random()*.45)*4*.8))
            c=['2b4a44','365d4e','467356','5c8a5e'][sh];m.cyl((x,y,0),(x+math.cos(a)*b,y+math.sin(a)*b,l),.95,.35,c,'LEAF',rough=.8,sway=.3,grp=1000+sh,crown=(math.cos(a)*.3,math.sin(a)*.3,1),**L) if 0 else m._add(2,c,'LEAF',.8,0,0,.3,1000+sh,1,a=np.array((x,y,0.)),b=np.array((x+math.cos(a)*b,y+math.sin(a)*b,l)),ra=.95,rb=.35,c=np.array((x+math.cos(a)*b/2,y+math.sin(a)*b/2,l/2)),br=l/2+2)
        for _ in range(70):
            x,y=r.random()*256,r.random()*256;q=r.choice(['f0ecf8','f0ecf8','e8c8f0','f4dc90']);m.ball((x,y,r.uniform(4,6.5)),(1.25,1.25,.9),q,'LEAF',grp=2000+r.randrange(40),weight=3,crown=(0,0,1),sway=.3)
    if kind=='brick':
        base(ex,'DIRT','36343e',-1.2,.95)
        for row in range(32): # 人字磚：每列 8，交錯
            for k in range(16):
                x=k*16+(row%2)*8;y=row*8;q=r.random();c=dk(r.choice(['8a5a55','7d5058','946459','6f4f5c','856a62']),r.uniform(.8,1.12));z=r.uniform(-.9,.5) if q>.03 else -2;t=[z+r.uniform(-.5,.5) for _ in range(4)]
                m.hexa([(x+.6,y+.6,-4),(x+15.4,y+.6,-4),(x+15.4,y+7.4,-4),(x+.6,y+7.4,-4)],[(x+.8,y+.8,t[0]),(x+15.2,y+.8,t[1]),(x+15.2,y+7.2,t[2]),(x+.8,y+7.2,t[3])],c,'STONE',rough=r.uniform(.45,.8),**L)
        weeds(m,r,170,'brick')
    if kind=='walk':
        base(ex,'DIRT','3a3a44',-1.0,.95)
        for a in range(8):
            for b in range(8):
                x,y=a*32,b*32;o=r.random()
                def slab(x0,x1,y0,y1):
                    c=dk(r.choice(['8d8b97','84838f','96939c','7e7f8e']),r.uniform(.9,1.08));z=r.uniform(-.5,.3);t=[z+r.uniform(-.35,.35) for _ in range(4)]
                    m.hexa([(x0+.7,y0+.7,-6),(x1-.7,y0+.7,-6),(x1-.7,y1-.7,-6),(x0+.7,y1-.7,-6)],[(x0+1.2,y0+1.2,t[0]),(x1-1.2,y0+1.2,t[1]),(x1-1.2,y1-1.2,t[2]),(x0+1.2,y1-1.2,t[3])],c,'STONE',rough=r.uniform(.55,.85),**L)
                if o<.34: slab(x,x+32,y,y+32)
                elif o<.6: slab(x,x+16,y,y+32);slab(x+16,x+32,y,y+32)
                elif o<.84: slab(x,x+32,y,y+16);slab(x,x+16,y+16,y+32);slab(x+16,x+32,y+16,y+32)
                else: slab(x,x+16,y,y+16);slab(x+16,x+32,y,y+16);slab(x,x+16,y+16,y+32);slab(x+16,x+32,y+16,y+32)
        weeds(m,r,150,'joint16')
    if kind=='flag':
        base(ex,'DIRT','42443c',-.6,.95);pts=[(a*24+(b%2)*12+r.uniform(-4,4),b*21.33+r.uniform(-3,3)) for a in range(11) for b in range(12)]
        for x,y in pts:
            n=r.choice([5,6,7]);R=r.uniform(9.5,12);a0=r.random();P=[(x+math.cos(a0+q*6.283/n)*R*r.uniform(.86,1.05),y+math.sin(a0+q*6.283/n)*R*r.uniform(.86,1.05)) for q in range(n)]
            z=r.uniform(-.2,.7);lo=[(a,b,-4) for a,b in P];hi=[(x+(a-x)*.9,y+(b-y)*.9,z) for a,b in P];m.poly(lo+hi,[(0,1,2),(n,n+1,n+2)]+[(i,(i+1)%n,n+i) for i in range(n)],dk(r.choice(['8f8c92','827f8a','9a948e']),r.uniform(.86,1.08)),'STONE',rough=.75,**L)
        for _ in range(3600):
            x,y=r.random()*256,r.random()*256
            if min((x-a)**2+(y-b)**2 for a,b in pts)>78: blade(m,r,x,y,r.uniform(2,4.5))
    if kind=='dirt': base(ex,'DIRT','6a5a5c',0,.95)
    return finish(m,ex)
def finish(m,ex):
    t=tile(m) if m.L else None
    A=ex.arr() if t is None else np.concatenate([ex.arr(),t.arr()])
    class T: pass
    q=T();q.arr=lambda:A
    o,ids=render(q,W,H,0,0,ss=4,ao=0,bk=.6,ground=0)
    # 平移一個週期驗證時用；遮蔽用高度差代替
    z=o[...,7];import cv2;zz=np.tile(z,(3,3)).astype('f4');b=cv2.GaussianBlur(zz,(0,0),3.2)[H:2*H,W:2*W];b2=cv2.GaussianBlur(zz,(0,0),1.3)[H:2*H,W:2*W]
    o[...,8]=np.clip(1+(z-b)*.16+(z-b2)*.22,.35,1.0);o[...,7]=z;return o
def pnz(x,y,s=[None]):
    if s[0] is None: s[0]=np.random.RandomState(3).rand(3,16,16)
    v=0
    for k,(c,w) in enumerate(((32,.6),(16,.4))):
        n=256//c;a,b=x/c,y/c;i,j=int(a),int(b);f,g=a-i,b-j;f=f*f*(3-2*f);g=g*g*(3-2*g);R=s[0][k];q=lambda u,v_:R[(j+v_)%n,(i+u)%n];v+=w*((q(0,0)*(1-f)+q(1,0)*f)*(1-g)+(q(0,1)*(1-f)+q(1,1)*f)*g)
    return v
def blade(m,r,x,y,l):
    a=r.random()*6.28;b=r.uniform(.3,1.6);i=r.randrange(4);m._add(2,['2e4f46','3c6852','568560','78a56c'][i],'LEAF',.8,0,0,.3,1000+i,1,a=np.array((x,y,-1.)),b=np.array((x+math.cos(a)*b,y+math.sin(a)*b,l)),ra=.9,rb=.35,c=np.array((x+math.cos(a)*b/2,y+math.sin(a)*b/2,l/2-.5)),br=l/2+2.5)
def weeds(m,r,n,where):
    for _ in range(n):
        x,y=r.random()*256,r.random()*256
        if where=='joint64': (x,y)=(round(x/64)*64,y) if r.random()<.5 else (x,round(y/64)*64)
        if where=='joint16': (x,y)=(round(x/16)*16,y) if r.random()<.5 else (x,round(y/16)*16)
        if where=='brick': y=round(y/8)*8
        for _ in range(r.randrange(2,6)): blade(m,r,x+r.uniform(-1.6,1.6),y+r.uniform(-1.6,1.6),r.uniform(1.2,3.6))
        if r.random()<.12: m.ball((x,y,3.2),(1.1,1.1,.9),'e8e4f4','LEAF',grp=2100,weight=3,crown=(0,0,1))
KINDS=['road','lot','grass','brick','sand','walk','flag','dirt']
STREET=dict(soil='5d4c54',edge='8d8b97',stone=('7d7680','6c6470','8a7f82','5f5a6a'),root='7c5f56',grass=110)
def cliff(face,look=STREET):
    """斷崖側面。u 沿著邊緣，v 往下，各一像素。"""
    r=random.Random(5+face);m=Model(9+face);D=92
    # 建成 y=0 的牆（朝 +y），沿 x 長 256
    S=(lambda p:p) if face==0 else (lambda p:(p[1],p[0],p[2]));m.T=S;m.box(-300,600,-60,-2.5,-D,0,look['soil'],'SOIL',rough=.95)
    for i in range(-20,40): x=i*16;m.box(x+.6,x+15.4,-40,r.uniform(-.8,.8),-5-r.random(),0,dk(look['edge'],r.uniform(.85,1.1)),'STONE',rough=.8)
    m.box(-300,600,-60,-1.4,-9,-5,'4b4c5c','STONE');base_=[]
    for k in range(150):
        x=r.random()*256;z=-9-r.random()**1.3*70;R=r.uniform(1.6,5.2);c=dk(r.choice(look['stone']),r.uniform(.8,1.1));sd=r.random()*50
        for i in(-1,0,1): m.ball((x+i*256,-3,z),(R*1.2,R*.9,R),c,'STONE',grp=300+k,rough=.8,seed=sd,**dict(col2=(1,1,1)))
    for k in range(5): # 斷掉的水管
        x=r.random()*256;z=-r.uniform(15,34)
        for i in(-1,0,1): m.cyl((x+i*256,-8,z),(x+i*256,5,z),3.4,3.4,'7a6a5e','METAL',rough=.5,metal=.5,grp=500+k*2);m.cyl((x+i*256,4.6,z),(x+i*256,5.1,z),2.5,2.5,'14121c',grp=501+k*2)
    for k in range(46): # 樹根
        x=r.random()*256;z=-r.uniform(7,14);p=(x,-1.5,z);w=r.uniform(.8,1.7)
        for s_ in range(r.randrange(3,8)):
            q=(p[0]+r.uniform(-4,4),r.uniform(-1,2.5),p[2]-r.uniform(4,9));
            for i in(-1,0,1): m.cyl((p[0]+i*256,p[1],p[2]),(q[0]+i*256,q[1],q[2]),w,w*.8,look['root'],'BARK',rough=.95,grp=600+k)
            p=q;w*=.8
    for k in range(look['grass']): # 垂下的草
        x=r.random()*256;l=r.uniform(2,8)*(1.4 if r.random()<.2 else .7)
        for i in(-1,0,1): m.cyl((x+i*256,0,.5),(x+i*256+r.uniform(-1,1),2.2,-l),.9,.3,r.choice(['35604f','4c8060','6ea070']),'LEAF',rough=.8,grp=1000+k%4,weight=1.5)
    WW=760;HH=560;o,_=render(m,WW,HH,330,150,ss=4,ao=24,aolen=16,bk=.6,ground=0)
    out=np.zeros((D,256,13),'f4');mx=-1e9
    for v in range(D):
        for u in range(256):
            gx,gy=(u+.5,0) if face==0 else (0,u+.5);sx=gx-gy+330;sy=(gx+gy)/2+v+.5+150;q=o[int(sy),int(sx)];out[v,u]=q
    # 底部參差：越下面越容易碎光
    rs=np.random.RandomState(8+face).rand(64);per=lambda u,n:(lambda a:rs[int(a)%n]*(1-(a%1)**2*(3-2*(a%1)))+rs[(int(a)+1)%n]*(a%1)**2*(3-2*(a%1)))(u/256*n)
    for u in range(256):
        d=26+per(u,8)*34+per(u,16)*16+per(u,32)*12+per(u,64)*5
        for v in range(D):
            k=v/d;out[v,u,3]=1.0 if v<d else 0.0;out[v,u,:3]*=1-.55*min(1,k)**1.6
    return out
if __name__=='__main__':
    ims=[]
    for k in KINDS: t=time.time();o=bake(k);np.save(f'g_{k}.npy',o);print(k,round(time.time()-t,1),o[...,3].min());ims.append(shade(o))
    a=np.vstack([np.hstack(ims[:3]),np.hstack(ims[3:6]),np.hstack(ims[6:8]+[ims[0]*0])]);Image=__import__('PIL.Image').Image;Image.fromarray(a[...,:3]).save('/tmp/g.png')
    c=[]
    for f in(0,1): o=cliff(f);np.save(f'c_{f}.npy',o);c.append(shade(o))
    Image.fromarray(np.vstack(c)).resize((1024,184*4),0).save('/tmp/c.png')
