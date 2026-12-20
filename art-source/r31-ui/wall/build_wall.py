"""Mimic Keep • Copperwatch. Blender 5.1+ source for the playable fortification.
Run with blender -b --factory-startup -t 4 -P build_wall.py -- --out . --samples 48
Writes wall.blend and the three native Godot textures; Mimi remains a separate actor.
All geometry is procedural. A projected grid makes the original walk and gate anchors explicit.
"""
import bpy, sys, os, random, math
from math import sin, cos, pi, radians
from pathlib import Path
from mathutils import Vector
import argparse

cmd = argparse.ArgumentParser()
cmd.add_argument('--out', type=Path, default=Path(__file__).resolve().parent)
cmd.add_argument('--samples', type=int, default=48)
cmd.add_argument('--preview', action='store_true')
cmd.add_argument('--blend',type=Path)
cmd.add_argument('--no-lines', action='store_true')
args=cmd.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
out=args.out.resolve()
out.mkdir(parents=True,exist_ok=True)
rng=random.Random(65046)
pick=rng.choice

bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=args.samples
s.cycles.max_bounces=3
s.cycles.use_denoising=True
s.cycles.seed=41
s.render.film_transparent=True
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGBA'
s.render.resolution_x=1280
s.render.resolution_y=200
s.render.resolution_percentage=100
s.view_settings.view_transform='Standard'
s.view_settings.look='None'
s.world=bpy.data.worlds.new('Cool morning sky')

bg=next(n for n in s.world.node_tree.nodes if n.type=='BACKGROUND')
bg.inputs[0].default_value=(.56,.68,.95,1)
bg.inputs[1].default_value=.68
sun=bpy.data.lights.new('Window of sun','SUN')
sun.energy=3.15
sun.color=(1,.875,.68)
sun.angle=radians(9)
o=bpy.data.objects.new('Morning from the west',sun)
s.collection.objects.link(o)
o.rotation_euler=(radians(38),radians(-35),radians(-10))
e=radians(37)
unit=60
def xyz(x,d,h):
    return Vector((x/unit,d/sin(e)/unit,h/cos(e)/unit))
cd=bpy.data.cameras.new('Orthographic 60px per metre')
cd.type='ORTHO'
cd.ortho_scale=1280/unit
cam=bpy.data.objects.new('Godot 1280x200',cd)
s.collection.objects.link(cam)
cam.location=xyz(0,0,80)+Vector((0,-cos(e),sin(e)))*40
cam.rotation_euler=(pi/2-e,0,0)
s.camera=cam

def srgb(h):
    return tuple(((int(h[j:j+2],16)/255+.055)/1.055)**2.4 for j in [0,2,4])+(1,)
# A single-pixel navy contour on the outside. Bevels & occlusion separate internal planes.
s.render.use_freestyle=False
s.render.dither_intensity=0
tree=bpy.data.node_groups.new('Copperwatch • contour & framing','CompositorNodeTree')
s.compositing_node_group=tree
tree.interface.new_socket(name='Image', in_out='OUTPUT', socket_type='NodeSocketColor')
def node(kind,x,y):
    n=tree.nodes.new(kind)
    n.location=(x,y)
    return n
src=node('CompositorNodeRLayers',-800,160)
expand=node('CompositorNodeDilateErode',-580,0)
expand.inputs['Size'].default_value=1
line=node('CompositorNodeSetAlpha',-360,0)
line.inputs['Image'].default_value=srgb('1b2640')
over=node('CompositorNodeAlphaOver',-120,160)
finish=node('NodeGroupOutput',340,160)
tree.links.new(src.outputs['Alpha'],expand.inputs['Mask'])
tree.links.new(expand.outputs[0],line.inputs['Alpha'])
tree.links.new(line.outputs[0],over.inputs['Background'])
tree.links.new(src.outputs[0],over.inputs['Foreground'])
tree.links.new(over.outputs[0] if not args.no_lines else src.outputs[0],finish.inputs[0])

def collection(name):
    c=bpy.data.collections.new(name)
    s.collection.children.link(c)
    return c
masonry=collection('01 • Wall & foundations')
way=collection('02 • Walkway')
roof=collection('03 • Battlements')
towers=collection('04 • Copper roofs')
frame=collection('05 • Portal')
fabric=collection('06 • Heraldry')
leaves=collection('07 • Ivy')
lights=collection('08 • Braziers')
doors=[collection('Gate • '+name) for name in ('Oak','Splintering','Breached')]
def material(name,col,metal=0,emit=0):
    m=bpy.data.materials.new(name)

    bs=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    m.diffuse_color=bs.inputs['Base Color'].default_value=srgb(col)
    bs.inputs['Roughness'].default_value=.47 if metal else .78
    bs.inputs['Metallic'].default_value=metal
    if emit:
        bs.inputs['Emission Color'].default_value=srgb(col)
        bs.inputs['Emission Strength'].default_value=emit
    return m
