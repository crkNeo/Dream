import ctypes,numpy as np,math,random
lib=ctypes.CDLL('/home/claude/v2/librt_px.so')
M={k:i for i,k in enumerate('PLAIN SIDING BRICK SHINGLE PLANK METAL GLASS WINDOW BARK LEAF STONE PAINT RUBBER STUCCO GLOW CORRUG SOIL ROCKW ASPHALT CONC SAND DIRT'.split())}
DT=np.dtype([('type','i4'),('np','i4'),('mat','i4'),('grp','i4'),('pl','f4',(12,4)),('a','f4',3),('b','f4',3),('ra','f4'),('rb','f4'),('col','f4',3),('col2','f4',3),('rough','f4'),('metal','f4'),('emis','f4'),('sway','f4'),('seed','f4'),('weight','f4'),('c','f4',3),('br','f4')])
assert DT.itemsize==lib.psize(),(DT.itemsize,lib.psize())
hx=lambda h:tuple(int(h[i:i+2],16)/255 for i in(0,2,4))
class Model:
    def __init__(s,seed=0): s.L=[];s.g=0;s.r=random.Random(seed);s.T=None
    def _add(s,type,col,mat,rough,metal,emis,sway,grp,weight,**k):
        q=np.zeros(1,DT)[0];q['type']=type;q['mat']=M[mat];q['col']=hx(col) if isinstance(col,str) else col;q['rough']=rough;q['metal']=metal;q['emis']=emis;q['sway']=sway;q['weight']=weight;q['seed']=k.pop('seed',s.r.random()*50)
        if grp is None:s.g+=1;grp=s.g
        q['grp']=grp
        for a,b in k.items():q[a]=b
        s.L.append(q);return q
    def poly(s,pts,faces,col,mat='PLAIN',rough=.8,metal=0,emis=0,sway=0,grp=None,weight=1,**k):
        if s.T: pts=[s.T(p) for p in pts]
        P=np.array(pts,float);c=P.mean(0);pl=np.zeros((12,4))
        for i,f in enumerate(faces):
            a,b,d=P[f[0]],P[f[1]],P[f[2]];n=np.cross(b-a,d-a);n/=np.linalg.norm(n)
            if n@(a-c)<0:n=-n
            pl[i]=[*n,n@a]
        return s._add(0,col,mat,rough,metal,emis,sway,grp,weight,pl=pl,np=len(faces),c=c,br=np.linalg.norm(P-c,axis=1).max()+.01,**k)
    HF=[(0,1,2),(4,5,6),(0,1,5),(1,2,6),(2,3,7),(3,0,4)]
    def hexa(s,b,t,col,mat='PLAIN',**k): return s.poly(list(b)+list(t),s.HF,col,mat,**k)
    def box(s,x0,x1,y0,y1,z0,z1,col,mat='PLAIN',**k): return s.hexa([(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0)],[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],col,mat,**k)
    def prism(s,tri,off,col,mat='PLAIN',**k): # 三角形沿 off 拉伸
        o=np.array(off);t=[np.array(p,float) for p in tri];return s.poly(t+[p+o for p in t],[(0,1,2),(3,4,5),(0,1,4),(1,2,5),(2,0,3)],col,mat,**k)
    def cyl(s,a,b,ra,rb,col,mat='PLAIN',rough=.8,metal=0,emis=0,sway=0,grp=None,weight=1,**k):
        if s.T:a,b=s.T(a),s.T(b)
        a,b=np.array(a,float),np.array(b,float);c=(a+b)/2;return s._add(2,col,mat,rough,metal,emis,sway,grp,weight,a=a,b=b,ra=ra,rb=rb,c=c,br=np.linalg.norm(a-b)/2+max(ra,rb)+.01,**k)
    def ball(s,c,r,col,mat='PLAIN',rough=.8,metal=0,emis=0,sway=0,grp=None,weight=1,crown=None,**k):
        r=(r,r,r) if np.isscalar(r) else r
        if s.T:c=s.T(c)
        return s._add(1,col,mat,rough,metal,emis,sway,grp,weight,b=r,c=c,br=max(r)+.01,a=crown if crown is not None else (0,0,1),**k)
    def arr(s): return np.array(s.L,DT)
F=lambda a:a.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
cf=ctypes.c_float
def render(m,W,H,ox,oy,ss=4,ao=40,aolen=26,bk=.55,ground=1):
    P=m.arr();out=np.zeros((H,W,13),'f4');ids=np.zeros((H,W),'i4')
    lib.render(P.ctypes.data_as(ctypes.c_void_p),len(P),W,H,cf(ox),cf(oy),ss,ao,cf(aolen),cf(bk),ground,F(out),ids.ctypes.data_as(ctypes.POINTER(ctypes.c_int)))
    return edges(out,ids),ids
def edges(o,ids):
    """凸出的稜線提亮、前後落差處壓暗，像手工勾過的像素圖。"""
    a=o[...,3]>0;z=o[...,7];H,W=a.shape;yy=np.arange(H)[:,None];depth=(2*yy+z*3) # 沿視線的前後：越大越靠近鏡頭
    N=o[...,4:7];hi=np.zeros((H,W));lo=np.zeros((H,W))
    for dy,dx in((-1,0),(0,-1),(0,1),(1,0)):
        s=lambda q:np.roll(q,(-dy,-dx),(0,1))
        d2=s(z)*3+2*(yy+dy);b=s(a)&a;dz=depth-d2;nd=(N*s(N)).sum(-1);emis=o[...,9]<.3
        exp=2.0
        hi+=b&emis&(np.abs(dz)<9)&(nd<.6)&(dy<=0)&(N[...,2]-s(N)[...,2]<.2)&(dz>-3)
        lo+=b&emis&(dz<-9)
    foliage=o[...,12]>0
    k=1+.30*np.clip(hi,0,1)*~foliage-.30*np.clip(lo,0,1)*np.where(foliage,.6,1)
    o=o.copy();o[...,:3]=np.clip(o[...,:3]*k[...,None],0,1);return o
def heights(m,W,H,x0,y0,step=4):
    P=m.arr();t=np.zeros((H,W),'f4');b=np.zeros((H,W),'f4');lib.heights(P.ctypes.data_as(ctypes.c_void_p),len(P),W,H,cf(x0),cf(y0),cf(step),F(t),F(b));return t,b
# 預覽用的簡單打光
def shade(o,key=(.35,.75,.55),kc=(1.25,1.0,.72),fill=(-.6,.1,.6),fc=(.25,.33,.6),amb=(.22,.24,.38)):
    n=o[...,4:7];l=lambda v:np.array(v)/np.linalg.norm(v)
    a=o[...,:3]**2.2;ao=o[...,8:9];d=np.clip(n@l(key),0,1)[...,None]*np.array(kc)+np.clip(n@l(fill),0,1)[...,None]*np.array(fc)
    hv=l(l(key)+l((1,1,1)));sp=np.clip(n@hv,0,1)[...,None]**(4+60*(1-o[...,10:11])**2)*(1-o[...,10:11])**2*1.2
    c=a*(d*(.4+.6*ao)+np.array(amb)*ao)*1.7+sp*np.array(kc)*ao;c=np.where(o[...,9:10]>.3,a*2.2,c);c=c*(1+c/4)/(1+c);c=np.clip(c,0,1)**(1/2.2)
    return (np.dstack([c,o[...,3]])*255).astype('uint8')
