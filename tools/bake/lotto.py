"""Oscar 的地圖：還沒開獎的彩券行。號碼已經寫在每一面牆、每一張紙、每一個燈箱上，全都是同一組。

號碼是六個抽象的小方塊圖案，不是真的數字；第六個的顏色一定和前五個不一樣，看久了就認得出是同一組。
物件名稱沿用街區那套的位置（bench、car……），擺設程式才不用改。整張地圖沒有紅色：紅色只留給攻擊預告。"""
from models import *
from hospital import face
GREEN,DEEP,PALE,BRASS,STEEL,PAPER='2f5f4c','1b332b','8fae98','d2a44a','8f9c98','f2e6c4'
AMBER,GLOW,INK='ffb83c','ffd578','203a30'
# 左右對稱，貼在哪一面牆上看都一樣。叉、兩橫、十字、四點、菱形、方塊壓一橫：縮小、斜著看都不會像數字
GLYPH=(('101','010','101','000'),('111','000','111','000'),('010','111','010','000'),('101','000','101','000'),('010','111','111','010'),('111','111','000','111'))
def combo(put,u,z,s=1.,c=INK,last=None,flip=False,**k):
    """同一組號碼。put(u0,u1,z0,z1,顏色)；u 是中間，z 是底，s 是一小格多大。
    flip：朝右下的牆看過去左右相反，要倒著排，第六個才會在右邊。"""
    x=u-13*s
    for i,g in enumerate(GLYPH):
        for j,row in enumerate(g):
            a=0
            while a<3:
                if row[a]=='0': a+=1;continue
                b=a
                while b<3 and row[b]=='1': b+=1
                p,q=x+(i*4.6+a)*s,x+(i*4.6+b)*s;put(*((2*u-q,2*u-p) if flip else (p,q)),z+(3-j)*s,z+(4-j)*s,last if last and i==5 else c,**k);a=b
def ticket(m,x,y,z,a,k=3.4,lines=2,strike=True,c=PAPER):
    """一張彩券：上面一條綠邊，底下同一組號碼。strike：沒中，劃掉了。"""
    q=lambda u,v,h:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a),z+h);K=k*.68
    def R(u0,u1,v0,v1,h,col,w=3): m.hexa([q(u0,v0,h-.5),q(u1,v0,h-.5),q(u1,v1,h-.5),q(u0,v1,h-.5)],[q(u0,v0,h),q(u1,v0,h),q(u1,v1,h),q(u0,v1,h)],col,rough=.85,weight=w)
    R(-k,k,-K,K,.6,c,2);R(-k,k,-K,-K*.55,.8,GREEN)
    for j in range(lines):
        for i in range(6): d=k*1.7/6;R(-k*.85+i*d,-k*.85+(i+.6)*d,K*(-.3+j*.6),K*(-.02+j*.6),.9,BRASS if i==5 else INK,3.5)
    if strike: m.cyl(q(-k*.9,K*.7,1.1),q(k*.9,-K*.3,1.1),.4,.4,'6a7f94',weight=4)
def numball(m,x,y,z,R,i,side=None,glow=0):
    """一顆號碼球，朝鏡頭的那面有一塊圖案。"""
    c=AMBER if i==5 else ('f0e8cc','d8e4d0')[i%2];m.ball((x,y,z),R,c,'PAINT',rough=.15,emis=glow)
    if R<4: return
    # 圖案貼在朝鏡頭的斜面上
    U,N=(.707,-.707,0),(.57,.57,.59);V=(-.417,-.417,.807);s=R*.24;o=lambda u,v,d:tuple((x,y,z)[t]+U[t]*u+V[t]*v+N[t]*d for t in range(3))
    for j,row in enumerate(GLYPH[i]):
        for a in range(3):
            if row[a]=='1': u,v=(a-1.5)*s,(1-j)*s;m.hexa([o(u,v,R*.8),o(u+s,v,R*.8),o(u+s,v+s,R*.8),o(u,v+s,R*.8)],[o(u,v,R*1.02),o(u+s,v,R*1.02),o(u+s,v+s,R*1.02),o(u,v+s,R*1.02)],INK,weight=4)
