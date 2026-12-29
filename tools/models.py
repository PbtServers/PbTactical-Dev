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
def arm(a,w,p):
 rod(a,w,.066,'cloth',.044)
 for k in range(1,6):
  v=Vector(w)-Vector(a);pt=Vector(a)+v*(k/7)
  rod(pt,pt+v*.046,.07-k*.0037,'fold' if k%2 else 'cloth',.063-k*.0035)
 rod(Vector(w)-(Vector(w)-Vector(a))*.13,w,.051,'rubber')
 oval(p,(.099,.129,.104),'glove')
 for i in range(4):
  x=p[0]-.042+i*.026
  oval((x,p[1]-.042,p[2]+.025),(.027,.051,.035),'pad')
def grip():
 arm((.17,-.41,-.32),(.03,-.104,-.098),(0,-.061,-.075))
 for j in range(3):oval((-.032,-.042,-.056-j*.019),(.028,.07,.02),'glove')
def rifle(hands):
 global part
 part='Receiver'
 box((0,0,0),(.081,.32,.092),'gun',.012)
 box((0,-.098,-.042),(.078,.158,.046),'dark',.006)
 box((0,-.19,0),(.067,.093,.069),'dark',.008)
 box((0,-.28,-.015),(.064,.158,.074),'rubber',.014)
 box((0,-.342,-.037),(.069,.034,.137),'dark',.01)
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
 box((0,-.037,.063),(.075,.104,.022),'gun')
 for i in [-1,1]:
  box((i*.031,-.04,.094),(.011,.05,.066),'dark',.005)
  rod((i*.034,-.04,.083),(i*.046,-.04,.083),.014,'gun')
 box((0,-.04,.127),(.072,.05,.012),'dark',.005)
 box((0,-.068,.064),(.026,.005,.006),'gold')
 part='Magazine'
 box((0,.104,-.118),(.062,.092,.17),'dark',.009,(.12,0,0))
 for j in range(6):box((0,.11+j*.002,-.081-j*.021),(.064,.094,.006),'gun')
 box((0,.116,-.202),(.068,.098,.017),'sand')
 if hands:
  part='Hands';grip()
  arm((-.33,-.31,-.34),(-.074,.167,-.074),(-.035,.235,-.05))
  for j in range(4):
   oval((.021,.199+j*.026,-.042),(.051,.026,.037),'glove')
   oval((.042,.199+j*.026,-.029),(.021,.026,.035),'pad')
  oval((-.046,.241,.001),(.031,.117,.041),'pad')
rifle(True);save('ar07')
part='Slide'
box((0,.039,.006),(.057,.265,.058),'gun',.009)
box((0,.044,-.026),(.058,.239,.028),'dark')
box((0,-.05,-.09),(.048,.067,.129),'rubber',.009,(-.2,0,0))
for i in [-1,1]:
 for j in range(8):box((i*.029,-.081+j*.008,.003),(.003,.004,.035),'dark')
 box((i*.016,-.075,.04),(.012,.024,.016),'dark')
 box((i*.016,-.088,.04),(.005,.002,.005),'ivory')
