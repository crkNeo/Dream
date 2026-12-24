import math,random,numpy as np
from rt import *
def dk(h,f): c=hx(h) if isinstance(h,str) else h;return tuple(min(1,v*f) for v in c)
PAL=[ # 牆材、牆色、屋瓦、木飾、門
 ('SIDING','8fa3ad','8a3f44','d9d2cf','9c3f45'),('BRICK','9a5a52','4a5570','cfc4b8','2f5d62'),('STUCCO','b3a08c','7a4a36','8a5a42','39607a'),
 ('SIDING','a9785f','3d5f66','e0d6c2','4a6b4c'),('SIDING','6f8a7c','6b4a5e','dcd6c6','b0793c'),('BRICK','7c6470','4a5f4c','b9b2b8','8a3c4a'),('STUCCO','7f8aa6','8a5a3c','cfc8d6','a85a3a')]
LEAFP=[('24483f','35664f','558a5c','8fb878'),('4a2f4c','7a3d55','a85560','d98a72'),('2b4348','3f6b66','6a9a82','b0cf9a')]
def leaves(m,c,R,n,pal,r,size=2.0,grp0=1000,center=None,sq=1.0):
    center=center or c
    for _ in range(n):
        a=r.random()*6.283;z=r.uniform(-1,1);q=math.sqrt(1-z*z);d=r.random()**.33
        v=(q*math.cos(a),q*math.sin(a),z);p=(c[0]+v[0]*R*d,c[1]+v[1]*R*d,c[2]+v[2]*R*d*sq)
        n_=np.array([p[0]-center[0],p[1]-center[1],(p[2]-center[2])*1.1+R*.35]);n_=n_/max(np.linalg.norm(n_),1e-3)
        lv=cl_((v[2]*d*.55+.5)*.8+r.uniform(-.22,.22)+.05);i=min(3,int(lv*4));s=size*r.uniform(.75,1.25)
        m.ball(p,(s,s,s*.62),pal[i],'LEAF',rough=.75,sway=min(1,p[2]/60),grp=grp0+i,crown=n_*.6+np.array(v)*.5)
