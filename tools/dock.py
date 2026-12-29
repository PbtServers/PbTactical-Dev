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
for spec in [('iron','36434a',.67,.42),('zinc','a2a8a6',.72,.34),('concrete','a29c90'),('silo','b5b8b2',.21,.65),('teal','276074',.47,.38),('rust','a1452d',.41,.4),('gold','e5a331',.38,.42),('tire','25282a'),('glass','526e82',.68,.16),('stripe','e2d9bf'),('roof','51616b',.42,.51),('wall','a69f93'),('asphalt','77746d',0,.75)]:material(*spec)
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
 for x,y in [(14,-18),(-15,-12),(3,21),(21,17),(-17,2)]:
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

# The same wall schedule drives geometry and server collisions.
import json
shell=[]
material('enamel','295361',.25,.48)
material('amber','e28c36',.32,.42)
material('tile','716e66',0,.63)
material('lamp','fef4d4',0,.35)
lamp=mats['lamp'].node_tree.nodes.get('Principled BSDF')
lamp.inputs['Emission Color'].default_value=(1,.84,.57,1)
lamp.inputs['Emission Strength'].default_value=3
def hall(side):
 x=11*side;y=-13*side
 trim='enamel' if side>0 else 'rust'
 def piece(k,u,v,z,w,d,h,solid=False,r=0):
  slab(k,x+u,y+v,z,w,d,h,r)
  if solid:shell.append([[x+u,z,-y-v],[w,h,d],'concrete' if k in ['wall','concrete'] else 'metal'])
 def tube(k,a,c,r):
  pipe(k,(x+a[0],y+a[1],a[2]),(x+c[0],y+c[1],c[2]),r,12)
 piece('tile',0,0,.009,5.86,6.85,.016)
 piece('roof',0,0,3.8,6.52,7.56,.2,True)
 for j in range(25):piece('zinc',-3+j*.25,0,3.94,.04,7.51,.09)
 for j in range(-4,5):piece('iron',j*.62,0,.019,.008,6.83,.002)
 for j in range(-5,6):piece('iron',0,j*.62,.019,5.83,.008,.002)
 for i in [-1,1]:
  # Passage through both ends and open observation windows on both sides.
  for k in [-1,1]:
   piece('wall',2.1*k,3.5*i,1.35,1.8,.22,2.7,True)
   piece(trim,2.1*k,3.5*i,.49,1.8,.246,.98)
   piece('concrete',3*i,2.43*k,1.85,.22,2.36,3.7,True)
   piece(trim,3*i,2.43*k,.49,.25,2.36,.98)
   piece('iron',1.22*k,3.5*i,1.36,.119,.37,2.72)
   for j in range(6):
    piece('gold' if j%2 else 'tire',1.23*k,3.5*i,.14+.235*j,.132,.38,.225)
   piece('iron',3*i,1.26*k,1.88,.27,.078,1.58)
   tube('zinc',(2.74*k,3.7*i,.09),(2.74*k,3.7*i,3.76),.064)
   for h in [.26,1.43,2.79]:tube('iron',(2.74*k,3.7*i,h),(2.74*k,3.7*i,h+.057),.084)
  piece('wall',0,3.5*i,3.2,6,.22,1,True)
  piece(trim,0,3.5*i,3.28,5.9,.26,.66)
  piece('iron',0,3.5*i,2.73,2.6,.41,.13)
  piece('concrete',3*i,0,.55,.22,2.5,1.1,True)
  piece(trim,3*i,0,.49,.25,2.51,.98)
  piece('concrete',3*i,0,3.16,.22,2.5,1.08,True)
  piece('zinc',3*i,0,1.1,.42,2.73,.076,False,.012)
  piece('iron',3*i,0,2.62,.31,2.62,.089)
  for j in range(4):piece('iron',3*i,0,2.74+j*.082,.28,2.58,.032)
  piece('iron',0,3.78*i,3.04,3.03,.47,.12)
  piece('lamp',0,3.81*i,2.97,1.46,.11,.027)
  piece('iron',0,1.65*i,3.54,5.83,.18,.24)
  piece('iron',0,1.65*i,3.33,2.65,.36,.15)
  for j in [-1,1]:piece('lamp',0,1.65*i+j*.095,3.24,2.55,.069,.056)
  for j in range(3):tube('amber' if j==1 else 'iron',(i*(2.27+j*.18),-3.39,3.32),(i*(2.27+j*.18),3.39,3.32),.059)
  piece('gold',1.14*i,0,.021,.054,6.84,.002)
  # Service cabinets with breaker panels, slotted vents, latches and gauges
  for j in range(3):
   v=i*(1.71+j*.604);u=i*2.52
   piece('iron',u,v,1.04,.68,.59,2.08,True,.022)
   piece('roof',u-i*.35,v,1.05,.043,.55,1.92,False,.011)
   for k in range(7):piece('tire',u-i*.38,v,.27+k*.043,.025,.39,.02)
   piece('tire',u-i*.384,v,1.52,.04,.41,.38)
   for k in range(3):
    a=v-.123+k*.12
    tube(['red','gold','lamp'][k],(u-i*.41,a,1.48),(u-i*.432,a,1.48),.032)
   piece('stripe',u-i*.41,v,1.617,.023,.31,.069)
   piece('zinc',u-i*.4,v+.18,1.06,.051,.035,.23,False,.012)
   tube('iron',(u,v,2.07),(u,v,3.31),.038)
  # Low workbench under the aperture.
  piece('iron',2.49*i,0,.437,.75,2.12,.87,True,.015)
  piece('zinc',2.49*i,0,.9,.82,2.21,.06,False,.012)
  for j in range(3):
   for k in range(3):
    piece(trim,2.11*i,(j-1)*.674,.22+k*.24,.026,.64,.217)
    piece('zinc',2.08*i,(j-1)*.674,.27+k*.24,.056,.28,.029)