def palette(name,colors):
    return [material(name+' '+str(i+1),c) for i,c in enumerate(colors.split())]
ash=palette('River slate','677897 7187a6 7787a4 627799 627b97 8395aa 647596')
coping=palette('Pale granite','a2b4cc a4bdd2 93a6be bbccce 9aaec6')
pale=material('Limestone','dddbc5')
walk=palette('Walkway','a79587 b4a79c bda894 a79989 c6b5a1 baab95')
timber=palette('Oak','be6030 c46e38 ad5527 d17c42 b86127')
cut=material('Freshly split','f7b159')
cut_dark=material('Heartwood','75321c')
iron=material('Patinated iron','304461',.29)
ink=material('Foundation','293550')
shade=material('Mortar','42526e')
void=material('Dark opening','140e23')
gold=material('Old gold','ffc159',.35)
brass=material('Copper','c17b38',.38)
gleam=material('Gilt edges','ffde7c',.25)
teal=material('Flag field','087c8a')
pine=material('Flag edge','124365')
aqua=material('Turquoise','19cdbb',.12)
slates=palette('Roof','165568 258d94 38a3a0 0b6d81 168c93')
green=palette('Ivy','357145 65a442 86b542 4b9757 347358 899f30')
ember=material('Amber glass','ff9836',0,2.4)
flame=material('Flame','fff5ac',0,3)
def mesh(name,v,f,mat,b=0):
    m=bpy.data.meshes.new(name)
    coords=[xyz(*p) for p in v]
    center=sum(coords,Vector((0,0,0)))/len(v)
    m.from_pydata([q-center for q in coords],[],f)
    m.update()
    o=bpy.data.objects.new(name,m)
    o.location=center
    group.objects.link(o)
    m.materials.append(mat)
    if b:
        md=o.modifiers.new('Chamfer','BEVEL')
        md.width=b/unit
        md.segments=2 if b>1.5 else 1
        md.harden_normals=True
        md.limit_method='ANGLE'
    return o
def slab(name,x1,x2,d1,d2,h1,h2,mat,b=0):
    return mesh(name,[(x,d,h) for h in (h1,h2) for x,d in [(x1,d1),(x2,d1),(x2,d2),(x1,d2)]],
        [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,b)
def prism(name,xz,d1,d2,mat,b=0):
    if sum((p[0]-q[0])*(p[1]+q[1]) for p,q in zip(xz,xz[1:]+xz[:1]))<0:xz=xz[::-1]
    n=len(xz)
    f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]
    f.extend([(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)])
    return mesh(name,[(x,d,h) for d in [d1,d2] for x,h in xz],f,mat,b)
def plate(name,x,h,w,t,d,mat,b=0):
    return slab(name,x-w/2,x+w/2,d,d+2,h-t/2,h+t/2,mat,b)
def diamond(x,h,rx,ry,d,m):
    prism('Diamond',[(x-rx,h),(x,h+ry),(x+rx,h),(x,h-ry)],d,d+.8,m,.25)
def medal(x,h,r,d,m,n=10):
    prism('Stud',[(x+r*cos(2*pi*i/n),h+r*sin(2*pi*i/n))for i in range(n)],d,d+1,m,.29)
def tier(name,x,d,z1,z2,w1,w2,r1,r2,m,b=0,n=8):
    v=[(x+w*cos(2*pi*(i+.5)/n),d+r*sin(2*pi*(i+.5)/n),h) for w,r,h in [(w1,r1,z1),(w2,r2,z2)] for i in range(n)]
    f=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,v,f,m,b)
def taper(x,d,z1,z2,a,b,m):
    return tier('Spire',x,d,z1,z2,a,b,a*.6,b*.6,m,.3)
def ribbon(name,pts,w,d,m):
    for (x,z),(xx,zz) in zip(pts,pts[1:]):
        dist=math.hypot(xx-x,zz-z)
        a=(zz-z)/dist*w/2
        b=(x-xx)/dist*w/2
        prism(name,[(x+a,z+b),(xx+a,zz+b),(xx-a,zz-b),(x-a,z-b)],d,d+.55,m)
