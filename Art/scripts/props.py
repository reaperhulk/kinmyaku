"""Ores, lanterns, the village house and Elara, each rendered as colour and normal sprites."""
import bpy, math, random, sys
from mathutils import Vector
out=sys.argv[1]; only=sys.argv[2:]
def reset():
    global S,w
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.engine='CYCLES'; S.render.film_transparent=True
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
    l=bpy.data.lights.new('s','SUN'); l.energy=1.6; l.angle=.4; o=bpy.data.objects.new('s',l); o.rotation_euler=(.7,.5,0); S.collection.objects.link(o)
def mat(hexs,rough=.6,emit=0,metal=0):
    m=bpy.data.materials.new('m'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; c=[(int(hexs[i:i+2],16)/255)**2.2 for i in(0,2,4)]+[1]
    b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=emit
    return m
def fin(o,m,smooth=False,bev=0):
    o.data.materials.append(m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=3
    if smooth and o.type=='MESH':
        for p in o.data.polygons: p.use_smooth=True
    return o
def box(p,s,m,rot=(0,0,0),bev=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot); o=bpy.context.object; o.scale=s; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return fin(o,m,False,bev)
def ball(p,s,m,rot=(0,0,0),sub=3,smooth=True):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,location=p,rotation=rot); o=bpy.context.object; o.scale=s if hasattr(s,'__len__') else (s,)*3; return fin(o,m,smooth)
def tube(pts,r,m,r2=None):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=1; c.bevel_resolution=5; c.use_fill_caps=True; s=c.splines.new('NURBS' if len(pts)>2 else 'POLY'); s.points.add(len(pts)-1); s.use_endpoint_u=True; s.order_u=min(4,len(pts))
    for i,p in enumerate(pts): s.points[i].co=(*p,1); s.points[i].radius=r+((r2 if r2 is not None else r)-r)*i/(len(pts)-1)
    o=bpy.data.objects.new('t',c); S.collection.objects.link(o); return fin(o,m)
def crystal(p,h,r,m,rot):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6,radius=r,depth=h,location=(0,0,0)); a=bpy.context.object; 
    for v in a.data.vertices:
        if v.co.z>0: v.co.z-=r*.9
        v.co.z+=h/2
    a.data.materials.append(m); bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=r,radius2=0,depth=r*.9,location=(0,0,h-r*.45)); b=bpy.context.object; b.data.materials.append(m)
    for o in(a,b): o.rotation_mode='XYZ'; loc=o.location.copy(); o.rotation_euler=rot; o.location=Vector(p)+o.rotation_euler.to_matrix()@loc
def render(name,cx,cz,scale,rx,ry,elev=0):
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=scale; o=bpy.data.objects.new('c',cam); S.collection.objects.link(o); t=Vector((cx,0,cz))
    o.location=t+Vector((0,-20,20*math.tan(elev))); o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); S.camera=o
    S.render.resolution_x=rx; S.render.resolution_y=ry; S.view_settings.view_transform='Standard'; S.cycles.samples=40; S.cycles.use_denoising=True; S.render.image_settings.color_mode='RGBA'
    S.render.filepath=f'{out}/{name}_c.png'; bpy.ops.render.render(write_still=True)
    n=bpy.data.materials.new('N'); n.use_nodes=True; t=n.node_tree; t.nodes.clear(); g=t.nodes.new('ShaderNodeNewGeometry'); v=t.nodes.new('ShaderNodeVectorTransform'); v.vector_type='NORMAL'; v.convert_from='WORLD'; v.convert_to='CAMERA'
    m=t.nodes.new('ShaderNodeVectorMath'); m.operation='MULTIPLY_ADD'; m.inputs[1].default_value=(.5,-.5,-.5); m.inputs[2].default_value=(.5,.5,.5); e=t.nodes.new('ShaderNodeEmission'); q=t.nodes.new('ShaderNodeOutputMaterial')
    t.links.new(g.outputs['Normal'],v.inputs[0]); t.links.new(v.outputs[0],m.inputs[0]); t.links.new(m.outputs[0],e.inputs[0]); t.links.new(e.outputs[0],q.inputs[0])
    S.view_layers[0].material_override=n; S.view_settings.view_transform='Raw'; S.cycles.samples=12; S.cycles.use_denoising=False; S.render.filepath=f'{out}/{name}_n.png'; bpy.ops.render.render(write_still=True)
