"""Animaciones del escorpion. Cada clave es (cuadro, cambios respecto de la guardia). 30 cuadros por segundo."""
from math import pi,sin,cos
# cuerpo = (inclina adelante, gira, ladea). brazos L/R = (brazo az,alt, antebrazo az,alt, mano az,alt, giro de mano, apertura). cola = 6 angulos (0 atras, 90 arriba, 180 adelante)
GUARDIA=dict(loc=(0,0,0),cuerpo=(0,0,0),abd=0,cola=(24,56,92,126,160,206),vuelco=0,L=(64,22,16,2,-16,-6,0,16),R=(68,28,18,6,-12,-6,0,20),quel=0,pies={})
P=lambda **k:{**GUARDIA,**k}
mas=lambda T,*d:tuple(a+b for a,b in zip(T,d))
FEET=[k+'_'+s for k in '1234' for s in 'LR']
def reposo(n=60):
    o=[]
    for f in range(0,n+1,6):
        a=2*pi*f/n;s,c=sin(a),cos(a)
        o.append((f,P(loc=(0,0,.03*s-.01),cuerpo=(1.2*s,0,.8*c),abd=1.5*c,cola=mas(GUARDIA['cola'],2*s,3*s,4*sin(a-.5),5*sin(a-.9),6*sin(a-1.3),7*sin(a-1.7)),vuelco=5*c,
            L=mas(GUARDIA['L'],2*c,3*s,0,2*s,3*c,3*s,0,6*sin(2*a)),R=mas(GUARDIA['R'],-2*c,3*c,0,2*c,3*s,3*c,0,7*sin(2*a+1)),quel=8*sin(3*a))))
    return o
def caminar(n=24,paso=.8):
    o=[];fase={'1_L':0,'2_R':.06,'3_L':.12,'4_R':.18,'1_R':.5,'2_L':.56,'3_R':.62,'4_L':.68}
    for f in range(0,n+1,2):
        u=f/n;a=2*pi*u;pies={}
        for k,p in fase.items():
            x=(u+p)%1;pies[k]=(0,-paso/2+paso*x/.5,0) if x<.5 else (0,paso/2-paso*(.5-.5*cos(pi*(x-.5)/.5)),.30*sin(pi*(x-.5)/.5))
        o.append((f,P(loc=(.03*sin(a),0,-.03+.03*cos(2*a)),cuerpo=(1,2.5*sin(a),1.5*sin(a)),abd=2*sin(2*a),cola=mas(GUARDIA['cola'],0,2*sin(2*a),3*sin(2*a-.6),4*sin(2*a-1.1),5*sin(2*a-1.6),5*sin(2*a-2)),vuelco=6*sin(a-.6),
            L=mas(GUARDIA['L'],4*sin(a),0,4*sin(a),2*cos(2*a),0,0,0,0),R=mas(GUARDIA['R'],-4*sin(a),0,-4*sin(a),2*cos(2*a),0,0,0,0),pies=pies)))
    return o
