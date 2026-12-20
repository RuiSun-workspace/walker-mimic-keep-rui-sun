"""Mimic Keep • The kingfisher compass
Blender 5.1.2 -b -t 5 --factory-startup --python-exit-code 1 -P build_dial.py
Run with -- --proof for draft samples without overwriting the blend.
Two independently renderable scenes. Each mesh, enamel and gem is made here.
Dial is 512x512 for a 128x128 logical box. Token strip is three 256x256 cells.
"""
from pathlib import Path
import bpy, math, sys
from mathutils import Vector
from math import pi,sin,cos,sqrt
D=Path(__file__).resolve().parent
proof='--proof' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
TAU=2*pi
def lin(c):
    return tuple((lambda t: t/12.92 if t<.04045 else ((t+.055)/1.055)**2.4)(int(c[i:i+2],16)/255.) for i in (0,2,4))+(1.,)
def surface(name,c,metal=0,rough=.54,lumin=.0,spec=.32):
    m=bpy.data.materials.new(name)
    m.diffuse_color=lin(c)
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    for k,v in [('Base Color',lin(c)),('Metallic',metal),('Roughness',rough),('Specular IOR Level',spec),('Emission Color',lin(c)),('Emission Strength',lumin)]:
        p.inputs[k].default_value=v
    return m
def enamel(name,colors):
    m=surface(name,colors[0][1],.03,.47,.34,.035)
    t=m.node_tree
    pos=t.nodes.new('ShaderNodeTexCoord')
    pos.location=(-1100,300)
    d=t.nodes.new('ShaderNodeVectorMath')
    d.operation='DISTANCE'
    d.inputs[1].default_value=(.44,.68,1.0)
    d.location=(-870,300)
    pal=t.nodes.new('ShaderNodeValToRGB')
    pal.location=(-640,300)
    ramp=pal.color_ramp
    ramp.elements.remove(ramp.elements[1])
    for i,(at,col) in enumerate(colors):
        slot=ramp.elements.new(at) if i else ramp.elements[0]
        slot.position=at
        slot.color=lin(col)
    t.links.new(pos.outputs['Generated'],d.inputs[0])
    t.links.new(d.outputs['Value'],pal.inputs[0])
    p=t.nodes.get("Principled BSDF")
    t.links.new(pal.outputs[0],p.inputs['Base Color'])
    t.links.new(pal.outputs[0],p.inputs['Emission Color'])
    return m
def setup(tag,w,h):
    global scene,coll,ox
    scene=bpy.context.scene if tag=='dial' else bpy.data.scenes.new("Token strip")
    scene.name='Mimic Keep  /  '+tag.title()
    scene.world=bpy.data.worlds.new("Porcelain sky  /  "+tag)
    scene.world.use_nodes=True
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.52,.62,.87,1)
    scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.52
    scene.render.engine='CYCLES'
    scene.cycles.samples=5 if proof else 32
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=3
    scene.cycles.transparent_max_bounces=4
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGBA'
    scene.render.resolution_x=w
    scene.render.resolution_y=h
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='Standard'
    scene.render.filepath='//'+tag+'.png' if not proof else str(D/('draft_'+tag+'.png'))
    coll=bpy.data.collections.new('Studio  /  '+tag)
    scene.collection.children.link(coll)
    cam=bpy.data.objects.new('Frontal camera  /  '+tag,bpy.data.cameras.new('Frontal camera  /  '+tag))
    coll.objects.link(cam)
    cam.location=(0,0,900)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=w
    cam.data.clip_end=1800
    scene.camera=cam
    def light(name,at,en,width,tone):
        data=bpy.data.lights.new(name,'AREA')
        data.energy=en
        data.shape='DISK'
        data.size=width
        data.color=tone
        o=bpy.data.objects.new(name,data)
        coll.objects.link(o)
        o.location=at
        o.rotation_euler=(-Vector(at)).to_track_quat('-Z','Y').to_euler()
    light('Honey silk',(-650,870,840),6050000,920,(1,.888,.720))
    light('Porcelain reflection',(740,460,310),2800000,530,(.56,.88,1))
    light('Lower rim',(-75,-670,255),560000,710,(.8,.89,1))
    ox=0
    return scene
def group(name,x=0):
    global coll,ox
    coll=bpy.data.collections.new(name)
    scene.collection.children.link(coll)
    ox=x
def mesh(name,pts,faces,mats,slots=None):
    d=bpy.data.meshes.new(name)
    d.from_pydata(pts,[],faces)
    d.update()
    o=bpy.data.objects.new(name,d)
    coll.objects.link(o)
    o.location.x=ox
    for m in (mats if type(mats)==list else [mats]):d.materials.append(m)
    if slots:
        for f,s in zip(d.polygons,slots):f.material_index=s
    return o
