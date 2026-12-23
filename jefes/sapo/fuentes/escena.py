"""Arma el sapo con tambor, soga y papeles en Blender.
Uso: python3 escena.py cuerpo.npz carpeta_salida"""
import bpy, numpy as np, math, sys, os
from mathutils import Vector, Matrix
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import cuerpo as C
ent,sal=sys.argv[1:3]
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
q=np.load(ent); D,T=q['D'],q['T']
def rgb(h): return tuple((int(h[i:i+2],16)/255)**2.2 for i in(0,2,4))+(1,)
def mat(n,h=None):
    m=bpy.data.materials.get(n)
    if m: return m
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.85
    if h: b.inputs['Base Color'].default_value=rgb(h); m.diffuse_color=rgb(h)
    return m
def malla(n,v,f,idx,m,suave=True):
    me=bpy.data.meshes.new(n)
    if isinstance(f,np.ndarray):
        me.vertices.add(len(v)); me.vertices.foreach_set('co',np.asarray(v,np.float32).ravel()); me.loops.add(f.size); me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32))
        me.polygons.add(len(f)); me.polygons.foreach_set('loop_start',np.arange(0,f.size,f.shape[1],dtype=np.int32)); me.update(calc_edges=True)
    else: me.from_pydata([tuple(x) for x in v],[],f)
    me.validate(); o=bpy.data.objects.new(n,me); S.collection.objects.link(o); o.pass_index=idx; me.materials.append(m)
    me.polygons.foreach_set('use_smooth',[suave]*len(me.polygons)); return o
def torno(n,perfil,c,idx,m,seg=56,suave=True):
    v=[];f=[];k=len(perfil)
    for i in range(seg):
        a=2*math.pi*i/seg; v+=[(c[0]+r*math.cos(a),c[1]+r*math.sin(a),c[2]+z) for r,z in perfil]
    for i in range(seg):
        for j in range(k-1): a,b=i*k+j,((i+1)%seg)*k+j; f.append((a,b,b+1,a+1))
    return malla(n,v,f,idx,m,suave)
def tubo(pts,rad,lados=8,cerrado=False):
    P=np.array(pts); k=len(P); t=np.roll(P,-1,0)-np.roll(P,1,0) if cerrado else np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]
    u=np.cross(t,[0,0,1.]); u/=np.maximum(np.linalg.norm(u,axis=1)[:,None],1e-5); w=np.cross(u,t); a=np.arange(lados)*2*math.pi/lados; r=np.broadcast_to(rad,(k,))
    v=(P[:,None]+r[:,None,None]*(np.cos(a)[None,:,None]*u[:,None]+np.sin(a)[None,:,None]*w[:,None])).reshape(-1,3)
    f=[(i*lados+j,i*lados+(j+1)%lados,((i+1)%k)*lados+(j+1)%lados,((i+1)%k)*lados+j) for i in range(k if cerrado else k-1) for j in range(lados)]
    if not cerrado: f+=[tuple(range(lados))[::-1],tuple((k-1)*lados+j for j in range(lados))]
    return v,f
def unir(partes):
    V=[];F=[];n=0
    for v,f in partes: V+=[tuple(x) for x in v]; F+=[tuple(i+n for i in c) for c in f]; n+=len(v)
    return V,F
def soga(centro,radio,vueltas):
    """tres cabos trenzados siguiendo una curva cerrada"""
    P=np.array(centro); k=len(P); t=np.roll(P,-1,0)-np.roll(P,1,0); t/=np.linalg.norm(t,axis=1)[:,None]; u=np.cross(t,[0,0,1.]); u/=np.linalg.norm(u,axis=1)[:,None]; w=np.cross(u,t)
    r=np.broadcast_to(radio,(k,)); out=[]
    for c in range(3):
        a=2*math.pi*(vueltas*np.arange(k)/k+c/3); out.append(tubo(P+(r*.5)[:,None]*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w),r*.6,7,True))
    return unir(out)
