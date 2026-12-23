"""Arma la malla, pinta la textura (bake) y exporta arana.glb. Uso: python export.py SALIDA [tam_textura]"""
import bpy,sys,os,numpy as np
from math import pi
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));import modelo3d as M
from modelo3d import A,nrm
out=sys.argv[1];TS=int(sys.argv[2]) if len(sys.argv)>2 else 2048
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=8
M.IRIS=True;parts=M.build(eye=1.75,chunk=1.06);rng=M.rng
KIND=dict(fur='pelo',gloss='brillo',eye='ojos',steel='acero',cloth='tela',lace='tela',gold='metal',lacquer='metal',plate='metal')
def mk(p):
    me=bpy.data.meshes.new(p['name']);me.from_pydata(np.asarray(p['V']).tolist(),[],[list(map(int,f)) for f in p['F']]);me.update()
    c=me.color_attributes.new('col','FLOAT_COLOR','POINT');c.data.foreach_set('color',np.c_[p['C'],np.ones(len(p['V']))].astype('f').ravel());me.shade_smooth()
    o=bpy.data.objects.new(p['name'],me);sc.collection.objects.link(o)
    if p['mat']=='plate':
        s=o.modifiers.new('s','SOLIDIFY');s.thickness=.014;s.offset=1
        bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='s')
    return o
G={}
def put(p): G.setdefault(KIND[p['mat']],[]).append(mk(p))
for p in list(parts): put(p)
for p in list(parts):
    if p['fur']<=.04: continue
    _,_,_,_,ar=M.surface(p,10);n=int(ar*dict(abdomen=105,prosoma=16).get(p['name'],72))
    pos,nn,fl,col,_=M.surface(p,n);ln=p['fur']*rng.uniform(.9,1.6,n)*(.6 if p['name']=='prosoma' else 1)
    V=[];F=[];C=[]
    for i in range(n):
        if p['name']=='abdomen' and pos[i][1]<.78: continue
        if p['name'].startswith('p') and p['name'][1].isdigit() and pos[i][2]<.09: continue
        d=nrm(nn[i]*.62+fl[i]*.85+rng.normal(0,.1,3));w=nrm(np.cross(d,nn[i]));h=nrm(np.cross(w,d));R=ln[i]*.14;b=pos[i]-nn[i]*R*.6;k=len(V)
        for q,(f,sw,sh) in enumerate(((0,1.3,.7),(.55,.85,.45))):
            for a in range(4): V.append(b+d*ln[i]*f+nn[i]*ln[i]*.05*q+w*np.cos(a*pi/2)*R*sw+h*np.sin(a*pi/2)*R*sh)
        V.append(b+d*ln[i]+fl[i]*ln[i]*.2)
        F+=[(k+a,k+(a+1)%4,k+4+(a+1)%4,k+4+a) for a in range(4)]+[(k+4+a,k+4+(a+1)%4,k+8) for a in range(4)]
        C+=[col[i]]*8+[col[i]*2.6+.035]
    put(dict(name='T_'+p['name'],V=np.array(V),F=F,C=np.array(C),mat='fur'))
objs=[]
for k,L in G.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active=L[0];bpy.ops.object.join();L[0].name=k;L[0].data.name=k;objs.append(L[0])
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active=objs[0]
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.0008);bpy.ops.object.mode_set(mode='OBJECT')
img=bpy.data.images.new('arana_pintura',TS,TS)
m=bpy.data.materials.new('pintar');m.use_nodes=True;t=m.node_tree;t.nodes.clear();L=t.links.new
def N(ty,**k):
    x=t.nodes.new(ty)
    for a,b in k.items(): setattr(x,a,b)
    return x
o=N('ShaderNodeOutputMaterial');e=N('ShaderNodeEmission');L(e.outputs[0],o.inputs[0]);a=N('ShaderNodeAttribute',attribute_name='col');tc=N('ShaderNodeTexCoord')
mp=N('ShaderNodeMapping');mp.inputs['Scale'].default_value=(24,24,8);L(tc.outputs['Object'],mp.inputs['Vector'])
n=N('ShaderNodeTexNoise');n.inputs['Scale'].default_value=1;n.inputs['Detail'].default_value=3;n.inputs['Distortion'].default_value=.6;L(mp.outputs[0],n.inputs['Vector'])
cr=N('ShaderNodeValToRGB');cr.color_ramp.interpolation='CONSTANT';E=cr.color_ramp.elements;E[0].color=(.62,.62,.66,1);E[1].position=.43;E[1].color=(1,1,1,1);x=E.new(.60);x.color=(1.55,1.5,1.4,1);L(n.outputs[0],cr.inputs[0])
mu=N('ShaderNodeVectorMath',operation='MULTIPLY');L(a.outputs['Color'],mu.inputs[0]);L(cr.outputs[0],mu.inputs[1])
ao=N('ShaderNodeAmbientOcclusion');ao.inputs['Distance'].default_value=.16;ar=N('ShaderNodeValToRGB');E=ar.color_ramp.elements;E[0].position=.15;E[0].color=(.40,.30,.48,1);E[1].position=.7;E[1].color=(1,1,1,1);L(ao.outputs['AO'],ar.inputs[0])
m2=N('ShaderNodeVectorMath',operation='MULTIPLY');L(mu.outputs[0],m2.inputs[0]);L(ar.outputs[0],m2.inputs[1]);L(m2.outputs[0],e.inputs[0])
ti=N('ShaderNodeTexImage');ti.image=img;t.nodes.active=ti
for ob in objs: ob.data.materials.clear();ob.data.materials.append(m)
bpy.ops.object.bake(type='EMIT',margin=4)
img.filepath_raw=out+'/arana_pintura.png';img.file_format='PNG';img.save()
tris=0
for ob in objs:
    f=bpy.data.materials.new(ob.name);f.use_nodes=True;b=f.node_tree.nodes['Principled BSDF'];ii=f.node_tree.nodes.new('ShaderNodeTexImage');ii.image=img;f.node_tree.links.new(ii.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=dict(acero=.25,ojos=.05,brillo=.2,metal=.4).get(ob.name,.9);ob.data.materials.clear();ob.data.materials.append(f)
    ob.data.calc_loop_triangles();tris+=len(ob.data.loop_triangles);ob.data.color_attributes.remove(ob.data.color_attributes['col'])
print('TRIS',tris,[ (o.name,len(o.data.vertices)) for o in objs])
bpy.ops.export_scene.gltf(filepath=out+'/arana.glb',export_format='GLB',use_selection=False)
bpy.ops.export_scene.gltf(filepath=out+'/geo.glb',export_format='GLB',export_image_format='NONE')
bpy.ops.wm.save_as_mainfile(filepath=out+'/arana_comic.blend',compress=True)
