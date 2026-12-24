"""鋪子：右邊是櫃台正對大門的店面，左邊用木框隔出諮詢室。先編譯 room.c，再執行 python3 shop.py。
輸出夜晚、傳送門打開、天亮三種光。"""
import sys,math,random,json,ctypes,numpy as np
from PIL import Image
import rt;from rt import *
X,Y,Z=304,204,92;W,H,OX,OY=640,360,270,98;WALL=104
room=ctypes.CDLL('/home/claude/shop/libroom.so');LT=np.dtype([('p','f4',3),('c','f4',3),('r','f4'),('power','f4'),('dir','f4',3),('spot','f4')]);assert LT.itemsize==room.lsize()
WOOD,WOOD2,DARK,BRASS,PAPER,GREEN,PLASTER='7d5236','5f3b29','3b2620','c9a050','eadcb8','2f5a4c','40605a'
def rug(m,x0,x1,y0,y1): m.box(x0,x1,y0,y1,0,.7,'6b2638','PLAIN',rough=.98);[m.box(x0+a,x1-a,y0+a,y1-a,.7,.7+.12*(i+1),c,'PLAIN',rough=.98) for i,(a,c) in enumerate(((4,'c79a58'),(6,'7f2f42'),(14,'c79a58'),(15.5,'2f4a50')))]
def lamp(m,x,y,z,col='2f8a6a'): # 櫃台的綠罩燈
    m.cyl((x,y,z),(x,y,z+1.4),4,3.4,BRASS,'PLAIN',rough=.35);m.cyl((x,y,z+1),(x,y,z+13),.8,.7,BRASS,'PLAIN',rough=.35);m.cyl((x-7,y,z+13.5),(x+7,y,z+13.5),4.0,4.0,col,'PLAIN',rough=.2,emis=.0);m.box(x-6,x+6,y-2.4,y+2.4,z+9.0,z+10,'ffe2a0','GLOW',emis=1)
def shell(m): # 房間本體
    m.box(0,X,0,Y,-9,0,WOOD,'PLANK',ra=11);m.box(0,X,-7,0,-9,Z,PLASTER,'PLAIN');m.box(-7,0,-7,Y,-9,Z,PLASTER,'PLAIN')
    m.box(0,X,0,1.6,0,27,WOOD2,'PLANK',ra=8);m.box(0,1.6,0,Y,0,27,WOOD2,'PLANK',ra=8);m.box(0,X,0,2.6,27,29.5,WOOD);m.box(0,2.6,0,Y,27,29.5,WOOD);m.box(0,X,0,2.4,0,4,DARK);m.box(0,2.4,0,Y,0,4,DARK);m.box(-7,X,-7,1,Z-4,Z,DARK);m.box(-7,1,-7,Y,Z-4,Z,DARK);m.box(X,X+1.5,-7,0,-9,Z,DARK);m.box(-7,0,Y,Y+1.5,-9,Z,DARK)
def board(m,r): # 委託牆
    m.box(26,122,0,3,37,84,WOOD2,'PLANK',ra=9);m.box(29,119,1,3.6,40,81,'a77a4c','CONC',rough=.95)
    for i,(x,z,w,h) in enumerate(((33,62,13,16),(49,64,12,14),(65,61,14,17),(83,63,12,15),(99,61,14,17),(34,43,12,15),(50,42,14,18),(68,43,12,15),(84,42,13,17),(101,43,12,15))):
        x+=r.uniform(-1,1);z+=r.uniform(-1,1);c=PAPER if i%3 else 'd9c79c';m.box(x,x+w,3.6,4.1,z,z+h,c,'PLAIN',rough=.95);[m.box(x+2,x+w-2-r.uniform(0,3),4.1,4.25,z+h-5-k*2.6,z+h-4.2-k*2.6,'8a7a66') for k in range(3)];m.box(x+w-5,x+w-2,4.1,4.3,z+1.6,z+4.6,'a83a3a');m.ball((x+w/2,4.6,z+h-1.4),1.1,'c04040' if i%2 else 'd0a040',rough=.4)
    m.cyl((74,1,89),(74,9,88),.8,.8,BRASS,rough=.4);m.box(62,86,6,11,85.5,88,BRASS,rough=.4);m.box(63,85,7,10.4,84.6,85.5,'ffe2a0','GLOW',emis=1)
