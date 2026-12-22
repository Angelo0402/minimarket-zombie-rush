from motion import *
import moderngl as gl,sys,os
from PIL import Image,ImageDraw
from functools import lru_cache
ctx=gl.create_standalone_context()
ctx.enable(gl.DEPTH_TEST)
vs="""#version 330
uniform mat4 vp;
in vec3 pos;
in vec3 col;
out vec3 p;
out vec3 c;
void main(){p=pos;c=col;gl_Position=vp*vec4(pos,1);}
"""
shadow=ctx.program(vertex_shader=vs,fragment_shader="""#version 330
void main(){}
""")
shader=ctx.program(vertex_shader=vs,fragment_shader="""#version 330
in vec3 p;in vec3 c;out vec4 color;
uniform mat4 sun;uniform sampler2DShadow depth;
uniform vec3 view;uniform vec2 travel;
void main(){
vec3 n=normalize(cross(dFdx(p),dFdy(p)));
vec3 l=normalize(vec3(1,1,2));
vec3 coord=(sun*vec4(p,1)).xyz*.5+.5;
float oc=0.;
for(int x=-2;x<=2;x++) for(int y=-2;y<=2;y++) oc+=texture(depth,coord+vec3(float(x)/1536.,float(y)/1536.,-.0016))*.04;
float rim=pow(max(0.,1.-dot(view,n)),3.);
vec3 key=vec3(1.0,.93,.81)*max(dot(n,l),0.)*oc;
vec3 fill=vec3(.34,.41,.5)+.23*n.z+.21*max(0.,dot(n,view));
vec3 edge=vec3(.49,.68,.91)*max(0.,dot(n,normalize(vec3(-1,-1,.65))));
vec3 rgb=c*(key+fill+edge)+.085*rim+vec3(.16,.175,.19)*pow(max(0.,dot(n,normalize(view+l))),24.)*oc;
if(p.z<.005 && c.r<0.){
float grid=step(.989,max(fract((p.x+travel.x)/500.),fract((p.y+travel.y)/500.)));
if(any(greaterThan(abs(coord.xy-.5),vec2(.49))))oc=1.;
 rgb=(vec3(.20,.235,.27)+.038*grid)*(.57+.43*oc)*(.79+.21*smoothstep(20.,470.,length(p.xy)));
rgb=mix(rgb,vec3(.085,.11,.14),smoothstep(800.,5100.,length(p.xy)));
}
color=vec4(rgb,1.);
}""")
depth=ctx.depth_texture((1536,1536));depth.repeat_x=depth.repeat_y=False
sf=ctx.framebuffer(depth_attachment=depth)
def camera(az,elev,w,h,z,y=0):
 d=V(sin(az)*cos(elev),cos(az)*cos(elev),sin(elev))
 x=unit(np.cross(I[2],d));A=np.array([x*2/w,np.cross(d,x)*2/h,-d/6000])
 return transform(-A@V(0,y,z),A).astype('f').T.copy(),d
sun,_=camera(pi/4,.95532,3150,3150,800)
shader['sun'].write(sun)
@lru_cache(None)
def data(look,prop):
 v,f,w,c=build(look,prop)
 groups={}
 for i,wt in enumerate(w):
  for b,r in (wt if isinstance(wt,dict) else {wt:1}).items():groups.setdefault(b,[]).append((i,r))
 return np.array(v),np.array(f,dtype='i').flatten(),[(b,np.array([j for j,r in vals]),np.array([r for j,r in vals])[:,None]) for b,vals in groups.items()],np.array([list(bytes.fromhex(col)) for col in c])/255
def skin(look,m,prop=None):
 v,f,groups,c=data(look,prop);p=np.zeros_like(v)
 for b,i,w in groups:
  T=m[b];p[i]+=((v[i]-(0 if prop else bones[b][1]))@T[:3,:3].T+T[:3,3])*w
 return np.c_[p,c],f
