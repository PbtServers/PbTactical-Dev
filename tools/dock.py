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
 slab('wall',0,32*s,3,55,1,6)
 slab('concrete',27*s,0,3,1,64,6)
 for x in range(-24,25,6):
  slab('iron',x,31.42*s,3,.18,.18,6)
  slab('iron',26.43*s,x,3,.18,.19,6)
 for i in [-1,1]:
  x=i*8
  slab('roof',x,31.39*s,1.999,5,.12,3.98)
  for j in range(23):slab('iron',x,31.304*s,.15+.166*j,4.94,.035,.038)
  for off in [-2.5,2.5]:
   slab('gold',x+off,31.24*s,1.12,.18,.18,2.24,.018)
   for h in range(4):slab('tire',x+off,31.33*s,.33+h*.48,.187,.2,.17)
  slab('iron',x,31.17*s,4.15,5.75,.65,.14)
  slab('stripe',x,31.14*s,4.054,2.1,.16,.055)
 for j in range(-19,20):
  slab('glass',j*1.31,31.436*s,5.17,1.24,.06,1.14)
  slab('glass',26.43*s,j*1.66,4.82,.065,1.56,1.69)
 for h in [4.58,5.18,5.77,6.01]:slab('iron',0,31.36*s,h,54,.111,.077)
 for h in [3.95,4.82,5.68,6.01]:slab('iron',26.34*s,0,h,.122,63,.09)
 for h in [2.91,3.34]:
  pipe('zinc',(26.28*s,-31,h),(26.28*s,31,h),.146,16)
  for j in range(-7,8):pipe('iron',(26.28*s,j*4-.05,h),(26.28*s,j*4+.05,h),.173)
 for x in [-9,9]:slab('gold',x,s*11,.005,.112,21,.008)
 for k in range(-4,5):slab('stripe',k*3.4,s*16,.006,1.7,.092,.008)
 for k in range(-2,3):
  v=k*8
  pipe('silo',(33*s,v,0),(33*s,v,11+k),3.49,40)
  for h in [7,9+k,11+k]:pipe('rust' if h==7 else 'zinc',(33*s,v,h),(33*s,v,h+.17),3.515,40)
  for i in range(20):
   t=i*m.pi/10
   x=33*s+3.46*m.cos(t);y=v+3.46*m.sin(t)
   pipe('iron',(x,y,11+k),(x,y,12+k),.031)
   pipe('iron',(x,y,12+k),(33*s+3.46*m.cos(t+.31416),v+3.46*m.sin(t+.31416),12+k),.04)
 # Grúa de celosía
 x=10*s;y=41*s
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
material('ochre','c78b31',.36,.51)
material('rubber','202123',.03,.82)
material('rim','565957',.68,.46)
material('reed','878549')
material('grass','526237')
material('sand','b8a571')
material('paint','874325',.26,.68)
material('red','912a21',.36,.27)
rng=np.random.default_rng(907)
def lift(x,y):
 def rect(k,a,c,z,w,d,h,r=0):slab(k,x+a,y+c,z,w,d,h,r)
 def line(k,a,z,r,n=10):pipe(k,(x+a[0],y+a[1],a[2]),(x+z[0],y+z[1],z[2]),r,n)
 rect('iron',0,0,.39,1.3,2.4,.34,.06)
 rect('ochre',0,.26,.655,1.39,1.92,.48,.075)
 rect('ochre',0,1.02,.756,1.47,.66,.85,.155)
 rect('tire',0,1.342,.785,1.04,.04,.36,.016)
 for h in range(6):rect('rim',0,1.367,.65+h*.053,.96,.024,.016)
 rect('rubber',0,.19,.963,.58,.64,.15,.057)
 rect('rubber',0,.453,1.205,.59,.185,.615,.078)
 rect('iron',0,-.655,.93,1.16,.33,.32,.052)
 line('iron',(-.25,-.59,.98),(-.25,-.41,1.33),.034)
 for j in range(24):
  a=j*m.tau/24;d=(j+1)*m.tau/24
  line('rubber',(-.25+.216*m.cos(a),-.41+.2*m.sin(a),1.33-.081*m.sin(a)),(-.25+.216*m.cos(d),-.41+.2*m.sin(d),1.33-.081*m.sin(d)),.017)
 for j in range(3):
  line('rim',(.223+j*.088,-.61,1.07),(.223+j*.088,-.47,1.4-j*.048),.011)
  line('rubber',(.223+j*.088,-.47,1.39-j*.048),(.223+j*.088,-.47,1.445-j*.048),.025)
 for i in [-1,1]:
  for v,r in [(-.802,.407),(.84,.338)]:
   line('rubber',(i*.515,v,r),(i*.842,v,r),r,32)
   for j in range(24):
    a=j*m.tau/24
    line('tire',(i*.541,v+(r-.012)*m.cos(a),r+(r-.012)*m.sin(a)),(i*.813,v+(r-.012)*m.cos(a),r+(r-.012)*m.sin(a)),.024,6)
   for a,c,rad,k in [(.842,.856,.71,'rim'),(.856,.868,.58,'iron'),(.868,.883,.42,'ochre'),(.883,.904,.21,'rim')]:
    line(k,(i*a,v,r),(i*c,v,r),r*rad,24)
   for j in range(6):
    a=j*m.tau/6;q=v+r*.31*m.sin(a);w=r+r*.31*m.cos(a)
    line('zinc',(i*.88,q,w),(i*.901,q,w),.019,6)
  rect('ochre',.66*i,-.782,.883,.44,1,.086,.029)
  rect('iron',.699*i,0,.54,.04,.557,.278)
  for j in range(4):rect('rim',.73*i,0,.43+j*.065,.026,.495,.026)
  line('iron',(i*.574,-.799,.9),(i*.574,-.633,2.204),.045)
  line('iron',(i*.574,.84,.99),(i*.574,.675,2.204),.047)
  rect('iron',i*.584,.02,2.204,.098,1.55,.105,.015)
  rect('iron',i*.508,-.754,2.118,.224,.189,.135,.021)
  rect('stripe',i*.508,-.853,2.118,.18,.018,.104)
  rect('red',i*.54,1.324,.979,.165,.027,.093)
  rect('iron',i*.51,-1.167,1.35,.107,.173,2.59,.012)
  rect('zinc',i*.445,-1.23,1.334,.043,.082,2.39)
  line('rim',(i*.32,-1.156,.25),(i*.32,-1.156,1.69),.065)
  line('zinc',(i*.32,-1.156,1.69),(i*.32,-1.156,2.56),.034)
  rect('iron',i*.375,-1.355,.446,.14,.093,.809,.01)
  rect('rim',i*.375,-1.964,.066,.132,1.224,.073,.018)
  for k in range(9):rect('paint',i*.698,rng.uniform(-.45,.49),rng.uniform(.72,.843),.012,.03,.021)
 for j in range(7):rect('iron',0,-.66+j*.22,2.2,1.19,.084,.085,.011)
 for z in [.26,.724,2.58]:rect('iron',0,-1.25,z,1.205,.148,.14,.013)
 line('ochre',(.44,.55,2.235),(.44,.55,2.395),.078,16)
 line('iron',(-.55,1.1,1.05),(-.55,1.1,1.8),.05)
 line('rim',(-.55,1.1,1.78),(-.55,1.18,1.9),.041)
