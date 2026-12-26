"""暫代立繪：用程式剪出平塗的「提燈剪影」，等使用者生圖換掉。長相照 docs/生圖提示詞.md。
正式的圖來了：放進 art/portraits/source/，在 portraits.py 的 EYES 加上那個人，再把這裡的刪掉。
用法：python3 portraits_draft.py 輸出資料夾 [只畫誰]"""
import sys,cv2,numpy as np
from PIL import Image
from portraits import engrave
W,HH,S=864,1152,2 # 畫兩倍大再縮小，邊緣才平順
rgb=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],float)
LAMP,COLD,INK=rgb('f2a04e'),rgb('7fb2ea'),rgb('150d1c')
def smooth(P,n=10):
    """通過每個點的封閉曲線。"""
    P=np.array(P,float);o=[]
    for i in range(len(P)):
        a,b,c,d=(P[(i+j)%len(P)] for j in(-1,0,1,2))
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o)
def move(m,dx,dy): # 圖邊以外當作還有，下緣才不會多一條光
    return cv2.warpAffine(m.astype('uint8'),np.float32([[1,0,int(dx*S)],[0,1,int(dy*S)]]),(m.shape[1],m.shape[0]),flags=cv2.INTER_NEAREST,borderMode=cv2.BORDER_REPLICATE)>0
class Page:
    def __init__(s): s.C=np.zeros((HH*S,W*S,3));s.A=np.zeros((HH*S,W*S),bool);s.dy=0 # dy：畫頭的時候整顆往下移，脖子才不會太長
    def mask(s,P,curve=True): m=np.zeros(s.A.shape,'uint8');cv2.fillPoly(m,[np.round(((smooth(P) if curve else np.array(P,float))+[0,s.dy])*S).astype('int32')],1);return m>0
    def cut(s,P,col,curve=True,warm=16,dark=44,rim=9,ink=6,inside=None,flat=False):
        """剪一塊色紙：左下是提燈的暖光邊，右邊是一大塊影子和一條很細的冷光，外面一圈墨線。"""
        m=P if isinstance(P,np.ndarray) and P.dtype==bool else s.mask(P,curve);c=rgb(col)
        if inside is not None: m=m&inside
        if ink and not flat: k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*ink*S//2+1,)*2);e=cv2.dilate(m.astype('uint8'),k)>0;s.C[e]=INK;s.A|=e
        s.A|=m;s.C[m]=c
        if flat: return m
        if dark: s.C[m&~move(m,-dark,dark*.35)]=c*.42+rgb('1c1030')*.35
        if warm: s.C[m&~move(m,warm,-warm*.55)]=c*.42+LAMP*.66
        if rim: s.C[m&~move(m,-rim,rim*.5)]=c*.25+COLD*.72
        return m
    def line(s,P,col,w,curve=True):
        P=np.array(P,float)+[0,s.dy]
        if curve and len(P)>2: t=np.linspace(0,1,len(P));u=np.linspace(0,1,40);f=np.polyfit(t,P,min(len(P)-1,3));P=sum(f[i]*u[:,None]**(len(f)-1-i) for i in range(len(f)))
        m=np.zeros(s.A.shape,'uint8');cv2.polylines(m,[np.round(P*S).astype('int32')],False,1,int(w*S));m=m>0;s.C[m]=rgb(col);s.A|=m
    def save(s,name,out):
        A=cv2.resize(s.A.astype('f4'),(W,HH),interpolation=cv2.INTER_AREA);C=cv2.resize((s.C*s.A[...,None]).astype('f4'),(W,HH),interpolation=cv2.INTER_AREA)/np.maximum(A,1e-3)[...,None];C=np.clip(C,0,255).astype('uint8');Image.fromarray(np.dstack([C,(A*255).astype('uint8')])).save(f'{out}/{name}.png');return C,A