def arch_seg(r1,r2,a,b,mat,d,bevel):
    def p(r,u): return (r*cos(u),45+.77*r*sin(u))
    prism('Arch block',[p(r1,a),p(r2,a),p(r2,b),p(r1,b)],d,4,mat,bevel)

group=masonry
slab('Footing',-700,700,-69,95,-3,-1,shade)
for i in range(-13,14):
    x=i*53
    slab('Courtyard',x-26,x+26,-28,2,-1,0,pick(walk),1.4)
slab('Wall',-670,670,2,52,0,84,ink)
for row in range(5):
    h1=row*16
    h2=h1+15.8
    for side in (-1,1):
        x=49
        while x<645:
            xx=x+rng.uniform(38,60)
            x1,x2=sorted((side*x,side*xx))
            slab('Blue ashlar',x1+.25,x2-.25,rng.uniform(-.75,.05),5,h1,h2,pick(ash),1.3)
            x=xx
for side in (-1,1):
    for z0,z1,d,m,b in [(0,8,-4,shade,1.4),(8,11,-2,ash[1],.8),(77,81,-2,ink,.6),(80.9,85,-4,coping[2],1)]:
        a,c=sorted((side*52,side*660))
        slab('Belt course',a,c,d,4,z0,z1,m,b)
group=way
slab('Walkway bed',-666,666,-3,53,83,90,shade,1)
for i in range(-13,14):
    x=i*53
    slab('Promenade',x-26.4,x+26.4,-4,29,85,93,pick(walk),1.25)
    slab('Coping',x-26.4,x+26.4,25,34,90,94,pick(coping),1.1)
    slab('Lip',x-26.4,x+26.4,-6,-1,84,92,pick(coping),.95)
    slab('Brass edging',x-26.4,x+26.4,-1.8,-.5,92,93.5,brass,.3)
    slab('Brass edging',x-26.4,x+26.4,22.4,23.7,92,93.5,brass,.3)
    for sg in (-1,1):
        tier('Inlay',x+sg*23.5,10.5,92,93.15,1.8,1.8,2,2,cut_dark,0,n=6)
group=roof
slab('Battlement',-666,666,31,48,86,105,shade,1)
for i in range(-13,14):
    x=i*52
    slab('Parapet block',x-25.9,x+25.9,29,49,92,105,pick(ash),1.2)
    slab('Parapet ledge',x-26,x+26,27,50,103,107,pick(coping),1)
    if abs(i) in [5,12]:continue
    slab('Merlon base',x-18,x+18,27,49,106,111,iron,.8)
    slab('Merlon',x-16,x+16,28,48,110,121,pick(ash),1.4)
    cap=pick(coping)
    width=18
    if i%4==0:
        slab('Cap',x-width,x+width,26,50,120,125,cap,1.45)
        ribbon('Vein',[(x-11,121),(x-8,123),(x-9,125)],.7,25.5,shade)
    else:
        slab('Cap',x-width,x+width,26,50,120,125,cap,1.55)
    if i%3==0:
        slab('Stone inlay',x-12,x+12,27,46,124,125.6,coping[3],.85)
        diamond(x,115,4,5,27,iron)
        diamond(x,115,2.6,3.4,26,gold)


for ob in list(roof.objects):
    ob.location.y-=9/(unit*sin(e))

# Four octagonal guard-houses, inset from the walk lane. The eaves form a teal silhouette.
group=towers
for sign in (-1,1):
    for x in (sign*261,sign*618):
        d=26
        for z1,z2,w1,w2,r1,r2,m in [
                (93,100,43,40,14,12,iron),
                (99,103,41,40,14,14,coping[2]),
                (103,121,37,37,12,12,ash[1]),
                (120,123,40,43,14,15,ink),
                (122,125,44,44,15,15,brass),
                (124,131,45,30,15,10,slates[0]),
                (126,133,44,29,15,9,slates[3]),
                (132,135,31,26,10,9,pine),
                (135,143,29,13,9,5,slates[1]),
                (142,148,14,6,5,3,slates[2]),
                (147,150,9,8,4,3,brass),
                (150,153,7,6,4,3,gold)]:
            tier('Watchtower',x,d,z1,z2,w1,w2,r1,r2,m,.66)
        for j in [-1,0,1]:
            xx=x+21*j
            dep=d-13+abs(j)*3
            prism('Lancet',[(xx-3.7,106),(xx-3.7,115),(xx,119),(xx+3.7,115),(xx+3.7,106)],dep,dep+3,iron,.5)
            prism('Lantern glass',[(xx-1.9,107),(xx-1.9,114),(xx,116),(xx+1.9,114),(xx+1.9,107)],dep-1,dep,ember,.25)
        for j in [-1,1]:
            prism('Ridge',[(x+j*17,135),(x+j*15,135),(x+j*5,148),(x+j*6,148)],d-7,d-3,slates[2])
        medal(x,150,3,d-4,gleam)
        taper(x,d,153,158,3,.3,gold)