cl_=lambda v:max(0,min(.999,v))
# ------------------------------------------------------------------ 房子
def house(w,h,v):
    r=random.Random(w*101+h*37+v*7);m=Model(w*9+h*5+v);wm,wc,rc,tr,dc=PAL[(w*2+h*3+v*3)%len(PAL)]
    X,Y=w*32,h*32;two=v in(1,3) and min(w,h)>=2;st=60;H=st*(2 if two else 1)+4;half=min(X,Y)/2;rh=half*r.choice([.78,.9])+4;sd=m.r.random()*50
    grp=9000;lit=[];doors=[];stone='77707c'
    m.box(-.5,X+1.2,-.5,Y+1.2,0,8,stone,'ROCKW',ra=9,rough=.9)
    if wm=='BRICK' and v!=2: m.box(0,X,0,Y,6,H,wc,'BRICK',seed=sd,rough=.85)
    elif two: m.box(0,X,0,Y,6,st+2,'8d6a62','BRICK',seed=sd,rough=.85);m.box(0,X,0,Y,st+2,H,wc,wm,seed=sd,rough=.8);m.box(-.5,X+1.8,-.5,Y+1.8,st+1,st+5,tr,'PLANK',rough=.7)
    else: m.box(0,X,0,Y,6,H,wc,wm,seed=sd,rough=.8)
    def wb(side,u0,u1,z0,z1,o0,o1,col,mat='PLAIN',**k):
        if side==1: return m.box(u0,u1,Y+o0,Y+o1,z0,z1,col,mat,**k)
        return m.box(X+o0,X+o1,u0,u1,z0,z1,col,mat,**k)
    for a,b in((0,Y),(X,Y),(X,0)): m.box(a-1.8,a+1.6,b-1.8,b+1.6,8,H,tr,'PLANK',ra=9,rough=.7) # 角柱
    def window(side,u,z,on,watch,W=9,Hh=24,shut=False,box_=False):
        z1=z+Hh
        wb(side,u-W-2.4,u+W+2.4,z-2,z1+2.4,-1,2.2,tr,'PLAIN',rough=.6,seed=sd);wb(side,u-W-3.6,u+W+3.6,z-3.4,z-1.2,-1,4,dk(tr,1.05),'PLAIN',rough=.6)
        wb(side,u-W-3.2,u+W+3.2,z1+2,z1+4.4,-1,3.4,dk(tr,1.0),'PLAIN',rough=.6)
        if on:
            wb(side,u-W,u+W,z,z1,-1,2.4,'ffce7a','WINDOW',emis=1,rough=.2);wb(side,u-W,u+W,z1-6,z1,-1,2.45,'e89a4e','WINDOW',emis=1,rough=.2);wb(side,u-W,u+W,z,z+3,-1,2.45,'f0b060','WINDOW',emis=1,rough=.2)
            if watch:
                wb(side,u-5.5,u+5.5,z,z+10,-1,2.5,'2a1826','WINDOW',emis=.6);wb(side,u-3.2,u+3.2,z+9,z+17,-1,2.5,'2a1826','WINDOW',emis=.6)
                for e in(-1.7,1.7): wb(side,u+e-.6,u+e+.6,z+13,z+14.2,-1,2.6,'fff6e0','WINDOW',emis=1,weight=4)
            else:
                k=r.choice(['c7654a','b88a50','a86a78'])
                for s_ in(-1,1):
                    wb(side,*(sorted((u+s_*W,u+s_*(W-3.4)))),z,z1,-1,2.55,k,'WINDOW',emis=.8);wb(side,*(sorted((u+s_*(W-1.2),u+s_*(W-2.2)))),z,z1,-1,2.6,dk(k,.72),'WINDOW',emis=.8)
                q=r.random()
                if q<.35: wb(side,u-3.4,u+3.4,z+1,z+4,-1,2.5,'5a3440','WINDOW',emis=.7);wb(side,u-1,u+1,z+4,z+9,-1,2.5,'3c5a40','WINDOW',emis=.7) # 盆栽
                elif q<.6: wb(side,u-2,u+3,z+9,z+14,-1,2.5,'fff4cc','WINDOW',emis=1);wb(side,u,u+1,z+14,z1,-1,2.5,'6a4038','WINDOW',emis=.7) # 吊燈
        else:
            wb(side,u-W,u+W,z,z1,-1,2.3,'232c44','GLASS',rough=.06,metal=.8)
            if r.random()<.5: wb(side,u-W,u+W,z1-r.choice([7,11]),z1,-1,2.35,'7d7f92','PLANK',ra=99,rough=.7) # 捲簾
        c=dk(tr,.86) if not on else '8a5a3c'
        if not watch: wb(side,u-.6,u+.6,z,z1,-1,3,c,weight=2.5)
        wb(side,u-W,u+W,z+Hh*.52,z+Hh*.52+1.3,-1,3,c,weight=2.5)
        if shut:
            for s_ in(-1,1):
                a,b=sorted((u+s_*(W+3),u+s_*(W+9)));wb(side,a,b,z-2,z1+2,-1,2.2,dk(dc,.9),'CORRUG',rough=.7)
        if box_:
            wb(side,u-W-1,u+W+1,z-8,z-3,-1,6,'7a4f3e','PLANK',ra=30);T=m.T
            for _ in range(34):
                uu=u+r.uniform(-W,W);zz=z-2.5+r.random()*4;o=r.uniform(1,6);p=(uu,Y+o,zz) if side==1 else (X+o,uu,zz);m.ball(p,(1.4,1.4,1.1),r.choice(['3f6b4a','5a8a58','d9647a','e8b0c0','f0d070'] if r.random()<.6 else ['3f6b4a','5a8a58']),'LEAF',grp=7000+r.randrange(3),crown=(.4,.6,.7) if side==1 else (.6,.4,.7))
        if on: lit.append([side,round(u,1),round(z,1),W,Hh])
    def door(side,u,garage=False):
        if garage:
            wb(side,u-26,u+26,1,47,-1,2.2,tr);wb(side,u-22.5,u+22.5,1,44.5,-1,2.3,dk(tr,.5));
            for q in range(4):
                for k in range(3): wb(side,u-21+k*14.2,u-21+k*14.2+13,3+q*10.2,3+q*10.2+8.8,-1,3.2 if q<3 else 2.4,dk(tr,.78) if q<3 else '26304a','PLAIN' if q<3 else 'GLASS',rough=.5 if q<3 else .06,metal=0 if q<3 else .8)
            return
        wb(side,u-13,u+13,2,51,-1,2.2,tr);wb(side,u-10,u+10,2,48,-1,2.6,dc,'PLANK',ra=99,rough=.45)
        for a in(-8,1.2):
            for z,q in((6,16),(25,11)): wb(side,u+a,u+a+6.8,z,z+q,-1,3.3,dk(dc,.82),rough=.45)
        wb(side,u-7,u+7,39,45.5,-1,3,'ffcf86','WINDOW',emis=1);wb(side,u-.6,u+.6,39,45.5,-1,3.4,dk(dc,.7),weight=3)
        wb(side,u+6.6,u+8.6,21,23.4,-1,5,'e8c070','METAL',rough=.25,metal=.9,weight=3)
        wb(side,u-14,u+14,0,2.6,-1,9,'8a8490','STONE',rough=.9);wb(side,u-8,u+8,2.4,3.2,2,8,'5a3a3e','PLANK',ra=2) # 門階與腳墊
        # 雨遮
        a,b=(u-16,u+16);z0,z1=54,63
        if side==1: m.hexa([(a,Y-1,z0+6),(b,Y-1,z0+6),(b,Y+15,z0),(a,Y+15,z0)],[(a,Y-1,z1),(b,Y-1,z1),(b,Y+15,z0+2.2),(a,Y+15,z0+2.2)],rc,'SHINGLE',rough=.6)
        else: m.hexa([(X-1,a,z0+6),(X-1,b,z0+6),(X+15,b,z0),(X+15,a,z0)],[(X-1,a,z1),(X-1,b,z1),(X+15,b,z0+2.2),(X+15,a,z0+2.2)],rc,'SHINGLE',rough=.6)
        for s_ in(-14,14):
            p=lambda o,z:(u+s_,Y+o,z) if side==1 else (X+o,u+s_,z);m.cyl(p(0,44),p(11,55),.9,.9,tr,weight=2)
        # 壁燈
        p=lambda o,z,q=17.5:(u+q,Y+o,z) if side==1 else (X+o,u+q,z)
        m.ball(p(4,41),2.6,'fff0c0','GLOW',emis=1,weight=3);m.cyl(p(4,43.5),p(4,45.5),3.2,1,'3a3844','METAL',rough=.4,metal=.6);m.cyl(p(0,44),p(4,45),.7,.7,'3a3844',weight=2);doors.append([side,round(u+17.5,1)])
    # 正面兩側的安排
    def face(n,side,dr):
        us=[i*32+16 for i in range(n)];u0=us[dr] if dr>=0 else None
        gar=side==1 and n>=4 and not two
        for i,u in enumerate(us):
            if side==2:u=Y-u # 從右下角往裡
            if gar and i in(n-1,n-2):
                if i==n-2: door(side,u+16,True)
                continue
            if i==dr: door(side,u);
            else:
                on=r.random()<.36;watch=v==2 and side==1 and i==n-1
                window(side,u,24,on or watch,watch,shut=wm=='SIDING' and r.random()<.7 and n*32>40,box_=r.random()<.3)
            if two: window(side,u,24+st,r.random()<.4,False,W=8,Hh=22,shut=False)
    face(w,1,0 if w>1 else -1);face(h,2,h-1 if w==1 and h>1 else -1)
    # 管線、電表、冷氣、藤蔓
    if h>=2:
        q=Y-32-2;wb(2,q-.8,q+.8,8,H,-.2,2.4,'6c6f80','METAL',metal=.5,rough=.4,weight=2)
        if r.random()<.7: wb(2,q+3,q+11,13,24,-.5,4,'8d93a4','METAL',metal=.5,rough=.4);wb(2,q+5,q+9,18,22,-.5,4.6,'2c3040','GLASS',metal=.8,rough=.1)
    m.cyl((X+3,1,8),(X+3,1,H),1.6,1.6,dk(tr,.8),rough=.5,weight=2) # 落水管
    if r.random()<.6:
        side=r.choice([1,2]);L=X if side==1 else Y;u0=(X-3 if side==1 else 6);hgt=r.uniform(.6,1)*H
        for _ in range(int(260*hgt/60)):
            z=r.random()**1.2*hgt;sp=(1-z/hgt)*20+4;uu=u0-(r.random()**1.4)*sp*(1 if side==1 else -1);o=r.uniform(.5,3);p=(uu,Y+o,z) if side==1 else (X+o,uu,z);i=min(3,int(r.random()*2+z/hgt*2));m.ball(p,(1.9,1.9,1.5),LEAFP[0][i],'LEAF',grp=7100+i,crown=(r.uniform(-.3,.5),.8,.5) if side==1 else (.8,r.uniform(-.3,.5),.5),sway=.12)
    # 屋頂
    o=6;zt=H-1
    if w>=h:
        md=Y/2;m.prism([(X-1,0,H),(X-1,Y,H),(X-1,md,H+rh)],(1.0,0,0),wc,wm if wm!='STUCCO' else 'SIDING',seed=sd);m.prism([(1,0,H),(1,Y,H),(1,md,H+rh)],(X-2,0,0),dk(wc,.5))
        sl=rh/md;e=o*sl
        for s_ in(1,-1):
            y0=md;y1=md+s_*(md+o);zr=H+rh;ze=H-e
            m.hexa([(-o,y0,zr),(X+o,y0,zr),(X+o,y1,ze),(-o,y1,ze)],[(-o,y0,zr+3.4),(X+o,y0,zr+3.4),(X+o,y1,ze+3.4),(-o,y1,ze+3.4)],rc,'SHINGLE',rough=.42,seed=sd)
        m.hexa([(X+o-.5,md-.01,H+rh-2),(X+o+1.4,md-.01,H+rh-2),(X+o+1.4,Y+o+.8,H-e-2),(X+o-.5,Y+o+.8,H-e-2)],[(X+o-.5,md-.01,H+rh+4),(X+o+1.4,md-.01,H+rh+4),(X+o+1.4,Y+o+.8,H-e+4),(X+o-.5,Y+o+.8,H-e+4)],tr,rough=.6) # 博風板
        m.hexa([(X+o-.5,md,H+rh-2),(X+o+1.4,md,H+rh-2),(X+o+1.4,-o,H-e-2),(X+o-.5,-o,H-e-2)],[(X+o-.5,md,H+rh+4),(X+o+1.4,md,H+rh+4),(X+o+1.4,-o,H-e+4),(X+o-.5,-o,H-e+4)],tr,rough=.6)
        m.box(-o,X+o,Y+o-.4,Y+o+3,H-e-1.6,H-e+2,dk(tr,.78),'METAL',rough=.5,metal=.3) # 天溝
        m.cyl((-o,md,H+rh+3),(X+o,md,H+rh+3),2.6,2.6,dk(rc,1.25),'SHINGLE',rough=.5)
        wr=(X,md,H+rh*.36);cx,cy=X*.26,md-half*.35
        # 山牆小圓窗
        q=(X-1,md,H+rh*.34);on=r.random()<.55
        if rh>18:
            m.cyl((X-1,md,q[2]),(X+2.2,md,q[2]),7.6,7.6,tr,rough=.6);m.cyl((X-1,md,q[2]),(X+2.5,md,q[2]),5.6,5.6,'ffc870' if on else '232c44','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.06,metal=0 if on else .8)
            m.box(X,X+3,md-.6,md+.6,q[2]-5.6,q[2]+5.6,tr,weight=2.5);m.box(X,X+3,md-5.6,md+5.6,q[2]-.6,q[2]+.6,tr,weight=2.5)
        roofpt=lambda u,f:(u,md+(md+o)*f,H+rh+3.4-(rh+e)*f);axis=0
    else:
        md=X/2;m.prism([(0,Y-1,H),(X,Y-1,H),(md,Y-1,H+rh)],(0,1.0,0),wc,wm if wm!='STUCCO' else 'SIDING',seed=sd);m.prism([(0,1,H),(X,1,H),(md,1,H+rh)],(0,Y-2,0),dk(wc,.5))
        sl=rh/md;e=o*sl
        for s_ in(1,-1):
            x0=md;x1=md+s_*(md+o);zr=H+rh;ze=H-e
            m.hexa([(x0,-o,zr),(x0,Y+o,zr),(x1,Y+o,ze),(x1,-o,ze)],[(x0,-o,zr+3.4),(x0,Y+o,zr+3.4),(x1,Y+o,ze+3.4),(x1,-o,ze+3.4)],rc,'SHINGLE',rough=.42,seed=sd)
            m.hexa([(md,Y+o-.5,zr-2),(md,Y+o+1.4,zr-2),(x1,Y+o+1.4,ze-2),(x1,Y+o-.5,ze-2)],[(md,Y+o-.5,zr+4),(md,Y+o+1.4,zr+4),(x1,Y+o+1.4,ze+4),(x1,Y+o-.5,ze+4)],tr,rough=.6)
        m.box(X+o-.4,X+o+3,-o,Y+o,H-e-1.6,H-e+2,dk(tr,.78),'METAL',rough=.5,metal=.3)
        m.cyl((md,-o,H+rh+3),(md,Y+o,H+rh+3),2.6,2.6,dk(rc,1.25),'SHINGLE',rough=.5)
        q=H+rh*.34;on=r.random()<.55
        if rh>18:
            m.cyl((md,Y-1,q),(md,Y+2.2,q),7.6,7.6,tr,rough=.6);m.cyl((md,Y-1,q),(md,Y+2.5,q),5.6,5.6,'ffc870' if on else '232c44','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.06,metal=0 if on else .8)
            m.box(md-.6,md+.6,Y,Y+3,q-5.6,q+5.6,tr,weight=2.5);m.box(md-5.6,md+5.6,Y,Y+3,q-.6,q+.6,tr,weight=2.5)
        cx,cy=md-half*.35,Y*.28;roofpt=lambda u,f:(md+(md+o)*f,u,H+rh+3.4-(rh+e)*f);axis=1
    # 煙囪
    zt=H+rh+15;m.box(cx-6,cx+6,cy-5,cy+5,H,zt,'8f5a52','BRICK',rough=.9);m.box(cx-7.4,cx+7.4,cy-6.4,cy+6.4,zt-3,zt,'8a8490','STONE',rough=.9)
    for d in(-2.8,2.8): m.cyl((cx+d,cy,zt),(cx+d,cy,zt+6),2,1.7,'a5664e',rough=.9)
    # 老虎窗、天窗、碟盤
    n=max(w,h);L=max(X,Y)
    if n>=3 and half>=30:
        for k in range(1 if n<5 else 2):
            u=L*(.6 if n<5 else (.34,.74)[k]);on=r.random()<.6;f0,f1=.72,.2;a=roofpt(u,f0);b=roofpt(u,f1);z0=a[2]-4;z1=a[2]+19;dw=10
            def sw(p): return (p[0],p[1],p[2]) if axis==0 else (p[1],p[0],p[2])
            U=u;fr=a[1] if axis==0 else a[0];bk=b[1] if axis==0 else b[0];bk=bk-half*.15
            q=[sw((U-dw,bk,z0)),sw((U+dw,bk,z0)),sw((U+dw,fr,z0)),sw((U-dw,fr,z0))];q2=[(p[0],p[1],z1) for p in q];m.hexa(q,q2,wc,'SIDING')
            g=lambda y0,y1,x0,x1,zz0,zz1,c,mt='PLAIN',**kk:(m.box(x0,x1,y0,y1,zz0,zz1,c,mt,**kk) if axis==0 else m.box(y0,y1,x0,x1,zz0,zz1,c,mt,**kk))
            g(fr-1,fr+1.4,U-7.6,U+7.6,z0+5,z1-1,tr);g(fr-1,fr+1.7,U-5.6,U+5.6,z0+7,z1-3,'ffc870' if on else '232c44','WINDOW' if on else 'GLASS',emis=1 if on else 0,rough=.06,metal=0 if on else .8);g(fr-1,fr+2.2,U-.6,U+.6,z0+7,z1-3,tr,weight=2.5);g(fr-1,fr+2.2,U-5.6,U+5.6,z0+12.6,z0+13.8,tr,weight=2.5)
            for s_ in(-1,1):
                e0=sw((U,bk-6,z1+10));e1=sw((U,fr+4,z1+10));e2=sw((U+s_*(dw+3.5),fr+4,z1-1.5));e3=sw((U+s_*(dw+3.5),bk-6,z1-1.5));up=lambda p:(p[0],p[1],p[2]+2.6);m.hexa([e0,e1,e2,e3],[up(e0),up(e1),up(e2),up(e3)],rc,'SHINGLE',rough=.42)
            t0=[sw((U-dw,fr-1,z1)),sw((U+dw,fr-1,z1)),sw((U,fr-1,z1+9.5))];m.prism(t0,(0,1,0) if axis==0 else (1,0,0),wc,'SIDING')
    elif r.random()<.7:
        a=roofpt(L*.68,.5);m.cyl((a[0],a[1],a[2]-4),(a[0],a[1],a[2]+16),.7,.7,'9aa0b0','METAL',metal=.6,rough=.35,weight=3)
        for z in(9,12,15): m.box(a[0]-(6-z*.2 if axis==0 else .4),a[0]+(6-z*.2 if axis==0 else .4),a[1]-(.4 if axis==0 else 6-z*.2),a[1]+(.4 if axis==0 else 6-z*.2),a[2]+z,a[2]+z+.9,'9aa0b0','METAL',metal=.6,rough=.35,weight=3)
    if L>70 and r.random()<.8:
        a=roofpt(L*.42,.6);m.cyl((a[0],a[1],a[2]-3),(a[0],a[1],a[2]+6),1.8,1.8,'7d8296','METAL',metal=.5,rough=.4);m.cyl((a[0],a[1],a[2]+6),(a[0],a[1],a[2]+8),3,1,'8d93a8','METAL',metal=.5,rough=.4)
    return m,dict(X=X,Y=Y,H=H,top=int(zt+14),lit=lit,doors=doors)
# ------------------------------------------------------------------ 樹
def tree(v):
    r=random.Random(v*13+5);m=Model(v);pal=LEAFP[v%3];lean=r.uniform(-3,3);tz=34
    top=(lean,-lean*.6,tz);m.cyl((0,0,0),(lean*.4,-lean*.2,tz*.55),4.6,3.2,'6d5a58','BARK',rough=.95);m.cyl((lean*.4,-lean*.2,tz*.5),top,3.3,2.5,'6d5a58','BARK',rough=.95)
    for a in range(5):
        t=a*1.256+r.random()*.6;m.cyl((math.cos(t)*9,math.sin(t)*9,-.5),(math.cos(t)*2,math.sin(t)*2,7),.8,2.6,'64524f','BARK',rough=.95)
    cen=(lean,-lean*.6,64);cl=[]
    for a in range(5):
        t=a*1.256+r.random();q=r.uniform(12,18);e=(cen[0]+math.cos(t)*q,cen[1]+math.sin(t)*q,tz+r.uniform(12,24));m.cyl(top,e,2,.9,'64524f','BARK',rough=.95);cl.append((e[0],e[1],e[2]+3,r.uniform(9.5,12)))
    cl+=[(cen[0]+r.uniform(-7,7),cen[1]+r.uniform(-7,7),66+r.uniform(-3,8),r.uniform(12,14)) for _ in range(3)]+[(cen[0]+r.uniform(-4,4),cen[1]+r.uniform(-4,4),80,9.5)]
    for i,(x,y,z,R) in enumerate(cl): leaves(m,(x,y,z),R,int(R*R*1.15),pal,r,1.9,1000+i*4,(cen[0],cen[1],58),.8)
    return m
def bush(v):
    r=random.Random(v+77);m=Model(v);pal=LEAFP[(v*2)%3]
    for i,(x,y,R) in enumerate([(-6,2,8),(6,-2,8.5),(1,5,7)]): leaves(m,(x,y,R*.7),R,int(R*R*1.7),pal,r,1.7,1000+i*4,(0,0,2),.85)
    if v: # 花
        for _ in range(26):
            a=r.random()*6.28;d=r.random()*11;m.ball((math.cos(a)*d,math.sin(a)*d,14-d*.55+r.random()*2),1.3,r.choice(['e8e0f4','c9a8e8','f0b8c8']),'LEAF',grp=1500,crown=(.3,.3,.8),weight=2,sway=.2)
    return m
# ------------------------------------------------------------------ 街道物件
IR='3f4254'
def lamp():
    m=Model(1);k=dict(mat='METAL',rough=.35,metal=.6)
    m.cyl((0,0,0),(0,0,3),6.5,6,IR,**k);m.cyl((0,0,3),(0,0,12),4.4,2.6,IR,**k);m.cyl((0,0,12),(0,0,14),3.4,3.4,dk(IR,1.3),**k);m.cyl((0,0,14),(0,0,70),1.7,1.3,IR,weight=1.5,**k);m.cyl((0,0,58),(0,0,60),2.6,2.6,dk(IR,1.3),**k)
    P=[(0,0,70),(2,-2,76),(6.5,-6.5,79),(11,-11,77),(12.5,-12.5,72)] # 往畫面右邊彎
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.2,1.2,IR,weight=1.6,**k)
    m.cyl((0,0,62),(6.5,-6.5,72),.6,.6,IR,weight=2,**k)
    x,y=12.5,-12.5;m.cyl((x,y,70.5),(x,y,73.5),4.8,1.8,dk(IR,1.2),**k);m.cyl((x,y,63),(x,y,70.5),3.1,4.4,'fff0bc','GLOW',emis=1);m.cyl((x,y,61.6),(x,y,63),3.4,3.4,IR,**k)
    for a in range(4): t=a*1.57+.78;m.cyl((x+math.cos(t)*3.4,y+math.sin(t)*3.4,63),(x+math.cos(t)*4.6,y+math.sin(t)*4.6,71),.45,.45,IR,weight=2.4,**k)
    return m
def car(axis,c):
    m=Model(3);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));g=dict(rough=.16,metal=.35,mat='PAINT')
    def slab(x0,x1,b0,z0,x2,x3,b1,z1,col,**k): m.hexa([(x0,-b0,z0),(x1,-b0,z0),(x1,b0,z0),(x0,b0,z0)],[(x2,-b1,z1),(x3,-b1,z1),(x3,b1,z1),(x2,b1,z1)],col,**k)
    slab(-29,29,13,4.5,-30,30,14.6,9,dk(c,.9),**g);slab(-30,30,14.6,9,-29,29.5,13.6,16,c,**g);slab(9,29.5,13.6,16,11,27.5,12.4,18.4,dk(c,1.06),**g);slab(-29,-17,13.6,16,-27.5,-17,12.4,18.6,dk(c,1.06),**g)
    slab(-18,12,12.8,16,-12,5.5,10.2,27,'1f2a44',mat='GLASS',rough=.05,metal=.85);slab(-12.8,6.3,10.8,26.4,-11.4,5,9.6,28.6,dk(c,1.1),**g)
    for x in(-3.2,): m.hexa([(x-1.3,-13,16),(x+1.1,-13,16),(x+1.1,13,16),(x-1.3,13,16)],[(x-1.2,-10.5,27),(x+1,-10.5,27),(x+1,10.5,27),(x-1.2,10.5,27)],c,**g)
    for s_ in(-1,1):
        m.hexa([(-18.3,s_*12.6,16),(-16,s_*12.6,16),(-16,s_*13.1,16),(-18.3,s_*13.1,16)],[(-12.4,s_*10,27),(-10.4,s_*10,27),(-10.4,s_*10.5,27),(-12.4,s_*10.5,27)],c,weight=1.6,**g);m.hexa([(10.5,s_*12.6,16),(12.6,s_*12.6,16),(12.6,s_*13.1,16),(10.5,s_*13.1,16)],[(4.4,s_*10,27),(6,s_*10,27),(6,s_*10.5,27),(4.4,s_*10.5,27)],c,weight=1.6,**g)
        for x in(-18,18):
            m.cyl((x,s_*10,5.6),(x,s_*14.9,5.6),6.8,6.8,'15151d',mat='PLAIN',rough=.9);m.cyl((x,s_*10,5.6),(x,s_*15.4,5.6),5.6,5.6,'24242e','RUBBER',rough=.85);m.cyl((x,s_*14,5.6),(x,s_*15.9,5.6),3.3,2.6,'a9adc0','METAL',rough=.2,metal=.9);m.cyl((x,s_*15,5.6),(x,s_*16.2,5.6),1,1,'4a4c5c')
        m.box(-9,-6,s_*13.8,s_*14.9,13,14,'c9ccda','METAL',rough=.2,metal=.9,weight=2.5);m.box(2,5,s_*13.8,s_*14.9,13,14,'c9ccda','METAL',rough=.2,metal=.9,weight=2.5)
        m.box(-2.2,-1.8,s_*13.9,s_*14.75,6,16,dk(c,.5),weight=1.2);m.box(9,13,min(s_*13,s_*17),max(s_*13,s_*17),17,20,dk(c,.9),**g)
        m.ball((29.5,s_*10,12.5),(1.6,2.8,2.2),'fdf3cf','GLASS',rough=.05,metal=.4);m.box(-30.3,-29,min(s_*7,s_*12.5),max(s_*7,s_*12.5),11,14.5,'b5343c','GLASS',rough=.1,metal=.3)
    m.box(29,31.4,-13,13,5.2,8.4,'a9adc0','METAL',rough=.2,metal=.8);m.box(-31.4,-29,-13,13,5.2,8.4,'a9adc0','METAL',rough=.2,metal=.8);m.box(29.2,30.4,-6,6,10,13.6,'20222e','CORRUG',rough=.4);m.box(31,31.8,-3.6,3.6,5.6,8,'e4e0d0',weight=2)
    m.box(-27,27,-12,12,1.8,5,'101018')
    return m
