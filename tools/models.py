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
 pix=np.ones((size,size,4),dtype='float32')
 pix[:,:,:3]=np.clip(rgb+grain[:,:,None],0,1)
 im=b.data.images.new(key,width=size,height=size,alpha=False)
 im.pixels.foreach_set(pix.ravel());im.pack()
 nodes=materials[key].node_tree
 tex=nodes.nodes.new('ShaderNodeTexImage');tex.image=im
 nodes.links.new(tex.outputs['Color'],nodes.nodes.get('Principled BSDF').inputs['Base Color'])
texture('cloth',[(43,48,44),(73,78,67),(94,97,77),(123,117,91)])
texture('vest',[(91,82,61),(100,90,68),(109,99,77),(114,104,81)])
texture('glove',[(30,31,31),(35,37,37),(39,40,40),(44,46,46)])
def sleeve(start,end,r1,r2):
 a=Vector(start);d=Vector(end)-a;q=d.to_track_quat('Z','Y')
 vs=[];fs=[];n=20;rows=26
 for j in range(rows+1):
  t=j/rows
  for i in range(n):
   u=2*m.pi*i/n
   crease=m.sin(t*37+2*m.sin(u*2+t*9))*.052+m.sin(t*68+u*3)*.024
   r=(r1+(r2-r1)*t)*(1+crease+.04*m.cos(3*u+t*4)+.065*m.sin(t*m.pi))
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
def arm(a,w,p):
 sleeve(a,w,.066,.044)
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
  part='Support'
  arm((-.33,-.31,-.34),(-.074,.167,-.074),(-.035,.235,-.05))
  for j in range(4):
   oval((.021,.199+j*.026,-.042),(.051,.026,.037),'glove')
   oval((.042,.199+j*.026,-.029),(.021,.026,.035),'pad')
  oval((-.046,.241,.001),(.031,.117,.041),'pad')
rifle(True);save('ar07')
part='Slide'
box((0,.039,.006),(.057,.265,.058),'gun',.009)
part='Frame'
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
part='Support';arm((-.22,-.385,-.34),(-.06,-.078,-.135),(-.031,-.023,-.113))
save('p12')
part='Baton'
rod((0,0,-.145),(0,0,.37),.02,'gun',.014)
for i in range(10):rod((0,0,-.146+i*.014),(0,0,-.135+i*.014),.024,'rubber')
rod((0,0,.35),(0,0,.375),.019,'gold')
arm((.12,-.33,-.33),(.04,-.055,-.094),(0,0,-.065))
save('baton')
part='Body'
oval((0,0,1.175),(.456,.297,.585),'cloth')
box((0,0,1.22),(.419,.303,.39),'vest',.042)
oval((0,0,.944),(.373,.278,.257),'cloth')
box((0,0,1.015),(.45,.32,.071),'rubber',.029)
box((0,.165,1.014),(.112,.034,.062),'steel')
for i in [-1,1]:
 box((i*.144,0,1.395),(.084,.305,.071),'belt',.031)
 for j in range(5):box((0,.162*i,1.15+j*.047),(.36,.018,.026),'belt')
 box((0,.181*i,1.326),(.216,.012,.054),'team')
 box((i*.226,0,1.008),(.089,.122,.16),'belt',.018)
 for j in range(3):
  x=(j-1)*.118;box((x,i*.19,1.15),(.107,.078,.164),'belt',.014)
  box((x,i*.201,1.192),(.112,.084,.075),'vest',.011)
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
 o=oval((0,.001,1.398+j*.016),(.345-j*.011,.32-j*.007,.098),'fold' if j%3==0 else 'cloth')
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
part='Head'
rod((0,0,1.39),(0,.023,1.58),.096,'glove')
oval((0,.025,1.598),(.228,.247,.305),'glove')
for j in range(4):
 oval((0,-.009,1.524+j*.026),(.229,.235,.127),'glove')
for i in [-1,1]:
 rod((i*.102,.019,1.644),(i*.066,.097,1.506),.012,'belt')
 rod((i*.091,.136,1.69),(i*.126,-.08,1.693),.012,'belt')
 box((i*.103,.111,1.741),(.056,.05,.024),'vest',.007,(-.58,.5*i,0))
 for j in range(3):
  rod((i*.138,-.036+j*.029,1.63),(i*.157,-.036+j*.029,1.63),.004,'steel',n=8)

