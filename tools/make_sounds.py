"""Suoni sintetizzati (nessun campione esterno)."""
import numpy as np, wave, os
SR=44100; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','snd'); os.makedirs(O,exist_ok=True); R=np.random.default_rng(3)
t=lambda d: np.arange(int(SR*d))/SR
def lp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/(1+(q/f)**4)**.5,len(x))
def hp(x,f):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/SR)+1e-9; return np.fft.irfft(X/(1+(f/q)**4)**.5,len(x))
def bp(x,a,b): return lp(hp(x,a),b)
def N(d): return R.standard_normal(int(SR*d))
def save(n,x,g=.8,loop=False):
    x=np.asarray(x); 
    if loop:
        k=int(SR*.15); f=np.linspace(0,1,k); y=x[k:].copy(); y[-k:]=y[-k:]*np.cos(f*np.pi/2)+x[:k]*np.sin(f*np.pi/2); x=y
    x=x/np.max(np.abs(x))*g; w=wave.open(f'{O}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def modes(d,fs,dec,amp=None,ph=0):
    T=t(d); return sum((amp[i] if amp else 1/(i+1))*np.sin(2*np.pi*f*T+ph)*np.exp(-T*dec[i%len(dec)]) for i,f in enumerate(fs))
T=t(4.15)
hum=sum(a*np.sin(2*np.pi*f*T+p) for f,a,p in ((48,.5,0),(96,1,.4),(144,.25,1),(192,.35,2),(288,.2,.3),(384,.12,1),(576,.08,0)))
whine=sum(a*np.sin(2*np.pi*f*T)*(1+.3*np.sin(2*np.pi*6*T)) for f,a in ((620,.10),(1240,.05),(930,.04)))
save('motor',hum+whine+.25*bp(N(4.15),80,900),.7,True)
save('hum',sum(a*np.sin(2*np.pi*f*T) for f,a in ((50,.4),(100,1),(200,.4),(300,.3),(500,.1)))+.03*N(4.15),.5,True)
save('wind',lp(N(4.15),500)*(1+.3*np.sin(2*np.pi*.5*T))+.3*bp(N(4.15),600,1800),.7,True)
save('roll',bp(N(4.15),60,420)+.35*bp(N(4.15),900,2400)*(1+.6*np.sign(np.sin(2*np.pi*11*T))),.6,True)
save('ride',lp(N(4.15),220)+.12*bp(N(4.15),700,1500),.6,True)
save('fan',lp(N(4.15),700)+.3*np.sin(2*np.pi*98*T)*.4,.4,True)
save('ambient',lp(N(4.15),160)+.05*bp(N(4.15),300,800),.4,True)
save('outside',lp(N(4.15),350)*(1+.4*np.sin(2*np.pi*.25*T))+.08*bp(N(4.15),1500,4000),.4,True)
save('screech',(bp(N(1.6),1500,5000)+.8*sum(np.sin(2*np.pi*(f*(1-.12*t(1.6)))*t(1.6)) for f in (1830,2410,3270))/3+lp(N(1.6),300))*np.exp(-t(1.6)*2.2)*np.minimum(1,t(1.6)*60),.95)
save('contactor',modes(.18,[210,540,1320,2600],[45,70,110],[1,.8,.6,.4])+hp(N(.18),900)*np.exp(-t(.18)*160)*1.2,.9)
save('relay',modes(.05,[2100,3900,5600],[160,220])+hp(N(.05),2000)*np.exp(-t(.05)*420),.5)
save('click',modes(.07,[950,2300],[130,200])+hp(N(.07),1500)*np.exp(-t(.07)*380)*.8,.55)
save('switch',np.concatenate([modes(.05,[700,1900],[120,200])+hp(N(.05),1200)*np.exp(-t(.05)*300),modes(.09,[520,1500],[90,160])+hp(N(.09),1000)*np.exp(-t(.09)*260)]),.7)
save('brake',modes(.35,[95,180,430,890],[16,24,50],[1,.8,.5,.3])+lp(N(.35),1500)*np.exp(-t(.35)*55),.9)
save('door_end',modes(.3,[120,260,610],[22,35],[1,.6,.25])+lp(N(.3),900)*np.exp(-t(.3)*45),.7)
save('tool',np.concatenate([bp(N(.07),1800,6000)*np.hanning(int(SR*.07)) for _ in range(4)]),.35)
save('snip',modes(.12,[2600,4100,6200],[60,90])+hp(N(.12),3000)*np.exp(-t(.12)*90),.7)
save('saw',np.concatenate([bp(N(.19),1200,5200)*np.hanning(int(SR*.19))*(1 if k%2 else .7) for k in range(6)]),.6)
save('smash',modes(.6,[180,410,870,1730,2950],[9,14,22],[1,.8,.7,.5,.4])+N(.6)*np.exp(-t(.6)*40),.95)
save('spark',hp(N(.45),1200)*(R.random(int(SR*.45))>.6)*np.exp(-t(.45)*9)+.5*np.sign(np.sin(2*np.pi*100*t(.45)))*bp(N(.45),500,4000)*np.exp(-t(.45)*7),.9)
s=t(2.2); f=np.cumsum(420*np.exp(-s*1.3)+90)/SR; save('rope',np.sin(2*np.pi*f)*np.exp(-s*2.4)+.6*np.sin(2*np.pi*f*2.76)*np.exp(-s*3.5)+hp(N(2.2),800)*np.exp(-s*30)*1.5,.95)
s=t(3.2); save('crash',lp(N(3.2),240)*np.exp(-s*2.2)*3+modes(3.2,[42,71,133,287,612,1130,1890],[2.2,3,4.5,6],[2,1.6,1.2,.8,.5,.35,.2])+hp(N(3.2),700)*np.exp(-s*7)+bp(N(3.2),1500,7000)*(R.random(len(s))>.995)*6*np.exp(-s*1.6),.99)
s=t(1.9); g=lambda f,o: np.where(s>o,np.sin(2*np.pi*f*(s-o))*np.exp(-(s-o)*3)+.35*np.sin(2*np.pi*f*2.76*(s-o))*np.exp(-(s-o)*7),0); save('gong',g(659.3,0)+g(523.3,.42),.5)
T=t(1.15); save('bell',sum(a*np.sin(2*np.pi*f*T) for f,a in ((1180,1),(1770,.6),(2890,.5),(4210,.3)))*(.35+.65*np.abs(np.sin(2*np.pi*12*T))**.4)+.1*hp(N(1.15),2500),.7,True)
save('buzz',np.sign(np.sin(2*np.pi*440*t(.5)))*.5+np.sin(2*np.pi*880*t(.5))*.3,.3)
for i in range(4): save('step%d'%i,modes(.16,[85+9*i,170+14*i,420+30*i],[40,60],[1,.6,.3])+bp(N(.16),500,3200)*np.exp(-t(.16)*(60+6*i))*.6,.5)
for i in range(3): save('mstep%d'%i,modes(.4,[110+12*i,233+20*i,517+35*i,980],[14,20,30],[1,.8,.5,.25])+bp(N(.4),700,3000)*np.exp(-t(.4)*50)*.4,.5)
save('hurt',lp(N(.3),500)*np.exp(-t(.3)*14)+modes(.3,[70,110],[12,18]),.8)
print(len(os.listdir(O)),'suoni')
# grattacielo: motore gearless, vetri, boato del decollo
T=t(4.15)
save('gearless',sum(a*np.sin(2*np.pi*f*T) for f,a in ((66,.8),(132,.5),(396,.12),(1320,.05),(2640,.025)))+.12*bp(N(4.15),60,500),.55,True)
g=np.zeros(int(SR*1.6))
for k in range(70):
    d=R.random()**2*1.1; q=modes(.35,[R.uniform(2200,9000) for _ in range(3)],[R.uniform(18,60)])*R.uniform(.1,.6); i=int(d*SR); g[i:i+len(q)]+=q[:len(g)-i]
save('glass',g+hp(N(1.6),2500)*np.exp(-t(1.6)*16)*1.4,.9)
save('boom',(lp(N(4),90)*3+np.sin(2*np.pi*34*t(4))*.8)*np.exp(-t(4)*1.1)+lp(N(4),700)*np.exp(-t(4)*3.2)*1.2+N(4)*np.exp(-t(4)*26)*.8,.98)
