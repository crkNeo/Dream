"""把一張地圖的立體物件和地面烤成圖集。

用法：bake_scene.py [chased 或 hospital、doors、notes、office]。chased 要先跑 ground.py；其他地圖的房子、物件、地面
寫在同名的 .py，沒列到的物件沿用街區。輸出 albedo／normal／data／extra／blocks 與 ground_*、cliff_*。"""
import sys,json,os,re,time,importlib,native,numpy as np
from models import *
import ground as G
from PIL import Image
NAME=sys.argv[1] if len(sys.argv)>1 else 'chased';OUT=str(native.ART/NAME)+'/'
PLACE=importlib.import_module(NAME) if NAME!='chased' else None;OWN=PLACE.parts() if PLACE else {}
SAND=('slide','swing','horse') # 只放在沙地上，其他地圖沒有沙地
CAR_COLORS=('a84e64','4f7fa6','b8b4bc','5f8c74')
def rects(cells):
    L=set(cells);R=[]
    while L:
        x,y=min(L,key=lambda c:(c[1],c[0]));x1=x
        while(x1+1,y) in L:x1+=1
        y1=y
        while all((i,y1+1) in L for i in range(x,x1+1)):y1+=1
        for i in range(x,x1+1):
            for j in range(y,y1+1):L.discard((i,j))
        R.append((x,y,x1-x+1,y1-y+1))
    return R
def sizes():
    """地塊檔裡用到哪幾種大小的房子，直接從 data/dreams/ 讀。"""
    S=set()
    for f in sorted((native.ROOT/'data/dreams'/NAME).glob('*.tres')):
        m=re.search(r'^layout = "([^"]*)"',f.read_text(encoding='utf-8'),re.M)
        if not m: continue
        r=m[1].split('\n')
        for x,y,w,h in rects([(x,y) for y,row in enumerate(r) for x,s in enumerate(row) if s=='#']): S|={(w,h),(h,w)}
    return sorted(S)
def layers(o):
    a=o[...,3]>.5;u=lambda v:np.clip(np.round(v*255),0,255).astype('uint8');k=a[...,None]
    alb=np.dstack([u(o[...,:3]),a.astype('uint8')*255])*np.uint8(1);alb[~a]=0
    n=u(o[...,4:7]*.5+.5)*k;d=np.dstack([np.clip(np.round(o[...,7]),0,255).astype('uint8'),u(o[...,8]),u(o[...,9])])*k;e=u(o[...,10:13])*k
    return alb,n.astype('uint8'),d.astype('uint8'),e.astype('uint8')
