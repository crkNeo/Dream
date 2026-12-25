"""立繪：把生成的原圖去背、做閉眼版、做當票上的雕版版。用法：python3 portraits.py 原圖資料夾 輸出資料夾"""
import sys,cv2,numpy as np
from PIL import Image
SRC,OUT=sys.argv[1],sys.argv[2]
def bez(P,n=24): t=np.linspace(0,1,n)[:,None];a,b,c=map(np.array,P);return (1-t)**2*a+2*t*(1-t)*b+t*t*c
# 每隻眼睛：上眼皮弧、下緣弧、膚色亮面、膚色暗面
EYES=dict(keeper=[((258,404),(291,386),(326,402),(292,424),(150,98,56),(66,40,34)),((388,398),(428,380),(474,400),(428,420),(98,60,38),(44,27,28))],
          ines=[((252,412),(285,392),(322,406),(288,430),(168,104,58),(74,40,32)),((390,402),(428,382),(472,402),(428,424),(120,68,40),(52,28,28))],
          theo=[((286,381),(316,365),(342,381),(315,389),(166,100,64),(104,58,42)),((406,379),(432,362),(476,379),(436,386),(156,92,58),(98,54,38))],
          paul=[((257,418),(287,401),(319,417),(286,427),(190,128,92),(120,68,48)),((390,417),(421,397),(462,416),(426,424),(176,116,84),(104,56,42))])
# 背景要差多少才算人。原圖邊緣雜點多的調高，影子才不會跟著一圈黑點。
EDGE=dict(paul=6.0)
def cut(a,edge=3.2):
    f=a.astype('f4');b=cv2.GaussianBlur(f,(0,0),2.2);bg=np.median(f[:60,:200].reshape(-1,3),0);m=(np.abs(b-bg).max(-1)<edge).astype('uint8');k,L,_,_=cv2.connectedComponentsWithStats(m,connectivity=4)
    e=(set(np.unique(L[0]))|set(np.unique(L[:700,0]))|set(np.unique(L[:600,-1])))-{0};fg=(~(np.isin(L,list(e))&(m>0))).astype('uint8');k,L,S,_=cv2.connectedComponentsWithStats(fg);fg=(L==1+S[1:,4].argmax()).astype('uint8')
    fg=cv2.morphologyEx(fg,cv2.MORPH_OPEN,np.ones((3,3),'uint8'));fg=cv2.erode(fg,np.ones((3,3),'uint8'));return np.clip(cv2.GaussianBlur(fg.astype('f4'),(0,0),1.1),0,1)
def shut(a,eyes):
    o=a.copy();S=8;q=lambda P:np.round(np.array(P)*S).astype('int32')
    for l,u,r,d,c1,c2 in eyes:
        k=min((d[1]-u[1])/38,1) # 眼睛比較扁的，影子和亮面跟著縮，才不會蓋到睫毛
        top=bez((l,(u[0],2*u[1]-(l[1]+r[1])/2),r));low=bez((l,(d[0],2*d[1]-(l[1]+r[1])/2-6),r));poly=np.vstack([top,low[::-1]]);cv2.fillPoly(o,[q(poly)],c1,cv2.LINE_AA,3)
        fold=np.vstack([top,bez((l,(u[0],2*u[1]-(l[1]+r[1])/2+16*k),r))[::-1]]);cv2.fillPoly(o,[q(fold)],c2,cv2.LINE_AA,3) # 眼窩的影子
        lash=np.vstack([low,(low+np.array([[0,-1.5-5.0*np.sin(np.pi*min(i/23*1.15,1))] for i in range(24)]))[::-1]]);cv2.fillPoly(o,[q(lash)],(16,11,18),cv2.LINE_AA,3)
        cv2.fillPoly(o,[q(np.vstack([bez(((l[0]+14,(l[1]+d[1])/2),(u[0]-4,u[1]+9*k),(r[0]-22,(r[1]+d[1])/2-3))),bez(((r[0]-22,(r[1]+d[1])/2-3),(u[0]-4,u[1]+22*k),(l[0]+14,(l[1]+d[1])/2)))])-[0,14*(1-k)])],tuple(min(int(v*1.32),255) for v in c1),cv2.LINE_AA,3)
        for i in(4,8,20,22): cv2.line(o,tuple(q(low[i])),tuple(q(low[i]+np.array([(i-12)*.25,5]))),(16,11,18),2,cv2.LINE_AA,3)
    return o
def engrave(a,al,w=300):
    h=round(w*a.shape[0]/a.shape[1]);S=4;g=cv2.cvtColor(a,cv2.COLOR_RGB2GRAY).astype('f4')/255;g=cv2.resize(g,(w*S,h*S),interpolation=cv2.INTER_AREA);A=cv2.resize(al,(w*S,h*S));s=cv2.GaussianBlur(g,(0,0),5);t=np.clip(cv2.GaussianBlur(g,(0,0),1.5)*1.45,0,1)**.8;y,x=np.mgrid[0:h*S,0:w*S].astype('f4');P=5.2*S/2
    u=y+s*26+np.sin(x/(60*S))*14;l=(.5+.5*np.sin(u*2*np.pi/P))<np.clip((1-t)*1.02-.04,0,1);v=x+y*.6+s*20;l|=(.5+.5*np.sin(v*2*np.pi/P))<np.clip((1-t)*1.4-.62,0,1);l|=t<.16;ink=(l&(A>.5)).astype('f4');k=cv2.resize(ink,(w,h),interpolation=cv2.INTER_AREA);return np.dstack([np.zeros((h,w,3),'uint8')+np.uint8([58,34,46]),(np.clip(k*1.1,0,1)*255).astype('uint8')])
for n in EYES:
    a=np.asarray(Image.open(f'{SRC}/{n}.jpg').convert('RGB'));al=cut(a,EDGE.get(n,3.2));A=(al*255).astype('uint8');Image.fromarray(np.dstack([a,A])).save(f'{OUT}/{n}.png');Image.fromarray(np.dstack([shut(a,EYES[n]),A])).save(f'{OUT}/{n}_shut.png');Image.fromarray(engrave(a,al)).save(f'{OUT}/{n}_print.png')
