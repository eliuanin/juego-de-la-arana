"""Los movimientos de Kuroyama en la fase 2, en seis patas, y el cambio de una fase a la otra. Se escriben igual que los de golpes_kuroyama.py.
Acá las cuatro manos también pisan: una mano más baja que PISA está apoyada, y si cambia de lugar se levanta y vuelve a apoyar.
raip lo corre para atrás, así el medio del cuerpo queda en el origen. Los momentos de los golpes están en juego/jefes/kuroyama/ataques_kuroyama.gd."""
import math
from golpes_kuroyama import G, P, mas, serie, pie, T, APOYA, SEIS, panza, SE_DA, PALMA, PALMA_ATRAS, TROPIEZA

ATRAS = 2.2
FL, FR, NL, NR = (3.9, -6.3, 1.0), (-3.9, -6.3, 1.0), (5.5, -2.7, .95), (-5.5, -2.7, .95)          # dónde pisa cada mano
S6 = P(raip=(0, ATRAS, 0), cad=(.50, 0, 0), lom=(.42, 0, 0), pec=(.40, 0, 0), cab=(-.92, 0, 0), cadp=(0, 0, .25), ml=FL, mlr=(1.45, 0, .15), mr=FR, mrr=(1.5, 0, -.15), med=(1,), nl=NL, nlr=(0, 0, .5), nr=NR, nrr=(0, 0, -.5),
       pl=(.9, 1.5, 0), plr=(0, 0, .5), pr=(-.9, 1.5, 0), prr=(0, 0, -.5), pol=(1,), eli=(.16,), ala=(.10,), zum=(0,))
def m6(**k): return mas(S6, **k)
def paso(p, dy=0., dx=0.): return (p[0] + dx, p[1] + dy, p[2])