box((0,.144,.04),(.009,.019,.016),'team')
box((0,.055,.034),(.033,.073,.003),'steel')
rod((0,.161,0),(0,.182,0),.016,'dark')
part='Hands';grip();arm((-.22,-.385,-.34),(-.06,-.078,-.135),(-.031,-.023,-.113))
save('p12')
part='Baton'
rod((0,0,-.145),(0,0,.37),.02,'gun',.014)
for i in range(10):rod((0,0,-.146+i*.014),(0,0,-.135+i*.014),.024,'rubber')
rod((0,0,.35),(0,0,.375),.019,'gold')
arm((.12,-.33,-.33),(.04,-.055,-.094),(0,0,-.065))
save('baton')
part='Body'
oval((0,0,1.175),(.456,.297,.585),'cloth')
box((0,0,1.22),(.434,.32,.39),'vest',.065)
oval((0,0,.944),(.414,.289,.28),'fold')
box((0,0,1.015),(.45,.32,.071),'rubber',.029)
box((0,.165,1.014),(.112,.034,.062),'steel')
for i in [-1,1]:
 box((i*.144,0,1.395),(.084,.305,.071),'belt',.031)
 for j in range(5):box((0,.162*i,1.15+j*.047),(.36,.018,.026),'belt')
 box((0,.181*i,1.326),(.235,.012,.063),'team')
 box((i*.226,0,1.008),(.089,.122,.16),'belt',.018)
 for j in range(3):
  x=(j-1)*.118;box((x,i*.19,1.15),(.107,.078,.164),'belt',.014)
  box((x,i*.201,1.192),(.112,.084,.075),'vest',.011)
  box((x,i*.244,1.171),(.026,.012,.067),'fold')
rod((0,0,1.39),(0,.023,1.58),.096,'glove')
oval((0,.025,1.598),(.226,.246,.289),'glove')
oval((0,.017,1.711),(.282,.307,.214),'vest')
box((0,.027,1.681),(.289,.317,.055),'belt',.025)
box((0,.024,1.799),(.059,.174,.035),'belt',.014)
box((0,.183,1.714),(.094,.034,.082),'gun',.013)
box((0,.188,1.718),(.052,.042,.044),'rubber')
box((0,.135,1.627),(.253,.101,.091),'rubber',.038)
box((0,.15,1.632),(.232,.091,.068),'glass',.028)
box((0,.141,1.541),(.138,.067,.096),'fold',.03)
for i in [-1,1]:
 oval((i*.128,.018,1.605),(.058,.114,.145),'dark')
 box((i*.143,.024,1.694),(.025,.176,.039),'gun')
 a=(i*.222,0,1.342);e=(i*.284,.105,1.092);w=(-.105 if i<0 else -.033,.334-i*.135,1.261)
 oval(a,(.188,.192,.191),'cloth')
 rod(a,e,.092,'cloth',.073)
 rod(Vector(a).lerp(Vector(e),.3),Vector(a).lerp(Vector(e),.52),.095,'team')
 oval(e,(.162,.159,.162),'pad')
 rod(e,w,.075,'cloth',.054)
 oval(w,(.115,.148,.118),'glove')
rod((-.065,.003,1.326),(-.065,.733,1.295),.026,'gun')
box((-.065,.266,1.311),(.082,.36,.115),'dark',.018)
box((-.065,.49,1.306),(.079,.216,.082),'sand',.009)
box((-.065,.339,1.196),(.056,.079,.141),'gun')
box((-.065,.276,1.399),(.054,.075,.069),'gun')
for j in range(6):box((-.065,.411+j*.031,1.307),(.082,.019,.044),'dark')
for i in [-1,1]:
 part='Left' if i<0 else 'Right'
 x=i*.115;foot=i*.088
 rod((x,0,.949),(x*1.25,foot,.5),.111,'cloth',.09)
 box((x*1.76,.03,.704),(.079,.15,.197),'fold',.028)
 box((x*1.78,.03,.756),(.084,.16,.075),'vest',.019)
 rod((x*1.22,foot,.509),(x*1.57,foot-.035,.13),.089,'fold',.063)
 oval((x*1.25,foot,.511),(.188,.18,.193),'cloth')
 box((x*1.25,foot+.072,.511),(.135,.064,.149),'pad',.03)
 for j in range(3):box((x*1.25,foot+.105,.48+.032*j),(.097,.011,.014),'rubber')
 box((x*1.57,foot-.034,.148),(.146,.166,.177),'rubber',.029)
 box((x*1.57,foot+.016,.076),(.158,.272,.118),'glove',.036)
 box((x*1.57,foot+.016,.022),(.163,.277,.042),'rubber',.015)
save('operator')
