from pathlib import Path
from PIL import Image,ImageSequence
import json,io,base64
from motion import *
files=sorted(Path('inspection').glob('*.gif'))
assert len(files)==len(names)
dest=Path('steps');dest.mkdir(exist_ok=True)
index=[]
for i,f in enumerate(files):
 im=Image.open(f)
 assert f.stem[3:]==names[i]
 index.append(dict(n=names[i],url=f.as_posix(),count=im.n_frames,secs=duration(names[i]),events=events.get(names[i],{})))
 if (dest/(str(i)+'.js')).exists() and (dest/(str(i)+'.js')).stat().st_mtime>f.stat().st_mtime:continue
 frames=[]
 for a in ImageSequence.Iterator(im):
  b=io.BytesIO();a.convert('RGB').save(b,format='WEBP',quality=90,method=1)
  frames.append(base64.b64encode(b.getvalue()).decode('ascii'))
 (dest/(str(i)+'.js')).write_text('acceptFrames('+str(i)+','+json.dumps(frames)+')')
Path('clips.js').write_text('const clips='+json.dumps(index))
Path('events.json').write_text(json.dumps({'fps':50,'markers':events},indent=2))
print(len(files))