def ore(name,hexs,metal,rough,seed):
    reset(); r=random.Random(seed); m=mat(hexs,rough,.12,metal)
    for i in range(9):
        a=r.uniform(0,6.28); d=r.uniform(.05,.34); s=r.uniform(.07,.17)*(1.2-d); ball((math.cos(a)*d,0,math.sin(a)*d),(s*1.2,s,s*.95),m,(r.random()*3,r.random()*3,0),1,False)
    render(name,0,0,1,256,256)
def amethyst():
    reset(); r=random.Random(3)
    for i in range(10): a=-1.25+2.5*i/9; crystal((a*.17,r.uniform(-.1,.1),-.3),r.uniform(.38,.78)*(1-.3*abs(a)),r.uniform(.055,.095),mat(r.choice(['8b3fe0','a45cf0','6b2fc4','c58bff']),.15,.35),(r.uniform(-.2,.2),a*.75,r.random()))
    render('amethyst',0,0,1,256,256)
def lantern():
    reset(); paper=mat('ff8a3c',.8,1.4); blk=mat('2a1c1a')
    for i in range(9): t=-1+2*i/8; ball((0,0,t*.30),(.30*math.sqrt(1-(t*.72)**2),)*2+(.052,),paper,sub=4)
    box((0,0,.36),(.24,.24,.06),blk); box((0,0,-.36),(.24,.24,.06),blk); tube([(0,0,.38),(0,0,.62)],.012,blk); tube([(0,0,-.38),(0,0,-.55)],.022,mat('d9482f')); render('lantern',0,.03,1.25,256,256)