def shide(p,afuera,lar=.3,anc=.26,n=4,sem=0):
    """papel de ofrenda en zigzag"""
    p=np.array(p,float); a=np.array([afuera[0],afuera[1],0.]); a/=np.linalg.norm(a); l=np.array([-a[1],a[0],0]); r=np.random.default_rng(sem); V=[];F=[]
    for k in range(n):
        x0=(k%2-.5)*anc*.5; z0=-k*lar*.7; fu=.05*k+.03*(k%2); g=r.uniform(-.03,.03)
        e=[(x0-anc/2,z0+.03,fu),(x0+anc/2,z0-.05,fu+g),(x0+anc/2,z0-lar-.05,fu+.05+g),(x0-anc/2,z0-lar+.03,fu+.05)]
        b=len(V)
        for h in(0,.018): V+=[p+l*x+a*(y+h)+np.array([0,0,z]) for x,z,y in e]
        F+=[(b,b+1,b+2,b+3)[::-1],(b+4,b+5,b+6,b+7)]+[(b+i,b+(i+1)%4,b+4+(i+1)%4,b+4+i) for i in range(4)]
    return V,F
# ---- cuerpo
cu=malla('Sapo',q['v'],q['f'],1,mat('sapo_piel'))
bpy.context.view_layer.objects.active=cu; md=cu.modifiers.new('d','DECIMATE'); md.ratio=44000/len(q['f']); bpy.ops.object.modifier_apply(modifier='d'); cu.data.validate()
me=cu.data; n=len(me.vertices); p=np.empty(n*3,np.float32); me.vertices.foreach_get('co',p); p=p.reshape(-1,3); nn=C.grad(D,p)
pi,mu,pa,ma=C.piedra(p),C.musgo(p,nn),C.panza(p),C.mancha(p); gr,ce=C.grieta(p)
dv,iv=C.cKDTree(q['verr'][:,:3]).query(p,k=6); bo_=C.boca(p,q['H']); vr=np.max(1.15-dv/q['verr'][iv,3],1)
for nom,cols in(('campos',(pi,ma,mu)),('campos2',(pa,gr,C.ALT[ce]*8)),('campos3',(vr,bo_,vr*0))):
    me.attributes.new(nom,'FLOAT_VECTOR','POINT').data.foreach_set('vector',np.stack(cols,1).astype(np.float32).ravel())
col=np.tile(rgb('74763c'),(n,1)); col[ma>0]=rgb('c08a35'); col[pa>0]=rgb('d9c48e'); col[pi>0]=rgb('9c9c92'); col[(pi>0)&(gr<.05)]=rgb('4a4b4e'); col[mu>0]=rgb('86a33c'); col[bo_>0]=rgb('4a1c22')
me.color_attributes.new('Color','FLOAT_COLOR','POINT').data.foreach_set('color',col.astype(np.float32).ravel()); me.color_attributes.render_color_index=0
nt=mat('sapo_piel').node_tree; a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Color'; nt.links.new(a.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color'])
# ---- ojos
for s in(-1,1):
    c=Vector(C.OJO*[s,1,1]); 
    for nom,r,i,m in(('Ojo',(C.ROJO,)*3,2,mat('ojo_dorado','f0b92e')),('Pupila',(.24,.05,.14),3,mat('pupila','17151c'))):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16); o=bpy.context.object; o.name=nom+('_D' if s<0 else '_I'); o.pass_index=i; o.data.materials.append(m); bpy.ops.object.shade_smooth()
        dirr=Vector((s*.04,-1,.12)).normalized(); o.scale=r; o.location=c+(dirr*(C.ROJO-.015) if i==3 else Vector())
        if i==3: o.rotation_euler=dirr.to_track_quat('-Y','Z').to_euler()
bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,location=(0,-1.5,3.93)); o=bpy.context.object; o.name='Lengua'; o.scale=(.62,.62,.075); o.pass_index=11; o.data.materials.append(mat('lengua','b4504c')); bpy.ops.object.shade_smooth()
# ---- tambor
DC=np.array([0,-3.95,0]); H=1.6
def rb(z): return 1.22+.2*(1-((z-.86)/.74)**2)
torno('Tambor_madera',[(0,.1),(rb(.12),.12)]+[(rb(z),z) for z in np.linspace(.16,H-.04,12)],DC,4,mat('madera','6b3f28'))
torno('Tambor_cuero',[(0,H),(.6,H),(1.18,H),(1.27,H-.03),(1.3,H-.1),(1.31,H-.27),(1.27,H-.29)],DC,5,mat('cuero','ecdcb4'))
torno('Tambor_aro',[(1.36,.1),(1.44,.12),(1.46,.24),(1.4,.3),(1.3,.3)],DC,6,mat('hierro','35343c'))
t=[]
for k in range(30):
    a=2*math.pi*k/30; d=np.array([math.cos(a),math.sin(a),0]); c=DC+d*1.31+[0,0,H-.17]; t.append(tubo([c-d*.02,c+d*.03,c+d*.065],[.06,.055,.02],8))
malla('Tambor_clavos',*unir(t),6,mat('hierro'))
# emblema: tres comas (mitsudomoe) sobre el cuero
t=[]
for k in range(3):
    th=np.linspace(0,1,22); a0=2*math.pi*k/3; ang=a0+th*2.5; R=.34+.3*th**1.4; w=np.where(th<.12,.17*np.sqrt(np.clip(1-((.12-th)/.12)**2,0,1)),.17*(1-(th-.12)/.88)**.8)+.004
    ce_=np.stack([R*np.cos(ang),R*np.sin(ang)],1); rd=np.stack([np.cos(ang),np.sin(ang)],1); V=[DC+[*x,H+.006] for x in np.concatenate([ce_-rd*w[:,None],ce_+rd*w[:,None]])]
    t.append((V,[(i,i+22,i+23,i+1) for i in range(21)]))
malla('Tambor_emblema',*unir(t),10,mat('tinta','22202a'),False)
# soga y papeles del tambor
A=np.linspace(0,2*math.pi,200,endpoint=False); cur=np.stack([DC[0]+1.49*np.cos(A),DC[1]+1.49*np.sin(A),np.full(200,1.12)],1)
malla('Soga_tambor',*soga(cur,.085,26),7,mat('soga','d8b56a'))
pap=[shide((1.6*math.sin(a),DC[1]-1.6*math.cos(a),1.08),(math.sin(a),-math.cos(a)),.2,.2,4,k) for k,a in enumerate(np.radians([-125,-90,-54,-18,18,54,90,125]))]
# ---- shimenawa en la panza
cur=[]; cyc=.35
for a in np.linspace(0,2*math.pi,360,endpoint=False):
    dx,dy=math.sin(a),-math.cos(a); z=2.62-.34*max(math.cos(a),0)**2+.1*max(-math.cos(a),0); R=np.linspace(.8,3.8,300)
    ix=[(np.array([R*dx,cyc+R*dy,np.full(300,z)]).T-C.O)/C.PASO]; from scipy.ndimage import map_coordinates as mc
    val=mc(T,ix[0].T,order=1,mode='nearest'); r=R[np.argmax(val>0)]+.13; cur.append((r*dx,cyc+r*dy,z))
cur=np.array(cur); fr=np.clip(np.cos(np.linspace(0,2*math.pi,360,endpoint=False)),0,1); gor=.17+.09*fr**2
malla('Shimenawa',*soga(cur,gor,24),7,mat('soga'))
for g in(-58,-34,-11,11,34,58,150,180,210):
    i=int(g%360); c=cur[i]; o=np.array([c[0],c[1]-cyc]); o/=np.linalg.norm(o); pap.append(shide((c[0]+o[0]*.24,c[1]+o[1]*.24,c[2]-.1),o,.27,.25,4,g+400))
malla('Papeles',*unir(pap),8,mat('papel','f6eedb'),False)
bo=[]
for g in(-46,-22,0,22,46):      # borlas de paja
    c=cur[g%360]; o=np.array([c[0],c[1]-cyc,0]); o/=np.linalg.norm(o); b=c+o*.12
    for k in range(7): j=(k-3)*.045; l=np.array([-o[1],o[0],0]); bo.append(tubo([b+l*j*.5+[0,0,-.12],b+l*j+o*.05+[0,0,-.4],b+l*j*2.3+o*.1+[0,0,-.72-.03*(k%2)]],[.035,.04,.012],5))
