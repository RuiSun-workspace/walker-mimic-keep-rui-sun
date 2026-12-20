"""Mimic Keep: Kingfisher, a cutout ranger for the existing Archer rig.
Blender 5.1.2 -b -t 4 --factory-startup -P build_archer.py -- --out . --samples 32
All meshes, curves, materials, cameras and lighting are generated locally.
The torso sprite is centred on Archer, and the stave sprite on BowPivot.
At 3x, use 1/3 scale for each sprite. Keep the existing Godot string texture
and tint so the player can still see the selected element on the bowstring.
Run with --inspect to include an enlarged render of the assembled model.
One Blender unit equals one on-screen pixel from the orthographic camera.
"""
import bpy, sys, argparse
from math import sin,cos,pi,radians
from mathutils import Vector
from pathlib import Path

parser=argparse.ArgumentParser()
parser.add_argument('--out', type=Path, default=Path(__file__).resolve().parent)
parser.add_argument('--samples', type=int, default=32)
parser.add_argument('--scale', type=int, default=3)
parser.add_argument('--inspect', action='store_true')
opts=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
OUT=opts.out.resolve()
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=opts.samples
scene.cycles.max_bounces=4
scene.cycles.use_denoising=True
scene.render.film_transparent=True
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='Standard'
scene.view_settings.look='None'
scene.world=bpy.data.worlds.new('Late morning')
if not scene.world.node_tree: scene.world.use_nodes=True
bg=scene.world.node_tree.nodes['Background']
bg.inputs[0].default_value=(0.6,0.72,0.93,1)
bg.inputs[1].default_value=0.45

def lin(color):
    return tuple(pow((c/255+.055)/1.055,2.4) if c>10 else c/3294.6 for c in bytes.fromhex(color))+(1.,)
def mat(name,hex,metal=.0,rough=.64,glow=0.):
    m=bpy.data.materials.new(name)
    if not m.node_tree: m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF']
    m.diffuse_color=lin(hex)
    p.inputs['Base Color'].default_value=m.diffuse_color
    p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal
    if glow:
        p.inputs['Emission Color'].default_value=m.diffuse_color
        p.inputs['Emission Strength'].default_value=glow
    return m
ink=mat('Deep ink','17223B')
teal=mat('Mallard teal cotton','00AB99')
pine=mat('Ocean cape','087E81')
fold=mat('Deep folds','084E64')
rim=mat('Pale jade binding','74F5CE')
navy=mat('Indigo trousers','233051')
brass=mat('Polished brass','F9AD3E',.36,.37,.09)
gold=mat('Sun gilt','FFE478',.27,.32,.10)
bronze=mat('Carved bronze','B35D16',.33,.42)
wood=mat('Red yew','A6471F')
leather=mat('Cinnamon leather','A74E27')
leather2=mat('Dark leather','592431')
soot=mat('Boot soles','28182A')
skin=mat('Sunlit ear','FFA369')
skin2=mat('Ear inset','BE5742')
white=mat('Heron feather','FFF9D8',.02,.53,.13)
red=mat('Vermilion','F04822',.04,.5,.06)
sunset=mat('Persimmon','FF8A31')
blue=mat('Lagoon jewel','18FDE4',.25,.18,.38)
def collection(name):
    c=bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c
body=collection('Ranger | stationary cutout')
bow=collection('Wingbow | animated cutout')
studio=collection('Studio')
part=body

def link(ob,name,m,bevel=0,smooth=True):
    ob.name=name
    if ob.name not in part.objects:
        for col in list(ob.users_collection):
            col.objects.unlink(ob)
        part.objects.link(ob)
    if m: ob.data.materials.append(m)
    if ob.type=='MESH' and smooth:
        for f in ob.data.polygons: f.use_smooth=True
    if bevel:
        mod=ob.modifiers.new('Rounded carving','BEVEL')
        mod.width=bevel
        mod.segments=3
        mod.harden_normals=True
        ob.modifiers.new('Weighted woodcut normals','WEIGHTED_NORMAL')
    return ob

