"""Arma malla, textura, esqueleto y animaciones; exporta escorpion.glb y escorpion.blend. Uso: python escorpion_export.py SALIDA [tam_textura]"""
import bpy,sys,os,numpy as np
from math import pi,sin
from mathutils import Matrix,Vector,Quaternion,Euler
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));import escorpion_modelo as M, escorpion_anim as AN
out=sys.argv[1];TS=int(sys.argv[2]) if len(sys.argv)>2 else 2048;os.makedirs(out,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=8;sc.render.fps=30
# --- malla ---
G={}
for p in M.build():
    me=bpy.data.meshes.new(p['name']);me.from_pydata(p['V'].tolist(),[],[list(map(int,f)) for f in p['F']]);me.update()
    c=me.color_attributes.new('col','FLOAT_COLOR','POINT');c.data.foreach_set('color',np.c_[p['C'],np.ones(len(p['V']))].astype('f').ravel());me.shade_smooth()
    o=bpy.data.objects.new(p['name'],me);sc.collection.objects.link(o)
    W=p['bone'](p['V']) if callable(p['bone']) else {p['bone']:np.ones(len(p['V']))}
    for b,w in W.items():
        g=o.vertex_groups.new(name=b)
        for i,x in enumerate(w):
            if x>0: g.add([i],float(x),'REPLACE')
    G.setdefault(p['mat'],[]).append(o)
objs=[]
for k,L in G.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active=L[0];bpy.ops.object.join();L[0].name=k;L[0].data.name=k;objs.append(L[0])
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active=objs[0]
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.0012);bpy.ops.object.mode_set(mode='OBJECT')
# --- textura pintada ---
img=bpy.data.images.new('escorpion_pintura',TS,TS);m=bpy.data.materials.new('pintar');m.use_nodes=True;t=m.node_tree;t.nodes.clear();L=t.links.new
def N(ty,**k):
    x=t.nodes.new(ty)
    for a,b in k.items(): setattr(x,a,b)
    return x
