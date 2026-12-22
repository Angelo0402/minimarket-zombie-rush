from preview import *
from pathlib import Path
from PIL import ImageFont
import sys
out=Path('inspection');out.mkdir(exist_ok=True)
framesdir=Path('frames');framesdir.mkdir(exist_ok=True)
def encode(i):
 n=names[i];d=duration(n)
 loop=i in [0,1,2,3,4,5,6,15,16,26,27,28,29,30,31,32,33,34,35,45,46,47,57]
 views=i in (7,8,9,10,36,37,38,39,40,41)
 count=round(d*25) if d>.64 else round(d*50)
 if i==0:count=80
 if i==9:count=32
 span=d if i!=9 else 2.56
 frames=[];delays=[];small=[]
 for j in range(count+int(not loop)):
  t=j/count
  az=-1.44 if i in [2,3,14,15,16,19,21,26,27] else .99 if i==20 else -.23 if 'strafe' in n else -.79
  im=render(n,t,az,0,448,492)
  if views:
   side=render(n,t,-1.53,0,434,492)
   duo=Image.new('RGB',(884,492),'#111820');duo.paste(im);duo.paste(side,(450,0));im=duo
  delays.append(round(100*span*(j+1)/count)*10-round(100*span*j/count)*10 if j<count else 480)
  small.append(im.resize((182 if views else 91,101)))
  frames.append(im)
 contact=Image.new('RGB',(small[0].width*8,101*math.ceil(len(small)/8)))
 for j,smallim in enumerate(small):contact.paste(smallim,(j%8*smallim.width,j//8*101))
 contact.save(framesdir/('%02d.jpg'%(i+1)),quality=89)
 pal=contact.quantize(colors=224,method=Image.Quantize.MEDIANCUT)
 imgs=[im.quantize(palette=pal,dither=Image.Dither.NONE) for im in frames]
 dest=out/('%02d_%s.gif'%(i+1,n))
 imgs[0].save(dest,save_all=True,append_images=imgs[1:],loop=0,duration=delays,optimize=False,disposal=1)
 print(dest,Image.open(dest).n_frames,flush=True)
if __name__=='__main__':
 for i in (range(int(sys.argv[1])-1,int(sys.argv[2])) if len(sys.argv)==3 else range(26)):encode(i)

