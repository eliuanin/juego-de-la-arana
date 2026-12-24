"""Rehace animaciones sin tocar malla, textura ni esqueleto. Las poses se cambian en escorpion_anim.py.
Abre escorpion.blend, vuelve a poner las claves de las animaciones pedidas, guarda el .blend y pasa solo esas
animaciones a escorpion.glb (lo demás del archivo queda igual). Después copiar el .glb a juego/jefes/escorpion/.
Uso: python escorpion_reanimar.py aguijonazo pinzazo ...   (necesita pip install bpy numpy)"""
import bpy,sys,os,json,struct,tempfile,numpy as np
from mathutils import Matrix,Vector
F=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,F);import escorpion_modelo as M, escorpion_anim as AN
RAIZ=os.path.dirname(F);BLEND=RAIZ+'/escorpion.blend';GLB=RAIZ+'/escorpion.glb';pedidas=sys.argv[1:]
bpy.ops.wm.open_mainfile(filepath=BLEND)
sc=bpy.context.scene;arm=bpy.data.objects['escorpion'];ad=arm.data;pb=arm.pose.bones
R0={b.name:b.matrix_local.to_3x3() for b in ad.bones};PAD={b.name:(b.parent.name if b.parent else None) for b in ad.bones}
PIES=[k+'_'+s for k in M.PATAS for s in 'LR'];prev={}
# las mismas cuentas que escorpion_export.py
def marco(y,z):
    y=Vector(y).normalized();z=Vector(z);x=y.cross(z).normalized();z=x.cross(y);return Matrix((x,y,z)).transposed()
def local(b,desired,pdes):
    rel=R0[PAD[b]].inverted()@R0[b];return (rel.inverted()@pdes.inverted()@desired).to_quaternion()
def giro(b,p,y,r):
    R=(Matrix.Rotation(np.radians(y),3,'Z')@Matrix.Rotation(np.radians(p),3,'X')@Matrix.Rotation(np.radians(r),3,'Y'));return (R0[b].inverted()@R@R0[b]).to_quaternion()
def kq(b,q,f):
    if b in prev and prev[b].dot(q)<0: q=-q
    prev[b]=q.copy();pb[b].rotation_quaternion=q;pb[b].keyframe_insert('rotation_quaternion',frame=f,group=b)
def kl(b,v,f): pb[b].location=R0[b].inverted()@Vector(v);pb[b].keyframe_insert('location',frame=f,group=b)
for nombre in pedidas:
    ciclo,K=AN.CLIPS[nombre];vieja=bpy.data.actions.get(nombre)
    if vieja: bpy.data.actions.remove(vieja)
    ac=bpy.data.actions.new(nombre);ac.use_fake_user=True;arm.animation_data.action=ac;prev.clear()
    for f,k in K:
        kl('cuerpo',k['loc'],f);kq('cuerpo',giro('cuerpo',*k['cuerpo']),f)
        for i in(1,2): kq('abdomen%d'%i,giro('abdomen%d'%i,-k['abd'],0,0),f)
        pd=R0['abdomen2']
        for i,nm in enumerate(('cola1','cola2','cola3','cola4','cola5','aguijon')):
            d,e=M.cola_dir(k['cola'][i],k['vuelco']*min(1,.4+.2*i));D=marco(d,e);kq(nm,local(nm,D,pd),f);pd=D
        for q,s in((1,'L'),(-1,'R')):
            pd=R0['cuerpo']
            for b,(d,u) in zip(('brazo_','antebrazo_','pinza_','dedo_'),M.brazo_dirs(*k[s])):
                D=marco(M.lado(d,q),M.lado(u,q));kq(b+s,local(b+s,D,pd),f);pd=D
            kq('quelicero_'+s,giro('quelicero_'+s,0,q*k['quel'],0),f)
        for p in PIES: kl('ik_'+p,k['pies'].get(p,(0,0,0)),f)
    if ciclo: ac.use_frame_range=True;ac.frame_start=0;ac.frame_end=K[-1][0];ac.use_cyclic=True