def house():
    reset(); r=random.Random(5); wood=mat('5a3a28'); dkw=mat('3a241c'); wall=mat('d9c6a0',.9); win=mat('ffb75a',.6,2.2); tile=mat('3d4c63',.5); tile2=mat('52657f',.45); dkt=mat('28333f',.7); cloth=mat('274a78',.9); red=mat('c8412c'); stone=mat('77736e',.9); gold=mat('ffc64a',.25,1.0); green=mat('55703a',.9)
    box((0,0,.12),(5.6,2.4,.24),stone); box((0,0,1.2),(5,2,2.0),wall)
    for x in(-2.5,-1.5,-.5,.5,1.5,2.5): box((x,-1.02,1.2),(.12,.1,2.05),wood)
    for z in(.3,1.5,2.2): box((0,-1.02,z),(5.1,.1,.1),wood)
    for x0 in(-2,-1,1,2):
        box((x0,-1.0,.9),(.84,.05,1.05),win)
        for k in(-.2,.0,.2): box((x0+k,-1.05,.9),(.028,.03,1.05),dkw,bev=0)
        for k in(.6,.9,1.2): box((x0,-1.05,k),(.84,.03,.028),dkw,bev=0)
    box((0,-.99,.95),(.84,.05,1.25),win)
    for k in(-.29,0,.29): box((k,-1.12,1.28),(.27,.03,.5),cloth)
    box((0,-1.14,1.55),(1.05,.05,.05),wood)
    def roof(z0,half,over,rise,depth):
        # Curved sheet with round ribs running down the slope, like fired kawara tiles
        def at(x,t): return Vector((x*(1-.27*t),-depth*(1-t)-.05,z0+rise*(.55*t+.45*t*t)+.34*(abs(x)/half)**3.2*(1-t)**1.3))
        n=int(half*9); m=9; verts=[at(-half+2*half*i/n,j/m) for i in range(n+1) for j in range(m+1)]
        me=bpy.data.meshes.new('r'); me.from_pydata(verts,[],[(i*(m+1)+j,(i+1)*(m+1)+j,(i+1)*(m+1)+j+1,i*(m+1)+j+1) for i in range(n) for j in range(m)]); o=bpy.data.objects.new('r',me); S.collection.objects.link(o); fin(o,dkt,True); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.09
        for i in range(n+1):
            x=-half+2*half*i/n; pts=[at(x,j/7)+Vector((0,-.02,.05)) for j in range(8)]; tube(pts,.062,tile if i%3 else tile2,.05)
            for j in range(1,7): e=pts[j]; ball(e,(.07,.028,.066),tile2,(math.radians(-35),0,0),2)
            ball(pts[0]+Vector((0,-.03,0)),(.078,.03,.078),tile2,sub=2)
        tube([at(-half+2*half*i/12,0)+Vector((0,.02,-.07)) for i in range(13)],.05,wood)
        top=half*.73; tube([(-top-.1,0,z0+rise+.24),(-top*.6,0,z0+rise+.10),(0,0,z0+rise+.07),(top*.6,0,z0+rise+.10),(top+.1,0,z0+rise+.24)],.12,tile2)
        for k in(-.07,.07): tube([(-top,-.1,z0+rise+.17+k),(0,-.1,z0+rise+.06+k),(top,-.1,z0+rise+.17+k)],.022,tile)
        for q in(-1,1): tube([(q*(top+.02),-.05,z0+rise+.2),(q*(top+.2),-.05,z0+rise+.34),(q*(top+.13),-.05,z0+rise+.52)],.085,tile2,.02)
    roof(2.25,3.25,0,.85,1.75); box((0,.3,3.35),(2.6,1.2,.9),wall)
    for x0 in(-.8,0,.8): box((x0,-.32,3.4),(.5,.05,.55),win); box((x0,-.36,3.4),(.03,.03,.55),dkw); box((x0,-.36,3.4),(.5,.03,.03),dkw)
    roof(3.8,1.95,0,.75,1.25)
    tube([(-2.45,-1.1,.35),(-2.28,-1.1,.8),(-2.4,-1.1,1.15),(-2.12,-1.1,1.6),(-2.2,-1.1,2.1)],.03,gold); tube([(-2.28,-1.1,.8),(-2.0,-1.1,.95),(-1.85,-1.1,1.4)],.022,gold); tube([(-2.4,-1.1,1.15),(-2.62,-1.1,1.5)],.02,gold)
    for s in(-1,1):
        for k in range(6): t=-1+2*k/5; ball((s*1.5,-1.35,1.92+t*.2),(.19*math.sqrt(1-(t*.7)**2),)*2+(.045,),mat('ff6a35',.8,1.8))
    for i in range(26): x=r.choice([-1,1])*r.uniform(2.2,2.95); ball((x,-1.25,.2+r.random()*.35),r.uniform(.1,.2),green,sub=2)
    render('house',0,2.4,7.2,1024,720,.12)