def fence(axis,v=0):
    m=Model(axis+v*5);r=m.r;S=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));m.T=S;c='c7bfc4'
    for z in(8,20): m.box(-16,16,-13,-11.6,z,z+2.4,dk(c,.8),'PLANK',ra=40)
    for i in range(5):
        u=-13+i*6.5;t=r.uniform(-.7,.7);hh=26+r.uniform(-1.5,1);
        if v and i==2: t=5;hh=20
        col=dk(c,r.uniform(.82,1.08));m.hexa([(u-2.2,-11.6,0),(u+2.2,-11.6,0),(u+2.2,-10,0),(u-2.2,-10,0)],[(u-2.2+t,-11.6,hh),(u+2.2+t,-11.6,hh),(u+2.2+t,-10,hh),(u-2.2+t,-10,hh)],col,'PLANK',ra=40);m.prism([(u-2.2+t,-11.6,hh),(u+2.2+t,-11.6,hh),(u+t,-11.6,hh+3.4)],(0,1.6,0),dk(col,1.1))
    return m
def bins():
    m=Model(6);r=m.r;k=dict(mat='CORRUG',rough=.35,metal=.55)
    m.cyl((-8,6,0),(-8,6,20),6.2,7.4,'7f8ca0',**k);m.cyl((-8,6,20),(-8,6,22),8.2,8.2,'a4b0c2','METAL',rough=.3,metal=.6);m.cyl((-8,6,22),(-8,6,24.5),7.8,3,'94a0b4','METAL',rough=.3,metal=.6);m.box(-10,-6,5.4,6.6,24,26.5,'5a6476',weight=2)
    m.T=lambda p:(p[0]+8,p[1]-4,p[2]);m.cyl((0,0,0),(0,0,19),6.2,7.4,'6d8a80',**k);m.cyl((2,2,18),(6,5,22),7.8,7.8,'93b0a4','METAL',rough=.3,metal=.6)
    for x,y,z,R in((-1,1,20,4.6),(3,-3,21,4)): m.ball((x,y,z),(R,R,R*.8),'2c2f3c','RUBBER',rough=.3)
    m.T=None
    for x,y,R in((3,13,6.4),(12,10,5.2),(-1,16,4)): m.ball((x,y,R*.7),(R,R,R*.95),'2b2e3b','RUBBER',rough=.28);m.cyl((x,y,R*1.5),(x+.6,y,R*1.5+3),1.6,.8,'3a3e4e',rough=.3,weight=2)
    m.box(-15,-11,12,16,0,3,'a88a5e','PLANK',ra=9)
    return m
