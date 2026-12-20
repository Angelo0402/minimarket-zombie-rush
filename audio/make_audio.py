"""Rebuild the four original procedural arcade clips (stdlib only)."""
import math, random, struct, wave
from pathlib import Path
R=24000
PI=math.pi
S=lambda hz,t:math.sin(2*PI*hz*t)
def write(name, duration, formula):
    n=round(duration*R)
    with wave.open(str(Path(__file__).with_name(name+'.wav')),'wb') as f:
        f.setparams((1,2,R,n,'NONE','not compressed'))
        f.writeframes(b''.join(struct.pack('<h',round(32767*min(1,max(-1,formula(i/R))))) for i in range(n)))
rng=random.Random(147)
write('fridge',2,lambda t:(0.36*S(60,t)+0.16*S(120,t)+0.10*S(180,t))*(0.84+0.16*S(1.5,t)))
write('blaster',0.23,lambda t:(0.53*rng.uniform(-1,1)*math.exp(-t*57)+0.47*math.sin(2*PI*(220*t+9*(1-math.exp(-t*22))))*math.exp(-t*17)) * min(1,t*800))
write('coin',0.37,lambda t:sum((0.67*S(hz,t-o)+0.16*S(hz*2.01,t-o))*math.exp(-(t-o)*19)*min(1,(t-o)*330)*0.54 for o,hz in ((0,880),(.057,1318.51),(.112,1760)) if t>=o))
write('zombie',0.72,lambda t:(0.40*math.tanh(1.8*math.sin(2*PI*(72*t+3*S(1.0,t))))+0.17*S(187,t)+0.12*rng.uniform(-1,1))*(0.65+0.32*S(12,t))*(math.sin(PI*t/0.72)**0.8))
