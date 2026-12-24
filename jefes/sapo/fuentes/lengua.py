"""La lengua del sapo, hecha en Blender: la que lanza (tallo y punta, juego/jefes/sapo/lengua.glb) y la que se le ve en la boca.
Uso: python3 lengua.py CARPETA   (necesita pip install bpy numpy)
Deja lengua.glb y lengua.blend en la carpeta, y sapo.glb y sapo.blend con la lengua de la boca rehecha (no toca nada más del sapo).
Después: lengua.glb a juego/jefes/sapo/; sapo.glb y sapo.blend, como dice reanimar.py.
Es una cinta de carne ancha y acanalada, con la punta enrollada: vuela enroscada para arriba y al tocar se da vuelta y envuelve.
Ejes de Blender: Z arriba, avanza hacia -Y (en Godot, +Z). Las medidas de lengua.glb son las del juego.
- tallo: va de 0 a 1 a lo largo; lo estira y lo curva lengua.gdshader.
- punta: el origen está donde termina el tallo. Formas: "lanza" (volando, enroscada para arriba) y "agarra" (envuelve lo que tocó). Sin formas, está estirada.
UV: x, de un borde al otro; y, a lo largo."""
import bpy, os, sys
import numpy as np
from math import pi
F=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,F); import movimientos
sal=os.path.abspath(sys.argv[1]); os.makedirs(sal,exist_ok=True)
LADOS=28; CUELLO=(.84,.17)      # medio ancho y medio alto donde se unen las dos partes

def seccion(w,t,canal):
    """el corte: una cinta gruesa con los bordes levantados, como una teja al revés"""
    a=2*pi*np.arange(LADOS)/LADOS; c,s=np.cos(a),np.sin(a); x=np.sign(c)*np.abs(c)**.75; z=np.sign(s)*np.abs(s)**.8
    return x*w,z*t+canal*w*(x*x-.4),x

def malla(nombre,formas,UV,m,tapa):
    V=formas[''].reshape(-1,3); n=m*LADOS
    C=[(i*LADOS+j,(i+1)*LADOS+j,(i+1)*LADOS+(j+1)%LADOS,i*LADOS+(j+1)%LADOS) for i in range(m-1) for j in range(LADOS)]
    C+=[tuple(range(LADOS))] if tapa==0 else [tuple(n-LADOS+j for j in range(LADOS))[::-1]]    # la unión queda abierta: ahí no va borde
    vol=sum(V[c[0]].dot(np.cross(V[c[i]],V[c[i+1]])) for c in C for i in range(1,len(c)-1))
    if vol<0: C=[c[::-1] for c in C]
    me=bpy.data.meshes.new(nombre); me.from_pydata(V.tolist(),[],C); me.polygons.foreach_set('use_smooth',[True]*len(C))
    me.uv_layers.new().data.foreach_set('uv',np.array([UV[l.vertex_index] for l in me.loops]).ravel()); me.materials.append(bpy.data.materials.new('lengua'))
    o=bpy.data.objects.new(nombre,me); bpy.context.scene.collection.objects.link(o)
    if len(formas)>1:
        o.shape_key_add(name='Basis')
        for f,P in formas.items():
            if f: o.shape_key_add(name=f).data.foreach_set('co',P.ravel())
    return o

def tallo(m=49):
    P=[];UV=[]
    for u in np.linspace(0,1,m):
        w=np.interp(u,[0,.15,.4,.8,1],[1.20,1.02,.86,.82,CUELLO[0]]); t=np.interp(u,[0,.15,.4,1],[.34,.28,.20,CUELLO[1]])
        x,z,q=seccion(w,t,.26); P.append(np.stack([x,np.full(LADOS,-u),z],1)); UV+=[((k+1)/2,u) for k in q]
    return malla('tallo',{'':np.array(P)},UV,m,0)

def enrollar(y,z,L,desde,vueltas,cierra):
    """dobla la cinta en espiral a partir de una parte del largo; vueltas > 0 va para arriba"""
    s=np.linspace(0,L,400); k=2*pi*vueltas/((1-desde)*L)*np.clip((s/L-desde)/.12,0,1)*(1+cierra*(s/L-desde)/(1-desde))/(1+cierra/2)
    a=np.concatenate([[0],np.cumsum((k[1:]+k[:-1])/2*np.diff(s))]); Y=np.concatenate([[0],np.cumsum(np.cos((a[1:]+a[:-1])/2)*np.diff(s))]); Z=np.concatenate([[0],np.cumsum(np.sin((a[1:]+a[:-1])/2)*np.diff(s))])
    g=np.interp(y,s,a); return np.interp(y,s,Y)-z*np.sin(g),np.interp(y,s,Z)+z*np.cos(g)

def punta(m=52,L=3.3):
    F_={'':[],'lanza':[],'agarra':[]}; UV=[]
    for v in 1-(1-np.linspace(0,1,m))**1.25:
        w=np.interp(v,[0,.30,.60,.80,.92,.98,1],[CUELLO[0],.98,.92,.72,.48,.24,.03]); t=np.interp(v,[0,.6,.92,1],[CUELLO[1],.17,.13,.02])
        x,z,q=seccion(w,t,.26*(1-v)); y=np.full(LADOS,L*v); UV+=[((k+1)/2,v) for k in q]
        for f,(d,n,c) in {'':(.3,.10,0),'lanza':(.22,1.05,1.3),'agarra':(.12,-.72,.5)}.items():
            Y,Z=enrollar(y,z,L,d,n,c); F_[f].append(np.stack([x,-Y,Z],1))
    return malla('punta',{k:np.array(p) for k,p in F_.items()},UV,m,1)

bpy.ops.wm.read_factory_settings(use_empty=True)
tallo(); punta()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=sal+'/lengua.blend',compress=True)
bpy.ops.export_scene.gltf(filepath=sal+'/lengua.glb',export_format='GLB',export_animations=False,export_morph=True,export_morph_normal=True,export_yup=True)

# ---- la de la boca: los mismos vértices de siempre (una bola de 32 x 16), puestos en otra forma
bpy.ops.wm.open_mainfile(filepath=os.path.dirname(F)+'/sapo.blend')
bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=1); b=bpy.context.object; B=np.array([v.co[:] for v in b.data.vertices]); bpy.data.objects.remove(b)
piel=bpy.data.objects['piel']; g=piel.vertex_groups['lengua'].index; ix=[v.index for v in piel.data.vertices if any(q.group==g for q in v.groups)]; assert len(ix)==len(B)
for i,(x,y,z) in zip(ix,B):
    d=-y                                              # 1 en la punta, -1 en la raíz
    X=x*.62*np.interp(d,[-1,0,.6,1],[1.1,1.,.95,.9]); q=X/.62
    piel.data.vertices[i].co=(X,-1.5-.66*d,3.90+z*.075+.13*q*q-.035*np.exp(-(X/.07)**2)*(z>.05)+.10*max(d,0)**3)
piel.data.update()
# su color liso en la textura (animar.py, LISO), igual al de la que lanza
img=next(i for i in bpy.data.images if i.name.startswith('sapo_pintura')); T=img.size[0]; P=np.empty(T*T*4,np.float32); img.pixels.foreach_get(P); P=P.reshape(T,T,4)
lado=T//9; P[:int(T*.03*.8),2*lado:3*lado,:3]=(.74,.20,.30); img.pixels.foreach_set(P.ravel()); img.update(); img.pack()
movimientos.exportar(sal)