def bevel(o,b):
    if b:
        v=o.modifiers.new('Polished corners','BEVEL')
        v.width=b
        v.segments=3
        v.harden_normals=True
        o.modifiers.new('Plate normals','WEIGHTED_NORMAL')
    return o
def flat(name,xy,z,m,depth=1,b=0):
    n=len(xy)
    if sum(xy[k-1][0]*p[1]-xy[k-1][1]*p[0] for k,p in enumerate(xy))<0:xy=list(reversed(xy))
    pts=[(x,y,zz) for zz in (z-depth,z) for x,y in xy]
    return bevel(mesh(name,pts,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],m),b)
def disk(name,r,z,m,deep=5,b=0,N=128):
    return flat(name,[(r*cos(i*TAU/N),r*sin(i*TAU/N)) for i in range(N)],z,m,deep,b)
def rim(name,profile,mats,N=140,start=0,end=TAU):
    # r-z planes, starting at the outer foot and moving inward over the rim.
    pts=[(cos(start+(end-start)*i/N)*r,sin(start+(end-start)*i/N)*r,z) for r,z in profile for i in range(N+1)]
    f=[];slots=[]
    for j in range(len(profile)-1):
        for i in range(N):
            k=i+j*(N+1)
            f.append((k,k+1,k+N+2,k+N+1))
            slots.append(j)
    o=mesh(name,pts,f,mats,slots)
    return o
def sweep(name,r,halfwidth,z,a,b,material):
    n=40
    strip=[]
    for side in [-1,1]:
        for i in range(n+1):
            t=i/n
            radial=r+side*halfwidth*(.02+sin(pi*t)**.85)
            angle=a+(b-a)*t
            strip.append((radial*cos(angle),radial*sin(angle),z))
    return mesh(name,strip,[(i+1,i,i+n+1,i+n+2) for i in range(n)],material)
def xy_at(angle,r,u,v):
    return ((r+v)*cos(angle)-u*sin(angle),(r+v)*sin(angle)+u*cos(angle))
def tile(name,a,r,points,z,material,depth=2,b=.4):
    return flat(name,[xy_at(a,r,u,v) for u,v in points],z,material,depth,b)
def crystal(name,a,r,x,y,z,h,shades):
    verts=[(*xy_at(a,r,u,v),z) for u,v in [(0,y),(x,0),(0,-y),(-x,0)]]+[(*xy_at(a,r,x*.06,y*.08),z+h)]
    return mesh(name,verts,[(k,(k+1)%4,4) for k in range(4)],shades,[0,1,2,3])
def star(name,x,y,w,h,z,m):
    return flat(name,[(x+a*w,y+b*h) for a,b in [(0,1),(.19,.21),(1,0),(.18,-.18),(0,-1),(-.18,-.18),(-1,0),(-.18,.21)]],z,m,1)
def curve(outline,steps=8):
    xy=[outline[0]]
    for a,b,c in outline[1:]:
        p=xy[-1]
        for i in range(1,steps+1):
            t=i/steps;q=1-t
            xy.append(tuple(q*q*q*p[k]+3*q*q*t*a[k]+3*q*t*t*b[k]+t*t*t*c[k] for k in (0,1)))
    return xy[:-1] if xy[-1]==xy[0] else xy
ink=surface("Blueprint edge","0a1123",.04,.64,0,.01)
lapis=surface("Slate","172a47",.15,.51,.04,.15)
azure=surface("Azure on slate","23526a",.22,.51,.07,.18)
patina=surface("Engraved aqua","367688",.19,.42,.1,.19)
bronze=surface("Oxide","823819",.43,.41,.12)
gold=surface("Golden oak","ed8b26",.42,.4,.17)
butter=surface("Gold leaf","ffd161",.39,.36,.22)
shine=surface("Buffed lip","ffedaf",.33,.31,.44)
white=surface("Porcelain enamel","fff9de",0,.35,.62)
bice=surface("Teal shadow","076073",.12,.42,.33)
aquamarine=surface("Aquamarine","0db7af",.17,.35,.38)
lagoon=surface("Jade","0bf4c9",.1,.32,.58)
foam=surface("Foam","bffff5",.05,.3,.44)
jet=[aquamarine,lagoon,foam,bice]
dial=setup('dial',512,512)
group('01   Brass instrument case')
disk('Indigo contour',234,-6,ink,22,2)
rim('Stepped keeper',[(227,-7),(226,2),(221,6),(206,6),(202,3),(199,-4)],[bronze,gold,butter,gold,bronze],160)
rim('Rolled outside edge',[(228,-6),(226,1),(223,6),(220,7.5),(217,6),(216,5.8)],[bronze,gold,shine,butter,gold],160)
rim('Inlaid arc',[(217,6.1),(216,7.0),(208,7),(206,6.1)],[bronze,azure,bronze],160)
rim('Golden shoulder',[(209,6),(207,9),(203,8),(200,4),(198,-3)],[butter,shine,gold,bronze],160)
for j in range(8):
    a=(j+.5)*TAU/8
    end=pi/8-.086
    rim('Recessed enamel',[(215.8,7.1),(214,8),(210,8),(209,7.2)],[bice,patina,bice],22,a-end,a+end)