def mesh(name,vertices,faces,m,b=0,smooth=True):
    geo=bpy.data.meshes.new(name)
    geo.from_pydata(vertices,[],faces)
    geo.update()
    return link(bpy.data.objects.new(name,geo),name,m,b,smooth)
def oval(name,c,r,m,twist=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16,location=c)
    ob=link(bpy.context.object,name,m)
    ob.scale=r
    ob.rotation_euler.y=radians(twist)
    return ob
def rod(name,a,b,r,m,rt=None,bev=.08,n=24):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=rt if rt!=None else r,depth=(a-b).length,location=(a+b)/2)
    ob=link(bpy.context.object,name,m,bev)
    ob.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return ob
def tube(name,coords,r,m,curved=True):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.bevel_depth=r
    data.bevel_resolution=3
    data.resolution_u=12
    data.use_fill_caps=True
    if curved:
        sp=data.splines.new('BEZIER')
        sp.bezier_points.add(len(coords)-1)
        for bp,p in zip(sp.bezier_points,coords):
            bp.co=p[:3]
            bp.handle_left_type=bp.handle_right_type='AUTO'
            if len(p)>3: bp.radius=p[3]
    else:
        sp=data.splines.new('POLY')
        sp.points.add(len(coords)-1)
        for bp,p in zip(sp.points,coords): bp.co=(*p,1.)
    return link(bpy.data.objects.new(name,data),name,m)
def relief(name,path,y,m,depth=.5,bevel=.15):
    pts=list(path)
    if sum(x*v-u*z for (x,z),(u,v) in zip(pts,pts[1:]+pts[:1]))<0:pts.reverse()
    n=len(pts)
    faces=[list(range(n)), list(reversed(range(n,n*2)))]
    for i in range(n):
        j=(i+1)%n
        faces.append([i,i+n,j+n,j])
    return mesh(name,[(x,d,z) for d in (y,y+depth) for x,z in pts],faces,m,bevel,False)
def gem(name,x,y,z,rx,rz,m):
    pts=[(x,z+rz),(x-rx,z),(x,z-rz),(x+rx,z)]
    return relief(name,pts,y,m,.6,.12)
