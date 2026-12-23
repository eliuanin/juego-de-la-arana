"""Pinta la textura, pone el esqueleto y anima el sapo. Exporta sapo.glb y sapo.blend.
Uso: python3 animar.py sapo_base.blend cuerpo.npz carpeta_salida
(sapo_base.blend y cuerpo.npz los arman escena.py y cuerpo.py)"""
import bpy, numpy as np, math, sys, os
from mathutils import Vector, Matrix, Quaternion
from scipy.ndimage import distance_transform_edt, gaussian_filter
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import cuerpo as C
base,npz,sal=sys.argv[1:4]; TAM=2048; os.makedirs(sal,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=base); S=bpy.context.scene; S.render.fps=30
for o in list(bpy.data.collections['Terrario_provisorio'].objects): bpy.data.objects.remove(o)
bpy.data.collections.remove(bpy.data.collections['Terrario_provisorio'])
O=S.objects
def solo(*os_):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active=os_[0]
for o in list(O): solo(o); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def verts(o): p=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',p); return p.reshape(-1,3)

# ---------- textura ----------
FRANJA=.03     # abajo, muestras de color liso para todo lo que no es piel
piel=O['Sapo']; solo(piel); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.0012); bpy.ops.object.mode_set(mode='OBJECT')
uv=piel.data.uv_layers.active; u=np.empty(len(uv.data)*2,np.float32); uv.data.foreach_get('uv',u); u=u.reshape(-1,2); u[:,1]=FRANJA+u[:,1]*(1-FRANJA); uv.data.foreach_set('uv',u.ravel()); uv.name='UVMap'
S.render.engine='CYCLES'; S.cycles.samples=1; S.render.bake.margin=0
hor=bpy.data.materials.new('hornear'); hor.use_nodes=True; nt=hor.node_tree; nt.nodes.clear(); at=nt.nodes.new('ShaderNodeAttribute'); em=nt.nodes.new('ShaderNodeEmission'); ou=nt.nodes.new('ShaderNodeOutputMaterial'); ti=nt.nodes.new('ShaderNodeTexImage'); nt.links.new(at.outputs['Vector'],em.inputs[0]); nt.links.new(em.outputs[0],ou.inputs[0]); nt.nodes.active=ti
piel.data.attributes['campos3'].data.foreach_get('vector',c3:=np.empty(len(piel.data.vertices)*3,np.float32)); c3[2::3]=1; piel.data.attributes['campos3'].data.foreach_set('vector',c3)
piel.data.materials.clear(); piel.data.materials.append(hor); solo(piel); F=[]
for n in('campos','campos2','campos3'):
    im=bpy.data.images.new('t_'+n,TAM,TAM,float_buffer=True); im.colorspace_settings.name='Non-Color'; ti.image=im; at.attribute_name=n; bpy.ops.object.bake(type='EMIT',margin=0); a=np.empty(TAM*TAM*4,np.float32); im.pixels.foreach_get(a); F.append(a.reshape(TAM,TAM,4)); bpy.data.images.remove(im)