def main():
    os.makedirs(OUT,exist_ok=True);items=[];lit={};lamps={};done={};same={};t0=time.time()
    def add(name,m,W,H,ox,oy,strips=None,blk=None):
        """blk: 影子範圍（格，左上角 x0,y0 與寬高）。"""
        if PLACE and name in SAND: return
        m=OWN.get(name,m)
        if PLACE: W,H,ox,oy=PLACE.FRAMES.get(name,(W,H,ox,oy))
        key=(m.arr().tobytes(),W,H,ox,oy)
        if key in done: same[name]=done[key];return # 一模一樣的款式共用同一張圖
        done[key]=name
        o,_=render(m,W,H,ox,oy);L=layers(o);B=None
        if blk:
            x0,y0,bw,bh=blk;t,b=heights(m,bw*8,bh*8,x0*32,y0*32);B=(t,b,round(x0*8),round(y0*8))
        items.append((name,L,ox,oy,strips,B))
    for w,h in sizes():
        for v in range(5):
            m,i=(PLACE or sys.modules['models']).house(w,h,v);X,Y=i['X'],i['Y'];n=f'house_{w}x{h}_{v}';lit[n]=i['lit'];lamps[n]=i['doors']
            add(n,m,X+Y+44,(X+Y)//2+i['top']+24,Y+20,i['top']+4,('house',w,h),(0,0,w,h))
    for v in range(3): add(f'tree_{v}',tree(v),84,116,42,100,None,(-1,-1,2,2))
    for v in range(2): add(f'bush_{v}',bush(v),52,46,26,32,None,(-.5,-.5,1,1))
    for v in range(4): add(f'tuft_{v}',tuft(v),34,30,17,20)
    add('lamp',lamp(),64,100,24,90,None,(-.5,-.5,1,1))
    for i,c in enumerate(CAR_COLORS):
        for ax in(0,1): add(f'car_{ax}_{i}',car(ax,c),116,96,58,62,('car',2,2),(-1,-1,2,2))
    for ax in(0,1):
        for v in(0,1): add(f'fence_{ax}_{v}',fence(ax,v),56,62,28,42,None,(-.5,-.5,1,1))
    for n,f,W,H,ox,oy in(('bins',bins,64,60,32,36),('mailbox',mailbox,44,52,22,42),('bench',bench,64,60,32,40),('booth',booth,68,116,34,96),('door_open',lonedoor,88,108,44,84),('door_shut',door_shut,88,108,44,84),('shard',shard,28,30,14,24),('hydrant',hydrant,40,42,20,32),('sign',sign,44,74,22,64),('barrier',cone_barrier,68,60,30,38),('slide',slide,76,96,36,70),('swing',swing,74,84,37,60),('horse',springhorse,52,50,26,36),('crates',crates,56,64,28,46)):
        add(n,f(),W,H,ox,oy,None,(-.5,-.5,1,1))
    for v in range(3): add(f'island_{v}',island(v),96,190,48,116)
    for n,(f,W,H) in DECALS.items(): add('decal_'+n,f(),W,H,W//2,H//2)
    if PLACE: add('relic',OWN['relic'],72,76,36,50,None,(-.5,-.5,1,1));add('decal_trace',OWN['decal_trace'],40,28,20,14)
    for n,(f,W,H,ox,oy) in getattr(PLACE,'KING',{}).items(): add(n,f(),W,H,ox,oy,None,(-.5,-.5,1,1))
    # 裝箱
    W=2048;x=y=0;rowh=0;pos={}
    for n,L,*_ in sorted(items,key=lambda i:-i[1][0].shape[0]):
        h,w=L[0].shape[:2];w+=3;h+=1
        if x+w>W:x=0;y+=rowh;rowh=0
        pos[n]=(x,y);x+=w;rowh=max(rowh,h)
    HH=y+rowh;print('圖集',W,HH);S=[np.zeros((HH,W,c),'uint8') for c in(4,3,3,3)];E={};Bk={};bx=by=bh_=0;BI=np.zeros((512,512,4),'uint8')
    for n,L,ox,oy,st,B in items:
        X,Y=pos[n];h,w=L[0].shape[:2]
        for s,l in zip(S,L): s[Y:Y+h,X:X+w]=l
        if B:
            t,b,dx,dy=B;hh,ww=t.shape
            if n=='lamp': t=np.where(b>20,0,t)
            if n.startswith('tree'): t=np.where((t<8),0,t)
            if bx+ww>512: bx=0;by+=bh_;bh_=0
            q=np.dstack([np.clip(t,0,255),np.clip(b,0,255),t*0,(t>1)*255]).astype('uint8');q[t<=1]=0;BI[by:by+hh,bx:bx+ww]=q;Bk[n]=[bx,by,ww,hh,dx,dy];bx+=ww;bh_=max(bh_,hh)
        if st is None: E[n]=[[X,Y,w,h,-ox,-oy,0.0,0.0]];continue
        k,cw,ch=st;base=(0,0) if k=='house' else (-1,-1);R=[]
        cols=[(base[0]+i+.5,base[1]+ch) for i in range(cw)]+[(base[0]+cw,base[1]+ch-j-.5) for j in range(ch)]
        for i,(gx,gy) in enumerate(cols):
            sx=(gx-gy)*32;l=int(ox+sx-16) if i else 0;r=int(ox+sx+16) if i<len(cols)-1 else w;R.append([X+l,Y,r-l,h,int(l-ox-sx),int(-oy-(gx+gy)*16),gx,gy])
        E[n]=R
    for n,s in same.items():
        E[n]=E[s]
        if s in Bk: Bk[n]=Bk[s]
    for n,s in zip(('albedo','normal','data','extra'),S): Image.fromarray(s).save(OUT+n+'.png')
    Image.fromarray(BI[:by+bh_]).save(OUT+'blocks.png');print('影子',by+bh_)
    # 地面：2 欄 4 列；高度偏移 128
    g=[np.zeros((1024,1024,3),'uint8') for _ in range(3)]
    for i,k in enumerate(G.KINDS):
        if PLACE and k not in PLACE.GROUND: continue
        o=G.bake(k,PLACE) if PLACE else np.load(f'g_{k}.npy');a,b=i%2*512,i//2*256;u=lambda v:np.clip(np.round(v*255),0,255).astype('uint8')
        g[0][b:b+256,a:a+512]=u(o[...,:3]);g[1][b:b+256,a:a+512]=u(o[...,4:7]*.5+.5);g[2][b:b+256,a:a+512]=np.dstack([np.clip(np.round(128+o[...,7]*8),0,255).astype('uint8'),u(o[...,8]),u(o[...,10])])
    for n,s in zip(('ground_albedo','ground_normal','ground_data'),g): Image.fromarray(s).save(OUT+n+'.png')
    c=[layers(G.cliff(f,PLACE.CLIFF) if PLACE else np.load(f'c_{f}.npy')) for f in(0,1)];Image.fromarray(np.vstack([q[0] for q in c])).save(OUT+'cliff_albedo.png');Image.fromarray(np.vstack([q[1] for q in c])).save(OUT+'cliff_normal.png')
    N=np.random.RandomState(4).rand(256,256,3);Image.fromarray((N*255).astype('uint8')).save(OUT+'noise.png')
    q=lambda d:'{\n'+',\n'.join('"%s": %s'%(k,json.dumps(v)) for k,v in d.items())+'\n}'
    T=['albedo','normal','data','extra','noise','blocks','ground_albedo','ground_normal','ground_data','cliff_albedo','cliff_normal']
    with open(OUT+'atlas.tres','w') as f:
        f.write('[gd_resource type="Resource" script_class="DreamAtlas" load_steps=%d format=3]\n\n[ext_resource type="Script" path="res://scripts/dream/dream_atlas.gd" id="1_atlas"]\n'%(len(T)+2))
        for i,n in enumerate(T): f.write('[ext_resource type="Texture2D" path="res://art/%s/%s.png" id="%d_%s"]\n'%(NAME,n,i+2,n))
        f.write('\n[resource]\nscript = ExtResource("1_atlas")\n'+''.join('%s = ExtResource("%d_%s")\n'%(n,i+2,n) for i,n in enumerate(T))+'parts = %s\nlit = %s\nporch = %s\nblock_parts = %s\n'%(q(E),q(lit),q(lamps),q(Bk)))
    print(len(E),'個物件',round(time.time()-t0,1),'秒')
if __name__=='__main__':main()
