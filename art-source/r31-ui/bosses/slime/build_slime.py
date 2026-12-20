"""Mimic Keep | Tidal Empress (Slime Mother)
Run: blender -b -t 4 --factory-startup --python-exit-code 1 -P build_slime.py
Optional quick look: append -- --preview
Eight editable poses on a 4 x 2 atlas, 2 pixels per world unit.
Placement target within each 512px cell: centre 256px, ground 448px.
Uses common material and mesh primitives from the project's bestiary builder.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, sqrt, radians
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Mimic Keep   /   Slime Mother'
sc.render.engine='CYCLES'
preview='--preview' in sys.argv
sc.cycles.samples=4 if preview else 14
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.cycles.transparent_max_bounces=6
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_x=2048
sc.render.resolution_y=1024
sc.render.resolution_percentage=50 if preview else 100
sc.render.filepath=str(D/'slime.png')
sc.view_settings.view_transform='Standard'
sc.world=bpy.data.worlds.new('Cornflower sky')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(0.48,0.62,0.88,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=0.68
pitch=0.185
cam=bpy.data.objects.new('Orthographic  /  2 px per unit',bpy.data.cameras.new('Sheet camera'))
sc.collection.objects.link(cam)
cam.location=(0,-1900*cos(pitch),1900*sin(pitch))
cam.rotation_euler=(pi/2-pitch,0,0)
cam.data.type='ORTHO'
cam.data.ortho_scale=1024
cam.data.clip_end=3500
sc.camera=cam
def light(name,pos,strength,radius,color):
 data=bpy.data.lights.new(name,'AREA')
 data.energy=3.6*strength*16
 data.shape='DISK'
 data.size=radius*4
 data.color=color
 obj=bpy.data.objects.new(name,data)
 sc.collection.objects.link(obj)
 obj.location=Vector(pos)*4
 obj.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
light('Softbox  /  butter',(-335,-390,480),490000,285,(1,.85,.63))
light('Cool rim',(320,200,390),700000,248,(.48,.78,1))
light('Low bounce',(270,-450,50),158000,350,(.72,.83,1))
def lin(col):
 return tuple(((int(col[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1.,)
def mat(name,col,metal=0,rough=.54,glow=0,spec=.32):
 m=bpy.data.materials.new(name)
 m.diffuse_color=lin(col)
 m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=lin(col)
 p.inputs['Metallic'].default_value=metal
 p.inputs['Roughness'].default_value=rough
 p.inputs['Specular IOR Level'].default_value=spec
 if glow:
  p.inputs['Emission Color'].default_value=lin(col)
  p.inputs['Emission Strength'].default_value=glow
 return m
ink=mat('Indigo soot','11152c',0,.7,0,.02)
pearl=mat('Sun glint','ebffff',0,.38,.55)
aqua=mat('Gel  /  cap','4ee6fc',.04,.31,.25)
bubble=mat('Gel  /  bubbles','72f8ff',0,.32,.3)
rasp=mat('Gel  /  blush','ff8c86',0,.52,.16)
def gel_shader():
 m=mat('Water  /  blue depths','5ee7f9',0,.22,.0,.24)
 tree=m.node_tree
 p=tree.nodes.get('Principled BSDF')
 def node(t,x,y):
  n=tree.nodes.new('ShaderNode'+t)
  n.location=(x,y)
  return n
 coord=node('TexCoord',-1100,200)
 z=node('SeparateXYZ',-900,200)
 tree.links.new(coord.outputs['Generated'],z.inputs[0])
 ramp=node('ValToRGB',-675,240)
 cr=ramp.color_ramp
 cr.elements.remove(cr.elements[1])
 for i,(at,c) in enumerate([(0,'8efaf7'),(.12,'34dcfa'),(.42,'0866c9'),(.7,'0c9ee9'),(1,'75ffff')]):
  q=cr.elements.new(at) if i else cr.elements[0]
  q.position=at
  q.color=lin(c)
 tree.links.new(z.outputs[2],ramp.inputs[0])
 layer=node('LayerWeight',-890,-90)
 mix=node('MixRGB',-260,120)
 mix.inputs[2].default_value=lin('073677')
 tree.links.new(layer.outputs['Facing'],mix.inputs[0])
 tree.links.new(ramp.outputs[0],mix.inputs[1])
 tree.links.new(mix.outputs[0],p.inputs['Base Color'])
 tree.links.new(mix.outputs[0],p.inputs['Emission Color'])
 p.inputs['Emission Strength'].default_value=.22
 p.inputs['Coat Weight'].default_value=.22
 return m
gel=gel_shader()
def obj(name,data,xyz,m):
 o=bpy.data.objects.new(name,data)
 coll.objects.link(o)
 o.parent=parent
 o.location=xyz
 o.data.materials.append(m)
 return o
def mesh(name,points,faces,loc,material,smooth=False):
 d=bpy.data.meshes.new(name)
 d.from_pydata(points,[],faces)
 d.update()
 if smooth:
  for f in d.polygons:f.use_smooth=True
 return obj(name,d,loc,material)
def bevel(o,r):
 if r>0:
  v=o.modifiers.new('Rolled edge','BEVEL')
  v.width=r
  v.segments=3
  v.harden_normals=True
  o.modifiers.new('Face normals','WEIGHTED_NORMAL')
 return o
def lathe(name,pt,profile,m,n=32,smooth=True):
 vs=[]
 for row in profile:
  z,rx,ry,*offset=row
  dx=offset[0] if offset else 0.
  dy=offset[1] if len(offset)>1 else 0.
  for j in range(n):
   a=2*pi*j/n
   vs.append((rx*cos(a)+dx,ry*sin(a)+dy,z))
 f=[tuple(reversed(range(n)))]
 for i in range(0,len(vs)-n,n):
  for j in range(n):
   k=i+(j+1)%n
   f.append((i+j,k,k+n,i+j+n))
 f.append(tuple(range(len(vs)-n,len(vs))))
 return mesh(name,vs,f,pt,m,smooth)
def ball(name,pt,size,m,tilt=0):
 r,s,t=size
 rings=[(t*sin(a),r*cos(a),s*cos(a)) for a in [-pi/2+.008]+[pi*i/14 for i in range(-6,7)]+[pi/2-.008]]
 o=lathe(name,pt,rings,m,24)
 o.rotation_euler.y=tilt
 return o
def pipe(name,pts,r,m,radii=None):
 c=bpy.data.curves.new(name,'CURVE')
 c.dimensions='3D'
 c.resolution_u=6
 c.bevel_depth=r
 c.bevel_resolution=3
 c.use_fill_caps=True
 sp=c.splines.new('BEZIER')
 sp.bezier_points.add(len(pts)-1)
 for j,(p,v) in enumerate(zip(sp.bezier_points,pts)):
  p.co=v
  p.handle_left_type=p.handle_right_type='AUTO'
  if radii:p.radius=radii[j]
 return obj(name,c,(0,0,0),m)
def prism(name,pt,points,depth,m,b=.1):
 v=[(x,dy,z) for dy in [-depth*.5,depth*.5] for x,z in points]
 n=len(points)
 f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 for i in range(n):
  j=(i+1)%n
  f.append((j,i,i+n,j+n))
 return bevel(mesh(name,v,f,pt,m),b)

# Only a few accents should be visible at play size, with deep violet at the edge of the tide.
midnight=mat('Breakwater','092767',.03,.35,.04)
foam=mat('Whitecaps','b3fffe',.03,.28,.28)
surf=mat('Tide pool','10c9e3',.05,.22,.21)
rim=mat('Twilight','163588',.1,.34,.02)
tide=mat('Iris','ffd246',.08,.32,.65)
ivory=mat('Ivory','fffce8',.04,.43,.23)
lips=mat('Smile','611054',.06,.39,.22)
tongue=mat('Tongue','ff4b7f',0,.62,.23)
brass=mat('Gold braid','b66112',.48,.33,.08)
champagne=mat('Crown','ffaf28',.37,.34,.18)
gold=mat('Gilt edge','ffe373',.22,.28,.29)
pink=mat('Spinel','df104a',.1,.26,.39)
garnet=mat('Garnet','730934',.14,.42,.1)
lightpink=mat('Spinel facet','ff627a',.12,.31,.36)
opal=mat('Turquoise','158fb7',.13,.2,.39)

def pivot(name,center,tilt=0,stretch=(1,1,1)):
 global parent
 orig=parent
 o=bpy.data.objects.new(name,None)
 coll.objects.link(o)
 o.parent=parent
 o.location=center
 o.scale=stretch
 o.rotation_euler.y=tilt
 parent=o
 return orig

def smooth(shape):
 mod=shape.modifiers.new('Surface tension','SUBSURF')
 mod.levels=1
 mod.render_levels=2
 return shape

def pendant(x,y,z,size,stone,edge):
 rx,rz=size
 for scale,depth,m in [(1.29,0,brass),(1.15,-.69,gold),(.84,-1.3,stone)]:
  a,b=scale*rx,scale*rz
  prism('Bezel',(x,y+depth,z),[(0,-b),(a,0),(0,b),(-a,0)],2.8,m,.55)
 for u in [-1,1]:
  prism('Facet',(x,y-3.01,z),[(0,.77*rz),(0,.08*rz),(.72*rx*u,0)],.5,edge if u<0 else stone,.035)
 ball('Glimmer',(x-rx*.25,y-3.6,z+rz*.25),(rx*.125,.5,rz*.12),pearl)

def coronet(tilt,x,z):
 global parent
 origin=pivot('Nacre crown',(x,-1,z),tilt,(.96,.96,.96))
 # Back spikes first. The front crest can dip slightly when the queen lands.
 lathe('Coronet',(0,0,0),[(-4,33,25),(-2,36,28),(4,36,28),(15,38,29)],brass,48)
 lathe('Gold lip',(0,0,0),[(-4,34,27),(-3,38,29),(0,37,30),(3,35,28)],gold,56)
 lathe('Headband',(0,0,0),[(2,37,30),(5,37,30),(16,40,31)],champagne,56)
 lathe('Engraved trim',(0,0,0),[(3,37.8,30.8),(5,37.8,30.8)],brass,56)
 for s in [-1,1]:
  for i in range(2):
   wing=prism('Fluke',(s*(20+i*11),3+i*1,13-i*4),[(-12,-9),(10,-7),(18,22),(3,9),(-8,23)],7,champagne,1.7)
   wing.scale.x=s
  # A forged crest with a backwards wave hook.
  wing=prism('Finial',(0,-13,0),[(7,10),(27,6),(37,9),(48,40),(38,37),(28,27),(17,25),(8,28)],8,champagne,1.8)
  wing.scale.x=s
  arc=[(s*18,-18,14),(s*30,-18,22),(s*46,-18,38)]
  pipe('Swept gold',arc,2.1,gold,[.63,1,.8])
  ball('Crown bead',(46*s,-13,40),(4.5,4.5,4.7),gold)
  ball('Inlaid pearl',(46*s,-17,40.9),(1.9,1,1.9),ivory)
  arm=prism('Tiara',(0,-26,0),[(0,7),(28,5),(36,13),(39,29),(25,20),(18,22),(0,46)],7,champagne,1.4)
  arm.scale.x=s
  pipe('Tiara edging',[(0,-30,11),(17*s,-30,12),(29*s,-30,19),(38*s,-29,28)],1.7,gold,[1.1,1,1,.66])
  pendant(26*s,-31,12,(4.9,6.7),opal,aqua)
  ball('Pearl on circlet',(15*s,-32,8.1),(2.5,2.1,2.5),gold)
  ball('Pearl on circlet',(38.4*s,-26.5,28.5),(2.5,2.4,2.5),gold)
 for d,m,h in [(1.03,brass,0),(.99,champagne,-.6),(.85,gold,-1.3)]:
  prism('Foam crest',(0,-34+h,21),[(0,-23*d),(18*d,0),(0,30*d),(-18*d,0)],4,m,1.)
 pendant(0,-38,19,(9.4,14),pink,lightpink)
 ball('Nacre',(0,-34,51),(5,4.2,5),gold)
 ball('Nacre shine',(-1.1,-38,52),(1.7,.9,1.6),pearl)
 parent=origin

def drip(x,y,z,r,tilt=0):
 ball('Sea spray',(x,y,z),(.88*r,.81*r,1.13*r),gel,tilt)
 ball('Sea spray glint',(x-.24*r,y-.66*r,z+.41*r),(.28*r,.21*r,.31*r),pearl)

def hand(s,i):
 # Anchor and sweep adapt to the attack. Coordinate y tracks front/back weight shift.
 swing=[1,0,-1,0,0,0,0,0][i]*s
 x0=[79,79,79,78,86,73,81,87][i]
 z0=[73,59,73,88,32,29,114,29][i]+swing*9
 lean=[0,.12,0,-.13,.65,-.1,-.11,.32][i]+.14*swing
 y0=[1,-1,1,4,-4,16,-6,-40][i]+swing*9
 # Rear flukes continue the arc of the two arms and silhouette the face.
 
 r=(.97 if i!=7 else 1.04)
 def p(x,y,z): return ((x0+cos(lean)*x+sin(lean)*z)*s,y0+y,z0+cos(lean)*z-sin(lean)*x)
 def pp(x,y,z): return ((x0+x)*s,y0+y,z0+z)
 # Arm curves in front, then curls toward the crown. A backward trail on the jump.
 start=(40*s,3,28 if i!=5 else 55)
 mid=(s*(65 if i!=5 else 62),4+min(0,y0)*.52,20 if i!=5 else 41)
 elbow=pp(-2,4,-min(22,z0*.35))
 arm=[start,mid,elbow,p(2,1,1),p(2,.4,14),p(-4,0,23),p(-11,-1,28),p(-15,-1.5,35)]
 pipe('Breaker',arm,16.5*r,gel,[1.25,1.15,1,1.29,1.02,.72,.46,.04])
 # Full little roll of foam follows each crest.
 pipe('Gleaming curl',[p(16,-1,0),p(13,-5,18),p(5,-7,28),p(-5,-6,32),p(-15,-3,30),p(-19,-1,25)],6.5,foam,[.25,.77,1,1.26,.92,.07])
 for j,(x,z,q) in enumerate([(13,19,5.4),(4,28,7.4),(-5,31,6.5),(-14,29,4.6)]):
  ball('Whitecap',p(x,-9,z),(q,q*.91,q*.98),foam)
  if j==0 or j==2:
   ball('Foam shine',p(x-1,-14,z+1.5),(.45*q,1.6,.28*q),pearl)
 pipe('Tide line',[p(-8,-19,-7),p(3,-19,-2),p(8,-17,7),p(5,-16,16),p(-2,-15,19)],2.9,aqua,[.02,.7,1,.93,.04])
 for j,(x,z,q) in enumerate([(-6,-7,3.5),(9,6,3.8),(5,15,2.2)]):
  ball('Scattered foam',p(x,-19,z),(q,1.24,q),pearl if j==1 else bubble)
 # A second wavelet projects outwards to make an aggressive spiked silhouette.
 if i not in [4,7]:
  pipe('Surf fin',[p(4,8,6),p(18,8,13),p(24,7,25),p(24,6,33)],7.3,surf,[1.28,1,.48,.02])
  drip(*p(19,2,40+3*s),3.4,-s*.17)
 drip(*p(4,2,44+6*swing),4.7,-s*.25)
 drip(*p(-6,-1,40+5*swing),2.1,s*.15)
 if i==7:
  pipe('Impact jet',[pp(1,-4,-5),pp(13,-3,0),pp(21,1,10),pp(29,1,14)],6,surf,[1,.91,.45,.03])
  drip(*pp(28,0,21),3.6,s*.43)

profile=[(0,3,3),(1,26,20),(3,46,29),(5,56,36),(10,65,40),(23,68,43),(39,69,44),(58,69,44),(80,65,43),(95,59,40),(108,50,37),(117,41,31),(126,29,23),(131,14,11),(133,2,2)]
def surf_y(x,z):
 z=min(131,max(1,z))
 for lo,hi in zip(profile,profile[1:]):
  if lo[0]<=z<=hi[0]:
   t=(z-lo[0])/(hi[0]-lo[0])
   rr=lo[1]*(1-t)+hi[1]*t
   ry=lo[2]*(1-t)+hi[2]*t
   return -ry*sqrt(max(.012,1-(x/rr)**2))

def face(x,z,extra=0):return x,surf_y(x,z)-extra,z
def inlay(name,points,extra,material,bevel=.7):
 # Follow the curved facial surface. Triangulated solid projects from the jelly.
 mx=sum(x for x,z in points)/len(points)
 mz=sum(z for x,z in points)/len(points)
 coords=[face(x,z,extra) for x,z in points]+[face(mx,mz,extra+1.6)]
 n=len(points)
 faces=[(i,(i+1)%n,n) for i in range(n)]
 pts=points[0:2]+points[-1:]
 if ((pts[1][0]-pts[0][0])*(pts[2][1]-pts[0][1])-(pts[1][1]-pts[0][1])*(pts[2][0]-pts[0][0]))<0:
  faces=[(b,a,c) for a,b,c in faces]
 body=mesh(name,coords,faces,(0,0,0),material,True)
 body.modifiers.new('Emboss','SOLIDIFY').thickness=1.5
 return body

def child(j,i):
 global parent
 x=30*j
 z=25+1.9*cos(i*pi/2+j*2.45)+(3.5 if j else 0)
 origin=pivot('Slimelet pearl',face(x,z,-1.2),.1*j)
 parent.rotation_euler.z=j*.28
 ball('Deep bubble',(0,0,0),(11.7,4.6,11.4),rim)
 ball('Surface',(0,-.36,.6),(11,4.8,10.6),surf)
 baby=smooth(lathe('Slimelet',(0,-3,.3),[(-7,.1,.1),(-6,6.7,4.5),(-4,8.6,5),(1,7.65,5.3),(6,5.6,4.4,1),(7.7,2.1,1.8,2),(9.3,.5,.4,1.6)],foam,28))
 for s in [-1,1]:
  ball('Slimelet eye',(3*s,-8,1.6),(.98,.8,1.59),midnight)
 pipe('Slimelet grin',[(-1.35,-8.2,-.52),(0,-8.3,-1.25),(1.35,-8.2,-.52)],.52,midnight)
 ball('Bubble glint',(-6.2,-5.4,6.5),(3,1.1,1.71),pearl,-.59)
 ball('Bubble sparkle',(-8.64,-4.73,3.18),(1.22,.7,1.22),pearl)
 parent=origin

def empress(i):
 global coll,parent
 label=['Reef  /  left','Reef  /  down','Reef  /  right','Reef  /  up','Compress','Leap','Lift the tide','Undertow'][i]
 coll=bpy.data.collections.new('%02d   %s'%(i,label))
 sc.collection.children.link(coll)
 parent=bpy.data.objects.new(label,None)
 coll.objects.link(parent)
 parent.location=(-384+256*(i%4),0,((32 if i<4 else -224)+[5.8,5.9,5.8,5.85,5.86,4.77,5.82,8.22][i])/cos(pitch))
 w=[1,1.064,1,.94,1.15,.868,.96,1.11][i]
 h=[1,.884,1,1.068,.727,1.18,1.084,.86][i]
 sway=[1,0,-1,0,0,-.25,.12,.18][i]
 for s in [-1,1]:
  hand(s,i)
 # Rounded lobes, the edge of the pool turns under when she takes flight.
 for j in range(-2,3):
  x=26.5*j*w
  yy=-24+1.72*j*j
  z=11+(4*abs(j) if i==5 else 0)
  dims=(17.5*w,20,12+abs(j)*1.4)
  o=ball('Tide', (x,yy,z+3.44),dims,gel,.05*j)
  if abs(j)>0:
   for k in range(2):
    ball('Refraction',(x+j*k*4.1,yy-17.75+k*1.6,z+9+1.65*k),(2.75-1.1*k,1.62,2.02-.81*k),bubble)
 orig=pivot('Body',(0,0,0),.034*sway,(w,1,h))
 body=smooth(lathe('Abyssal mantle',(0,0,0),profile,gel,84))
 # Left-side catch lights and rising bubbles around the face.
 for x,z,size,tilt in [(-35,105,(10.5,2.5,5.1),-.53),(-46,95,(3.9,1.85,3.54),-.52),(45,99,(4.1,1.94,2.71),.69),(50,92,(1.94,1.5,1.62),0)]:
  glow=ball('Skylight',face(x,z,1.4),size,pearl if x<0 else aqua,tilt)
  glow.rotation_euler.z=.008*x
 for j in [-1,0,1]:
  child(j,i)
 for s in [-1,1]:
  for k,(x,z,r) in enumerate([(42,40,2.25),(48,46,1.5),(55,35,3.16),(51,25,1.61),(60,56,2.1)]):
   z+=2.3*sin(k*2+i*pi*.5)
   ball('Rising air',face(s*x,z,.5),(r,r*.7,1.03*r),aqua)
   if k%2==0:ball('Refracted light',face(s*x-.76,z+.8,2.02),(.94,.63,.94),pearl)
  # Winged upper lids and gold irises.
  def reflect(pts):return [(s*x,z) for x,z in pts]
  inlay('Eyeliner',reflect([(6,78),(12,68),(21,62),(30,60),(39,63),(45,71),(46,82),(53,93),(41,88),(38,92),(30,88),(18,82)]),2.4,ink)
  inlay('Amber eye',reflect([(12,76),(18,69),(24,66),(32,65),(38,69),(40,77),(40,84),(34,84),(24,80)]),4.36,tide)
  x=25*s
  ball('Abyssal pupil',face(x,74.25,6.46),(4.37,2.5,8.59),ink,-.115*s)
  ball('Pupil shine',face(x-1.23,77.09,8.95),(1.88,1.35,2.32),pearl)
  ball('Glint',face(x+.48,70.02,9.15),(.73,.66,1.03),aqua)
  def trail(name,path,r,m,strengths,d=5.8):
   pipe(name,[face(x*s,z,d) for x,z in path],r,m,strengths)
  trail('Wicked eye',[(5,75.5),(19,81.6),(37,88),(45,89),(55,97)],3.6,ink,[.37,.92,1.16,.66,.03])
  trail('Wing tip',[(41,82),(48,82),(54,87)],2.37,ink,[1.4,.86,.04])
  trail('Brow ridge',[(9,84),(26,93),(36,97)],2.5,rim,[.16,1,.06],2)
  trail('Cheek stripe',[(39,58),(48,61),(53,65)],1.65,bubble,[.21,1,.12],1.77)
  trail('Cheek stripe',[(43,54),(49,56),(52,60)],1.19,aqua,[.2,1,.1],1.5)
 # Fanged smile. Raise the jaw between wind-up and impact.
 amp=[1,1,1,1,1.24,1.36,1.6,1.4][i]
 def mouth(x,z):return x,56+(z-56)*amp
 def lip(pts):return [mouth(x,z) for x,z in pts]
 inlay('Grin',lip([(-23,60),(-18,53),(-13,47),(-7,44),(0,43),(7,44),(13,47),(18,53),(23,60),(10,57),(0,58),(-10,57)]),2.7,ink)
 inlay('Tongue',lip([(-10,48),(-5,46),(0,46),(6,46.5),(10,48),(6,50),(0,51),(-6,50)]),4.85,tongue)
 for s in [-1,1]:
  inlay('Ivory fang',lip([(17.2*s,57.1),(11.2*s,49.65),(9.9*s,55.9)]),5.45,ivory)
  pipe('Lip',[face(x*s,z,4.5) for x,z in lip([(0,57),(10,56.75),(17,58),(25,62)])],1.3,ink,[.9,.91,1,.09])
 parent=orig
 coronet([.055,.008,-.052,.004,.066,-.12,-.05,.06][i],4*sway,118*h)
for i in range(8):empress(i)


# Apply a one-pixel silhouette at gameplay scale without edging internal details.
sc.compositing_node_group=g=bpy.data.node_groups.new('Cel silhouette',type='CompositorNodeTree')
g.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
def node(t,x,y):
 o=g.nodes.new(t)
 o.location=(x,y)
 return o
src=node('CompositorNodeRLayers',-600,200)
grow=node('CompositorNodeDilateErode',-330,-60)
grow.inputs['Type'].default_value='Distance'
grow.inputs['Size'].default_value=1 if preview else 3
ink_layer=node('CompositorNodeSetAlpha',-60,-60)
ink_layer.inputs['Image'].default_value=lin('131b32')
combine=node('CompositorNodeAlphaOver',165,135)
out=node('NodeGroupOutput',390,135)
for a,ap,b,bp in [(src,'Alpha',grow,'Mask'),(grow,0,ink_layer,'Alpha'),(ink_layer,0,combine,'Background'),(src,'Image',combine,'Foreground'),(combine,0,out,'Image')]:
 g.links.new(a.outputs[ap],b.inputs[bp])
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_distance=1260
   area.spaces.active.region_3d.view_perspective='CAMERA'
   area.spaces.active.shading.color_type='MATERIAL'
sc.render.filepath='//slime.png'
sc.render.use_file_extension=True
sc.render.fps=8
sc.frame_start=1
sc.frame_end=8
bpy.context.preferences.filepaths.save_version=0
if preview:
 sc.render.filepath=str(D/'preview.png')
else:
 bpy.ops.wm.save_as_mainfile(filepath=str(D/'slime.blend'),compress=True)
bpy.ops.render.render(write_still=True)
