"""Mimic Keep - Iron Colossus.  Eight individually posed rigid assemblies.
Blender 5.1.2 -b -t 4 --factory-startup --python-exit-code 1 -P build_iron.py
Append -- --proof to generate a quick half-scale proof only.
Coordinates use one world unit per Godot pixel, centred at the sole.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, sqrt, radians
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
proof='--proof' in sys.argv
sc.name='Mimic Keep   /   The Iron Colossus'
sc.unit_settings.system="NONE"
sc.render.engine='CYCLES'
sc.cycles.samples=4 if proof else 16
sc.cycles.device="CPU"
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.cycles.transparent_max_bounces=6
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_x=2048
sc.render.resolution_y=1024
sc.render.resolution_percentage=50 if proof else 100
sc.render.filepath=str(D/'iron.png')
sc.view_settings.view_transform='Standard'
sc.world=bpy.data.worlds.new('Cornflower sky')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(0.48,0.62,0.88,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=0.68
pitch=0.185
cam=bpy.data.objects.new('Orthographic  /  2 px per unit',bpy.data.cameras.new('Sheet camera'))
sc.collection.objects.link(cam)
cam.location=(0,-1800*cos(pitch),1800*sin(pitch))
cam.rotation_euler=(pi/2-pitch,0,0)
cam.data.type='ORTHO'
cam.data.ortho_scale=1024
cam.data.clip_end=3600
sc.camera=cam
def light(name,pos,strength,radius,color):
 data=bpy.data.lights.new(name,'AREA')
 data.energy=49*strength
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
dark=mat('Case-hardened steel','293555',.36,.37)
metal=mat('Steel  /  cornflower','506788',.4,.4)
steel=mat('Steel  /  lit plane','93afc9',.34,.34)
silver=mat('Steel  /  freshly cut','c4e2ed',.34,.27)
bronze=mat('Bronze  /  shadow','924626',.45,.54)
brass=mat('Brass  /  lip','ef9c49',.34,.4)
fire=mat('Forge  /  enamel','ff3317',0,.32,1.1)
coal=mat('Forge  /  molten gold','ffaf3e',0,.36,2.5)
pearl=mat('Sun glint','ebffff',0,.38,.55)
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
 if sum(x*points[(i+1)%len(points)][1]-z*points[(i+1)%len(points)][0] for i,(x,z) in enumerate(points)) < 0: points=points[::-1]
 v=[(x,dy,z) for dy in [-depth*.5,depth*.5] for x,z in points]
 n=len(points)
 f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 for i in range(n):
  j=(i+1)%n
  f.append((j,i,i+n,j+n))
 return bevel(mesh(name,v,f,pt,m),b)


# Shared meshes, hand-set joint transforms in each collection.
from mathutils import Euler
gold=mat('Fire gilding','ffb84d',.48,.31)
gem=mat('Seed of wrath','ff1810',.03,.33,.64)
wine=mat('Royal velvet','7c122c',0,.72)
scarlet=mat('Woven crimson','cd2639',0,.59)
linen=mat('Ivory','ffe6ae',0,.45)
high=mat('Pale fire gold','fff38c',.14,.34,.83)
cold=mat('Blue laminate','384c79',.4,.32)
ash=mat('Tempered iron','182343',.36,.44)
frost=mat('Ground edge','acd5fb',.44,.26)
tab={}
def assembly(name,origin,rotation,artist):
 global parent
 old=parent
 frame=bpy.data.objects.new(name,None)
 coll.objects.link(frame)
 frame.parent=parent
 frame.location=origin
 frame.rotation_euler=tuple(radians(r) for r in rotation)
 frame.empty_display_size=4
 if name in tab:
  for base in tab[name]:
   linked=base.copy()
   coll.objects.link(linked)
   linked.parent=frame
 else:
  parent=frame
  artist()
  tab[name]=[o for o in coll.objects if o.parent==frame]
  parent=old
 return frame

def profile(name,points,y,depth,m,b=1,s=1):
 return prism(name,(0,y,0),[(s*x,z) for x,z in points],depth,m,b)
def pin(x,y,z,r=2.4):
 disc('Rivet seat',(x,y,z),r*1.4,1.8,ash,.4)
 disc('Gilt plug',(x,y-1,z),r,2.4,gold,.64)
def crystal(name,x,y,z,w,h,m,depth=3):
 return prism(name,(x,y,z),[(0,-h*.5),(w*.5,0),(0,h*.5),(-w*.5,0)],depth,m,.58)
def tine(name,ringlist,color):
 verts=[]
 n=10
 for i,(x,y,z,r) in enumerate(ringlist):
  a=Vector(ringlist[max(0,i-1)][:3]);b=Vector(ringlist[min(len(ringlist)-1,i+1)][:3])
  vec=(b-a).normalized()
  normal=Vector((0,1,0));binormal=vec.cross(normal).normalized()
  normal=binormal.cross(vec).normalized()
  for j in range(n):
   u=j*2*pi/n
   verts.append(Vector((x,y,z))+r*(normal*cos(u)+binormal*sin(u)))
 faces=[tuple(reversed(range(n)))]
 for start in range(0,len(verts)-n,n):
  for j in range(n):
   k=start+(j+1)%n; faces.append((start+j,k,k+n,start+j+n))
 faces.append(tuple(range(len(verts)-n,len(verts))))
 return mesh(name,verts,faces,(0,0,0),color)
def helmet():
 # Open T visor. Brow and cheek guards are separate plates, a keyed ridge runs to the apex.
 box('Great helm',(0,1,2),(56,43,52),metal,10)
 box('Nape mantle',(0,8,-10),(63,30,25),cold,6)
 box('Visor shadow',(0,-19,-1),(55,13,31),ink,6)
 box('Grille',(0,-21,-15),(36,11,23),dark,4)
 for s in (-1,1):
  box('Floating cheek',(s*24,-15,-9),(10,18,25),steel,3,-s*.08)
  profile('Jawline',[(17,-11),(25,-1),(28,-12),(21,-26),(15,-21)],-25,4,cold,1.18,s)
  pin(23*s,-27,-11,1.38)
  profile('Cut eye',[(2,0),(21,6),(17,-4),(8,-6),(3,-4)],-27,4,fire,1.1,s)
  profile('Living ember',[(5,-1),(18,3),(15,-2),(8,-4)],-29.2,2,coal,.54,s)
  profile('Brow shadow',[(1,-1),(26,7),(27,16),(0,12)],-27.2,5,ash,1,s)
  profile('Brow blade',[(0,1),(28,10),(26,21),(0,14)],-28.2,5,frost,1.5,s)
  profile('Gilding',[(0,1),(28,10),(27,13),(1,5)],-31,2,gold,.58,s)
  profile('Upper cheek',[(16,-6),(22,1),(21,-12),(13,-19),(12,-12)],-28,4,metal,1,s)
  for k in range(2):
   box('Breather',(s*(3.9+k*5.2),-26.5,-16.6+k*1.9),(3.3,3.1,12.8-k*2.2),ink,1.2,-s*.05)
  # Swept horn, flared root and gilded bindings.
  def path(a):return [(x*s,y,z,r) for x,y,z,r in a]
  tine('Horn socket',path([(23,0,11,12),(31,1,13,12.6),(37,1,16,10)]),ash)
  tine('Gilded collar',path([(31,1,13,13),(35,1,15,12.5),(38,1,17,11)]),gold)
  tine('Ivory tusk',path([(36,1,16,10),(42,1,20,9),(49,0,27,7.3),(53,-2,37,5),(53,-5,45,3),(51,-7,53,.23)]),linen)
  tine('Horn band',path([(43,1,21,9.65),(46,1,24,8.4)]),bronze)
  pin(32*s,-11,13,2.15)
 # Three elevated points to the coronet
 profile('Iron crown',[(-24,16),(-29,39),(-12,30),(0,51),(12,30),(29,39),(24,16),(0,10)],-11.8,19,bronze,1.55)
 profile('Crown face',[(-24,16),(-28,39),(-11,28),(0,51),(11,28),(28,39),(24,16),(0,10)],-22.3,4,gold,1)
 profile('Front shield',[(-19,18),(-22,29),(-9,23),(0,40),(9,23),(22,29),(19,18),(0,11)],-24.4,3,metal,.9)
 crystal('Crown setting',0,-28,24,19,28,brass,6)
 crystal('Crown heart',0,-32,24,12,18,gem)
 crystal('Crown fire',-1,-34,25,5,10,coal)
 crystal('Nasal',0,-32,6,10,23,gold)
 
def cuirass():
 box('Boiler',(0,0,-2),(82,54,65),dark,12)
 box('Belt',(0,-2,-28),(84,55,12),ash,4)
 box('Belt rail',(0,-2,-34),(84,54,5),brass,2)
 box('Clavicle',(0,-1,16),(95,58,35),cold,9)
 box('Breastplate',(0,-22,3),(81,22,45),metal,6)
 profile('Welded loin guard',[(-17,-28),(17,-28),(15,-59),(0,-68),(-15,-59)],-29,5,bronze,1)
 profile('House livery',[(-15,-27),(15,-27),(13,-57),(0,-64),(-13,-57)],-32,3,scarlet,1)
 crystal('Woven mark',0,-34,-49,14,20,gold)
 crystal('Woven mark',0,-36,-49,7,12,wine)
 for s in [-1,1]:
  profile('Cape skirt',[(4,20),(39,20),(49,-27),(58,-62),(35,-56),(27,-71),(7,-61)],23,5,wine,1,s)
  profile('Pauldrons / underside',[(11,2),(41,14),(45,32),(21,25)],-31,9,steel,2,s)
  profile('Rising edge',[(11,7),(41,19),(41,26),(11,14)],-36,3,frost,.95,s)
  profile('Lower rib',[(11,-18),(38,-13),(40,-20),(12,-24)],-33,4,cold,.95,s)
  for i in range(3):
   box('Air louvre',(s*(26+i*5.1),-33,-3),(3.25,2.5,10+i*1),ink,.86,s*-.31)
  for z in (11,-17):pin(s*38,-35,z,1.6)
  profile('Hip plate',[(14,-29),(38,-23),(46,-39),(35,-48),(17,-43)],-27,9,metal,2,s)
  profile('Hip trim',[(18,-39),(36,-42),(44,-35),(45,-40),(35,-47),(17,-43)],-31,3,steel,.75,s)
  pin(s*32,-32,-32,2.0)
 # Large layered forge, with radial clamps and a floating fire diamond.
 for r,y,d,m in [(24,-33,7,ink),(22,-37,6,bronze),(20,-40,5,gold),(17,-42,5,ash),(14.2,-45,4,gem),(11,-47,2,fire)]:
  disc('Crucible',(0,y,-3),r,d,m,.72)
 for i in range(8):
  a=2*pi*i/8
  box('Lock lug',(20*sin(a),-42,-3+20*cos(a)),(5.6,4.5,7.8),steel if i%2 else brass,.9,a)
 crystal('Heart',(0),-49,-3,17.4,26,coal)
 crystal('Core',0,-51,-3,8.5,16,high)

def pauldron(s):
 # The armor flares outward and downward.
 def shell(name,points,depth,y,m,b):profile(name,points,y,depth,m,b,s)
 shell('Lower plate',[(-20,7),(17,4),(30,-14),(20,-24),(-17,-18)],39,1,dark,3)
 shell('Lap plate',[(-21,20),(7,19),(22,11),(32,-8),(23,-16),(-21,-8)],46,1,metal,4)
 shell('Winged trim',[(-22,3),(24,-6),(29,-13),(23,-17),(-20,-8)],48,0,brass,1.8)
 shell('Pauldrons',[(-26,6),(-19,23),(2,24),(20,19),(29,-3),(24,-7),(-23,1)],48,0,cold,3.0)
 shell('Crest plate',[(-23,7),(-21,19),(-14,26),(7,26),(21,19),(29,2)],48,-1,steel,2.6)
 shell('Leading bevel',[(-23,6),(-22,14),(24,5),(29,0)],5,-24,frost,1.4)
 shell('Shade',[(-21,5),(30,-4),(27,-10),(-20,-1)],5,-24,dark,1.2)
 pin(1*s,-26,2,3.3)
 for x,z,dx,dz,r in [(0,23,8,23,8),(16,15,15,14,6.65),(24,4,17,5,5)]:
  def line(a,r1,b,r2):
   return [(s*(x+f*dx),-1,z+f*dz,rr) for f,rr in [(a,r1),(b,r2)]]
  tine('Socket',line(-.25,r*1.32,.18,r*1.25),ash)
  tine('Spike mount',line(.12,r*1.26,.25,r*1.14),gold)
  tine('Spike',line(.20,r,1,.2),silver)
 
def gauntlet(s):
 box('Palm',(0,-1,0),(41,39,41),ash,7)
 box('Wrist',(0,1,20),(40,39,25),dark,6)
 box('Vambrace',(0,0,15),(45,46,23),cold,5)
 for z in [7,23]:box('Cuff',(0,0,z),(46,47,6),brass,2.3)
 profile('Forearm sigil',[(-14,21),(14,21),(12,14),(0,8),(-12,14)],-24,4,gold,1)
 profile('Inlay',[(-9,19),(9,19),(0,13)],-26,2,wine,.65)
 for n in range(3):
  x=(n-1)*12.3
  z=-5-abs(n-1)*2.1
  box('Knuckle',(x,-18,z),(11.8,16,20),steel,3)
  box('Finger',(x,-14,-17),(11.5,21,12),metal,2.8)
  box('Stud',(x,-26,z+1),(7,4,8),dark,1.5)
  pin(x,-28,z+1,1.63)
 box('Thumb',(-18*s,-10,-3),(13.5,23,22),dark,4.3,s*.28)
 box('Thumb guard',(-20*s,-15,-4),(9,17,14),metal,3,s*.28)
 for z in [6,18]:
  tine('Spur',[(18*s,-1,z,5),(30*s,-1,z+6,.4)],steel)
 
def greave(s):
 box('Servo',(0,1,38),(25,30,40),ash,5)
 box('Greave',(0,1,28),(34,35,24),dark,4.5)
 box('Ankle cuff',(0,0,22),(36,38,7),brass,2.1)
 box('Sole',(0,-7,4.25),(41,54,9),ink,3.7)
 box('Tread',(0,-8,8),(42,55,6),dark,2.5)
 box('Sabaton',(0,-7,14),(40,54,17),metal,4)
 box('Toe',(0,-26,14),(40,20,14),steel,4)
 box('Tongue',(0,-16,22),(34,15,8),cold,2)
 profile('Poleyn',[(-18,41),(-10,46),(10,46),(18,41),(15,28),(0,23),(-15,28)],-15,16,metal,3)
 profile('Point',[(-14,39),(0,43),(14,39),(13,35),(0,39),(-13,35)],-23,3,steel,1)
 pin(0,-24,33,3)
 for i in (-1,1):
  box('Rib',(i*9,-34,13.8),(3.5,5,9),cold,1.2)
 
def hinge(name,a,b):
 a,b=Vector(a),Vector(b)
 o=box(name,(a+b)/2,(29,31,(b-a).length+11),dark,6)
 o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
 return o
 
def pose(i,label):
 global parent,coll
 coll=bpy.data.collections.new('%02d  /  %s'%(i,label))
 sc.collection.children.link(coll)
 parent=bpy.data.objects.new('Colossus - '+label,None)
 coll.objects.link(parent)
 parent.scale=(.966,)*3
 lift=(2.87,1.25,2.87,1.25,2.0,4.42,2.0,3.2)[i]
 parent.location=(256*((i%4)-1.5),0,(128-256*(i//4)-96+7.5+lift)/cos(pitch))
 bend=[0,0,0,0,7,13,-5,12][i]
 turn=[-6,0,6,0,-4,4,-11,10][i]
 lean=[0,2,0,-2,1,-4,-7,6][i]
 x=[0,3,0,-3,0,1,-3,3][i]
 y=[0,0,0,0,8,-7,0,-6][i]
 z=[94,98,94,98,77,88,97,82][i]
 torso=assembly('Breastplate',(x,y,z),(bend,lean,turn),cuirass)
 p=parent
 parent=torso
 head=assembly('War mask',(0,-5,49 if i!=4 else 45),([-1,-4,-1,-4,0,-4,-6,-7][i],-lean*.35,-turn*.68),helmet)
 for s in [-1,1]:
  shoulder=(s*63,1,19)
  front= [ -1,0,1,0,0,0,0,0][i]*s
  assembly('Pauldron '+str(s),shoulder,([0,0,0,0,-9,11,-4,12][i],{4:9,5:-8,6:-14 if s>0 else 4,7:7}.get(i,front*2)*s,0),lambda:pauldron(s))
 parent=p
 for s in [-1,1]:
  if i<4:
   stride=(1 if i==0 else -1 if i==2 else 0)*s
   walkup=max(0,s*(1 if i==1 else -1 if i==3 else 0))
   leg=(s*25,-11*stride,walkup*11)
   fist=(s*71+x,stride*24-13,z-40-8*stride)
   rotation=(stride*6,s*4,s*-6)
  else:
   leg={4:(s*35,s*6,0),5:(s*28,-s*17,6 if s<0 else 0),6:(s*33,6*s,0),7:(s*34,-10*s,0)}[i]
   fist={4:(s*86,21,64),5:(s*53,-63,76),6:(69,-51,160) if s>0 else (-72,-8,62),7:(57,-71,39) if s>0 else (-81,9,70)}[i]
   rotation={4:(-15,s*-9,s*9),5:(-8,s*40,s*-6),6:(7,153,6) if s>0 else (4,-4,0),7:(-10,19,-12) if s>0 else (-14,5,0)}[i]
  assembly('Sabaton '+str(s),leg,(0,0,s*(6 if i<4 else 13)),lambda:greave(s))
  side=-s if i==6 and s>0 else s
  glove=assembly('Gauntlet '+str(side),fist,rotation,lambda:gauntlet(side))
  glove.scale=((1.21 if i in [6,7] and s>0 else 1.17 if i==5 else 1),)*3
  start=torso.rotation_euler.to_matrix()@Vector((s*63,1,19))+Vector(torso.location)
  hinge('Upper arm',start,Vector(fist))
  hinge('Femur',Vector(leg)+Vector((0,0,32)),(x+23*s,0,z-29))
 parent["pose"]=label
 
for i,label in enumerate(('Stomp L','Pass L','Stomp R','Pass R','Gather','Headlong','Wind up','Hammer')):
 pose(i,label)

# Keep the sockets in each collection easily locatable when art-directing effects.
bpy.context.view_layer.update()
for i,c in enumerate(sc.collection.children):
 core=next(o for o in c.objects if o.name.startswith("Core"))
 v=core.matrix_world.translation
 x=v.x-(i%4-1.5)*256
 y=128-256*(i//4) - (v.y*sin(pitch)+v.z*cos(pitch)) - 56
 print('POSE %d reactor at %.2f %.2f relative to the boss centre'%(i,x,y))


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
   area.spaces.active.region_3d.view_distance=1240
   area.spaces.active.region_3d.view_perspective='CAMERA'
   area.spaces.active.shading.color_type='MATERIAL'
sc.render.filepath=str(D/'proof.png') if proof else '//iron.png'
sc.render.use_file_extension=True
sc.render.fps=8
sc.frame_start=1
sc.frame_end=8
bpy.context.preferences.filepaths.save_version=0
if not proof: bpy.ops.wm.save_as_mainfile(filepath=str(D/'iron.blend'),compress=True)
bpy.ops.render.render(write_still=True)

