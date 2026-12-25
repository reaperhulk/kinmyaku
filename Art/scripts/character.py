"""Models the heroine and renders colour and normal sprites with a transparent background."""
import bpy, math, random, sys
from mathutils import Vector
out=sys.argv[1]; random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
def mat(name,hexs,rough=.7,emit=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    c=[(int(hexs[i:i+2],16)/255)**2.2 for i in(0,2,4)]+[1]; b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=rough
    if emit: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=emit
    return m
skin=mat('skin','f0b892'); dark=mat('hair','241a2b',.35); dark2=mat('hair2','35243f',.35); pur=mat('purple','8f3fd6',.3); pur2=mat('purple2','b768f0',.3)
coat=mat('coat','1f5f73'); trim=mat('trim','f1e4c8'); pants=mat('pants','4a3a3c'); boot=mat('boot','7a4425',.5); scarf=mat('scarf','d9482f')
wood=mat('wood','8a5a33'); steel=mat('steel','b9c4cf',.25); gold=mat('gold','f0b23a',.3); white=mat('white','ffffff',.2); iris=mat('iris','4a2a1c',.2); glow=mat('glow','ffc46b',.4,3); blush=mat('blush','ee8f7c'); mouth=mat('mouth','a8483f')
rig=bpy.data.objects.new('rig',None); S.collection.objects.link(rig)
def add(o,m,sm=True):
    o.data.materials.clear(); o.data.materials.append(m); o.parent=rig
    if sm and o.type=='MESH':
        for p in o.data.polygons: p.use_smooth=True
    return o
def ball(p,s,m,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40,ring_count=24,location=p,rotation=rot); o=bpy.context.object; o.scale=s if hasattr(s,'__len__') else (s,)*3; return add(o,m)
def tube(pts,r,m,r2=None,res=12):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=1; c.bevel_resolution=5; c.resolution_u=res; c.use_fill_caps=True
    s=c.splines.new('NURBS' if len(pts)>2 else 'POLY'); s.points.add(len(pts)-1); s.use_endpoint_u=True; s.order_u=min(4,len(pts))
    for i,p in enumerate(pts):
        t=i/(len(pts)-1); s.points[i].co=(*p,1); s.points[i].radius=r+((r2 if r2 is not None else r)-r)*t
    o=bpy.data.objects.new('t',c); S.collection.objects.link(o); return add(o,m)
def cone(p,r1,r2,h,m,rot=(0,0,0),sc=(1,1,1)):
    bpy.ops.mesh.primitive_cone_add(vertices=48,radius1=r1,radius2=r2,depth=h,location=p,rotation=rot); o=bpy.context.object;o.scale=sc
    b=o.modifiers.new('b','BEVEL'); b.width=.02; b.segments=3; return add(o,m)
# Model faces -Y. Stride pose. Units: about 2.3 tall, big head.
HZ=1.62
ball((0,0,HZ),(.43,.40,.42),skin)
ball((0,.05,HZ+.07),(.475,.45,.45),dark)          # hair cap
ball((0,-.12,HZ-.06),(.41,.33,.37),skin)          # face in front of cap
for s in(-1,1):
    ball((s*.17,-.415,HZ-.05),(.075,.045,.105),white); ball((s*.17,-.445,HZ-.055),(.058,.03,.086),iris); ball((s*.17-.02,-.472,HZ-.015),.021,white)
    ball((s*.265,-.355,HZ-.17),(.062,.03,.036),blush)
    tube([(s*.095,-.455,HZ+.115),(s*.17,-.46,HZ+.145),(s*.25,-.42,HZ+.11)],.013,dark)
    tube([(s*.10,-.46,HZ+.035),(s*.17,-.475,HZ+.062),(s*.25,-.435,HZ+.03)],.017,dark)
ball((0,-.462,HZ-.13),(.022,.02,.018),blush); tube([(-.055,-.44,HZ-.2),(0,-.452,HZ-.225),(.055,-.44,HZ-.2)],.011,mouth)
# Fringe
for i in range(13):
    a=-1.15+2.3*i/12; x=math.sin(a)*.40
    m=pur if i in(2,3,8) else pur2 if i==9 else random.choice([dark,dark2])
    tube([(x*.3+.06,-.12,HZ+.50),(x*.8,-.42,HZ+.40),(x*1.08,-.47+abs(x)*.45,HZ+.2),(x*1.12+.02,-.43+abs(x)*.55,HZ+.10-abs(x)*.35)],.075,m,.012)
# Long flowing hair, swept to the character's back and lifted by movement
for i in range(74):
    a=random.uniform(-1.9,1.9); r=.42; x0=math.sin(a)*r; y0=.05+math.cos(a)*r*.9; z0=HZ+random.uniform(-.05,.34)
    L=random.uniform(.95,1.35); w=random.uniform(-.09,.09); lift=random.uniform(.15,.42)
    m=random.choices([dark,dark2,pur,pur2],[5,3,3,2])[0]
    tube([(x0*.6,y0*.6,HZ+.40),(x0,y0,z0),(x0*1.15+w,y0+.16,z0-.35*L),(x0*.95-w,y0+.12+lift*.6,z0-.75*L),(x0*.8+w*1.6,y0+.16+lift,z0-L+.12)],random.uniform(.05,.075),m,.008)
for s in(-1,1):
    for k in range(4): tube([(s*.36,-.12,HZ+.3),(s*(.45+.02*k),-.2+.05*k,HZ),(s*(.42+.02*k),-.24+.06*k,HZ-.35),(s*.36,-.26+.08*k,HZ-.62-.05*k)],.05,[pur,dark,dark2,pur2][k],.01)
# Body: short indigo work coat with cream trim, red scarf
cone((0,0,.98),.36,.21,.56,coat,sc=(1,.82,1)); cone((0,0,.73),.375,.37,.06,trim,sc=(1,.82,1))
tube([(-.10,-.20,1.24),(.0,-.27,1.02),(.05,-.33,.74)],.03,trim); tube([(.10,-.20,1.24),(.02,-.27,1.04)],.03,trim)
tube([(-.31,-.02,.93),(0,-.30,.90),(.31,-.02,.93),(0,.28,.93),(-.31,-.02,.93)],.035,boot); ball((0.0,-.285,.90),(.05,.03,.045),gold)
for k in range(3): tube([(-.24,.0,1.27+.04*k),(-.12,-.25,1.21+.05*k),(.14,-.25,1.21+.05*k),(.26,.0,1.27+.04*k),(0,.24,1.30+.04*k),(-.24,.0,1.27+.04*k)],.055,scarf)
tube([(.12,.22,1.3),(.24,.5,1.27),(.18,.78,1.36),(.26,1.02,1.28)],.075,scarf,.05); tube([(.0,.22,1.28),(.05,.48,1.16),(-.02,.74,1.2),(.05,.9,1.1)],.07,scarf,.045)
# Legs mid-stride
def leg(s,ky,fy,fz):
    tube([(s*.15,0,.74),(s*.17,ky,.44),(s*.17,fy,.2+fz)],.115,pants,.095); cone((s*.17,fy,.19+fz),.115,.125,.22,boot); ball((s*.17,fy-.07,.09+fz),(.12,.2,.095),boot); cone((s*.17,fy,.30+fz),.138,.138,.05,trim)
leg(-1,-.16,-.22,.0); leg(1,.02,.25,.07)
# Far arm holds the lantern forward, near arm carries the pickaxe on the shoulder
tube([(.25,0,1.17),(.42,-.16,1.0),(.40,-.46,1.03)],.085,coat,.09); ball((.40,-.52,1.04),.085,skin)
tube([(.40,-.54,1.04),(.40,-.58,.98),(.40,-.6,.9)],.014,steel)
cone((.40,-.6,.70),.125,.125,.25,glow); cone((.40,-.6,.85),.14,.05,.08,wood); cone((.40,-.6,.56),.14,.14,.05,wood)
for k in range(6):
    a=k*math.pi/3; tube([(.40+.128*math.cos(a),-.6+.128*math.sin(a),.57),(.40+.128*math.cos(a),-.6+.128*math.sin(a),.83)],.011,wood)
tube([(-.25,0,1.17),(-.46,.02,.98),(-.42,-.2,1.12)],.085,coat,.09); ball((-.42,-.25,1.15),.09,skin)
tube([(-.42,-.52,.98),(-.42,.62,1.62)],.036,wood)
tube([(-.42,.32,2.02),(-.42,.56,1.86),(-.42,.70,1.62),(-.42,.72,1.32)],.03,steel,.03); 
for a,b in(((-.42,.56,1.80),(-.42,.24,2.10)),((-.42,.64,1.66),(-.42,.74,1.22))): tube([a,b],.066,steel,.006)
# Pack
cone((0,.36,1.0),.2,.19,.42,wood,sc=(1.15,.72,1)); tube([(-.24,.36,1.23),(.24,.36,1.23)],.09,trim)
rig.rotation_euler=(0,0,math.radians(58))
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=2.75; co=bpy.data.objects.new('c',cam); S.collection.objects.link(co)
co.location=(0,-8,1.6); co.rotation_euler=(Vector((-.05,0,1.12))-co.location).to_track_quat('-Z','Y').to_euler(); S.camera=co
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
def sun(rot,e,c=(1,1,1)):
    l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=.4; o=bpy.data.objects.new('s',l); o.rotation_euler=rot; S.collection.objects.link(o)
sun((.7,.5,0),1.4)
S.render.engine='CYCLES'; S.cycles.samples=48; S.cycles.use_denoising=True; S.render.film_transparent=True
S.render.resolution_x=S.render.resolution_y=640; S.view_settings.view_transform='Standard'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'
S.render.filepath=out+'/hero_c.png'; bpy.ops.render.render(write_still=True)
# Camera-space normals as colour
n=bpy.data.materials.new('N'); n.use_nodes=True; t=n.node_tree; t.nodes.clear()
g=t.nodes.new('ShaderNodeNewGeometry'); v=t.nodes.new('ShaderNodeVectorTransform'); v.vector_type='NORMAL'; v.convert_from='WORLD'; v.convert_to='CAMERA'
m=t.nodes.new('ShaderNodeVectorMath'); m.operation='MULTIPLY_ADD'; m.inputs[1].default_value=(.5,-.5,-.5); m.inputs[2].default_value=(.5,.5,.5)
e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial')
t.links.new(g.outputs['Normal'],v.inputs[0]); t.links.new(v.outputs[0],m.inputs[0]); t.links.new(m.outputs[0],e.inputs[0]); t.links.new(e.outputs[0],o.inputs[0])
S.view_layers[0].material_override=n; S.view_settings.view_transform='Raw'; S.cycles.samples=16; S.cycles.use_denoising=False
S.render.filepath=out+'/hero_n.png'; bpy.ops.render.render(write_still=True)