def mailbox():
    m=Model(7);k=dict(mat='PAINT',rough=.25,metal=.3);c='b5434f'
    m.box(-1.6,1.6,-1.6,1.6,0,15,'6a4c40','PLANK',ra=2);m.cyl((0,-6,19),(0,8,19),5.4,5.4,c,**k);m.box(-5.4,5.4,-6,8,14,19,c,**k);m.cyl((0,8,19),(0,8.8,19),4.4,4.4,dk(c,1.2),**k);m.box(-4.4,4.4,8,8.8,15,19,dk(c,1.2),**k);m.box(-1.6,1.6,8.6,9.8,20.4,21.8,'e8d8a0','METAL',rough=.3,metal=.8,weight=3)
    m.box(5.4,6.6,-3,-1.6,18,28,'e6c65a',weight=2.5);m.box(5.4,6.6,-3,2,25,28.4,'e6c65a',weight=2);m.hexa([(-4,2,24),(1,1,24.2),(3,5,24),(-2,7,24)],[(-4,2,25),(1,1,25.2),(3,5,25),(-2,7,25)],'f0e8d8')
    return m
def bench():
    m=Model(8)
    for x in(-13,13):
        m.cyl((x,-5,0),(x,-7,26),1.1,1.1,IR,'METAL',rough=.35,metal=.6);m.cyl((x,6,0),(x,6,11),1.1,1.1,IR,'METAL',rough=.35,metal=.6);m.box(x-1,x+1,-6,7,10,11.6,IR,'METAL',rough=.35,metal=.6);m.box(x-1,x+1,-6,8,17,18.4,IR,'METAL',rough=.35,metal=.6)
    for i,y in enumerate((-4,-.4,3.2,6.6)): m.box(-17,17,y-1.4,y+1.4,11.6,13.2,dk('a8714e',1-.06*(i%2)),'PLANK',ra=99,rough=.6)
    for i,z in enumerate((16,20.4,24.8)): m.box(-17,17,-7.4-i*.4,-6-i*.4,z,z+3.2,dk('b07a55',1-.06*(i%2)),'PLANK',ra=99,rough=.6)
    m.box(2,11,-1,5,13.2,14,'d8d2c4','PLAIN')
    return m