# la cornada de costado: ladea la cabeza para un lado, y barre para el otro. d = 1: arranca de su izquierda
def corn_atras(d): return m6(cad=(.46, .10 * d, .16 * d), lom=(.40, 0, .16 * d), pec=(.40, .10 * d, .26 * d), cab=(-.62, .55 * d, .52 * d), cadp=(.5 * d, 1.1, .05), eli=(.10,))
def corn(d): return m6(cad=(.56, 0, -.04 * d), lom=(.46, 0, -.04 * d), pec=(.46, 0, -.06 * d), cab=(-.55, -.30 * d, -.10 * d), jaw=(.5,), cadp=(-.1 * d, -1.7, .0), eli=(.34,), ala=(.2,), ml=paso(FL, -1.5 if d > 0 else 0), mr=paso(FR, 0 if d > 0 else -1.5))
def corn_fin(d): return mas(corn(d), cad=(.52, -.08 * d, -.16 * d), lom=(.42, 0, -.16 * d), pec=(.40, -.08 * d, -.28 * d), cab=(-.72, -.55 * d, -.58 * d), cadp=(-.6 * d, -1.5, .15))
# el martillazo: se alza con el cuerno bien arriba y lo baja con todo
ALZA = m6(cad=(.10, 0, 0), lom=(.02, 0, 0), pec=(-.10, 0, 0), cab=(-.50, 0, 0), jaw=(.3,), cadp=(0, .9, .35), ml=(4.6, -4.2, 6.4), mlr=(.5, 0, .2), mr=(-4.6, -4.2, 6.4), mrr=(.6, 0, -.2), nl=(4.9, -4.3, 3.9), nr=(-4.9, -4.3, 3.9), eli=(.55,), ala=(.35,), zum=(.25,), pol=(.4,))
MARTILLO = m6(cad=(.62, 0, 0), lom=(.42, 0, 0), pec=(.34, 0, 0), cab=(-.50, 0, 0), jaw=(.6,), cadp=(0, -1.6, .15), ml=paso(FL, -1.2), mr=paso(FR, -1.2), eli=(.05,), ala=(.05,))
# la palanca: hunde el cuerno en el piso, se queda, y lo saca para arriba
HUNDE = m6(cad=(.62, 0, 0), lom=(.52, 0, 0), pec=(.50, 0, 0), cab=(-.46, 0, 0), cadp=(0, .8, -.05), ml=paso(FL, .3, .5), mr=paso(FR, .3, -.5), eli=(.05,), ala=(.05,))
HUNDE_2 = mas(HUNDE, cab=(-.30, 0, 0), cadp=(0, 1.3, -.10), tie=(1.,))
PALANCA = m6(cad=(.56, 0, 0), lom=(.46, 0, 0), pec=(.40, 0, 0), cab=(-.62, 0, 0), jaw=(.6,), cadp=(0, -2.2, .1), ml=paso(FL, -1.4, .3), mr=paso(FR, -1.4, -.3), eli=(.30,), ala=(.15,))
PALANCA_FIN = m6(cad=(.12, 0, 0), lom=(.05, 0, 0), pec=(-.08, 0, 0), cab=(-.95, 0, 0), jaw=(.6,), cadp=(0, -1.6, .8), ml=(4.8, -5.6, 5.8), mlr=(.7, 0, .2), mr=(-4.8, -5.6, 5.8), mrr=(.7, 0, -.2), eli=(.5,), ala=(.3,), pol=(.4,))
# las alas: se planta bajo, las abre y zumban cada vez más; el soplo sale cuando echa el cuerpo para adelante
PLANTA = m6(cad=(.42, 0, 0), lom=(.38, 0, 0), pec=(.34, 0, 0), cab=(-.70, 0, 0), cadp=(0, .9, .0), ml=paso(FL, .2, .5), mr=paso(FR, .2, -.5), eli=(1.,), ala=(1.,), zum=(.45,))
JUNTA_6 = mas(PLANTA, cad=(.26, 0, 0), pec=(.20, 0, 0), cab=(-.62, 0, 0), cadp=(0, 1.6, .15), zum=(1.,), tie=(.5,))
SOPLO = mas(PLANTA, cad=(.62, 0, 0), lom=(.44, 0, 0), pec=(.44, 0, 0), cab=(-.80, 0, 0), jaw=(.6,), cadp=(0, -1.2, .0), zum=(1.,))
# la embestida volando: raspa el piso, y sale al ras
def raspa(z, k=1.): return m6(cad=(.62, 0, .04 * z), lom=(.46, 0, 0), pec=(.42, 0, -.04 * z), cab=(-.72, 0, 0), cadp=(0, 1.2 * k, .0), eli=(.9 * k + .1,), ala=(k,), zum=(.35 + .4 * k,), tie=(.3 * k,), pl=(.9, 1.5 + 1.1 * z, 0), pr=(-.9, 1.5 - 1.1 * z, 0))
def vuela(a, alto=.9):
    z = math.sin(a); return m6(cad=(.86, .05 * z, 0), lom=(.42, 0, 0), pec=(.34, 0, 0), cab=(-.88, 0, 0), jaw=(.5,), cadp=(0, -.8, alto + .15 * math.sin(2 * a)), eli=(1.,), ala=(1.,), zum=(1.,), pol=(.3,), ml=(3.0, -5.4, 2.0 + alto + .2 * z), mlr=(1.9, 0, -.2), mr=(-3.0, -5.4, 2.0 + alto - .2 * z), mrr=(1.9, 0, .2),
              nl=(4.6, -.9, 1.6 + alto - .2 * z), nr=(-4.6, -.9, 1.6 + alto + .2 * z), pl=(.6, 2.7, 1.2 + alto + .15 * z), plr=(.9, 0, .3), pr=(-.6, 2.7, 1.2 + alto - .15 * z), prr=(.9, 0, -.3))