def cat():
    """Elara sits side-on with her head turned to the viewer. One blended body, seal points painted by position."""
    reset(); bod=mat('ffffff',.85); parts=[]
    def b(p,q,rot=(0,0,0)): parts.append(ball(p,q,bod,rot,4)); return parts[-1]
    def t(pts,r,r2=None):
        o=tube(pts,r,bod,r2); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.convert(target='MESH'); parts.append(bpy.context.object)
    b((-.17,0,.23),(.25,.2,.225)); b((-.05,0,.40),(.20,.165,.25),(0,.42,0)); b((.08,0,.55),(.135,.125,.2),(0,.25,0)); b((-.14,-.13,.16),(.17,.09,.15))
    b((.13,-.04,.82),(.185,.165,.16)); b((.145,-.17,.775),(.082,.075,.062)); b((.05,-.10,.78),(.07,.06,.05)); b((.23,-.10,.78),(.07,.06,.05))
    t([(.09,-.07,.48),(.135,-.08,.27),(.14,-.08,.05)],.062,.042); t([(.13,.06,.48),(.20,.05,.27),(.215,.05,.05)],.06,.04); b((.17,-.10,.035),(.07,.05,.035)); b((.245,.04,.035),(.065,.045,.035)); b((-.02,-.17,.035),(.10,.05,.035))
    for q in(-1,1):
        bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=.082,radius2=.008,depth=.21,location=(.13+q*.115,-.03,1.0),rotation=(.12,q*.36,0)); o=bpy.context.object; o.scale=(1,.5,1); parts.append(o)
    t([(-.36,.02,.10),(-.52,.0,.05),(-.60,-.14,.045),(-.42,-.26,.045),(-.18,-.27,.04)],.05,.03)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in parts]; o=bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    q=o.modifiers.new('r','REMESH'); q.mode='VOXEL'; q.voxel_size=.0095; q.use_smooth_shade=True; q=o.modifiers.new('s','SMOOTH'); q.iterations=7; q.factor=.6
    bpy.ops.object.modifier_apply(modifier='r'); bpy.ops.object.modifier_apply(modifier='s'); me=o.data; me.materials.clear()
    pts=[((.145,-.19,.79),.085,.15),((.02,-.03,1.04),.10,.17),((.245,-.03,1.04),.10,.17),((.15,-.08,.04),.13,.27),((.225,.05,.04),.13,.27),((-.02,-.18,.03),.07,.17),((-.56,-.05,.05),.18,.30),((-.40,-.26,.05),.14,.24),((-.2,-.27,.04),.12,.17)]
    ca=me.color_attributes.new('c','FLOAT_COLOR','POINT'); lin=lambda h:Vector([(int(h[i:i+2],16)/255)**2.2 for i in(0,2,4)]); A,B,C=lin('f1e3cd'),lin('38261f'),lin('c9ad8c')
    for i,v in enumerate(me.vertices):
        k=max(min(1,max(0,(r1-(v.co-Vector(c)).length)/(r1-r0))) for c,r0,r1 in pts); k=k*k*(3-2*k); sh=min(1,max(0,(.45-v.co.x*1.2-v.co.z*.55)))*.55; ca.data[i].color=(*(A.lerp(C,sh)).lerp(B,k),1)
    m=mat('ffffff',.85); nt=m.node_tree; a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; nt.links.new(a.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color']); me.materials.append(m)
    blue=mat('2f9dff',.1,.9); blk=mat('07070c',.2); white=mat('ffffff',.1,1); line=mat('241712')
    for q in(-1,1):
        x=.142+q*.074; ball((x,-.176,.845),(.040,.026,.036),line); ball((x,-.186,.845),(.034,.024,.031),blue); ball((x,-.207,.845),(.012,.007,.026),blk); ball((x-.012,-.212,.857),.007,white)
        for k in(-1,0,1): tube([(.145+q*.05,-.235,.765),(.145+q*.17,-.24,.768+k*.022),(.145+q*.27,-.20,.755+k*.05)],.0028,white,.0012)
    ball((.146,-.245,.795),(.018,.010,.012),mat('9b6a66')); 
    tube([(.02,-.10,.655),(.10,-.155,.635),(.19,-.12,.65)],.017,mat('d9482f')); ball((.12,-.165,.615),.024,mat('ffc64a',.25,.1,.6))
    render('cat',-.1,.53,1.18,384,384)
jobs={'gold':lambda:ore('gold','ffb928',.75,.28,1),'copper':lambda:ore('copper','e0773a',.6,.35,2),'silver':lambda:ore('silver','cfdcec',.7,.25,5),'amethyst':amethyst,'lantern':lantern,'house':house,'cat':cat}
for k in only or jobs: jobs[k]()