def window(m): # 窗外是下雨的街
    m.box(136,190,0,3,34,80,WOOD);m.box(139,187,1,3.4,37,77,'2c4a78','GLOW',emis=.55,seed=3);[m.box(a,b,3.4,3.9,c,d,'3b5f92','GLOW',emis=.6) for a,b,c,d in((144,150,37,58),(153,163,37,66),(166,172,37,52),(175,184,37,62))];[m.box(a,a+2,3.9,4.1,z,z+2.6,'ffd27a','GLOW',emis=.9) for a,z in((146,50),(155,58),(159,48),(178,54),(181,44),(168,45))]
    m.box(162,164,3,5,37,77,WOOD);m.box(139,187,3,5,56,58,WOOD);m.box(133,193,0,8,31.5,34.5,WOOD2)
    for s,x in((0,132),(1,184)): [m.cyl((x+i*2.6,4.5+(i%2),34),(x+i*2.6,4.5+(i%2),83),1.7,1.5,'6b2638','PLAIN',rough=.98) for i in range(4)]
    m.cyl((128,5,84),(198,5,84),1,1,BRASS,rough=.4)
def door(m): # 通往街上的門
    m.box(206,248,0,3,0,72,DARK);m.box(209,245,1.5,4,0,69,'7a3b2c','PAINT',rough=.5);m.box(214,240,4,4.6,33,64,WOOD2);m.box(216,238,4.4,5,35,62,'2a4670','GLOW',emis=.5);m.box(226.2,227.8,4.6,5.6,35,62,WOOD2);m.box(214,225,4,4.8,6,27,'8e4836');m.box(229,240,4,4.8,6,27,'8e4836');m.ball((240.5,6,30),1.8,BRASS,rough=.3);m.box(220,234,5,5.6,52,59,PAPER);m.cyl((227,2,75),(227,10,77),.6,.6,BRASS,rough=.3);m.cyl((227,10,77),(227,10,72),.8,3,BRASS,rough=.3)
def shelf(m,r): # 架子：四欄三列，十二格
    m.box(0,17,26,122,0,24,WOOD2);[(m.box(17,17.8,28+i*23.4,49+i*23.4,3+j*10,11+j*10,WOOD),m.ball((18.4,38.5+i*23.4,7+j*10),1.1,BRASS,rough=.3)) for i in range(4) for j in range(2)];m.box(0,18.5,24.5,123.5,24,26,WOOD);m.box(0,3,26,122,26,87,DARK)
    for i in range(5): m.box(0,16,25+i*24-(1 if i else 0),27+i*24-(1 if i else 0),26,86,WOOD2)
    for j in range(4): m.box(0,16,26,122,26+j*19.6-1,26+j*19.6+1,WOOD)
    m.box(0,18.5,24.5,123.5,85.5,88.5,WOOD);[m.box(16,16.7,33+i*24,42+i*24,25.2+j*19.6,26.8+j*19.6,BRASS,rough=.3) for i in range(4) for j in range(3)]
def partition(m): # 諮詢室的隔間：矮牆加木框，看得進去
    a,b=WALL-3,WALL+3;gap=(60,106)
    for y0,y1 in((0,gap[0]),(gap[1],Y)):
        m.box(a,b,y0,y1,0,27,WOOD2,'PLANK',ra=8);m.box(a-1,b+1,y0,y1,27,30,WOOD);m.box(a,b+.6,y0,y1,0,3.5,DARK)
    n=[1.5,30,gap[0]-1.5,gap[1]+1.5] # 前半段只留矮牆，才看得到椅子上的人
    for i,y in enumerate(n): m.box(a+1,b-1,y-1.5,y+1.5,0 if i in(2,3) else 30,70,WOOD)
    m.box(a,b,0,gap[1]+3,70,74,WOOD);m.box(a+2,b-2,0,gap[0],52,53.4,WOOD2);m.box(a-.6,b+.6,Y-5,Y,0,36,WOOD);m.ball((WALL,Y-2.5,38),2.6,BRASS,rough=.35)
    for y,s in((gap[0]+1,1),(gap[1]-1,-1)): [m.cyl((WALL+(i%2)*1.6-.8,y+s*i*2.1,3),(WALL+(i%2)*1.6-.8,y+s*i*1.5,70),1.7,1.4,'2f5a5c','PLAIN',rough=.98) for i in range(5)] # 束起來的布簾
    m.cyl((WALL,gap[0],68),(WALL,gap[1],68),.9,.9,BRASS,rough=.4)