FRENA_6 = m6(cad=(.20, 0, 0), lom=(.20, 0, 0), pec=(.16, 0, 0), cab=(-.55, 0, 0), cadp=(0, 1.4, .10), ml=paso(FL, -.9, .6), mr=paso(FR, -.9, -.6), eli=(.7,), ala=(.6,), zum=(.3,))
# subir y caer: el lugar lo lleva el juego; acá va solo la pose
AGACHA = m6(cad=(.52, 0, 0), lom=(.42, 0, 0), pec=(.40, 0, 0), cab=(-.98, 0, 0), cadp=(0, .3, -.05), eli=(1.,), ala=(1.,), zum=(.8,), tie=(.5,), ml=paso(FL, .3, .6), mr=paso(FR, .3, -.6))
def sube(a): return mas(vuela(a, 0.), cad=(.30, .05 * math.sin(a), 0), lom=(.16, 0, 0), pec=(.06, 0, 0), cab=(-.45, 0, 0), cadp=(0, 0, .4), ml=(3.6, -4.6, 3.6), mr=(-3.6, -4.6, 3.6), mlr=(1.2, 0, .2), mrr=(1.2, 0, -.2), pl=(.6, 1.2, 1.2), pr=(-.6, 1.2, 1.2))
def mira_abajo(a): return mas(vuela(a, 0.), cad=(.62, .04 * math.sin(a), 0), lom=(.40, 0, 0), pec=(.34, 0, 0), cab=(-.10, 0, 0), cadp=(0, 0, .4))
CLAVADO = m6(cad=(.62, 0, 0), lom=(.46, 0, 0), pec=(.40, 0, 0), cab=(-.60, 0, 0), jaw=(.6,), cadp=(0, 0, .6), eli=(.25,), ala=(.2,), ml=(4.6, -5.6, 2.8), mr=(-4.6, -5.6, 2.8), nl=(6.0, -2.4, 2.4), nr=(-6.0, -2.4, 2.4), pl=(1.1, 1.8, 1.0), pr=(-1.1, 1.8, 1.0))
APLASTA = m6(cad=(.52, 0, 0), lom=(.44, 0, 0), pec=(.44, 0, 0), cab=(-.98, 0, 0), jaw=(.6,), cadp=(0, 0, -.05), eli=(.75,), ala=(.4,), zum=(0,), ml=paso(FL, -.2, .8), mr=paso(FR, -.2, -.8), nl=paso(NL, 0, .4), nr=paso(NR, 0, -.4))
# la vuelta entera, con el cuerno barriendo todo
def giro(a, k): return m6(rai=(0, 0, a), cad=(.52, 0, .10), lom=(.44, 0, .12), pec=(.42, 0, .20), cab=(-.62, .2, .40), jaw=(.4,), cadp=(0, 0, .35 * k), eli=(1. * k,), ala=(1. * k,), zum=(1. * k,), pol=(1,), ml=(3.6, -5.6, 1.0 + 1.0 * k), mr=(-3.6, -5.6, 1.0 + 1.0 * k), nl=(5.2, -2.6, .95 + .8 * k), nr=(-5.2, -2.6, .95 + .8 * k), pl=(.9, 1.5, .5 * k), pr=(-.9, 1.5, .5 * k))
# parado otra vez, para "todo o nada": las dos palmas, sin abanico
def de_pie(**k): return mas(dict(raip=(0, ATRAS, 0), eli=(.45,), ala=(.3,), zum=(.35,)), **k)
IZQ = mas(PALMA, **de_pie()); IZQ_AT = mas(PALMA_ATRAS, **de_pie(mr=(-3.2, -6.0, 6.4), mrr=(.8, 0, .2)))
DER = P(cad=(.22, 0, .24), lom=(.20, 0, .16), pec=(.24, 0, .30), cab=(-.42, 0, -.58), jaw=(.3,), cadp=(0, -1.8, -.8), mr=(-.3, -9.6, 3.9), mrr=(.5, 0, .05), ml=(4.8, -1.2, 6.4), mlr=(-.2, 0, .3), pr=(.4, -2.4, 0), **de_pie())
DER_AT = P(cad=(-.06, 0, -.26), lom=(-.06, 0, -.20), pec=(-.06, 0, -.28), cab=(.05, 0, .62), cadp=(0, .7, -.35), mr=(-4.1, 1.0, 6.6), mrr=(-.2, 0, -.3), ml=(3.0, -6.0, 6.0), mlr=(.3, 0, -.1), **de_pie())
# tambalearse, y que le corten el ataque
TAMBA = m6(cad=(.62, .16, .08), lom=(.48, 0, 0), pec=(.46, .06, 0), cab=(-.30, .25, .2), jaw=(.6,), cadp=(.7, .3, -.10), ml=paso(FL, .5, .6), mr=paso(FR, -.4, .3), eli=(.5,), ala=(.3,))
TAMBA_2 = mas(TAMBA, cad=(.58, -.18, -.08), pec=(.46, -.06, 0), cab=(-.22, -.28, -.2), cadp=(-.7, .1, -.05), eli=(.3,))

