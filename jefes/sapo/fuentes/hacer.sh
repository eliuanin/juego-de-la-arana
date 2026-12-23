#!/bin/bash
# Rehace todo: bash hacer.sh carpeta_de_trabajo
# Deja sapo.glb y sapo.blend animados en carpeta_de_trabajo/animado, y las láminas entintadas al lado.
# Necesita: pip install bpy numpy scipy scikit-image opencv-python-headless OpenEXR
set -e
F="$(cd "$(dirname "$0")" && pwd)"; T="$1"; mkdir -p "$T"
[ -n "$SOLO_TINTA" ] || { python3 "$F/cuerpo.py" "$T/cuerpo.npz"; python3 "$F/escena.py" "$T/cuerpo.npz" "$T"; python3 "$F/animar.py" "$T/sapo.blend" "$T/cuerpo.npz" "$T/animado"; }
vista(){ n=$1; shift; [ -n "$SOLO_TINTA" ] || python3 "$F/pasadas.py" "$T/sapo.blend" "$T/$n.exr" "${@:1:12}" >/dev/null 2>&1; python3 "$F/tinta.py" "$T/$n.exr" "$T/$n.png" "${@:13}"; }
vista principal 3840 2160  7.6 -17.5 3.7  0 -1 2.55  46  -.6 .6 -.62  .5 .36 .3 &
vista frente 1920 1620  0 -19.5 3.3  0 -1 2.65  46  -.6 .6 -.62  .5 .38 .33 simple &
vista costado 1920 1620  19 -2.2 3.3  0 -1.4 2.65  46  -.5 .45 -.62  .5 .38 0 simple &
wait
vista atras 1920 1620  10 15.5 5.2  0 -.6 2.5  46  -.75 -.35 -.62  .5 .38 0 simple &
vista otro 1920 1620  -11.5 -14 5.6  0 -1.2 2.5  46  .6 .5 -.62  .5 .38 0 simple &
wait
python3 - "$T" <<'P'
import cv2,numpy as np,sys
t=sys.argv[1]; a=[cv2.imread(f'{t}/{n}.png') for n in('frente','otro','costado','atras')]
cv2.imwrite(t+'/angulos.png',np.vstack([np.hstack(a[:2]),np.hstack(a[2:])]))
P