o=N('ShaderNodeOutputMaterial');e=N('ShaderNodeEmission');L(e.outputs[0],o.inputs[0]);a=N('ShaderNodeAttribute',attribute_name='col');tc=N('ShaderNodeTexCoord')
mp=N('ShaderNodeMapping');mp.inputs['Scale'].default_value=(13,13,6);L(tc.outputs['Object'],mp.inputs['Vector'])
n=N('ShaderNodeTexNoise');n.inputs['Scale'].default_value=1;n.inputs['Detail'].default_value=3;n.inputs['Distortion'].default_value=.6;L(mp.outputs[0],n.inputs['Vector'])
cr=N('ShaderNodeValToRGB');cr.color_ramp.interpolation='CONSTANT';E=cr.color_ramp.elements;E[0].color=(.66,.68,.74,1);E[1].position=.42;E[1].color=(1,1,1,1);x=E.new(.61);x.color=(1.4,1.36,1.2,1);L(n.outputs[0],cr.inputs[0])
mu=N('ShaderNodeVectorMath',operation='MULTIPLY');L(a.outputs['Color'],mu.inputs[0]);L(cr.outputs[0],mu.inputs[1])
ao=N('ShaderNodeAmbientOcclusion');ao.inputs['Distance'].default_value=.16;ar=N('ShaderNodeValToRGB');E=ar.color_ramp.elements;E[0].position=.15;E[0].color=(.40,.34,.52,1);E[1].position=.7;E[1].color=(1,1,1,1);L(ao.outputs['AO'],ar.inputs[0])
m2=N('ShaderNodeVectorMath',operation='MULTIPLY');L(mu.outputs[0],m2.inputs[0]);L(ar.outputs[0],m2.inputs[1]);L(m2.outputs[0],e.inputs[0])
ti=N('ShaderNodeTexImage');ti.image=img;t.nodes.active=ti
for ob in objs: ob.data.materials.clear();ob.data.materials.append(m)
bpy.ops.object.bake(type='EMIT',margin=4)
img.filepath_raw=out+'/escorpion_pintura.png';img.file_format='PNG';img.save();img.pack()
tris=0
for ob in objs:
    f=bpy.data.materials.new(ob.name);f.use_nodes=True;b=f.node_tree.nodes['Principled BSDF'];ii=f.node_tree.nodes.new('ShaderNodeTexImage');ii.image=img;f.node_tree.links.new(ii.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=dict(filo=.3,ojos=.05,brillo=.2).get(ob.name,.85);ob.data.materials.clear();ob.data.materials.append(f)
    ob.data.calc_loop_triangles();tris+=len(ob.data.loop_triangles);ob.data.color_attributes.remove(ob.data.color_attributes['col'])
bpy.data.materials.remove(m);print('TRIS',tris)
# --- esqueleto ---
ad=bpy.data.armatures.new('esqueleto');arm=bpy.data.objects.new('escorpion',ad);sc.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for nm,h,tl,z,pa in M.esqueleto():
    b=ad.edit_bones.new(nm);b.head=h;b.tail=tl;b.align_roll(Vector(z));b.use_deform=nm!='raiz' or True
    if pa: b.parent=ad.edit_bones[pa]
PIES=[k+'_'+s for k in M.PATAS for s in 'LR']
for p in PIES:
    k,s=p.split('_');q=1 if s=='L' else -1;J=[Vector(M.lado(j,q)) for j in M.PATAS[k]]
    b=ad.edit_bones.new('ik_'+p);b.head=J[2];b.tail=J[2]+Vector((0,-.3,0));b.parent=ad.edit_bones['raiz'];b.use_deform=False
    d=(J[1]-(J[0]+J[2])/2).normalized();b=ad.edit_bones.new('polo_'+p);b.head=J[1]+d*1.0;b.tail=b.head+Vector((0,0,.2));b.parent=ad.edit_bones['cuerpo'];b.use_deform=False
bpy.ops.object.mode_set(mode='POSE');pb=arm.pose.bones
for b in pb: b.rotation_mode='QUATERNION'
for p in PIES:
    c=pb['tibia_'+p].constraints.new('IK');c.target=arm;c.subtarget='ik_'+p;c.pole_target=arm;c.pole_subtarget='polo_'+p;c.chain_count=2;c.iterations=60
    r0=ad.bones['tibia_'+p].head_local;best=None
    def err(g): c.pole_angle=g;bpy.context.view_layer.update();return (pb['muslo_'+p].matrix.to_quaternion().rotation_difference(ad.bones['muslo_'+p].matrix_local.to_quaternion()).angle)
    g=min(np.radians(np.arange(-180,180,10)),key=err)
    for st in(3,1,.3,.1): g=min(g+np.radians(np.arange(-4,5)*st),key=err)
    print(p,'polo',round(np.degrees(g),1),'error',round(np.degrees(err(g)),2));c.pole_angle=(g+pi)%(2*pi)-pi
bpy.ops.object.mode_set(mode='OBJECT')
for ob in objs:
    ob.parent=arm;md=ob.modifiers.new('esqueleto','ARMATURE');md.object=arm
# --- animaciones ---
R0={b.name:b.matrix_local.to_3x3() for b in ad.bones};PAD={b.name:(b.parent.name if b.parent else None) for b in ad.bones}
def marco(y,z):
    y=Vector(y).normalized();z=Vector(z);x=y.cross(z).normalized();z=x.cross(y);return Matrix((x,y,z)).transposed()
def local(b,desired,pdes): # giro propio del hueso para llegar a la orientacion pedida
    rel=R0[PAD[b]].inverted()@R0[b];return (rel.inverted()@pdes.inverted()@desired).to_quaternion()
def giro(b,p,y,r): # grados: inclina hacia adelante, gira, ladea
    R=(Matrix.Rotation(np.radians(y),3,'Z')@Matrix.Rotation(np.radians(p),3,'X')@Matrix.Rotation(np.radians(r),3,'Y'));return (R0[b].inverted()@R@R0[b]).to_quaternion()
prev={}
def kq(b,q,f):
    if b in prev and prev[b].dot(q)<0: q=-q
    prev[b]=q.copy();pb[b].rotation_quaternion=q;pb[b].keyframe_insert('rotation_quaternion',frame=f,group=b)
def kl(b,v,f): pb[b].location=R0[b].inverted()@Vector(v);pb[b].keyframe_insert('location',frame=f,group=b)
arm.animation_data_create()
for nombre,(ciclo,K) in AN.CLIPS.items():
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
    n=K[-1][0]
    if ciclo:
        ac.use_frame_range=True;ac.frame_start=0;ac.frame_end=n;ac.use_cyclic=True
arm.animation_data.action=bpy.data.actions['reposo'];sc.frame_start=0;sc.frame_end=60;sc.frame_set(0)
bpy.ops.export_scene.gltf(filepath=out+'/escorpion.glb',export_format='GLB',export_animation_mode='ACTIONS',export_def_bones=True,export_force_sampling=True,export_image_format='JPEG',export_jpeg_quality=92,export_optimize_animation_size=True)
# --- solo para Blender (el .glb ya salio): sombra plana + borde de tinta, camara y sol ---
tin=bpy.data.materials.new('tinta');tin.use_nodes=True;nt=tin.node_tree;nt.nodes.clear();o=nt.nodes.new('ShaderNodeOutputMaterial');e=nt.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(.012,.007,.013,1);nt.links.new(e.outputs[0],o.inputs[0]);tin.use_backface_culling=True;tin.use_backface_culling_shadow=True
for ob in objs:
    f=ob.data.materials[0];t=f.node_tree;L=t.links.new;im=next(x for x in t.nodes if x.type=='TEX_IMAGE');out_=next(x for x in t.nodes if x.type=='OUTPUT_MATERIAL')
    df=t.nodes.new('ShaderNodeBsdfDiffuse');sr=t.nodes.new('ShaderNodeShaderToRGB');cr=t.nodes.new('ShaderNodeValToRGB');mu=t.nodes.new('ShaderNodeVectorMath');mu.operation='MULTIPLY';em=t.nodes.new('ShaderNodeEmission')
    df.inputs[0].default_value=(1,1,1,1);cr.color_ramp.interpolation='CONSTANT';E=cr.color_ramp.elements;E[0].color=(.30,.24,.42,1);E[1].position=.16;E[1].color=(.72,.68,.76,1);x=E.new(.42);x.color=(1.15,1.08,1,1)
    L(df.outputs[0],sr.inputs[0]);L(sr.outputs[0],cr.inputs[0]);L(im.outputs[0],mu.inputs[0]);L(cr.outputs[0],mu.inputs[1]);L(mu.outputs[0],em.inputs[0]);L(em.outputs[0],out_.inputs[0])
    ob.data.materials.append(tin);md=ob.modifiers.new('borde de tinta','SOLIDIFY');md.thickness=.016;md.offset=1;md.use_flip_normals=True;md.material_offset=1;md.use_rim=False
su=bpy.data.objects.new('sol',bpy.data.lights.new('sol','SUN'));su.data.energy=3;su.rotation_euler=(.75,.15,-.6);sc.collection.objects.link(su)
cam=bpy.data.objects.new('camara',bpy.data.cameras.new('camara'));cam.data.lens=50;cam.location=(-6.4,-10.4,5.2);cam.rotation_euler=(Vector((0,-.4,1.5))-cam.location).to_track_quat('-Z','Y').to_euler();sc.collection.objects.link(cam);sc.camera=cam
wo=bpy.data.worlds.new('fondo');sc.world=wo;wo.use_nodes=True;wo.node_tree.nodes['Background'].inputs[0].default_value=(.80,.60,.35,1);wo.node_tree.nodes['Background'].inputs[1].default_value=.35
sc.render.engine='BLENDER_EEVEE';sc.view_settings.view_transform='Standard'
bpy.ops.object.select_all(action='DESELECT');arm.show_in_front=True;ad.display_type='STICK';bpy.context.view_layer.objects.active=arm
bpy.ops.wm.save_as_mainfile(filepath=out+'/escorpion.blend',compress=True)