def booth():
    m=Model(9);c='b23a48';k=dict(mat='PAINT',rough=.25,metal=.2);a=13
    m.box(-a-1.5,a+1.5,-a-1.5,a+1.5,0,4,'6a6674','STONE');m.box(-a+1,a-1,-a+1,a-1,4,68,'ffdf9a','WINDOW',emis=1)
    for x,y in((-a,a),(a,a),(a,-a)): m.box(x-2.4,x+2,y-2.4,y+2,4,72,c,**k)
    for side in(0,1):
        q=lambda u0,u1,z0,z1,o,col,**kk:m.box(u0,u1,a-2,a+o,z0,z1,col,**kk) if side==0 else m.box(a-2,a+o,u0,u1,z0,z1,col,**kk)
        q(-a,a,4,16,.4,c,**k);q(-a,a,60,72,.8,c,**k)
        for z in(26,37,48): q(-a,a,z,z+1.4,0,c,weight=2.5,**k)
        for u in(-4.4,3.4): q(u,u+1.2,16,60,0,c,weight=2.5,**k)
        q(-9,9,63,69,1.2,'fff0c4',mat='GLOW',emis=1)
        for u in(-6,-2,2,5): q(u,u+1.8,64.5,67.5,1.5,'4a2430',emis=.4)
    m.box(-7,-1,a-2.6,a-1.4,26,42,'2c1a28','WINDOW',emis=.5);m.box(-8,0,a-2.4,a-1.2,40,43,'2c1a28','WINDOW',emis=.5) # 話機
    m.box(-a-3,a+3,-a-3,a+3,72,76,dk(c,1.1),**k);m.hexa([(-a-1,-a-1,76),(a+1,-a-1,76),(a+1,a+1,76),(-a-1,a+1,76)],[(-6,-6,84),(6,-6,84),(6,6,84),(-6,6,84)],c,**k);m.ball((0,0,84),(4,4,2.4),dk(c,1.2),**k)
    return m