pi,ma,mu=[F[0][...,k] for k in range(3)]; pa,gr,al=[F[1][...,k] for k in range(3)]; ve,bo,mk=[F[2][...,k] for k in range(3)]; mk=mk>.5; print('textura usada',mk.mean())
hexc=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],np.float32)/255
rg=np.random.default_rng(2); nz=gaussian_filter(rg.standard_normal((TAM,TAM)).astype(np.float32),5,mode='wrap'); nz/=nz.std()
clase=np.select([mu+.02*nz>0,pi+.012*nz>0,pa+.012*nz>0,ma+.015*nz>0],[4,3,2,1],0)
T=np.array([hexc(x) for x in('7d7f42','c98f35','e6d3a0','aaa89c','8da44a')])[clase]
T[clase==3]*=(1+.16*np.clip(al,-.5,.6))[clase==3][:,None]
v=(clase<3)&(ve>.42); T[v]=T[v]*.78+hexc('f2e2a8')*.22
TIN=hexc('1b1d24'); ln=np.zeros((TAM,TAM),np.float32)
ln=np.maximum(ln,((clase==3)&(gr<.05+.012*nz))*1.); ln=np.maximum(ln,((clase<3)&(np.abs(ve-.14)<.05))*.65)
b=np.zeros((TAM,TAM),bool)
for e in(0,1): d=(np.roll(clase,1,e)!=clase)&np.roll(mk,1,e)&mk; b|=d|np.roll(d,-1,e)
ln=np.maximum(ln,b*.75)
m=(clase==4)&(rg.random((TAM,TAM))<.006); m|=np.roll(m,1,0)|np.roll(m,2,0)|np.roll(m,1,1); ln=np.maximum(ln,m*(clase==4)*.6)
ln=gaussian_filter(ln,.6)[...,None]; T=T*(1-ln)+TIN*ln; T[bo>0]=hexc('43191f')
ix=distance_transform_edt(~mk,return_distances=False,return_indices=True); T=T[ix[0],ix[1]]
LISO={'ojo_dorado':'f4bb35','pupila':'17151c','lengua':'c25a52','madera':'824a30','cuero':'f3e5bf','hierro':'4b4a55','soga':'e6c878','papel':'fdf7e6','tinta':'22202a'}
H=int(TAM*FRANJA*.8); lado=TAM//len(LISO)
for k,h in enumerate(LISO.values()): T[:H,k*lado:(k+1)*lado]=hexc(h)
img=bpy.data.images.new('sapo_pintura',TAM,TAM); q=np.ones((TAM,TAM,4),np.float32); q[...,:3]=np.clip(T,0,1); img.pixels.foreach_set(q.ravel()); img.filepath_raw=sal+'/sapo_pintura.png'; img.file_format='PNG'; img.save(); img.pack()
def matt(n):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.85; i=t.nodes.new('ShaderNodeTexImage'); i.image=img; t.links.new(i.outputs[0],b.inputs['Base Color']); return m
for o in O:
    if o is piel: continue
    k=list(LISO).index(o.data.materials[0].name.split('.')[0])
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    l=o.data.uv_layers.new(name='UVMap'); l.data.foreach_set('uv',np.tile(np.float32([(k+.5)*lado/TAM,H*.5/TAM]),len(l.data)))

# ---------- huesos: nombre, cabeza, punta, padre ----------  (L = +X, el costado de piedra)
HU=[('raiz',(0,0,0),(0,0,.6),None),('cadera',(0,.5,1.0),(0,.45,2.2),'raiz'),('pecho',(0,.45,2.2),(0,.1,3.6),'cadera'),('cabeza',(0,.05,3.75),(0,-.6,4.9),'pecho'),('mandibula',(0,.05,3.72),(0,-1.9,3.72),'cabeza'),
 ('lengua',(0,-.95,3.93),(0,-2.05,3.93),'mandibula'),('tambor',(0,-3.95,0),(0,-3.95,1.6),'raiz')]
for s,x in(('L',1),('R',-1)):
    HU+=[('brazo_'+s,(2.0*x,-.45,3.3),(2.65*x,-2.05,2.55),'pecho'),('antebrazo_'+s,(2.65*x,-2.05,2.55),(1.3*x,-3.15,1.98),'brazo_'+s),('mano_'+s,(1.3*x,-3.15,1.98),(1.15*x,-4.0,1.75),'antebrazo_'+s),
         ('muslo_'+s,(1.95*x,1.05,1.2),(3.3*x,-.75,1.28),'cadera'),('pantorrilla_'+s,(3.3*x,-.75,1.28),(3.2*x,.75,.43),'muslo_'+s),('pie_'+s,(3.2*x,.75,.43),(3.45*x,-2.3,.15),'raiz'),('ojo_'+s,tuple(C.OJO*[x,1,1]),tuple(C.OJO*[x,1,1]+[0,-.5,0]),'cabeza')]
pv=verts(O['Papeles']).reshape(-1,32,3); bv=verts(O['Borlas']).reshape(5,-1,3)
for k,p in enumerate(pv): a=p[[0,1,4,5]].mean(0)+[0,0,.02]; HU.append((f'papel_{k:02d}',tuple(a),tuple(a-[0,0,.8]),'tambor' if k<8 else 'pecho'))
for k,p in enumerate(bv): a=p[p[:,2]>p[:,2].max()-.08].mean(0); HU.append((f'borla_{k}',tuple(a),tuple(a-[0,0,.7]),'pecho'))
ad=bpy.data.armatures.new('esqueleto'); arm=bpy.data.objects.new('sapo',ad); S.collection.objects.link(arm); solo(arm); bpy.ops.object.mode_set(mode='EDIT')
for n,a,b,p in HU:
    e=ad.edit_bones.new(n); e.head=a; e.tail=b; e.align_roll(Vector((0,1,0)) if abs(b[2]-a[2])>.5*(Vector(b)-Vector(a)).length else Vector((0,0,1)))
    if p: e.parent=ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