@lru_cache(None)
def buf(w,h):return ctx.simple_framebuffer((w*2,h*2))
def render(n,t,az=-.72,look=0,w=400,h=460,detail=False,wire=False):
 m,P,prop=pose(n,t)
 a,f=skin(look,m)
 if P:
  b,g=skin(look,P,'grenade' if 'grenade' in P else prop)
  if 'gun' in P and prop=='rifle' and n.split('_')[-1] in ['heavy','shotgun','smg']:
   local=(b[:,:3]-P['gun'][:3,3])@P['gun'][:3,:3]
   grip=(local[:,1]>172)&(local[:,1]<220)&(local[:,2]<65)
   local[grip,1]+={'heavy':-11,'shotgun':11,'smg':-59}[n.split('_')[-1]]
   barrel=local[:,1]>320
   if 'smg' in n:local[barrel,1]=320+.43*(local[barrel,1]-320)
   if 'heavy' in n:local[barrel,0]*=1.42;local[barrel,2]=77+(local[barrel,2]-77)*1.45
   b[:,:3]=local@P['gun'][:3,:3].T+P['gun'][:3,3]
  f=np.r_[f,g+len(a)];a=np.r_[a,b]
 if 'revive' in n:
  o=pose('revive_receive' if n=='revive_teammate' else 'revive_teammate',t)[0]
  b,g=skin(2,o);rescuer=a if n=='revive_teammate' else b
  rescuer[:,:3]=rescuer[:,:3]@Z(pi/2).T+V(843,355,0)
  f=np.r_[f,g+len(a)];a=np.r_[a,b]
 def block(p,dim,c,rot=I):
  nonlocal a,f
  corners=np.array([[x,y,z] for z in [-1,1] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]])*np.array(dim)*.5
  ids=[0,2,1,0,3,2,4,5,6,4,6,7]
  for j in range(4):
   h=(j+1)%4;ids.extend([j,h,h+4,j,h+4,j+4])
  f=np.r_[f,len(a)+np.array(ids)];a=np.r_[a,np.c_[corners@rot.T+p,np.tile(np.array(list(bytes.fromhex(c)))/255,(8,1))]]
 if n=='open_door':
  R=Z(1.35*smooth((t-.49)/.47));hinge=V(-600,665,0)
  for x,y,z,u,v,b,col in [(416,0,934,832,43,1868,'38454a'),(732,-44,1238,131,42,38,'b2a078'),(415,-26,1550,590,9,349,'202930')]:
   block(hinge+R@V(x,y,z),(u,v,b),col,R)
 if n=='repair_window':
  sec=t*1.24;d=1-(1-min(1,sec/.5))**3
  for x in [-684,684]:block((x,696,830),(107,123,1660),'39434a')
  block((0,685,770),(1430,94,105),'404749')
  block((0,671,62+1160*d),(1435,61,189),'8b6844',X((1-d)*1.57))
  for j in range(4):
   if sec>=[.64,.82,1,1.18][j]:block(((-1 if j<2 else 1)*600,636,1178+j%2*85),(22,14,22),'999999')
 if n=='use_mystery_box':
  block((0,827,365),(1060,433,730),'374548')
  for x in [-435,435]:block((x,826,378),(76,459,756),'8f7650')
  block((0,589,575),(235,33,103),'79bec8')
  R=X(-1.2*smooth((t-.09)/.12));block(V(0,1020,755)+R@V(0,-193,0),(1070,420,76),'72624c',R)
  if .09<t<.91:
   for j in [-1,0,1]:block((j*157,804,873+37*sin(t*24+j)),(120,110,31),'68dce1')
 if n=='buy_weapon':
  block((0,804,870),(1066,80,1740),'303c41')
  block((0,755,1242),(830,34,284),'435259')
  block((123,732,1230),(119,27,41),'dea762')
 floor=np.array([[-9000,-9000,0,-1,0,0],[9000,-9000,0,-1,0,0],[9000,9000,0,-1,0,0],[-9000,9000,0,-1,0,0]])
 f=np.r_[f,len(a)+np.array([0,1,2,0,2,3])]
 a=np.r_[a,floor]
 vb=ctx.buffer(a.astype('f'));ib=ctx.buffer(f.astype('i'))
 sv=ctx.vertex_array(shadow,[(vb,'3f 12x','pos')],ib)
 va=ctx.vertex_array(shader,[(vb,'3f 3f','pos','col')],ib)
 sf.use();sf.clear(depth=1);shadow['vp'].write(sun);sv.render()
 fb=buf(w,h);fb.use();fb.clear(.085,.11,.14);depth.use()
 if n=='turntable':az=t*2*pi+.75
 rev='revive' in n
 if rev:az=.38 if n=='revive_teammate' else -.58;a[:,0]-=421
 low=n.startswith('downed')
 height=2530 if rev else 1670 if low else 2120 if n in ['throw_grenade','death_front'] else 1900
 vp,d=camera(az,.32 if low or rev else .135,height*w/h,height,1190 if detail else 450 if low else 810,355 if detail else 180 if rev else 65) if not detail else camera(az,.27,830*w/h,830,1190,355)
 if n=='death_back':vp,d=camera(-1.26,.25,2210*w/h,2210,805,-369)
 if n in names[22:26]:vp,d=camera(-2.24,.22,1940*w/h,1940,827,293)
 travel=(0,0)
 if n in ['walk_forward','run_forward']:travel=(0,(1033 if n=='walk_forward' else 2400)*t)
 if 'strafe' in n:travel=((1 if 'right' in n else -1)*399*t,0)
 shader['travel'].value=travel
 shader['vp'].write(vp);shader['view'].value=tuple(d);ctx.wireframe=wire;va.render();ctx.wireframe=False
 img=Image.frombytes('RGB',fb.size,fb.read()).transpose(Image.Transpose.FLIP_TOP_BOTTOM).resize((w,h),Image.Resampling.LANCZOS)
 for x in [vb,ib,sv,va]:x.release()
 return img
def sheet(items,file,cols=4,w=285,h=330):
 out=Image.new('RGB',(cols*w,math.ceil(len(items)/cols)*h))
 for i,item in enumerate(items):out.paste(render(*item[:4],w,h,*item[4:]),(i%cols*w,i//cols*h))
 out.save(file)
if __name__=='__main__':
 sheet([('idle',.2,a,l) for a,l in [(0,0),(-1.36,0),(3.14,0),(-.53,4)]]+[(names[i],t,-1,0) for i,t in [(3,.25),(7,.25),(9,.3),(10,.7),(14,.5),(15,0),(17,.4),(19,1)]],'qa.jpg')