def av(y,z=0,cuales='1234',x=0): return {k:(x*(1 if k[2]=='L' else -1),y,z) for k in FEET if k[0] in cuales}
CLIPS=dict(
 reposo=(True,reposo()),
 caminar=(True,caminar()),
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # Los ataques: pose de carga bien distinta de la guardia, se queda ahí tensa y temblando, y suelta todo en dos o tres cuadros.
 # Los cuadros en que pega y las poses de esos cuadros mandan sobre el alcance: están en juego/jefes/escorpion/ataques_escorpion.gd.
 # la pinza grande cae como un martillo: se para de manos con la pinza en alto y se deja caer con todo el cuerpo
 pinzazo=(False,[(0,P()),
  (4,P(loc=(-.04,-.12,-.16),cuerpo=(6,-8,-4),R=(58,4,10,-4,-10,-10,0,6),L=(70,14,24,0,-10,-8,0,8),cola=(18,46,80,114,150,198))),
  (10,P(loc=(.12,.34,.26),cuerpo=(-19,17,11),abd=8,R=(64,64,34,80,16,88,0,50),L=(88,2,44,-10,6,-14,0,6),cola=(40,76,110,138,164,200),vuelco=-18,quel=18)),
  (14,P(loc=(.14,.40,.30),cuerpo=(-22,19,13),abd=9,R=(62,70,34,86,20,98,0,56),L=(92,0,46,-12,6,-14,0,4),cola=(44,80,112,138,162,196),vuelco=-24,quel=24)),
  (17,P(loc=(.15,.43,.29),cuerpo=(-23,21,13),abd=10,R=(63,72,36,88,22,104,0,54),L=(93,0,46,-12,6,-14,0,2),cola=(45,82,114,139,162,195),vuelco=-26,quel=18)),
  (20,P(loc=(.10,.34,.20),cuerpo=(-15,15,9),abd=7,R=(58,64,26,74,6,70,0,44),L=(88,6,42,-8,2,-12,0,6),cola=(40,76,110,138,163,198),vuelco=-14)),
  (23,P(loc=(-.02,-.35,-.10),cuerpo=(6,-6,-4),abd=-2,R=(34,22,2,8,-8,-8,0,14),L=(80,14,36,0,-4,-8,0,8),cola=(34,72,108,140,168,204),vuelco=8)),
  (25,P(loc=(-.02,-.42,-.18),cuerpo=(8,-8,-5),abd=-5,R=(32,8,0,-2,-10,-4,0,0),L=(84,16,38,2,-2,-8,0,8),cola=(44,88,126,156,184,222),vuelco=16,quel=-10)),
  (28,P(loc=(-.02,-.42,-.12),cuerpo=(5,-8,-4),abd=2,R=(32,11,0,2,-10,0,0,3),L=(80,16,36,0,-4,-8,0,8),cola=(30,66,100,132,162,204),vuelco=-6)),
  (31,P(loc=(-.02,-.41,-.17),cuerpo=(7,-8,-4),abd=-1,R=(32,8,0,-2,-10,-4,0,0),L=(78,14,34,0,-4,-8,0,8),cola=(14,44,78,112,148,196),vuelco=4)),
  (37,P(loc=(-.02,-.38,-.14),cuerpo=(5,-7,-3),R=(34,9,2,-2,-10,-4,0,6),L=(76,14,32,0,-4,-8,0,8),cola=(18,48,84,118,154,202))),
  (52,P())]),
 # las dos pinzas se abren en cruz, tiemblan y se cierran en el medio: agarre
 tenaza=(False,[(0,P()),
  (4,P(loc=(0,-.14,.04),cuerpo=(3,0,0),R=(44,12,-6,0,-36,-4,0,4),L=(44,10,-6,-2,-36,-6,0,4),cola=(18,46,80,114,150,198))),
  (10,P(loc=(0,.32,-.14),cuerpo=(-9,0,0),abd=-6,R=(106,34,82,26,58,22,0,56),L=(106,32,82,24,58,20,0,56),cola=(48,84,108,122,132,150),quel=20)),
  (13,P(loc=(0,.40,-.20),cuerpo=(-12,0,0),abd=-9,R=(114,40,92,32,70,30,0,62),L=(114,38,92,30,70,28,0,62),cola=(56,94,116,126,132,142),vuelco=5,quel=26)),
  (15,P(loc=(0,.42,-.19),cuerpo=(-12,0,0),abd=-8,R=(115,41,94,34,73,32,0,54),L=(115,39,94,32,73,30,0,54),cola=(57,95,117,127,132,141),vuelco=-5,quel=16)),
  (17,P(loc=(0,.44,-.22),cuerpo=(-12,0,0),abd=-9,R=(114,36,92,26,70,22,0,60),L=(114,34,92,24,70,20,0,60),cola=(57,95,117,127,132,141),vuelco=4,quel=26)),
  (21,P(loc=(0,-.55,-.12),cuerpo=(4,0,0),abd=3,R=(48,8,2,-4,-40,-6,0,34),L=(48,8,2,-4,-40,-6,0,34),cola=(20,50,84,118,152,198),pies=av(-.45,.15,'12'))),
  (23,P(loc=(0,-.62,-.14),cuerpo=(5,0,0),abd=-2,R=(40,6,-6,-4,-40,-6,0,0),L=(40,6,-6,-4,-40,-6,0,0),cola=(30,70,110,144,176,222),pies=av(-.5,0,'12'),quel=-14)),
  (27,P(loc=(0,-.60,-.09),cuerpo=(2,0,5),abd=2,R=(42,10,-4,2,-38,-2,0,3),L=(42,6,-4,-4,-38,-6,0,3),cola=(16,46,80,116,152,202),pies=av(-.5,0,'12'),quel=14)),
  (31,P(loc=(0,-.58,-.11),cuerpo=(3,0,-5),abd=0,R=(42,6,-4,-4,-38,-6,0,0),L=(42,10,-4,2,-38,-2,0,0),cola=(20,52,88,122,156,202),pies=av(-.5,0,'12'),quel=-10)),
  (35,P(loc=(0,-.54,-.10),cuerpo=(3,0,0),R=(44,8,-2,-2,-36,-6,0,8),L=(44,8,-2,-2,-36,-6,0,8),cola=(18,48,84,118,152,200),pies=av(-.5,0,'12'),quel=12)),
  (42,P(loc=(0,-.28,-.04),pies={**av(-.25,.18,'1'),**av(-.5,0,'2')})),
  (47,P(loc=(0,-.10,-.01),pies=av(-.25,.18,'2'))),
  (54,P())]),
 # aguijonazo: la cola se aprieta, cae por un costado, lo rodea y se para al lado de la cabeza como una cobra, con el aguijón
 # apuntando y temblando (ahí la ve la cámara del que juega: parada para arriba quedaría fuera de la pantalla). Se echa atrás y
 # suelta el latigazo, de la base a la punta. Las pinzas quedan bajas: la pinza en alto es el aviso del pinzazo. Queda clavado, tironea dos veces y sale de un salto.
 aguijonazo=(False,[(0,P()),
  (4,P(loc=(-.05,-.14,-.14),cuerpo=(4,6,-5),abd=-2,cola=(22,64,104,146,186,232),vuelco=30,R=(72,24,26,6,0,-5,0,20),L=(62,17,14,0,-16,-7,0,10))),
  (6,P(loc=(-.07,-.08,-.09),cuerpo=(1,3,-2),abd=-1,cola=(16,50,84,100,92,76),vuelco=100,R=(74,22,31,3,5,-5,0,24),L=(63,17,16,0,-15,-7,0,13))),
  (9,P(loc=(-.10,.06,.02),cuerpo=(-8,-6,8),abd=2,cola=(10,38,66,66,30,-12),vuelco=164,R=(64,14,28,-4,4,-4,0,30),L=(65,16,20,-1,-12,-7,0,18),quel=12)),
  (12,P(loc=(-.14,.18,.06),cuerpo=(-14,-9,12),abd=4,cola=(7,20,35,27,-4,-30),vuelco=184,R=(66,6,30,-10,4,-3,0,40),L=(68,12,26,-4,-6,-9,0,14),quel=22)),
  (14,P(loc=(-.15,.20,.05),cuerpo=(-14,-9,10),abd=4,cola=(8,22,38,31,2,-22),vuelco=177,R=(66,6,31,-10,5,-3,0,30),L=(75,0,41,-10,9,-12,0,10),quel=8)),
  (16,P(loc=(-.16,.23,.04),cuerpo=(-15,-10,12),abd=4,cola=(9,24,41,34,-1,-32),vuelco=183,R=(67,6,33,-10,6,-3,0,42),L=(76,0,42,-10,10,-12,0,10),quel=22)),
  (18,P(loc=(-.17,.27,.03),cuerpo=(-15,-10,10),abd=4,cola=(11,27,45,39,4,-24),vuelco=176,R=(69,7,35,-8,8,-3,0,30),L=(77,0,43,-10,11,-12,0,10),quel=8)),
  (22,P(loc=(-.18,.42,-.04),cuerpo=(-16,-12,13),abd=2,cola=(16,38,58,58,14,-24),vuelco=174,R=(78,10,42,-4,15,-3,0,48),L=(80,-2,46,-12,14,-14,0,4),quel=26)),
  (25,P(loc=(-.05,.05,.08),cuerpo=(-7,-4,4),abd=0,cola=(52,66,52,34,8,-16),vuelco=186,R=(96,30,58,18,30,14,0,44),L=(92,10,58,0,30,-4,0,24),pies=av(-.35,.22,'12'))),
  (28,P(loc=(0,-.90,-.10),cuerpo=(5,0,0),abd=2,cola=(94,142,164,178,192,216),R=(98,12,60,-2,30,-8,0,26),L=(98,12,60,-2,30,-8,0,26),pies={**av(-.7,.10,'12'),**av(-.35,.14,'34')})),
  (30,P(loc=(0,-1.12,-.24),cuerpo=(9,0,0),abd=-4,cola=(88,138,161,174,195,232),R=(104,6,66,-8,34,-10,0,14),L=(104,6,66,-8,34,-10,0,14),pies=av(-.75,0),quel=-12)),
  (33,P(loc=(0,-1.10,-.15),cuerpo=(5,0,0),abd=4,cola=(108,158,181,194,216,255),R=(98,18,60,4,28,-2,0,20),L=(98,18,60,4,28,-2,0,20),pies=av(-.75,0),quel=16)),
  (36,P(loc=(0,-1.10,-.22),cuerpo=(8,0,0),abd=-1,cola=(95,145,168,181,202,239),R=(92,10,54,-4,22,-8,0,12),L=(92,10,54,-4,22,-8,0,12),pies=av(-.75,0))),
  (41,P(loc=(0,-1.04,-.10),cuerpo=(1,3,5),abd=5,cola=(112,162,187,201,223,260),vuelco=5,R=(88,22,50,8,20,0,0,26),L=(86,14,48,0,18,-6,0,12),pies=av(-.75,0),quel=18)),
  (45,P(loc=(0,-1.09,-.21),cuerpo=(7,0,0),abd=0,cola=(98,148,171,184,205,242),R=(86,12,48,-2,18,-8,0,12),L=(86,12,48,-2,18,-8,0,12),pies=av(-.75,0))),
  (50,P(loc=(0,-1.00,-.04),cuerpo=(-3,-4,-6),abd=7,cola=(119,169,195,210,232,270),vuelco=-6,R=(86,16,48,0,18,-6,0,14),L=(90,26,52,10,22,2,0,30),pies=av(-.75,0),quel=22)),
  (54,P(loc=(0,-1.06,-.18),cuerpo=(5,0,0),abd=0,cola=(97,147,171,186,208,246),R=(84,12,46,-2,16,-8,0,12),L=(84,12,46,-2,16,-8,0,12),pies=av(-.75,0))),
  (59,P(loc=(0,-.62,.14),cuerpo=(-12,0,0),abd=5,cola=(52,82,100,106,104,100),R=(90,38,54,26,26,20,0,42),L=(90,36,54,24,26,18,0,42),pies={**av(-.75),**av(-.55,.12,'4')},quel=20)),
  (66,P(loc=(0,-.45,-.04),cuerpo=(2,0,0),abd=-1,cola=(16,48,88,130,174,226),vuelco=6,pies={**av(-.4,.18,'13'),**av(-.75,0,'2'),**av(0,0,'4')})),
  (73,P(loc=(0,-.17,.01),cola=(27,60,95,126,157,200),vuelco=-3,pies=av(-.3,.18,'2'))),
  (82,P())]),
 # coletazo: enrosca la cola a un costado como un resorte, la estira y barre atrás con el cuerpo entero acompañando
 coletazo=(False,[(0,P()),
  (5,P(loc=(.05,-.12,.03),cuerpo=(3,-12,8),abd=3,cola=(14,30,46,52,48,40),vuelco=96,R=(80,30,32,10,0,0,0,24),L=(60,14,12,-2,-20,-8,0,6))),
  (10,P(loc=(.08,-.20,-.14),cuerpo=(5,-24,10),abd=3,cola=(8,18,32,28,8,-12),vuelco=158,R=(90,40,44,22,10,12,0,40),L=(56,8,8,-6,-24,-10,0,2),quel=20)),
  (14,P(loc=(.08,-.24,-.18),cuerpo=(6,-28,11),abd=4,cola=(9,20,36,32,6,-16),vuelco=172,R=(92,42,46,24,12,14,0,46),L=(56,6,8,-6,-24,-10,0,0),quel=26)),
  (17,P(loc=(.01,-.14,-.09),cuerpo=(1,-18,5),abd=2,cola=(14,13,10,5,0,-4),vuelco=78,R=(83,31,34,12,3,2,0,26))),
  (18,P(loc=(0,-.12,-.08),cuerpo=(0,-16,4),abd=2,cola=(12,10,6,2,-2,-4),vuelco=78,R=(80,28,30,8,0,-2,0,20))),
  (24,P(loc=(0,-.10,-.10),cuerpo=(0,2,0),abd=1,cola=(4,0,-1,-2,-1,4),vuelco=0)),
  (29,P(loc=(0,-.10,-.08),cuerpo=(0,16,-4),abd=2,cola=(10,6,4,2,0,-2),vuelco=-76,L=(76,20,28,2,-4,-6,0,14))),
  (34,P(loc=(-.06,-.10,-.10),cuerpo=(3,25,-9),abd=-3,cola=(18,28,38,46,52,58),vuelco=-94,L=(90,34,44,16,8,6,0,34),R=(60,10,12,-4,-20,-8,0,6),quel=16)),
  (40,P(loc=(-.03,-.06,.03),cuerpo=(-3,12,-4),abd=2,cola=(36,66,94,118,140,166),vuelco=-50,L=(80,26,30,8,-6,0,0,24))),
  (46,P(loc=(0,-.02,-.03),cuerpo=(1,-3,2),cola=(20,52,90,128,166,216),vuelco=10)),
  (52,P())]),
 # veneno: arquea la cola bien alta sobre el lomo y apunta. El juego la frena en el cuadro 21, larga los chorros y sigue con reposo.
 escupir=(False,[(0,P()),
  (12,P(loc=(0,.25,-.10),cuerpo=(-5,0,0),abd=-5,cola=(40,82,118,142,160,190),R=(80,24,40,6,14,-4,0,30),L=(80,22,40,4,14,-4,0,30))),
  (24,P(loc=(0,.38,-.16),cuerpo=(-8,0,0),abd=-8,cola=(48,92,126,146,156,176),R=(88,24,50,6,24,-4,0,36),L=(88,22,50,4,24,-4,0,36),quel=16)),
  (28,P(loc=(0,-.90,-.10),cuerpo=(5,0,0),abd=2,cola=(94,142,164,178,192,216),R=(84,16,46,0,18,-6,0,20),L=(84,16,46,0,18,-6,0,20),pies={**av(-.7,.14,'12'),**av(-.35,.12,'34')})),
  (40,P())]),
 # se levanta, abre las pinzas y sacude la cola: arranque de pelea o segunda fase
 amenaza=(False,[(0,P()),
  (10,P(loc=(0,.05,-.22),cuerpo=(4,0,0),R=(50,10,-4,-4,-34,-10,0,0),L=(50,10,-4,-4,-34,-10,0,0),cola=(14,40,72,106,142,190))),
  (18,P(loc=(0,.20,.24),cuerpo=(-14,0,0),abd=4,R=(84,54,50,48,14,44,0,48),L=(84,54,50,48,14,44,0,48),cola=(40,72,100,122,140,168),quel=24)),
  *[(18+4*i,P(loc=(0,.20,.23+.02*(i%2)),cuerpo=(-13,0,3*(-1)**i),abd=4,R=(84,54,50,48,14,44,0,48 if i%2 else 8),L=(84,54,50,48,14,44,0,8 if i%2 else 48),cola=(40,72,100,122,140,168),vuelco=13*(-1)**i,quel=24*(i%2))) for i in range(1,8)],
  (66,P())]),
 golpe_recibido=(False,[(0,P()),
  (3,P(loc=(.05,.30,-.10),cuerpo=(-8,8,7),abd=3,R=(94,30,58,16,30,10,0,40),L=(90,20,50,10,20,0,0,36),cola=(36,74,116,156,196,238),vuelco=-16,quel=20)),
  (8,P(loc=(.04,.24,-.12),cuerpo=(-6,5,4),abd=5,R=(88,24,48,8,20,0,0,30),L=(84,18,40,4,10,-4,0,28),cola=(20,48,80,112,146,190),vuelco=8)),
  (20,P())]),
 # se le vence la cola, cae y se cierra
 muerte=(False,[(0,P()),
  (6,P(loc=(0,.25,.10),cuerpo=(-11,4,5),abd=5,R=(92,60,64,56,40,50,0,48),L=(92,56,64,52,40,44,0,48),cola=(48,90,120,140,150,160),vuelco=12,quel=24)),
  (18,P(loc=(.04,.22,.04),cuerpo=(-11,3,8),abd=8,R=(90,50,60,40,34,30,0,40),L=(90,46,60,36,34,24,0,40),cola=(44,80,104,118,126,134),vuelco=26,quel=10)),
  (30,P(loc=(.06,.05,-.40),cuerpo=(3,2,7),abd=0,R=(84,18,44,2,14,0,0,20),L=(84,16,44,0,14,-2,0,18),cola=(22,40,48,46,40,34),vuelco=44,pies={**av(0,0,'14',.12),**av(0,0,'23',.22)})),
  (37,P(loc=(.06,.02,-.48),cuerpo=(2,2,4),abd=0,R=(82,4,40,-6,10,-3,0,8),L=(82,4,40,-6,10,-3,0,8),cola=(8,4,-1,-5,-1,2),vuelco=52,pies={**av(0,0,'14',.2),**av(0,0,'23',.35)})),
  (42,P(loc=(.06,.02,-.45),cuerpo=(1,2,4),abd=1,R=(82,1,40,-7,10,-3,0,10),L=(82,1,40,-7,10,-3,0,10),cola=(12,9,1,-6,-3,2),vuelco=52,pies={**av(0,0,'14',.2),**av(0,0,'23',.35)})),
  (50,P(loc=(.06,.02,-.50),cuerpo=(2,2,4),abd=0,R=(82,4,40,-6,8,-3,0,4),L=(82,4,40,-6,8,-3,0,4),cola=(8,4,-1,-5,-1,8),vuelco=53,pies={**av(0,0,'14',.2),**av(0,0,'23',.35)})),
  (72,P(loc=(.06,.02,-.50),cuerpo=(2,2,4),abd=0,R=(82,4,40,-6,4,-3,0,0),L=(82,4,40,-6,4,-3,0,0),cola=(8,4,-1,-5,-1,14),vuelco=54,quel=-6,pies={**av(0,0,'14',.2),**av(0,0,'23',.35)}))]),
)
