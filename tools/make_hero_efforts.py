"""Synthesize original, wordless game foley. Requires NumPy and SciPy."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile
out = Path(__file__).resolve().parents[1] / "audio" / "hero"
out.mkdir(parents=True, exist_ok=True)
sr = 24000

def filt(x, a, b):
    return signal.sosfilt(signal.butter(2, [a,b], fs=sr, btype="band", output="sos"), x)

def norm(x):
    return x / (np.max(np.abs(x)) + 1e-8)

def save(name, x, peak):
    wavfile.write(out / (name+".wav"), sr, np.int16(np.tanh(1.6*norm(x))*peak*32767))

for i, duration in enumerate((.27,.34,.31)):
    rng = np.random.default_rng(60+i)
    u=np.arange(int(duration*sr))/(duration*sr)
    n=rng.normal(size=u.size)
    f0=(146+10*i)-62*u+12*np.sin(5*np.pi*u)
    phase=np.cumsum(f0)*(2*np.pi/sr)+.075*np.sin(118*u)
    source=sum((1/h**.92)*np.sin(h*phase+.13*h*h) for h in range(1,19))
    voice=(.84*norm(filt(source,340+29*i,800+20*i))+
       .43*norm(filt(source,810,1540))+.16*norm(filt(source,1550,2460)))
    onset=np.clip(u/.085,0,1)**1.25
    env = onset*(1-u)**1.65
    rasp=.43*norm(filt(n,500,4100))
    save("grunt_"+str(i),env*((.86-.41*u)*voice+(.40+.60*u)*rasp),.80)

for i in range(2):
    rng=np.random.default_rng(105+i)
    t=np.arange(int(1.45*sr))/sr
    audio=np.zeros_like(t)
    for j,(center,width,amount) in enumerate(((.22,.094,.82),(.53,.088,.59),(.94,.089,1), (1.22,.092,.62))):
        noise=rng.normal(size=t.size)
        p=np.cumsum(112+9*np.sin(2*np.pi*t)*(i+1))*(2*np.pi/sr)
        airy=(.57*norm(filt(noise,510+50*j,1250+100*j))+
               .38*norm(filt(noise,1400,3400))+.12*norm(filt(noise,3900,6200)))
        exhale=.19*norm(filt(np.sin(p)+.3*np.sin(4*p),280,740)) if j%2 else 0.0
        audio+=amount*np.exp(-.5*((t-center-.024*i)/width)**2)*(airy+exhale)
    edge=np.minimum(1,np.minimum(t*32,(1.45-t)*24))
    save("pant_"+str(i),audio*edge,.55)