# ---------- pesos: cada vértice sigue a la parte del cuerpo de la que salió ----------
def cap(p,a,b,ra,rb): a,b=np.array(a),np.array(b); w=b-a; t=np.clip((p-a)@w/(w@w),0,1); return np.linalg.norm(p-a-t[:,None]*w,axis=1)-(ra+(rb-ra)*t)
def elip(p,c,r): q=(p-c)/r; k0=np.linalg.norm(q,axis=1); k1=np.linalg.norm(q/r,axis=1); return k0*(k0-1)/np.maximum(k1,1e-4)
def paso(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def torso(p): return np.minimum(np.minimum(elip(p,[0,.2,1.7],np.array([3,2.5,1.85])),elip(p,[0,.75,3.05],np.array([2.15,1.75,1.45]))),elip(p,[0,-.35,2.35],np.array([2.5,2.1,1.55])))
def pesos(p,suave=.06):
    x,y,z=p.T; D={'torso':torso(p)-.03}
    D['cab']=np.min([elip(p,[0,-.6,4.4],np.array([1.95,1.5,.82])),elip(p,[0,-1.2,4.25],np.array([1.5,1.1,.6])),elip(p,[0,-.8,3.75],np.array([1.85,1.42,.72]))]+[f for s in(-1,1) for f in(elip(p,[s*1.6,-.05,4.72],np.array([.52,.95,.42])),cap(p,(s*1.0,-.95,4.95),(s*1.12,-1.2,5.0),.58,.55),cap(p,(s*.45,-1.7,5.03),(s*1.42,-1.2,5.5),.18,.17))],0)
    for s,k in(('L',1),('R',-1)):
        D['brazo_'+s]=cap(p,(2.0*k,-.45,3.3),(2.65*k,-2.05,2.55),.86,.52); D['antebrazo_'+s]=cap(p,(2.65*k,-2.05,2.55),(1.3*k,-3.15,1.98),.5,.32); D['mano_'+s]=np.minimum(cap(p,(1.18*k,-3.3,1.88),(1.15*k,-3.95,1.75),.38,.3),cap(p,(.65*k,-3.75,1.74),(1.6*k,-3.7,1.74),.2,.2))
        D['muslo_'+s]=cap(p,(1.95*k,1.05,1.2),(3.3*k,-.75,1.3),1.15,.82); D['pantorrilla_'+s]=cap(p,(3.35*k,-.7,1.25),(3.2*k,.75,.45),.66,.42); D['pie_'+s]=np.minimum(cap(p,(3.2*k,.75,.42),(3.45*k,-1.1,.26),.42,.3),cap(p,(3.45*k,-1.1,.2),(3.45*k,-2.4,.13),.5,.65))
    n=list(D); A=np.stack([np.maximum(D[k],-.12) for k in n]); W=np.exp(-(A-A.min(0))/suave); W[W<.03]=0; W/=W.sum(0); R=dict(zip(n,W)); out={k:v for k,v in R.items() if k not in('torso','cab')}
    t=paso(z,1.6,2.9); out['cadera']=R['torso']*(1-t); out['pecho']=R['torso']*t
    zb=4.0+.035*x**2; an=.04+.75*paso(y,-.35,.5); j=paso(zb-z,-an,an)*paso(z,2.95,3.45); out['mandibula']=R['cab']*j; out['cabeza']=R['cab']*(1-j)
    return out
def poner(o,W):
    for n,w in W.items():
        if not np.any(w>.004): continue
        g=o.vertex_groups.new(name=n); w=np.round(w,3)
        for val in np.unique(w[w>.004]): g.add(np.nonzero(w==val)[0].tolist(),float(val),'REPLACE')
W=pesos(verts(piel)); n=len(piel.data.vertices); ar=np.empty(len(piel.data.edges)*2,np.int32); piel.data.edges.foreach_get('vertices',ar); ar=ar.reshape(-1,2)
nom=list(W); A=np.stack([W[k] for k in nom],1); dura=verts(piel); dura=(dura[:,1]<-.2)&(np.abs(dura[:,2]-4)<.6)   # los labios no se mezclan
gd=np.bincount(ar.ravel(),minlength=n)
for _ in range(14):      # suaviza por la superficie, así no se pegan partes que solo están cerca
    B=np.stack([np.bincount(ar[:,0],A[ar[:,1],k],n)+np.bincount(ar[:,1],A[ar[:,0],k],n) for k in range(len(nom))],1)/np.maximum(gd,1)[:,None]; A=np.where(dura[:,None],A,.5*A+.5*B)
poner(piel,{k:A[:,i] for i,k in enumerate(nom)})
p=verts(O['Shimenawa']); t=paso(p[:,2],1.6,2.9); poner(O['Shimenawa'],{'cadera':1-t,'pecho':t})
for n,pre,k in(('Papeles','papel_%02d',len(pv)),('Borlas','borla_%d',5)):
    o=O[n]; c=len(o.data.vertices)//k; poner(o,{pre%i:(np.arange(len(o.data.vertices))//c==i)*1. for i in range(k)})
for n in[o.name for o in O if o.name.startswith('Tambor') or o.name=='Soga_tambor']: poner(O[n],{'tambor':np.ones(len(O[n].data.vertices))})
poner(O['Lengua'],{'lengua':np.ones(len(O['Lengua'].data.vertices))})
for s,a in(('L','I'),('R','D')):
    for n in('Ojo_','Pupila_'): poner(O[n+a],{'ojo_'+s:np.ones(len(O[n+a].data.vertices))})
for nom,partes in(('piel',['Sapo','Lengua']),('ojos',['Ojo_I','Ojo_D','Pupila_I','Pupila_D']),('tambor',['Tambor_madera','Tambor_cuero','Tambor_aro','Tambor_clavos','Tambor_emblema','Soga_tambor']),('adornos',['Shimenawa','Papeles','Borlas'])):
    L=[O[x] for x in partes]
    for o in L:
        for a in[a.name for a in o.data.attributes if a.name.startswith('campos') or a.name=='Color']: o.data.attributes.remove(o.data.attributes[a])
        o.data.materials.clear()
    solo(*L)
    if len(L)>1: bpy.ops.object.join()
    o=L[0]; o.name=o.data.name=nom; o.data.materials.append(matt(nom)); o.data.polygons.foreach_set('material_index',np.zeros(len(o.data.polygons),np.int32)); o.parent=arm; md=o.modifiers.new('esqueleto','ARMATURE'); md.object=arm
    bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)
