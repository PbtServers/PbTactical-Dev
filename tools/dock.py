# PbTactical · MIT. Blender 4.3.2, from the project root.
import bpy as b, os, math as m, numpy as np
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
mats={}; batches={}
def material(name,color,met=.0,rough=.6):
 a=b.data.materials.new(name); a.use_nodes=True
 p=a.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=tuple((int(color[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
 p.inputs['Metallic'].default_value=met;p.inputs['Roughness'].default_value=rough
 mats[name]=a
for spec in [('iron','36434a',.67,.42),('zinc','a2a8a6',.72,.34),('concrete','bcb6a6'),('silo','e3e3da',.37,.35),('teal','276074',.47,.38),('rust','a1452d',.41,.4),('gold','e5a331',.38,.42),('tire','25282a'),('glass','526e82',.68,.16),('stripe','e2d9bf'),('roof','51616b',.42,.51),('wall','b8aea0'),('asphalt','77746d',0,.75)]:material(*spec)
def geo(k,pts,faces,r=0,smooth=0):
 v,f,sm=batches.setdefault((k,r),([],[],[]));u=len(v)
 v.extend(pts);f.extend([tuple(u+i for i in face) for face in faces]);sm.extend([i<smooth for i in range(len(faces))])
def loft(k,layers,r=0):
 n=len(layers[0]);h=len(layers)
 faces=[tuple(reversed(range(n))),tuple(range((h-1)*n,h*n))]
 for j in range(h-1):
  for i in range(n):
   a=j*n+i;c=j*n+(i+1)%n;faces.append((a,c,c+n,a+n))
 geo(k,sum(layers,[]),faces,r)
def slab(k,x,y,z,w,d,h,r=0):
 loft(k,[[(x+w*i*.5,y+d*j*.5,z+h*t*.5) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for t in [-1,1]],r)
def pipe(k,a,c,r,n=10):
 q=(Vector(c)-Vector(a)).to_track_quat('Z','Y')
 vs=[Vector(p)+q@Vector((r*m.cos(i*m.tau/n),r*m.sin(i*m.tau/n),0)) for p in (a,c) for i in range(n)]
 geo(k,vs,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]+[tuple(reversed(range(n))),tuple(range(n,2*n))],0,n)
def cargo(x,y,k):
 slab(k,x,y,1.4,4.87,2.84,2.7,.035)
 for i in [-1,1]:
  for h in [.075,2.725]:slab(k,x,y+1.433*i,h,4.98,.129,.15,.014)
  for j in [-1,1]:
   slab(k,x+j*2.424,y+i*1.418,1.4,.15,.16,2.77,.018)
   for h in [.074,2.726]:
    slab('iron',x+j*2.425,y+i*1.422,h,.156,.162,.148,.019)
    slab('tire',x+j*2.427,y+i*1.506,h,.085,.011,.05)
  for j in range(-9,10):
   u=x+j*.245
   loft(k,[[(u+dx,y+i*dy,h) for dx,dy in [(-.095,1.407),(.095,1.407),(.062,1.47),(-.062,1.47)]][::i] for h in [.17,2.63]],.009)
  for j in [-1,1]:
   v=y+.661*j
   slab(k,x+i*2.445,v,1.4,.057,1.29,2.63,.02)
   for h in range(5):slab(k,x+i*2.48,v,.45+h*.465,.04,1.23,.09,.013)
   for off in [-.426,.426]:
    pipe('zinc',(x+i*2.515,v+off,.11),(x+i*2.515,v+off,2.69),.026)
    for h in [.23,1.03,1.83,2.56]:slab('iron',x+i*2.52,v+off,h,.085,.099,.085)
    slab('zinc',x+i*2.55,v+off*.75,1.04,.04,.32,.045,.009)
  slab('stripe',x-1.68*i,y+i*1.48,2.21,.87,.012,.34)
  for j in range(7):slab('iron',x+i*(-2+j*.101),y+i*1.492,2.21,.057,.013,.21 if j%3 else .13)
  slab('gold',x+1.72*i,y+i*1.48,.46,.39,.01,.29)
def jersey(x,y):
 loft('concrete',[[(x+i*1.5,y+j*d,h) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for h,d in [(0,.64),(.18,.64),(.53,.44),(1.1,.37)]],.027)
 for i in [-1,1]:
  for u in [-1.23,1.23]:
   slab('gold',x+u,y+.414*i,.813,.226,.063,.272,.017)
   slab('tire',x+u,y+.449*i,.813,.213,.018,.062)
  for off in [-.8,.8]:
   slab('tire',x+off,y+.642*i,.064,.23,.012,.114)
   pipe('iron',(x+off,y-.04,1.097),(x+off,y+.04,1.097),.025)
for s in [-1,1]:
 for x,y in [(-6,-10),(11,-5),(4,-2)]:cargo(s*x,s*y,'teal' if s==1 else 'rust')
 for x,y in [(6,-13),(-12,-1),(-2,-6)]:jersey(x*s,y*s)
 slab('wall',0,22*s,3,35,1,6)
 slab('concrete',17*s,0,3,1,44,6)
 for x in [-12,-6,0,6,12]:
  slab('iron',x,21.42*s,3,.18,.18,6)
  slab('iron',16.43*s,x,3,.18,.19,6)
 for i in [-1,1]:
  x=i*8
  slab('roof',x,21.39*s,1.999,5,.12,3.98)
  for j in range(23):slab('iron',x,21.304*s,.15+.166*j,4.94,.035,.038)
  for off in [-2.5,2.5]:
   slab('gold',x+off,21.24*s,1.12,.18,.18,2.24,.018)
   for h in range(4):slab('tire',x+off,21.23*s,.33+h*.48,.187,.2,.17)
  slab('iron',x,21.17*s,4.15,5.75,.65,.14)
  slab('stripe',x,21.14*s,4.054,2.1,.16,.055)
 for j in range(-12,13):
  slab('glass',j*1.31,21.436*s,5.17,1.24,.06,1.14)
  slab('glass',16.43*s,j*1.66,4.82,.065,1.56,1.69)
 for h in [4.58,5.18,5.77,6.01]:slab('iron',0,21.36*s,h,34,.111,.077)
 for h in [3.95,4.82,5.68,6.01]:slab('iron',16.34*s,0,h,.122,43,.09)
 for h in [2.91,3.34]:
  pipe('zinc',(16.28*s,-21,h),(16.28*s,21,h),.146,16)
  for j in range(-5,6):pipe('iron',(16.28*s,j*4-.05,h),(16.28*s,j*4+.05,h),.173)
 for x in [-9,9]:slab('gold',x,s*11,.005,.112,21,.008)
 for k in range(-4,5):slab('stripe',k*3.4,s*16,.006,1.7,.092,.008)
 for k in range(-2,3):
  v=k*8
  pipe('silo',(23*s,v,0),(23*s,v,11+k),3.49,40)
  for h in [7,9+k,11+k]:pipe('rust' if h==7 else 'zinc',(23*s,v,h),(23*s,v,h+.17),3.515,40)
  for i in range(20):
   t=i*m.pi/10
   x=23*s+3.46*m.cos(t);y=v+3.46*m.sin(t)
   pipe('iron',(x,y,11+k),(x,y,12+k),.031)
   pipe('iron',(x,y,12+k),(23*s+3.46*m.cos(t+.31416),v+3.46*m.sin(t+.31416),12+k),.04)
 # Grúa de celosía
 x=10*s;y=31*s
 for dx in [-1,1]:
  for dy in [-1,1]:
   pipe('gold',(x+dx,y+dy,0),(x+dx,y+dy,16),.16)
   for j in range(7):pipe('gold',(x+dx,y+dy,2*j),(x-dx,y+dy,2*j+2),.079)
 for h in [14.5,16]:
  pipe('gold',(x-15,y,h),(x+15,y,h),.16)
 for j in range(-14,15):pipe('gold',(x+j,y,14.5),(x+j+1,y,16),.074)
 slab('roof',x,y,13.55,3.1,3.1,1.74)
 slab('glass',x,y-1.55*s,13.64,2.85,.07,1.19)
 for dx in [-.37,.37]:pipe('iron',(x-10*s+dx,y,8),(x-10*s+dx,y,14.5),.044)
 slab('gold',x-10*s,y,8,.99,.43,.69)
for (key,r),(v,f,smooth) in batches.items():
 mesh=b.data.meshes.new(key);mesh.from_pydata(v,[],f);mesh.update()
 for poly,sm in zip(mesh.polygons,smooth):poly.use_smooth=sm
 mesh.materials.append(mats[key]);o=b.data.objects.new(key,mesh);b.context.collection.objects.link(o)
 if r:
  mod=o.modifiers.new('Edges','BEVEL');mod.width=r;mod.segments=2;mod.harden_normals=True
# Asfalto con charcos, granulado y juntas
b.ops.mesh.primitive_plane_add(size=44);ground=b.context.object;ground.name='Pavement';ground.data.materials.append(mats['asphalt'])
size=1024
rng=np.random.default_rng(1284)
def field(n):
 x=np.arange(size)/size*n;i=x.astype(int);t=x-i;t=t*t*(3-2*t)
 g=rng.normal(size=(n,n));q=g[:,i]*(1-t)+g[:,(i+1)%n]*t
 return q[i,:]*(1-t[:,None])+q[(i+1)%n,:]*t[:,None]
base=field(6)*.8+field(16)*.33+field(52)*.14+field(147)*.07
grain=rng.normal(size=(size,size))
wet=np.clip((base-.43)*17,0,1)
d=np.minimum(np.arange(size)%256,256-np.arange(size)%256)
seam=(np.minimum(d[:,None],d[None,:])<1.6)*.23
height=(field(84)*.09+grain*.08-seam)*(1-wet)
dx,dy=np.gradient(height)
def texture(name,channels,target):
 pix=np.ones((size,size,4),dtype='float32')
 for j,c in enumerate(channels):pix[:,:,j]=np.clip(c,0,1)
 im=b.data.images.new(name,width=size,height=size,alpha=False)
 if target!='Base Color':im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(pix.ravel());im.pack()
 nodes=mats['asphalt'].node_tree;tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 pin=nodes.nodes.get('Principled BSDF').inputs[target]
 if target=='Normal':
  norm=nodes.nodes.new('ShaderNodeNormalMap');nodes.links.new(tex.outputs['Color'],norm.inputs['Color']);nodes.links.new(norm.outputs[0],pin)
 else:nodes.links.new(tex.outputs['Color'],pin)
v=.52+.045*base+.1*grain-seam-.23*wet
texture('Deck',[v,v*.99,v*.95],'Base Color')
r=.82-.72*wet+.08*height
texture('Water',[r,r,r],'Roughness')
texture('Grain',[.5-dy,.5-dx,.99],'Normal')
for uv in ground.data.uv_layers.active.data:uv.uv*=5
b.ops.export_scene.gltf(filepath=os.path.abspath('art/dock.glb'),export_format='GLB',export_apply=True,export_yup=True,export_animations=False)