for a,b in [(.16,1.06),(1.72,2.81),(3.12,3.43),(5.18,5.72)]:
    sweep('Burnished highlight',219.4,2.8,7.9,a,b,shine)
for a,b in [(.24,1.1),(1.77,2.28),(2.57,3.02)]:
    sweep('Golden glint',205,2.8,9.2,a,b,white)
group('02   Recessed face')
disk('Inset floor',200,-4.2,enamel('Midnight enamel',[(0,'285572'),(.2,'203c56'),(.38,'11243c'),(.65,'071127')]),9)
rim('Bevel shadow',[(201,-4),(197,1.6),(194,2),(189,-2),(188,-4)],[ink,lapis,azure,ink])
rim('Inner keyline',[(183,-4),(182,-3),(179,-3),(178,-4)],[ink,patina,ink])
for j in range(48):
    a=j*TAU/48
    w=2.7 if j%4==0 else 1.8
    h=13 if j%4==0 else 7
    tile('Engraved tick',a,175,[(-w,0),(w,0),(w*.73,-h),(-w*.73,-h)],-3.1,patina if j%4==0 else azure,1,.16)
for r in (121,126,51):
    rim('Orbit',[(r,-4.1),(r-2.4,-4.1)],[azure],128)
group('03   Jeweled bosses')
for j in range(8):
    a=j*TAU/8
    tile('Lozenge socket',a,211,[(-25,0),(0,20),(25,0),(0,-20)],10,bronze,5,1.3)
    tile('Sunlit edge',a,211,[(-22,0),(0,19),(22,0),(0,-16)],12,butter,3,1)
    tile('Shadow liner',a,211,[(-16,0),(0,13),(16,0),(0,-12)],13,lapis,2,.45)
    crystal('Lagoon cut',a,211,12.5,9.8,13,6,jet)
group('04   Crown jewel')
disk('Socket',29,1,ink,7,1)
rim('Setting',[(26,0),(25,3),(22,6),(18,6),(15,3)],[bronze,gold,butter,bronze],48)
disk('Jewel ground',17,3,lapis,3)
crystal('Teal pivot',pi/2,0,14,17,3,9,jet)
star('Glint',-4,6,3,5,12,white)
tokens=setup('tokens',768,256)
def coin(name,x,field,deep,mid,bright,light):
    group(name,x)
    disk("Indigo edge",123,-4,ink,13,1.5)
    rim("Chased rim",[(117,-4.2),(116,0),(113,4),(108,5),(103,4),(100,-1),(99,-4)],[deep,mid,bright,mid,deep,deep],128)
    disk("Coloured enamel",101,-3.5,enamel(name+' backdrop',field),4)
    rim("Rolled keyline",[(99,-3.2),(98,-1.5),(96,-1.5),(95,-3)],[deep,mid,deep],128)
    for a,b in [(1.15,2.93),(.26,.96),(4.86,6.60)]:
        sweep('Reflected sky',108.8,4.9,5.4,a,b,light)
    sweep('Glint',108.6,3.3,5.7,1.96,2.55,white)
    star('Bezel sparkle',-79,74,6,12,7,white)
