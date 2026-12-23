import numpy as np, math, json
from math import sin,cos,pi,sqrt
V=lambda *a:np.array(a,float)
I=np.eye(3)
def X(t):return np.array([[1,0,0],[0,cos(t),-sin(t)],[0,sin(t),cos(t)]])
def Y(t):return np.array([[cos(t),0,sin(t)],[0,1,0],[-sin(t),0,cos(t)]])
def Z(t):return np.array([[cos(t),-sin(t),0],[sin(t),cos(t),0],[0,0,1]])
def unit(x):return x/max(np.linalg.norm(x),1e-8)
def frame(z,x):
 z=unit(z);y=unit(np.cross(z,x));return np.array([np.cross(y,z),y,z]).T
def transform(p,r=I):
 m=np.eye(4);m[:3,:3]=r;m[:3,3]=p;return m
def point(m,*p):return m[:3,3]+m[:3,:3]@V(*p)
bones={}
def bone(name,parent,p):bones[name]=(parent,V(*p))
for b,a,z in [('root','',0),('pelvis','root',835),('spine','pelvis',930),('chest','spine',1080),('neck','chest',1320),('head','neck',1380)]:bone(b,a,(0,0,z))
sides=[(-1,'_l'),(1,'_r')]
for s,k in sides:
 for b,a,x,z in [('clavicle','chest',45,1280),('upper_arm','clavicle'+k,207,1280),('forearm','upper_arm'+k,207,997),('hand','forearm'+k,207,742),('thigh','pelvis',103,835),('calf','thigh'+k,103,445),('foot','calf'+k,103,75)]:
  bone(b+k,a,(s*x,0,z))
 bone('toes'+k,'foot'+k,(s*103,103,38))
 for i,f in enumerate(['index','middle','ring','little','thumb']):
  bone(f+k,'hand'+k,(s*207,44,742+31-i*21 if i<4 else 778))
 bone('weapon_socket_r' if s>0 else 'weapon_support_l','hand'+k,(207*s,65,742))
for s,k in sides:
 for i,f in enumerate(['index','middle','ring','little']):bone(f+'_tip'+k,f+k,(s*231,84-i*2,773-i*21))
