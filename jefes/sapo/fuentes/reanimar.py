"""Rehace los movimientos sin tocar malla, textura ni esqueleto. Las poses se cambian en movimientos.py.
Abre jefes/sapo/sapo.blend, vuelve a poner todas las animaciones y deja sapo.blend y sapo.glb en la carpeta pedida.
Uso: python3 reanimar.py CARPETA   (necesita pip install bpy numpy)
Después copiar los dos a jefes/sapo/ y el .glb también a juego/jefes/sapo/."""
import bpy, os, sys
F=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,F); import movimientos
sal=os.path.abspath(sys.argv[1]); os.makedirs(sal,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=os.path.dirname(F)+'/sapo.blend')
movimientos.animar(bpy.data.objects['sapo'],bpy.context.scene); movimientos.exportar(sal)