mv=[m for m in bpy.data.materials if m.users==0]; [bpy.data.materials.remove(m) for m in mv]

# ---------- animaciones ----------
RE={b.name:b.matrix_local.copy() for b in ad.bones}; PA={b.name:(b.parent.name if b.parent else None) for b in ad.bones}; ORD=[b.name for b in ad.bones]; LAR={b.name:b.length for b in ad.bones}
def curva(cl):
    """cl: (cuadro, valor, entrada) con entrada 's' suave, 'a' acelera, 'f' frena"""
    def f(t):
        if t<=cl[0][0]: return np.array(cl[0][1],float)
        for (a,x,_),(b,y,m) in zip(cl,cl[1:]):
            if t<=b: k=(t-a)/(b-a); k={'s':k*k*(3-2*k),'a':k**2.2,'f':1-(1-k)**2.4}[m]; return np.array(x,float)*(1-k)+np.array(y,float)*k
        return np.array(cl[-1][1],float)
    return f
def giro(M,rx=0,ry=0,rz=0,mov=(0,0,0)):
    """gira en ejes del mundo alrededor del nacimiento del hueso"""
    c=M.translation.copy(); return Matrix.Translation(c+Vector(mov))@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X')@Matrix.Translation(-c)@M
def apuntar(M,cab,dirr):
    y=(M.to_3x3()@Vector((0,1,0))).normalized(); R=y.rotation_difference(Vector(dirr).normalized()).to_matrix()@M.to_3x3(); N=R.to_4x4(); N.translation=cab; return N
def dos_huesos(P,a,b,desde,meta,polo):
    la,lb=LAR[a],LAR[b]; d=Vector(meta)-desde; L=min(d.length,(la+lb)*.995); u=d.normalized(); c=(la*la+L*L-lb*lb)/(2*la*L); h=la*math.sqrt(max(0,1-c*c)); pl=Vector(polo)-Vector(polo).dot(u)*u; codo=desde+u*la*c+pl.normalized()*h
    P[a]=apuntar(P[a],desde,codo-desde); P[b]=apuntar(P[b],codo,desde+u*L-codo); return desde+u*L