ENTRA = (0, S6)
CORN = [ENTRA, (.50, corn_atras(1)), (.62, corn_atras(1)), (.78, corn(1), 'g'), (.94, corn_fin(1), 'f'), (1.20, corn_atras(-1)), (1.28, corn_atras(-1)), (1.42, corn(-1), 'g'), (1.58, corn_fin(-1), 'f')]
G['arado'] = CORN + [(2.02, ALZA), (2.28, mas(ALZA, cadp=(0, 1.1, .45), tie=(.5,))), (2.45, MARTILLO, 'g'), (2.62, mas(MARTILLO, cab=(-.46, 0, 0))), (2.85, MARTILLO), (3.3, S6)]
G['volteada'] = CORN + [(1.95, HUNDE), (2.46, HUNDE_2), (2.62, PALANCA, 'g'), (2.80, PALANCA_FIN, 'f'), (3.10, PALANCA_FIN), (3.6, S6)]
def carrera(a, n=5): return [(.22 + (a - .34) * i / n, raspa((-1) ** i, .35 + .65 * i / n)) for i in range(n + 1)]
def embiste(a, b): return [ENTRA] + carrera(a) + [(a, vuela(.4), 'g')] + serie(vuela, .4, .4 + 4 * T, a, b, 24)[1:] + [(b + .16, FRENA_6, 'f'), (b + .42, FRENA_6), (b + .72, S6)]
G['tren1'], G['tren2'], G['tren3'] = embiste(.95, 1.95), embiste(.72, 1.72), embiste(1.45, 2.45)
SOPLA = lambda t0, t: [(t0 + (t - t0) * .45, PLANTA), (t - .14, JUNTA_6), (t, SOPLO, 'g'), (t + .18, mas(SOPLO, cadp=(0, -1.4, .0)), 'f')]
G['ventarron'] = [ENTRA] + SOPLA(0, 1.05) + SOPLA(1.23, 1.95) + [(2.35 + .12 * i, raspa((-1) ** i, 1.)) for i in range(4)] + [(2.85, vuela(.4), 'g')] + serie(vuela, .4, .4 + 4 * T, 2.85, 3.85, 24)[1:] + [(4.01, FRENA_6, 'f'), (4.3, FRENA_6), (4.65, S6)]
CAE_DE_ARRIBA = lambda t: [(t - .34, mira_abajo(0)), (t - .22, mas(CLAVADO, cadp=(0, 0, 1.0)), 'f'), (t - .03, CLAVADO, 'l'), (t, APLASTA, 'g'), (t + .20, mas(APLASTA, cadp=(0, 0, .1), eli=(.4,)), 'f'), (t + .40, mas(corn_atras(1), eli=(.3,))), (t + .84, corn_atras(1)), (t + 1.0, corn(1), 'g'), (t + 1.18, corn_fin(1), 'f'), (t + 1.45, corn_fin(1)), (t + 1.85, S6)]
G['peso_muerto'] = [ENTRA, (.30, AGACHA), (.62, AGACHA), (.74, sube(0), 'f')] + serie(sube, 0, 2 * T, .74, 1.24, 12)[1:] + serie(mira_abajo, 0, 3 * T, 1.40, 2.10, 16) + CAE_DE_ARRIBA(2.50)
G['caza'] = [ENTRA, (.30, AGACHA), (.78, AGACHA), (.90, sube(0), 'f')] + serie(sube, 0, 3 * T, .90, 1.60, 16)[1:] + [(1.72, mas(sube(0), cab=(-.95, 0, 0), jaw=(.6,)), 'g')] + serie(mira_abajo, 0, 3 * T, 1.95, 2.60, 16) + CAE_DE_ARRIBA(3.0)
G['revuelo'] = [ENTRA, (.34, corn_atras(-1)), (.46, mas(corn_atras(-1), tie=(.4,), eli=(.6,), ala=(.6,), zum=(.6,)))] + [(.46 + .74 * i / 18, giro(T * (lambda x: x * x * (3 - 2 * x))((i / 18) ** .77), min(i, 18 - i, 4) / 4), 'l') for i in range(1, 19)] + [(1.45, mas(giro(T, 0.), cad=(.5, 0, 0), pec=(.4, 0, 0), cab=(-.9, 0, 0))), (1.75, mas(S6, rai=(0, 0, T)))]
G['todo'] = [ENTRA, (.50, IZQ_AT), (.60, IZQ_AT), (.75, IZQ, 'g'), (.93, DER_AT), (1.09, DER, 'g'), (1.27, IZQ_AT), (1.43, IZQ, 'g'), (1.61, DER_AT), (1.77, DER, 'g'), (1.95, mas(DER, cadp=(0, -1.9, -.8)), 'f'), (2.40, ALZA), (2.66, mas(ALZA, cadp=(0, 1.1, .45), tie=(.6,))), (2.83, MARTILLO, 'g'), (3.05, MARTILLO), (3.40, HUNDE), (3.94, HUNDE_2), (4.10, PALANCA, 'g'), (4.28, PALANCA_FIN, 'f'), (4.60, PALANCA_FIN), (5.1, S6)]
G['alza6'] = [(0, PALANCA), (.20, PALANCA_FIN, 'g'), (.34, mas(PALANCA_FIN, cab=(-1.10, 0, 0), cadp=(0, -1.0, 1.0)), 'f'), (.70, PALANCA_FIN), (1.3, S6)]
G['frena6'] = [(0, vuela(.4)), (.16, FRENA_6, 'f'), (.42, FRENA_6), (.75, S6)]
G['tambalea6'] = [ENTRA, (.22, TAMBA, 'f'), (.75, TAMBA_2), (1.30, TAMBA), (1.85, S6)]
G['clavado6'] = [(0, TAMBA_2), (.5, mas(TAMBA_2, cadp=(-.3, .2, -.25), cab=(.0, 0, 0))), (1.6, mas(TAMBA, cab=(.05, .1, 0), cadp=(0, .2, -.25), tie=(.5,))), (2.1, TAMBA), (2.8, S6)]
G['cae6'] = [ENTRA, (.22, mas(TROPIEZA, raip=(0, ATRAS * .6, 0), eli=(.8,), ala=(.6,), zum=(.8,)), 'f'), (.38, mas(TROPIEZA, raip=(0, 0, .2), ml=(6.0, .4, 9.0), mr=(-6.2, .6, 9.2), eli=(.5,), ala=(.3,)))] + G['cae'][3:]
G['se_levanta6'] = [(0, panza(0)), (.22, mas(panza(0, .3), rai=(-1.75, 0, 0))), (.56, mas(SE_DA, raip=(0, 1.9, .3), eli=(.5,), ala=(.3,), zum=(.6,)), 'g'), (.95, S6), (1.1, S6)]