oval((0,.017,1.711),(.282,.307,.214),'vest')
box((0,.027,1.681),(.289,.317,.055),'belt',.025)
box((0,.024,1.799),(.059,.174,.035),'belt',.014)
box((0,.183,1.714),(.094,.034,.082),'gun',.013)
box((0,.188,1.718),(.052,.042,.044),'rubber')
# Visor envolvente, filtro frontal, raíles y auriculares.
oval((0,.118,1.553),(.176,.144,.146),'rubber')
box((0,.189,1.553),(.094,.021,.078),'pad',.009)
for k in range(5):box((0,.201,1.528+k*.012),(.073,.006,.006),'rubber')
for i in [-1,1]:
 part='Head'
 box((i*.057,.134,1.627),(.126,.066,.079),'rubber',.025,(0,-i*.082,-i*.31))
 box((i*.057,.145,1.629),(.112,.059,.063),'glass',.024,(0,-i*.082,-i*.31))
 rod((i*.072,.123,1.538),(i*.103,.158,1.525),.042,'pad')
 rod((i*.103,.158,1.525),(i*.107,.164,1.523),.034,'dark')
 oval((i*.126,.018,1.605),(.059,.118,.15),'dark')
 oval((i*.148,.02,1.611),(.024,.091,.109),'belt')
 box((i*.137,.024,1.694),(.025,.176,.039),'gun')
 for k in range(6):
  box((i*.151,-.039+k*.024,1.696),(.009,.013,.024),'rubber')
 for k in [-1,1]:
  rod((i*.134,k*.044,1.634),(i*.141,k*.071,1.686),.005,'steel')
 box((i*.08,.034,1.784),(.042,.133,.019),'belt',.006,(0,i*.54,0))
 for k in range(3):
  rod((i*.083,.138,1.698+k*.009),(i*.086,.141,1.698+k*.009),.004,'steel',n=8)
 side='L' if i<0 else 'R'
 part='Upper'+side
 a=(i*.222,0,1.342);e=(i*.284,.105,1.092);w=(-.091 if i<0 else -.048,.334-i*.135,1.252)
 oval(a,(.172,.168,.17),'cloth')
 sleeve(a,e,.091,.073)
 rod(Vector(a).lerp(Vector(e),.3),Vector(a).lerp(Vector(e),.52),.103,'team')
 part='Fore'+side
 oval(e,(.169,.167,.172),'fold')
 sleeve(e,w,.075,.054)
 oval(w,(.095,.108,.089),'glove')
 for k in range(4):
  oval((w[0]-.038*i,w[1]+(k-1.5)*.026,w[2]+.021),(.046,.025,.064),'pad')
 if i<0:
  for j in range(4):
   oval((-.033,.429+j*.027,1.266),(.055,.027,.054),'glove')
   oval((-.022,.429+j*.027,1.285),(.028,.026,.034),'pad')
  oval((-.112,.481,1.306),(.032,.096,.044),'glove')
part='Rifle'
for k in range(18):box((-.065,.163+k*.025,1.375),(.05,.013,.011),'gun')
for k in range(5):rod((-.065,.64+k*.018,1.296),(-.065,.651+k*.018,1.296),.029,'dark')
for k in range(5):box((-.065,.339,1.14+k*.025),(.06,.081,.008),'dark')
rod((-.065,.003,1.326),(-.065,.733,1.295),.026,'gun')
box((-.065,.266,1.311),(.082,.36,.115),'dark',.018)
box((-.065,.49,1.306),(.079,.216,.082),'sand',.009)
box((-.065,.339,1.196),(.056,.079,.141),'gun')
for side in [-1,1]:box((-.065+side*.029,.276,1.399),(.009,.065,.067),'gun')
box((-.065,.276,1.434),(.065,.065,.008),'gun')
for j in range(6):box((-.065,.411+j*.031,1.307),(.082,.019,.044),'dark')
part='Pistol'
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
 part='ShinL' if i<0 else 'ShinR'
 sleeve((x*1.22,foot,.509),(x*1.57,foot-.035,.13),.084,.062)
 oval((x*1.25,foot,.511),(.188,.18,.193),'cloth')
 box((x*1.25,foot+.072,.511),(.135,.064,.149),'pad',.03)
 for j in range(3):box((x*1.25,foot+.105,.48+.032*j),(.097,.011,.014),'rubber')
 part='BootL' if i<0 else 'BootR'
 box((x*1.57,foot-.034,.148),(.146,.166,.177),'rubber',.029)
 box((x*1.57,foot+.016,.076),(.158,.272,.118),'glove',.036)
 box((x*1.57,foot+.016,.022),(.163,.277,.042),'rubber',.015)
 for j in range(4):box((x*1.57,foot+.053,.129+j*.021),(.097,.015,.008),'pad',.002,(0,(-1)**j*.11,0))
save('operator')
