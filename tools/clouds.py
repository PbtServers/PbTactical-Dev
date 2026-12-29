# PbTactical MIT. Run in Blender from the project root.
# Render seamless cloud opacity over a hemisphere using projected noise.
import bpy, numpy as np, os
rng=np.random.default_rng(1408)
w,h=2048,1024
az=np.arange(w)*np.pi*2/w
alt=np.arange(h//2)*np.pi/h+.001
r=1/np.maximum(np.tan(alt),.06)
x=r[:,None]*np.cos(az)*.7
y=r[:,None]*np.sin(az)
def field(x,y):
 g=rng.normal(size=(256,256))
 u=np.floor(x).astype(int);v=np.floor(y).astype(int)
 a=x-u;b=y-v
 a=a*a*(3-2*a);b=b*b*(3-2*b)
 return sum(g[(v+j)%256,(u+i)%256]*(a if i else 1-a)*(b if j else 1-b) for i in [0,1] for j in [0,1])
def smooth(a):
 t=np.clip(a,0,1)
 return t*t*(3-2*t)
a=x+.32*field(x*.65,y*.65)
b=y+.25*field(x*.7,y*.7)
f=sum(.56**i*field(a*1.25*2**i,b*1.25*2**i) for i in range(7))
f+=.21*field(x*2,y*9)
density=smooth((f+.12)/1.44)*smooth((alt[:,None]-.028)*7)
light=np.clip(.96-.12*density+.085*(np.roll(f,5,axis=1)-f),.68,1)
pixels=np.zeros((h,w,4),dtype='float32')
pixels[h//2:,:,:3]=light[:,:,None]*[.96,.98,1]
pixels[h//2:,:,3]=density*.89
im=bpy.data.images.new('Clouds',width=w,height=h,alpha=True)
im.pixels.foreach_set(pixels.ravel())
im.filepath_raw=os.path.abspath('art/clouds.png');im.file_format='PNG';im.save()
