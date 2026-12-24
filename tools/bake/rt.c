// 小型光線追蹤器：把立體零件算成像素圖（顏色、法線、高度、遮蔽、粗糙度…）
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <omp.h>
typedef struct{int type,np,mat,grp;float pl[12][4];float a[3],b[3],ra,rb;float col[3],col2[3];float rough,metal,emis,sway,seed,weight;float c[3],br;}Prim;
typedef struct{float x,y,z;}V;
static inline V v3(float x,float y,float z){V v={x,y,z};return v;}
static inline V add(V a,V b){return v3(a.x+b.x,a.y+b.y,a.z+b.z);}
static inline V sub(V a,V b){return v3(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline V mul(V a,float k){return v3(a.x*k,a.y*k,a.z*k);}
static inline float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline V norm(V a){float l=sqrtf(dot(a,a));return l>1e-9f?mul(a,1/l):v3(0,0,1);}
static inline float cl(float v,float a,float b){return v<a?a:v>b?b:v;}
static inline float mixf(float a,float b,float t){return a+(b-a)*t;}
static inline float sst(float a,float b,float x){float t=cl((x-a)/(b-a),0,1);return t*t*(3-2*t);}
static inline float h1(int x,int y,int z){unsigned h=(unsigned)x*374761393u+(unsigned)y*668265263u+(unsigned)z*2147483647u;h=(h^(h>>13))*1274126177u;h^=h>>16;return (h&0xffffff)/16777216.f;}
static float vn(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);float f=x-i,g=y-j,h=z-k;f=f*f*(3-2*f);g=g*g*(3-2*g);h=h*h*(3-2*h);float r=0;for(int a=0;a<2;a++)for(int b=0;b<2;b++)for(int c=0;c<2;c++)r+=h1(i+a,j+b,k+c)*(a?f:1-f)*(b?g:1-g)*(c?h:1-h);return r;}
static float fbm(float x,float y,float z){return vn(x,y,z)*.5f+vn(x*2.1f+7,y*2.1f,z*2.1f)*.3f+vn(x*4.3f,y*4.3f+3,z*4.3f)*.2f;}
static int hit(const Prim*p,V o,V d,float tmax,float*t,V*n){
 V oc=sub(v3(p->c[0],p->c[1],p->c[2]),o);float b=dot(oc,d),q=dot(oc,oc)-b*b;if(q>p->br*p->br)return 0;if(b+p->br<0||b-p->br>tmax)return 0;
 if(p->type==0){float t0=-1e9,t1=1e9;int k=-1;for(int i=0;i<p->np;i++){V m=v3(p->pl[i][0],p->pl[i][1],p->pl[i][2]);float dn=dot(m,d),di=p->pl[i][3]-dot(m,o);if(fabsf(dn)<1e-8f){if(di<0)return 0;continue;}float s=di/dn;if(dn<0){if(s>t0){t0=s;k=i;}}else if(s<t1)t1=s;if(t0>t1)return 0;}
  if(k<0||t0<1e-3f||t0>tmax)return 0;*t=t0;*n=v3(p->pl[k][0],p->pl[k][1],p->pl[k][2]);return 1;}
 if(p->type==1){V r=v3(1/p->b[0],1/p->b[1],1/p->b[2]);V O=v3(-oc.x*r.x,-oc.y*r.y,-oc.z*r.z),D=v3(d.x*r.x,d.y*r.y,d.z*r.z);float A=dot(D,D),B=dot(O,D),C=dot(O,O)-1,h=B*B-A*C;if(h<0)return 0;h=sqrtf(h);float s=(-B-h)/A;if(s<1e-3f||s>tmax)return 0;*t=s;V P=add(O,mul(D,s));*n=norm(v3(P.x*r.x,P.y*r.y,P.z*r.z));return 1;}
 // 圓柱／圓錐，兩端平
 V pa=v3(p->a[0],p->a[1],p->a[2]),pb=v3(p->b[0],p->b[1],p->b[2]);float ra=p->ra,rb=p->rb;V ba=sub(pb,pa),oa=sub(o,pa),ob=sub(o,pb);float m0=dot(ba,ba),m1=dot(oa,ba),m2=dot(d,ba),m3=dot(d,oa),m5=dot(oa,oa),m9=dot(ob,ba);
 if(m1<0){V q=sub(mul(oa,m2),mul(d,m1));if(m2!=0&&dot(q,q)<ra*ra*m2*m2){float s=-m1/m2;if(s>1e-3f&&s<tmax){*t=s;*n=mul(ba,-1/sqrtf(m0));return 1;}}}
 else if(m9>0){float s=-m9/m2;V q=add(ob,mul(d,s));if(dot(q,q)<rb*rb&&s>1e-3f&&s<tmax){*t=s;*n=mul(ba,1/sqrtf(m0));return 1;}}
 float rr=ra-rb,hy=m0+rr*rr,k2=m0*m0-m2*m2*hy,k1=m0*m0*m3-m1*m2*hy+m0*ra*(rr*m2),k0=m0*m0*m5-m1*m1*hy+m0*ra*(rr*m1*2-m0*ra),h=k1*k1-k2*k0;if(h<0||fabsf(k2)<1e-9f)return 0;
 float s=(-k1-sqrtf(h))/k2,y=m1+s*m2;if(y<0||y>m0||s<1e-3f||s>tmax)return 0;*t=s;*n=norm(sub(mul(add(mul(add(oa,mul(d,s)),m0),mul(ba,rr*ra)),m0),mul(ba,hy*y)));return 1;}
// --- 材質：回傳凹凸高度；col 不為空時順便算顏色
enum{PLAIN,SIDING,BRICK,SHINGLE,PLANK,METAL,GLASS,WINDOW,BARK,LEAF,STONE,PAINT,RUBBER,STUCCO,GLOW,CORRUG,SOIL,ROCKW,ASPHALT,CONC,SAND,DIRT};
// 每 256 重複的雜訊，鋪地才接得起來
static float pn(float x,float y,float s,int k){x/=s;y/=s;int per=(int)roundf(256/s);int i=floorf(x),j=floorf(y);float f=x-i,g=y-j;f=f*f*(3-2*f);g=g*g*(3-2*g);float r=0;for(int a=0;a<2;a++)for(int b=0;b<2;b++){int X=((i+a)%per+per)%per,Y=((j+b)%per+per)%per;r+=h1(X,Y,k+per*7)*(a?f:1-f)*(b?g:1-g);}return r;}
static float pf(float x,float y,float s,int k){return pn(x,y,s,k)*.5f+pn(x,y,s/2,k+1)*.3f+pn(x,y,s/4,k+2)*.2f;}
static float tex(const Prim*P,V p,V n,float*c,float*rough){
 if(P->col2[0]>0){p.x+=P->seed*9.7f-P->c[0];p.y+=P->seed*5.3f-P->c[1];p.z+=20;}
 int wx=fabsf(n.x)>fabsf(n.y);float u=wx?p.y:p.x,v=p.z,s=P->seed;float hv=0;
 if(fabsf(n.z)>.97f){u=p.x;v=p.y;}
 #define TINT(k) if(c){float K=(k);c[0]*=K;c[1]*=K;c[2]*=K;}
 #define MIXC(r,g,b,a) if(c){float A=cl(a,0,1);c[0]=mixf(c[0],r,A);c[1]=mixf(c[1],g,A);c[2]=mixf(c[2],b,A);}
 switch(P->mat){
 case PLAIN:TINT(.93f+.14f*fbm(p.x*.22f+s,p.y*.22f,p.z*.22f));break;
 case SIDING:{float r=floorf(v/6),f=v/6-r;hv=(1-f)*1.5f;float j=floorf(u/34+h1(r,(int)s,3));TINT(.9f+.2f*h1(r,j,(int)s));TINT(f<.17f?.62f:1);
   float wear=fbm(u*.12f+s,v*.09f,s);if(wear>.62f){MIXC(.42f,.38f,.4f,(wear-.62f)*3.2f);}
   float str=vn(u*.6f,s,1)*sst(60,8,v);TINT(1-.26f*str);TINT(mixf(.72f,1,sst(5,24,v+fbm(u*.1f,s,0)*14)));if(c&&fabsf(u/34+h1(r,(int)s,3)-roundf(u/34+h1(r,(int)s,3)))<.014f)TINT(.7f);break;}
 case BRICK:{float r=floorf(v/4),U=u/8+fmodf(fabsf(r),2)*.5f,b=floorf(U),fu=(U-b)*8,fv=v-r*4;int m=fu<1||fv<1;hv=m?0:.9f+h1(b,r,(int)s)*.5f;float q=h1(b,r,(int)s+5);if(c){if(m){c[0]=mixf(c[0],.36f,.7f);c[1]=mixf(c[1],.34f,.7f);c[2]=mixf(c[2],.38f,.7f);TINT(.8f);}else{TINT(.74f+.5f*q);if(q>.86f)MIXC(.27f,.19f,.25f,.6f);if(q<.07f)MIXC(.62f,.52f,.46f,.6f);}}
   TINT(mixf(.66f,1,sst(3,22,v+fbm(u*.1f,s,0)*12)));float w=fbm(u*.07f,v*.07f,s);if(w>.6f)MIXC(.3f,.38f,.3f,(w-.6f)*2.2f*sst(46,6,v));break;}
 case SHINGLE:{float sn=sqrtf(fmaxf(1-n.z*n.z,.01f)),q=p.z/sn;float r=floorf(q/6),U=u/7+fmodf(fabsf(r),2)*.5f,b=floorf(U),fu=(U-b)*7,fv=q-r*6;float k=h1(b,r,(int)s);hv=(1-fv/6)*1.7f+k*.6f;if(fu<.9f)hv-=.9f;TINT(.7f+.55f*k);TINT(fv<1.1f?.55f:fv>4.9f?1.16f:1);TINT(fu<.9f?.7f:1);
   float ms=fbm(p.x*.05f+s,p.y*.05f,p.z*.05f);if(ms>.56f)MIXC(.3f,.42f,.26f,(ms-.56f)*4*(.4f+k));if(k>.965f){TINT(.35f);}if(rough)*rough=mixf(*rough,.95f,cl((ms-.5f)*6,0,1));break;}
 case PLANK:{float w=P->ra>0?P->ra:5,b=floorf(u/w),f=u/w-b;hv=f<.16f?0:.8f;TINT(.78f+.4f*h1(b,(int)s,7));TINT(f<.16f?.5f:1);TINT(.86f+.26f*vn(u*1.3f,v*.13f,s));break;}
 case METAL:{float w=fbm(p.x*.16f+s,p.y*.16f,p.z*.16f);TINT(.86f+.26f*w);if(w>.6f){MIXC(.42f,.24f,.16f,(w-.6f)*4);if(rough)*rough=mixf(*rough,.95f,cl((w-.6f)*5,0,1));}break;}
 case PAINT:TINT(.97f+.06f*vn(p.x*.1f,p.y*.1f,p.z*.1f));if(p.z<9)MIXC(.27f,.25f,.27f,(9-p.z)*.07f+fbm(u*.3f,v*.3f,s)*.2f);break;
 case RUBBER:TINT(.9f+.2f*vn(p.x*.8f,p.y*.8f,p.z*.8f));break;
 case BARK:{float a=atan2f(n.y,n.x)*3;hv=vn(a*1.6f+s,p.z*.13f,s)*2.6f;TINT(.6f+.7f*vn(a*1.6f+s,p.z*.13f,s));float ms=fbm(p.x*.2f,p.y*.2f,p.z*.08f+s);if(ms>.55f&&n.x<.3f)MIXC(.27f,.4f,.25f,(ms-.55f)*4);break;}
 case LEAF:TINT(.8f+.45f*h1((int)(P->c[0]*3),(int)(P->c[1]*3),(int)(P->c[2]*3)));break;
 case STONE:{float w=fbm(p.x*.3f+s,p.y*.3f,p.z*.3f);hv=w*1.2f;TINT(.78f+.42f*w);if(h1((int)floorf(p.x*2),(int)floorf(p.y*2),(int)floorf(p.z*2))>.93f)TINT(.8f);TINT(mixf(.74f,1,sst(0,12,p.z)));break;}
 case ROCKW:{float w=P->ra>0?P->ra:9,r=floorf(v/(w*.6f)),U=u/w+h1(r,3,(int)s),b=floorf(U),fu=(U-b)*w,fv=v-r*w*.6f;int m=fu<1.1f||fv<1.1f;hv=m?0:1+h1(b,r,(int)s);TINT(m?.55f:.72f+.5f*h1(b,r,(int)s+2));TINT(.85f+.3f*fbm(p.x*.4f,p.y*.4f,p.z*.4f));break;}
 case STUCCO:{float w=fbm(u*.05f+s,v*.06f,s);hv=vn(u*.8f,v*.8f,s)*.7f;TINT(.9f+.14f*vn(u*.8f,v*.8f,s));if(w>.6f){float r=floorf(v/4),U=u/8+fmodf(fabsf(r),2)*.5f,b=floorf(U);int m=(U-b)*8<1||v-r*4<1;hv=m?-2:-1;if(c){float k=.7f+.5f*h1(b,r,4);if(m){c[0]=.26f;c[1]=.24f;c[2]=.28f;}else{c[0]=.5f*k;c[1]=.29f*k;c[2]=.27f*k;}}}else if(w>.585f){TINT(.7f);}
   float str=vn(u*.5f,s,1)*sst(64,10,v);TINT(1-.3f*str);TINT(mixf(.66f,1,sst(3,24,v+fbm(u*.1f,s,0)*14)));break;}
 case CORRUG:{hv=sinf(v*1.57f)*1.0f;TINT(.86f+.14f*sinf(v*1.57f));TINT(.9f+.2f*fbm(p.x*.2f,p.y*.2f,p.z*.2f+s));break;}
 case ASPHALT:{float a=pf(p.x,p.y,32,1),g=pn(p.x,p.y,1.0f,9),q=pn(p.x,p.y,2.0f,11);hv=g*.55f+a*.5f;TINT(.74f+.42f*a);TINT(.86f+.28f*g);if(q>.86f)MIXC(.42f,.42f,.48f,.4f);
   float cr=fabsf(pf(p.x,p.y,64,21)-.5f),wd=.0034f*sst(.5f,.75f,pn(p.x,p.y,64,33));if(cr<wd){hv-=1.6f;TINT(.4f);}else if(cr<wd*2.f)TINT(.88f);
   float pt=pn(floorf(p.x/64)*64,floorf(p.y/32)*32,32,40);if(pt>.88f){float ex=fmodf(p.x+512,64),ey=fmodf(p.y+512,32);if(ex>5&&ex<58&&ey>4&&ey<27){TINT(.7f);hv+=.4f;}else if(ex>3.8f&&ex<59.2f&&ey>2.8f&&ey<28.2f){TINT(.5f);}}
   if(rough)*rough=cl(.82f-.5f*sst(.5f,.75f,pf(p.x,p.y,64,60)),.2f,1);break;}
 case CONC:{float a=pf(p.x,p.y,32,5),g=pn(p.x,p.y,1.0f,19);hv=g*.35f+a*.6f;TINT(.78f+.34f*a);TINT(.93f+.14f*g);float ex=fmodf(p.x+512,64),ey=fmodf(p.y+512,64);if(ex<1.3f||ey<1.3f){hv-=1.6f;TINT(.5f);}else if(ex<2.4f||ey<2.4f)TINT(1.12f);
   float o=pf(p.x,p.y,43,70);if(o>.62f){TINT(1-cl((o-.62f)*3.4f,0,.5f));if(rough)*rough=mixf(*rough,.22f,cl((o-.62f)*6,0,1));}float cr=fabsf(pf(p.x,p.y,64,81)-.5f);if(cr<.004f&&pn(p.x,p.y,64,83)>.55f){hv-=1.4f;TINT(.55f);}break;}
 case SAND:{float a=pf(p.x,p.y,43,15),q=sinf((p.x+p.y*.5f)*.7854f+pn(p.x,p.y,32,3)*7);hv=q*.55f+a*1.6f+pn(p.x,p.y,1.0f,19)*.4f;TINT(.76f+.36f*a);TINT(.95f+.07f*q);TINT(.92f+.16f*pn(p.x,p.y,1.0f,19));break;}
 case DIRT:{float a=pf(p.x,p.y,21,25);hv=a*2.4f+pn(p.x,p.y,2.0f,19);TINT(.6f+.7f*a);if(pn(p.x,p.y,4,29)>.84f){MIXC(.45f,.44f,.5f,.6f);hv+=1;}break;}
 case SOIL:{float w=fbm(p.x*.13f+s,p.y*.13f,p.z*.16f);hv=w*5;TINT(.55f+.9f*w);float q=vn(p.x*.33f+9,p.y*.33f,p.z*.4f+s);if(q>.7f){hv+=2;MIXC(.44f,.42f,.48f,.7f);}break;}
 }
 return hv;}
static V bump(const Prim*P,V p,V n,float k){float e=.45f;V a=fabsf(n.z)<.9f?norm(v3(-n.y,n.x,0)):v3(1,0,0);V b=v3(n.y*a.z-n.z*a.y,n.z*a.x-n.x*a.z,n.x*a.y-n.y*a.x);
 float da=tex(P,add(p,mul(a,e)),n,0,0)-tex(P,add(p,mul(a,-e)),n,0,0),db=tex(P,add(p,mul(b,e)),n,0,0)-tex(P,add(p,mul(b,-e)),n,0,0);da=cl(da/(2*e),-1.6f,1.6f);db=cl(db/(2*e),-1.6f,1.6f);return norm(sub(n,add(mul(a,da*k),mul(b,db*k))));}
// out: 每像素 13 個 float：rgb a nx ny nz z ao emis rough metal sway ; ids: 群組
void render(const Prim*P,int n,int W,int H,float ox,float oy,int ss,int aorays,float aolen,float bk,int ground,float*out,int*ids){
 V d=norm(v3(-1,-1,-1));int TW=(W+7)/8,TH=(H+7)/8;int**bin=calloc(TW*TH,sizeof(int*)),*cnt=calloc(TW*TH,sizeof(int));
 for(int pass=0;pass<2;pass++){if(pass)for(int i=0;i<TW*TH;i++){bin[i]=malloc(sizeof(int)*(cnt[i]+1));cnt[i]=0;}
  for(int i=0;i<n;i++){float sx=P[i].c[0]-P[i].c[1]+ox,sy=(P[i].c[0]+P[i].c[1])*.5f-P[i].c[2]+oy,rx=P[i].br*1.42f,ry=P[i].br*1.23f;int x0=floorf((sx-rx)/8),x1=floorf((sx+rx)/8),y0=floorf((sy-ry)/8),y1=floorf((sy+ry)/8);for(int y=y0<0?0:y0;y<=y1&&y<TH;y++)for(int x=x0<0?0:x0;x<=x1&&x<TW;x++){if(pass)bin[y*TW+x][cnt[y*TW+x]]=i;cnt[y*TW+x]++;}}}
 #pragma omp parallel for schedule(dynamic,2)
 for(int j=0;j<H;j++)for(int i=0;i<W;i++){float*o=out+(j*W+i)*13;memset(o,0,52);ids[j*W+i]=-1;int*L=bin[(j/8)*TW+i/8],m=cnt[(j/8)*TW+i/8];if(!m)continue;
  int SS=ss*ss;struct{int k;V p,n;}S[64];int cov=0;
  for(int a=0;a<SS;a++){float sx=i+((a%ss)+.5f)/ss-ox,sy=j+((a/ss)+.5f)/ss-oy;V org=v3(sy+sx*.5f+500,sy-sx*.5f+500,500);float best=1e9;S[a].k=-1;for(int q=0;q<m;q++){float t;V nn;if(hit(P+L[q],org,d,best,&t,&nn)){best=t;S[a].k=L[q];S[a].n=nn;}}if(S[a].k>=0){S[a].p=add(org,mul(d,best));if(S[a].p.z<-.01f&&ground)S[a].k=-1;else cov++;}}
  if(!cov)continue;int bg=-1;float bw=0;for(int a=0;a<SS;a++)if(S[a].k>=0){float w=0;int g=P[S[a].k].grp;for(int b=0;b<SS;b++)if(S[b].k>=0&&P[S[b].k].grp==g)w+=P[S[b].k].weight;if(w>bw){bw=w;bg=g;}}
  if(cov*1.f/SS<.45f&&bw/SS<.45f)continue;
  float c[3]={0,0,0},ro=0,me=0,em=0,sw=0,z=0,cnt2=0;V N=v3(0,0,0),pm=v3(0,0,0);for(int a=0;a<SS;a++){int k=S[a].k;if(k<0||P[k].grp!=bg)continue;const Prim*q=P+k;float cc[3]={q->col[0],q->col[1],q->col[2]},r=q->rough;tex(q,S[a].p,S[a].n,cc,&r);V nn=bk>0?bump(q,S[a].p,S[a].n,bk):S[a].n;if(q->mat==LEAF){V cn=norm(v3(q->a[0],q->a[1],q->a[2]));nn=norm(add(mul(cn,.72f),mul(nn,.45f)));}
   for(int x=0;x<3;x++)c[x]+=cc[x];ro+=r;me+=q->metal;em+=q->emis;sw+=q->sway;z+=S[a].p.z;N=add(N,nn);pm=add(pm,S[a].p);cnt2++;}
  float iv=1/cnt2;for(int x=0;x<3;x++)o[x]=cl(c[x]*iv,0,1);o[3]=1;N=norm(N);o[4]=N.x;o[5]=N.y;o[6]=N.z;o[7]=z*iv;o[9]=em*iv;o[10]=ro*iv;o[11]=me*iv;o[12]=sw*iv;ids[j*W+i]=bg;
  // 遮蔽
  V p=mul(pm,iv);float occ=0;V q=add(p,mul(N,.6f));for(int r=0;r<aorays;r++){float u1=(r+h1(i,j,r))/aorays,u2=fmodf(r*.618034f+h1(i,j,99),1)*6.28318f,s1=sqrtf(u1);V a=fabsf(N.z)<.9f?norm(v3(-N.y,N.x,0)):v3(1,0,0);V b=v3(N.y*a.z-N.z*a.y,N.z*a.x-N.x*a.z,N.x*a.y-N.y*a.x);V w=norm(add(add(mul(a,s1*cosf(u2)),mul(b,s1*sinf(u2))),mul(N,sqrtf(1-u1))));float best=aolen;for(int k=0;k<n;k++){float t;V nn;if(P[k].emis<.5f&&hit(P+k,q,w,best,&t,&nn))best=t;}if(ground&&w.z<0){float t=-q.z/w.z;if(t<best)best=t;}occ+=1-best/aolen;}
  o[8]=aorays?1-occ/aorays:1;}
 for(int i=0;i<TW*TH;i++)free(bin[i]);free(bin);free(cnt);}
// 從正上方看：每格的頂高與底高，做影子用
void heights(const Prim*P,int n,int W,int H,float x0,float y0,float step,float*top,float*bot){
 #pragma omp parallel for
 for(int j=0;j<H;j++)for(int i=0;i<W;i++){float T=0,B=0;int c=0;float bb=1e9;for(int a=0;a<4;a++){V o=v3(x0+(i+.25f+.5f*(a&1))*step,y0+(j+.25f+.5f*(a>>1))*step,600);float t;V nn,d=v3(0,0,-1);float best=1e9;for(int k=0;k<n;k++)if(P[k].emis<.5f&&hit(P+k,o,d,best,&t,&nn))best=t;if(best<1e8){c++;if(600-best>T)T=600-best;}
   V u=v3(o.x,o.y,-1);float b2=1e9;d=v3(0,0,1);for(int k=0;k<n;k++)if(P[k].emis<.5f&&hit(P+k,u,d,b2,&t,&nn))b2=t;if(b2<1e8&&b2-1<bb)bb=b2-1;}
  B=bb<1e8?bb:0;if(c<2)T=0,B=0;top[j*W+i]=T;bot[j*W+i]=B<4?0:B;}}
int psize(){return sizeof(Prim);}