lift(-10,-5.7)
# Tufts beside walls and machinery
for side in [-1,1]:
 for j in range(57):
  x=side*rng.uniform(25.96,26.33);y=rng.uniform(-20,20)
  if j<17: x=rng.uniform(-15,15);y=side*rng.uniform(30.8,31.3)
  if side==-1 and j<8: x=rng.uniform(-10.8,-9.2);y=rng.uniform(-5,-4.32)
  for n in range(17):
   a=rng.uniform(0,m.tau);u=x+rng.uniform(-.14,.14);v=y+rng.uniform(-.14,.14);h=rng.uniform(.09,.49);d=h*.63
   w=rng.uniform(.008,.028);dx=m.cos(a);dy=m.sin(a)
   geo(['reed','grass','sand'][n%3],[(u-dy*w,v+dx*w,.004),(u+dy*w,v-dx*w,.004),(u+d*dx*.32,v+d*dy*.32,h*.65),(u+d*dx,v+d*dy,h),(u+d*dx*.32+dy*w*.63,v+d*dy*.32-dx*w*.63,h*.65)],[(0,1,2),(1,4,2),(2,4,3)])
 for j in range(150):
  x=side*rng.uniform(24,26.4);y=rng.uniform(-21,21)
  slab('concrete',x,y,.013,rng.uniform(.014,.099),rng.uniform(.022,.082),rng.uniform(.009,.058))
 # Pitched service workshops
 for center in [-10,10]:
  y=side*36
  slab('concrete',center,y,4.4,10,7,8.8)
  for j in range(11):
   slab('glass',center-4.45+j*.89,y-side*3.54,7.36,.806,.107,1.54)
  for h in [6.53,7.32,8.16]:slab('iron',center,y-side*3.62,h,10,.11,.08)
  for dx in [-1,1]:
   for k in range(8):
    pipe('iron',(center+dx*5.4,y-3.5+k,8.68),(center,y-3.5+k,10.38),.084)
   geo('roof',[(center+dx*5.5,y-3.8,8.7),(center+dx*5.5,y+3.8,8.7),(center,y+3.8,10.4),(center,y-3.8,10.4)],[(0,1,2,3)])
  for k in [-1,1]:geo('wall',[(center-5,y+k*3.5,8.8),(center+5,y+k*3.5,8.8),(center,y+k*3.5,10.38)],[(0,1,2)])
  pipe('iron',(center+2,y,9),(center+2,y,11.44),.295,18)
  pipe('rust',(center+2,y,11.21),(center+2,y,11.5),.34,18)