scarlet=surface("Scarlet","ff341d",.10,.43,.53)
orange=surface("Tangerine","ff8931",.12,.42,.6)
peach=surface("Peach","ffedb7",.1,.41,.63)
hot=surface("Core","ffcb31",0,.33,.96)
ember=surface("Live embers","9f1d16",.12,.4,.25)
coin('01    Hearth',-256,[(0,'b1301d'),(.28,'79182a'),(.55,'410c21'),(.74,'270b1b')],ember,scarlet,orange,peach)
flame=curve([(-1,-82),((-55,-81),(-86,-36),(-56,15)),((-54,7),(-45,-2),(-41,3)),((-42,31),(1,44),(-11,89)),((8,85),(46,54),(36,12)),((44,16),(51,28),(50,39)),((86,5),(82,-80),(-1,-82))],12)
flat('Hot outline',[(x*1.063,y*1.063-2) for x,y in flame],3,ember,7,1)
flat('Phoenix',flame,10,scarlet,8,1.5)
spark=curve([(-1,-78),((-55,-77),(-61,-34),(-52,-9)),((-48,-20),(-32,-20),(-31,-12)),((-30,8),(11,24),(3,56)),((25,45),(41,8),(21,-11)),((32,-9),(50,0),(54,13)),((72,-32),(37,-79),(-1,-78))])
flat('Orange veil',spark,15,orange,6,1)
heart=curve([(-1,-76),((-37,-75),(-41,-49),(-32,-33)),((-28,-38),(-21,-39),(-18,-34)),((-20,-17),(10,-13),(5,15)),((31,-4),(56,-67),(-1,-76))])
flat('Honey flame',heart,21,hot,7,1)
flat('Pearl flame',curve([(-1,-75),((-23,-72),(-21,-53),(-3,-47)),((3,-45),(9,-34),(5,-27)),((22,-42),(30,-72),(-1,-75))]),23,white,3,.6)
flat('Sun trace',curve([(-35,4),((-33,23),(0,41),(-5,73)),((10,36),(-19,28),(-35,4))]),12,peach,3,.2)
star('Spark',-46,43,7,13,8,peach)
honey=surface("Live gold","ffb51b",.08,.31,.74)
lemon=surface("Thunder yellow","ffeb2a",0,.33,.79)
peel=surface("Terra-cotta","cf6714",.1,.43,.39)
coin('02    Storm',0,[(0,'74512a'),(.23,'503230'),(.5,'24203b'),(.75,'17122b')],bronze,honey,lemon,shine)
bolt=[(2,78),(47,78),(11,18),(66,22),(-34,-83),(-10,-13),(-66,-18)]
flat('Sundown edge',[(x*1.05,y*1.05-3) for x,y in bolt],3,peel,7,1.1)
flat('Struck edge',bolt,9,honey,8,1)
flat('Strike face',[(5,74),(40,74),(2,12),(55,17),(-24,-67),(-2,-6),(-55,-11)],14,lemon,6,1)
flat('Flash',[(5,74),(40,74),(12,65),(-55,-11)],15,white,1.4)
flat('Second edge',[(-2,-6),(55,17),(2,12)],15.1,white,1.4)
for x,y,r in [(-49,44,10),(52,-29,8),(31,-55,4)]:
    star('Arc',x,y,r,r*1.65,7,lemon)
sky=surface("Polar","2dcaff",0,.41,.68)
cold=surface("Cyan","7cffff",.05,.4,.36)
snow=surface("Glacier","e5ffff",0,.4,.6)
indigo=surface("Ice shadow","216ac7",0,.44,.53)
coin('03    Rime',256,[(0,'187ec8'),(.19,'145291'),(.45,'092c62'),(.72,'18123e')],indigo,sky,cold,snow)
edge=[(-13,22.5167),(-13,41),(-32,53),(-32,69),(-13,58),(-13,77),(0,91),(13,77),(13,58),(32,69),(32,53),(13,41),(13,22.5167)]
frost=[]
for i in range(6):
    a=pi*.5+i*TAU/6
    frost.extend([xy_at(a,0,u,v) for u,v in edge[:-1]])
flat('Frost cast',[(x*1.02,y*1.02-4) for x,y in frost],2,indigo,7,1)
flat('Ice cut',frost,9,sky,9,1.7)
for i in range(6):
    a=pi*.5+i*TAU/6
    tile("Facet",a,0,[(-8,13),(-8,44),(-29,57),(-29,64),(-8,53),(-8,75),(0,84),(8,75),(8,53),(29,64),(29,57),(8,44),(8,13)],13,snow,5,1)
    tile("Light refraction",a,0,[(0,12),(0,84),(8,75),(8,53),(29,64),(8,44),(8,13)],14,cold,1.4,.1)
disk('Axle',24,14.2,snow,5,.5,6)
disk('Inlay',13,15.0,sky,2,.45,6)
disk('Ice diamond',6,16,snow,2,.45,6)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_distance=820
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.shading.color_type='MATERIAL'
if not proof:
    bpy.ops.wm.save_as_mainfile(filepath=str(D/'dial.blend'),compress=True)
for st in [dial,tokens]:
    bpy.ops.render.render(write_still=True,scene=st.name)