def counter(m,r):
    m.box(92,206,64,84,0,27,WOOD2,'PLANK',ra=9.5);[(m.box(95+i*18.4,110+i*18.4,84,85,13.5,24,WOOD),m.ball((102.5+i*18.4,85.6,18.8),1.0,BRASS,rough=.3),m.box(95+i*18.4,110+i*18.4,84,84.6,3.5,12,DARK)) for i in range(6)];m.box(206,207,67,81,4,22,WOOD);m.box(89,209,61,87,27,30,'8a5a38','PLAIN',rough=.45);m.box(89,209,86.2,87.4,28,29.4,BRASS,rough=.35);m.box(92,206,84,86,0,3,DARK)
    lamp(m,104,72,30);m.box(124,148,66,82,30,31.2,'5b2a30');m.box(125,135.6,67,81,31.2,32.6,PAPER);m.box(136.4,147,67,81,31.2,32.6,PAPER);[m.box(126.5,134,69+i*2.4,69.7+i*2.4,32.6,32.75,'7a6a5a') for i in range(5)];[m.box(138,145.5,69+i*2.4,69.7+i*2.4,32.6,32.75,'7a6a5a') for i in range(3)]
    m.cyl((156,70,30),(156,70,31.5),3.4,3.4,'2a2430');m.cyl((156,70,31),(156,70,34),1.8,1.4,DARK);m.cyl((156,70,34),(156,70,39),1.2,2.2,WOOD) # 印章
    m.cyl((166,78,30),(166,78,31),3.6,3.6,DARK);m.ball((166,78,31),(3.1,3.1,2.8),BRASS,rough=.25);m.cyl((166,78,33),(166,78,35),.5,.7,BRASS,rough=.3) # 櫃台鈴
def phone(m,k=0): # 老電話：k=0 掛著，1、2 是響的時候話筒跳起來
    x,y,z=188,74,30;B='23202a';m.hexa([(x-8,y-6.5,z),(x+8,y-6.5,z),(x+8,y+7,z),(x-8,y+7,z)],[(x-5.4,y-4.5,z+8.5),(x+5.4,y-4.5,z+8.5),(x+6,y+2,z+7),(x-6,y+2,z+7)],B,'PLAIN',rough=.22);m.cyl((x,y+3.4,z+5.6),(x,y+5.4,z+7.0),4.6,4.3,BRASS,rough=.3);m.cyl((x,y+4.9,z+6.7),(x,y+5.7,z+7.3),1.8,1.7,PAPER)
    for i in range(8): a=i*.72+.4;m.ball((x+3.1*math.cos(a),y+5.0+.9*math.sin(a),z+7.0+2.6*math.sin(a)),.75,B)
    [m.box(x-3.6+7.2*s-.8,x-3.6+7.2*s+.8,y-3.5,y+.5,z+8,z+10.6,BRASS,rough=.3) for s in(0,1)];h=(0,2.4,1.2)[k];t=(0,1.3,-1.1)[k];zz=z+11+h;m.cyl((x-7,y-1.5,zz-t),(x+7,y-1.5,zz+t),1.5,1.5,B,rough=.2)
    for s in(1,-1): m.cyl((x+s*7.4,y-1.5,zz+s*t+.8),(x+s*7.8,y-1.5,zz+s*t-3.2),2.0,2.9,B,rough=.2)
    P=[(x-8,y+3,z+2),(x-13,y+5,z+.7),(x-15,y+1,z+.7),(x-12,y-6,z+.7)];[m.cyl(a,b,.6,.6,'3a2f38') for a,b in zip(P,P[1:])]
def chair(m,x,y): # 給客人睡的單人椅，面向 +x
    C,C2='7a3240','8f4350';m.box(x+2,x+34,y+2,y+32,4,14,C,'PLAIN',rough=.95);m.box(x+7,x+35,y+7,y+27,14,18.5,C2,'PLAIN',rough=.95);m.hexa([(x,y+2,4),(x+9,y+2,4),(x+9,y+32,4),(x,y+32,4)],[(x-4,y+3,42),(x+4,y+3,42),(x+4,y+31,42),(x-4,y+31,42)],C,'PLAIN',rough=.95);m.cyl((x,y+3,42),(x,y+31,42),4.2,4.2,C2,rough=.95)
    for a in(y+3,y+31): m.box(x+4,x+34,a-3,a+3,8,24,C,rough=.95);m.cyl((x+3,a,24),(x+35,a,24),3.6,3.6,C2,rough=.95)
    [m.cyl((x+a,y+b,0),(x+a,y+b,5),1.2,1.7,DARK) for a in(4,32) for b in(4,30)]
