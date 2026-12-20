"""Mimic Keep | Siege poses · brace, raise, impact and recoil
Run: blender -b -t 6 -P build_siege.py
Outputs an orthographic 4-pose atlas and fully editable scene next to this file.
The first object in each collection is the pose pivot. All dimensions in authoring pixels.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi, sqrt, radians
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Mimic Keep   /   Siege'
sc.render.engine='CYCLES'
sc.cycles.samples=20
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.cycles.transparent_max_bounces=6
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_x=1024
sc.render.resolution_y=960
sc.render.resolution_percentage=100
sc.render.filepath=str(D/'siege.png')
sc.view_settings.view_transform='Standard'
sc.world=bpy.data.worlds.new('Cornflower sky')
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(0.48,0.62,0.88,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=0.68
pitch=0.185
cam=bpy.data.objects.new('Orthographic  /  4 px per unit',bpy.data.cameras.new('Sheet camera'))
sc.collection.objects.link(cam)
cam.location=(0,-550*cos(pitch),550*sin(pitch))
cam.rotation_euler=(pi/2-pitch,0,0)
cam.data.type='ORTHO'
cam.data.ortho_scale=256
cam.data.clip_end=1600
sc.camera=cam
def light(name,pos,strength,radius,color):
 data=bpy.data.lights.new(name,'AREA')
 data.energy=3.3*strength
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
blue=mat('Gel  /  sea','107bb5',.03,.265,.16)
aqua=mat('Gel  /  cap','4ee6fc',.04,.31,.25)
bubble=mat('Gel  /  bubbles','72f8ff',0,.32,.3)
rasp=mat('Gel  /  blush','ff8c86',0,.52,.16)
honey=mat('Honey straw','ffca68',0,.7)
gold=mat('Linen twine','ffe492',0,.7)
sack=mat('Hessian','ef9f57',0,.86)
felt=mat('Felt hat','85422e',0,.82)
leather=mat('Leather','461f20',0,.72)
leaf=mat('Sage','398560',0,.69)
red=mat('Vermilion scarf','f23628',0,.63)
ruby=mat('Piping','ff682d',0,.63)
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
 for i,(at,c) in enumerate([(0,'8efaf7'),(.12,'34dcfa'),(.39,'069ce4'),(.70,'1baaf5'),(1,'75ffff')]):
  q=cr.elements.new(at) if i else cr.elements[0]
  q.color=lin(c)
 tree.links.new(z.outputs[2],ramp.inputs[0])
 layer=node('LayerWeight',-890,-90)
 mix=node('MixRGB',-260,120)
 mix.inputs[2].default_value=lin('084677')
 tree.links.new(layer.outputs['Facing'],mix.inputs[0])
 tree.links.new(ramp.outputs[0],mix.inputs[1])
 tree.links.new(mix.outputs[0],p.inputs['Base Color'])
 tree.links.new(mix.outputs[0],p.inputs['Emission Color'])
 p.inputs['Emission Strength'].default_value=.22
 p.inputs['Coat Weight'].default_value=.22
 return m
gel=gel_shader()
def pose(kind,i,h):
 global coll,parent
 coll=bpy.data.collections.new('%s   %02d'%(kind,i+1))
 sc.collection.children.link(coll)
 parent=bpy.data.objects.new(kind+'  /  pivot',None)
 coll.objects.link(parent)
 parent.location=(-96+64*i,0,h/cos(pitch))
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
def forge(i):
 pose('Furnace guard',i,80)
 tick=0
 lift=[-1,2,-4,-1.8][i]
 turn=[-.6,-1.7,1.2,.6][i]
 def plate(name,x,y,z,dim,m,b=0,t=0):return box(name,(x,y,z+lift),dim,m,b,t)
 plate('Hip block',0,0,-12,(26,15,9),dark,3)
 plate('Leather belt',0,-.9,-11,(27,17,5),ink,1.25)
 plate('Buckle',0,-9.9,-11,(8,2,5),brass,.9)
 plate('Notch',0,-11,-11,(4,1,2.5),bronze,.38)
 for u in [-1,1]:
  step=max(0,tick*u)
  x=9.3*u
  foot_y=-2.7*u*tick
  box('Boot sole',(x,foot_y-2,-30.2+step*4),(13.7,17,4),ink,1.6)
  box('Sabaton',(x,foot_y-3,-27.4+step*4),(13.2,17,7.1),metal,2.4,.04*tick)
  box('Toe guard',(x,foot_y-9,-26.9+step*4),(12.8,5.8,5.6),steel,1.7,.04*tick)
  box('Piston',(x,foot_y,-20.3+step*3),(9.8,10,13),dark,1.6)
  box('Knee guard',(x,foot_y-6,-19.8+step*3),(11,7.2,8.8),metal,2.0,.1*u)
  disc('Knee pin',(x,foot_y-9.55,-19.5+step*3),1.75,1,brass)
  arm_y=[-3,-16,-9,-6][i] if u==1 else [-2,-5,-7,-4][i]
  off=[3,24,-12,-6][i] if u==1 else [7,14,-7,1][i]
  # The forward gauntlet passes in front of the pauldron on the backswing.
  if u==1:
   box('Arm piston',(21,-7,[0,4,-11,-6][i]),(8,10,[11,17,25,17][i]),dark,2)
   if i==1:
    box('Arm socket',(21,-12,10),(8,16,9),bronze,2)
  plate('Upper arm',20.8*u,arm_y,0,(10.5,12.5,17),dark,3.4,-u*.11)
  plate('Cuff',22*u,arm_y-3,-5+off,(12,15.2,6),bronze,1.8,.08*u)
  plate('Wrist edge',22*u,arm_y-3,-4.1+off,(12.6,15.8,2.6),brass,1.15,.08*u)
  plate('Gauntlet',21.7*u,arm_y-3,-12+off,(13.3,16,13.3),metal,3.4,.1*u)
  plate('Fist',21*u,arm_y-3.6,-16+off,(12.1,15.9,7.2),dark,2.5,.1*u)
  for q in [-1,0,1]:
   plate('Knuckle',21.6*u+q*3.5,arm_y-10.7,-13+off,(3.35,4.5,7),steel,1,.1*u)
  plate('Pauldrons',19.6*u,0,7.2,(18.1,20,13.8),metal,4,u*.20)
  plate('Spaulder lip',19.8*u,.2,11.2,(18.6,20.4,5.8),steel,2.4,u*.20)
  plate('Upper lip',20.3*u,-9.7,9.4,(14.1,2,1.45),silver,.55,u*.2)
  disc('Shoulder rivet',(21.6*u,-10.25,5.5+lift),2.35,1.9,dark)
  disc('Shoulder rivet',(21.6*u,-11.3,5.5+lift),1.45,1.4,brass)
 plate('Boiler',0,0,.8,(30,21.5,20.4),dark,4.1)
 plate('Breastplate',0,-7,2.5,(29.5,12.6,15.5),metal,3)
 for u in [-1,1]:
  plate('Collar',7.7*u,-13.35,6.8,(14.7,3.2,4.5),steel,1.3,-u*.34)
  plate('Collar trim',8*u,-14,5.65,(14,2.4,1.7),silver,.6,-u*.34)
  for k in range(2):plate('Vent',(9.2+k*3)*u,-13.26,-1.3,(1.7,1,4),ink,.5,.12*u)
 for r,d,y,m in [(7.8,3,-13.62,ink),(6.5,2.6,-15,brass),(5.2,2.1,-16,dark),(4.3,1.55,-17,fire)]:
  disc('Furnace',(0,y,0+lift),r,d,m)
 prism('Live coal',(0,-18,lift),[(0,-3.3),(2.6,0),(0,3.4),(-2.6,0)],.8,coal)
 # Great helm with a projecting ridge, independent visor and cheek guards.
 plate('Helm',turn,-1.3,21,(26,21.4,21.4),metal,5.1)
 plate('Cowl',turn,-5.15,22,(27,17.5,15.8),steel,4.5)
 plate('Visor recess',turn,-12.75,19.6,(24,4.2,10.9),ink,2.7)
 for u in [-1,1]:
  plate('Brow',turn+u*6.7,-14,25.2,(14.2,5.2,4),silver,1.38,-u*.17)
  plate('Cheek plate',turn+u*11.35,-10.6,16,(4.2,7,11),steel,1.35,u*.08)
  ball('Ember optics',(turn+u*5.15,-15.2,20+lift),(3.55,.95,2.5),fire,-.2*u)
  ball('Hot centre',(turn+u*5.15,-16,20+lift),(2.15,.4,1.38),coal,-.2*u)
  plate('Mandible',turn+u*5.5,-13,14.35,(12,5,6),dark,1.6,u*.1)
  for k in [0,1]:plate('Intake',turn+u*(3.5+3*k),-15.57,14.6,(1.6,.9,3.55),ink,.45)
 plate('Spine',turn,-4,29.55,(5.5,18,5.75),dark,1.85)
 plate('Copper spine',turn,-4,30.55,(3.2,18.55,4.63),brass,.96)
 prism('Helm badge',(turn,-16.8,24.5+lift),[(0,-5),(3,0),(0,3.5),(-3,0)],1.4,brass,.35)


def dewdrop(i):
 pose('Dewdrop',i,0)
 a=[1.095,.83,1.245,1.10][i]
 b=[.84,1.295,.59,.82][i]
 h=[.1,8,-7,-1][i]
 tilt=[-2.1,-2.9,1.1,1.6][i]
 parent.location.z+=(-24+h)/cos(pitch)
 profile=[(0,.8,.6),(.5,10,7), (1,15,10),(2,18.3,12),(4,20.1,13.5),(7,21.3,14.3),(11,21.5,14.7),(15,20.2,14.5),(19,18.7,13.7),(23,16.8,12.5),(26,13.9,10.9),(28.5,10,8.3),(29.8,6.0,5.2),(30.6,3.3,3),(31.3,2,1.9),(32.7,.9,.8),(33.3,.14,.11)]
 rings=[]
 for z,x,y in profile:
  sh=z/31
  rings.append((z*b,x*a,y, tilt*sh**2 + 3.4*min(sh,1.04)**6, 1.1*sh))
 body=lathe('Puddle with a rising curl',(0,0,0),rings,gel,56)
 body.modifiers.new('Surface tension','SUBSURF').render_levels=2
 for u in [-1,1]:
  ball('Wave toe',(u*14.6*a,-5.3,4.7*b),(6.4*a,7.4,4*b),gel,.09*u)
  x=u*7.95*a
  y=-13.5
  z=14.9*b+1.4
  ball('Round eyes',(x,y,z),(2.52,1.35,3.7*(b**.48)),ink,-u*.09)
  ball('Star in eye',(x-.63,y-1.22,z+1.11),(.85,.45,1.03),pearl)
  ball('Eye fill',(x+.48,y-1.21,z-1.34),(.46,.26,.51),aqua)
  ball('Rosy cheek',(u*12.15*a,-11.8,11.2*b+1.4),(1.92,.65,.85),rasp,-u*.14)
  for j in range(2):
   ball('Low refraction',(u*(12.2+3.6*j)*a,-11.1+1.53*j,6.6*b+1.15*j),(.86,.62,1.01),bubble)
 pipe('Mouth',[(-2.2,-14.7,13*b),(-1.5,-14.81,11.7*b),(0,-14.9,11.45*b),(1.5,-14.81,11.7*b),(2.2,-14.7,13*b)],.78,ink,[.52,1,1,1,.52])
 ball('Big sun glint',(-8.6*a,-8.45,26.47*b),(4.64*a,.92,2.24*b),pearl,-.46)
 ball('Little sun glint',(-13.7*a,-9,22.25*b),(1.38,.76,1.59),pearl,-.53)
 ball('Sky mirror',(9.65*a,-8,25.6*b),(1.74,1.0,.91),bubble,.61)
 for j,(x,y,z,r) in enumerate([(-19.4,1,27.6,1.97),(17.6,2,31,1.35)]):
  loc=(x*a+tilt,y,z*b+[0,1,9,6][i])
  ball('Splash',loc,(r,r,r*1.16),gel)
  ball('Splash sparkle',(loc[0]-.28*r,y-.74*r,loc[2]+.49*r),(r*.43,r*.31,r*.43),pearl)

def harvest(i):
 pose('Haystack',i,-80)
 # Rotate the actual meshes around each shoulder, not the finished image.
 from mathutils import Matrix
 def pivot(obj,u):
  at=Vector(l(6.4*u,0,4))
  amount=[-.26,-.99,1.19,.59][i]
  transform=Matrix.Translation(at) @ Matrix.Rotation(amount*u,4,'Y') @ Matrix.Translation(-at)
  obj.matrix_basis=transform @ obj.matrix_basis
  return obj
 dy=[0,2.7,-3.1,-1.3][i]
 lean=[-.09,-.128,.092,.04][i]
 parent.rotation_euler.y=lean
 def l(x,y,z):return (x,y,z+dy)
 box('Stake',(0,0,-19),(4.4,4.3,32),felt,.65)
 box('Stake light',l(-.9,-2.2,-26),(1.0,.4,17.5),sack,.11)
 box('Arms',l(0,0,5),(14,4,4),leather,1.3)
 for u in [-1,1]:
  pivot(box('Sack sleeves',l(13.5*u,-.1,4),(15.8,10.2,9.6),sack,2.5,.12*u),u)
  pivot(box('Cuff',l(19*u,-.35,3.35),(3.25,11,10),felt,1,.1*u),u)
  for j in range(-2,3):
   pivot(pipe('Straws',[l(20*u,0,3.4+j*.9),l(23*u,-.64,3.7+j*1.54),l((26+2*cos(j*3))*u,-.95,4+j*2.2)],1.1,[honey,gold][j%2],[1,1,.26]),u)
  for j in range(4):
   pipe('Straws',[l((j*2)*u,0,-11),l((j*2.5+2)*u,-.64,-16),l((j*3.05+1.5)*u,-.9,-22+cos(j*4))],1.48,honey if j%2 else gold,[1,1,.19])
 ball('Burlap belly',l(0,-1,-5.5),(13.3,10.2,14.7),sack)
 ball('Apron',l(0,-4,-6.2),(12.65,8.7,12.85),honey)
 box('Sage fabric patch',l(4.8,-11.65,-10.2),(7.2,1,7.6),leaf,.42,.23)
 for t in [-1,1]:
  box('Stitch',l(4.7+t*1.85,-12.2,-6.68-.42*t),(.84,.69,2.65),leather,.2,.22)
 for h in [0,-5]:
  disc('Wooden button',l(-2.5,-12.85,h),1.53,1.5,felt)
 scarf=prism('Trailing scarf',l(-14,2,8),[(-11,-6),(-5,-2),(-9,2),(-3,1),(8,0),(7,-4),(-1,-3)],2,red)
 scarf.rotation_euler.y=lean*2+.21
 ball('Rolled scarf',l(0,-1,7),(12.3,10.7,4.9),red)
 ball('Knot',l(-7.8,-9.8,6.6),(4.29,3.36,3.84),ruby)
 for u in [-1,1]:
  for j in range(4):
   pipe('Loose straw',[l(6*u,0,17+j),l(12*u,-.2,12+j*2),l((15+j*.4)*u,-1.4,10+j*2.3)],1.37,gold if j%2==0 else honey,[1,1,.15])
 ball('Face',l(0,-1.6,16.55),(11.6,10.57,10.9),gold)
 for u in [-1,1]:
  ball('Button eyes',l(4.8*u,-11.22,17.75),(1.85,1.22,2.38),ink)
  ball('Shine',l(4.8*u-.42,-12.37,18.55),(.58,.34,.68),pearl)
 pipe('Stitched grin',[l(-4.7,-11.15,14),l(0,-11.69,12.1),l(4.7,-11.15,14)],.57,leather)
 for u in [-1,1]: box('Stitches',l(2.65*u,-11.7,12.57),(.83,.62,2.78),leather,.2,u*.23)
 hat=lathe('Fisher hat',l(-.5,-1,22.3),[(-.8,16,14),(0,17.6,15.2),(1.52,17,14.6),(2.28,11.1,10),(8.48,9.5,9,-.5),(10.47,7.2,7.8,-1.95),(10.8,5.4,5.5,-2)],felt)
 hat.rotation_euler.y=-.095
 band=lathe('Ribbon',l(-.47,-1,22.3),[(2.32,11.35,10.28),(5.25,10.8,9.96)],leather)
 band.rotation_euler.y=-.095
 box('Buckle',l(4.1,-10.37,26.5),(4,1.7,3.31),brass,.36,-.14)
 ball('Fallen leaf',l(-10.15,-5,28.72),(2.1,1.35,5),leaf,-.58)
for i in range(4):
 forge(i)
 dewdrop(i)
 harvest(i)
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
grow.inputs['Size'].default_value=4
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
sc.render.filepath='//siege.png'
sc.render.use_file_extension=True
sc.render.fps=8
sc.frame_start=1
sc.frame_end=4
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(D/'siege.blend'),compress=True)
bpy.ops.render.render(write_still=True)