palettes=['9d8060 625039 b09875 555435 282729 998262','343944 22252e 474c54 494d53 181a20 262b33','717c85 4a525d 8c969b 252934 23252c 444b53','727647 474d33 89865a 513e32 45332b 656739','414857 252933 596677 323534 222730 332623']
def build(look,prop=None):
 global verts,faces,weights,colors
 verts=[];faces=[];weights=[];colors=[]
 cloth,dark,light,vest,boot,helm=palettes[look].split()
 rubber='202126';web='393932';edge='82765a';metal='747879';glove='806a50' if look==0 else '43464a'
 def mesh(b,c,rings):
  n=len(rings[0]);base=len(verts)
  for j,ring in enumerate(rings):
   idx=len(verts)
   for p in ring:
    verts.append(p);colors.append(c);weights.append(b[j] if isinstance(b,list) else b)
   if j:
    for i in range(n):
     a=idx+i;d=idx+(i+1)%n;faces.extend([(a-n,d-n,d),(a-n,d,a)])
  for i in range(1,n-1):faces.extend([(base,base+i+1,base+i),(idx,idx+i,idx+i+1)])
 def loft(b,c,x,y,rows,n=10):
  mesh(b,c,[[V(x+w*cos(a),y+d*sin(a)+(r[3] if len(r)>3 else 0),z) for a in (np.arange(n)+.5)*2*pi/n] for r in rows for z,w,d in [r[:3]]])
 def box(b,c,p,size,r=I,t=.17):
  w,d,h=V(*size)/2;u=min(w,d)*min(t*2,.75);v=min(h*.38,u)
  mesh(b,c,[[V(*p)+r@V(x*m,y*m,z) for x,y in [(w-u,d),(-w+u,d),(-w,d-u),(-w,-d+u),(-w+u,-d),(w-u,-d),(w,-d+u),(w,d-u)]] for z,m in [(-h,.86),(-h+v,1),(h-v,1),(h,.86)]])
 def tube(b,c,p,q,r,n=7):
  z=unit(V(*q)-V(*p));R=frame(z,I[0] if abs(z[0])<.8 else I[1])
  mesh(b,c,[[V(*o)+R@V(r*cos(a),r*sin(a),0) for a in np.arange(n)*2*pi/n] for o in (p,q)])
 if prop:
  steel='34383b';ink='15181c'
  if prop in ['rifle','pistol']:
   box('gun',ink,(0,0,-3),(36,43,120),X(-.09))
   if prop=='rifle':
    box('gun',steel,(0,53,67),(58,252,79))
    box('gun',ink,(0,252,78),(50,173,55))
    for i in range(7):box('gun','4d504e',(0,185+i*22,76),(54,10,51))
    box('gun',ink,(0,-93,72),(43,61,38));box('gun',steel,(0,-121,50),(55,43,103))
    tube('gun',ink,(0,317,77),(0,494,77),15,10);tube('gun',steel,(0,425,77),(0,530,77),24,10)
    box('gun',ink,(0,43,117),(36,85,24))
    tube('gun',steel,(0,5,142),(0,98,142),27,10)
    box('gun',steel,(0,196,18),(33,42,91))
    box('slide',metal,(-35,0,0),(21,31,14))
    box('mag',steel,(0,0,0),(36,65,153));box('mag',ink,(0,0,-69),(42,70,21))
   else:
    box('gun',steel,(0,64,51),(36,186,26))
    box('slide',ink,(0,61,0),(42,200,40))
    box('slide',metal,(0,148,23),(8,12,11))
    for i in range(5):box('slide',steel,(0,-22+i*9,0),(45,4,33))
    tube('gun',ink,(0,140,82),(0,175,82),13)
    box('mag',steel,(0,0,0),(27,32,110));box('mag',ink,(0,0,-51),(37,45,14))
  if prop=='grenade':
   loft('grenade',vest,0,0,[(-49,20,20),(-31,36,36),(18,36,36),(39,23,23),(50,14,14)])
   box('grenade',metal,(0,0,54),(33,37,12))
  if prop!='grenade':
   ids=[j for j,v in enumerate(weights) if v=='mag'];offset=len(verts)-ids[0]
   faces.extend([tuple(j+offset for j in f) for f in faces if f[0] in ids])
   for j in ids:verts.append(verts[j]);colors.append(colors[j]);weights.append('spent')
  return verts,faces,weights,colors
 loft(['pelvis','pelvis',{'spine':.4,'pelvis':.6},'spine',{'spine':.4,'chest':.6},'chest','chest','chest'],cloth,0,0,[(775,151,90),(835,192,122),(910,166,111),(955,153,104),(1040,166,110),(1190,193,123),(1270,197,111),(1320,108,88)],14)
 loft('pelvis',vest,0,0,[(870,188,125),(932,182,123)],16)
 box('pelvis',rubber,(0,126,902),(87,20,48));box('pelvis',metal,(0,138,902),(57,9,34))
 loft('chest',vest,0,0,[(980,170,135),(1020,185,144),(1210,207,148),(1260,174,141),(1300,134,110)],12)
 box('chest',web,(0,-139,1121),(267,54,256))
 box('chest',vest,(0,-168,1121),(228,27,215))
 for z in range(1040,1201,35):box('chest',web,(0,-184,z),(201,9,15))
 for i in range(-2,3):
  x=i*56;y=156-i*i*6
  box('chest',dark,(x,y,1065),(53,54,138));box('chest',vest,(x,y+10,1120),(48,42,77))
  box('chest',edge,(x,y+29,1080),(47,10,25));box('chest',web,(x,y+30,1137),(36,8,14))
 box('chest',web,(0,148,1218),(151,20,47))
 for i in range(3):box('chest','beaa7c',((i-1)*26,159,1218),(14,7,24),Y(.34))
 loft('neck',rubber,0,0,[(1290,83,79),(1380,89,81),(1430,80,76)])
 loft('chest',dark,0,0,[(1281,116,107),(1324,122,109),(1358,105,97)])
 if look==4:box('chest',cloth,(0,-119,1285),(243,139,155),X(.28),.32)
 h='head'
 loft(h,'2d2b29',0,0,[(1354,62,70,26),(1382,88,98,15),(1450,107,111),(1520,105,113),(1570,91,94)],14)
 loft(h,rubber,0,72,[(1364,60,51),(1401,87,73),(1447,91,74),(1473,45,66)],10)
 box(h,'393a37',(0,141,1411),(81,28,60),X(-.21))
 for z in [1395,1408,1421]:box(h,'101318',(0,156,z),(57,7,6))
 loft(h,helm,0,-6,[(1495,131,147),(1547,128,143),(1586,113,124),(1614,78,92),(1630,38,45)],16)
 if look!=4:
  loft(h,web,0,-6,[(1490,134,150),(1509,134,150)],16)
  box(h,web,(0,139,1554),(48,28,77),X(.26));box(h,rubber,(0,158,1558),(29,29,35))
 else:
  for i in range(-3,4):box(h,'241f1f',(i*28,101-abs(i)*8,1542),(38,64,88),Y(i*.13))
 for s,k in sides:
  box(h,rubber,(s*49,112,1480),(106,51,75),Z(-s*.26),.32)
  box(h,'49565a',(s*49,135,1480),(89,29,54),Z(-s*.26),.36)
  box(h,'849898',(s*50,150,1493),(62,4,6),Z(-s*.26))
  if look!=4:
   box(h,web,(s*122,-16,1527),(18,135,34),X(.06))
   for j in range(4):box(h,helm,(s*133,-63+j*29,1527),(10,13,21))
  box(h,vest,(s*119,-5,1454),(42,92,116),X(.12),.29)
  box(h,web,(s*139,-5,1454),(17,64,78))
  tube(h,web,(s*119,31,1423),(s*61,124,1374),9)
  box('chest',web,(s*127,92,1261),(56,69,135),X(.49))
  box('pelvis',dark,(s*176,33,887),(59,102,99))
  for i in [1,2]:box('pelvis',web,(s*i*63,123-i*i*8,904),(19,28,62),Z(-s*i*.22))
  x=s*103;a='thigh'+k;b='calf'+k;f='foot'+k
  loft([b]*5+[{a:.28,b:.72},{a:.57,b:.43},{a:.84,b:.16}]+[a]*4+[{a:.78,'pelvis':.22}],cloth,x,0,[(172,65,68),(224,75,76),(243,69,73),(315,80,83,-9),(378,71,71),(415,76,75),(446,79,81),(480,83,82),(522,79,81),(555,85,94),(678,93,102),(777,99,104),(854,90,88)],10)
  box('pelvis',web,(s*143,86,887),(32,54,83),Z(-s*.61))
  box(a,dark,(x+s*79,0,642),(50,141,176),X(-.09))
  box(a,light,(x+s*102,0,694),(19,147,57),X(-.09))
  for z,B in [(385,b),(508,a)]:loft(B,web,x,0,[(z-13,83,87),(z+13,83,87)])
  box(b,web,(x,67,443),(143,83,169),I,.32);box(b,vest,(x,100,443),(115,45,139),I,.34)
  loft(b,boot,x,0,[(68,61,62),(138,69,72),(200,71,73)],10)
  for z in [112,138,164]:box(b,web,(x,65,z),(80,22,12))
  box(f,rubber,(x,45,18),(144,263,36),I,.29)
  box(f,boot,(x,45,59),(139,254,75),I,.36)
  box(f,web,(x,142,62),(138,67,65),I,.38)
  for j in range(3):box(f,rubber,(x,81+j*20,99-j*.45),(97,10,10))
  box(f,boot,(x,6,93),(132,160,82),X(-.23))
  if look==4:box(f,'b0aea4',(x,45,32),(146,260,18))
  x=s*207;a='upper_arm'+k;b='forearm'+k;w='hand'+k
  loft([b]*4+[{a:.27,b:.73},{a:.6,b:.4},{a:.89,b:.11}]+[a]*4+[{a:.7,'clavicle'+k:.3}],cloth,x,0,[(731,43,44),(789,51,49),(865,61,64),(937,66,65),(972,58,58),(999,60,61),(1040,64,68),(1126,72,75),(1210,79,81),(1276,78,79),(1323,60,59),(1340,33,36)])
  loft(b,dark,x,0,[(741,52,53),(783,56,55)])
  box(a,dark,(x+64*s,0,1182),(40,110,136))
  loft(a,dark,x,0,[(1088,74,74),(1103,75,77)])
  box(a,web,(x+84*s,0,1193),(9,77,52))
  box(b,web,(x,-43,968),(96,57,109),I,.32)
  # Palm wraps behind the grip. Keep the centre hollow for the weapon.
  box(w,glove,(x+s*9,9,742),(69,53,91),I,.33)
  box(w,glove,(x+s*33,52,742),(31,55,86),Y(.09*s)@Z(.08*s),.27)
  box(w,dark,(x+s*43,39,742),(20,57,73))
  for i,name in enumerate(['index','middle','ring','little']):
   z=773-i*21;B=name+k
   tube(B,dark,(x+s*32,57,z),(x+s*32,70,z),10,6)
   reach=[108,105,100,95][i]
   tube(B,glove,(x+s*32,49,z),(x+s*26,reach,z),10)
   B=name+'_tip'+k
   tube(B,glove,(x+s*27,reach-2,z),(x-s*20,reach,z-3),10)
   tube(B,glove,(x-s*18,reach,z-3),(x-s*26,reach-23,z-4),9)
  tube('thumb'+k,glove,(x,14,763),(x-32*s,37,774),14)
  tube('thumb'+k,glove,(x-32*s,35,774),(x-32*s,78,775),12)
 return verts,faces,weights,colors