for side in [-1,1]:hall(side)
with open('scripts/world/halls.json','w') as f:json.dump(shell,f,indent=None,separators=(',',':'))

# Coastal skyline and foliage. A separate seed preserves the original deck.
rng=np.random.default_rng(864)
for key,tone in [('limestone','b5a992'),('clay','924f3f'),('bark','564935'),('pine','344835'),('sage','657044'),('olive','495a31'),('leaf','78844e')]:
 material(key,tone,0,.91)
def crown(x,y,z,r,h):
 # Irregular conifer canopy with a staggered perimeter at each level.
 n=13
 rings=[]
 for k in range(13):
  t=k/12
  radius=r*(.78+.4*m.sin(t*m.pi))*(1-t**2.5)**.58
  ring=[]
  for j in range(n):
   a=m.tau*(j+.5*(k%2))/n
   d=radius*rng.uniform(.78,1.18)
   ring.append((x+d*m.cos(a),y+d*m.sin(a),z+h*t+rng.uniform(-.16,.16)))
  rings.append(ring)
 for k in range(12):
  for j in range(n):
   q=(j+1)%n
   geo(rng.choice(['pine','pine','olive','sage'] if k>5 else ['pine','olive','pine']),[rings[k][j],rings[k][q],rings[k+1][q],rings[k+1][j]],[(0,1,2),(0,2,3)])
def bush(x,y,h):
 for j in range(8):
  a=j*2.39
  top=Vector((x+.41*h*m.cos(a),y+.41*h*m.sin(a),h*rng.uniform(.46,1.04)))
  start=Vector((x,y,.016))
  pipe('bark',start,top,.009,5)
  for k in range(9):
   mid=start.lerp(top,.23+.091*k)
   t=a+k*2.4;d=Vector((m.cos(t),m.sin(t),rng.uniform(.24,1.35)))*h*.19
   w=Vector((-d.y,d.x,.01))*.26
   tip=mid+d;v=mid+d*.55
   geo(rng.choice(['olive','leaf','sage','reed']),[mid,v+w,tip,v-w,v+Vector((0,0,.021))],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)])