def pose(e):
    """arma la pose de todos los huesos a partir de unos pocos valores"""
    P={}
    def hijo(n): P[n]=P[PA[n]]@RE[PA[n]].inverted()@RE[n]; return P[n]
    P['raiz']=RE['raiz'].copy()
    P['cadera']=giro(hijo('cadera'),rx=e['cad_x'],mov=e['cad']); P['cadera']=P['cadera']@Matrix.Diagonal((1+e['aire']*.3,1,1+e['aire']*.3,1))
    P['pecho']=giro(hijo('pecho'),rx=e['pecho'][0],ry=e['pecho'][1],rz=e['pecho'][2])
    P['cabeza']=giro(hijo('cabeza'),rx=e['cab'][0]-e['pecho'][0]-e['cad_x'],ry=e['cab'][1]-e['pecho'][1],rz=e['cab'][2]-e['pecho'][2])   # la mirada no se mueve
    P['mandibula']=giro(hijo('mandibula'),rx=e['boca'])@Matrix.Diagonal((1+e['papada'],1+e['papada']*.5,1+e['papada'],1)); hijo('lengua')
    P['tambor']=hijo('tambor')@Matrix.Diagonal((1+e['tam']*.4,1-e['tam'],1+e['tam']*.4,1))
    for s,x in(('L',1),('R',-1)):
        hijo('ojo_'+s)
        dx,dy,dz,inc=e['mano_'+s]; m=Vector(RE['mano_'+s].translation)+Vector((dx*x,dy,dz-e['tam']*1.6*(dz<.05)))
        for n in('brazo_','antebrazo_'): hijo(n+s)
        f=dos_huesos(P,'brazo_'+s,'antebrazo_'+s,P['brazo_'+s].translation.copy(),m,(x*.9,.25,-.35)); P['mano_'+s]=RE['mano_'+s].copy(); P['mano_'+s].translation=f; P['mano_'+s]=giro(P['mano_'+s],rx=inc)
        P['pie_'+s]=RE['pie_'+s].copy(); hijo('muslo_'+s); hijo('pantorrilla_'+s); r=RE['pantorrilla_'+s].translation-(RE['muslo_'+s].translation+RE['pie_'+s].translation)/2; dos_huesos(P,'muslo_'+s,'pantorrilla_'+s,P['muslo_'+s].translation.copy(),RE['pie_'+s].translation,r)
    for i,n in enumerate([n for n in ORD if n.startswith(('papel','borla'))]):
        c=RE[n].translation; o=(c-Vector((0,-3.95 if PA[n]=='tambor' else .35,c.z))).normalized(); a=e['viento'](i)+e['vuelo'](i)*(1 if n[0]=='p' else .5); eje=Vector((0,0,1)).cross(o); M=hijo(n); t=M.translation.copy()
        P[n]=Matrix.Translation(t)@Matrix.Rotation(-a,4,eje)@Matrix.Translation(-t)@M
    return P
QU=dict(cad_x=0,cad=(0,0,0),aire=0,pecho=(0,0,0),cab=(0,0,0),boca=0,papada=0,tam=0,mano_L=(0,0,0,0),mano_R=(0,0,0,0),viento=lambda i:0,vuelo=lambda i:0)
def respira(t,T): w=2*math.pi*t/T; return dict(aire=.035*(.5-.5*math.cos(w)),cad=(0,0,.02-.02*math.cos(w)),papada=.03*(.5-.5*math.cos(w*3)),viento=lambda i:.05*math.sin(w+i*1.7)+.025*math.sin(2*w+i))
def e_reposo(t):
    e=dict(QU); e.update(respira(t,90)); a=e['aire']/.035; e['pecho']=(-.015*a,0,0); e['cab']=(-.012*a,0,0); e['boca']=.02*a; return e
def golpe_de(tiempo,fuerza):
    """el tambor cede y rebota; los papeles vuelan"""
    def f(t):
        d=t-tiempo
        if d<0: return 0,lambda i:0
        return fuerza*.09*math.exp(-d/4)*math.cos(d*1.25),lambda i:fuerza*(1.15 if i<8 else .5)*(1-math.exp(-(d+.6)/1.1))*math.exp(-d/8)*math.cos(d*.42+.2*math.sin(i*2.3))
    return f