def lonedoor():
    m=Model(10)
    m.box(-22,22,-9,9,0,2.4,'8a8490','STONE');m.box(-19,19,-5.5,5.5,2.4,5,'9a94a0','STONE')
    for x in(-15.5,12): m.box(x,x+3.6,-3.4,3.4,5,60,'d6cdd0','PLANK',ra=99,rough=.6)
    m.box(-17,17,-4.4,4.4,60,65,'e2d9da','PLANK',ra=99,rough=.6);m.prism([(-17,-4.4,65),(17,-4.4,65),(0,-4.4,73)],(0,8.8,0),'d6cdd0')
    m.box(-12,12,-1.6,.6,5,60,'ffe2a4','WINDOW',emis=1)
    m.T=lambda p:(-12+(p[0]+12)*.72-(p[1])*.69,2+(p[0]+12)*.69+(p[1])*.72,p[2]) # 半開的門
    m.box(-12,11,-1.2,1.2,5,59,'3f6b78','PLANK',ra=99,rough=.4)
    for z,q in((9,20),(33,20)):
        for x in(-9.4,1): m.box(x,x+7.4,1,1.9,z,z+q,'335966',rough=.4)
    m.ball((8.6,2.6,30),1.5,'f0d080','METAL',rough=.2,metal=.9,weight=3);m.T=None
    return m
def hydrant():
    m=Model(11);c='c4473c';k=dict(mat='PAINT',rough=.3,metal=.3)
    m.cyl((0,0,0),(0,0,2.4),6,6,dk(c,.8),**k);m.cyl((0,0,2.4),(0,0,15),4,4,c,**k);m.cyl((0,0,15),(0,0,17),5,5,dk(c,1.1),**k);m.ball((0,0,17),(4.2,4.2,4.6),c,**k);m.cyl((0,0,20),(0,0,23.5),1.5,1.5,dk(c,1.2),weight=2,**k)
    m.cyl((0,-6.5,11),(0,6.5,11),2,2,dk(c,.95),**k);m.cyl((3,0,10),(6.8,0,10),2.8,2.8,dk(c,1.05),**k);m.cyl((6.4,0,10),(7.6,0,10),1.8,1.8,'e0d6c0','METAL',metal=.7,rough=.3)
    return m
def sign():
    m=Model(12);m.cyl((0,0,0),(0,0,46),1.2,1.2,'8d92a4','METAL',metal=.7,rough=.3,weight=2)
    m.T=lambda p:(p[0]*.95-p[1]*.3,p[0]*.3+p[1]*.95,p[2]);R=11;pts=[(math.cos(a*math.pi/4+.39)*R,math.sin(a*math.pi/4+.39)*R+44) for a in range(8)]
    for R2,o,c in((1,0,'e8e2dc'),(.86,.5,'b8343c')): 
        q=[(p[0]*R2,1.2+o*.6,44+(p[1]-44)*R2) for p in pts];m.poly(q+[(p[0],p[1]+1,p[2]) for p in q],[tuple(range(3)),(8,9,10)]+[(i,(i+1)%8,8+i) for i in range(8)],c,'PAINT',rough=.3)
    for x in(-6,-2.2,1.6,5.2): m.box(x-1,x+1,2.5,3.3,41,47,'f2ece2',weight=2)
    return m