def table(m,x,y): m.cyl((x,y,0),(x,y,1.5),7,6,DARK);m.cyl((x,y,1),(x,y,20),1.5,1.5,WOOD2);m.cyl((x,y,20),(x,y,22),11,11,'8a5a38',rough=.4);m.cyl((x-3,y+2,22),(x-3,y+2,26),2,2.5,PAPER);m.cyl((x+4,y-3,22),(x+4,y-3,33),1.6,1.2,'d8d0c0');m.ball((x+4,y-3,34.8),(1.1,1.1,1.8),'ffd98a','GLOW',emis=1)
def bench(m): # 改造台
    x0,x1,y0,y1=240,268,60,136;m.box(x0,x1,y0,y1,22,25,'8a5a38','PLANK',ra=7,rough=.6);m.box(x0+3,x1-2,y0+3,y1-3,0,22,WOOD2,'PLANK',ra=8);m.box(x0+4,x1-4,y0+6,y0+22,25,33,'4a5a66','METAL',rough=.4,metal=1);m.cyl((x0+14,y0+34,25),(x0+14,y0+34,34),4,3.4,'7fc6d8',rough=.15,emis=.35);m.cyl((x0+20,y0+44,25),(x0+20,y0+44,31),3,2.6,'b58ae0',rough=.15,emis=.35);m.box(x0+6,x0+18,y0+52,y0+66,25,26,PAPER);m.cyl((x0+8,y0+56,26.8),(x0+20,y0+62,26.8),.8,.8,BRASS,rough=.3)
    m.cyl((x1-6,y1-8,25),(x1-6,y1-8,40),.8,.8,DARK);m.cyl((x1-6,y1-8,40),(x1-14,y1-12,46),.8,.8,DARK);m.cyl((x1-14,y1-12,46),(x1-17,y1-13,42),1.5,4.5,'a83a3a',rough=.4);m.ball((x1-16.4,y1-13,41.6),2,'ffe2a0','GLOW',emis=1)
def clutter(m,r):
    m.box(6,26,186,202,0,14,'8a6a48','PLANK',ra=6);m.box(8,22,188,200,14,24,'7a5a3c','PLANK',ra=6);m.box(9,19,190,198,24,30,'5b2a30') # 箱子與帳冊
    m.cyl((290,14,0),(290,14,20),6,6.5,'3a4a58','METAL',rough=.5);[m.cyl((290+a,14+b,6),(290+a*1.8,14+b*1.8,c),.9,.9,d) for a,b,c,d in((2,1,36,'2a2430'),(-2,2,34,'6b2638'),(1,-2,38,'2f5a4c'))] # 傘桶
    m.cyl((0,134,66),(2.6,134,66),7,7,WOOD);m.cyl((2.4,134,66),(3.2,134,66),5.8,5.8,PAPER);m.box(3.2,3.8,133.6,134.4,66,70.5,DARK);m.box(3.2,3.8,134,137,65.6,66.4,DARK) # 掛鐘
    m.cyl((120,188,0),(120,188,12),6,8,'a05a40');[m.ball((120+r.uniform(-9,9),188+r.uniform(-9,9),18+r.uniform(0,20)),(r.uniform(2.5,4.5),r.uniform(2.5,4.5),r.uniform(3,6)),('3f7a52','2f5f46','569060')[i%3],'LEAF',crown=(r.uniform(-1,1),r.uniform(-1,1),.8)) for i in range(34)]
def build(open_=False,ring=None):
    r=random.Random(4);m=Model(4);S={}
    def part(n,f,*a,at=(0,0)): i=m.g;m.T=(lambda p:(p[0]+at[0],p[1]+at[1],p[2]));f(m,*a);m.T=None;S[n]=(i+1,m.g)
    part('shell',shell);part('rug',rug,142,254,30,104);part('rug2',rug,28,94,112,192);part('board',board,r,at=(84,0));part('window',window,at=(-112,0));part('door',door,at=(22,0));part('shelf',shelf,r,at=(0,-16));part('partition',partition);part('counter',counter,r,at=(49,54));part('chair',chair,28,114);part('table',table,58,176);part('bench',bench,at=(34,54));part('clutter',clutter,r)
    if ring is not None: part('phone',phone,ring,at=(49,54))
    return m,S