def head(p,cx,cy,w,h,jaw,skin,brow,shut,down=0,bw=11,look=-.02,lips='8a4038',by=0):
    """四分之三側臉，朝左。只有大塊的明暗、眼睛和一條嘴，不畫細節。down 是眼神往下多少。"""
    q=lambda x,y:(cx+x*w,cy+y*h);F=p.cut([q(-.40,-.52),q(-.50,-.18),q(-.47,.06),q(-.47*jaw,.30),q(-.30*jaw,.50),q(-.05,.60),q(.22*jaw,.50),q(.42*jaw,.27),q(.49,-.05),q(.46,-.45),q(.05,-.68)],skin,warm=20,dark=0,rim=0)
    sh=rgb(skin)*.52+rgb('2a1430')*.22;hx=lambda c:''.join(f'{int(v):02x}' for v in np.clip(c,0,255));sk=hx(sh)
    p.cut([q(.06,-.75),q(.02,-.20),q(-.02,-.02),q(-.17,.13),q(-.13,.19),q(.02,.20),q(.08,.32),q(.02,.44),q(.05,.66),q(.6,.5),q(.6,-.7)],sk,False,inside=F,flat=True) # 影子那半邊
    p.C[F&~move(F,-12,5)]=rgb(skin)*.25+COLD*.6
    for x,s in((-.25,1),(.19,-1)): # 眼睛
        ew=.115;y=-.075;L,R=q(x-ew,y),q(x+ew,y)
        if shut: p.line([L,q(x,y+.055),R],'1a0f18',8)
        else:
            t=-.055+.040*down;E=p.cut([L,q(x-.03,y+t),q(x+.05,y+t),R,q(x+.04,y+.045),q(x-.05,y+.045)],'f0e6da' if s>0 else 'b9a7ab',flat=True);c=q(x+look*2,y+.004+.016*down);i=np.zeros(p.A.shape,'uint8');cv2.circle(i,tuple(int(v*S) for v in(c[0],c[1]+p.dy)),int(w*.043*S),1,-1);p.C[(i>0)&E]=rgb('24161e');p.line([L,q(x-.03,y+t),q(x+.05,y+t),R],'1a0f18',7)
        p.line([q(x-.13,-.185+by*s*.03+(.02 if s>0 else -.005)),q(x,-.215+by*.01),q(x+.125,-.185-by*s*.03)],brow,bw)
    p.line([q(-.17,.355),q(-.06,.345),q(.08,.36)],lips,7);return q,F
def neck(p,cx,top,w,skin): m=p.cut([(cx-w,top),(cx+w,top),(cx+w*1.25,top+210),(cx-w*1.15,top+210)],skin,False,warm=18,dark=int(w*1.05),rim=6);return m
def torso(p,col,top,l,r,cx=440,slope=70,**k): return p.cut([(cx-85,top),(cx+95,top),(r-60,top+slope),(r,top+slope+130),(r+18,1240),(l-18,1240),(l,top+slope+130),(l+60,top+slope)],col,warm=30,dark=130,rim=12,**k)
def fist(p,x,y,s,skin,n=4,flip=1):
    """握著東西的手：一塊掌、幾根手指。"""
    p.cut([(x-52*s*flip,y+66*s),(x-46*s*flip,y-24*s),(x+4*s*flip,y-44*s),(x+52*s*flip,y-18*s),(x+56*s*flip,y+62*s),(x,y+86*s)],skin,warm=10,dark=16,rim=0)
    for i in range(n): yy=y-26*s+i*26*s;p.cut([(x-58*s*flip,yy),(x-54*s*flip,yy-12*s),(x+22*s*flip,yy-14*s),(x+36*s*flip,yy),(x+22*s*flip,yy+13*s),(x-52*s*flip,yy+12*s)],skin,warm=7,dark=9,rim=0,ink=4)
