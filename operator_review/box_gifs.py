from PIL import Image,ImageSequence
from pathlib import Path
q=Path(open('smoke.log').readline().strip())/'loader'
sheet=Image.new('RGB',(4*288,3*288))
dest=Path('box_proof')
for i in range(4):
 p=q/('box%d'%i)
 assert 'last=%d one_visible=PASS'%i in (dest/('box%d.log'%i)).read_text()
 sample=Image.new('RGB',(8*180,7*180))
 frames=[]
 for j in range(168):
  a=Image.open(p/('%03d.png'%j)).convert('RGB')
  if j%3==0:sample.paste(a.resize((180,180)),(j//3%8*180,j//24*180))
  if j in [0,19,52,96] and i==0:sheet.paste(a.resize((288,288)),([0,19,52,96].index(j)*288,0))
  if j in [137,157]:sheet.paste(a.resize((288,288)),(i*288,288 if j==137 else 576))
  frames.append(a.resize((500,500),Image.Resampling.LANCZOS))
 palette=sample.quantize(colors=255,method=Image.Quantize.MEDIANCUT)
 frames=[x.quantize(palette=palette,dither=Image.Dither.NONE) for x in frames]
 target=dest/('Box_%02d.gif'%i)
 frames[0].save(target,save_all=True,append_images=frames[1:],loop=0,optimize=False,duration=50)
 print(target,Image.open(target).n_frames)
sheet.save(dest/'reveal.jpg',quality=94)
