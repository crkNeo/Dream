"""Mara 的地圖：開得太滿的花店。花從冷藏櫃長到櫃頂再長到走道上，每一束的名牌都還在，名字都是空白的。

物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。整張地圖沒有紅色的花：紅色只留給攻擊預告。"""
from models import *
from hospital import face
WOOD,DARK,PINE,BRASS,ZINC,CARD='8a6a4c','4a3a34','2f5446','d8b060','8f9ca6','f4eedc'
LAV=('5a3f92','7a5cc4','9a80e0','c4b0f4')
STEM=('2c5444','3f7256','5c9668','8cba7a')
BLOOM=('f2ecf6','f2ecf6','f0d684','8ea6ea','d0a4e0')
def lav(m,x,y,z,h,r,lean=0,mat='LEAF',e=0):
    """一枝薰衣草：細莖上一串花。"""
    a=r.random()*6.28;d=lean+r.uniform(0,h*.12);q=lambda t:(x+math.cos(a)*d*t,y+math.sin(a)*d*t,z+h*t)
    m.cyl(q(0),q(.62),.6,.5,STEM[r.randrange(1,3)],mat,emis=e,sway=.3,weight=1.6);k=r.randrange(3)
    for i,t in enumerate((.58,.72,.86,1)): m.ball(q(t),(1.75-.3*i,1.75-.3*i,1.9),LAV[min(3,k*(i<3)+(i+1)//2)],mat,emis=e,grp=1500+k*4+i,sway=.35,weight=2,crown=(.35,.35,.85))
def bloom(m,x,y,z,c,r,s=1.,mat='LEAF',e=0):
    """一朵圓的花。"""
    m.ball((x,y,z),(2.3*s,2.3*s,1.7*s),c,mat,emis=e,grp=1600+r.randrange(12),sway=.2,weight=2,crown=(.3,.3,.9))
    if c!=BLOOM[2]: m.ball((x+.5*s,y+.5*s,z+1.3*s),(.9*s,.9*s,.7*s),'e8c860',mat,emis=e,grp=1630,weight=3)
def tag(m,x,y,z,a=0.,k=2.6):
    """名牌。名字的地方是空的。"""
    q=lambda u,v:(x+u*math.cos(a)+.8,y-u*math.sin(a)+.8,z+v)
    b=[q(-k,-k*.62),q(k,-k*.62),q(k,k*.62),q(-k,k*.62)];m.hexa(b,[(p[0]+.5,p[1]+.5,p[2]) for p in b],CARD,rough=.8,weight=4)
def bunch(m,x,y,z,R,h,r,kind=0,n=None):
    """一把花。kind：0 薰衣草、1 雛菊、2 黃花、3 藍花、4 只剩葉子。"""
    for i in range(n or int(R*R*.5)+6):
        a=r.random()*6.28;d=R*math.sqrt(r.random());u,v=x+math.cos(a)*d,y+math.sin(a)*d
        if i%3==0: m.ball((u,v,z+h*r.uniform(.15,.5)),(2.2,2.2,1.5),STEM[r.randrange(4)],'LEAF',grp=1700+r.randrange(4),sway=.15,crown=(math.cos(a)*.5,math.sin(a)*.5,.7))
        elif kind==0: lav(m,u,v,z+h*.2,h*r.uniform(.7,1.05),r)
        else: m.cyl((x+(u-x)*.5,y+(v-y)*.5,z),(u,v,z+h*(.95-.3*d/R)),.5,.5,STEM[1],'LEAF',sway=.2,weight=1.5);kind<4 and bloom(m,u,v,z+h*(1-.3*d/R),(None,'f2ecf6','f0d684','8ea6ea')[kind],r)
def pail(m,x,y,h=13,R=6,z=0,c=ZINC):
    m.cyl((x,y,z),(x,y,z+h),R*.78,R,c,'METAL',rough=.35,metal=.5);m.cyl((x,y,z+h-1.2),(x,y,z+h+.4),R+.5,R+.5,dk(c,1.15),'METAL',rough=.3,metal=.6);m.cyl((x,y,z+h),(x,y,z+h+.6),R-.6,R-.6,'22384a','GLASS',rough=.05)
def bucket(m,x,y,kind,r,h=13,R=6,z=0,tall=15,c=ZINC):
    """一桶花，前面掛一張空白的名牌。"""
    pail(m,x,y,h,R,z,c);bunch(m,x,y,z+h-1,R*.95,tall,r,kind);tag(m,x+R*.66,y+R*.66,z+h*.6,.78)
def mound(m,x,y,z,R,r,n,flowers=.5,sq=.6):
    """一叢長過頭的花，底下是葉子。"""
    for _ in range(n):
        a=r.random()*6.28;d=math.sqrt(r.random());u,v=x+math.cos(a)*R*d,y+math.sin(a)*R*d;w=z+math.sqrt(max(0,1-d*d))*R*sq;C=(math.cos(a)*d*.8,math.sin(a)*d*.8,.8)
        if r.random()>flowers: m.ball((u,v,w+r.uniform(-1.5,.5)),(2.4,2.4,1.6),STEM[min(3,int((1-d)*2+r.random()*2.4))],'LEAF',grp=1700+r.randrange(6),sway=.12,crown=C)
        elif r.random()<.8: lav(m,u,v,w-2,r.uniform(7,11),r,2*d)
        else: bloom(m,u,v,w+1,r.choice(BLOOM),r,.9)
def vines(m,X,Y,z,r,n,drop):
    """從櫃頂垂下來的花藤，兩面看得到的牆都有。"""
    for _ in range(n):
        s=r.random()<X/(X+Y);u=r.uniform(2,(X if s else Y)-2);l=drop*r.uniform(.35,1);p=(lambda q,o,h:(q,Y+o,h)) if s else (lambda q,o,h:(X+o,q,h))
        for i in range(int(l/2.4)):
            h=z-i*2.4;u+=r.uniform(-.8,.8);k=r.random();c=(.3,.8,.5) if s else (.8,.3,.5)
            m.ball(p(u,1.6+r.random()*1.6,h),(1.9,1.9,1.7) if k<.6 else (1.5,1.5,1.9),STEM[r.randrange(1,4)] if k<.6 else LAV[r.randrange(1,4)],'LEAF',grp=1750+r.randrange(6),crown=c,sway=.1)
def house(w,h,v):
    """一排冷藏櫃。v 越大，花越滿：最後整座櫃子只剩幾扇還亮著的玻璃。"""
    r=random.Random(w*61+h*37+v*13);m=Model(w*7+h*5+v);X,Y=w*32,h*32;H=58;wb,at=face(m,X,Y);lit=[];doors=[]
    m.box(1,X-1,1,Y-1,0,H,'24382f',rough=.7)
    for s,n in((1,X),(2,Y)):
        wb(s,-.5,n+1,0,7,-1,2.4,PINE,'PAINT',rough=.35);wb(s,-.5,n+1,6,7.4,-1,3,BRASS,'METAL',rough=.3,metal=.7,weight=1.5);wb(s,-.5,n+1,H-7,H,-1,2.4,PINE,'PAINT',rough=.35);W=13.4
        for i in range(n//32):
            u=i*32+16;wb(s,u-16,u-13.6,6,H-6,-1,2,PINE,'PAINT',rough=.35);wb(s,u+13.6,u+16,6,H-6,-1,2,PINE,'PAINT',rough=.35)
            on=r.random()<.9-.1*v;z=8;T=H-15
            if on:
                wb(s,u-W,u+W,z,z+T,-1,.8,'e8c48c','WINDOW',emis=.62);wb(s,u-W,u+W,z+T-3,z+T-1,-1,1.4,'fff4d8','WINDOW',emis=1);lit.append([s,round(u,1),z,W,T])
            else: wb(s,u-W,u+W,z,z+T,-1,.8,'22383c','GLASS',rough=.05,metal=.8)
            e=.72 if on else 0;M='WINDOW' if on else 'PLAIN'
            for f,zz in enumerate((z,z+20)): # 兩層架子，每層三桶，標籤都是空的
                wb(s,u-W,u+W,zz,zz+1.8,-1,1.9,'6a5a48',M,emis=e*.7)
                for j,g in enumerate((-9,0,9)):
                    k=r.choice((0,0,0,1,2,3));bc=dk(ZINC,.8);wb(s,u+g-3,u+g+3,zz+1.8,zz+7,-1,1.6,bc,M,emis=e*.7);wb(s,u+g-1.8,u+g+1.8,zz+3,zz+5.2,-1,2.4,CARD,M,emis=e,weight=4)
                    for _ in range(9):
                        p=at(s,u+g+r.uniform(-4,4),1.2+r.random(),zz+7.6+r.random()*8);c=r.choice(LAV[1:]) if k==0 else (None,'f2ecf6','f0d684','8ea6ea')[k]
                        m.ball(p,(1.5,1.5,1.9 if k==0 else 1.5),c if r.random()<.72 else STEM[2],M,emis=e,grp=1800+r.randrange(9),weight=2)
            wb(s,u-.6,u+.6,z,z+T,-1,2.4,PINE,'PAINT',rough=.3,weight=2);wb(s,u+2,u+3.2,z+15,z+25,-1,4,BRASS,'METAL',rough=.25,metal=.8,weight=3)
    # 條紋雨遮：薰衣草紫和米白
    for s,n in((1,X),(2,Y)):
        k=n//8
        for i in range(k):
            a,b=i*8,i*8+8;c=dk('8a72c4',1.05) if i%2 else 'e8dfd2';q=lambda u,o,z:(u,Y+o,z) if s==1 else (X+o,u,z)
            m.hexa([q(a,0,H-4),q(b,0,H-4),q(b,12,H-11),q(a,12,H-11)],[q(a,0,H+1),q(b,0,H+1),q(b,12,H-8.6),q(a,12,H-8.6)],c,rough=.85);m.hexa([q(a,11.4,H-14),q(b,11.4,H-14),q(b,12.4,H-14),q(a,12.4,H-14)],[q(a,11.4,H-8.8),q(b,11.4,H-8.8),q(b,12.4,H-8.8),q(a,12.4,H-8.8)],dk(c,.86) if type(c)==str else dk(c,.86),rough=.85)
    # 櫃頂的花箱，滿到往外掉
    m.box(-1,X+1,-1,Y+1,H-1,H+3,PINE,'PAINT',rough=.4);m.box(2,X-2,2,Y-2,H+2,H+4,'3a2f2c',rough=1);g=16-v
    for a in range(int(X//g)):
        for b in range(int(Y//g)):
            if r.random()<.5+.13*v: mound(m,(a+.5)*X/(X//g)+r.uniform(-3,3),(b+.5)*Y/(Y//g)+r.uniform(-3,3),H+3,r.uniform(8,10)+v*.7,r,30+v*4,.42)
            else: r.random()<.5 and bucket(m,(a+.5)*X/(X//g),(b+.5)*Y/(Y//g),r.randrange(4),r,9,5,H+3,11,r.choice((ZINC,'6a9078')))
    vines(m,X+4,Y+4,H-2,r,int((X+Y)/32*(1+v*1.1)),22+v*8)
    for _ in range(int((X+Y)/14)): # 櫃腳邊也長出來了
        s=r.random()<X/(X+Y);u=r.uniform(3,(X if s else Y)-3);p=(u,Y+5) if s else (X+5,u);mound(m,*p,0,4+v*.5,r,9,.35,.8)
    return m,dict(X=X,Y=Y,H=H,top=H+28,lit=lit,doors=doors)
def lamp():
    """彎桿上掛一顆鎢絲燈泡，花藤已經爬上來了。燈的位置和路燈一樣。"""
    m=Model(1);r=random.Random(3);k=dict(mat='METAL',rough=.35,metal=.6)
    m.cyl((0,0,0),(0,0,3),7,6,PINE,'PAINT',rough=.35);m.cyl((0,0,3),(0,0,76),1.6,1.3,PINE,weight=1.6,**k)
    P=[(0,0,75),(2,-2,82),(6.5,-6.5,85),(11,-11,82.5),(12.5,-12.5,77)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.2,1.2,PINE,weight=1.6,**k)
    x,y=12.5,-12.5;m.cyl((x,y,71),(x,y,77),2,1.4,BRASS,**k);m.ball((x,y,66.5),(4.3,4.3,5.2),'ffd890','GLOW',emis=1);m.ball((x,y,66.5),(1.8,1.8,2.6),'fffbe8','GLOW',emis=1,weight=3)
    for i in range(46):
        a=i*.62;z=2+i*1.5;m.ball((math.cos(a)*2.6,math.sin(a)*2.6,z),(2.1,2.1,1.5),STEM[1+i%3] if i%4 else LAV[1+i%3],'LEAF',grp=1700+i%5,sway=.05,crown=(math.cos(a)*.7,math.sin(a)*.7,.5))
    mound(m,0,0,0,8,r,26,.4,.6);return m
def tall(v):
    """擋視線的東西：階梯花架、緞帶捲牆、長到比人高的一桶薰衣草。"""
    m=Model(60+v);r=random.Random(v+5)
    if v==0:
        for x in(-14,12):
            m.hexa([(x,-10,0),(x+2,-10,0),(x+2,-8,0),(x,-8,0)],[(x,-10,58),(x+2,-10,58),(x+2,-8,58),(x,-8,58)],WOOD,'PLANK',ra=99);m.hexa([(x,12,0),(x+2,12,0),(x+2,14,0),(x,14,0)],[(x,-9,58),(x+2,-9,58),(x+2,-7,58),(x,-7,58)],WOOD,'PLANK',ra=99)
        for i,(z,y0,y1) in enumerate(((8,-10,13),(26,-10,6),(44,-10,0))):
            m.box(-15,15,y0,y1,z,z+2,dk(WOOD,1.1),'PLANK',ra=6)
            for j,x in enumerate((-9.4,0,9.4)): bucket(m,x,y1-5,(0,1,0,2,0,3,0,0,1)[i*3+j],r,8,4.2,z+2,10,(ZINC,'6a9078','b8a888')[(i+j)%3])
        mound(m,0,-4,60,11,r,34,.5,.4)
    elif v==1: # 緞帶捲，一捲一捲都拉出一截
        m.box(-15,15,-7,-4,0,62,WOOD,'PLANK',ra=7);m.box(-16,16,-8,6,0,4,DARK);m.box(-16,16,-8,-2,61,64,dk(WOOD,1.15))
        cs=('8a72c4','e8dfd2','6a9078','c4b0f4','e0c070','7f9ad0')
        for i in range(4):
            z=11+i*14.4;m.cyl((-15,0,z),(15,0,z),.9,.9,BRASS,'METAL',metal=.7,rough=.3)
            for j in range(4):
                x=-11.2+j*7.5;c=cs[(i*3+j*2)%6];m.cyl((x-2.3,0,z),(x+2.3,0,z),5.6,5.6,c,rough=.45);m.cyl((x-3,0,z),(x-2.2,0,z),6.4,6.4,CARD);m.cyl((x+2.2,0,z),(x+3,0,z),6.4,6.4,CARD);m.cyl((x+2.9,0,z),(x+3.3,0,z),2,2,DARK)
                if (i+j)%2: m.box(x-2,x+2,5,5.8,z-10-3*(j%3),z,dk(c,1.1),rough=.5)
        mound(m,-4,-4,63,9,r,26,.5,.5)
    else:
        pail(m,0,0,20,10,c='6a9078');tag(m,7,7,11,.78,3.6)
        for _ in range(60): a=r.random()*6.28;d=9*math.sqrt(r.random());lav(m,math.cos(a)*d*.7,math.sin(a)*d*.7,18,r.uniform(26,46)*(1.1-.04*d),r,d*.8)
        for _ in range(60): a=r.random()*6.28;d=r.uniform(3,11);m.ball((math.cos(a)*d,math.sin(a)*d,20+r.random()*16*(1-d/16)),(2.6,2.6,1.7),STEM[r.randrange(4)],'LEAF',grp=1700+r.randrange(6),crown=(math.cos(a)*.7,math.sin(a)*.7,.6),sway=.15)
        for _ in range(12): a=r.random()*6.28;d=r.uniform(6,14);lav(m,math.cos(a)*10,math.sin(a)*10,16,r.uniform(12,20),r,d)
    return m
def table(axis,v):
    """矮花台：兩張木桌併著，桶子把桌面擠滿了。"""
    m=Model(4+v);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));r=random.Random(v*7+axis+3)
    if v==3: # 倒了的一桶，水和花流了一地
        m.ball((6,4,.1),(22,13,.4),'3f5a68',rough=.05);m.cyl((-18,-3,7),(-2,2,7.5),6,7.4,ZINC,'METAL',rough=.35,metal=.5);m.cyl((-2.4,2,7.5),(-1.4,2.3,7.5),6.4,6.4,'1c2a34')
        for _ in range(26): a=r.uniform(-.7,.8);l=r.uniform(8,26);x,y=-2+math.cos(a)*l,3+math.sin(a)*l;x2,y2=x+math.cos(a)*9,y+math.sin(a)*9;m.cyl((x-4,y-2,1),(x,y,1.4),.6,.6,STEM[2],'LEAF',weight=1.5);[m.ball((x+(x2-x)*t,y+(y2-y)*t,1.8),(1.9,1.6,1.4),LAV[r.randrange(1,4)],'LEAF',grp=1500+r.randrange(8),weight=2) for t in(0,.33,.66)]
        bucket(m,-16,12,1,r,12,6.4);bucket(m,18,-12,0,r,13,6.6);return m
    for x in(-26,23): [m.box(x,x+3,y,y+3,0,13,DARK) for y in(-15,12)]
    m.box(-28,28,-17,17,13,15.6,WOOD,'PLANK',ra=7,rough=.6);m.box(-28.6,28.6,16.4,17.6,9,15.2,PINE,'PAINT');m.box(27.4,28.6,-17,17,9,15.2,PINE,'PAINT')
    for i in range(4):
        for j in range(2): bucket(m,-20.5+i*13.6,-8+j*15.4,((0,0,1,0,0,0,2,0),(1,0,0,3,0,1,0,0),(0,2,0,0,3,0,0,2))[v][i*2+j],r,8,5.6,15.4,12+(1-j)*4,(ZINC,'6a9078','b8a888')[(i+j+v)%3])
    return m
def bouquet(m,x,y,z,a,k=1.,c='efe4d0',seed=1,rib='c4b0f4'):
    """一束包好的薰衣草，平放著，緞帶打了結。"""
    r=random.Random(seed);U,V=(math.cos(a),math.sin(a)),(-math.sin(a),math.cos(a));q=lambda u,v,h:(x+(U[0]*u+V[0]*v)*k,y+(U[1]*u+V[1]*v)*k,z+h*k)
    m.hexa([q(-9,-1.6,.6),q(6,-6.4,.4),q(6,6.4,.4),q(-9,1.6,.6)],[q(-9,-1.2,3.2),q(6,-5,5),q(6,5,5),q(-9,1.2,3.2)],c,rough=.9);m.hexa([q(-9,-1.8,2.6),q(2,-5.8,4),q(6,0,5.4),q(-9,.6,3.4)],[q(-9,-1.8,3.3),q(2,-5.8,5),q(6,0,6.8),q(-9,.6,4)],dk(c,1.08),rough=.9)
    for i in range(26):
        v=r.uniform(-1,1);l=r.uniform(8,15);h=r.uniform(2,6);[m.ball(q(l-4+t*2,v*(4+l*.28),h+.3*t),(1.7*k,1.7*k,1.6*k),LAV[min(3,r.randrange(3)+(t>1))],'LEAF',grp=1500+r.randrange(10),weight=2.5,crown=(.3,.3,.9)) for t in range(3)]
    m.cyl(q(-4.6,-3,2.6),q(-4.6,3,2.6),2.3*k,2.3*k,rib,rough=.4)
    for s in(-1,1): m.ball(q(-5+s*1.4,s*2.6,5),(2.2*k,2.2*k,1.1*k),rib,rough=.4,weight=2);m.cyl(q(-5,0,4.8),q(-9-s,s*5,1.4),.8*k,.6*k,dk(rib,.9),weight=2)
def bench():
    """店裡的木凳，上面擱著一束包好的花，名牌是空的。"""
    m=Model(8)
    for x in(-14,14):
        for y in(-6,6): m.cyl((x,y,0),(x*.94,y*.8,11.6),1.3,1.4,DARK,rough=.6)
    for i,y in enumerate((-5.4,-1.8,1.8,5.4)): m.box(-18,18,y-1.7,y+1.7,11.4,13.4,dk(WOOD,1.14-.08*(i%2)),'PLANK',ra=99,rough=.6)
    bouquet(m,1,0,13.2,.12,.95,'e4d6bc');m.box(-15,-10,1,5,13.3,13.9,CARD,weight=4);return m
def pails():
    m=Model(12);r=random.Random(6);bucket(m,-8,-5,0,r,14,6.6,tall=17);bucket(m,8,-3,1,r,12,6,tall=13,c='6a9078');bucket(m,-1,9,0,r,9,5.6,tall=12,c='b8a888');return m
def register():
    """收銀台：抽屜開著，旁邊的插卡座插滿沒寫字的卡。"""
    m=Model(9);m.box(-11,11,-9,9,0,28,PINE,'PAINT',rough=.35);m.box(-12,12,-10,10,28,30.4,WOOD,'PLANK',ra=6);m.box(-8,8,9,10,5,23,dk(PINE,1.25),'PAINT')
    m.box(-9,3,-7,5,30.4,37,BRASS,'METAL',rough=.3,metal=.6);m.hexa([(-9,-7,37),(3,-7,37),(3,2,37),(-9,2,37)],[(-9,-7,46),(3,-7,46),(3,-3,46),(-9,-3,46)],dk(BRASS,.9),'METAL',rough=.3,metal=.6)
    for i in range(3):
        for j in range(3): m.ball((-7+i*3.8,-.5+j*-.1+1.6-j*1.3,39+j*2.4),1.1,CARD,weight=2)
    m.box(-7,1,-6.4,-5,46,51,DARK);m.box(-6,0,-5.2,-4.6,47,50,'ffe0a0','WINDOW',emis=.9);m.box(-8,2,5,9,31,34,DARK)
    for i in range(3): tag(m,7,2-i*4,34+i*3.4,.78,3)
    m.cyl((7.6,-2,30),(7.6,-2,42),.7,.7,BRASS,weight=2);return m
def can():
    """澆水壺，水還在滴。"""
    m=Model(17);c='6a9078';p=dict(mat='PAINT',rough=.3,metal=.3);m.ball((9,8,.1),(8,6,.35),'3f5a68',rough=.05);m.cyl((0,0,0),(0,0,14),7,6.4,c,**p);m.cyl((0,0,14),(0,0,15.4),6.8,6.8,dk(c,1.15),**p);m.cyl((0,0,15),(0,0,15.8),5,5,'1c2a34')
    m.cyl((4,-5,4),(9,-10,17),1.6,1.2,c,**p);m.cyl((9,-10,17),(10.6,-11.6,18),3.2,3.6,dk(c,1.15),**p);P=[(-4,5,4),(-8,10,10),(-6,8,20),(0,0,21),(3,-4,16)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1,1,dk(c,1.15),weight=2,**p)
    return m
def board():
    """門口的黑板，價錢全擦掉了，只剩擦過的痕跡。"""
    m=Model(13);r=random.Random(4)
    for s in(-1,1): m.hexa([(-13,s*8-1,0),(13,s*8-1,0),(13,s*8+1,0),(-13,s*8+1,0)],[(-13,s*1.2-1,42),(13,s*1.2-1,42),(13,s*1.2+1,42),(-13,s*1.2+1,42)],WOOD,'PLANK',ra=99,rough=.6)
    f=lambda x,z,o=0:(x,9.2-(z/42)*6.9+o,z)
    m.hexa([f(-10.6,7),f(10.6,7),f(10.6,7,1),f(-10.6,7,1)],[f(-10.6,38),f(10.6,38),f(10.6,38,1),f(-10.6,38,1)],'26342f',rough=.9)
    for i in range(5): z=11+i*5;W=r.uniform(12,18);m.hexa([f(-8.6,z,.6),f(-8.6+W,z,.6),f(-8.6+W,z,1.3),f(-8.6,z,1.3)],[f(-8.6,z+2.2,.6),f(-8.6+W,z+2.2,.6),f(-8.6+W,z+2.2,1.3),f(-8.6,z+2.2,1.3)],'52655c',rough=.95,weight=1.4)
    mound(m,0,0,42,10,r,34,.55,.45);return m
def spools():
    """緞帶架，一捲滾到地上，拉得很長。"""
    m=Model(14);r=random.Random(2)
    for x in(-15,13): m.box(x,x+2,-5,5,0,26,WOOD,'PLANK',ra=9)
    m.cyl((-14,0,20),(14,0,20),1,1,BRASS,'METAL',metal=.7,rough=.3)
    for i,c in enumerate(('8a72c4','e8dfd2','6a9078','e0c070')): x=-10+i*6.8;m.cyl((x-2,0,20),(x+2,0,20),6.4,6.4,c,rough=.45);m.cyl((x+1.9,0,20),(x+2.6,0,20),7.2,7.2,CARD);m.cyl((x-2.6,0,20),(x-1.9,0,20),7.2,7.2,CARD);m.box(x-1.7,x+1.7,6,6.8,4+i%3*3,20,dk(c,1.1))
    m.cyl((9,12,4.4),(13,13,4.4),4.4,4.4,'9a80e0',rough=.45);P=[(9,12,.6),(0,14,.6),(-8,10,.6),(-16,15,.6)]
    for a,b in zip(P,P[1:]): m.cyl(a,b,1.2,1.2,'9a80e0',weight=1.6)
    return m
def crate():
    """剛到的一箱花，還沒拆。"""
    m=Model(18);r=random.Random(9)
    for z in(0,6,12): m.box(-13,13,-9,9,z+.6,z+5,dk(WOOD,1.05+.08*(z//6%2)),'PLANK',ra=99,rough=.8)
    for x in(-12,10): m.box(x,x+2.4,9,10,0,17,dk(WOOD,1.25));m.box(13,14,x*.7,x*.7+2.2,0,17,dk(WOOD,1.25))
    m.box(-12,12,-8,8,15,17.4,DARK)
    for x,k in((-7,0),(1,0),(8,2)): bunch(m,x,0,16,6,14,r,k)
    tag(m,2,9.2,9,0,4.4);return m
def sprout(v):
    """從地上冒出來的花，矮的，不擋預告。"""
    r=random.Random(v+300);m=Model(300+v)
    for _ in range(9): a=r.random()*6.28;d=r.random()*6;m.ball((math.cos(a)*d,math.sin(a)*d,1+r.random()*2),(2,2,1.1),STEM[r.randrange(4)],'LEAF',grp=1700+r.randrange(4),crown=(math.cos(a)*.4,math.sin(a)*.4,.9),sway=.1)
    for _ in range((6,4,7,3)[v]):
        a=r.random()*6.28;d=r.random()*6;p=(math.cos(a)*d,math.sin(a)*d)
        if v in(0,2): lav(m,*p,1,r.uniform(6,10),r)
        else: m.cyl((*p,0),(*p,5),.5,.5,STEM[1],'LEAF',weight=1.5);bloom(m,*p,r.uniform(5,7),('f2ecf6','f0d684')[v//2],r,.85)
    return m
def patch(v):
    """規則用的花：長滿一格、到膝蓋那麼高。v：0 剛冒出來、1 半滿、2 開滿。"""
    r=random.Random(v+40);m=Model(90+v);R=(7,11,14)[v]
    for _ in range((16,34,52)[v]): a=r.random()*6.28;d=R*math.sqrt(r.random());m.ball((math.cos(a)*d,math.sin(a)*d,1+r.random()*3),(2.4,2.4,1.4),STEM[r.randrange(4)],'LEAF',grp=1700+r.randrange(6),crown=(math.cos(a)*.4,math.sin(a)*.4,.9),sway=.15)
    for _ in range((8,22,38)[v]): a=r.random()*6.28;d=R*math.sqrt(r.random());lav(m,math.cos(a)*d,math.sin(a)*d,1,r.uniform(7,10)+v*2.4,r,1)
    for _ in range((1,3,5)[v]): a=r.random()*6.28;d=R*math.sqrt(r.random());bloom(m,math.cos(a)*d,math.sin(a)*d,8+v*2,r.choice(BLOOM),r)
    return m
KING={f'bloom_{v}':(lambda v=v:patch(v),64,52,32,34) for v in range(3)}
def planter(axis,v=0):
    """走道邊的花槽，花往走道這邊倒過來。"""
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));r=random.Random(v*3+axis+1)
    m.box(-16,16,-15,-8,0,8,PINE if v==0 else WOOD,'PAINT' if v==0 else 'PLANK',rough=.4);m.box(-16,16,-15.4,-7.6,7,8.6,dk(PINE,1.3),'PAINT');m.box(-15,15,-14,-9,8,9,DARK)
    for i in range(26):
        x=r.uniform(-15,15);y=r.uniform(-14.5,-7.5)
        if i%3==0: lav(m,x,y,8,r.uniform(9,15),r,2)
        elif i%7==1: bloom(m,x,y,r.uniform(12,15),r.choice(BLOOM),r,.9)
        else: m.ball((x,y+r.random()*2,9+r.random()*3),(2.4,2.4,1.6),STEM[r.randrange(4)],'LEAF',grp=1700+r.randrange(5),crown=(.2,.5,.8),sway=.1)
    m.box(-3,3,-8,-7,2.4,6,CARD,weight=4);return m
def shopdoor(is_open):
    """店門。門框上長滿了花，鈴鐺還掛著。"""
    m=Model(10);r=random.Random(11);m.box(-23,23,-9,9,0,2.6,'8f9a94','STONE',rough=.9)
    for x in(-17,13): m.box(x,x+4,-4,4,2.6,60,PINE,'PAINT',rough=.35)
    m.box(-19,19,-5,5,58,64,PINE,'PAINT',rough=.35);m.box(-19,19,5,5.8,59.6,60.8,BRASS,'METAL',metal=.7,rough=.3,weight=2)
    if is_open:
        m.box(-13,13,-2,0,2.6,58,'ffe6b8','WINDOW',emis=1);T=lambda p:(-12+(p[0]+12)*.66-p[1]*.75,3+(p[0]+12)*.75+p[1]*.66,p[2]);m.T=T
    m.box(-13,13,-1,1.4,3,58,dk(PINE,1.2),'PAINT',rough=.3)
    m.box(-9.4,9.4,1,2,18,54,'ffd8a0' if is_open else '2c4448','WINDOW' if is_open else 'GLASS',emis=.8 if is_open else 0,rough=.05,metal=0 if is_open else .7);m.box(-.7,.7,1,2.6,18,54,dk(PINE,1.2),weight=2);m.box(-9.4,9.4,1,2.6,35,36.4,dk(PINE,1.2),weight=2)
    m.box(-9,9,1,2,6,14,dk(PINE,.9));m.ball((10.6,3,28),1.6,BRASS,'METAL',rough=.2,metal=.9,weight=3)
    if not is_open: m.box(-5,5,2,3.2,40,47,CARD,weight=4);m.cyl((-4,2.6,47),(0,2.6,51),.4,.4,DARK,weight=3);m.cyl((4,2.6,47),(0,2.6,51),.4,.4,DARK,weight=3)
    m.T=None;m.cyl((9,6,58),(9,8,54),.6,.6,BRASS,weight=2);m.cyl((9,8,49.6),(9,8,54),2.8,1.2,BRASS,'METAL',rough=.2,metal=.8)
    for i in range(9): a=-20+i*5;mound(m,a,0,63-abs(i-4)*.6,6.4,r,20,.5,.7)
    for s in(-1,1):
        for i in range(9): mound(m,s*18.6,3,8+i*6.4,3.8,r,8,.45,.8)
        mound(m,s*19,5,0,6.6,r,22,.5,.8)
    return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];r=random.Random(v+70);m.L+=(pails() if v==0 else lamp() if v==1 else tall(2)).L
    for _ in range(4): a=r.random()*6.28;mound(m,math.cos(a)*15,math.sin(a)*15,0,5,r,16,.45,.7)
    return m
def kraft():
    """沒用到的包裝紙，攤在地上。"""
    m=Model(36);m.T=lambda p:(p[0]*.86-p[1]*.5,p[0]*.5+p[1]*.86,p[2]);m.box(-10,10,-7,7,0,.4,'b8966c');m.box(-10,-7,-7,7,.3,.9,'cbab82');m.box(-4,-3.4,-7,7,.3,.7,'a08058',weight=2);m.box(3,3.6,-7,7,.3,.7,'a08058',weight=2);return m
def ribbon():
    r=random.Random(8);m=Model(37);P=[(-52+i*5.2,math.sin(i*.75)*9+r.uniform(-1,1),.6) for i in range(21)]
    for i,(a,b) in enumerate(zip(P,P[1:])): m.cyl(a,b,1.5,1.5,('a890e8','8a72c4')[i//2%2],weight=2)
    m.cyl((54,-2,0),(54,-2,3.4),5,5,'8a72c4');m.cyl((54,-2,3.2),(54,-2,4),5.6,5.6,CARD);m.cyl((54,-2,4),(54,-2,4.4),1.8,1.8,DARK);return m
def wreath():
    m=Model(38);r=random.Random(5)
    for i in range(54): a=i*.1164;R=11+r.uniform(-1.6,1.6);m.ball((math.cos(a)*R,math.sin(a)*R*.95,.8),(1.7,1.5,.8),r.choice(LAV[1:]+STEM[1:]),'LEAF',grp=1500+i%9,weight=2,crown=(0,0,1))
    return m
def drain():
    """地上的排水孔，卡著花瓣。"""
    m=Model(32);k=dict(mat='METAL',rough=.4,metal=.6);m.cyl((0,0,-1),(0,0,.4),9,9,'14201e',**k)
    for a in range(-2,3): l=math.sqrt(72-(a*3.4)**2);m.box(-l,l,a*3.4-.8,a*3.4+.8,.2,1,'6f8078',**k)
    for x,y in((-3,2),(4,-3),(1,5)): m.ball((x,y,1.2),(1.8,1.4,.6),LAV[2],'LEAF',weight=2)
    return m
def petals(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range((26,20,16)[v]):
        a=r.random()*6.28;d=abs(r.gauss(0,1))*7;m.ball((math.cos(a)*d*1.3,math.sin(a)*d*.9,.5+r.random()*.8),(1.5,1.1,.5),r.choice(LAV[1:]+(BLOOM[0],STEM[2])),'LEAF',crown=(r.uniform(-.3,.3),r.uniform(-.3,.3),1),grp=2000+r.randrange(12),weight=2)
    if v==1: [m.cyl((x,y,.6),(x+7,y+3,1),.6,.6,STEM[2],weight=2) for x,y in((-9,3),(4,-5))]
    if v==2: m.box(-6,-1,1,5,0,.7,CARD,weight=4)
    return m
def ground(kind,G):
    """walk 是花店的小六角磚；flag 是花叢裡踩出來的那條縫；grass 是蓋滿葉子和花瓣的地；brick 是後場的木地板；lot 是沖過水的水泥。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    def hexes(cols,special,sc,rough):
        W,H=16,256/18;G.base(ex,'DIRT','3a4a44',-.9,.9)
        for j in range(18):
            for i in range(16):
                x=i*W+(j%2)*W/2;y=j*H;c=sc if (i+(j%2)*1.5+j)%6==0 and j%3==0 and special else r.choice(cols);z=r.uniform(-.15,.12);P=[(math.sin(a*math.pi/3)*8.9,math.cos(a*math.pi/3)*9.3) for a in range(6)]
                m.poly([(x+u*.95,y+v*.95,-3) for u,v in P]+[(x+u*.9,y+v*.9,z) for u,v in P],[(0,1,2),(6,7,8)]+[(a,(a+1)%6,6+a) for a in range(6)],dk(c,r.uniform(.93,1.05)),rough=rough+r.uniform(-.05,.1),**L)
    if kind=='walk': hexes(('c8c8b4','bcc2ae','d2ceba'),True,'8a78c0',.3)
    elif kind=='flag':
        hexes(('aab09c','a0aa98','b4b4a0'),False,None,.4)
        for _ in range(150): x,y=r.random()*256,r.random()*256;m.ball((x,y,.2),(1.7,1.3,.5),r.choice(LAV[1:]+STEM[1:]),'LEAF',grp=2000+r.randrange(12),weight=2,crown=(0,0,1),**L)
    elif kind=='grass':
        G.base(ex,'DIRT','28382e',0,.95)
        for _ in range(5200):
            x,y=r.random()*256,r.random()*256;d=G.pnz(x,y);i=min(3,int((d*.75+r.random()*.5)*3.4));a=r.random()*6.28;m.ball((x,y,.6+d*2.4),(r.uniform(1.8,3),r.uniform(1.5,2.4),1),dk(('24463a','315c48','437656','629266')[i],r.uniform(.9,1.1)),'LEAF',grp=1000+r.randrange(24),rough=.8,crown=(math.cos(a)*.35,math.sin(a)*.35,1),**L)
        for _ in range(620):
            x,y=r.random()*256,r.random()*256;d=G.pnz(x+90,y+40)
            if d>.42: m.ball((x,y,3.2+G.pnz(x,y)*2),(1.7,1.5,1),r.choice(LAV[1:]+LAV[2:]+(BLOOM[0],)),'LEAF',grp=2000+r.randrange(40),weight=2.5,crown=(0,0,1),**L)
    elif kind=='brick':
        G.base(ex,'DIRT','2c2420',-1.2,.95)
        for b in range(24):
            x=-r.randrange(80)
            while x<256: w=r.choice((64,80,112));x0,x1=max(x,0),min(x+w,256);z=r.uniform(-.3,.2);x1-x0>3 and m.hexa([(x0+.4,b*10.667+.5,-3),(x1-.4,b*10.667+.5,-3),(x1-.4,b*10.667+10.2,-3),(x0+.4,b*10.667+10.2,-3)],[(x0+.7,b*10.667+.8,z),(x1-.7,b*10.667+.8,z),(x1-.7,b*10.667+9.9,z),(x0+.7,b*10.667+9.9,z)],dk('7c8270',r.uniform(.84,1.1)),rough=r.uniform(.4,.7),**L);x+=w
        for _ in range(60): x,y=r.random()*256,r.random()*256;m.ball((x,y,.3),(1.7,1.3,.5),r.choice(LAV[1:]+STEM[1:]),'LEAF',grp=2000+r.randrange(12),weight=2,crown=(0,0,1),**L)
    else: G.base(ex,'CONC','5c6e68',0,.7)
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(lamp=(64,108,24,98),relic=(92,88,46,62),bench=(76,60,38,42),bins=(68,76,34,54),mailbox=(56,80,28,62),crates=(64,64,32,46),sign=(64,84,32,64),barrier=(80,64,40,40),door_open=(108,122,54,94),door_shut=(108,122,54,94),decal_paper=(48,32,24,16),decal_hopscotch=(140,76,64,38),bush_0=(68,76,34,54),bush_1=(68,64,34,46),**{f'tree_{v}':(84,124,42,102) for v in range(3)},**{f'car_{a}_{v}':(124,104,62,66) for a in(0,1) for v in range(4)},**{f'fence_{a}_{v}':(64,60,32,42) for a in(0,1) for v in(0,1)})
GROUND=('walk','grass','brick','flag','lot')
CLIFF=dict(soil='43382f',edge='b4b8a4',stone=('6f7a6c','54604f','8a9080','4a5a48'),root='4c6a48',grass=150)
def relic():
    """包裝台：一束包好的薰衣草，沒有人拿。旁邊的相框照片朝下。"""
    m=Model(41);m.box(-21,20,-11,11,0,16,PINE,'PAINT',rough=.35);m.box(-22.4,21.4,-12.4,12.4,16,19,WOOD,'PLANK',ra=8,rough=.5)
    for x in(-17,-5,7): m.box(x,x+9,11,12,3,13,dk(PINE,1.25),'PAINT',rough=.35);m.ball((x+4.5,12.6,8),1,BRASS,'METAL',metal=.8,rough=.2,weight=2)
    bouquet(m,-9,1,19,.05,1.12,'f6ecd8',4);m.box(-14,-9,8.6,11.4,19,19.7,CARD,weight=4)
    # 相框：背面朝上，腳架摺起來了
    q=lambda u,v,z:(14.6+u*1.05-v*.25,3+u*.25+v*1.05,z);R=lambda u0,u1,v0,v1,z0,z1,c,**k:m.hexa([q(u0,v0,z0),q(u1,v0,z0),q(u1,v1,z0),q(u0,v1,z0)],[q(u0,v0,z1),q(u1,v0,z1),q(u1,v1,z1),q(u0,v1,z1)],c,**k)
    R(-4.6,4.6,-6,6,19,20.6,BRASS,rough=.35,weight=2);R(-3.6,3.6,-5,5,20.4,21.2,'6a4a38',weight=2.5);R(-1,1,-4,2.6,21,22.2,'9a7450',weight=3)
    m.cyl((6,-9,19),(6,-9,23),3.2,3.2,'9a80e0',rough=.45);m.cyl((6,-9,23),(6,-9,23.8),3.8,3.8,CARD)
    m.cyl((-17,-9,19),(-17,-9,40),.9,.9,BRASS,weight=2);m.cyl((-17,-9,39.6),(-10,-7,42),.8,.8,BRASS,weight=2);m.cyl((-10,-7,42),(-9.4,-6.6,38),1.4,4.4,PINE,rough=.3);m.ball((-9.4,-6.6,37.4),(2.7,2.7,2.1),'ffe0a0','GLOW',emis=1);return m
def trace():
    """花卡。邊上印著一小枝薰衣草，名字那條線上什麼都沒有。"""
    m=Model(42);T=lambda x,y,z=.9:(x*.9-y*.44,x*.44+y*.9,z);m.T=lambda p:(p[0]*.9-p[1]*.44,p[0]*.44+p[1]*.9,p[2]);m.box(-9,9,-6.4,6.4,0,.5,'f6f0e0');m.T=None
    m.cyl(T(-6,4.6),T(-5.4,-1),.45,.45,'5c9668',weight=4);[m.ball(T(-5.6+(i%2)*.8,-.4-i*1.1),(1,1,.6),LAV[1+i%2],weight=4) for i in range(4)];m.cyl(T(-1.6,2.6),T(6.8,2.6),.4,.4,'8a8494',weight=4);return m
def parts():
    a=dict(lamp=lamp(),booth=register(),bins=pails(),mailbox=register(),bench=bench(),hydrant=can(),sign=board(),barrier=spools(),crates=crate(),door_open=shopdoor(True),door_shut=shopdoor(False),bush_0=pails(),bush_1=crate())
    for v in range(3): a[f'tree_{v}']=tall(v);a[f'island_{v}']=island(v);a[f'decal_litter_{v}']=petals(v)
    for v in range(4): a[f'tuft_{v}']=sprout(v)
    for i in range(4):
        for x in(0,1): a[f'car_{x}_{i}']=table(x,i)
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=planter(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=kraft(),decal_hopscotch=ribbon(),decal_chalk=wreath(),decal_grate=drain(),decal_manhole=drain());return a