for s in [-1,1]:
 for j in range(21):
  x=-29+2.9*j
  y=s*rng.uniform(33,34)
  pipe('bark',(x,y,0),(x,y,6),.151)
  crown(x,y,3.8,rng.uniform(.62,1.27),rng.uniform(4.4,8.35))
 for j in range(12):
  x=-48+j*8.6
  y=s*rng.uniform(49,62)
  height=rng.uniform(10.3,20)
  slab('limestone' if j%3 else 'wall',x,y,height*.5,8,7.3,height)
  slab('clay',x,y,height,8.4,7.7,.39)
  slab('concrete',x+2,y,height+.8,2.4,3.1,1.44)
  for k in range(4):
   for i in range(4):
    slab('roof',x-2.85+k*1.88,y-s*3.67,height-1.6-i*2.6,.89,.12,1.47)
    slab('limestone',x-2.85+k*1.88,y-s*3.78,height-2.36-i*2.6,1.15,.35,.094)
  pipe('iron',(x-2,y,height),(x-2,y,height+3.46),.046)
  for k in range(3):pipe('iron',(x-2.74,y,height+3-k*.22),(x-1.26,y,height+3-k*.22),.022)
 for j in range(18):
  bush(s*25.99,rng.uniform(-29,29),rng.uniform(.43,1.19))
 for j in range(10):
  bush(rng.uniform(-22,22),30.96*s,rng.uniform(.38,.93))
 for u,v in [(8.7,-9.01),(13.67,-9.02),(13.74,-16.97),(8.36,-16.98),(16.23,-22.05),(21.64,-17.5)]:
  bush(s*u,s*v,rng.uniform(.48,.78))
 # Twin rooftop heat exchangers with circular fan grilles and conduits
 for j in [-1,1]:
  x=11*s+1.94*j;y=-13*s
  slab('roof',x,y,4.06,1.52,2.43,.2)
  slab('zinc',x,y,4.47,1.38,2.32,.81,.032)
  for i in [-1,1]:
   v=y+i*.55
   pipe('tire',(x,v,4.87),(x,v,4.91),.49,28)
   pipe('iron',(x,v,4.91),(x,v,4.96),.105,18)
   for k in range(12):
    a=k*m.pi/6
    pipe('zinc',(x,v,4.949),(x+.48*m.cos(a),v+.48*m.sin(a),4.933),.013,5)
   for k in range(9):slab('iron',x,y+i*1.168,4.21+.066*k,1.12,.048,.031)
   for k in range(14):slab('iron',x+i*.7,y,4.16+.047*k,.035,2.12,.022)
  for k in range(2):
   pipe('iron',(x,y+1.22,4.39+k*.16),(x,y+2.4,4.39+k*.16),.054)
   pipe('iron',(x,y+2.4,4.39+k*.16),(x,y+2.4,3.94),.053)

# Cable handling pads and reusable drum pallets
material('oak','967044',0,.86)
material('ash','b89967',0,.82)
material('tar','242b31',.08,.56)
def cable_pad(x,y):
 for z in [.02,1.22]:
  pipe('oak',(x,y,z),(x,y,z+.09),.87,48)
  pipe('iron',(x,y,z+.09),(x,y,z+.105),.203,28)
  pipe('tar',(x,y,z+.105),(x,y,z+.109),.115,24)
  for k in range(12):
   a=k*m.tau/12
   u=x+.68*m.cos(a);v=y+.68*m.sin(a)
   pipe('iron',(u,v,z+.09),(u,v,z+.112),.047)
   pipe('zinc',(u,v,z+.112),(u,v,z+.131),.026,6)
 for i in range(-5,6):
  slab('bark',x+i*.151,y,1.312,.007,2*m.sqrt(.87**2-(i*.151)**2),.003)
 pipe('tar',(x,y,.11),(x,y,1.22),.698,40)
 for i in range(26*24):
  a=i*m.tau/24;d=(i+1)*m.tau/24
  z=.131+i*.041/24
  pipe('tar' if i<540 else 'amber',(x+.7*m.cos(a),y+.7*m.sin(a),z),(x+.7*m.cos(d),y+.7*m.sin(d),z+.041/24),.021,6)
 for s in [-1,1]:
  slab('gold',x+s*1.03,y,.008,.072,2.1,.008)
def drums(x,y):
 for i in [-1,0,1]:
  slab('oak',x+i*.57,y,.074,.132,1.43,.143)
 for i in range(8):
  slab('ash' if i%2 else 'oak',x,y-.644+i*.184,.16,1.45,.16,.043,.005)
 for i in [-1,1]:
  for j in [-1,1]:
   u=x+i*.35;v=y+j*.35
   k='enamel' if i==j else 'rust'
   pipe(k,(u,v,.18),(u,v,1.118),.312,32)
   for h in [.192,.482,.806,1.1]:
    pipe('iron',(u,v,h),(u,v,h+.028),.322,32)
   pipe('stripe',(u,v,.658),(u,v,.701),.314,32)
   pipe(k,(u,v,1.127),(u,v,1.132),.294,32)
   pipe('zinc',(u+.178,v,1.132),(u+.178,v,1.149),.049,12)
   pipe('iron',(u+.178,v,1.149),(u+.178,v,1.155),.031,6)
for s in [-1,1]:
 cable_pad(18*s,-1.45*s)
 drums(20*s,-1.45*s)
 cable_pad(-8*s,-16*s)
 drums(-10*s,-16*s)