def mezclar(e,t,T): r=respira(t,T); e['viento']=r['viento']; e['papada']=r['papada']; return e
ALTA=(1.3,1.0,3.2,-.95)
IMP1=30; N1=66
kL=curva([(0,(0,0,0,0),'s'),(5,(0,.05,-.03,0),'s'),(20,ALTA,'s'),(26,(1.35,1.12,3.3,-1.05),'s'),(IMP1,(-.35,-.25,-.03,.12),'a'),(38,(-.35,-.25,0,.05),'s'),(44,(-.2,-.1,.5,-.25),'s'),(56,(0,0,0,0),'s')])
kP=curva([(0,(0,0,0),'s'),(20,(-.1,-.07,.14),'s'),(26,(-.13,-.08,.16),'s'),(IMP1,(.17,.07,-.13),'a'),(40,(.13,.04,-.09),'s'),(60,(0,0,0),'s')])
kC=curva([(0,(0,0,0),'s'),(24,(0,.08,.12),'s'),(IMP1,(0,-.08,-.17),'a'),(36,(0,-.05,-.12),'s'),(60,(0,0,0),'s')])
kB=curva([(0,.0,'s'),(24,-.03,'s'),(IMP1,.16,'a'),(42,.05,'s'),(60,0,'s')])
g1=golpe_de(IMP1,1.)
def e_golpe(t): e=mezclar(dict(QU),t,N1); e.update(mano_L=kL(t),pecho=kP(t),cad=kC(t),boca=kB(t)); e['cab']=np.array(kP(t))*[.35,.3,0]; e['tam'],e['vuelo']=g1(t); return e
IMP2=42; N2=86
kD=curva([(0,(0,0,0,0),'s'),(6,(0,.05,-.03,0),'s'),(30,ALTA,'s'),(38,(1.4,1.15,3.35,-1.1),'s'),(IMP2,(-.12,-.2,-.03,.12),'a'),(54,(-.12,-.2,0,.05),'s'),(62,(0,0,.35,-.2),'s'),(74,(0,0,0,0),'s')])
kQ=curva([(0,(0,0,0),'s'),(30,(-.2,0,0),'s'),(38,(-.24,0,0),'s'),(IMP2,(.27,0,0),'a'),(56,(.2,0,0),'s'),(80,(0,0,0),'s')])
kE=curva([(0,(0,0,0),'s'),(30,(0,.12,.22),'s'),(38,(0,.14,.25),'s'),(IMP2,(0,-.12,-.27),'a'),(52,(0,-.08,-.2),'s'),(80,(0,0,0),'s')])
kF=curva([(0,0,'s'),(34,-.03,'s'),(IMP2,.3,'a'),(58,.12,'s'),(80,0,'s')])
g2=golpe_de(IMP2,1.5)
def e_doble(t): e=mezclar(dict(QU),t,N2); e.update(mano_L=kD(t),mano_R=kD(t),pecho=kQ(t),cad=kE(t),boca=kF(t)); e['cab']=np.array(kQ(t))*[.3,0,0]; e['tam'],e['vuelo']=g2(t); return e
arm.animation_data_create()
for pb in arm.pose.bones: pb.rotation_mode='QUATERNION'
for nom,f,n in(('reposo',e_reposo,90),('golpe_tambor',e_golpe,N1),('golpe_doble',e_doble,N2)):
    ac=bpy.data.actions.new(nom); ac.use_fake_user=True; arm.animation_data.action=ac; ant={}
    for t in range(n+1):
        P=pose(f(t%n if nom=='reposo' else t))
        for b in ORD:
            r=RE[PA[b]].inverted()@RE[b] if PA[b] else RE[b]; B=r.inverted()@((P[PA[b]].inverted()@P[b]) if PA[b] else P[b]); l,q,s=B.decompose()
            if b in ant and ant[b].dot(q)<0: q=-q
            ant[b]=q; pb=arm.pose.bones[b]; pb.location,pb.rotation_quaternion,pb.scale=l,q,s
            for c in('location','rotation_quaternion','scale'): pb.keyframe_insert(c,frame=t,group=b)
    tr=arm.animation_data.nla_tracks.new(); tr.name=nom; tr.strips.new(nom,0,ac); tr.mute=True
arm.animation_data.action=bpy.data.actions['reposo']; S.frame_set(0); S.frame_end=90
tri=0
for o in O:
    if o.type=='MESH': o.data.calc_loop_triangles(); tri+=len(o.data.loop_triangles)
print('TRIS',tri,'HUESOS',len(ORD))
bpy.ops.wm.save_as_mainfile(filepath=sal+'/sapo.blend',compress=True)
bpy.ops.export_scene.gltf(filepath=sal+'/sapo.glb',export_format='GLB',export_animation_mode='ACTIONS',export_force_sampling=True,export_image_format='JPEG',export_jpeg_quality=92,export_optimize_animation_size=True,export_def_bones=False,export_yup=True)