def shaped(name,rings,m,flutes=0,amplitude=0):
    n=48
    vs=[]
    for z,xc,yc,rx,ry in rings:
        for j in range(n):
            t=j*2*pi/n
            f=1+amplitude*cos(flutes*t)
            vs.append((xc+rx*cos(t)*f,yc+ry*sin(t)*f,z))
    fs=[]
    for i in range(len(rings)-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n
            fs.append([a,b,b+n,a+n])
    fs.append(list(reversed(range(n))))
    fs.append(list(range(len(vs)-n,len(vs))))
    ob=mesh(name,vs,fs,m)
    mod=ob.modifiers.new('Hand shaped','SUBSURF')
    mod.levels=2;mod.render_levels=2
    return ob

# Feet and quilted tunic. Slightly uneven stance facing out over the battlements.
for s in [-1,1]:
    x=s*7.2-1
    z=-25.5+(.5 if s>0 else 0)
    rod('Trouser',(-1+s*4,0,-10),(x,0,z+3),3.8,navy,3.1)
    oval('Heel',(x,.3,z),(4.1,4.5,3.1),leather2,-s*8)
    oval('Boot outsole',(x+s*.45,.4,z-1.8),(4.35,5.1,1.7),soot)
    rod('Boot shaft',(x,0,z),(x-s*.8,0,z+7.5),3.6,leather,3.8,.45)
    rod('Cuffed boot',(x-s*.35,0,z+4.4),(x-s*.58,0,z+7.2),3.85,leather2,4.25,.36)
    rod('Cuff stitching',(x-s*.4,0,z+5.4),(x-s*.5,0,z+6.3),4.1,bronze,4.2)
    gem('Boot stud',x,-4.2,z+6.4,1.1,1.6,brass)
shaped('Riding tunic',[(-18,-1,0,9,6),(-16,-1,0,10.5,7),(-9,0,0,8,6),(-1,-1,0,9,7),(5,0,0,7,6)],pine)
shaped('Belt',[(-13,-1,0,10,7.4),(-10,-1,0,9.8,7.4)],leather2)
oval('Belt pouch',(6,-5,-11),(3.7,2.3,4.3),leather,8)
tube('Pouch flap',[(3.3,-6,-10),(6,-7.4,-11),(9,-6,-9.5)],.6,leather2)
oval('Pouch snap',(6,-7.5,-10.8),(.78,.38,.78),gold)
# Leather sleeves, gold cuffs, gloved right hand on the bow.
for s in [-1,1]:
    a=(-1+s*7.1,.4,1)
    elbow=(-1+s*10.6,-.2,-6)
    palm=(12.5,-2.,4) if s>0 else (-15.,1.,-.6)
    rod('Elbow',a,elbow,3.9,pine,3.4,.36)
    oval('Shoulder pad',a,(4.4,4.2,4),leather2)
    rod('Bracer',elbow,palm,3.1,leather,2.6,.35)
    rod('Bracer trim',Vector(elbow).lerp(Vector(palm),.43),Vector(elbow).lerp(Vector(palm),.59),3.12,brass,3.17)
    oval('Glove',palm,(3.4,2.3,3.4),leather2,-26)

# Wind-lifted mantle, built as a fluted sweep with a bright sewn hem.
sections=[(4,-2.5,-4.2,9.5,0),(-1,-2.5,-5.8,12,0),(-7,-4.2,-7.4,12,0.5),(-13,-6.6,-7.8,13,1.3),(-17,-9.6,-8.,14.6,2.5)]
def cape_point(i,u):
    z,x,y,w,wave=sections[i]
    return (x+u*w,y+4*u*u+.84*cos(3.4*pi*u+.4),z+wave*(u*u*1.5-.62*u-.4*cos(3*pi*u)))
v=[];f=[]
for i,row in enumerate(sections):
    for j in range(41):
        v.append(cape_point(i,j/20-1))
        a=i*41+j
        if i and j:f.append((a,a-41,a-42,a-1))
cape=mesh('Wind mantle',v,f,teal)
md=cape.modifiers.new('Cloth','SUBSURF')
md.levels=2;md.render_levels=2
cape.modifiers.new('Felt backing','SOLIDIFY').thickness=.45
for dz,r,m in [(0,.98,fold),(1.3,.55,brass)]:
    tube('Cape hem',[(x,y-.5,z+dz) for x,y,z in v[-41:]],r,m)
for u in (-1,1): tube('Cape binding',[cape_point(i,u) for i in range(5)],.54,fold)
# Broad scarf pulled toward the left by the breeze.
relief('Vermilion scarf',[(-8,4),(-18,5),(-25,3),(-30,6),(-29,2),(-32,.5),(-26,-2),(-19,.4),(-13,-1)],-3.6,red,1.5,.47)
tube('Wind stitch',[(-29,-4,1),(-25,-4,0),(-21,-4,2),(-15,-4,2.5)],.48,sunset)
oval('Red cowl',(-2,-5.3,2),(11.8,5,4.1),red,-9)
tube('Cowl fold',[(-12,-8,3),(-4,-10.1,.1),(4,-9.8,.65),(7,-8,2)],.69,sunset)
# Hood with dropped point and narrow golden edging.
shaped('Foxglove hood',[(2.8,-3,-.2,6,5),(4.6,-3,-.4,11.6,9.6),(11,-3,-.4,14,11.8),(18,-3,0,13.7,11.9),(23,-4,0,12,10.5),(27,-5,0,9.2,8.2),(31,-9,-1.2,7.1,6.1),(30,-14,-2,4.9,4.7),(27,-18,-3,2.8,3.3),(22.8,-19,-3.5,.4,.4)],teal,5,.022)
tube('Dark gathered hood hem',[(-15,-3,7),(-13,-8,6.3),(-7,-10.5,4.6),(-1,-10.8,4.4),(6,-8.2,6.7),(8.3,-5.3,9.8)],1.1,fold)
tube('Gilt hem',[(-15,-3,8),(-13,-8,7.5),(-7,-10.7,5.7),(-1,-11.,5.5),(6,-8.7,7.6),(8.3,-5.3,11)],.58,gold)
tube('Hood centre seam',[(-5,-10.7,5.7),(-5.4,-12.1,11),(-6.5,-12.1,17),(-9,-10,23),(-11,-8.6,25.3,.65),(-14,-6.6,26.4,.08)],.48,fold)
# Heraldry. A split gold chevron with a turquoise cabochon.
relief('Kingfisher crest',[(-12.8,18.6),(-6.3,14),(-1.2,18.8),(-3.1,14.1),(-6.2,9.9),(-10,13.4)],-13.1,brass,.8,.25)
gem('Crest diamond',-6.5,-13.3,17.3,1.75,2.35,gold)
oval('Crest gemstone',(-6.5,-13.5,17.3),(1.05,.35,1.6),blue)
# Breath of gold on the sunward edge, and a pointed ear.
relief('Ear',[(6.6,14.7),(13.0,18.7),(12.1,12),(8.4,8.5),(6.3,10.7)],-5,skin,3,.58)
relief('Ear shadow',[(8,13),(11.7,16.4),(10.6,12.6),(8,10.5)],-5.38,skin2,.5,.23)
oval('Ear stud',(9.4,-5.6,10.5),(1.0,.6,1.0),gold)
tube('Hood turnback',[(4,-9,5.8),(7.6,-7.8,11.6),(8.6,-7.1,17.2),(6.5,-5.5,23),(2,-4.9,26.5)],1.,pine)
tube('Light piping',[(5.1,-9.3,6.7),(8.4,-8.05,11.7),(9.6,-7.38,17.3),(7.2,-5.75,23.3),(2.3,-5.4,26.5)],.56,rim)
# Large swept feather with cut vanes.
relief('Left vane',[(1,21),(-3,25.5),(-6,29),(-8,32),(-4,30.8),(-8,34),(-11,39.7),(-4.1,38.8),(-.5,36),(.35,34),(-1,34),(1.2,32.1),(1,31),(2,29),(2.2,24.5)],-7.7,white,.98,.22)
relief('Apricot vane',[(.8,23),(-.5,30),(-6,36),(-3,35.6),(1.5,31),(1.1,29.6),(2.7,30),(2,24)],-8.05,gold,.68,.2)
tube('Plume quill',[(1.7,-8.64,22.5),(-1.4,-8.7,30),(-5.0,-8.69,34.5),(-10.2,-8.52,38.5,.1)],.55,bronze)
oval('Plume pin',(1.9,-9.6,22.9),(2.66,1.7,2.7),brass)
oval('Plume enamel',(1.9,-11.1,22.9),(1.8,.8,1.8),red)

# Offset the hood and ornaments to give the draw hand room.
move=False
for ob in body.objects:
    if ob.name=='Foxglove hood':move=True
    if move: ob.location.x-=2.1
# A flared leather quiver crossing the back.
a=Vector((1.2,-10,-15.4));b=Vector((-16,-11.6,2.7))
def slice_q(n,l,r,r1,r2,m):
    rod(n,a.lerp(b,l),a.lerp(b,r),r1,m,r2,.22)
slice_q('Quiver',0,1,2.85,4.0,leather)
slice_q('Lacquered foot',-.02,.14,2.95,3.32,leather2)
slice_q('Foot edge',.11,.16,3.3,3.35,brass)
slice_q('Quiver collar',.76,1.01,4.04,4.26,leather2)
slice_q('Gilt quiver mouth',.95,1.03,4.38,4.34,gold)
slice_q('Lower edging',.73,.79,4.06,4.16,brass)
slice_q('Body strap',.27,.4,3.4,3.64,leather2)
oval('Strap rivet',tuple(a.lerp(b,.34)+Vector((0,-3.55,0))),(.72,.44,.78),gold)
for n,(dx,dz) in enumerate([(-12.8,5),(-11.8,11.4),(-5.3,14.7)]):
    q=b+Vector((0,-.04*n,0));end=q+Vector((dx,0,dz))
    rod('Arrow shaft',q,end,.76,wood,None,.02,12)
    u=Vector((dx,dz)).normalized()
    w=Vector((-u.y,u.x))
    path=[tuple(Vector((end.x,end.z))+u*j+w*k) for j,k in [(-7.4,0),(-5.3,-1.89),(.65,-1.89),(-.7,0),(.65,1.89),(-5.3,1.89)]]
    relief('Ivory fletching',path,-12.65-n*.2,white if n!=1 else sunset,.96,.14)
    rod('Spine',(q.x+dx*.6,-13.4-n*.2,q.z+dz*.6),(end.x,-13.4-n*.2,end.z),.28,bronze,None,.05,10)
# Animated stave. The nocks meet the stock white bowstring at x+2, z+/-21.
part=bow
for s in [1,-1]:
    pts=[(-.72,0,0),(-1.8,0,s*6.6),(-1.58,0,s*11.2),(-.72,0,s*15.1),(.6,0,s*19.9),(2.6,0,s*21.7),(3.6,0,s*23.4)]
    tube('Bow limb',[(*p,k) for p,k in zip(pts,[1.,1,.92,.75,.56,.5,.1])],1.93,wood)
    tube('Laminate',[(p[0]-.93,-.92,p[2],k) for p,k in zip(pts,[1,1,.95,.55,.4,.3,.1])],.79,brass)
    tube('Pale core',[(p[0]+.35,-1.66,p[2],k) for p,k in zip(pts,[1,.92,.5,.2,.1,.08,.04])],.41,gold)
    relief('Hawk tip',[(x,z*s) for x,z in [(-3.35,17),(-1.55,18),(1,19.7),(3.4,21.9),(3.9,24.5),(2.1,23.9),(-.4,21),(-1.7,21.4)]],-1.22,brass,2.4,.28)
    tube('Tip gleam',[(-1.77,-1.42,s*19.2),(1.68,-1.45,s*21.7),(3.65,-1.39,s*24.1,.14)],.43,gold)
    rod('Limb collar',(-1.62,0,s*5),(-1.8,0,s*7),2.32,brass,2.23,.28)
    oval('Cuff stone',(-1.71,-2.04,s*6),(.75,.34,.82),blue)
    oval('Knock',(1.82,0,s*21.1),(.99,1.02,1.18),bronze)
rod('Leather grip',(-.77,0,-3.76),(-.77,0,3.76),1.9,leather2,None,.33)
for i in [-3,-1,1,3]:
    tube('Braided leather',[(-2.6,-.4,i+.2),(-1.25,-1.91,i),(1,-.6,i-.5)],.38,leather)
# Orthographic studio.
part=studio
def light(name,loc,power,rgb,size):
    d=bpy.data.lights.new(name,'AREA')
    d.energy=power
    d.color=rgb
    d.shape='DISK'
    d.size=size
    ob=bpy.data.objects.new(name,d)
    studio.objects.link(ob)
    ob.location=loc
    ob.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
light('Honey key',(-56,-66,86),165000,(1,.86,.68),54)
light('Sky fill',(49,-54,27),51000,(.62,.84,1),42)
light('Copper rim',(22,42,55),183000,(1,.8,.48),40)
def camera(name,size):
    d=bpy.data.cameras.new(name)
    d.type='ORTHO'
    d.clip_end=500
    d.ortho_scale=size
    ob=bpy.data.objects.new(name,d)
    studio.objects.link(ob)
    ob.location=(0,-220,24)
    ob.rotation_euler=(-Vector(ob.location)).to_track_quat('-Z','Y').to_euler()
    return ob
main_cam=camera('Body camera',84)
bow_cam=camera('Stave camera',56)
scene.render.use_freestyle=True
scene.render.line_thickness_mode='ABSOLUTE'
scene.render.line_thickness=1
fs=scene.view_layers[0].freestyle_settings
for unused in list(fs.linesets):fs.linesets.remove(unused)
def internal_lines():
    ls=fs.linesets.new('Internal linework')
    ls.select_by_visibility=ls.select_by_edge_types=True
    for key in ('silhouette','border','external_contour','crease','material_boundary','contour','suggestive_contour','ridge_valley','edge_mark'):
        if hasattr(ls,'select_'+key):
            setattr(ls,'select_'+key,key in ('silhouette','border'))
    ls.linestyle.color=lin('11162D')[:3]
    ls.linestyle.thickness=1.0
    ls.linestyle.use_chaining=True
    ls.linestyle.alpha=.76
    ls.linestyle.caps='ROUND'
    return ls.linestyle
interior=internal_lines()
# A composited outline keeps the dark ink entirely outside the silhouette.
scene.compositing_node_group=g=bpy.data.node_groups.new('Cut paper silhouette',type='CompositorNodeTree')
g.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
def comp(kind,x,y):
    node=g.nodes.new(kind)
    node.location=(x,y)
    return node
rl=comp('CompositorNodeRLayers',-540,240)
inkgrow=comp('CompositorNodeDilateErode',-310,20)
g.links.new(rl.outputs['Alpha'],inkgrow.inputs['Mask'])
try: inkgrow.inputs['Type'].default_value='Distance'
except TypeError:pass
fill=comp('CompositorNodeSetAlpha',-90,20)
fill.inputs['Image'].default_value=lin('11162D')
g.links.new(inkgrow.outputs[0],fill.inputs['Alpha'])
over=comp('CompositorNodeAlphaOver',140,200)
g.links.new(fill.outputs[0],over.inputs['Background'])
g.links.new(rl.outputs['Image'],over.inputs['Foreground'])
outnode=comp('NodeGroupOutput',360,200)
g.links.new(over.outputs[0],outnode.inputs['Image'])
def render(name,c,w,h,k,thickness,internal):
    scene.camera=c
    scene.render.resolution_x=w*k
    scene.render.resolution_y=h*k
    scene.render.filepath=str(OUT/name)
    inkgrow.inputs['Size'].default_value=round(k*thickness*.65)
    interior.thickness=k*internal
    bpy.ops.render.render(write_still=True)
bow.hide_render=True
render('ranger_body.png',main_cam,76,84,opts.scale,1.5,.47)
body.hide_render=True
bow.hide_render=False
render('ranger_bow.png',bow_cam,18,56,opts.scale,1.25,.3)
# Save an assembled studio model. The string in the game is a separate element-tinted rig sprite.
body.hide_render=False
for ob in bow.objects:ob.location+=Vector((12.5,-6,4.6))
part=bow
tube('Bowstring',[(14.5,-6.04,-16.4),(14.5,-6.04,25.6)],.56,white)
scene.camera=main_cam
scene.render.resolution_x=76*opts.scale
scene.render.resolution_y=84*opts.scale
scene.render.filepath='//ranger_studio.png'
interior.thickness=opts.scale*.47
inkgrow.inputs['Size'].default_value=opts.scale
scene.unit_settings.system='NONE'
scene['Godot cutout scale']=opts.scale
scene['Part registration']='Centre on Rig/Body and Rig/BowPivot/Bow. Preserve the animated tintable bowstring.'
scene['Model']='Kingfisher Ranger | Mimic Keep'
scene['Regenerate']='blender -b -t 4 --factory-startup -P build_archer.py -- --out . --inspect'
for ob in bpy.context.selected_objects:ob.select_set(False)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_distance=100
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.shading.color_type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'archer.blend'))
if opts.inspect:
    render('ranger_studio.png',main_cam,76,84,8,1.36,.39)

