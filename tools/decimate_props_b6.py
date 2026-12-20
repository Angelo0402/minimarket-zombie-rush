import json,struct,os,sys
import numpy as np
import fast_simplification as fs
ROOT=os.path.join(os.path.dirname(__file__),'..','assets','props')
BUDGET={'cardboard_box_01':800,'plastic_crate_01':1500,'metal_trash_can':1200,
 'korean_fire_extinguisher_01':1600,'wooden_crate_01':800,'trashbag':700,'Barrel_01':700}
CT={5126:('f',4),5125:('I',4),5123:('H',2),5121:('B',1)}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def read_acc(d,binb,i):
 a=d['accessors'][i]; bv=d['bufferViews'][a['bufferView']]
 fmt,sz=CT[a['componentType']]; n=NC[a['type']]
 off=bv.get('byteOffset',0)+a.get('byteOffset',0); stride=bv.get('byteStride',sz*n)
 arr=np.empty((a['count'],n),dtype=np.float64 if fmt=='f' else np.int64)
 for k in range(a['count']):
  arr[k]=struct.unpack_from('<'+fmt*n,binb,off+k*stride)
 return arr
def node_mat(node):
 m=np.eye(4)
 if 'matrix' in node: return np.array(node['matrix']).reshape(4,4).T
 t=node.get('translation',[0,0,0]); s=node.get('scale',[1,1,1]); q=node.get('rotation',[0,0,0,1])
 x,y,z,w=q
 R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 m[:3,:3]=R@np.diag(s); m[:3,3]=t; return m
ONLY=sys.argv[1:]
for name,budget in BUDGET.items():
 if ONLY and name not in ONLY: continue
 path=os.path.join(ROOT,name,name+'.gltf'); d=json.load(open(path))
 binb=open(os.path.join(ROOT,name,d['buffers'][0]['uri']),'rb').read()
 # collect primitives in world space, grouped by material
 groups={}
 total=0
 for ni,node in enumerate(d['nodes']):
  if name=='metal_trash_can' and ni>3: continue
  if 'mesh' not in node: continue
  M=node_mat(node)
  for p in d['meshes'][node['mesh']]['primitives']:
   pos=read_acc(d,binb,p['attributes']['POSITION'])
   pos=(M[:3,:3]@pos.T).T+M[:3,3]
   if name=='metal_trash_can': pos[:,0]-=0.5
   nor=read_acc(d,binb,p['attributes']['NORMAL'])
   nor=(M[:3,:3]@nor.T).T; nor/=np.maximum(np.linalg.norm(nor,axis=1,keepdims=True),1e-9)
   uv=read_acc(d,binb,p['attributes']['TEXCOORD_0'])
   idx=read_acc(d,binb,p['indices']).flatten().reshape(-1,3)
   total+=len(idx)
   g=groups.setdefault(p.get('material',0),{'pos':[],'nor':[],'uv':[],'idx':[],'off':0})
   g['pos'].append(pos);g['nor'].append(nor);g['uv'].append(uv);g['idx'].append(idx+g['off']);g['off']+=len(pos)
 out=[b'']; views=[]; accs=[]; prims=[]; newtotal=0
 def add(data,ctype,atype,mm=False):
  while len(out[0])%4: out[0]+=b'\x00'
  views.append({'buffer':0,'byteOffset':len(out[0]),'byteLength':len(data)})
  a={'bufferView':len(views)-1,'componentType':ctype,'count':len(data)//(4*NC[atype]) if ctype in(5126,5125) else len(data)//(2*NC[atype]),'type':atype}
  if mm:
   arr=np.frombuffer(data,dtype=np.float32).reshape(-1,NC[atype])
   a['min']=arr.min(0).tolist();a['max']=arr.max(0).tolist()
  accs.append(a); out[0]+=data; return len(accs)-1
 for mat,g in sorted(groups.items()):
  pos=np.vstack(g['pos']);nor=np.vstack(g['nor']);uv=np.vstack(g['uv']);idx=np.vstack(g['idx'])
  tgt=max(60,int(round(budget*len(idx)/total)))
  if len(idx)>tgt:
   red=1.0-tgt/len(idx)
   pts,faces=fs.simplify(pos,idx.astype(np.int64),target_reduction=red,agg=7)
   # attributes from nearest original vertex (chunked)
   nn=np.empty(len(pts),dtype=int)
   for i in range(0,len(pts),512):
    dd=((pts[i:i+512,None,:]-pos[None])**2).sum(-1); nn[i:i+512]=dd.argmin(1)
   pos,nor,uv,idx=pts,nor[nn],uv[nn],faces
  # drop degenerate
  idx=idx[(idx[:,0]!=idx[:,1])&(idx[:,1]!=idx[:,2])&(idx[:,0]!=idx[:,2])]
  newtotal+=len(idx)
  prims.append({'attributes':{'POSITION':add(pos.astype(np.float32).tobytes(),5126,'VEC3',True),
   'NORMAL':add(nor.astype(np.float32).tobytes(),5126,'VEC3'),
   'TEXCOORD_0':add(uv.astype(np.float32).tobytes(),5126,'VEC2')},
   'indices':add(idx.astype(np.uint32).tobytes(),5125,'SCALAR'),'material':mat,'mode':4})
 d['meshes']=[{'name':name+'_b6','primitives':prims}]
 d['nodes']=[{'mesh':0,'name':name}]
 d['scenes']=[{'nodes':[0]}]; d['scene']=0
 d['accessors']=accs; d['bufferViews']=views
 d['buffers']=[{'uri':name+'.bin','byteLength':len(out[0])}]
 for k in ('animations','skins','cameras'): d.pop(k,None)
 open(os.path.join(ROOT,name,name+'.bin'),'wb').write(out[0])
 json.dump(d,open(path,'w'),indent=1)
 print(f"{name}: {total} -> {newtotal} tris (budget {budget}), prims {len(prims)}, bin {len(out[0])}B")
