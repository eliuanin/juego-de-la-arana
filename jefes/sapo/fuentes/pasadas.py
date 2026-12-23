"""Saca las capas para entintar. Uso: python3 pasadas.py sapo.blend salida.exr ancho alto camX camY camZ mirX mirY mirZ lente luzX luzY luzZ"""
import bpy,math,sys
from mathutils import Vector
a=sys.argv[1:]; W,H=int(a[2]),int(a[3]); f=[float(x) for x in a[4:]]
bpy.ops.wm.open_mainfile(filepath=a[0]); S=bpy.context.scene; VL=S.view_layers[0]
for m in bpy.data.materials:
    if not m.use_nodes: continue
    nt=m.node_tree; b=nt.nodes.get('Principled BSDF')
    if not b: continue
    d=nt.nodes.new('ShaderNodeBsdfDiffuse'); e=b.inputs['Base Color']; d.inputs[0].default_value=e.default_value
    if e.links: nt.links.new(e.links[0].from_socket,d.inputs[0])
    nt.links.new(d.outputs[0],[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0].inputs[0])
    if m.name=='sapo_piel':
        for n in('campos','campos2','campos3'):
            t=nt.nodes.new('ShaderNodeAttribute'); t.attribute_name=n; o=nt.nodes.new('ShaderNodeOutputAOV'); o.aov_name=n; nt.links.new(t.outputs['Vector'],o.inputs['Color'])
for n in('campos','campos2','campos3'): v=VL.aovs.add(); v.name=n; v.type='COLOR'
c=bpy.data.cameras.new('c'); c.lens=f[6]; c.clip_end=200; o=bpy.data.objects.new('c',c); S.collection.objects.link(o); S.camera=o
o.location=f[:3]; o.rotation_euler=(Vector(f[3:6])-Vector(f[:3])).to_track_quat('-Z','Y').to_euler()
l=bpy.data.lights.new('sol','SUN'); l.angle=0; l.energy=math.pi; o=bpy.data.objects.new('sol',l); S.collection.objects.link(o); o.rotation_euler=Vector(f[7:10]).to_track_quat('-Z','Y').to_euler()
bpy.data.objects['Marco_vidrio'].visible_shadow=False
S.render.engine='CYCLES'; S.render.resolution_x,S.render.resolution_y,S.render.resolution_percentage=W,H,100
k=S.cycles; k.samples=1; k.use_adaptive_sampling=False; k.use_denoising=False; k.max_bounces=0; k.pixel_filter_type='BOX'; k.filter_width=.01
for p in('z','normal','position','diffuse_direct','object_index'): setattr(VL,'use_pass_'+p,True)
i=S.render.image_settings; i.media_type='MULTI_LAYER_IMAGE'; i.file_format='OPEN_EXR_MULTILAYER'; i.color_depth='32'; S.render.filepath=a[1]; bpy.ops.render.render(write_still=True)