for ob in towers.objects:
    ob.location.z=ob.location.z*.82+xyz(0,0,18).z
    ob.scale.z=.82

# A pale radial arch over an oak gate. The central gap is filled behind the frame for clean shadows.
group=frame
slab('Lintel',-65,65,1,6,44,88,shade)
for side in (-1,1):
    x=58*side
    for j in range(3):
        slab('Gate pier',x-8.6,x+8.6,-4,5,j*15,(j+1)*15,pick(coping),1.1)
    slab('Foot',x-10,x+10,-5,4,0,9,shade,1)
    slab('Impost',x-10,x+10,-6,5,42,47,pale,1)
for i in range(13):
    a1,a2=pi*i/13,pi*(i+1)/13
    arch_seg(47.5,62,a1+.004,a2-.004,pick(coping) if i%2==0 else pale,-5,1.1)
    arch_seg(45,49,a1,a2,brass,-6,.35)
prism('Keystone',[(-7,80),(-10,93),(10,93),(7,80),(0,74)],-8,-3,iron,.85)
plate('Coronet',0,92,22,3,-9,gold,.65)
diamond(0,86,8,9,-9,gold)
diamond(0,86,5,6,-10,pine)
diamond(0,86,3.6,4.4,-11,aqua)
# Decorative doorway and buckles, aiming just above Mimi's closed lid.
for state,col in enumerate(doors):
    group=col
    slab('Door shadow',-51,51,.4,2,0,80,void)
    for i in range(10):
        x=-47.5+i*9.5
        m=timber[(i*3)%len(timber)]
        l=x+.25
        r=x+9.25
        def top(xx):
            return 45+36*math.sqrt(max(0,1-(xx/48)**2))
        poly=[(l,0),(r,0),(r,top(r)),(l,top(l))]
        if state==2 and i in (3,4,5):
            t=26+(i-4)**2*6
            poly=[(l,0),(r,0),(r,t),(r-2,t+6),(r-4,t-2),(r-6,t+1),(l,t-4)]
            h=67-7*(i-4)**2
            prism('Fractured top',[(l,h),(l+3,h-4),(r-3,h+4),(r,h-2),(r,top(r)),(l,top(l))],-1.4,1,m,.45)
            ribbon('Splinters',[(l,h),(l+3,h-4),(r-3,h+4)],1,-2.3,cut)
        else:
            if i in [1,2,4,6,7,9]:
                prism('Woodgrain',[(l+1,17),(l+2,min(top(l)-3,64)),(l+2.3,16)],-2.1,-1.4,cut,.1)
        prism('Hand hewn boards',poly,-1.4,.8,m,.55)
    for side in [-1,1]:
        for h in [21,55]:
            w=40 if state!=2 or h!=55 else (14 if side==-1 else 24)
            x=side*(43-w*.5)
            plate('Strap',x,h,w,6,-3.25,iron,.5)
            for u in [-.32,.32]:
                medal(x+u*w,h,1.45,-4.1,gold)
        x=side*12
        if not state==2:
            diamond(x,45,4,6,-3.4,iron)
            medal(x,41,4.6,-4.7,gold)
            medal(x,41,2.7,-5.5,cut_dark)
            medal(x,45,1.8,-6,gleam)
    if state:
        for crack in [[(-43,50),(-29,44),(-35,37),(-19,31),(-23,28)],[(16,75),(11,67),(22,63),(16,51),(30,48)],[(2,61),(-5,54),(-3,44),(-8,36)]]:
            if state==2 and crack[0][0]==2:continue
            ribbon('Splinter',[(a+.6,z-.9)for a,z in crack],2.3,-5.6,cut)
            ribbon('Fissure',crack,2.5,-6.4,void)
        if state==2:
            ribbon('Fracture',[(-43,69),(-33,58),(-26,63),(-19,53)],3,-6.7,void)
            ribbon('Fracture',[(31,49),(26,35),(38,31),(21,19)],4.5,-6.6,void)
            for side in [-1,1]:
                prism('Loose boards',[(side*22,26),(side*28,34),(side*40,46),(side*44,43)],-4,-2,timber[3],.45)
    col.hide_render=col.hide_viewport=state!=0