def mara(p,shut):
    SK,HA,SI,PL='b5784c','2b2030','b9b4c2','6f3a60'
    p.dy=52
    p.cut([(290,300),(330,215),(440,180),(560,220),(620,330),(630,470),(585,590),(470,620),(330,560),(280,430)],HA,warm=14,dark=60) # 後面的頭髮
    p.dy=0;neck(p,455,590,78,SK);torso(p,'eadfc6',745,120,790);p.cut([(395,770),(462,850),(540,765),(505,735),(420,738)],SK,warm=0,dark=40,rim=0,ink=4)
    b=p.cut([(280,905),(610,905),(690,1010),(720,1240),(170,1240),(215,1010)],PL,False,warm=22,dark=90);p.cut([(300,770),(345,755),(330,910),(282,910)],PL,False,warm=10,dark=12,rim=0);p.cut([(585,755),(628,775),(622,912),(572,912)],PL,False,warm=8,dark=16)
    p.dy=52;q,F=head(p,440,428,300,345,1.12,SK,'20161f',shut,by=1.2)
    p.cut([(285,440),(292,320),(350,250),(425,232),(415,275),(345,325),(312,400)],HA,warm=10,dark=0,rim=0);p.cut([(420,234),(520,235),(600,310),(612,440),(585,470),(560,380),(495,300),(415,272)],HA,warm=0,dark=36);p.cut([(436,240),(505,246),(575,315),(560,322),(495,268)],SI,flat=True) # 中分往後梳，一道銀色
    p.cut([(588,470),(604,466),(606,486),(590,488)],'e9b84a',warm=0,dark=0,rim=0,ink=3)
    p.dy=0
    P=[(610,560),(640,630),(648,705),(636,780),(616,852),(596,920)] # 粗辮子
    for i,(x,y) in enumerate(P): w=50-3*i;p.cut([(x-w,y-20),(x,y-50),(x+w,y-20),(x+w*.8,y+30),(x,y+52),(x-w*.8,y+30)],SI if i%2 else HA,warm=9,dark=16,rim=7,ink=5)
    p.cut([(572,950),(612,950),(606,974),(578,974)],'cdb0e0',False,warm=0,dark=8,rim=0,ink=4);p.cut([(576,974),(610,974),(598,1036),(584,1030)],HA,warm=4,dark=6,rim=4,ink=4)
    for i in range(9): # 薰衣草
        a=(i-4)*.155;x0,y0=375,985;L=205-abs(i-4)*13;d=np.array([np.sin(a),-np.cos(a)]);e=np.array([-d[1],d[0]]);b0=np.array([x0,y0]);c=('8d74d8','a994ea','6b55b4')[i%3];p.line([b0,b0+d*L*.6],'5f7d5a',7,False);t=b0+d*L;m=b0+d*L*.62;p.cut([m-d*30,m+e*17,t-d*20+e*14,t+d*14,t-d*20-e*14,m-e*17],c,warm=5,dark=9,rim=0,ink=4)
    p.cut([(350,968),(402,968),(398,1160),(350,1160)],'6d8a62',False,warm=8,dark=20,rim=0);fist(p,330,1062,1.05,SK);fist(p,428,1080,1.0,SK,flip=-1)
    p.cut([(452,968),(520,955),(532,1008),(464,1022)],'efe4c8',False,warm=6,dark=10,rim=0,ink=5)
