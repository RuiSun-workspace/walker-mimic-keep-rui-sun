"""Mimic Keep • The Harvest King
Build and render in Blender 5.1 with
    blender -b --factory-startup -t 4 -P build_straw.py
Add -- --quick to inspect a half-resolution proof instead of exporting.
The collections are jointed poses, with mesh data linked across the 8 parts of the gait atlas.
One world unit occupies 2 pixels; foot baseline is y=448 in each 512 px square.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, sqrt, radians
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Mimic Keep   /   The Harvest King'
sc.render.engine='CYCLES'
proof='--quick' in sys.argv
sc.cycles.samples=3 if proof else 12
sc.cycles.adaptive_threshold=.085
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.cycles.transparent_max_bounces=6
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_x=2048
sc.render.resolution_y=1024
sc.render.resolution_percentage=50 if proof else 100
sc.render.filepath=str(D/'straw.png')
sc.view_settings.view_transform='Standard'
sc.world=bpy.data.worlds.new('Cornflower sky')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(0.48,0.62,0.88,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=0.68
pitch=0.149
cam=bpy.data.objects.new('Orthographic  /  2 px per unit',bpy.data.cameras.new('Sheet camera'))
sc.collection.objects.link(cam)
cam.location=(0,-550*cos(pitch),550*sin(pitch))
cam.rotation_euler=(pi/2-pitch,0,0)
cam.data.type='ORTHO'
cam.data.ortho_scale=1024
cam.data.clip_end=1600
sc.camera=cam

def light(name,direction,power,angle,color):
 data=bpy.data.lights.new(name,'SUN')
 data.energy=power
 data.angle=radians(angle)
 data.color=color
 obj=bpy.data.objects.new(name,data)
 sc.collection.objects.link(obj)
 obj.location=Vector(direction)*20
 obj.rotation_euler=(-Vector(direction)).to_track_quat('-Z','Y').to_euler()
light('Softbox  /  butter',(-.56,-1,1.28),3.05,29,(1,.83,.6))
light('Cool rim',(.65,.87,.9),4.4,25,(.5,.73,1))
light('Low bounce',(.68,-1,.04),1.2,33,(.7,.82,1))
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
dark=mat('Case-hardened steel','293555',.36,.37)
metal=mat('Steel  /  cornflower','506788',.4,.4)
steel=mat('Steel  /  lit plane','93afc9',.34,.34)
silver=mat('Steel  /  freshly cut','c4e2ed',.34,.27)
bronze=mat('Bronze  /  shadow','924626',.45,.54)
brass=mat('Brass  /  lip','ef9c49',.34,.4)
fire=mat('Forge  /  enamel','ff3317',0,.32,1.1)
coal=mat('Forge  /  molten gold','ffaf3e',0,.36,2.5)
pearl=mat('Sun glint','ebffff',0,.38,.55)

honey=mat('Honey straw','ffca68',0,.7)
gold=mat('Linen twine','ffe492',0,.7)
sack=mat('Hessian','ef9f57',0,.86)
felt=mat('Felt hat','85422e',0,.82)
leather=mat('Leather','461f20',0,.72)
leaf=mat('Sage','398560',0,.69)
red=mat('Vermilion scarf','f23628',0,.63)
ruby=mat('Piping','ff682d',0,.63)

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
def box(name,pt,dims,m,b=0,tilt=0,spin=0):
 x,y,z=[d/2 for d in dims]
 a=[(i*x,j*y,k*z) for k in [-1,1] for j in [-1,1] for i in [-1,1]]
 o=mesh(name,a,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(2,6,7,3),(0,4,6,2)],pt,m)
 o.rotation_euler=(0,tilt,spin)
 return bevel(o,b)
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
def disc(name,pt,r,t,m,b=.1):
 o=lathe(name,pt,[(-t/2,r,r),(t/2,r,r)],m,24,False)
 o.rotation_euler.x=pi/2
 return bevel(o,b)
def prism(name,pt,points,depth,m,b=.1):
 v=[(x,dy,z) for dy in [-depth*.5,depth*.5] for x,z in points]
 n=len(points)
 f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 for i in range(n):
  j=(i+1)%n
  f.append((j,i,i+n,j+n))
 return bevel(mesh(name,v,f,pt,m),b)



# Individual parts are modelled once, then instanced around their own pivot in each pose.
import mathutils
from mathutils import Euler
def empty(name,p,link):
 o=bpy.data.objects.new(name,None)
 coll.objects.link(o)
 o.parent=link
 o.location=p
 o.empty_display_size=4
 return o
coll=bpy.data.collections.new('01   |   Stride, left')
sc.collection.children.link(coll)
base=empty('Foot plane',(0,0,0),None)
pieces={}
def part(key,link=base,at=(0,0,0)):
 global parent
 parent=pieces[key]=empty(key,at,link)
 return parent
clay=mat("Bridle leather","9f4224",.06,.75)
cane=mat("Burnished wicker","bc662d",0,.68)
butter=mat("Wheat tips","ffdc75",0,.61,.11)
hide=mat("Deep burgundy","711c29",0,.77)
wool=mat("Wine wool","a62329",0,.8)
glove=mat("Boxing leather","7c3425",.08,.49)
root=mat("Black walnut","2e1d2b",.01,.69)
noir=mat("Charred sockets","180f1c",0,.86,0,.02)
flax=mat('Unbleached sailcloth','e4a35a',0,.79,.06)
topaz=mat("Candle gold","ffd269",.46,.35,.18)
garnet=mat("Garnet cabochon","e20e2c",.25,.21,.38)
cobalt=mat("Belt buckle","438d91",.18,.30)
def hoist(o,rot):
 o.rotation_euler=tuple(radians(t) for t in rot)
 return o
def tuft(p,v,r,m):
 return pipe('Straw', [p,tuple(p[i]+v[i]*.58+(1.3 if i==2 else 0) for i in range(3)),tuple(p[i]+v[i] for i in range(3))],r,m,[1,.84,.07])
def ruby_pin(p,r):
 x,y,z=p
 disc('Bezel',(x,y,z),r,2.1,brass,.45)
 disc('Gold lip',(x,y-1,z),r*.82,1.1,topaz,.27)
 ball('Garnet',(x,y-1.2,z),(r*.66,1.9,r*.66),garnet)
 ball('Gem reflection',(x-r*.24,y-2.65,z+r*.26),(.19*r,.6,.19*r),pearl)
torso=part('Mantle')
head=part('Lantern',torso)
# The hollow lantern mask and its straw mane.
for s in [-1,1]:
 for j in range(7):
  tuft((s*26,2,-14+4.5*j),(s*(19+3.1*cos(3*j)),-5,(j-3)*3.2),3.55,[honey,butter,cane][j%3])
 for j in range(4):
  tuft((s*27,-5,-11+6*j),(s*(14+2.5*sin(3*j)),-4,(j-2)*4),3.5,[sack,butter][j%2])
ball('Burlap mask',(0,0,0),(38,26,32),flax)
for s in [-1,1]:
 # Black scooped sockets and sidelong amber coals.
 x=16*s
 o=ball('Ragged eye socket',(x,-23,3),(12.35,3.35,8.05),noir,-.36*s)
 o.rotation_euler.z=.31*s
 o=ball('Candle glass',(x,-25,3),(9.65,2.95,5.85),fire,-.39*s)
 o.rotation_euler.z=.31*s
 o=ball('Candle flame',(x,-26.78,2.8),(6.95,1.63,4.7),coal,-.42*s)
 o.rotation_euler.z=.31*s
 ball('Eye glint',(x-.7,-28.13,3.6),(1.9,.89,3.9),pearl,-.2*s)
 pipe('Shaded brow',[(2*s,-26,3.7),(12*s,-28.7,8.2),(26*s,-23,13.9),(31*s,-19,17)],3.45,leather,[.56,1,.91,.22])
 pipe('Brow ridge',[(3*s,-26,6),(14*s,-27,11.5),(24*s,-23,15),(32*s,-16,18)],2.65,cane,[.33,1,.81,.14])
 # Stitch along temples.
 for j in range(3):
  x=(28.0+1.4*j)*s
  box('Side seam',(x,-17.7+1.26*j,-7+3.9*j),(5.1,2,1.7),leather,.63,-s*.04,s*.44)
# Closed, toothlike stitched smile following the spherical mask.
def cheek(x,z):
 return -26*sqrt(max(.03,1-(x/38)**2-(z/32)**2))
def mouth(x):
 return -12.9+.0104*x*x+abs(sin((x-1)/4))*1.2
pipe('Stitched scowl',[(x,cheek(x,mouth(x))-.9,mouth(x)) for x in range(-26,27,2)],1.94,noir,[min(1,(27-abs(x))*.38) for x in range(-26,27,2)])
for j,x in enumerate([-21,-14,-6,2,10,18,24]):
 z=mouth(x)
 pts=[]
 for t in [-1,0,1]:
  u=x+t*(1.2 if j%2 else -1.25)
  v=z+t*(3.45+cos(j*3)*.89)
  pts.append((u,cheek(u,v)-1.55,v))
 pipe('Twine',pts,1.15,leather,[.65,1,.68])
prism('Nose patch',(0,-26,-3),[(-4.4,-2.6),(4.4,-2.6),(.55,3.5)],3.5,clay,.55)
# Crooked felt hat. The brim ripples up at the edges, like a squash blossom.
hat=part('Broken crown',head,(0,.4,21.7))
hoist(hat,(-5.4,-5.7,2))
def brim():
 n=72
 v=[]
 rings=[(20,-.4),(45,.1),(54,.83),(56,1.87),(56,4.4),(54,5.8),(49,6.5),(37,6.7),(23,8)]
 for r,z in rings:
  for k in range(n):
   t=k*2*pi/n
   u=sin(t+1.2)+.72*cos(3*t+1.7)
   q=(r/56)**3
   v.append(((r+3*q*u)*cos(t),(.78*r+2*q*u)*sin(t),z+q*(2*u+9*cos(t)**6)))
 faces=[tuple(reversed(range(n)))]
 for idx in range(0,len(v)-n,n):
  for j in range(n):
   k=idx+(j+1)%n
   faces.append((idx+j,k,k+n,j+n+idx))
 faces.append(tuple(range(len(v)-n,len(v))))
 o=mesh('Rolled brim',v,faces,(0,0,0),felt,True)
 o.data.materials.append(leather)
 o.data.materials.append(cane)
 for f in o.data.polygons:
  if f.index<3*n+1:f.material_index=1
  elif f.index<4*n+1:f.material_index=2
brim()
lathe('Bent hat',(0,0,0),[(3,36,28),(8,35,27),(16,32,25,1.5),(25,30,23,1),(31,28,21,-2),(35,22,18,-6),(36,14,13,-6)],felt,44)
lathe('Crimson silk',(0,0,0),[(7,36.2,28.3),(8,36.2,28.6),(17.1,33.4,26.6,1),(18,32.35,25.4,1)],hide,44)
lathe('Silk binding',(0,0,0),[(7.7,36.5,28.7),(9.75,36.4,28.85)],red,48)
# Leaf silhouette recalls the tiny field scarecrow.
pipe('Feather spine',[(-21,-17,9),(-33,-13,26),(-46,-7,42)],1.17,topaz,[1,.89,.26])
for j in range(4):
 ball('Feather',(-30-3.7*j,-14+2*j,21+5.3*j),(4.75-j*.59,2.75,9.6),leaf,-.64+.1*j)
ruby_pin((-22,-22.5,12),4.7)
# A little torn sun crown wraps the top of the hat, red enamel insets.
crown=part('Sun crown',hat,(1,0,23))
hoist(crown,(2.5,13,-3))
lathe('Brass circlet',(0,0,0),[(-1,30,24),(0,31,25),(5.3,31.5,25.1),(6.1,30.9,24.2)],brass,48)
lathe('Gold thread',(0,0,0),[(.85,31.45,25.25),(2.8,31.55,25.41)],topaz,48)
for i in range(8):
 a=i*pi/4
 x=29*sin(a);y=-22.5*cos(a)
 height=20 if i%2==0 else 15.5
 k=prism('Crown point',(x,y,5),[(-12.9,-1.1),(12.9,-1.1),(10.5,4.2),(0,height),(-10.5,4.2)],3.93,topaz,.8)
 k.rotation_euler.z=a
 for z,thick,c in [(height,2.55,topaz),(height+.15,1.86,garnet)]:
  v=1.6 if c==garnet else 0
  ball('Crown bead',(x+v*sin(a),y-v*cos(a),5+z),(thick,thick,thick),c)
ruby_pin((0,-25.6,9.6),6.3)


# Barrel chest, patch seam, stout rope belt and windblown scarf.
parent=torso
lathe('Canvas coat',(0,0,0),[(-7,33,19),(-6,41,23),(1.5,44,26),(8,40,24),(14,37,23),(26,41,25),(42,47,27),(56,45,25),(64,32,23),(68,21,16)],cane,48)
lathe('Golden surcoat',(0,-1,0),[(12,38,24),(30,44,26),(50,45,27),(61,38,24),(68,22,19)],sack,48)
for j in range(-6,7):
 x=j*5.9
 tuft((x,-14,-1),(x*.18,-2,-11+sin(j*4)*3.6),3.85,[honey,butter,cane][j%3])
pipe('Centre piping',[(0,-28.7,50),(0,-27.8,34),(0,-26.4,15)],1.4,clay)
for z in (26.5,39.5):
 disc('Button',(0,-29,z),3.4,1.8,leather,.66)
 disc('Button inset',(0,-30,z),1.9,.75,brass,.24)
for s in [-1,1]:
 x=s*22.5
 z=34+s*4
 p=part('Patch '+str(s),torso,(x,-22.65,z))
 hoist(p,(-4,12*s,21*s))
 box('Sewn patch',(0,0,0),(16.8,2.9,15.15),leaf if s<0 else ruby,1.34)
 for t in [-1,1]:
  for u in [-1,1]:
   box('Bar tack',(4*t,-1.64,u*7),(1.59,1.18,5.2),leather,.33,.23*u)
 parent=torso
 # The scarf trails behind the upper arm on the left.
 for j in range(6):
  tuft((s*(13+3*j),2,59),(s*(5+j*3.15),5,22-j*2+4*sin(4*j)),3.91,honey if j%2 else butter)
lathe('Leather girdle',(0,0,0),[(5,40,23.5),(6,42,25.5),(14,40.5,25.3),(18,40.5,25.2),(19,39,24.8)],leather,44)
for k in [0,1]:
 pts=[]
 for j in range(-9,10):
  a=j*pi/19.8
  pts.append((40*sin(a),-26*cos(a),10+4*k+.66*sin(a*22+k*pi)))
 pipe('Sash',pts,2.3,gold if k else honey)
box('Octagonal buckle',(0,-27.25,12),(18,4.7,18),brass,1.9,pi/4)
box('Buckle',(0,-30,12),(13.8,3,13.8),topaz,1.3,pi/4)
box('Enamel',(0,-32,12),(10,2,10),leaf,.84,pi/4)
box('Sun inlay',(0,-33.5,12),(5.8,1.8,5.8),gold,.63,pi/4)
# Overlapping folded scarf, ochre-gold leaf brooch.
ball('Folded silk',(0,-2,59),(42,29,14),wool,.04)
ball('Scarf',(0,-5,63),(40.2,30,12.2),red,-.056)
pipe('Silk piping',[(-31,-23,61),(-11,-34,58),(7,-34,59),(21,-30,60),(32,-22,65)],1.77,ruby,[.1,.84,1,.78,.15])
ball('Silk knot',(-27,-26,60),(12,10,10),hide)
ruby_pin((-27,-36,60),8.7)
scarf=part('Scarf tails',torso,(-31,8,63))
prism('Tail',(0,0,0),[(-57,7),(-45,17),(-56,26),(-34,28),(-7,17),(10,0),(-2,-8),(-17,4),(-34,11)],5.4,red,1.16)
pipe('Silk piping',[(-8,-3,7),(-25,-3,17),(-41,-3,20),(-54,-3,25)],1.71,ruby,[.16,.95,.86,.21])

# Jointed arms. Long cuffs, four knuckles and fanned straw inside the rolled glove.
for s in [-1,1]:
 key=str(s)
 arm=part('Sleeve '+key,torso)
 lathe('Stuffed sleeve',(0,0,0),[(0,13,13),(.08,17,16),(.45,16,14),(.79,17,16),(1,14,13)],cane,26)
 elbow=part('Elbow '+key,torso)
 ball('Cuffed sleeve',(0,0,0),(17.6,15.9,17.4),sack)
 for j in (-1,0,1):
  box('Woven dart',(j*4,-14.1+2*abs(j),0),(2.2,2.2,6.3),felt,.69,-.43)
 lower=part('Arm '+key,torso)
 lathe('Leather vambrace',(0,0,0),[(0,13,12),(.4,15,14),(.65,15.9,15),(.96,16,16),(1,15,14)],glove,28)
 lathe('Brace trim',(0,0,0),[(.18,15,14),(.2,15.7,14.6),(.3,16.2,15.6),(.32,14,13)],clay,28)
 shoulder=part('Shoulder '+key,torso)
 ball('Padded shoulder',(0,0,0),(23,20,22),sack)
 for j in range(6):
  tuft((s*(4+j*2.8),0,3-j*.55),(s*(6+j*1.7),-3,22-3.4*j+3*sin(j*4.1)),4.35,[cane,honey,butter][j%3])
 for j in range(-1,2):
  box('Sleeve seam',(s*(7+j*3.96),-18+j,3-j*3.65),(2,2,6.8),glove,.73,-.63*s)
 glove_joint=part('Gauntlet '+key,torso)
 for j in range(7):
  a=j*pi/3.5
  tuft((15*sin(a),13*cos(a),16),(12*sin(a),9*cos(a),13.4+4.6*cos(3*j)),4.2,[honey,butter,cane][j%3])
 lathe('Wrist brace',(0,0,0),[(7,17,16),(10,22,19),(21,22,19),(24,20,17)],leather,24)
 for z in (10,21):
  lathe('Gauntlet ring',(0,0,z),[(-1.7,21,19),(-.95,22.85,19.7),(.95,22.85,19.7),(1.68,21,19)],brass,24)
 for j in [-1,0,1]:
  ball('Brace stud',(13*j,-19+abs(j)*3,15.5),(2.95,2.24,2.95),topaz)
 box('Clenched fist',(0,-1,-3),(42,37,34),glove,9.9)
 box('Palm',(0,-.5,-11),(40,37,23),root,8.1)
 for j in [-1.5,-.5,.5,1.5]:
  x=j*9.7
  y=-17+1.22*abs(j)
  z=-7+2.4*abs(j)
  box('Finger',(x,y,z),(9.3,14.2,23),clay,4.25,.025*j)
  box('Knuckle wrap',(x,y-4.4,z+3.9),(8.4,6.7,10.9),cane if abs(j)>1 else sack,2.5,.025*j)
 box('Thumb',(-16.8*s,-18,2.6),(14,15,23),glove,6.24,.73*s)
 box('Thumb patch',(-17.2*s,-22,4),(11.4,9,15.2),cane,4.32,.73*s)

 # Sturdy wooden boots with rolled cuffs, brass studs, a projecting toe and dark sole.
 leg=part('Leg '+key)
 lathe('Padded leg',(0,0,0),[(0,12,11),(.26,14.8,13.2),(.92,14.3,14.0),(1,13,13)],glove,24)
 foot=part('Boot '+key)
 box('Heel',(0,-6,4),(36.7,46,8),root,3.3)
 for j in range(3):
  box('Tread',(0,-20+14*j,.3),(30,5,2.1),leather,.97)
  for u in [-1,1]:
   box('Tread nail',(u*11,-20+14*j,-.65),(3.4,3.4,1.15),cane,.56)
 box('Gaiter',(0,-1,16),(33,31,27),leather,7.2)
 box('Toe box',(0,-14,12),(37.1,33,17.2),clay,7.9)
 box('Toe guard',(0,-23.4,11),(37.5,17.7,13.55),glove,5.8)
 box('Welt',(0,-8,6.7),(37.5,47.8,3),cane,1.39)
 for k in (-1,1):
  ball('Rivet',(s*10*k,-32,12),(2.53,1.42,2.52),brass)
 box('Cuff',(0,0,26.5),(36,35,12.7),clay,4.65)
 box('Ankle band',(0,0,27),(36.75,36.85,6.4),glove,2.42)
 box('Buckle',(6*s,-18.45,27),(10,3,9.6),brass,1.35)
 box('Buckle inset',(6*s,-20,27),(5.4,2,4.5),leather,.91)
 for j in range(5):
  tuft(((j-2)*5,-10.3,31),((j-2)*3,-2.4,8+3.6*cos(3*j)),3.5,honey if j%2 else butter)


def place(o,pos,rot=(0,0,0)):
 o.location=pos
 return hoist(o,rot)
def span(o,a,b):
 o.location=a
 d=Vector(b)-Vector(a)
 o.scale=(1,1,d.length)
 o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
def configure(frame,P):
 # torso, head and scarf in contrasting arcs. X pitches forward, Y rocks side to side.
 dt=[1,0,-1,0,0,0,0,0][frame]
 sw=[0,1,0,-1,0,0,0,0][frame]
 row=[((0,0,47),(0,0,-5)),((3,0,51),(0,2,0)),((0,0,47),(0,0,5)),((-3,0,51),(0,-2,0)),
      ((-6,4,54),(-7,-5,-8)),((3,-5,38),(9,2,7)),((0,3,50),(-6,1.5,0)),((0,-5,35),(14,0,0))][frame]
 place(P['Mantle'],*row)
 place(P['Lantern'],(0,-3,89),[(-2,3,4),(-1,-3.4,0),(-2,-2.2,-4),(-1,3.5,0),(3,7,6),(-4,-6,-6),(-2,-4,-4),(-7,6,0)][frame])
 P['Scarf tails'].rotation_euler.y=radians([-.8,-15,3,17,-3,24,-18,25][frame])
 for s in [-1,1]:
  key=str(s)
  d=s*dt
  sh=(49*s,0,47)
  if frame<4:
   boot=((25*s,-12*d,abs(sw)*max(0,s*sw)*14+max(0,-d)*7),(-7*d+max(0,sw*s)*9,-3*s,7*s))
   hand=((69*s,21*d-10,13-d*10+sw*s*3),(-d*17,10*s,3*s+4*d))
  elif frame==4:
   boot=((-28,3,0),(1,4,-8)) if s<0 else ((23,-37,52),(-36,-8,8))
   hand=((75*s,1 if s>0 else 16,28+3*s),(-14,s*22,6*s))
  elif frame==5:
   boot=((29*s,-41 if s>0 else 11,0),(0,-2*s,7*s))
   hand=((76*s,-31,8-5*s),(-19,10*s,-9*s))
  elif frame==6:
   sh=(51*s,-1,55)
   hand=((84*s,-23,108),(-6,171*s,-5*s))
   boot=((27*s,-2,0),(0,-3*s,7*s))
  else:
   hand=((62*s,-41,7),(-10,-17*s,11*s))
   boot=((26*s,4,0),(0,-2*s,7*s))
  b=place(P['Boot '+key],*boot)
  c=place(P['Gauntlet '+key],*hand)
  place(P['Shoulder '+key],sh,(0,6*s+sw*6,4*s))
  wrist=c.location+c.rotation_euler.to_matrix()@Vector((0,0,14))
  elbow=(Vector(sh)+wrist)*.5
  elbow+=Vector((8*s,5,1))
  if frame==5:elbow+=Vector((0,3,0))
  if frame==6:elbow+=Vector((9*s,6,-8))
  if frame==7:elbow+=Vector((4*s,4,-7))
  place(P['Elbow '+key],elbow,(0,-15*s,0))
  span(P['Sleeve '+key],sh,elbow)
  span(P['Arm '+key],elbow,wrist)
  span(P['Leg '+key],b.location+Vector((0,0,18)),Vector((19*s,0,row[0][2]+4)))
def duplicate(name):
 global coll
 original=coll0
 coll=bpy.data.collections.new(name)
 sc.collection.children.link(coll)
 copies={}
 for p in original.objects:
  o=p.copy()
  coll.objects.link(o)
  copies[p]=o
 for p,o in copies.items():
  if p.parent is not None:o.parent=copies[p.parent]
 return copies[base],{k:copies[v] for k,v in pieces.items()}
coll0=coll
groups=[]
for frame,name in enumerate(['Left','02   |   Pass, left','03   |   Stride, right','04   |   Pass, right',
                             '05   |   Stomp, overhead','06   |   Stomp, plant','07   |   Pummel, rise','08   |   Pummel, crash']):
 anchor,p=duplicate(name) if frame else (base,pieces)
 configure(frame,p)
 groups.append((anchor,p,coll))
bpy.context.view_layer.update()
# Align the lowest sole on each step with the same screen baseline.
up=Vector((0,sin(pitch),cos(pitch)))
for i,(anchor,p,c) in enumerate(groups):
 heights=[up.dot(o.matrix_world@v.co) for o in c.objects if o.name.startswith('Heel') for v in o.data.vertices]
 zmin=min(heights)
 scale=.925
 anchor.scale=(scale,)*3
 y=(128 if i<4 else -128)-93.7
 x=-384+256*(i%4)
 anchor.location=(x,0,(y-zmin*scale)/cos(pitch))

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
grow.inputs['Size'].default_value=2 if proof else 4
ink_layer=node('CompositorNodeSetAlpha',-60,-60)
ink_layer.inputs['Image'].default_value=lin('131b32')
combine=node('CompositorNodeAlphaOver',165,135)
out=node('NodeGroupOutput',390,135)
for a,ap,b,bp in [(src,'Alpha',grow,'Mask'),(grow,0,ink_layer,'Alpha'),(ink_layer,0,combine,'Background'),(src,'Image',combine,'Foreground'),(combine,0,out,'Image')]:
 g.links.new(a.outputs[ap],b.inputs[bp])
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_distance=1300
   area.spaces.active.region_3d.view_perspective='CAMERA'
   area.spaces.active.shading.color_type='MATERIAL'

sc.render.filepath=str(D/'proof.png') if proof else '//straw.png'
sc.render.use_file_extension=True
sc.render.fps=8
sc.frame_start=1
sc.frame_end=8
bpy.context.preferences.filepaths.save_version=0
if not proof:
 bpy.ops.wm.save_as_mainfile(filepath=str(D/'straw.blend'),compress=True)
bpy.ops.render.render(write_still=True)