def house(w,h,v):
    """一間彩券行。v 越大，牆上的號碼越密，最後連玻璃門和鐵捲門都寫滿了。"""
    r=random.Random(w*61+h*37+v*13);m=Model(w*7+h*5+v);X,Y=w*32,h*32;H=60;wb,at=face(m,X,Y);lit=[];doors=[]
    m.box(1,X-1,1,Y-1,0,H,DEEP,rough=.7)
    for s,n in((1,X),(2,Y)):
        put=lambda o,mat='WINDOW':(lambda u0,u1,z0,z1,c,e=0:wb(s,u0,u1,z0,z1,-1,o,c,mat,emis=e,weight=2.5))
        wb(s,-.5,n+1,0,8,-1,2,GREEN,'PAINT',rough=.25);wb(s,-.5,n+1,7.4,8.8,-1,2.6,BRASS,'METAL',rough=.25,metal=.8,weight=1.5);k=n//32;num=lambda *a,**q:combo(*a,flip=s==2,**q)
        for i in range(k):
            u=i*32+16;wb(s,u-16.4,u-14.6,8,H-4,-1,2,GREEN,'PAINT',rough=.3);wb(s,u+14.6,u+16.4,8,H-4,-1,2,GREEN,'PAINT',rough=.3)
            kind='door' if i==(0 if s==1 else k-1) else r.choice(('box','box','dark','glass','shut') if v<3 else ('box','box','dark','box','shut'))
            if kind=='box': # 燈箱：整片琥珀色，一列一列同一組號碼
                wb(s,u-14,u+14,10,H-6,-1,1.2,'d89a34','WINDOW',emis=.75);wb(s,u-13,u+13,11,H-7,-1,1.5,GLOW,'WINDOW',emis=.8);lit.append([s,u,10,14,H-16])
                for j in range((3,4,4,5,5)[v]): num(put(2),u,14+j*(37/(3,4,4,5,5)[v]),.9,'3a4a2c','b8641c',e=.55)
            elif kind=='dark': # 熄著的板子，只有號碼在亮
                wb(s,u-14,u+14,10,H-6,-1,1.2,'14251f','PAINT',rough=.2)
                for j in range((3,3,4,5,5)[v]): num(put(1.8,'GLOW'),u,14+j*(37/(3,3,4,5,5)[v]),.9,'e8a838','fff0b0',e=.62 if j else .9)
            elif kind=='shut': # 鐵捲門
                for j in range(12): wb(s,u-14,u+14,9+j*3.8,12.2+j*3.8,-1,1.6,dk('6f857c',1-.06*(j%2)),'METAL',rough=.4,metal=.4)
                num(put(2.4,'PAINT'),u,30,1.02,'e8d8a0',AMBER)
                if v>1: num(put(2.4,'PAINT'),u,17,1.02,'e8d8a0',AMBER);num(put(2.4,'PAINT'),u,43,1.02,'e8d8a0',AMBER)
            else: # 玻璃：裡面是櫃台和一排排掛著的彩券
                z=9 if kind=='door' else 22;wb(s,u-14,u+14,z,H-6,-1,.8,'c8a868','WINDOW',emis=.62);lit.append([s,u,z,14,H-6-z]);wb(s,u-14,u+14,H-10,H-8,-1,1.2,'fff4d0','WINDOW',emis=1)
                if kind=='glass':
                    wb(s,u-14,u+14,9,22,-1,2.6,GREEN,'PAINT',rough=.3);wb(s,u-15,u+15,21,23,-1,5,BRASS,'METAL',rough=.25,metal=.7);num(put(3.2,'PAINT'),u,13,.95,PALE,AMBER)
                    for a in range(4):
                        for b in range(2): wb(s,u-12+a*6.4,u-7.4+a*6.4,28+b*10,35+b*10,-1,1.4,PAPER,'WINDOW',emis=.7,weight=2);wb(s,u-11+a*6.4,u-8.4+a*6.4,30+b*10,31.2+b*10,-1,1.8,INK,'WINDOW',emis=.5,weight=3)
                else:
                    wb(s,u-11,u+11,8,48,-1,1.6,'e0b868','WINDOW',emis=.7)
                    for a in(-11,-.7,9.6): wb(s,u+a,u+a+1.4,8,49,-1,2.6,BRASS,'METAL',rough=.25,metal=.7,weight=2)
                    wb(s,u-11,u+11,48,50,-1,2.6,BRASS,'METAL',rough=.25,metal=.7);num(put(2.4),u,34,.8,'4a4428','8a5a1c',e=.5)
                    if v>1: num(put(2.4),u,22,.8,'4a4428','8a5a1c',e=.5)
                    wb(s,u+2,u+3.2,16,30,-1,4.4,STEEL,'METAL',rough=.2,metal=.8,weight=3)
        # 屋簷的跑馬燈：黑底，一組接一組
        wb(s,-2,n+4,H-5,H+9,-2,5,DEEP,'PAINT',rough=.3);wb(s,-2,n+4,H+8,H+10,-2,5.8,BRASS,'METAL',rough=.25,metal=.8,weight=1.5);wb(s,-2,n+4,H-6,H-4.4,-2,5.8,BRASS,'METAL',rough=.25,metal=.8,weight=1.5)
        for i in range(k): num(put(5.6,'GLOW'),i*32+16,H-1.4,1.06,AMBER,'fff2c0',e=.95)
        for i in range(n//8): m.ball(at(s,i*8+4,5,H+11.4),1.6,'ffe6a0' if (i+v)%2 else '8a7440','GLOW' if (i+v)%2 else 'PLAIN',emis=(i+v)%2,weight=2)
    # 屋頂：六顆大號碼球排在架子上
    m.box(-1,X+1,-1,Y+1,H-1,H+4,'2a463b',rough=.8);m.box(3,X-3,3,Y-3,H+3,H+4.6,'35564a',rough=.85)
    L,W=(X,Y) if w>=h else (Y,X);T=(lambda a,b,c:(a,b,c)) if w>=h else (lambda a,b,c:(L-a,b,c) if 0 else (b,L-a,c))
    n=6 if L>=128 else 3;g=min(L/(n+.4),26);R=g*.44
    for a in(-R*.5,R*.5): m.cyl(T(L/2-g*n/2,W*.42+a,H+7),T(L/2+g*n/2,W*.42+a,H+7),1.5,1.5,BRASS,'METAL',metal=.8,rough=.25)
    for i in range(n):
        p=T(L/2+(i-n/2+.5)*g,W*.42,H+7.6+R);numball(m,*p,R,i if n==6 else i+3)
        if i in(0,n-1): m.cyl((p[0],p[1],H+3),(p[0],p[1],H+8),2.4,2.4,GREEN)
    if L>=128:
        a,b=T(L*.14,W*.8,0)[:2];m.box(a-8,a+8,b-6,b+6,H+4,H+12,STEEL,'METAL',rough=.45,metal=.4);[m.box(a-6+j*3.4,a-4.4+j*3.4,b+6,b+6.8,H+5.4,H+10.6,DEEP) for j in range(4)]
    return m,dict(X=X,Y=Y,H=H,top=H+38,lit=lit,doors=doors)
def lamp():
    """天花板掉下來的燈管，用一根銅桿撐著。燈的位置和路燈一樣。"""
    m=Model(1);k=dict(mat='METAL',rough=.25,metal=.8);x,y=12.5,-12.5
    m.box(-6,6,-6,6,0,2.6,GREEN,'PAINT',rough=.3);m.cyl((0,0,2),(0,0,76),1.5,1.3,BRASS,weight=1.6,**k);m.cyl((0,0,75),(x,y,75),1.1,1.1,BRASS,weight=1.6,**k)
    m.box(x-23,x+23,y-6,y+3,69,72.6,GREEN,'PAINT',rough=.3);m.box(x-23.6,x-21.6,y-6,y+6,66,73,BRASS,**k);m.box(x+21.6,x+23.6,y-6,y+6,66,73,BRASS,**k)
    m.box(x-21.6,x+21.6,y-5,y+5.4,65,69.4,'fff0c0','GLOW',emis=1);m.box(x-21.6,x+21.6,y-.2,y+.6,69.2,69.8,GREEN)
    combo(lambda a,b,z0,z1,c:m.box(a,b,-z1+y+59.6,-z0+y+59.6,72.4,73.2,c,weight=3),x,57.6,.9,PALE,AMBER);return m
def machine():
    """搖獎機：一籠號碼球，還沒有人搖。"""
    m=Model(9);r=random.Random(3);k=dict(mat='METAL',rough=.25,metal=.8);C=(0,0,45);R=17
    m.box(-13,13,-9,9,0,5,DEEP,'PAINT',rough=.3);m.box(-11,11,-7,7,5,19,GREEN,'PAINT',rough=.3);m.box(-12,12,-8,8,18,20.6,BRASS,**k);combo(lambda a,b,z0,z1,c:m.box(a,b,6.4,7.9,z0,z1,c,'GLOW',emis=.8,weight=3),0,10,.78,AMBER,'fff2c0')
    for s in(-1,1): m.cyl((s*14,0,20),(s*18,0,46),1.8,1.6,BRASS,**k);m.ball((s*18.4,0,46),2.6,BRASS,**k)
    m.cyl((18,0,46),(24,0,46),1.2,1.2,BRASS,**k);m.cyl((24,0,46),(24,4,37),1.1,1.1,BRASS,**k);m.ball((24,4.6,35.6),2.6,AMBER,'PAINT',rough=.2)
    for i in range(80): # 球都沉在籠子底
        a=r.random()*6.28;q=math.sqrt(r.random())*13.6;z=-R*.78+r.random()*17;f=math.sqrt(max(1,14.4**2-min(z,0)**2));q=min(q,f);j=r.randrange(6);numball(m,C[0]+math.cos(a)*q,C[1]+math.sin(a)*q,C[2]+z,3.3,j)
    for i in range(4): numball(m,-6+i*4.6,7+(i%2)*3,C[2]-2+(i%3)*5,4.4,(0,5,2,3)[i])
    for t in range(6): # 銅絲籠
        a=t*math.pi/6;P=[(C[0]+R*math.cos(p),C[1]+R*math.sin(p)*math.sin(a),C[2]+R*math.sin(p)*math.cos(a)) for p in[j*math.pi/12 for j in range(25)]]
        for p,q in zip(P,P[1:]): m.cyl(p,q,.42,.42,'e8c878',weight=3,**k)
    return m
def tall(v):
    """擋視線的東西：貼滿號碼的柱子、搖獎機、疊得太高的塑膠椅。"""
    if v==1: return machine()
    m=Model(60+v);r=random.Random(v+5)
    if v==0:
        a=12;m.box(-a-2,a+2,-a-2,a+2,0,7,DEEP,'PAINT',rough=.3);m.box(-a,a,-a,a,6,84,GREEN,'PAINT',rough=.3)
        for s in(0,1):
            f=lambda u0,u1,z0,z1,o,c,mat='PLAIN',**k:m.box(u0,u1,a-1,a+o,z0,z1,c,mat,**k) if s==0 else m.box(a-1,a+o,u0,u1,z0,z1,c,mat,**k)
            f(-a+1,a-1,10,78,.8,'e0a03a','WINDOW',emis=.72)
            for j in range(8): f(-a+1.6,a-1.6,11.4+j*8.4,17.6+j*8.4,1.1,GLOW if j%3 else 'fff0c0','WINDOW',emis=.82);combo(lambda u0,u1,z0,z1,c,e=0:f(u0,u1,z0,z1,1.6,c,'WINDOW',emis=e,weight=3),0,12.8+j*8.4,.76,'3a4a2c','b8641c',flip=s==1,e=.55)
        m.box(-a-2.4,a+2.4,-a-2.4,a+2.4,80,83,BRASS,'METAL',rough=.25,metal=.8);m.box(-a-4,a+4,-a-4,a+4,83,90,DEEP,'PAINT',rough=.3)
    else:
        for i in range(11):
            z=i*5.4;t=.05*i*math.sin(i*.9);c=dk(('e0a83c','3f7a60')[(i//4)%2],r.uniform(.94,1.05));x,y=math.sin(i*.5)*1.6+i*.25,-i*.7+3;chair(m,x,y,z,c,legs=i==0,a=t)
        ticket(m,3,-1,71,.4,4.4,strike=False)
    return m
def chair(m,x,y,z,c,legs=True,a=0.,ax=0,H=14):
    """一張塑膠椅，椅背有一道縫。ax=1 是轉 90 度。"""
    q=lambda u,v,w:(x+u,y+v,z+w) if not ax else (x+v,y+u,z+w);k=dict(mat='PAINT',rough=.3)
    if legs:
        for u in(-6,6):
            for v in(-5,6): m.cyl(q(u*1.15,v*1.1,0),q(u*.9,v*.8,H-1),.9,1,STEEL,'METAL',rough=.3,metal=.6,weight=1.6)
    m.hexa([q(-7.4,-6,H-1),q(7.4,-6,H-1),q(7.4,7.4,H),q(-7.4,7.4,H)],[q(-7.4,-6,H+1.4),q(7.4,-6,H+1.4),q(7.4,7.4,H+2),q(-7.4,7.4,H+2)],c,**k)
    m.hexa([q(-7.2,-7.4,H),q(7.2,-7.4,H),q(7.2,-5.4,H),q(-7.2,-5.4,H)],[q(-6.4,-10.6,H+16),q(6.4,-10.6,H+16),q(6.4,-8.8,H+16),q(-6.4,-8.8,H+16)],dk(c,1.06),**k)
    m.hexa([q(-3.4,-6.4,H+9),q(3.4,-6.4,H+9),q(3.4,-5.4,H+9),q(-3.4,-5.4,H+9)],[q(-3.4,-7.8,H+11.6),q(3.4,-7.8,H+11.6),q(3.4,-7,H+11.6),q(-3.4,-7,H+11.6)],dk(c,.45),weight=3)
def counter(axis,v):
    """玻璃櫃台、一排排塑膠椅、投注機、填單台。"""
    m=Model(4+v);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]));r=random.Random(v*7+axis+3);k=dict(mat='METAL',rough=.25,metal=.8)
    if v==1:
        for j,y in enumerate((-13,13)):
            m.box(-27,27,y-1,y+1,9,11,STEEL,**k)
            for x in(-22,22): m.box(x-1,x+1,y-1,y+1,0,10,STEEL,**k);m.box(x-1,x+1,y-7,y+7,0,1.6,STEEL,**k)
            for i in range(3): chair(m,-18+i*18,y,0,('e0a83c','3f7a60','e0a83c')[(i+j)%3] if (i+j)%2 else '3f7a60',False,H=11)
        ticket(m,0,15,13.4,.3,4);return m
    if v==3:
        for x in(-24,22): m.box(x,x+2.4,-11,11,0,21,STEEL,**k)
        m.box(-28,28,-14,14,21,23.6,GREEN,'PAINT',rough=.3);m.box(-28.4,28.4,13.4,14.8,20.4,24,BRASS,**k);m.box(27.4,28.8,-14,14,20.4,24,BRASS,**k);m.box(-28,28,-1,1,23.6,40,'c89a40','WINDOW',emis=.6)
        for x in(-14,14): combo(lambda a,b,z0,z1,c,e=0:m.box(a,b,.8,1.8,z0,z1,c,'WINDOW',emis=e,weight=3),x,32,.86,'3a4a2c','8a5a1c',flip=axis==1,e=.5);combo(lambda a,b,z0,z1,c,e=0:m.box(a,b,.8,1.8,z0,z1,c,'WINDOW',emis=e,weight=3),x,26,.86,'3a4a2c','8a5a1c',flip=axis==1,e=.5)
        m.box(-29,29,-1.6,1.6,39.6,41.4,BRASS,**k)
        for i in range(5): ticket(m,-21+i*10,8+(i%2)*2,23.6,r.uniform(-.4,.4),4,strike=False)
        for x in(-10,12): m.cyl((x,3,24),(x+5,5,31),.6,.6,AMBER,weight=3);m.cyl((x,2,24),(x,2,28),1.4,1.4,STEEL,**k)
        return m
    m.box(-28,28,-13,13,0,5,DEEP,'PAINT',rough=.3);m.box(-27,27,-12,12,5,12,GREEN,'PAINT',rough=.3);m.box(-28,28,-13,13,11.6,13,BRASS,**k)
    m.box(-26,26,-11,11,13,28,'e8b85c','WINDOW',emis=.6) # 櫃台裡的光
    for f,n in((0,4),(1,2)):
        for i in range(n):
            u=(-19.5+i*13) if f==0 else (-5.6+i*11.2);b=(lambda u0,u1,z0,z1,c,o=.8,e=.7:m.box(u0,u1,10.4,11+o,z0,z1,c,'WINDOW',emis=e,weight=3)) if f==0 else (lambda u0,u1,z0,z1,c,o=.8,e=.7:m.box(25.4,26+o,u0,u1,z0,z1,c,'WINDOW',emis=e,weight=3))
            w=5.2 if f==0 else 4.4;b(u-w,u+w,15,25,PAPER);b(u-w,u+w,23,25,GREEN,1.1)
            for j in range(2): [b(u-w+.8+a*w/3.4,u-w+1.7+a*w/3.4,17+j*3,18.4+j*3,INK if a!=(5 if f==axis else 0) else 'b8781c',1.4,.5) for a in range(6)]
    for x,y in((-27,12),(27,12),(27,-12)): m.box(x-1,x+1,y-1,y+1,12,29,BRASS,**k)
    m.box(-28,28,-13,13,28,30,'a8c8b8','GLASS',rough=.05,metal=.3);m.box(-28.6,28.6,12,13.6,27.4,30.4,BRASS,weight=1.6,**k);m.box(27.2,28.6,-13,13.6,27.4,30.4,BRASS,weight=1.6,**k)
    if v==0: ticket(m,-14,2,30,.2,4.6);ticket(m,-4,-4,30,-.3,4.6);m.cyl((16,-2,30),(16,-2,37),4,4.4,GREEN,'PAINT');[m.cyl((16+math.cos(a)*2,-2+math.sin(a)*2,36),(16+math.cos(a)*4,-2+math.sin(a)*4,43),.6,.6,AMBER if a>2 else PAPER,weight=2) for a in(0,1.6,3.1,4.6)]
    else: # 投注機一直在印，印出來的都一樣
        m.box(-12,8,-9,5,30,40,'3c5a50','PAINT',rough=.3);m.hexa([(-10,-7,40),(6,-7,40),(6,1,40),(-10,1,40)],[(-10,-7,52),(6,-7,52),(6,-4,52),(-10,-4,52)],DEEP,'PAINT',rough=.3)
        for j in range(2): combo(lambda a,b,z0,z1,c:m.hexa([(a,1.6-(z0-40)*.42,z0),(b,1.6-(z0-40)*.42,z0),(b,0-(z0-40)*.42,z0),(a,0-(z0-40)*.42,z0)],[(a,1.6-(z1-40)*.42,z1),(b,1.6-(z1-40)*.42,z1),(b,0-(z1-40)*.42,z1),(a,0-(z1-40)*.42,z1)],c,'GLOW',emis=.9,weight=3),-2,41.4+j*5,.5,AMBER,'fff2c0',flip=axis==1)
        P=[(2,5,36),(3,9,35),(6,13,31),(9,15,22),(8,16.6,10),(11,20,1.4),(18,22,1)]
        for a,b in zip(P,P[1:]): m.hexa([(a[0]-2.4,a[1],a[2]),(a[0]+2.4,a[1],a[2]),(b[0]+2.4,b[1],b[2]),(b[0]-2.4,b[1],b[2])],[(a[0]-2.4,a[1]+.4,a[2]+.8),(a[0]+2.4,a[1]+.4,a[2]+.8),(b[0]+2.4,b[1]+.4,b[2]+.8),(b[0]-2.4,b[1]+.4,b[2]+.8)],PAPER,rough=.9,weight=2)
        ticket(m,-20,2,30,.3,4.4)
    return m
def bench():
    """連在一起的三張塑膠椅，中間那張放著一張彩券。"""
    m=Model(8);m.box(-19,19,-1,1,8,10,STEEL,'METAL',rough=.3,metal=.7)
    for x in(-15,15): m.box(x-1,x+1,-1,1,0,9,STEEL,'METAL',rough=.3,metal=.7);m.box(x-1,x+1,-7,7,0,1.6,STEEL,'METAL',rough=.3,metal=.7)
    for i in range(3): chair(m,-15.6+i*15.6,0,0,('3f7a60','e0a83c','3f7a60')[i],False,H=10)
    ticket(m,0,1,12.2,.2,4.4,strike=False);return m
def basket():
    """滿出來的字紙簍，全是沒中的。"""
    m=Model(12);r=random.Random(6);m.cyl((0,0,0),(0,0,18),6.4,8,GREEN,'METAL',rough=.4,metal=.3);m.cyl((0,0,17),(0,0,19),8.6,8.6,BRASS,'METAL',rough=.3,metal=.6);m.cyl((0,0,18.4),(0,0,19.4),7,7,DEEP)
    for i in range(7): a=i*.95;d=3.8 if i<5 else 0;m.ball((math.cos(a)*d,math.sin(a)*d,20+i%2*1.8),2.7,dk(PAPER,r.uniform(.86,1)),rough=.9)
    for i in range(6): a=i*1.05;ticket(m,math.cos(a)*r.uniform(11,14),math.sin(a)*r.uniform(11,14),.2,a*2,3)
    return m
def vending():
    """自動販賣機：六格按鈕，按哪一個都是同一組。"""
    m=Model(11);m.box(-11,11,-9,9,0,54,GREEN,'PAINT',rough=.3);m.box(-12,12,-10,10,53,57,BRASS,'METAL',rough=.25,metal=.8);m.box(-9,9,8,9.8,26,49,'e0a03a','WINDOW',emis=.75);m.box(8,9.8+1.4,-7,7,14,48,'e0a03a','WINDOW',emis=.7)
    for j in range(4): combo(lambda a,b,z0,z1,c:m.box(a,b,9,10.4,z0,z1,c,'WINDOW',emis=.5,weight=3),0,28+j*5.4,.62,INK,'8a4a14')
    for j in range(5): combo(lambda a,b,z0,z1,c:m.box(10.4,11.8,a,b,z0,z1,c,'WINDOW',emis=.5,weight=3),0,17+j*6.2,.5,INK,'8a4a14',flip=True)
    m.box(-8,8,8.4,10,8,14,DEEP);ticket(m,0,11,11,0,4,1,False);m.box(5,8,9,10.2,18,23,STEEL,'METAL',metal=.7,rough=.2);return m
def stool():
    m=Model(17);c='e0a83c'
    for a in range(4): t=a*1.571+.78;m.cyl((math.cos(t)*8,math.sin(t)*8,0),(math.cos(t)*5,math.sin(t)*5,15),1.4,1.7,dk(c,.9),'PAINT',rough=.35)
    m.cyl((0,0,14),(0,0,17),6.4,7.4,c,'PAINT',rough=.3);m.cyl((0,0,17),(0,0,17.6),5.6,5.6,dk(c,1.1),'PAINT',rough=.3);m.cyl((0,0,17.4),(0,0,18),1.3,1.3,dk(c,.5));return m
def board():
    """立在門口的燈箱：本期號碼。"""
    m=Model(13);m.box(-13,13,-6,6,0,3,DEEP);m.box(-14,14,-4,4,3,46,GREEN,'PAINT',rough=.3);m.box(-12.4,12.4,3,4.6,6,43,'e0a03a','WINDOW',emis=.75);m.box(13,14.8,-3,3,6,43,'e0a03a','WINDOW',emis=.7)
    for j in range(5): m.box(-11.6,11.6,4,5,7.4+j*7,13.2+j*7,GLOW if j!=2 else 'fff2c8','WINDOW',emis=.85);combo(lambda a,b,z0,z1,c:m.box(a,b,4.6,5.6,z0,z1,c,'WINDOW',emis=.5,weight=3),0,8.6+j*7,.8,'3a4a2c','b8641c')
    m.box(-15,15,-5,5,45,48,BRASS,'METAL',rough=.25,metal=.8)
    for i in range(4): m.ball((-10.5+i*7,2,49.6),1.8,'ffe6a0' if i%2 else '8a7440','GLOW' if i%2 else 'PLAIN',emis=i%2,weight=2)
    return m
def belt():
    """排隊的伸縮帶。沒有人在排。"""
    m=Model(14);k=dict(mat='METAL',rough=.25,metal=.8)
    for x in(-14,14): m.cyl((x,0,0),(x,0,2),5,5,DEEP);m.cyl((x,0,2),(x,0,28),1.4,1.4,BRASS,**k);m.cyl((x,0,25),(x,0,30),2.4,2.4,GREEN,'PAINT',rough=.3);m.ball((x,0,31),1.7,BRASS,**k)
    m.box(-13,13,-.5,.7,24,28.4,AMBER,rough=.6,weight=1.6);combo(lambda a,b,z0,z1,c:m.box(a,b,.4,1.2,z0,z1,c,weight=3),0,24.6,.8,INK);return m
def rolls():
    """一箱一箱空白的彩券紙捲，號碼已經印好了。"""
    m=Model(18)
    def box(x,y,z,s,h,c):
        m.box(x-s,x+s,y-s*.8,y+s*.8,z,z+h,c,rough=.9);m.box(x-1.4,x+1.4,y-s*.8-.2,y+s*.8+.5,z,z+h+.4,dk(c,1.25),weight=2);combo(lambda a,b,z0,z1,q:m.box(a,b,y+s*.8,y+s*.8+.9,z0,z1,q,weight=3),x,z+h*.35,s*.066,INK,'c8841c')
    box(-5,-4,0,11,14,'a88a5c');box(-4,-5,14,9,12,'b8986a');box(11,8,0,7,10,'98805a')
    for x,y,z in((-7,-6,26),(1,-4,26)): m.cyl((x,y,z),(x,y,z+7),4,4,PAPER,rough=.8);m.cyl((x,y,z+7),(x,y,z+7.4),1.5,1.5,GREEN)
    m.cyl((9,16,3.4),(15,12,3.4),3.4,3.4,PAPER,rough=.8);return m
def scrap(v):
    """角落的小東西：揉掉的彩券、短鉛筆、滾出來的號碼球。"""
    m=Model(300+v);r=m.r
    if v==1: numball(m,-3,1,4.4,4.4,5);numball(m,6,-2,3.6,3.6,2);return m
    if v==2: m.cyl((-6,2,1),(5,-2,1),.9,.9,AMBER,weight=2);m.cyl((5,-2,1),(7,-2.7,1),.9,.2,PAPER,weight=2);ticket(m,-1,6,.2,.6,3.4);return m
    for i in range(3): ticket(m,r.uniform(-6,6),r.uniform(-5,5),i*.5,r.random()*3,3.2)
    m.ball((4,5,2),2.4,dk(PAPER,.95),rough=.9);return m
def ticker(axis,v=0):
    """沿著邊的矮跑馬燈。號碼一組接一組跑過去。"""
    m=Model(axis+v*5);m.T=(lambda p:p) if axis==0 else (lambda p:(p[1],p[0],p[2]))
    m.box(-16,16,-15,-9.6,0,3,GREEN,'PAINT');m.box(-16,16,-14.4,-10,3,14,DEEP,'PAINT',rough=.25);m.box(-16,16,-15,-9.4,13.4,15.2,BRASS,'METAL',rough=.25,metal=.8)
    combo(lambda a,b,z0,z1,c,e:m.box(a,b,-10.4,-9.2,z0,z1,c,'GLOW',emis=e,weight=3),0,6,1.08,AMBER if not v else '9a7430','fff2c0' if not v else 'c8a050',flip=axis==1,e=.9 if not v else .45);return m
def shutter(is_open):
    """鐵捲門。關著的時候，門上也是那組號碼。"""
    m=Model(10);k=dict(mat='METAL',rough=.25,metal=.8);m.box(-25,25,-9,10,0,2.4,'5f7a6e','STONE')
    for x in(-22,17): m.box(x,x+5,-5,5,2.4,62,GREEN,'PAINT',rough=.3);m.box(x+1,x+4,4.6,5.8,8,58,'e0a03a','WINDOW',emis=.8)
    m.box(-25,25,-7,7,60,76,DEEP,'PAINT',rough=.3);m.box(-26,26,-7.6,7.6,75,77.4,BRASS,**k);m.box(-26,26,-7.6,7.6,59,61,BRASS,**k);combo(lambda a,b,z0,z1,c:m.box(a,b,6.4,8,z0,z1,c,'GLOW',emis=1,weight=3),0,65,1.5,AMBER,'fff2c0')
    m.cyl((-17,0,58),(17,0,58),4.4,4.4,STEEL,**k)
    if is_open:
        m.box(-17,17,-3,-1,2.4,56,'fff0c8','WINDOW',emis=1);m.box(-17,17,-1,1.6,48,58,'8fa39a',**k)
        for i in range(3): m.box(-17,17,1,2.2,48.6+i*3.2,50.4+i*3.2,'6f857c',weight=2)
    else:
        for j in range(14): m.box(-17,17,-1.4,1.8-(j%2)*.4,2.6+j*3.9,6.2+j*3.9,dk('8fa39a',1-.07*(j%2)),'METAL',rough=.4,metal=.4)
        combo(lambda a,b,z0,z1,c:m.box(a,b,1.6,2.8,z0,z1,c,'PAINT',weight=3),0,29,1.22,'f2e2a8',AMBER);m.box(-4,4,1.6,3.4,4,6,BRASS,weight=2,**k)
    return m
def island(v):
    import models
    m=models.island(v);m.L=m.L[:3];m.L+=(machine() if v==0 else lamp() if v==1 else bench()).L;return m
def poster():
    """掉在地上的海報：本期號碼，大大地印著。"""
    m=Model(36);m.T=lambda p:(p[0]*.94-p[1]*.34,p[0]*.34+p[1]*.94,p[2]);m.box(-16,16,-9,9,0,.4,'d8a848');m.box(-15,15,-8,8,.3,.6,'f0d890')
    combo(lambda a,b,z0,z1,c:m.box(a,b,-z1,-z0,.5,1,c,weight=3),0,-3,1.05,INK,'b8641c');m.box(-12,12,3.6,5,.5,.9,GREEN,weight=2);return m
def tape():
    """一整捲拉開的彩券紙，每一張都一樣。"""
    m=Model(37);P=[(-52+i*8,math.sin(i*.55)*9) for i in range(14)]
    for i,(a,b) in enumerate(zip(P,P[1:])):
        t=math.atan2(b[1]-a[1],b[0]-a[0]);ticket(m,(a[0]+b[0])/2,(a[1]+b[1])/2,0,t,4.3,2,False,dk(PAPER,1-.05*(i%2)))
    m.cyl((57,0,0),(57,0,8),5,5,PAPER);m.cyl((57,0,8),(57,0,8.4),2,2,GREEN);return m
def dots():
    """排隊站的位置，貼了圓點。"""
    m=Model(38)
    for x in(-15,0,15): m.cyl((x,0,0),(x,0,.3),4.6,4.6,'b88c3c');m.cyl((x,0,.2),(x,0,.5),3.4,3.4,'2f5f4c')
    return m
def litter(v):
    r=random.Random(v+70);m=Model(33+v)
    for _ in range(4): ticket(m,r.gauss(0,1)*11,r.gauss(0,1)*7,0,r.random()*3,r.uniform(2.8,3.5))
    if v==2: numball(m,10,4,3.2,3.2,1)
    return m
def ground(kind,G):
    """walk 是墨綠磨石子配銅條；brick 是琥珀色的老地磚，每隔幾塊就印著那組號碼；flag 是櫃台前的橡膠墊。"""
    m,ex=Model(5),Model(6);r=random.Random(sum(map(ord,kind)));L=dict(col2=(1,1,1))
    def slab(x,y,w,h,c,rough,gap=.5,z=None):
        z=r.uniform(-.15,.1) if z is None else z;m.hexa([(x+gap,y+gap,-3),(x+w-gap,y+gap,-3),(x+w-gap,y+h-gap,-3),(x+gap,y+h-gap,-3)],[(x+gap+.2,y+gap+.2,z),(x+w-gap-.2,y+gap+.2,z),(x+w-gap-.2,y+h-gap-.2,z),(x+gap+.2,y+h-gap-.2,z)],c,rough=rough,**L)
    if kind=='walk':
        G.base(ex,'DIRT','b8924a',-.1,.35)
        for a in range(4):
            for b in range(4): slab(a*64,b*64,64,64,dk('38594c' if (a+b)%2 else '2e4d41',r.uniform(.96,1.04)),r.uniform(.16,.26),.9,0)
        for _ in range(1500): x,y=r.random()*256,r.random()*256;q=min(x%64,64-x%64,y%64,64-y%64);q>3 and m.ball((x,y,-.2),(r.uniform(.7,1.7),r.uniform(.7,1.5),.4),r.choice(('8fae98','c8b888','5f8a76','1f362d','b8924a')),grp=50+r.randrange(30),rough=.2,crown=(0,0,1),**L)
        return m,ex
    if kind=='brick':
        G.base(ex,'DIRT','4a3f28',-1.,.9)
        for a in range(8):
            for b in range(8):
                slab(a*32,b*32,32,32,dk('c0a468' if (a+b)%2 else 'a88c54',r.uniform(.93,1.05)),r.uniform(.25,.45))
                if a%4==1 and b%4==(1,3)[a//4]: combo(lambda u0,u1,z0,z1,c:m.box(u0,u1,b*32-z1,b*32-z0,-.5,.35,c,rough=.4,**L),a*32+16,-18,1.02,'4a5a40','6a4a1c')
        return m,ex
    G.base(ex,'DIRT','15211d',0,.9)
    for a in range(16):
        for b in range(16): slab(a*16,b*16,16,16,'2a3a34',.85,.3,.1);m.cyl((a*16+8,b*16+8,0),(a*16+8,b*16+8,.7),3,2.4,'b08838' if (a+b)%2 else '4a6458',rough=.5,**L)
    return m,ex
# 圖比較大的東西：寬、高、腳下的位置
FRAMES=dict(lamp=(92,112,30,96),relic=(84,92,42,70),bench=(80,72,40,50),bins=(68,60,34,38),mailbox=(60,88,30,70),sign=(68,84,34,64),barrier=(64,62,32,44),crates=(68,72,34,50),door_open=(100,132,50,104),door_shut=(100,132,50,104),decal_paper=(60,40,30,20),decal_hopscotch=(140,84,70,42),bush_0=(68,60,34,38),bush_1=(68,72,34,50),**{f'tree_{v}':(76,130,38,108) for v in range(3)},**{f'car_{a}_{v}':(116,104,58,68) for a in(0,1) for v in range(4)})
GROUND=('walk','brick','flag')
CLIFF=dict(soil='22332c',edge='c09a4c',stone=('4f6a5e','37504a','8a7a4c','2c423a'),root='6a5a34',grass=0)
def relic():
    """玻璃櫃台裡單獨夾著的一張彩券。玻璃上壓著一張學費單，老花眼鏡還擱在上面。"""
    m=Model(41);k=dict(mat='METAL',rough=.25,metal=.8)
    m.box(-17,17,-11,11,0,4,DEEP);m.box(-16,16,-10,10,4,10,GREEN,'PAINT',rough=.3);m.box(-17,17,-11,11,9.6,11.4,BRASS,**k);m.box(-15,15,-9,8,11,31,'8a6a34','WINDOW',emis=.55);m.box(14,15.6,-9,9,12,31,'a88040','WINDOW',emis=.6)
    m.hexa([(-9.4,9.4,14),(9.4,9.4,14),(9.4,10.4,14),(-9.4,10.4,14)],[(-9.4,8.4,27),(9.4,8.4,27),(9.4,9.4,27),(-9.4,9.4,27)],'fff6da','WINDOW',emis=.95,weight=2);m.box(-9.4,9.4,8.6,10.2,24.4,27,GREEN,'WINDOW',emis=.7,weight=3)
    combo(lambda a,b,z0,z1,c:m.box(a,b,9.4,11,z0,z1,c,'WINDOW',emis=.5,weight=4),0,17.6,.66,INK,'b8741c')
    m.box(-2,2,8.6,11.6,26,30,BRASS,weight=3,**k) # 夾子
    for x,y in((-16,10),(16,10),(16,-10)): m.box(x-1,x+1,y-1,y+1,11,33,BRASS,**k)
    m.box(-17,17,-11,11,32,34,'9fc4b4','GLASS',rough=.05,metal=.2);m.box(-17.6,17.6,10,11.8,31.4,34.4,BRASS,weight=1.6,**k);m.box(15.8,17.6,-11,11.8,31.4,34.4,BRASS,weight=1.6,**k)
    # 學費單：抬頭一條藍、幾行字、右下角一個金額框
    q=lambda u,v,z:(3+u*.96-v*.28,0+u*.28+v*.96,z);R=lambda u0,u1,v0,v1,z,c,w=3:m.hexa([q(u0,v0,z-.5),q(u1,v0,z-.5),q(u1,v1,z-.5),q(u0,v1,z-.5)],[q(u0,v0,z),q(u1,v0,z),q(u1,v1,z),q(u0,v1,z)],c,rough=.9,weight=w)
    R(-6,6,-8,8,34.6,'f6f4ee',2);R(-6,6,-8,-5.6,34.9,'4f7fb4');[R(-4.6,4.6-2*(i%2),-3.8+i*2.4,-2.8+i*2.4,34.9,'8f98a4') for i in range(3)];R(0,4.8,4,6.6,34.9,'4f7fb4');R(.9,3.9,4.8,5.8,35.1,'f6f4ee',4)
    for u in(-3,2.4): # 老花眼鏡
        for i in range(8): a,b=i*.785,(i+1)*.785;m.cyl(q(-8+u+math.cos(a)*2.3,3+math.sin(a)*2,35.6),q(-8+u+math.cos(b)*2.3,3+math.sin(b)*2,35.6),.5,.5,'3a2c24',weight=4)
    m.cyl((-13,-8,34),(-13,-8,50),.9,.9,BRASS,weight=2,**k);m.cyl((-13,-8,50),(-7,-3,51),.8,.8,BRASS,weight=2,**k);m.cyl((-7,-3,51.4),(-6.6,-2.6,47.6),1.6,4.4,GREEN,'PAINT',rough=.3);m.ball((-6.6,-2.6,47),(2.8,2.8,2),'ffe6a8','GLOW',emis=1);return m
def trace():
    """沒中的彩券。號碼和牆上的一樣，還是劃掉了。"""
    m=Model(42);m.T=lambda p:(p[0]*.94-p[1]*.34,p[0]*.34+p[1]*.94,p[2]);m.box(-12,12,-7.6,7.6,0,.5,PAPER);m.box(-12,12,-7.6,-4.6,.4,.8,GREEN)
    combo(lambda a,b,z0,z1,c:m.box(a,b,-z1,-z0,.5,1,c,weight=4),0,-1.4,.78,INK,'b8741c');m.box(-8,4,4,5.2,.5,.8,'9a9478',weight=2);m.cyl((-10.6,3,1.1),(10.6,-2.8,1.1),.45,.45,'6a7f94',weight=5);m.T=None;return m
def parts():
    a=dict(lamp=lamp(),booth=vending(),bins=basket(),mailbox=vending(),bench=bench(),hydrant=stool(),sign=board(),barrier=belt(),crates=rolls(),door_open=shutter(True),door_shut=shutter(False),bush_0=basket(),bush_1=rolls())
    for v in range(3): a[f'tree_{v}']=tall(v);a[f'island_{v}']=island(v);a[f'decal_litter_{v}']=litter(v)
    for v in range(4): a[f'tuft_{v}']=scrap(v)
    for i in range(4):
        for x in(0,1): a[f'car_{x}_{i}']=counter(x,i)
    for x in(0,1):
        for v in(0,1): a[f'fence_{x}_{v}']=ticker(x,v)
    a.update(relic=relic(),decal_trace=trace(),decal_paper=poster(),decal_hopscotch=tape(),decal_chalk=dots());return a