def oscar(p,shut):
    SK,MU,TE='cf9266','c8912f','2a6f72'
    p.dy=52
    p.cut([(556,395),(612,366),(636,414),(622,478),(580,506),(552,480)],SK,warm=0,dark=26,rim=9) # 大耳朵
    p.dy=0;neck(p,450,600,62,SK);torso(p,MU,770,165,735,cx=445,slope=88)
    B=p.mask([(360,770),(545,770),(715,870),(740,1240),(150,1240),(185,870)],False)
    for i,(x,y) in enumerate(((235,930),(300,1060),(210,1120),(560,960),(640,1080),(690,950),(520,1115),(330,900))): r=40;p.cut([(x,y-r),(x+r*.7,y),(x,y+r),(x-r*.7,y)],TE if x<500 else '1d4b52',False,inside=B,flat=True);p.cut([(x,y-r*.42),(x+r*.3,y),(x,y+r*.42),(x-r*.3,y)],MU if x<500 else '7a5524',False,inside=B,flat=True)
    p.cut([(385,790),(525,790),(470,930)],'efe6d6',False,warm=0,dark=46,rim=0);p.cut([(402,770),(515,765),(462,868)],SK,False,warm=0,dark=44,rim=0,ink=0)
    p.cut([(372,765),(400,752),(462,900),(420,945),(330,835)],TE,False,warm=14,dark=0,rim=0);p.cut([(535,752),(562,768),(598,842),(505,940),(468,900)],TE,False,warm=0,dark=40,rim=8)
    p.dy=52;q,F=head(p,440,430,268,372,.98,SK,'241a20',shut,bw=19,look=.035,by=.8)
    h=p.cut([(312,360),(318,270),(370,190),(450,165),(530,190),(575,270),(580,370),(560,330),(440,300),(330,325)],SK,warm=18,dark=58,rim=10,ink=0);p.C[h&~move(h,14,-9)&(np.arange(HH*S)[:,None]<(300+p.dy)*S)]=rgb(SK)*.42+LAMP*.66
    e=cv2.morphologyEx((h|F).astype('uint8'),cv2.MORPH_GRADIENT,np.ones((9,9),'uint8'))>0;e&=np.arange(HH*S)[:,None]<(330+p.dy)*S;p.C[e]=INK;p.A|=e # 光頭的外緣
    for x0,x1 in((322,424),(446,556)): p.cut([(x0,272),(x1,266),(x1-4,330),(x0+6,334)],'1b151f',False,warm=5,dark=0,rim=0,ink=3);p.cut([(x0+13,284),(x1-12,279),(x1-16,319),(x0+17,322)],'6d8088' if x0<400 else '3c4656',False,flat=True) # 推到額頭上的眼鏡
    p.line([(420,292),(450,290)],'1b151f',12,False);p.line([(552,288),(600,372)],'1b151f',11,False)
    p.dy=0
    p.cut([(400,960),(498,940),(516,1052),(420,1074)],'f0b6c6',False,warm=8,dark=14,rim=0);p.line([(409,1012),(507,993)],'c98a9c',4,False) # 對摺的粉紅紙
    p.cut([(120,1240),(140,1120),(250,1075),(380,1040),(400,1120),(280,1240)],SK,warm=20,dark=26,rim=0);fist(p,408,1070,1.08,SK)
    p.cut([(590,955),(604,953),(610,1035),(596,1037)],'dfe6ee',False,warm=0,dark=5,rim=0,ink=4)