for side in [-1,1]:
    group=masonry
    for x in [side*79,side*153,side*262,side*411,side*617]:
        w=17 if abs(x)==79 else 22
        slab('Buttress',x-w*.5,x+w*.5,-6,.8,0,81,shade,1)
        for i in range(4):
            slab('Pier course',x-w*.5,x+w*.5,-9,-6,i*20+3,i*20+22,pick(ash),1.2)
        for h,dep,width,m in [(4,-11,w+8,ink),(10,-10,w+4,coping[2]),(74,-10,w+4,shade),(80,-11,w+8,coping[1])]:
            slab('Pier bevel',x-width*.5,x+width*.5,dep,2,h-3,h+3,m,1.2)
    group=fabric
    for x in [side*115,side*319,side*524]:
        def hanging(w,top,h,d,m):
            prism('Pennon',[(x-w,top),(x+w,top),(x+w,top-h+10),(x,top-h),(x-w,top-h+10)],d,d+.65,m,.35)
        hanging(19,80,58,-5,pine)
        hanging(17,79,54,-6,gold)
        hanging(15,79,51,-7,teal)
        diamond(x,55,10,14,-8,gold)
        diamond(x,55,6,9,-9,pine)
        diamond(x,55,3,5,-10,gleam)
        plate('Flagstaff',x,78,45,3,-8,iron,.55)
        for sg in [-1,1]:
            medal(x+sg*22,78,2.6,-9,gleam)
            plate('Ribbon',x+sg*12,77,3,7,-9,gold,.45)
    group=lights
    for x in [side*79,side*411]:
        d=-12
        plate('Mount',x,59,9,23,-10,ink,.5)
        for h1,h2,r1,r2,m in [(49,53,3,7,iron),(53,56,8,8,brass),(56,68,6,8,ember),(68,71,9,9,gold),(71,78,9,3,iron),(78,82,3,.3,gleam)]:
            taper(x,d,h1,h2,r1,r2,m)
        for sg in [-1,1]:
            plate('Lantern cage',x+sg*5,62,1.6,14,-15,iron,.25)
        diamond(x,62,2,4,-17,flame)
        ld=bpy.data.lights.new('Hearth glow','POINT')
        ld.energy=7.2
        ld.shadow_soft_size=.11
        ld.color=(1,.34,.05)
        ob=bpy.data.objects.new('Amber pool',ld)
        ob.location=xyz(x,-20,61)
        group.objects.link(ob)
    group=leaves
    for x in [side*137,side*274,side*399,side*466,side*600]:
        for k in range(3):
            n=rng.randrange(3,7)
            xx=x+(k-1)*5
            h=rng.uniform(78,86)
            d=-9-k*.75
            for j in range(n):
                dx=(-1)**j*2
                if k>0 and j>0: ribbon('Vine',[(xx-dx,h+8),(xx+dx,h+.8)],1.5,d+.8,green[4])
                tint=pick(green)
                prism('Ivy',[(xx+dx-4.5,h+1.8),(xx+dx-.5,h+.8),(xx+dx+4.5,h+2.2),(xx+dx+3.6,h-2.7),(xx+dx*1.8,h-7.5),(xx+dx-3.8,h-3.7)],d,d+1,tint,.47)
                xx+=rng.uniform(-1.9,1.9)
                h-=rng.uniform(3.5,6.2)
                d-=.23

def render(file):
    s.render.filepath=str(out/file)
    bpy.ops.render.render(write_still=True)
def show(i):
    for j,c in enumerate(doors):
        c.hide_render=c.hide_viewport=(j!=i)
s.render.use_border=False
show(0)
render('keep_wall.png')
if not args.preview:
    # Reuse the original Godot overlay anchor (568,88), 144 x 94 pixels.
    s.render.use_border=True
    s.render.use_crop_to_border=True
    s.render.border_min_x=568/1280
    s.render.border_max_x=712/1280
    s.render.border_min_y=18/200
    s.render.border_max_y=112/200
    for i in [1,2]:
        show(i)
        render('keep_gate_%d.png'%i)
    show(0)
    s.render.use_border=False
    s.render.use_crop_to_border=False
    (out/'gate_crop.txt').write_text('568 88 144 94\n',encoding='ascii')
    s.render.filepath='//keep_wall.png'
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.overlay.show_overlays=False
            area.spaces.active.shading.color_type='MATERIAL'
    s.render.resolution_percentage=100
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.blend.resolve() if args.blend else out/'wall.blend'),compress=True)

