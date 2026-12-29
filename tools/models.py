# Blender 4.3 · PbTactical · MIT. Run from project root.
import bpy as b, math as m, os, sys
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
scene=b.context.scene
materials={}
def mat(name,color,metal=0,rough=.58):
 a=b.data.materials.new(name); a.use_nodes=True
 p=a.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=tuple((int(color[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
 p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 materials[name]=a
for spec in [('gun','434c53',.76,.32),('dark','21262b',.48,.46),('steel','879197',.85,.27),('rubber','191d20'),('sand','a48e67',.23,.52),('belt','514c3c'),('vest','686553'),('cloth','3e4947'),('fold','303a3a'),('glove','272b2c'),('pad','464b49'),('team','dc6026'),('glass','163441',.77,.16),('gold','d69b47',.52,.38),('ivory','e5dec7')]:mat(*spec)
# Tejido generado en el propio proyecto, sin texturas externas.
import numpy as np
rng=np.random.default_rng(42)
def texture(key, palette):
 size=512
 y,x=np.mgrid[0:size,0:size]
 def field(n):
  g=rng.normal(size=(n,n)); u=x*n/size;v=y*n/size
  i=u.astype(int);j=v.astype(int);fx=u-i;fy=v-j
  return ((1-fx)*g[j,i]+fx*g[j,(i+1)%n])*(1-fy)+((1-fx)*g[(j+1)%n,i]+fx*g[(j+1)%n,(i+1)%n])*fy
 a=field(8)+field(22)*.48+field(64)*.23+field(135)*.11
 rgb=np.array(palette)[np.digitize(a,[-.65,-.05,.68])]/255
 grain=rng.normal(0,.026,a.shape)+.024*np.cos(x*m.pi)+.014*np.cos(y*m.pi)
 if key in ['cloth','vest','glove']:
  grain[:,[5,12,499,506]]-=.12
  grain[(y%12<8)&((x==7)|(x==10)|(x==501)|(x==504))]+=.17
 pix=np.ones((size,size,4),dtype='float32')
 pix[:,:,:3]=np.clip(rgb+grain[:,:,None],0,1)
 im=b.data.images.new(key,width=size,height=size,alpha=False)
 im.pixels.foreach_set(pix.ravel());im.pack()
 nodes=materials[key].node_tree
 tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 nodes.links.new(tex.outputs['Color'],nodes.nodes.get('Principled BSDF').inputs['Base Color'])
texture('cloth',[(31,41,53),(44,58,74),(53,67,81),(64,78,89)])
texture('vest',[(91,82,61),(100,90,68),(109,99,77),(114,104,81)])
texture('glove',[(30,31,31),(35,37,37),(39,40,40),(44,46,46)])
# Marcas de mecanizado y roces sobre el metal pavonado.
def patina():
 n=512
 y,x=np.mgrid[0:n,0:n]
 base=rng.normal(.0,.015,(n,n))+rng.normal(0,.01,(n,1))
 for _ in range(165):
  u,v=rng.integers(0,n,2)
  length=rng.integers(3,60);angle=rng.normal(.35,.47)
  t=np.arange(length)
  base[(v+np.sin(angle)*t).astype(int)%n,(u+np.cos(angle)*t).astype(int)%n]+=rng.uniform(.06,.32)*np.sin(t*np.pi/length)
 pix=np.ones((n,n,4),dtype='float32')
 pix[:,:,:3]=np.clip(np.array([.245,.275,.298])+base[:,:,None],.03,.86)
 im=b.data.images.new('Patina',width=n,height=n,alpha=False)
 im.pixels.foreach_set(pix.ravel());im.pack()
 nodes=materials['gun'].node_tree
 tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 nodes.links.new(tex.outputs['Color'],nodes.nodes.get('Principled BSDF').inputs['Base Color'])
patina()
# Scratches expose a smoother metal beneath the matte finish.
def brushed():
 n=512
 y,x=np.mgrid[0:n,0:n]
 grain=rng.normal(0,.026,(n,n))+rng.normal(0,.038,(n,1))
 d=np.clip(.415+grain+.055*np.cos(x*.033+y*.056),.21,.64)
 for j in range(96):
  u,v=rng.integers(0,n,2)
  i=np.arange(rng.integers(6,64))
  d[(v+i//8)%n,(u+i)%n]=.21
 data=np.ones((n,n,4),dtype='float32')
 data[:,:,:3]=d[:,:,None]
 im=b.data.images.new('Brushed',width=n,height=n,alpha=False)
 im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(data.ravel());im.pack()
 nodes=materials['gun'].node_tree
 tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 nodes.links.new(tex.outputs['Color'],nodes.nodes.get('Principled BSDF').inputs['Roughness'])
brushed()
def sleeve(start,end,r1,r2):
 a=Vector(start);d=Vector(end)-a;q=d.to_track_quat('Z','Y')
 vs=[];fs=[];n=20;rows=26
 for j in range(rows+1):
  t=j/rows
  for i in range(n):
   u=2*m.pi*i/n
   crease=m.sin(t*37+2*m.sin(u*2+t*9))*.052+m.sin(t*68+u*3)*.024
   r=(r1+(r2-r1)*t)*(1+crease*1.23+.04*m.cos(3*u+t*4)+.065*m.sin(t*m.pi))
   vs.append(a+d*t+q@Vector((r*m.cos(u),r*m.sin(u),0)))
   if j:
    k=(j-1)*n+i;l=(j-1)*n+(i+1)%n;fs.append((k,l,l+n,k+n))
 mesh=b.data.meshes.new("Ripstop");mesh.from_pydata(vs,[],fs);mesh.update()
 uv=mesh.uv_layers.new()
 for f in mesh.polygons:
  f.use_smooth=True
  i=f.index%n;j=f.index//n
  for li,delta in zip(f.loop_indices,[(0,0),(1,0),(1,1),(0,1)]):uv.data[li].uv=((i+delta[0])/n,(j+delta[1])/rows)
 obj=b.data.objects.new("Uniform",mesh);b.context.collection.objects.link(obj)
 mesh.materials.append(materials['cloth']);parts.setdefault(part,[]).append(obj)
parts={}
part='Body'
def finish(loc,dims,c,bevel=0,rot=(0,0,0)):
 o=b.context.object;o.location=loc
 for v in o.data.vertices:
  for i in range(3):v.co[i]*=dims[i]/2
 o.rotation_euler=rot;o.data.materials.append(materials[c])
 if bevel:
  mod=o.modifiers.new('Edges','BEVEL');mod.width=bevel;mod.segments=2
  mod.harden_normals=True
 parts.setdefault(part,[]).append(o);return o
def box(loc,d,c,r=.003,rot=(0,0,0)):
 b.ops.mesh.primitive_cube_add();return finish(loc,d,c,min(r,min(d)*.44),rot)
def oval(loc,d,c):
 b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10)
 o=finish(loc,d,c)
 for f in o.data.polygons:f.use_smooth=True
 return o
def rod(a,z,r,c,r2=None,n=16):
 v=Vector(z)-Vector(a)
 b.ops.mesh.primitive_cone_add(vertices=n,radius1=1,radius2=1 if r2 is None else r2/r,depth=2)
 return finish((Vector(a)+Vector(z))/2,(r*2,r*2,v.length),c,0,v.to_track_quat('Z','Y').to_euler())
def save(name):
 for group,obs in parts.items():
  b.ops.object.select_all(action='DESELECT')
  for o in obs:o.select_set(True)
  b.context.view_layer.objects.active=obs[0]
  b.ops.object.convert(target='MESH')
  b.ops.object.join()
  o=b.context.object;o.name=group
  b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 if '--preview' in sys.argv and name=='operator':return
 b.ops.export_scene.gltf(filepath=os.path.abspath('art/'+name+'.glb'),export_format='GLB',export_yup=True,export_animations=False,export_cameras=False)
 b.ops.object.select_all(action='SELECT');b.ops.object.delete();parts.clear()
def digit(path,r):
 # Tapered cross sections follow the bends of each phalanx.
 p=list(map(Vector,path))
 # Smooth bends with two fillet samples at each interior joint. Parallel
 # transport avoids collapsed rings on straight or nearly collinear paths.
 path=[p[0]]
 for j in range(1,len(p)-1):
  a=p[j].lerp(p[j-1],.22);c=p[j].lerp(p[j+1],.22)
  path.extend([a,(a+2*p[j]+c)*.25,c])
 path.append(p[-1]);p=path
 v=[];faces=[]
 tangent=(p[1]-p[0]).normalized()
 lateral=tangent.orthogonal().normalized()
 for k,pt in enumerate(p):
  direction=(p[min(k+1,len(p)-1)]-p[max(0,k-1)]).normalized()
  lateral=tangent.rotation_difference(direction)@lateral
  tangent=direction
  vertical=tangent.cross(lateral).normalized()
  radius=r*(1-.12*k/(len(p)-1))
  for j in range(12):
   t=m.tau*j/12
   v.append(pt+radius*(lateral*m.cos(t)+vertical*m.sin(t)*.95))
   if k:
    a=(k-1)*12+j;d=(k-1)*12+(j+1)%12
    faces.append((a,d,d+12,a+12))
 faces.extend([tuple(reversed(range(12))),tuple(range(len(v)-12,len(v)))])
 mesh=b.data.meshes.new("Glove");mesh.from_pydata(v,[],faces);mesh.update()
 for f in mesh.polygons:f.use_smooth=True
 obj=b.data.objects.new("Finger",mesh);b.context.collection.objects.link(obj)
 mesh.materials.append(materials['glove']);parts.setdefault(part,[]).append(obj)
 oval(p[0],(r*2.03,)*3,'glove')
 oval(p[-1],(radius*2,)*3,'glove')
def flex(path,r):
 global part
 if not part.startswith('Digit'):
  digit(path,r)
  return
 key=part
 digit(path[:3],r)
 oval(path[2],(r*2.08,)*3,'glove')
 part='Tip'+key[-1]
 digit(path[2:],r*.93)
 part=key

def glove(kind):
 global part
 origin=part
 # Keep third-person fingers batched with the forearm.
 def select_finger(index):
  global part
  if origin=='Support':part='Digit'+str(index)

 if kind=='rail':
  oval((-.042,.231,-.055),(.084,.143,.066),'glove')
  oval((-.058,.183,-.057),(.079,.091,.065),'glove')
  oval((-.068,.211,-.049),(.04,.09,.062),'pad')
  select_finger(4)
  flex([(-.06,.175,-.051),(-.061,.193,-.014),(-.053,.212,.011),(-.052,.246,.019),(-.049,.276,.021)],.017)
  for j in range(4):
   y=.203+j*.025
   z=[-.024,-.009,.002,.006][j]
   select_finger(j)
   flex([(-.042,y,-.063),(-.009,y,-.065),(.024,y,-.059),(.049,y,-.041),(.052,y,z)],.0118)
   part=origin
   oval((-.045,y,-.079),(.042,.02,.018),'pad')
  # Palm reinforcement, wrist pull and double row of woven stitches.
  pad=oval((-.077,.196,-.057),(.03,.067,.052),'belt')
  pad.rotation_euler.x=.27
  for k in [-1,1]:
   for n in range(9):
    box((-.091,.176+n*.005,-.054+k*.012),(.0015,.003,.0015),'sand')
  for j in range(7):box((-.087,.187+j*.008,-.049),(.002,.005,.002),'sand')
 elif kind=='brace':
  oval((-.061,-.053,-.123),(.066,.099,.085),'glove')
  select_finger(4)
  flex([(-.062,-.073,-.115),(-.062,-.052,-.08),(-.055,-.028,-.068),(-.05,.014,-.069)],.015)
  for j in range(4):
   z=-.105-j*.019
   select_finger(j)
   flex([(-.065,-.047,z),(-.048,-.013,z),(-.014,.002,z),(.018,.001,z),(.04,-.017,z)],.0097)
 else:
  y=0 if kind=='stick' else -.066
  z=-.038 if kind=='stick' else -.074
  oval((.037,y-.018,z-.036),(.056,.095,.095),'glove')
  oval((.062,y-.017,z-.037),(.022,.065,.071),'pad')
  digit([(.039,y-.025,z-.024),(.011,y-.052,z-.018),(-.02,y-.05,z-.008),(-.036,y-.024,z),(-.035,y+.011,z-.002)],.015)
  for j in range(4):
   h=z-j*.022
   d=.072 if j==0 and kind!='stick' else .041-j*.001
   digit([(.041,y-.014,h),(.045,y+.013,h),(.031,y+d-.012,h),(.006,y+d,h),(-.019,y+d-.003,h),(-.031,y+d-.021,h)],.011)
   oval((.058,y+.006,h),(.021,.028,.019),'rubber')
   box((.072,y-.02,h-.004),(.002,.016,.001),'sand')
 part=origin
def arm(a,w,kind):
 sleeve(a,w,.066,.044)
 v=Vector(w)-Vector(a)
 for k in range(1,6):
  pt=Vector(a)+v*(k/7)
  rod(pt,pt+v*.046,.07-k*.0037,'fold' if k%2 else 'cloth',.063-k*.0035)
 rod(Vector(w)-v*.13,w,.051,'rubber')
 rod(Vector(w)-v*.098,Vector(w)-v*.042,.053,'belt')
 oval(w,(.085,.087,.078),'glove')
 glove(kind)
def grip():
 arm((.17,-.41,-.32),(.043,-.119,-.112),'grip')
def rifle(hands):
 global part
 part='Receiver'
 box((0,0,0),(.081,.32,.092),'gun',.012)
 box((0,-.098,-.042),(.078,.158,.046),'dark',.006)
 # Bastidor y cantonera
 rod((0,-.166,.002),(0,-.326,.002),.026,'gun',n=32)
 for k in range(5):rod((0,-.17-k*.008,0),(0,-.174-k*.008,0),.031,'dark',n=32)
 box((0,-.266,.008),(.057,.104,.043),'rubber',.014)
 rod((0,-.324,-.047),(0,-.216,-.006),.015,'dark',n=16)
 box((0,-.318,-.021),(.052,.031,.102),'dark',.011)
 for k in range(8):box((0,-.335,-.064+k*.012),(.053,.009,.006),'rubber',.002)
 for side in (-1,1):
  box((.038*side,-.11,.019),(.008,.066,.01),'steel')
  for k in range(8):box((side*.048,-.151+k*.0025,.024),(.02,.001,.022),'gun',.0004)
  for k in range(3):rod((.042*side,-.104+k*.033,-.027),(.046*side,-.104+k*.033,-.027),.004,'steel',n=8)
 box((0,-.068,-.102),(.044,.065,.133),'rubber',.009,(-.22,0,0))
 box((0,.027,-.08),(.022,.095,.013),'gun')
 box((0,.067,-.062),(.018,.012,.05),'gun')
 box((0,.005,-.056),(.009,.013,.031),'steel',.003,(.33,0,0))
 box((0,.297,0),(.076,.29,.081),'sand',.012)
 for i in range(24):box((0,-.142+i*.024,.048),(.048,.014,.012),'dark',.002)
 for i in [-1,1]:
  for k in range(7):
   for h in [-.016,.016]:box((i*.038,.177+.038*k,h),(.003,.027,.014),'dark',.001)
  for y in [-.124,-.026,.129,.166,.419]:
   rod((.039*i,y,0),(.043*i,y,0),.006,'steel',n=8)
  box((.041*i,.05,.009),(.006,.111,.024),'rubber')
  box((.045*i,.053,.011),(.004,.079,.014),'steel')
  box((.048*i,-.064,-.021),(.013,.044,.009),'team',.003,(-.3,0,0))
  box((.038*i,-.151,.024),(.038,.025,.02),'dark')
 for y1,y2,r,c in [(.435,.54,.016,'dark'),(.448,.47,.023,'gun'),(.53,.653,.027,'gun'),(.643,.657,.029,'dark')]:rod((0,y1,0),(0,y2,0),r,c)
 for k in range(5):rod((0,.544+k*.014,0),(0,.55+k*.014,0),.028,'dark')
 # Óptica circular hueca y torretas estriadas
 box((0,-.037,.059),(.07,.111,.022),'gun',.004)
 def ring(y,z,r,t,length,c):
  b.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,major_segments=40,minor_segments=8)
  finish((0,y,z),(2,2,length/t),c,0,(m.pi/2,0,0))
 ring(-.04,.103,.038,.006,.094,'dark')
 for y in [-.087,.006]:
  ring(y,.103,.038,.005,.009,'gun')
  ring(y-.003,.103,.033,.0015,.004,'steel')
 for i in [-1,1]:
  rod((i*.036,-.039,.103),(i*.054,-.039,.103),.014,'gun',n=24)
  for j in range(4):rod((i*(.046+j*.002),-.039,.103),(i*(.047+j*.002),-.039,.103),.015,'dark',n=24)
  for y in [-.068,-.015]:
   rod((.033*i,y,.061),(.04*i,y,.061),.006,'steel',n=8)
 rod((0,-.041,.139),(0,-.041,.152),.014,'gun',n=24)
 for i in range(14):
  a=i*m.tau/14
  rod((.014*m.cos(a),-.041+.014*m.sin(a),.141),(.014*m.cos(a),-.041+.014*m.sin(a),.151),.0014,'dark',n=6)
 box((0,-.094,.06),(.019,.003,.003),'team')
 for i in [-1,1]:
  for j in range(6):
   box((i*.043,-.102+j*.009,.014),(.002,.003,.012),'sand',.0006)
  for j in range(10):
   box((i*.039,.179+j*.023,.026),(.003,.014,.003),'steel',.0006)
 part='Magazine'
 box((0,.104,-.118),(.062,.092,.17),'dark',.009,(.12,0,0))
 for j in range(6):box((0,.11+j*.002,-.081-j*.021),(.064,.094,.006),'gun')
 box((0,.116,-.202),(.068,.098,.017),'sand')
 if hands:
  part='Hands';grip()
  part='Support'
  arm((-.33,-.31,-.34),(-.069,.17,-.063),'rail')
rifle(True);save('ar07')
part='Slide'
for side in [-1,1]:
 for j in range(5):box((side*.029,.087+j*.008,.005),(.002,.003,.033),'dark',.001,(-.29,0,0))
 box((side*.029,-.007,-.021),(.011,.064,.008),'gun')
 rod((side*.021,-.054,-.021),(side*.037,-.054,-.021),.006,'steel',n=10)
box((0,-.096,.006),(.043,.008,.038),'dark',.004)
for j in range(6):box((0,-.101,-.008+j*.005),(.035,.002,.002),'gun',.0006)
box((0,.039,.006),(.057,.265,.058),'gun',.009)
part='Frame'
box((0,.035,-.086),(.018,.087,.011),'rubber')
box((0,.076,-.059),(.019,.013,.06),'rubber',.004,(-.12,0,0))
box((0,.018,-.058),(.009,.011,.036),'steel',.003,(.29,0,0))
for i in [-1,1]:
 for k in range(8):box((.024*i,-.045-.002*k,-.067-.009*k),(.004,.044,.004),'pad')

box((0,.044,-.026),(.058,.239,.028),'dark')
box((0,-.05,-.09),(.048,.067,.129),'rubber',.009,(-.2,0,0))
part='Slide'
for i in [-1,1]:
 for j in range(8):box((i*.029,-.081+j*.008,.003),(.003,.004,.035),'dark')
 box((i*.016,-.075,.04),(.012,.024,.016),'dark')
 box((i*.016,-.088,.04),(.005,.002,.005),'ivory')
box((0,.144,.04),(.009,.019,.016),'team')
box((0,.055,.034),(.033,.073,.003),'steel')
rod((0,.161,0),(0,.182,0),.016,'dark')
part='Magazine'
box((0,-.05,-.109),(.035,.05,.109),'steel')
box((0,-.06,-.166),(.052,.073,.018),'rubber')
part='Hands';grip()
part='Support';arm((-.22,-.385,-.34),(-.06,-.078,-.135),'brace')
save('p12')
if '--guns' in sys.argv: sys.exit(0)
part='Baton'
rod((0,0,-.145),(0,0,.37),.02,'gun',.014)
for i in range(10):rod((0,0,-.146+i*.014),(0,0,-.135+i*.014),.024,'rubber')
rod((0,0,.35),(0,0,.375),.019,'gold')
arm((.12,-.33,-.33),(.04,-.055,-.094),'stick')
save('baton')
part='Body'
# Correas de ajuste, cinchas, bolsillos y hebillas.
for i in [-1,1]:
 for z in [1.075,1.134,1.193]:
  box((i*.211,-.014,z),(.028,.241,.031),'belt',.004)
  box((i*.227,.021,z),(.009,.058,.035),'rubber',.003)
  box((i*.232,.018,z),(.006,.037,.021),'vest',.002)
 for j in range(4):
  box((i*(.061+j*.038),.159,1.018),(.021,.023,.074),'belt',.005)
 for j in range(11):
  box((i*.18,.179,1.288+j*.009),(.004,.006,.005),'sand',.001)
box((0,.176,1.017),(.091,.027,.063),'dark',.006)
box((0,.192,1.017),(.058,.008,.037),'belt',.003)
oval((0,0,1.175),(.414,.288,.568),'cloth')
box((0,0,1.22),(.388,.271,.382),'vest',.057)
oval((0,0,.944),(.373,.278,.257),'cloth')
box((0,0,1.015),(.392,.303,.066),'rubber',.029)
box((0,.165,1.014),(.112,.034,.062),'steel')
for i in [-1,1]:
 box((i*.144,0,1.395),(.084,.305,.071),'belt',.031)
 for j in range(5):box((0,.162*i,1.15+j*.047),(.36,.018,.026),'belt')
 box((0,.181*i,1.326),(.206,.012,.05),'team')
 box((i*.226,0,1.008),(.089,.122,.16),'belt',.018)
 for j in range(3):
  x=(j-1)*.118;box((x,i*.19,1.15),(.107,.078,.164),'belt',.022)
  box((x,i*.201,1.192),(.112,.084,.075),'vest',.019)
  box((x,i*.244,1.171),(.026,.012,.067),'fold')
# Radio, mochila y arnés
box((0,-.207,1.225),(.33,.145,.331),'cloth',.032)
box((0,-.281,1.196),(.286,.055,.164),'belt',.02)
box((0,-.287,1.338),(.219,.025,.054),'team')
for i in (-1,1):
 box((i*.097,-.31,1.203),(.035,.013,.169),'vest')
 box((i*.097,-.321,1.209),(.049,.016,.045),'dark')
box((.207,-.126,1.255),(.085,.075,.172),'rubber')
rod((.221,-.13,1.32),(.242,-.13,1.568),.006,'dark')
for i in [-1,1]:
 box((i*.169,.153,1.354),(.048,.038,.157),'belt',.009,(0,i*.16,0))
 for z in [1.341,1.395]:
  box((i*.17,.176,z),(.054,.014,.028),'dark')
  box((i*.17,.185,z),(.036,.008,.015),'vest')
 for j in range(3):
  box((i*.238,.092,1.015+j*.028),(.049,.073,.02),'dark')
for k in range(11):
 box((-.09+k*.018,.192,1.327),(.008,.003,.039 if k%3 else .018),'rubber',.001)
# Cuello de tela y tirantes.
for j in range(8):
 o=oval((0,.001,1.398+j*.016),(.31-j*.011,.298-j*.009,.098),'fold' if j%3==0 else 'cloth')
 o.rotation_euler=(.06*m.cos(j),.13*m.sin(j*.9),0)
for i in [-1,1]:
 for j in range(4):
  box((i*.103,-.301,1.108+j*.048),(.043,.029,.035),'rubber',.006)
 for j in range(3):
  box((i*.104,.173,1.184+j*.036),(.074,.022,.021),'vest')
 for j in range(6):
  box((i*.106,-.283,1.093+j*.032),(.131,.027,.02),'vest')
 for j in range(4):
  rod((i*.187,-.036,1.435-j*.005),(i*.183,.142,1.376-j*.005),.007,'belt')
for j in range(-1,2):
 x=j*.114
 box((x,.2,1.254),(.094,.06,.045),'dark',.006)
 box((x,.232,1.248),(.073,.012,.02),'pad')
 for k in range(2):
  box((x-.037+k*.074,.239,1.153),(.009,.013,.142),'belt')
 box((x,.254,1.163),(.044,.014,.026),'rubber')
 box((x,.263,1.164),(.023,.007,.013),'vest')
for i in range(-2,3):
 box((i*.052,-.311,1.339),(.044,.03,.046),'fold')
# Zipped front webbing, topstitching and radio cord.
for i in [-1,1]:
 for j in range(11):
  box((i*.146,.17,1.068+j*.021),(.005,.007,.012),'sand',.001)
 for j in range(2):
  box((i*.158,.19,1.353+j*.016),(.049,.008,.006),'belt',.002)
for j in range(25):
 a=j/25;d=(j+1)/25
 def cord(t):return (.224+.012*m.sin(t*m.tau*5),-.106+.285*t,1.314+.14*m.sin(t*m.pi))
 rod(cord(a),cord(d),.005,'rubber',n=8)
part='Head'
def shell(rings,kind,c):
 vs=[];fs=[];n=56
 for j,(z,x,y,off) in enumerate(rings):
  for i in range(n):
   a=m.tau*i/n;front=max(m.cos(a),0)
   dx=x*m.sin(a);dy=off+y*m.cos(a);dz=z
   if kind=='mask':
    dy+=front**16*.027*m.exp(-((z-1.602)/.022)**2)
    dy+=front**8*.012*m.exp(-((z-1.556)/.017)**2)
    dy+=.002*m.sin(310*z+2*m.sin(a*4))*(1-front**12)
    dx*=1+.017*m.cos(5*a+110*z)
   if kind=='helm':
    dz+=.034*front**4+.024*m.sin(a)**6
    dy+=.02*front**7
   vs.append((dx,dy,dz))
   if j:
    k=(j-1)*n+i;l=(j-1)*n+(i+1)%n;fs.append((l,k,k+n,l+n))
 mesh=b.data.meshes.new(kind);mesh.from_pydata(vs,[],fs);mesh.update()
 uv=mesh.uv_layers.new()
 for f in mesh.polygons:
  f.use_smooth=True
  i=f.index%n;j=f.index//n
  for li,delta in zip(f.loop_indices,[(1,0),(0,0),(0,1),(1,1)]):uv.data[li].uv=((i+delta[0])/n,(j+delta[1])/(len(rings)-1))
 obj=b.data.objects.new(kind,mesh);b.context.collection.objects.link(obj)
 mesh.materials.append(materials[c]);parts[part].append(obj)
oval((0,.027,1.581),(.162,.185,.217),'glove')
profile=[(1.405,.093,.092,0),(1.485,.084,.092,.008),(1.502,.076,.109,.016),(1.521,.079,.119,.022),(1.56,.092,.126,.019),(1.589,.095,.123,.021),(1.614,.101,.117,.02),(1.656,.099,.12,.02),(1.711,.096,.106,.017),(1.763,.03,.046,.017)]
rings=[]
for a,c in zip(profile,profile[1:]):
 for j in range(6):rings.append(tuple(q+(r-q)*j/6 for q,r in zip(a,c)))
shell(rings,'mask','glove')
helm=[(1.624,.128,.145,.005),(1.637,.133,.151,.005),(1.676,.131,.147,.005),(1.717,.118,.128,.005),(1.746,.092,.1,.005),(1.766,.054,.068,.005),(1.771,.001,.001,.005)]
shell(helm,'helm','cloth')
shell([(1.617,.128,.146,.005),(1.62,.132,.149,.005),(1.631,.134,.152,.005),(1.636,.13,.149,.005)],'helm','belt')
box((0,.176,1.704),(.072,.027,.077),'gun',.008,(.24,0,0))
box((0,.191,1.709),(.047,.021,.054),'dark')
box((0,.204,1.712),(.034,.009,.025),'steel')
for k in [-1,1]:
 for z in [1.681,1.731]:rod((k*.027,.18,z),(k*.027,.196,z),.004,'steel',n=8)
# Continuous wraparound glass and raised gasket, original coastal unit helmet.
mat('lens','396679',.82,.15)
mat('seal','252e33',.13,.53)
def lens_point(j,k,depth=0):
 t=(j/32-.5)*2
 z=1.621+k*.034*(1-.39*abs(t)**3)+.008*t*t
 return (.113*m.sin(t*1.29),.049+(.134+depth)*m.cos(t*1.29)+.0035*(1-k*k),z)
vs=[lens_point(j,k/4) for j in range(33) for k in range(-4,5)]
faces=[(9*j+k,9*j+k+1,9*j+k+10,9*j+k+9) for j in range(32) for k in range(8)]
mesh=b.data.meshes.new("Panorama")
mesh.from_pydata(vs,[],faces);mesh.update()
for f in mesh.polygons:f.use_smooth=True
obj=b.data.objects.new('Panorama',mesh);b.context.collection.objects.link(obj)
mesh.materials.append(materials['lens']);parts[part].append(obj)
for i in [-1,1]:
 for j in range(32):
  rod(lens_point(j,i),lens_point(j+1,i),.007,'seal',n=10)
  rod(lens_point(j,i*.91,.003),lens_point(j+1,i*.91,.003),.0014,'steel',n=8)
 j=0 if i<0 else 32
 rod(lens_point(j,-1),lens_point(j,1),.012,'rubber')
oval((0,.121,1.547),(.169,.117,.127),'seal')
for j in range(6):
 z=1.514+j*.011
 w=.022+.016*m.sin(j*.48)
 rod((-w,.178,z),(w,.178,z),.0035,'rubber',n=8)
for i in [-1,1]:
 part='Head'
 center=Vector((.061*i,.125,1.545))
 axis=Vector((.71*i,.69,-.18)).normalized()
 for l,d,r,k in [(0,.019,.045,'rubber'),(.019,.046,.039,'gun'),(.046,.051,.041,'team'),(.051,.064,.039,'seal'),(.064,.066,.032,'rubber')]:
  rod(center+axis*l,center+axis*d,r,k,n=32)
 for j in range(14):
  a=j*m.tau/14
  off=Vector((-.69,.71*i,0))*.023*m.cos(a)+Vector((0,0,.023*m.sin(a)))
  rod(center+axis*.066+off,center+axis*.069+off,.003,'steel',n=8)
 rod((i*.09,.13,1.636),(i*.104,.022,1.634),.009,'dark')
 rod((i*.101,.023,1.65),(i*.061,.104,1.501),.009,'belt')
 box((i*.075,.081,1.544),(.023,.026,.032),'dark',.006)
 oval((i*.115,.005,1.595),(.053,.102,.136),'rubber')
 oval((i*.138,.005,1.599),(.041,.084,.108),'vest')
 box((i*.148,.002,1.603),(.029,.05,.058),'belt',.009)
 for j in [-1,1]:
  rod((i*.145,j*.033,1.627),(i*.139,j*.045,1.676),.004,'gun')
  rod((i*.145,j*.032,1.614),(i*.158,j*.032,1.614),.007,'gun')
 box((i*.131,0,1.675),(.019,.151,.028),'belt',.007)
 for k in range(7):
  box((i*.141,-.055+k*.018,1.675),(.012,.012,.02),'gun')
 box((i*.099,-.005,1.734),(.059,.091,.012),'belt',.004,(0,i*.68,0))
 for y in [-.05,.05]:
  rod((i*.14,y,1.675),(i*.15,y,1.675),.006,'steel',n=8)
 for k in range(9):
  t=k/9
  rod((i*(.119-.02*t),.057+.104*t,1.663+.026*t),(i*(.119-.02*t),.057+.104*t+.012,1.666+.026*t),.003,'rubber')
 side='L' if i<0 else 'R'
 part='Upper'+side
 a=(i*.209,0,1.35);e=(i*.254,.13,1.1);w=(-.112,.386,1.271) if i<0 else (-.024,.16,1.233)
 oval(a,(.173,.186,.188),'cloth')
 sleeve(a,e,.084,.069)
 rod(Vector(a).lerp(Vector(e),.29),Vector(a).lerp(Vector(e),.43),.096,'team')
 box((i*.306,.048,1.242),(.033,.099,.121),'belt',.01,(0,-.215*i,0))
 box((i*.324,.049,1.246),(.011,.069,.069),'cloth',.004,(0,-.215*i,0))
 for j in range(3):box((i*.332,.052,1.262-j*.014),(.009,.049,.006),'stripe' if 'stripe' in materials else 'sand')
 for j in range(5):
  box((i*.323,.076,1.2+j*.02),(.008,.009,.011),'sand',.002)
 part='Fore'+side
 oval(e,(.143,.143,.144),'fold')
 sleeve(e,w,.069,.049)
 for f in [.74,.82]:
  pt=Vector(e).lerp(Vector(w),f)
  rod(pt,pt+(Vector(w)-Vector(e))*.06,.068,'belt',.065)
 oval(w,(.085,.078,.073),'glove')
# Independent wrist anchors and per-weapon grips for the world model.
for part,kind,center in [
 ('RailHand','rail',(-.058,.253,1.32)),
 ('BraceHand','brace',(-.033,.248,1.324)),
 ('GripHand','grip',(-.058,.253,1.32)),
 ('SideHand','grip',(-.033,.248,1.324)),
 ('StickHand','stick',(-.033,.204,1.296)),
 ('FreeHand','free',(-.112,.386,1.271))]:
 if kind=='free':
  oval((0,.038,0),(.077,.096,.053),'glove')
  for k in range(4):
   u=(k-1.5)*.021
   digit([(u,.058,0),(u,.101,-.008),(u,.135-.009*abs(k-1.4),-.026),(u,.14,-.046)],.011)
  digit([(.024,.012,0),(.051,.046,-.013),(.055,.078,-.021)],.014)
 else:
  glove(kind)
 for obj in parts[part]:
  obj.location=obj.location*.78+Vector(center)
  obj.scale=(.78,.78,.78)
# Reuse the full view model, with the grip registered to the right hand.
rifle(False)
parts['Rifle']=parts.pop('Receiver')+parts.pop('Magazine')
for obj in parts['Rifle']:
 obj.location=obj.location*.78+Vector((-.058,.253,1.32))
 obj.scale=(.78,.78,.78)
part='Pistol'
for i in [-1,1]:
 box((-.033+i*.015,.169,1.351),(.012,.018,.02),'dark')
 for k in range(7):box((-.033+i*.028,.19+k*.007,1.32),(.004,.003,.031),'rubber')
box((-.033,.342,1.353),(.01,.012,.017),'team')
box((-.033,.256,1.317),(.056,.221,.067),'gun',.009)
box((-.033,.197,1.254),(.046,.064,.125),'rubber')
rod((-.033,.361,1.316),(-.033,.379,1.316),.019,'dark')
for k in range(6):box((-.033,.164+.009*k,1.323),(.06,.003,.036),'steel')
part='Baton'
rod((-.033,.185,1.172),(-.033,.316,1.66),.022,'gun',.015)
rod((-.033,.311,1.638),(-.033,.318,1.663),.019,'gold')
for i in [-1,1]:
 part='Left' if i<0 else 'Right'
 x=i*.115;foot=i*.088
 sleeve((x,0,.949),(x*1.25,foot,.5),.107,.087)
 box((x*1.76,.03,.704),(.079,.15,.197),'fold',.028)
 box((x*1.78,.03,.756),(.084,.16,.075),'vest',.019)
 for j in range(2):
  box((x*2.08,.03,.68+j*.057),(.015,.146,.023),'belt',.005)
 for j in range(7):
  box((x*1.78+(j-3)*.008,.114,.748),(.004,.003,.008),'sand',.001)
 part='ShinL' if i<0 else 'ShinR'
 sleeve((x*1.22,foot,.509),(x*1.57,foot-.035,.13),.084,.062)
 oval((x*1.25,foot,.511),(.188,.18,.193),'cloth')
 box((x*1.25,foot+.072,.511),(.135,.064,.149),'pad',.03)
 for j in range(3):box((x*1.25,foot+.105,.48+.032*j),(.097,.011,.014),'rubber')
 for j in [-1,1]:
  rod((x*1.25-.078,foot,.51+j*.063),(x*1.25+.078,foot,.51+j*.063),.011,'belt')
 part='BootL' if i<0 else 'BootR'
 box((x*1.57,foot-.034,.148),(.146,.166,.177),'rubber',.029)
 box((x*1.57,foot+.016,.076),(.158,.272,.118),'glove',.036)
 box((x*1.57,foot+.016,.022),(.163,.277,.042),'rubber',.015)
 for j in range(4):box((x*1.57,foot+.053,.129+j*.021),(.097,.015,.008),'pad',.002,(0,(-1)**j*.11,0))
 for j in range(7):
  box((x*1.57,foot-.094+j*.034,.014),(.154,.018,.02),'rubber',.004)
 for j in [-1,1]:
  for k in range(4):
   rod((x*1.57+j*.046,foot+.059,.125+k*.02),(x*1.57-j*.046,foot+.059,.144+k*.02),.003,'belt',n=8)
save('operator')