# Covered service lanes, tank farm and approach to the loading bays
for s in [-1,1]:
 for x,y in [(19,-14),(13,20),(-7,23),(17,7),(-21,24)]:
  cargo(s*x,s*y,'rust' if s>0 else 'teal')
 for x,y in [(12,-18),(-15,-12),(3,21),(21,17),(-17,2)]:
  jersey(x*s,y*s)
 for i in [-1,1]:
  x=19*s+i*3.1
  for y in [-9,-3,3,9]:
   slab('iron',x,y,2.38,.22,.24,4.76,.014)
   slab('gold',x,y,.54,.28,.29,1.08,.018)
   for h in [.26,.63,.94]:slab('tire',x,y,h,.29,.3,.11)
   pipe('iron',(x,y,3.54),(x-i*1.35,y,4.63),.066)
   slab('iron',19*s,y,4.62,7.3,.16,.22)
  slab('iron',x,0,4.49,.18,19.5,.23)
  slab('stripe',x,0,.009,.069,19,.006)
 for j in range(32):
  slab('roof',19*s-3.66+.236*j,0,4.81,.238,19.94,.09)
  slab('zinc',19*s-3.66+.236*j,0,4.87,.043,20,.065)
 for y in [-6,0,6]:
  slab('iron',19*s,y,4.51,2.5,.39,.18)
  slab('stripe',19*s,y,4.404,2.4,.28,.04)
 for x,y in [(22,-20),(16,-23),(-3,-25)]:
  x*=s;y*=s
  pipe('concrete',(x,y,0),(x,y,.28),2.24,40)
  pipe('silo',(x,y,.27),(x,y,5.86),2.05,48)
  for h in [.41,2.5,4.81,5.88]:pipe('rust' if h==4.81 else 'iron',(x,y,h),(x,y,h+.12),2.079,48)
  for j in range(24):
   a=j*m.tau/24;d=(j+1)*m.tau/24
   u=x+1.94*m.cos(a);v=y+1.94*m.sin(a)
   pipe('iron',(u,v,6),(u,v,6.91),.028)
   for h in [6.46,6.91]:pipe('gold',(u,v,h),(x+1.94*m.cos(d),y+1.94*m.sin(d),h),.027)
  for i in [-1,1]:pipe('iron',(x+i*.26,y+.001+2.17,0),(x+i*.26,y+2.17,6.8),.032)
  for j in range(22):pipe('zinc',(x-.26,y+2.17,.23+j*.3),(x+.26,y+2.17,.23+j*.3),.024)
 for j in range(15):
  slab('stripe',s*24.46,-28+j*4,.006,.12,2,.006)
  slab('gold',-23+j*3.25,s*28,.007,1.67,.11,.007)

for (key,r),(v,f,smooth) in batches.items():
 mesh=b.data.meshes.new(key);mesh.from_pydata(v,[],f);mesh.update()
 for poly,sm in zip(mesh.polygons,smooth):poly.use_smooth=sm
 mesh.materials.append(mats[key]);o=b.data.objects.new(key,mesh);b.context.collection.objects.link(o)
 if r:
  mod=o.modifiers.new('Edges','BEVEL');mod.width=r;mod.segments=2;mod.harden_normals=True
# Asfalto con charcos, granulado y juntas
b.ops.mesh.primitive_plane_add(size=64);ground=b.context.object;ground.name='Pavement';ground.data.materials.append(mats['asphalt'])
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
for uv in ground.data.uv_layers.active.data:uv.uv*=7
b.ops.export_scene.gltf(filepath=os.path.abspath('art/dock.glb'),export_format='GLB',export_apply=True,export_yup=True,export_animations=False)
