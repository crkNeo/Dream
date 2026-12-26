"""立繪：把生成的原圖去背、做閉眼版、做當票上的雕版版。用法：python3 portraits.py 原圖資料夾 輸出資料夾 [只做哪幾位]"""
import sys,cv2,numpy as np
from PIL import Image
def bez(P,n=24): t=np.linspace(0,1,n)[:,None];a,b,c=map(np.array,P);return (1-t)**2*a+2*t*(1-t)*b+t*t*c
# 每隻眼睛：上眼皮弧、下緣弧、膚色亮面、膚色暗面
EYES=dict(keeper=[((258,404),(291,386),(326,402),(292,424),(150,98,56),(66,40,34)),((388,398),(428,380),(474,400),(428,420),(98,60,38),(44,27,28))],
          ines=[((252,412),(285,392),(322,406),(288,430),(168,104,58),(74,40,32)),((390,402),(428,382),(472,402),(428,424),(120,68,40),(52,28,28))],
          theo=[((286,381),(316,365),(342,381),(315,389),(166,100,64),(104,58,42)),((406,379),(432,362),(476,379),(436,386),(156,92,58),(98,54,38))],
          paul=[((257,418),(287,401),(319,417),(286,427),(190,128,92),(120,68,48)),((390,417),(421,397),(462,416),(426,424),(176,116,84),(104,56,42))],
          walt=[((290,415),(316,398),(344,415),(316,426),(214,146,102),(168,94,70)),((409,411),(438,395),(482,415),(438,424),(226,158,110),(168,94,70))],
          grace=[((306,315),(328,304),(350,324),(331,328),(230,172,122),(190,122,82)),((402,324),(427,302),(460,318),(428,326),(226,166,116),(186,118,78))],
          mara=[((311,317),(333,301),(360,322),(338,328),(178,114,74),(120,72,50)),((408,321),(434,299),(463,317),(437,327),(172,108,70),(112,66,46))],
          oscar=[((277,348),(300,330),(332,352),(304,361),(222,150,98),(168,92,62)),((400,352),(430,330),(466,350),(434,359),(216,142,94),(162,88,60))],
          lena=[((298,386),(322,372),(347,394),(324,400),(232,178,138),(188,126,96)),((403,391),(430,366),(468,386),(432,394),(228,168,128),(182,118,90))],
          former=[((288,332),(314,319),(337,334),(318,345),(168,108,74),(98,64,48)),((394,328),(421,318),(450,332),(422,339),(158,100,68),(90,58,44))],
          brother=[((260,411),(290,392),(324,408),(292,421),(206,130,76),(118,64,42)),((389,407),(424,386),(458,406),(427,414),(176,100,60),(92,50,36))],
          brother_tears=[((260,409),(291,390),(324,407),(294,419),(206,130,76),(118,64,42)),((389,407),(426,386),(459,405),(430,413),(176,100,60),(92,50,36))])
# 「他記得你」只有臉變，眼睛的位置一樣；含著淚，下緣低一點才蓋得住（左眼、右眼各低幾點）。
for n,low in dict(ines=(6,8),paul=(8,14),theo=(8,10),grace=(12,11),walt=(6,13),mara=(6,8),oscar=(8,8),lena=(9,12)).items():
    EYES[n+'_knows']=[(l,u,r,(d[0],d[1]+k),c1,c2) for (l,u,r,d,c1,c2),k in zip(EYES[n],low)]
EYES['ines_knows']=[(l,u,r,d,(142,80,42),(84,44,28)) if i==0 else (l,u,r,d,(96,52,32),(50,28,24)) for i,(l,u,r,d,_,_) in enumerate(EYES['ines_knows'])]
# 背景要差多少才算人。原圖邊緣雜點多的調高，影子才不會跟著一圈黑點。
EDGE=dict(paul=6.0,walt=6.0,former=6.0)
# 手機螢幕旁邊的光暈不算人：這幾塊（左、上、右、下）門檻另外調高。
GLOW=dict(brother=[(40,660,252,786,34.0),(40,786,98,850,16.0)]);GLOW['brother_tears']=GLOW['brother']
def cut(a,edge=3.2,glow=()):
    edge=np.full(a.shape[:2],edge,'f4')
    for x0,y0,x1,y1,e in glow: edge[y0:y1,x0:x1]=e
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
if __name__=='__main__': # portraits_draft.py 也用這裡的 engrave
    SRC,OUT=sys.argv[1],sys.argv[2]
    for n in sys.argv[3:] or EYES:
        a=np.asarray(Image.open(f'{SRC}/{n}.jpg').convert('RGB'));al=cut(a,EDGE.get(n.split('_')[0],3.2),GLOW.get(n,()));A=(al*255).astype('uint8');Image.fromarray(np.dstack([a,A])).save(f'{OUT}/{n}.png');Image.fromarray(np.dstack([shut(a,EYES[n]),A])).save(f'{OUT}/{n}_shut.png')
        if '_' not in n: Image.fromarray(engrave(a,al)).save(f'{OUT}/{n}_print.png') # 第二種表情不印當票
