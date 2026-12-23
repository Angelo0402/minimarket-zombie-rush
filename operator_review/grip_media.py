from pathlib import Path
from PIL import Image
import sys,csv
root=Path(sys.argv[1])
dest=Path('operator_review/grip')
dest.mkdir(exist_ok=True)
for k,n in enumerate(['front','side','rear','reload']):
 src=root/('v'+str(k))
 files=sorted(src.glob('*.png'))
 frames=[]
 for f in files:
  im=Image.open(f).convert('RGB')
  if k==3:im=im.crop((0,0,670,650)).resize((480,466),Image.Resampling.LANCZOS)
  else:im=im.resize((430,378),Image.Resampling.LANCZOS)
  frames.append(im.quantize(colors=156,dither=Image.Dither.NONE))
 delay=[110 if k==3 else 55 if int(f.stem) not in range(141,161) else 75 for f in files]
 frames[0].save(dest/(n+'.gif'),save_all=True,append_images=frames[1:],duration=delay,loop=0,optimize=False)
 print(n,len(files),flush=True)
for f in (root/'v-1').glob('operator_*.csv'):
 data=list(csv.DictReader(f.open()))
 assert len(data)==240 and all(float(row['right_mm'])<.05 and float(row['left_mm'])<.2 for row in data)
 (dest/f.name).write_bytes(f.read_bytes())
