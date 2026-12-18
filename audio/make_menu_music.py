"""Original procedural menu loop for Minimarket: Zombie Rush (no samples)."""
import math, random, struct, wave
from pathlib import Path
R=22050; DUR=32.0; BPM=112.0; BEAT=60.0/BPM
# Am - F - C - G, two bars each; original synthwave/horror arpeggio.
CHORDS=[(110.00,220.00,261.63,329.63),(87.31,174.61,220.00,261.63),(130.81,261.63,329.63,392.00),(98.00,196.00,246.94,293.66)]
rng=random.Random(20261218)
noise=[rng.uniform(-1,1) for _ in range(int(R*DUR))]
def env(t,a=0.01,d=0.25):
    return min(1,t/a)*math.exp(-t/d) if t>=0 else 0
def sample(t):
    bar=int(t/(BEAT*4))%4; root,a,b,c=CHORDS[bar]; bt=t%(BEAT*4)
    # pad + sub bass
    v=0.10*math.sin(2*math.pi*a*t)+0.07*math.sin(2*math.pi*b*t)+0.05*math.sin(2*math.pi*c*t)
    v+=0.20*math.sin(2*math.pi*root*t)*(0.72+0.28*math.sin(2*math.pi*0.5*t))
    # eighth-note arpeggio
    step=int(bt/(BEAT/2)); st=bt-step*(BEAT/2); notes=[a*2,c*2,b*2,c*2,a*2,b*2,c*2,b*2]
    f=notes[step%8]; v+=0.16*env(st,0.005,0.16)*(math.sin(2*math.pi*f*t)+0.35*math.sin(4*math.pi*f*t))
    # kick on beats, hats offbeat, dark bell every bar
    beat_t=bt%BEAT; v+=0.34*env(beat_t,0.003,0.11)*math.sin(2*math.pi*(58+35*math.exp(-beat_t*35))*beat_t)
    hat_t=(bt+BEAT/2)%BEAT; idx=int(t*R)%len(noise); v+=0.045*env(hat_t,0.002,0.035)*noise[idx]
    v+=0.08*env(bt,0.004,1.1)*math.sin(2*math.pi*(a*4)*t)
    # seamless-ish fade at loop seam
    seam=min(1,t/0.08,(DUR-t)/0.08)
    return max(-0.92,min(0.92,v*seam))
out=Path(__file__).with_name('menu_music.wav')
with wave.open(str(out),'wb') as f:
    f.setparams((1,2,R,int(R*DUR),'NONE','not compressed'))
    f.writeframes(b''.join(struct.pack('<h',round(32767*sample(i/R))) for i in range(int(R*DUR))))
print(out, out.stat().st_size)