def lena(p,shut):
    SK,JA,OR,BA='e6b492','3d4252','e87a2c','cfd3c8'
    p.dy=0;neck(p,455,600,84,SK);torso(p,JA,745,85,815,slope=58);p.cut([(372,765),(400,725),(470,830),(410,905)],'2f3342',False,warm=12,dark=0,rim=0);p.cut([(520,722),(556,758),(520,905),(468,830)],'262a38',False,warm=0,dark=20,rim=7)
    B=p.mask([(355,745),(535,745),(755,803),(815,933),(833,1240),(67,1240),(85,933),(145,803)])
    for y in(985,1090): p.cut([(60,y),(850,y),(850,y+44),(60,y+44)],BA,False,inside=B,flat=True);p.C[p.mask([(620,y),(850,y),(850,y+44),(600,y+44)],False)&B]=rgb('6d7488')
    for P in([(300,770),(345,752),(392,1240),(330,1240)],[(575,752),(622,772),(604,1240),(540,1240)],[(330,935),(600,935),(600,972),(330,972)]): p.cut(P,'c98c34',False,warm=9,dark=16,rim=0) # 安全帶
    p.dy=52
    p.cut([(282,440),(300,350),(590,340),(610,440),(600,505),(575,470),(330,430),(300,500)],'d8c58c',False,warm=8,dark=40,rim=8);p.cut([(588,420),(622,412),(628,480),(598,506)],SK,warm=0,dark=18,rim=8,ink=5)
    p.dy=52;q,F=head(p,440,440,292,350,1.10,SK,'b99a5e',shut,bw=12,look=-.035,by=-.2)
    for x,y in((-.33,.09),(-.27,.13),(-.21,.08),(-.36,.15),(.20,.10),(.27,.13)): c=q(x,y);cv2.circle(p.C,tuple(int(v*S) for v in(c[0],c[1]+p.dy)),4*S,(178,112,84) if x<0 else (112,66,70),-1)
    p.cut([(268,352),(280,245),(350,165),(450,140),(560,170),(625,260),(640,350),(560,322),(440,312),(330,324)],OR,warm=20,dark=74,rim=12);p.cut([(405,148),(478,140),(502,312),(400,314)],'c9601f',warm=8,dark=20,rim=0,ink=4);p.cut([(228,360),(330,314),(480,306),(655,340),(650,372),(470,338),(330,348),(240,384)],'cf6421',warm=10,dark=30,rim=7) # 安全帽
    p.cut([(330,250),(400,240),(408,306),(338,314)],'2c3040',False,warm=8,dark=0,rim=0);p.cut([(344,264),(388,258),(394,294),(350,300)],'8fa6b6',flat=True)
    p.cut([(318,470),(330,470),(372,622),(358,628)],'2c3040',False,flat=True);p.cut([(592,470),(604,470),(530,632),(516,626)],'20232f',False,flat=True)
    p.dy=0
    p.cut([(318,838),(300,770),(330,700),(392,690),(440,742),(438,800),(404,848),(396,905),(338,905)],'a9cfe2',warm=10,dark=26,rim=6);p.line([(352,900),(348,820),(362,790)],'4a4454',6,False);p.line([(384,900),(392,830),(376,812)],'4a4454',6,False) # 沒有亮的燈泡，燈絲斷了
    p.cut([(338,900),(398,900),(394,968),(344,968)],'8d8272',False,warm=8,dark=18,rim=0);p.cut([(110,1240),(140,1130),(260,1060),(350,1040),(380,1120),(290,1240)],JA,warm=22,dark=20,rim=0);fist(p,368,1010,1.12,'a87a42')
    p.cut([(690,940),(706,940),(712,1010),(742,1040),(728,1078),(688,1070),(680,1046),(716,1048),(696,1012)],'c4ccd6',False,warm=0,dark=8,rim=0,ink=5)
def former(p,shut):
    SK,JA,BR,GR,G2='bb8058','4a5f86','55392c','85868f','5d5e6a'
    p.dy=52
    p.cut([(590,380),(632,370),(642,440),(612,492),(580,470)],SK,warm=0,dark=20,rim=9)
    p.dy=0;neck(p,455,590,100,SK);torso(p,JA,752,66,800,cx=445,slope=52);p.cut([(330,790),(590,790),(560,1240),(360,1240)],BR,False,warm=18,dark=90,rim=0);p.cut([(312,790),(330,722),(450,752),(585,716),(612,790),(560,850),(450,872),(350,850)],BR,warm=16,dark=70,rim=8);p.cut([(330,760),(450,796),(590,752),(592,770),(450,818),(332,778)],'3d2820',flat=True) # 捲領毛衣
    p.cut([(250,800),(322,770),(392,1240),(300,1240)],'3d5074',False,warm=14,dark=0,rim=0);p.cut([(610,765),(690,800),(610,1240),(530,1240)],'2f3d5c',False,warm=0,dark=30,rim=6)
    p.cut([(290,420),(288,320),(340,225),(450,185),(560,212),(620,300),(622,420),(590,470),(560,360),(330,350)],GR,warm=14,dark=54)
    p.dy=52;q,F=head(p,440,425,310,345,1.16,SK,'4c4c56',shut,down=1.35,bw=20,by=.6)
    p.cut([(286,350),(294,262),(350,200),(450,166),(556,192),(616,275),(620,400),(596,430),(574,340),(520,280),(430,268),(350,290),(312,360)],GR,warm=14,dark=54,rim=9)
    b=p.cut([(290,450),(305,520),(362,528),(420,508),(500,520),(560,520),(588,440),(604,470),(590,570),(530,655),(440,682),(350,650),(296,560)],GR,warm=16,dark=62,rim=8);p.cut([(372,552),(420,540),(478,552),(470,566),(420,560),(380,566)],'6a3d38',flat=True);p.cut([(352,540),(420,512),(500,540),(470,548),(420,536),(376,550)],G2,flat=True) # 大鬍子
    for x in(350,405,465,525): p.line([(x-14,276),(x+14,226),(x+56,198)],'a9aab4' if x<420 else G2,8)
    p.dy=0
    p.cut([(240,1010),(300,960),(440,942),(590,962),(650,1012),(600,1060),(440,1080),(290,1058)],'262a3a',warm=16,dark=60,rim=8);p.cut([(255,1050),(440,1082),(636,1050),(612,1104),(440,1128),(278,1104)],'151320',warm=10,dark=30,rim=6);p.line([(262,1048),(440,1078),(630,1046)],'8c7440',9) # 帽子拿在手上
    fist(p,262,1062,1.25,SK);fist(p,624,1062,1.25,SK,flip=-1)