# el cambio: queda tirado, se da vuelta solo, se mira la mano, se ríe, revolea el abanico y saca las alas. Arranca panza arriba
MIRA_MANO = P(cad=(.04, 0, .06), lom=(.05, 0, .05), pec=(.06, 0, .10), cab=(.42, 0, .18), cadp=(0, .2, -.7), ml=(1.7, -6.7, 6.3), mlr=(-.75, 0, .3), mr=(-5.3, -2.2, 5.6), mrr=(.5, 0, -.3))
def rie(k): return P(cad=(-.12 - .05 * k, 0, 0), lom=(-.08 - .06 * k, 0, 0), pec=(-.10 - .10 * k, 0, 0), cab=(-.28 - .10 * k, .06, 0), jaw=(.35 + .45 * k,), cadp=(0, .4, -.35 + .22 * k), ml=(3.4, -3.6, 5.4 + .2 * k), mlr=(.3, 0, -.6), mr=(-5.6, -1.8, 5.8 + .2 * k), mrr=(.5, 0, -.4))
REVOLEA = P(cad=(.06, 0, .30), lom=(.04, 0, .22), pec=(.04, 0, .36), cab=(-.05, 0, -.70), cadp=(.5, .2, -.7), mr=(-.6, -6.0, 6.0), mrr=(1.3, 0, 1.2), ml=(5.0, -1.6, 6.0))
SUELTA = P(cad=(.02, 0, -.26), lom=(.0, 0, -.20), pec=(-.04, 0, -.34), cab=(-.05, 0, -.30), jaw=(.3,), cadp=(-.7, 0, -.4), mr=(-8.2, -2.2, 8.4), mrr=(.4, -.9, -.6), ml=(3.6, -4.6, 5.6))
ENCOGE = P(cad=(.38, 0, 0), lom=(.30, 0, 0), pec=(.34, 0, 0), cab=(.10, 0, 0), cadp=(0, .4, -1.6), ml=(1.6, -5.4, 4.6), mlr=(.2, 0, -.9), mr=(-1.6, -5.6, 5.0), mrr=(.4, 0, .9), med=(1,), nl=(1.8, -4.6, 3.0), nr=(-1.8, -4.6, 3.0), eli=(0,), tie=(.8,))
ESTALLA = P(cad=(-.16, 0, 0), lom=(-.14, 0, 0), pec=(-.22, 0, 0), cab=(-.30, 0, 0), jaw=(.9,), cadp=(0, .3, .35), ml=(7.4, -2.6, 9.4), mlr=(-.3, .5, .2), mr=(-7.4, -2.6, 9.4), mrr=(-.3, -.5, -.2), med=(1,), nl=(6.6, -2.2, 6.0), nr=(-6.6, -2.2, 6.0), eli=(1.,), ala=(1.,), zum=(1.,))
BRAMA = m6(cad=(.36, 0, 0), lom=(.28, 0, 0), pec=(.16, 0, 0), cab=(-1.05, 0, 0), jaw=(.9,), cadp=(0, .5, .2), eli=(1.,), ala=(1.,), zum=(1.,), tie=(.8,), ml=paso(FL, 0, .5), mr=paso(FR, 0, -.5))
G['cambio'] = [(0, panza(0)), (.30, mas(panza(1.2, .45))), (.60, mas(panza(0, 0))), (1.10, mas(panza(0, 0), cab=(.62, 0, .1))), (1.32, mas(panza(0, .3), rai=(-1.75, 0, 0))), (1.68, SE_DA, 'g'), (1.90, SE_DA), (2.45, MIRA_MANO), (3.15, mas(MIRA_MANO, cab=(.46, 0, .10), mlr=(-.95, 0, .1)))] + \
    [(3.45 + .13 * i, rie(1. if i % 2 == 0 else .1)) for i in range(8)] + [(4.72, REVOLEA), (4.80, REVOLEA), (4.96, SUELTA, 'g'), (5.20, SUELTA, 'f'), (5.70, ENCOGE), (6.10, mas(ENCOGE, cadp=(0, .5, -1.8))), (6.28, ESTALLA, 'r'), (6.95, mas(ESTALLA, cadp=(0, .5, .45))), (7.15, mas(APLASTA, eli=(1.,), ala=(1.,), zum=(.6,)), 'g'), (7.45, mas(APLASTA, eli=(1.,), ala=(1.,), zum=(.8,))), (7.75, BRAMA), (8.45, BRAMA), (8.95, S6)]

