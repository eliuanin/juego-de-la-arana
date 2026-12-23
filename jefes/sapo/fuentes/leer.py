import OpenEXR,numpy as np
def leer(p='/tmp/m/pas.exr'):
    d={}
    for q in OpenEXR.File(p).parts:
        for k,v in q.channels.items(): d[k.split('ViewLayer.')[-1]]=v.pixels
    return d