# Weatherproof relay consoles, service markings and floodlight housings
material('panel','273337',.48,.5)
material('signal','7be6d6',0,.44)
led=mats['signal'].node_tree.nodes.get('Principled BSDF')
led.inputs['Emission Color'].default_value=(.09,.64,.53,1)
led.inputs['Emission Strength'].default_value=1.45
def console(x,y,angle):
 c=m.cos(angle);s=m.sin(angle)
 def point(u,v,w):return (x+c*u-s*v,y+s*u+c*v,w)
 def panel(k,u,v,z,w,d,h):
  slab(k,*point(u,v,z),*( (d,w) if abs(s)>.5 else (w,d) ),h,.004)
 def wire(k,a,d,r):pipe(k,point(*a),point(*d),r,10)
 panel('panel',0,0,1.31,.84,.29,.8)
 panel('zinc',0,.154,1.31,.78,.024,.72)
 panel('iron',0,.179,1.31,.748,.028,.681)
 panel('tire',-.075,.197,1.392,.501,.04,.341)
 panel('enamel',-.075,.219,1.392,.472,.009,.311)
 for j in range(13):
  panel('signal',-.279+j*.034,.227,1.4,.015,.006,.02+abs(m.sin(j*.73))**4*.183)
 for j in range(4):
  panel('zinc',.26,.209,1.232+.09*j,.129,.026,.057)
  panel('signal' if j==3 else 'tire',.26,.231,1.232+.09*j,.097,.012,.026)
 for j in range(9):panel('tire',-.28+.032*j,.21,1.09,.012,.021,.082)
 for j in range(3):wire(['red','gold','signal'][j],(.104+.078*j,.193,1.092),(.104+.078*j,.237,1.092),.023)
 panel('roof',0,.081,1.74,.932,.516,.055)
 for i in [-1,1]:
  panel('gold',.398*i,.159,1.31,.027,.02,.735)
  for z in [1.01,1.61]:wire('zinc',(.342*i,.18,z),(.342*i,.206,z),.014)
  wire('rubber',(.312*i,0,1.67),(.312*i,0,1.87),.038)
  wire('iron',(.312*i,0,1.87),(.312*i,0,2.411),.013)
for s in [-1,1]:console(12.49*s,-13.59*s,s*m.pi/2)
console(4,-3.65,m.pi)
slab('panel',4,-3.65,.46,.59,.276,.92,.012)
for side in [-1,1]:
 for z in range(4):slab('gold',4+side*.24,-3.79,.16+z*.2,.04,.018,.14)
 for j in range(5):
  y=-24+j*12
  slab('iron',26.19*side,y,5.56,.54,1.48,.32,.021)
  slab('lamp',25.91*side,y,5.53,.042,1.31,.21)
  for a in range(7):slab('panel',25.88*side,y-.6+a*.2,5.55,.026,.025,.27)
 for j in range(6):
  x=side*23.49;y=j*9-22.5
  slab('tar',x,y,.013,.46,2.43,.017)
  for n in range(25):slab('iron',x,y-1.17+n*.097,.025,.45,.048,.011)
 for i in range(3):slab('stripe',side*.55,27.5+i*.38,.016,.69,.14,.006)
for j in range(64):
 a=m.tau*j/64;d=a+.087
 geo('gold',[(r*m.cos(t),27.5+r*m.sin(t),.018) for r,t in [(2.4,a),(2.58,a),(2.58,d),(2.4,d)]],[(0,1,2,3)])