# el .glb con las animaciones nuevas va a un archivo suelto; de ahí se sacan solo las pedidas
sc.frame_set(0);tmp=tempfile.mkdtemp()+'/a.glb'
bpy.ops.export_scene.gltf(filepath=tmp,export_format='GLB',export_animation_mode='ACTIONS',export_def_bones=True,export_force_sampling=True,export_optimize_animation_size=True)
def leer(r):
    b=open(r,'rb').read();n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),bytearray(b[28+n:28+n+struct.unpack_from('<I',b,20+n)[0]])
N,nb=leer(tmp);V,vb=leer(GLB);nodo={x.get('name'):i for i,x in enumerate(V['nodes'])};copiado={}
def pasar(i):
    if i in copiado: return copiado[i]
    a=dict(N['accessors'][i]);v=N['bufferViews'][a['bufferView']];ini=v.get('byteOffset',0)+a.pop('byteOffset',0)
    largo=a['count']*4*dict(SCALAR=1,VEC3=3,VEC4=4)[a['type']];assert a['componentType']==5126 and 'byteStride' not in v
    while len(vb)%4: vb.append(0)
    V['bufferViews'].append(dict(buffer=0,byteOffset=len(vb),byteLength=largo));vb.extend(nb[ini:ini+largo])
    a['bufferView']=len(V['bufferViews'])-1;V['accessors'].append(a);copiado[i]=len(V['accessors'])-1;return copiado[i]
nuevas={a['name']:a for a in N['animations']};hay={a['name'] for a in V['animations']}
V['animations']+=[dict(name=n) for n in pedidas if n not in hay] # una animación que antes no estaba
for j,a in enumerate(V['animations']):
    if a['name'] in pedidas:
        n=nuevas[a['name']]
        V['animations'][j]=dict(name=a['name'],samplers=[{**s,'input':pasar(s['input']),'output':pasar(s['output'])} for s in n['samplers']],
            channels=[dict(sampler=c['sampler'],target=dict(node=nodo[N['nodes'][c['target']['node']]['name']],path=c['target']['path'])) for c in n['channels']])
# saca los datos de las animaciones viejas, que ya no usa nadie
usa=set()
for a in V['animations']: usa|={x for s in a['samplers'] for x in(s['input'],s['output'])}
for m in V['meshes']:
    for p in m['primitives']: usa|=set(p['attributes'].values())|({p['indices']} if 'indices' in p else set())
usa|={s['inverseBindMatrices'] for s in V.get('skins',[])};orden=sorted(usa);na={x:i for i,x in enumerate(orden)}
acc=[V['accessors'][x] for x in orden];uv={a['bufferView'] for a in acc}|{i['bufferView'] for i in V.get('images',[])};ov=sorted(uv);nv={x:i for i,x in enumerate(ov)}
sale=bytearray();vistas=[]
for x in ov:
    v=dict(V['bufferViews'][x]);o=v.get('byteOffset',0)
    while len(sale)%4: sale.append(0)
    d=vb[o:o+v['byteLength']];v['byteOffset']=len(sale);sale.extend(d);vistas.append(v)
for a in acc: a['bufferView']=nv[a['bufferView']]
for i in V.get('images',[]): i['bufferView']=nv[i['bufferView']]
for a in V['animations']:
    for s in a['samplers']: s['input']=na[s['input']];s['output']=na[s['output']]
for m in V['meshes']:
    for p in m['primitives']:
        p['attributes']={k:na[x] for k,x in p['attributes'].items()}
        if 'indices' in p: p['indices']=na[p['indices']]
for s in V.get('skins',[]): s['inverseBindMatrices']=na[s['inverseBindMatrices']]
while len(sale)%4: sale.append(0)
V['accessors']=acc;V['bufferViews']=vistas;V['buffers'][0]['byteLength']=len(sale);j=json.dumps(V,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
open(GLB,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sale))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sale),0x004E4942)+bytes(sale))
arm.animation_data.action=bpy.data.actions['reposo'];bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=BLEND,compress=True);print('LISTO',pedidas)
