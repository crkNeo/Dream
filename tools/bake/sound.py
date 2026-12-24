"""暫用音效：全部用程式合成。執行：python3 sound.py ../../art/sound"""
import sys,wave,numpy as np
R=44100;rn=np.random.RandomState(3)
def save(n,x): x=np.clip(x/np.abs(x).max()*.8,-1,1);w=wave.open(f'{sys.argv[1]}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
T=lambda s:np.arange(int(R*s))/R
def bell(t,f,d): return sum(a*np.sin(2*np.pi*f*k*t+p)*np.exp(-t*d*q) for k,a,q,p in((1,1,1,0),(2.02,.55,1.5,1),(2.76,.42,2.1,2),(4.1,.25,3.2,.5),(5.4,.16,4.5,1.5)))
# 老電話：兩個鈴碗，鎚子每秒來回敲 20 次
t=T(1.9);x=np.zeros(len(t))
for i in range(30): s=int(i*.05*R*(1+rn.uniform(-.02,.02)));q=t[:len(t)-s];x[s:]+=bell(q,(1180,1390)[i%2],16)*(.9+.2*rn.rand())
x+=.08*np.convolve(rn.randn(len(t)),np.ones(6)/6,'same')*(t<1.5);x*=np.minimum(1,np.maximum(0,(1.9-t)/.35));save('ring',x)
t=T(1.6);save('bell',bell(t,2093,3.2)+.8*np.concatenate([np.zeros(int(.16*R)),bell(t[:-int(.16*R)],1760,3.0)]))
t=T(.32);n=np.convolve(rn.randn(len(t)),np.ones(24)/24,'same');save('stamp',np.sin(2*np.pi*(95*t-60*t*t))*np.exp(-t*20)+1.6*n*np.exp(-t*42))
t=T(1.8);n=np.convolve(rn.randn(len(t)),np.ones(40)/40,'same');f=np.cumsum(170+90*t/1.8+25*np.sin(2*np.pi*3.1*t))/R;save('door',(np.sin(2*np.pi*f)*.35+np.sin(4*np.pi*f)*.15)*np.sin(np.pi*t/1.8)**1.5*(.7+.3*np.sign(np.sin(2*np.pi*31*t)))+1.4*n*np.sin(np.pi*t/1.8)**2+.5*sum(np.sin(2*np.pi*v*t) for v in(523,784,1047))/3*np.clip(t-.6,0,1)*np.exp(-np.maximum(t-1.1,0)*4))
L=int(R*6);F=np.fft.rfft(rn.randn(L));k=np.fft.rfftfreq(L,1/R);F*=np.where(k<120,0,1/np.maximum(k,300)**.75)*np.exp(-k/7000);r=np.fft.irfft(F);r/=r.std();d=np.zeros(L)
for _ in range(260): s=rn.randint(L);q=T(.03);v=np.sin(2*np.pi*rn.uniform(1800,4200)*q)*np.exp(-q*220)*rn.uniform(.5,2);j=(s+np.arange(len(q)))%L;d[j]+=v
save('rain',r+d)