malla('Borlas',*unir(bo),9,mat('soga'))
tri=0
for o in S.objects: o.data.calc_loop_triangles(); tri+=len(o.data.loop_triangles); print(o.name,len(o.data.loop_triangles))
print('TOTAL',tri)
S['triangulos']=tri
# caras hacia afuera: Godot no dibuja el revés y el borde de tinta depende de esto
import bmesh
for o in S.objects:
    b=bmesh.new(); b.from_mesh(o.data)
    if o.name=='Sapo': dar=b.calc_volume(signed=True)<0
    else: bmesh.ops.recalc_face_normals(b,faces=b.faces); dar=o.name=='Tambor_emblema' and sum(c.normal.z for c in b.faces)<0
    if dar: bmesh.ops.reverse_faces(b,faces=b.faces)
    b.to_mesh(o.data); b.free()
bpy.ops.export_scene.gltf(filepath=sal+'/sapo.glb',export_format='GLB',export_vertex_color='ACTIVE',export_attributes=False)
# ---- fondo que sugiere el terrario
esc=bpy.data.collections.new('Terrario_provisorio'); S.collection.children.link(esc)
def fondo(o): S.collection.objects.unlink(o); esc.objects.link(o)
G=np.linspace(-1,1,161); gx,gy=np.meshgrid(G*17,G*17,indexing='ij'); pp=np.stack([gx.ravel(),gy.ravel(),0*gx.ravel()],1)
char=np.hypot((gx-5.6)/2.7,(gy+2.6)/1.7); lejos=np.clip(np.hypot(gx/5.4,(gy+.7)/5)-1,0,1); gz=lejos*(.35+.3*C.ruido(pp,2.5).reshape(gx.shape))*(np.clip(char-1,0,1))-.35*np.clip(1.15-char,0,.6); pp[:,2]=gz.ravel()
ii=np.arange(161*161).reshape(161,161); F=np.stack([ii[:-1,:-1],ii[1:,:-1],ii[1:,1:],ii[:-1,1:]],-1).reshape(-1,4); fondo(malla('Suelo',pp,F,30,mat('suelo','6b5a3a')))
fondo(torno('Charco',[(0,0),(1,0)],(0,0,0),33,mat('agua','5f8f94'),64)); o=bpy.data.objects['Charco']; o.location=(5.6,-2.6,-.06); o.scale=(2.9,1.9,1)
caj=[]
def caja(a,b):
    a,b=np.array(a),np.array(b); v=[(x,y,z) for x in(a[0],b[0]) for y in(a[1],b[1]) for z in(a[2],b[2])]; caj.append((v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]))
w=.32
for x in(-15,15):
    for y in(-11,11): caja((x-w/2,y-w/2,-1),(x+w/2,y+w/2,13))
    for z in(-1,13): caja((x-w/2,-11,z-w/2),(x+w/2,11,z+w/2))
for z in(-1,13):
    for y in(-11,11): caja((-15,y-w/2,z-w/2),(15,y+w/2,z+w/2))
fondo(malla('Marco_vidrio',*unir(caj),31,mat('marco','2f3a3c'),False))
r=np.random.default_rng(5)
for k,(x,y,e) in enumerate([(-6.3,1.8,1.0),(-7.6,.9,.6),(7.2,3.2,1.25),(3.2,-4.7,.42),(-5.4,-3.2,.38),(8.6,1.9,.6)]):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4,location=(x,y,e*.2)); o=bpy.context.object; o.name=f'Roca_{k}'; o.pass_index=32; o.data.materials.append(mat('roca','8f8f88')); bpy.ops.object.shade_smooth()
    P=np.array([v.co for v in o.data.vertices]); P=P*(1+.16*C.ruido(P,.8,k*3))[:,None]; o.data.vertices.foreach_set('co',P.astype(np.float32).ravel()); o.scale=(e*1.35,e,e*.75)
    for c in list(o.users_collection): c.objects.unlink(o)
    esc.objects.link(o)
bpy.ops.wm.save_as_mainfile(filepath=sal+'/sapo.blend',compress=True)
