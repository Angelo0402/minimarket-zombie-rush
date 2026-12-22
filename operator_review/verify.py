from motion import *
import struct,glob
def read(f):
 a=open(f,'rb').read();size=struct.unpack('<I',a[12:16])[0];g=json.loads(a[20:20+size]);buf=a[28+size:]
 def get(j):
  acc=g['accessors'][j];view=g['bufferViews'][acc['bufferView']]
  fmt={5126:'<f',5121:'u1',5123:'<u2',5125:'<u4'}[acc['componentType']]
  return np.frombuffer(buf,dtype=fmt,count=acc['count']*{'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}[acc['type']],offset=view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(acc['count'],-1)
 return g,get
def rot(q):
 x,y,z,w=q
 return np.array([[1-2*y*y-2*z*z,2*x*y-2*w*z,2*x*z+2*w*y],[2*x*y+2*w*z,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*w*y,2*y*z+2*w*x,1-2*x*x-2*y*y]])
def check():
 results=[]
 for f in sorted(glob.glob('*.glb')):
  g,get=read(f);p=g['meshes'][0]['primitives'][0];attr=p['attributes'];pos=get(attr['POSITION']);weights=get(attr['WEIGHTS_0'])
  item=dict(file=f,size=__import__('os').stat(f).st_size,vertices=len(pos),triangles=len(get(p['indices']))//3,materials=len(g['materials']),bones=len(g['skins'][0]['joints']),primitives=len(g['meshes'][0]['primitives']),height=float(np.ptp(pos[:,1])),ground=float(pos[:,1].min()),influences=int((weights>0).sum(1).max()),textures=len(g.get('textures',[])),animations=len(g.get('animations',[])))
  assert 'COLOR_0' in attr and np.allclose(weights.sum(1),1) and item['bones']==42 and item['triangles']<=12000 and abs(item['height']-1.63)<1e-6 and abs(item['ground'])<1e-6
  results.append(item);print(item)
 assert set(a['name'] for a in g['animations'])==set(names[1:])
 nodes=g['nodes'];D=X(-pi/2)
 worst=0;channels=set()
 for anim in g['animations']:
  n=anim['name'];track={}
  for c in anim['channels']:
   s=anim['samplers'][c['sampler']];i=c['target']['node'];k=c['target']['path']
   channels.update([s['input'],s['output']])
   track[i,k]=(get(s['input'])[:,0],get(s['output']))
  for j in [0,2*round(duration(n)*12.5),round(duration(n)*50)]:
   t=j/50;ref=pose(n,t/duration(n))[0];world={}
   def visit(i,parent):
    nd=nodes[i]
    def value(k,default):
     if (i,k) not in track:return nd.get(k,default)
     ts,vs=track[i,k];return vs[np.argmin(abs(ts-t))]
    T=parent@transform(value('translation',[0,0,0]),rot(value('rotation',[0,0,0,1])))
    world[nd['name']]=T
    for b in nd.get('children',[]):visit(b,T)
   for i in g['scenes'][0]['nodes']:visit(i,np.eye(4))
   e=max(np.linalg.norm(world[b][:3,3]*1000-D@ref[b][:3,3]) for b in bones)
   if e>worst:worst=e;off=(n,t)
 print('max joint error (mm)',worst,off)
 json.dump(dict(models=results,animation_accessor_bytes=sum(get(i).nbytes for i in channels),max_sampled_joint_error_mm=worst),open('metrics.json','w'),indent=2)
if __name__=='__main__':check()