def brother(p,shut):
    SK,GY,GN,HA='edbd98','b9bdc9','2d5846','503629'
    p.dy=52
    p.cut([(584,400),(622,390),(630,455),(602,500),(576,480)],SK,warm=0,dark=18,rim=9)
    p.dy=0;neck(p,452,592,74,SK);torso(p,GY,752,140,770,cx=448,slope=70);p.cut([(400,752),(520,752),(462,850)],SK,False,warm=0,dark=44,rim=0,ink=4)
    p.cut([(352,772),(396,742),(468,858),(410,908)],'cfd2dc',False,warm=12,dark=0,rim=0);p.cut([(520,742),(566,768),(528,905),(466,858)],'8d90a2',False,warm=0,dark=14,rim=0)
    for x,y in((462,930),(470,1020),(456,1110)): p.cut([(x-9,y),(x,y-9),(x+9,y),(x,y+9)],'6f7488',warm=0,dark=0,rim=0,ink=3)
    p.cut([(352,752),(300,775),(170,830),(100,950),(70,1240),(330,1240),(362,1000),(318,850)],GN,warm=30,dark=0,rim=0);p.cut([(560,748),(620,778),(760,830),(806,960),(826,1240),(560,1240),(584,1000),(604,860)],GN,warm=0,dark=120,rim=12) # 像毯子一樣的開襟衫
    p.dy=52;q,F=head(p,442,425,286,352,1.04,SK,'3d2a24',shut,down=.75,bw=13,by=.9)
    p.cut([(290,390),(286,300),(330,215),(440,172),(550,196),(610,285),(612,400),(594,440),(570,350),(530,300),(430,316),(350,300),(312,340)],HA,warm=14,dark=56);p.cut([(540,206),(430,218),(320,300),(345,306),(450,262),(560,250)],'7a5642',flat=True) # 旁分，梳得整齊
    C=p.mask([(300,640),(600,640),(520,560),(360,545)],False)&F;p.C[C]=p.C[C]*.55+rgb('dfe9ff')*.42 # 手機照在下巴上的冷光
    p.dy=0
    p.cut([(300,868),(392,846),(424,1010),(330,1034)],'1a1c28',False,warm=0,dark=0,rim=0);p.cut([(312,880),(384,863),(411,1000),(338,1018)],'e8f0ff',False,flat=True);p.cut([(90,1240),(110,1130),(230,1070),(330,1050),(360,1120),(270,1240)],GN,warm=24,dark=20,rim=0);fist(p,350,1040,1.05,SK)
WHO=dict(mara=mara,oscar=oscar,lena=lena,former=former,brother=brother)
if __name__=='__main__':
    for n in sys.argv[2:] or WHO:
        for shut in(False,True):
            p=Page();WHO[n](p,shut);C,A=p.save(n+('_shut' if shut else ''),sys.argv[1])
            if not shut: Image.fromarray(engrave(C,A)).save(f'{sys.argv[1]}/{n}_print.png')
        print(n)
