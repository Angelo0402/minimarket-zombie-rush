from preview import *
from pathlib import Path
from PIL import ImageSequence
import csv
rows=[];samples=[]
for i,n in enumerate(names):
 gif=next(Path('inspection').glob('%02d_*.gif'%(i+1)))
 im=Image.open(gif);count=im.n_frames
 cyclic=i in [0,1,2,3,4,5,6,15,16,26,27,28,29,30,31,32,33,34,35,45,46,47,57]
 floor=999;right=left=drift=0
 for j,img in enumerate(ImageSequence.Iterator(im)):
  t=j/(count-int(not cyclic))
  m,P,r=pose(n,t);a,_=skin(0,m);floor=min(floor,a[:,2].min());drift=max(drift,np.linalg.norm(m['root'][:3,3]))
  if 'gun' in P:
   right=max(right,np.linalg.norm(m['weapon_socket_r'][:3,3]-P['gun'][:3,3]))
   if not n.startswith('reload'):
    grip={'smg':137,'shotgun':207,'heavy':185}.get(n.split('_')[-1],196)
    left=max(left,np.linalg.norm(m['weapon_support_l'][:3,3]-(point(P['gun'],0,grip,0) if r=='rifle' else point(P['gun'],-62,-12,-19))))
  if i>=26 and j in [count//4,count//2,int(.8*count)]:samples.append(img.convert('RGB').crop((0,0,448,492)).resize((89,96)))
 rows.append([n,count,round(floor,4),round(right,4),round(left,4),round(drift,4)])
 if min(floor,-right,-left,-drift)<-.05:print(rows[-1])
sheet2=Image.new('RGB',(9*89,math.ceil(len(samples)/9)*96))
for j,img in enumerate(samples):sheet2.paste(img,(j%9*89,j//9*96))
sheet2.save('variants.jpg',quality=92)
with open('sweep.csv','w',newline='') as o:
 w=csv.writer(o);w.writerow(['name','GIF frames','floor min mm','right error mm','support error outside reload mm','root drift mm']);w.writerows(rows)
print('Frames',sum(r[1] for r in rows))