# Harbour storage domes, maintenance paths, vent stacks and suspended lines.
for side in [-1,1]:
 for j in range(2):
  x=side*(15+11*j);y=side*42;h=13-3*j
  pipe('concrete',(x,y,0),(x,y,h-4),4.41,48)
  pipe('roof',(x,y,h-4),(x,y,h),4.14,48)
  for n in range(28):
   a=n*m.tau/28;c=(n+1)*m.tau/28
   def dome(t,v):return (x+4.14*m.cos(t)*m.cos(v),y+4.14*m.sin(t)*m.cos(v),h+4.14*m.sin(v))
   for q in range(10):
    v=q*m.pi/20;w=v+m.pi/20
    geo('silo',[dome(a,v),dome(c,v),dome(c,w),dome(a,w)],[(0,1,2,3)])
    if n%2==0:pipe('iron',dome(a,v),dome(a,w),.057,7)
   u=x+4.55*m.cos(a);v=y+4.55*m.sin(a)
   pipe('iron',(u,v,h-.27),(u,v,h+.71),.038)
   for e in [h+.2,h+.71]:pipe('gold',(u,v,e),(x+4.55*m.cos(c),y+4.55*m.sin(c),e),.037)
  pipe('iron',(x,y,h-.44),(x,y,h-.26),4.59,48)
  pipe('zinc',(x,y,h+4),(x,y,h+4.76),.67,22)
  for k in range(3):
   u=x+side*(4.71+.28*k)
   pipe('zinc',(u,y,0),(u,y,h-1),.114,14)
   pipe('zinc',(u,y,h-1),(x,y,h-1),.114,14)
 for j in range(3):
  x=side*(-4-j*2.7);y=side*46
  pipe('iron',(x,y,0),(x,y,21-j*1.8),.64,24)
  for k in range(5):
   h=21-j*1.8-k*1.12
   pipe('silo' if k%2 else 'rust',(x,y,h-1.11),(x,y,h),.661,24)
 for x in [-23,0,23]:
  pipe('iron',(x,side*31.7,5.8),(x,side*31.7,10),.119,12)
  slab('iron',x,side*31.7,9.76,.15,2.1,.15)
 for offset in [-.8,0,.8]:
  for i in [-1,1]:
   def curve(t):return (23*i*t,31.7*side+offset,9.84-(1.4+offset*.32)*4*t*(1-t))
   for j in range(24):pipe('tar',curve(j/24),curve((j+1)/24),.029,6)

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
def texture(name,channels,target,key='asphalt'):
 pix=np.ones((size,size,4),dtype='float32')
 for j,c in enumerate(channels):pix[:,:,j]=np.clip(c,0,1)
 im=b.data.images.new(name,width=size,height=size,alpha=False)
 if target!='Base Color':im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(pix.ravel());im.pack()
 nodes=mats[key].node_tree;tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 pin=nodes.nodes.get('Principled BSDF').inputs[target]
 if target=='Normal':
  norm=nodes.nodes.new('ShaderNodeNormalMap');nodes.links.new(tex.outputs['Color'],norm.inputs['Color']);nodes.links.new(norm.outputs[0],pin)
 else:nodes.links.new(tex.outputs['Color'],pin)
# Fine tyre scuffing and mottled aggregate in the dry areas.
rows,cols=np.mgrid[0:size,0:size]
arc=np.sqrt((cols-431)**2+(rows-549)**2)
scuff=np.zeros_like(wet)
for radius in [241,375]:
 scuff+=np.clip(1-abs(arc-radius)/13,0,1)*np.clip((rows-210)/75,0,1)*np.clip((874-rows)/65,0,1)
scuff*=.058+.016*np.cos(arc*1.6)+.02*field(63)
v=.422-scuff*(1-wet)+.04*base+.078*grain-seam-.155*wet
texture('Deck',[v,v*.99,v*.95],'Base Color')
r=.9-.65*wet+.06*height
texture('Water',[r,r,r],'Roughness')
texture('Grain',[.5-dy,.5-dx,.99],'Normal')
for uv in ground.data.uv_layers.active.data:uv.uv*=7
# UV projection in metres keeps weathering at a consistent scale.
for o in b.context.scene.objects:
 if o.type!='MESH' or o.data.materials[0].name not in ['wall','tile','concrete','teal','rust','enamel']:continue
 mesh=o.data;uv=mesh.uv_layers.new()
 for f in mesh.polygons:
  axis=max(range(3),key=lambda j:abs(f.normal[j]))
  for k in f.loop_indices:
   p=mesh.vertices[mesh.loops[k].vertex_index].co
   uv.data[k].uv=(p[1 if axis==0 else 0]/4,p[1 if axis==2 else 2]/4)
size=512
dust=field(8)*.047+field(38)*.038+field(163)*.07+rng.normal(0,.067,(size,size))
drip=field(84)[np.arange(size)//8,:]
drip*=np.sin(np.arange(size)*m.pi/size)[:,None]**2
for key in ['wall','tile','concrete','teal','rust','enamel']:
 node=mats[key].node_tree.nodes.get('Principled BSDF')
 col=np.array(node.inputs['Base Color'].default_value[:3])**(1/2.2)
 tone=.91+dust+np.minimum(drip,0)*.14
 if key in ['teal','rust','enamel']:tone=.92+dust*.54+np.minimum(drip,0)*.12
 texture('Weather_'+key,[c*tone for c in col],'Base Color',key)

b.ops.export_scene.gltf(filepath=os.path.abspath('art/dock.glb'),export_format='GLB',export_apply=True,export_yup=True,export_animations=False)
