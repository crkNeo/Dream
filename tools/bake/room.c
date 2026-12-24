// 室內打光：沿用 rt.c 的零件，每盞燈算軟陰影
#include "rt.c"
typedef struct{float p[3],c[3],r,power,dir[3],spot;}Lamp;
static float block(const Prim*P,int n,V o,V l){V d=sub(l,o);float L=sqrtf(dot(d,d));d=mul(d,1/L);for(int k=0;k<n;k++){float t;V nn;if(P[k].emis<.3f&&hit(P+k,o,d,L-.5f,&t,&nn))return 0;}return 1;}
static void one(const Prim*P,int n,const Lamp*Ls,int m,V p,V N,int rays,int seed,float*o,float*spec,V eye,float rough,int flat){
 for(int q=0;q<m;q++){const Lamp*L=Ls+q;V lp=v3(L->p[0],L->p[1],L->p[2]);V d=sub(lp,p);float D=sqrtf(dot(d,d));V u=mul(d,1/D);float nl=flat?.8f:dot(N,u);if(nl<=0)continue;float f=L->power/(1+D*D/(2600.f));f*=cl(1.25f-D/L->r,0,1);if(f<=.002f)continue;
  if(L->spot>0){float s=-dot(u,v3(L->dir[0],L->dir[1],L->dir[2]));f*=sst(-.1f,L->spot,s);if(f<=.002f)continue;}
  float vis=0;for(int r=0;r<rays;r++){V j=v3(lp.x+(h1(seed,r,q)-.5f)*11,lp.y+(h1(seed,r,q+50)-.5f)*11,lp.z+(h1(seed,r,q+90)-.5f)*7);vis+=block(P,n,add(p,mul(N,.7f)),j);}vis/=rays;
  for(int c=0;c<3;c++)o[c]+=L->c[c]*f*nl*vis;V h=norm(add(u,eye));float s=powf(fmaxf(dot(N,h),0),4+70*(1-rough)*(1-rough))*(1-rough)*(1-rough)*1.4f;for(int c=0;c<3;c++)spec[c]+=L->c[c]*f*vis*s;}}
void light(const Prim*P,int n,const Lamp*L,int m,int W,int H,float ox,float oy,int rays,const float*g,float*out){V eye=norm(v3(1,1,1));
 #pragma omp parallel for schedule(dynamic,2)
 for(int j=0;j<H;j++)for(int i=0;i<W;i++){const float*q=g+(j*W+i)*13;float*o=out+(j*W+i)*6;for(int c=0;c<6;c++)o[c]=0;if(q[3]<.5f)continue;float sx=i+.5f-ox,sy=j+.5f-oy+q[7];one(P,n,L,m,v3(sy+sx*.5f,sy-sx*.5f,q[7]),v3(q[4],q[5],q[6]),rays,j*W+i,o,o+3,eye,q[10],0);}}
void field(const Prim*P,int n,const Lamp*L,int m,int W,int H,float step,float z,float*out){ // 地面每格的亮度，給角色染色
 #pragma omp parallel for
 for(int j=0;j<H;j++)for(int i=0;i<W;i++){float*o=out+(j*W+i)*3,s[3]={0,0,0};o[0]=o[1]=o[2]=0;one(P,n,L,m,v3((i+.5f)*step,(j+.5f)*step,z),v3(0,0,1),10,j*W+i,o,s,v3(0,0,1),1,1);}}
int lsize(){return sizeof(Lamp);}
