"""Mimic Keep · Mimi, the keeper of cards
Blender 5.1.2. Run: blender -b -t 5 --factory-startup --python-exit-code 1 -P build_mimi.py
The four pose collections are independent and their lid pivots are editable.
Each 480 x 440 tile uses four pixels per game unit. The ground lies at y = 412.
Use -- --proof to make a quick half-size preview. Outputs go beside this file.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, sqrt, radians
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Mimic Keep   /   Mimi at the gate'
sc.render.engine='CYCLES'
proof='--proof' in sys.argv or '--small' in sys.argv
small='--small' in sys.argv
sc.cycles.samples=4 if proof else 24
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.cycles.transparent_max_bounces=6
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_x=960
sc.render.resolution_y=880
sc.render.resolution_percentage=25 if small else (50 if proof else 100)
sc.render.filepath=str(D/'mimi.png')
sc.view_settings.view_transform='Standard'
sc.world=bpy.data.worlds.new('Cornflower sky')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(0.48,0.62,0.88,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=0.68
pitch=.156
cam=bpy.data.objects.new('Orthographic  /  4 px per unit',bpy.data.cameras.new('Sheet camera'))
sc.collection.objects.link(cam)
cam.location=(0,-550*cos(pitch),550*sin(pitch))
cam.rotation_euler=(pi/2-pitch,0,0)
cam.data.type='ORTHO'
cam.data.ortho_scale=240
cam.data.clip_end=1600
sc.camera=cam
def light(name,pos,strength,radius,color):
 data=bpy.data.lights.new(name,'AREA')
 data.energy=3.6*strength
 data.shape='DISK'
 data.size=radius
 data.color=color
 obj=bpy.data.objects.new(name,data)
 sc.collection.objects.link(obj)
 obj.location=pos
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
ink=mat('Indigo / outline','181127',0,.71,0,.05)
lining=mat('Wine / interior','3f1224',0,.86,.12,.03)
leather=mat('Leather','602432',0,.64)
berry=mat('Gumdrop','ab2748',0,.60,.18)
tongue=mat('Berry sorbet','fe5274',0,.48,.16)
sugar=mat('Tongue glimmer','ffb3af',0,.42,.24)
cream=mat('Fang / butter','ffedae',0,.39,.23)
sclera=mat('Eyes / marshmallow','ffefbc',0,.36,.31)
pupil=mat('Eyes / blueberry','13122c',0,.52,.0,.04)
iris=mat('Eyes / lagoon','1a6780',.07,.4,.2)
pearl=mat('Starlight','ffffff',0,.31,.79)
bronze=mat('Antique bronze','883516',.46,.46)
brass=mat('Treasure / honey','f28b20',.38,.38,.12)
gold=mat('Treasure / marigold','ffcb44',.31,.36,.17)
shine=mat('Treasure / light','ffea8d',.23,.33,.20)
wood=mat('Sapele','a53626',0,.68,.065)
warm=mat('Walnut','d65b2f',0,.68,.08)
russet=mat('Cherry','bb3720',0,.67,.08)
grain=mat('Inlay','f98846',0,.68,.06)
dark=mat('Clasp / blue-black steel','16324c',.35,.39)
teal=mat('Clasp / lagoon','01858e',.21,.29,.19)
jade=mat('Clasp / jade','2efad1',.21,.36,.4)
sky=mat('Clasp / sky','a0ffe3',.21,.36,.52)
def pivot(name,location,base):
 ob=bpy.data.objects.new(name,None)
 coll.objects.link(ob)
 ob.parent=base
 ob.location=location
 ob.empty_display_size=4
 return ob
def attach(ob,origin):
 # Articulate around the rear hinge while retaining model-space coordinates.
 ob.parent=origin
 ob.location-=origin.location
 return ob
def bend(x,z):
 # The vaulted roof has a second curve along the length of the trunk.
 return z+max(0,min(1,(z-42)/16))*(2.7-9.3*(x/42.5)**2)
def crown(name,x,w,z,span,height,m,b,base):
 # Elliptical vault with a straight fore edge.
 rim=[(-span,z),(span,z)]
 for j in range(25):
  t=pi*j/24
  rim.append((span*cos(t),base+height*sin(t)))
 cuts=18 if w>40 else 4
 vs=[(dx,y,bend(x+dx,h)) for dx in [w*((i/cuts)-.5) for i in range(cuts+1)] for y,h in rim]
 n=len(rim)
 faces=[tuple(reversed(range(n))),tuple(range(cuts*n,(cuts+1)*n))]
 for i in range(cuts):
  for j in range(n):
   k=(j+1)%n
   faces.append((i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j))
 return bevel(mesh(name,vs,faces,(x,0,0),m),b)
def lid_plank(name,y,z,width,m,angle,bulge):
 # Loft a shallow wooden slat, rolled along the length of the vault.
 vs=[]; faces=[]
 for k in range(21):
  x=(k-10)*3.94
  for dy,dz in [(-width/2,-1.25),(width/2,-1.25),(width/2,bulge),(-width/2,bulge)]:
   vs.append((x,y+dy*cos(angle)-dz*sin(angle),bend(x,z+dy*sin(angle)+dz*cos(angle))))
  if k==0:continue
  for j in range(4):
   a=(k-1)*4+j
   b=(k-1)*4+(j+1)%4
   faces.append((a,b,b+4,a+4))
 faces.extend([(3,2,1,0),(80,81,82,83)])
 return bevel(mesh(name,vs,faces,(0,0,0),m),.55)
def gem(name,x,y,z,w,h):
 def lozenge(a,b):return [(0,-b),(a,0),(0,b),(-a,0)]
 prism(name+' / steel',(x,y,z),lozenge(w+3,h+3),2.1,dark,.6)
 prism(name+' / rim',(x,y-1,z),lozenge(w+2,h+2),2.2,gold,.72)
 prism(name+' / well',(x,y-2,z),lozenge(w+.45,h+.45),1.6,dark,.35)
 co=[(u,0,v) for u,v in lozenge(w,h)]+[(0,-2,.85)]
 cut=mesh(name+' / cut stone',co,[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],(x,y-3,z),teal)
 for mm in [jade,sky,teal]:cut.data.materials.append(mm)
 for j,f in enumerate(cut.data.polygons):f.material_index=[0,1,2,3][j]
def stud(x,y,z,r=1.72):
 disc('Stamp / bronze',(x,y,z),r+.4,1.1,bronze,.3)
 ball('Stamp / gilding',(x,y-.8,z+.2),(r,.93,r),shine)
def tooth(x,y,base,r,h,up=False):
 # A gently curved tooth, rounded at the tip and planted into the jaw.
 points=[(0,.9*r,.88*r,0,0),(.16*h,r,.97*r,0,-.1),
     (.53*h,.67*r,.7*r,-x*.013,-.25),(.87*h,.27*r,.29*r,-x*.032,-.54),
     (.98*h,.15*r,.14*r,-x*.044,-.67),(h,.025*r,.02*r,-x*.046,-.69)]
 if not up:points=[(-z,a,b,p,q) for z,a,b,p,q in reversed(points)]
 lathe('Ivory / fang',(x,y,base),points,cream,24)
def eye(side,v):
 x=side*15.45
 z=51.8 if v!=2 else 53.2
 y=-22.15
 if v==1:
  for thick,dz,tint in [(2.55,-.5,ink),(1.45,.8,cream)]:
   pipe('Smile / eyelid',[(x+t,y-2.2,z+dz+3.4-.075*t*t) for t in [-9,-6,0,6,9]],thick,tint,[.14,.95,1,.95,.14])
  return
 wide=1.06 if v==3 else 1.0
 ball('Eye / bezel',(x,y,z),(12.7*wide,4.8,13.35*wide),ink)
 ball('Eye / ivory',(x,y-1.2,z+.15),(11.27*wide,5.0,11.84*wide),sclera)
 dx=-side*1.1 if v!=3 else -side*1.7
 dz=.52 if v==0 else (.12 if v==2 else -.83)
 q=.78 if v==3 else 1.0
 ex=x+dx; ez=z+.65+dz
 ball('Eye / dark iris',(ex,y-5.52,ez),(7.5*q,2.85,8.71*q),pupil)
 ball('Eye / lower sheen',(ex,y-7.41,ez-3.15*q),(5.16*q,.69,4.02*q),iris)
 ball('Eye / pupil',(ex,y-7.88,ez+1*q),(5.88*q,.77,6.5*q),pupil)
 ball('Eye / glint',(ex-2.35*q,y-8.78,ez+3.5*q),(2.62*q,.85,2.68*q),pearl)
 ball('Eye / star',(ex+2.86*q,y-8.73,ez-1.8*q),(1.02*q,.72,1.20*q),pearl)
 if v==3:
  pipe('Alarmed eyebrows',[(x+side*t,y-5.4, z+h) for t,h in [(-9,15),(-4,12),(1,9.2),(10,8.6)]],1.93,ink,[.6,1,.95,.05])
  ball('Tear',(x+side*7.6,y-5,z-8.1),(2.47,1.88,3.5),jade)
  ball('Tear / glint',(x+side*7.6-.52,y-6.2,z-7.2),(.85,.68,1),pearl)
def chest(v):
 global coll,parent
 title=['A   /   Eager','B   /   Blink','C   /   Card offer','D   /   In danger'][v]
 coll=bpy.data.collections.new(title)
 sc.collection.children.link(coll)
 cx=-60+120*(v%2)
 cz=55-110*(v//2)
 parent=pivot(title+'    Root',(cx,0,(cz-48+4.10)/cos(pitch)),None)
 opened=v==2
 scared=v==3
 # Two shoes and two brass rails. Shoulder plates have dark separation.
 box('Case / shadow',(0,0,11.8),(87,36,21.8),ink,3.4)
 box('Case / lacquer',(0,0,12.55),(84,38,17.8),wood,2.6)
 for j in range(2):
  box('Case / planks',(0,-18,8.6+6.74*j),(79,5.1,6.35),[warm,russet][j],.66)
 for s in [-1,1]:
  pipe('Case / grain',[(12*s,-20.65,14.6),(21*s,-20.66,15.3),(26*s,-20.67,14.9),(31*s,-20.63,14.9)],.63,grain,[.09,1,.78,.12])
  box('Feet / sole',(33.8*s,.0,3.9),(20,40,7.8),ink,2.1)
 box('Lower rail / shadow',(0,0,5.7),(89,40,6.8),bronze,1.95)
 box('Lower rail',(0,-.3,6.2),(88.7,41.6,4.3),brass,1.5)
 box('Lower rail / edge',(0,-21,7.28),(87,.94,1.03),gold,.4)
 box('Mouth / jaw',(0,0,21.0),(89.4,41,5.6),ink,1.66)
 box('Mouth / jaw gilt',(0,-.35,21.6),(89,42.25,3.74),brass,1.18)
 box('Mouth / upper gilding',(0,-21.57,22.85),(87,1.1,1.49),gold,.51)
 # The dark mouth has flexible side cheeks bridging the two shell halves.
 depth=40 if opened else (12 if scared else 16)
 top=23+depth
 box('Mouth / lining',(0,-.4,22+depth/2),(78,31,depth+5),leather,3)
 box('Mouth / inner lip',(0,-15,22.5+depth/2),(69,4.4,depth+3),lining,2.6)
 box('Mouth / velvet',(0,-16,25+depth/2),(62,4.25,depth),ink,1.8)
 for s in [-1,1]:
  box('Post / leather',(37*s,-15,23+depth/2),(9,10,depth+3),bronze,1.5)
  box('Post / spring',(37*s,-20,22.5+depth/2),(6.45,2.64,depth+4),brass,1.1)
  box('Post / light',(37*s-1,-21.4,22.5+depth/2),(1.7,1,depth+2),gold,.4)
  for zz in ([28,35,42,49,56] if opened else [28,34]):
   box('Post / line',(37*s,-21.5,zz),(6,.8,1.3),bronze,.43)
  box('Corner / shoe',(36*s,0,13.1),(14.9,42.2,21.2),bronze,2.7)
  box('Corner / gold',(36*s,-1.1,14.02),(13.63,42,20.3),brass,2.18)
  box('Corner / bevel',(36*s,-22.05,15.65),(9.66,1.7,16),gold,1.07)
  stud(36*s,-23.12,13.66,2.2)
  # Small handles peek out either side, with intentionally broad negative space.
  box('Handle / anchorage',(43*s,-.8,21),(5,18,11),bronze,1.65)
  pipe('Handle / loop',[(44*s,-4,22),(47*s,-6,21),(47.2*s,-6,14),(44*s,-6,12)],1.78,gold)
 for j in range(6):
  x=(j-2.5)*9.1
  if not scared and j in [3,4]:continue
  tooth(x,-19.5,22,3.46,[6.4,5.7,4.4,4.4,5.7,6.4][j]+(4 if opened else 0),True)
 if not scared:
  z=25.4 if not opened else 29.25
  x=9.5
  ball('Tongue / underside',(x,-20,z-1),(11.6,6.82,6.62 if not opened else 8.6),berry)
  ball('Tongue / top',(x,-20.9,z),(11.2,6.8,6.14 if not opened else 8.43),tongue)
  pipe('Tongue / centre',[(x-.7,-25.6,z+5.7),(x-1,-27.5,z+3.6),(x-.5,-27.9,z+.85)],.8,berry,[.06,1,.26])
  ball('Tongue / shine',(x+4.35,-27.2,z+2.77),(2.63,.72,.97),sugar,.12)
 else:
  ball('Worried / center',(0,-18.67,28.2),(8.2,2.33,5.66),lining)
 gem('Clasp',0,-22.7,12.35,6.32,6.92)
 for s in [-1,1]:
  stud(23*s,-20.8,12.4,1.34)
 # Rear pivot rotates the dome, eye sockets, rails and teeth as a single lid.
 pivot_at=pivot('Hinge / lid',(0,19,39),parent)
 last=len(coll.objects)
 crown('Vault / indigo',0,86,37.0,19.25,18.7,ink,1.26,46.2)
 crown('Vault / redwood',0,84.7,38.1,20.2,19.05,wood,1.3,46.65)
 for j in range(6):
  t=(j+.5)*pi/6
  y=20.45*cos(t)
  z=46.65+19.55*sin(t)
  lid_plank('Vault / walnut board',y,z,10.4,[russet,warm,wood,warm,russet,warm][j],pi/2+t,1.26)
  if j>=3:lid_plank('Slat / vein',y,z,.8,grain,pi/2+t,1.42)
 box('Hinge / underside',(0,0,38.5),(90,42.2,5),ink,1.43)
 box('Hinge / main band',(0,-.5,39.52),(90,43.8,4.18),brass,1.25)
 box('Hinge / gilt edge',(0,-22.1,40.25),(87,1.3,1.47),gold,.57)
 for s in [-1,1]:
  crown('Rib / shadow',35.5*s,14.4,39,21.6,21.0,bronze,1.46,46.8)
  crown('Rib / strap',35.5*s,12.6,39.9,22.7,21.9,brass,1.26,46.9)
  crown('Rib / weathering',35.5*s,8.9,41.5,23.56,22.53,gold,.94,46.9)
  for j in [0,1]:
   if j==0:stud(35.5*s,-23.7,45.45,1.86)
   else:stud(35.5*s,-20.99,55.22,1.9)
  eye(s,v)
 # Fitted crown plate and small marigold pin.
 crown('Brow strap / bronze',0,7.7,57.24,17.4,9.29,bronze,1.15,58.1)
 crown('Brow strap / gold',0,6.4,57.56,17.78,10.03,brass,.91,58.42)
 prism('Brow pin',(0,-18,61.01),[(0,-6.3),(3.31,-2.3),(3.31,2.2),(-3.31,2.2),(-3.31,-2.3)],1.7,gold,.42)
 stud(0,-19,60.43,1.4)
 for j in range(7):
  x=8.61*(j-3)
  length=[10.47,6.2,5.0,5.9,4.8,6.15,10.25][j]
  if opened:length*=1.34
  if scared:length*=.72
  tooth(x,-20.45,38.2,4.06,length)
 for ob in list(coll.objects)[last:]:attach(ob,pivot_at)
 if opened:
  pivot_at.location.z+=9.3
  pivot_at.rotation_euler.x=radians(-23)
 elif scared:pivot_at.location.z-=3.65
for i in range(4):chest(i)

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
grow.inputs['Size'].default_value=1 if small else (3 if proof else 5)
ink_layer=node('CompositorNodeSetAlpha',-60,-60)
ink_layer.inputs['Image'].default_value=lin('131b32')
combine=node('CompositorNodeAlphaOver',165,135)
out=node('NodeGroupOutput',390,135)
for a,ap,b,bp in [(src,'Alpha',grow,'Mask'),(grow,0,ink_layer,'Alpha'),(ink_layer,0,combine,'Background'),(src,'Image',combine,'Foreground'),(combine,0,out,'Image')]:
 g.links.new(a.outputs[ap],b.inputs[bp])
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_distance=315
   area.spaces.active.region_3d.view_perspective='CAMERA'
   area.spaces.active.shading.color_type='MATERIAL'

sc.render.filepath=str(D/('tiny.png' if small else 'proof.png')) if proof else '//mimi.png'
sc.render.use_file_extension=True
if not proof:
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(D/'mimi.blend'),compress=True)
bpy.ops.render.render(write_still=True)