def cone_barrier():
    m=Model(13)
    for x in(-13,13): m.cyl((x,-4,0),(x,0,19),1,1,'8d92a4','METAL',metal=.5,rough=.4,weight=2);m.cyl((x,4,0),(x,0,19),1,1,'8d92a4','METAL',metal=.5,rough=.4,weight=2)
    for i in range(7): x=-17+i*4.86;m.box(x,x+4.86,-1,1.2,12,19,'e07a3c' if i%2 else 'ece4d8','PAINT',rough=.4)
    m.ball((-13,0,21.5),2.6,'ff9a4a','GLOW',emis=1);m.T=lambda p:(p[0]+8,p[1]+12,p[2]);m.box(-5,5,-5,5,0,1.6,'c9602e');m.cyl((0,0,1.6),(0,0,14),4,1,'e0703a',rough=.5);m.cyl((0,0,6),(0,0,9.5),3,2.2,'f0e8dc',rough=.5);return m
def slide():
    m=Model(14);c='d0803c'
    for x in(-12,-4):
        for y in(-6,6): m.cyl((x,y,0),(x,y,42),1.1,1.1,'6f8fa8','METAL',metal=.5,rough=.3,weight=1.6)
    m.box(-13,-3,-7,7,24,26,'c9a24a','PLANK',ra=4)
    for z in(6,12,18): m.cyl((-13,-6,z),(-13,6,z),.9,.9,'6f8fa8','METAL',metal=.5,rough=.3,weight=2)
    for y in(-6,6): m.cyl((-12,y,34),(-4,y,34),.9,.9,'6f8fa8','METAL',metal=.5,rough=.3,weight=2)
    m.hexa([(-3,-5,23),(20,-5,2),(20,5,2),(-3,5,23)],[(-3,-5,25.5),(20,-5,4),(20,5,4),(-3,5,25.5)],c,'PAINT',rough=.2,metal=.2)
    for y in(-6,5): m.hexa([(-3,y,23),(20,y,2),(20,y+1.2,2),(-3,y+1.2,23)],[(-3,y,30),(20,y,8),(20,y+1.2,8),(-3,y+1.2,30)],dk(c,1.1),'PAINT',rough=.2,metal=.2)
    m.hexa([(-15,-9,42),(-1,-9,42),(-1,9,42),(-15,9,42)],[(-8.5,-1,52),(-7.5,-1,52),(-7.5,1,52),(-8.5,1,52)],'b84a50','PLANK',ra=4)
    return m
def swing():
    m=Model(15);k=dict(mat='METAL',metal=.5,rough=.3)
    for x in(-15,15):
        for y in(-9,9): m.cyl((x,y,0),(x*.94,0,40),1.2,1.2,'a85a50',weight=1.6,**k)
    m.cyl((-15,0,40),(15,0,40),1.4,1.4,'a85a50',**k)
    for x,s_ in((-7,3),(7,-2)):
        for d in(-3,3): m.cyl((x+d,0,40),(x+d,s_,13),.4,.4,'9aa0b0',weight=3)
        m.box(x-4,x+4,s_-2.4,s_+2.4,11.6,13,'4a5a7a','RUBBER')
    return m
def springhorse():
    m=Model(16);c='5a8fa8'
    for z in range(4): m.cyl((0,0,z*2),(0,0,z*2+1.2),2.6,2.6,'8d92a4','METAL',metal=.7,rough=.3)
    m.ball((0,0,13),(9,3.6,4.4),c,'PAINT',rough=.25);m.cyl((6,0,14),(10,0,22),2.8,2,c,'PAINT',rough=.25);m.ball((12,0,22.5),(4,2.2,2.6),c,'PAINT',rough=.25);m.box(4,8,-.8,.8,16,24,'e8d8b0',weight=2);m.box(-3,2,-3.8,3.8,15.6,17.6,'b84a50');m.cyl((8,-5,19),(8,5,19),.8,.8,'e8d8b0',weight=2);return m
def crates():
    m=Model(17)
    def cr(x,y,z,s,c):
        m.box(x-s,x+s,y-s,y+s,z,z+2*s,c,'PLANK',ra=4)
        for a in(-s,s-1.6): m.box(x+a,x+a+1.6,y+s,y+s+.8,z,z+2*s,dk(c,1.2),weight=1.5);m.box(x+s,x+s+.8,y+a,y+a+1.6,z,z+2*s,dk(c,1.2),weight=1.5)
        for q in(0,2*s-1.6): m.box(x-s,x+s,y+s,y+s+.8,z+q,z+q+1.6,dk(c,1.15),weight=1.5);m.box(x+s,x+s+.8,y-s,y+s,z+q,z+q+1.6,dk(c,1.15),weight=1.5)
    cr(-6,-4,0,7.5,'9a7250');cr(8,3,0,6.5,'8a6a58');cr(-5,-4,15,5.5,'a98058');return m
def tuft(v):
    r=random.Random(v+300);m=Model(v)
    for _ in range(16):
        a=r.random()*6.28;d=r.random()*6;x,y=math.cos(a)*d,math.sin(a)*d;l=r.uniform(5,10);m.cyl((x,y,0),(x+r.uniform(-3,3),y+r.uniform(-3,3),l),.9,.25,r.choice(['35604f','4c8060','6ea070','8fbf80']),'LEAF',rough=.8,sway=.35,grp=1000+r.randrange(4),weight=2)
    if v%2:
        for _ in range(4): m.ball((r.uniform(-6,6),r.uniform(-6,6),r.uniform(5,9)),1.3,r.choice(['e8e0f4','f0c8d8','f2dc90']),'LEAF',grp=1200,crown=(.3,.3,.9),weight=3,sway=.3)
    return m
def island(v): # 漂在夢外面的碎塊
    r=random.Random(v+900);m=Model(v+40);n=r.choice([7,8]);R=22+v*6;pts=[(math.cos(a*6.283/n+r.random()*.3)*R*r.uniform(.8,1.05),math.sin(a*6.283/n)*R*r.uniform(.8,1.05)) for a in range(n)]
    def ring(k,z): return [(x*k,y*k,z) for x,y in pts]
    def fr(k0,z0,k1,z1,c,mt): a,b=ring(k0,z0),ring(k1,z1);m.poly(a+b,[(0,1,2),(n,n+1,n+2)]+[(i,(i+1)%n,n+i) for i in range(n)],c,mt,rough=.9)
    fr(1,-4,1,0,'8a8a98','STONE');fr(.55,-24,.98,-4,'6a5a62','SOIL');fr(.12,-46,.55,-24,'54465a','SOIL')
    if v==0: T=tree(0);m.L+=T.L
    if v==1: L=lamp();m.L+=L.L
    if v==2:
        for q in(-12,0,12): m.box(q-3,q+3,-13,-11,0,24,'c7bfc4','PLANK',ra=40)
        m.box(-17,17,-13.6,-13,8,10,'b0a8ac');b=mailbox();m.L+=b.L
    return m