L=lambda p,c,r,w,d=(0,0,0),s=0:(p,c,r,w,d,s)
WARM,TEAL,BLUE=(1.0,.62,.30),(.35,.95,.88),(.30,.48,1.0)
def lamps(mode):
    A=[L((153,128,41),WARM,230,4.2),L((158,13,82),WARM,150,3.0),L((63,173,40),(1,.6,.28),130,2.4),L((286,176,42),(1,.66,.34),125,2.0),L((150,110,150),(1,.62,.40),420,.95),L((249,16,70),(1,.68,.40),120,1.5)]
    if mode!='dawn': A+=[L((51,10,58),BLUE,190,2.4),L((249,12,48),BLUE,100,.7)]
    else: A=[(p,c,r,w*.55,d,s) for p,c,r,w,d,s in A]+[L((51,14,60),(1,.70,.52),300,4.0),L((249,14,52),(1,.72,.55),260,3.4),L((150,110,150),(.75,.72,.95),420,1.0)]
    if mode=='open': A+=[L((46,82,34),TEAL,210,3.6)]
    return np.array(A,LT)
AMB=dict(night=(.115,.095,.15),open=(.10,.095,.15),dawn=(.27,.23,.27))
def tone(alb,g,lit,mode): # 線性打光後轉回畫面顏色
    a=alb**2.2;c=a*(lit[...,:3]+np.array(AMB[mode])*(.35+.65*g[...,8:9])*1.6)*(.45+.55*g[...,8:9])*2.1+lit[...,3:]*.55*g[...,8:9];e=g[...,9:10];c=np.where(e>.2,a*(.5+2.4*e)*(1.0 if mode!='dawn' else 1.15),c);c=c*(1+c/7)/(1+c*.75);return np.clip(c,0,1)**(1/2.2)
def shoot(m,mode,rays=14):
    g,ids=render(m,W,H,OX,OY,ground=0,aolen=30);P=m.arr();A=lamps(mode);g=np.ascontiguousarray(g.astype('f4'));o=np.zeros((H,W,6),'f4');room.light(P.ctypes.data_as(ctypes.c_void_p),len(P),A.ctypes.data_as(ctypes.c_void_p),len(A),W,H,cf(OX),cf(OY),rays,F(g),F(o));alb=g[...,:3].copy()
    if mode=='dawn': s=(g[...,9]>.2)&(alb[...,2]>alb[...,0]*1.2);alb[s]=alb[s]*np.array([.0,.0,.0])+np.array([.93,.62,.50])*(.75+.5*alb[s].mean(1)[:,None])
    return tone(alb,g,o,mode),g,ids
def save(name,rgb,a): Image.fromarray(np.dstack([np.clip(rgb*255,0,255),a*255]).astype('uint8')).save(OUT+name+'.png')
OUT='/mnt/user-data/outputs/Dream/art/shop/'
def main(modes=('night','open','dawn')):
    info={}
    for mode in modes:
        m,S=build(mode=='open');c,g,ids=shoot(m,mode);a=g[...,3]>.5;save('room_'+mode,c,a)
        for n in('counter','chair','table','bench','clutter','partition'): lo,hi=S[n];save(f'{n}_{mode}',c,a&(ids>=lo)&(ids<=hi))
        A=lamps(mode);P=m.arr();f=np.zeros((26,38,3),'f4');room.field(P.ctypes.data_as(ctypes.c_void_p),len(P),A.ctypes.data_as(ctypes.c_void_p),len(A),38,26,cf(8),cf(24),F(f));f=f+np.array(AMB[mode])*1.6;t=(f*1.5)/(1+f*.95);Image.fromarray(np.clip(t**(1/1.6)*200,0,255).astype('uint8')).save(OUT+f'glow_{mode}.png')
        fr=[]
        for k in range(3): m2,S2=build(mode=='open',k);c2,g2,i2=shoot(m2,mode);lo,hi=S2['phone'];q=(i2>=lo)&(i2<=hi);x,y=int(OX+237-128),int(OY+(237+128)/2-30);fr.append(np.dstack([np.clip(c2*255,0,255),q*255]).astype('uint8')[y-24:y+16,x-24:x+24])
        Image.fromarray(np.hstack(fr)).save(OUT+f'phone_{mode}.png');print(mode)
if __name__=='__main__': main(tuple(sys.argv[1:]) or ('night','open','dawn'))
