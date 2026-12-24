#include <math.h>
#include <string.h>
#include <omp.h>
typedef struct{int type,grp,op,mat;float a[3],b[3],ra,rb,k,onion,col[3],col2[3];}P;
typedef struct{float x,y,z;}V;
#define NG 40
static V v(float x,float y,float z){V r={x,y,z};return r;}
static V ad(V a,V b){return v(a.x+b.x,a.y+b.y,a.z+b.z);} static V su(V a,V b){return v(a.x-b.x,a.y-b.y,a.z-b.z);} static V mu(V a,float k){return v(a.x*k,a.y*k,a.z*k);}
static float dt(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static float ln(V a){return sqrtf(dt(a,a));} static V nm(V a){return mu(a,1/fmaxf(ln(a),1e-6f));}
static float cl(float x,float a,float b){return x<a?a:x>b?b:x;}
static float prim(const P*p,V q){V a=v(p->a[0],p->a[1],p->a[2]),b=v(p->b[0],p->b[1],p->b[2]);float d;
 if(p->type==0){V ab=su(b,a),pa=su(q,a);float u=cl(dt(pa,ab)/fmaxf(dt(ab,ab),1e-6f),0,1);d=ln(su(pa,mu(ab,u)))-(p->ra+(p->rb-p->ra)*u);}
 else if(p->type==3){V ba=su(b,a),pa=su(q,a);float L2=dt(ba,ba),L=sqrtf(L2),y=dt(pa,ba)/L,x=sqrtf(fmaxf(dt(pa,pa)-y*y,0));float ra=p->ra-.12f,rb=p->rb-.12f;y-=.12f;L-=.24f;float cy=fabsf(y-L*.5f)-L*.5f,cax=x-fminf(x,y<L*.5f?ra:rb);float k1x=rb-ra,u=cl(((x-ra)*k1x+y*L)/(k1x*k1x+L*L),0,1),cbx=x-ra-k1x*u,cby=y-L*u;float sg=(cbx<0&&cy<0)?-1:1,m1=cax*cax+fmaxf(cy,0)*fmaxf(cy,0)*1.f;if(cy<0)m1=cax*cax+cy*cy;d=sg*sqrtf(fminf(m1,cbx*cbx+cby*cby))-.12f;}
 else if(p->type==1){V w=su(q,a);V s=v(w.x/b.x,w.y/b.y,w.z/b.z);float k0=ln(s);V s2=v(w.x/(b.x*b.x),w.y/(b.y*b.y),w.z/(b.z*b.z));float k1=ln(s2);d=k1>1e-6f?k0*(k0-1)/k1:-fminf(b.x,fminf(b.y,b.z));}
 else {V w=su(q,a);float c=cosf(-p->rb),s=sinf(-p->rb);w=v(w.x*c-w.y*s,w.x*s+w.y*c,w.z);V e=v(fabsf(w.x)-b.x,fabsf(w.y)-b.y,fabsf(w.z)-b.z);V m=v(fmaxf(e.x,0),fmaxf(e.y,0),fmaxf(e.z,0));d=ln(m)+fminf(fmaxf(e.x,fmaxf(e.y,e.z)),0)-p->ra;}
 if(p->mat==3){float z=q.z-p->col2[1],w=cl((30-z)/14,0,1),an=atan2f(q.y,q.x+1);d-=w*(.62f*sinf(an*9+z*.05f)+.22f*sinf(an*17+1))*(.55f+.45f*sinf(an*3+.7f));d-=.10f*sinf(z*.9f+an*2)*sinf(an*5+z*.25f);} // 大衣垂下的摺痕
 if(p->mat==4){V ab=su(b,a),pa=su(q,a);float u=cl(dt(pa,ab)/fmaxf(dt(ab,ab),1e-6f),0,1);d-=.24f*sinf(u*15+q.y*.5f+q.x*.35f)*sinf(u*3.14f)*(.6f+.4f*sinf(q.z*.8f));} // 袖子與褲管的皺
 if(p->onion>0)d=fabsf(d)-p->onion;return d;}
static float map(const P*p,int n,V q,int*G,float*col,int*mat){float gd[NG];float gc[NG][3];int gm[NG];float bw[NG];for(int i=0;i<NG;i++){gd[i]=1e9;bw[i]=1e9;}
 for(int i=0;i<n;i++){float d=prim(p+i,q);int g=p[i].grp;if(p[i].op==1){if(-d>gd[g])gd[g]=-d;continue;}
  if(gd[g]>1e8){gd[g]=d;if(col){memcpy(gc[g],p[i].col,12);gm[g]=i;}bw[g]=d;}
  else{float k=p[i].k,h=k>0?cl(.5f+.5f*(gd[g]-d)/k,0,1):(d<gd[g]);float r=k>0?gd[g]+(d-gd[g])*h-k*h*(1-h):fminf(d,gd[g]);if(col){float w=d<bw[g]?1:0;if(g==7&&k>0){for(int z=0;z<3;z++)gc[g][z]=gc[g][z]*h+p[i].col[z]*(1-h);}else if(w)memcpy(gc[g],p[i].col,12);}if(d<bw[g]){bw[g]=d;if(col)gm[g]=i;}gd[g]=r;}}
 int best=0;for(int i=1;i<NG;i++)if(gd[i]<gd[best])best=i;if(G)*G=best;if(col){memcpy(col,gc[best],12);*mat=gm[best];}return gd[best];}
// 輸出 rgb a nx ny nz depth grp ao wx wy wz
void render(const P*p,int n,int W,int H,float ox,float oy,float S,const float*RT,float el,float*out){
 const float*R=RT,*T0=RT+9;float ce=cosf(el),se=sinf(el);
 const P*all=p;int nall=n;const int B=24;
 #pragma omp parallel for schedule(dynamic,1)
 for(int tj=0;tj<(H+B-1)/B;tj++)for(int ti=0;ti<(W+B-1)/B;ti++){P loc[420];int n=0;float cx=((ti+.5f)*B-ox)/S,cy=((tj+.5f)*B-oy)/S,rad=B*.71f/S+4.6f;
 for(int q=0;q<nall&&n<420;q++){const P*u=all+q;V A=v(u->a[0],u->a[1],u->a[2]),E=v(u->b[0],u->b[1],u->b[2]);float br;V m;if(u->type==0||u->type==3){m=mu(ad(A,E),.5f);br=ln(su(E,A))*.5f+fmaxf(u->ra,u->rb);}else{m=A;br=u->type==1?fmaxf(E.x,fmaxf(E.y,E.z)):ln(E)+u->ra;}
  float X=R[0]*m.x+R[1]*m.y+R[2]*m.z+T0[0],Y=R[3]*m.x+R[4]*m.y+R[5]*m.z+T0[1],Z=R[6]*m.x+R[7]*m.y+R[8]*m.z+T0[2],sx=X,sy=Y*se-Z*ce;if(hypotf(sx-cx,sy-cy)<br+rad)loc[n++]=*u;}
 if(!n){for(int j=tj*B;j<(tj+1)*B&&j<H;j++)memset(out+(j*W+ti*B)*13,0,52*(size_t)((ti+1)*B<W?B:W-ti*B));continue;}const P*p=loc;
 for(int j=tj*B;j<(tj+1)*B&&j<H;j++)for(int i=ti*B;i<(ti+1)*B&&i<W;i++){float*o=out+(j*W+i)*13;memset(o,0,52);float px=(i+.5f-ox)/S,py=(j+.5f-oy)/S;
  // 世界：x 右、y 朝鏡頭、z 上；模型朝 +x
  V up=v(0,-se,ce),f=v(0,-ce,-se);V O=su(ad(v(px,0,0),mu(up,-py)),mu(f,150));
  V Q=v(O.x-T0[0],O.y-T0[1],O.z-T0[2]);V L=v(R[0]*Q.x+R[3]*Q.y+R[6]*Q.z,R[1]*Q.x+R[4]*Q.y+R[7]*Q.z,R[2]*Q.x+R[5]*Q.y+R[8]*Q.z),F=v(R[0]*f.x+R[3]*f.y+R[6]*f.z,R[1]*f.x+R[4]*f.y+R[7]*f.z,R[2]*f.x+R[5]*f.y+R[8]*f.z);float t=60,d=0;int hit=0;for(int k=0;k<160;k++){d=map(p,n,ad(L,mu(F,t)),0,0,0);if(d<.02f){hit=1;break;}t+=d*.8f;if(t>260)break;}
  if(!hit)continue;V q=ad(L,mu(F,t));float e=.12f;V N=nm(v(map(p,n,ad(q,v(e,0,0)),0,0,0)-map(p,n,ad(q,v(-e,0,0)),0,0,0),map(p,n,ad(q,v(0,e,0)),0,0,0)-map(p,n,ad(q,v(0,-e,0)),0,0,0),map(p,n,ad(q,v(0,0,e)),0,0,0)-map(p,n,ad(q,v(0,0,-e)),0,0,0)));
  int g,m;map(p,n,q,&g,o,&m);const P*M=p+m;
  if(M->mat==5){float a=q.z*1.25f;if(fabsf(q.y)<.5f&&0)o[0]*=.9f;(void)a;} if(M->mat==1){float a=q.y*M->col2[2];if(fabsf(a-roundf(a))<.2f)for(int k=0;k<3;k++)o[k]*=M->col2[0];} // 直條紋
  if(M->mat==2){float a=(q.z+q.x*.2f)*M->col2[2];if(a-floorf(a)<.4f)for(int k=0;k<3;k++)o[k]*=M->col2[0];} // 橫條／針織
  o[3]=1;float ao=0;for(int k=1;k<=5;k++){float h=k*.7f;ao+=(h-map(p,n,ad(q,mu(N,h)),0,0,0))/(1<<k)*1.6f;}
  o[4]=R[0]*N.x+R[1]*N.y+R[2]*N.z;o[5]=R[3]*N.x+R[4]*N.y+R[5]*N.z;o[6]=R[6]*N.x+R[7]*N.y+R[8]*N.z;o[7]=t;o[8]=g+m*.001f*0;o[9]=cl(1-ao*.5f,0,1);o[10]=R[0]*q.x+R[1]*q.y+R[2]*q.z+T0[0];o[11]=R[3]*q.x+R[4]*q.y+R[5]*q.z+T0[1];o[12]=R[6]*q.x+R[7]*q.y+R[8]*q.z+T0[2];}}}
int sz(){return sizeof(P);}