# ------------------------------------------------------------------ 地上的小東西（不擋路）
def manhole():
    m=Model(31);k=dict(mat='METAL',rough=.4,metal=.6);m.cyl((0,0,-1),(0,0,.3),12,12,'34363f',**k);m.cyl((0,0,0),(0,0,.7),10.6,10.6,'565a66',**k)
    for a in range(-3,4):
        l=math.sqrt(max(0,95-(a*3)**2));m.box(-l,l,a*3-.5,a*3+.5,.6,1.3,'6e7380',**k)
    for a in(-5,5): m.box(a-.8,a+.8,-1.4,1.4,1,1.5,'1a1b22');
    return m
def grate():
    m=Model(32);m.box(-10,10,-6,6,-1,.4,'14151c');k=dict(mat='METAL',rough=.4,metal=.6)
    for a in range(-9,11,3): m.box(a-.8,a+.8,-6,6,.2,1,'626775',**k)
    for y in(-6.6,5.6): m.box(-11,11,y,y+1,.2,1.1,'70757f',**k)
    return m
def litter(v):
    r=random.Random(v+50);m=Model(33+v);pal=LEAFP[1] if v<2 else LEAFP[0]
    for _ in range((34,20,24)[v]):
        a=r.random()*6.28;d=abs(r.gauss(0,1))*7;m.ball((math.cos(a)*d*1.3,math.sin(a)*d*.9,.5+r.random()*1.2),(1.5,1.2,.5),r.choice(pal[1:]),'LEAF',crown=(r.uniform(-.3,.3),r.uniform(-.3,.3),1),grp=2000+r.randrange(12),sway=.0,weight=2)
    return m
def paper():
    m=Model(36);m.T=lambda p:(p[0]*.8-p[1]*.6,p[0]*.6+p[1]*.8,p[2]);m.box(-6,6,-4.5,4.5,0,.5,'d8d2c4');m.box(-5,0,-3.6,-.5,.4,.8,'8d8a88');
    for i in range(4): m.box(1,5,-3.6+i*1.9,-2.8+i*1.9,.4,.8,'9a9690',weight=2)
    for i in range(2): m.box(-5,0,1+i*1.7,1.8+i*1.7,.4,.8,'9a9690',weight=2)
    return m
def hopscotch():
    m=Model(37);c='dcd6e6';L=lambda x0,x1,y0,y1:m.box(x0,x1,y0,y1,0,.25,c,'STONE',weight=1.4)
    x=-40
    for n in(1,1,2,1,2,1):
        w=n*7
        L(x,x+13,-w,-w+1.1);L(x,x+13,w-1.1,w);L(x,x+1.1,-w,w);L(x+12,x+13.1,-w,w)
        if n==2:L(x,x+13,-.5,.6)
        x+=13
    return m
def chalk():
    m=Model(38)
    for a in range(24):
        t=a*.2618;p=lambda R,q:(math.cos(q)*R,math.sin(q)*R,.1);m.cyl(p(7,t),p(7,t+.27),.6,.6,'f0cf70','STONE',weight=2)
        if a%3==0:m.cyl(p(9.5,t),p(14,t),.6,.6,'f0cf70','STONE',weight=2)
    for q in(-2.4,2.4): m.cyl((q,-2,.1),(q,-.5,.1),.7,.7,'f0cf70',weight=2)
    for a in range(6): t=.4+a*.4;m.cyl((math.cos(t)*4,math.sin(t)*4,.1),(math.cos(t+.4)*4,math.sin(t+.4)*4,.1),.6,.6,'f0cf70',weight=2)
    return m
DECALS=dict(manhole=(manhole,44,26),grate=(grate,46,28),litter_0=(lambda:litter(0),72,42),litter_1=(lambda:litter(1),72,42),litter_2=(lambda:litter(2),72,42),paper=(paper,32,20),hopscotch=(hopscotch,120,66),chalk=(chalk,48,30))
def door_shut():
    m=Model(10)
    m.box(-22,22,-9,9,0,2.4,'8a8490','STONE');m.box(-19,19,-5.5,5.5,2.4,5,'9a94a0','STONE')
    for x in(-15.5,12): m.box(x,x+3.6,-3.4,3.4,5,60,'d6cdd0','PLANK',ra=99,rough=.6)
    m.box(-17,17,-4.4,4.4,60,65,'e2d9da','PLANK',ra=99,rough=.6);m.prism([(-17,-4.4,65),(17,-4.4,65),(0,-4.4,73)],(0,8.8,0),'d6cdd0')
    m.box(-12,12,-1.6,1.2,5,60,'3f6b78','PLANK',ra=99,rough=.4)
    for z,q in((9,20),(33,20)):
        for x in(-9.6,1.6): m.box(x,x+8,1,2,z,z+q,'335966',rough=.4)
    m.ball((9.4,2.8,30),1.5,'f0d080','METAL',rough=.2,metal=.9,weight=3);m.box(-12,12,1,1.6,5,5.8,'ffcf80','GLOW',emis=.8,weight=2)
    for z in(20,44): # 鎖鏈
        for i in range(9): m.ball((-14+i*3.5,4+math.sin(i*1.1)*.6,z-math.sin(i/8*3.14)*4),(1.7,.8,1.1),'8d8396','METAL',rough=.3,metal=.8,weight=2)
    return m
def shard():
    m=Model(41)
    def cr(x,y,z,R,h,lx,ly,c):
        n=5;b=[(x+math.cos(a*1.2566)*R,y+math.sin(a*1.2566)*R,z+h*.35) for a in range(n)];t=(x+lx,y+ly,z+h);d=(x-lx*.4,y-ly*.4,z)
        m.poly(b+[t,d],[(i,(i+1)%n,5) for i in range(n)]+[(i,(i+1)%n,6) for i in range(n)],c,'PLAIN',rough=.05,metal=.2,emis=.55)
    cr(0,0,2,3.6,15,.8,-.8,'9fd0ff');cr(4,2,1,2.2,8,2,1,'7fb4f4');cr(-3.5,2.5,1,2,7,-1.6,1,'b8e4ff');return m