# caminar: van de a tres patas, la de adelante y la de atrás de un lado con la del medio del otro
def anda(a, largo=1.5, lado=0., alto=.8):
    u = a / T; L = max(largo, abs(lado)); w = a - APOYA / 2 * T; fa, za = pie(u, L, alto); fb, zb = pie(u + .5, L, alto); z, c = math.sin(w), math.cos(w)
    def pone(p, f, h): return (p[0] + (f if lado else 0), p[1] - (f if largo else 0), p[2] + h)
    def atras(s, f, h): return (.9 * s + (f if lado else 0), 1.5 - (f if largo else 0), h)
    return m6(cad=(.50 + .02 * math.cos(2 * w), .05 * c, .05 * z), lom=(.42, -.03 * c, .02 * z), pec=(.40, -.04 * math.cos(w - .4), -.07 * math.sin(w - .3)), cab=(-.92 + .04 * math.cos(2 * w - .8), .03 * c, .06 * math.sin(w - .6)), cadp=(.16 * c, 0, .22 + .10 * math.cos(2 * w - .4)),
              ml=pone(FL, fa, za), mr=pone(FR, fb, zb), nl=pone(NL, fb, zb), nr=pone(NR, fa, za), pl=atras(1, fa, za), pr=atras(-1, fb, zb), eli=(.18 + .03 * math.cos(2 * w),))
G['camina6'] = serie(anda, 0, T, 0, 1.0, 40)
G['costado6'] = serie(lambda a: anda(a, 0., 1.1, .7), 0, T, 0, 1.0, 40)
G['pivota6'] = serie(lambda a: anda(a, 0., 0., .6), 0, T, 0, 1.0, 40)
def respira(a): r = .5 - .5 * math.cos(a); return m6(cad=(.50 - .03 * r, .02 * math.sin(a), 0), pec=(.40 - .04 * r, 0, .03 * math.sin(a)), cab=(-.92 + .06 * r, .03 * math.sin(a - .5), .07 * math.sin(a - .6)), cadp=(.08 * math.sin(a), 0, .25 + .14 * r), eli=(.16 + .10 * r,), ala=(.10 + .05 * r,), jaw=(.12 * r,))
G['reposo6'] = serie(respira, 0, T, 0, 2.4, 24)

SEIS.update(('arado', 'volteada', 'tren1', 'tren2', 'tren3', 'ventarron', 'peso_muerto', 'caza', 'revuelo', 'todo', 'alza6', 'frena6', 'tambalea6', 'clavado6', 'cae6', 'se_levanta6', 'cambio', 'camina6', 'costado6', 'pivota6', 'reposo6'))
