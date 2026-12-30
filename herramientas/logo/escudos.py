# Variantes del escudo con la esencia del juego. python3 escudos.py CARPETA   (usa las piezas de opciones.py)
import sys,os,math,io,random
fu=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'opciones.py')).read().split('\ndef mon()')[0]; exec(fu)
from PIL import ImageDraw,ImageFont
CRE='#f9e3b4'; OSC='#a81f18'
def disco(aro=ORO): return f'<circle cx="512" cy="512" r="492" fill="{INK}"/><circle cx="512" cy="512" r="462" fill="{aro}"/><circle cx="512" cy="512" r="436" fill="{INK}"/><circle cx="512" cy="512" r="420" fill="{ROJO}"/>'
def tela():
    s=''; A=[math.radians(22.5+i*45) for i in range(8)]
    for a in A: s+=f'M512 512L{512+420*math.cos(a):.0f} {512+420*math.sin(a):.0f}'
    for r in (150,240,330,412):
        for i,a in enumerate(A):
            b=a+math.pi/4; m=a+math.pi/8; s+=f'M{512+r*math.cos(a):.0f} {512+r*math.sin(a):.0f}Q{512+r*.76*math.cos(m):.0f} {512+r*.76*math.sin(m):.0f} {512+r*math.cos(b):.0f} {512+r*math.sin(b):.0f}'
    return f'<path d="{s}" fill="none" stroke="{OSC}" stroke-width="11"/>'
def tarantula(adel,halo=ROJO,g=1.,det=True,t0=None):
    """la araña de arriba: peluda, rodillas naranjas, anillos crema y el moño rojo. adel: las dos patas de adelante"""
    T=[(( -36,-62),(-205,-150),(-300,-235),(-318,-350)),((-40,-30),(-225,-30),(-335,50),(-352,180)),((-34,0),(-180,95),(-240,230),(-205,362))]
    if t0: T[0]=t0; T[1]=((-40,-20),(-215,20),(-325,125),(-350,250)); T[2]=((-34,0),(-150,130),(-205,260),(-165,372))
    P=[[(512+x,500+y) for x,y in q] for q in T]; P=P+[esp(q) for q in P]+adel; F=B=C=''
    pt=lambda q,i,t:(q[i][0]+(q[i+1][0]-q[i][0])*t,q[i][1]+(q[i+1][1]-q[i][1])*t)
    for q in P:
        w=[34*g,37*g,29*g,9*g]; F+=d(peluda(q,w,12))
        # bandas: siguen la misma curva que la pata
        def curva(i,t):
            a,b,c,e=q[max(0,i-1)],q[i],q[i+1],q[min(3,i+2)]
            return tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t*t+(3*b[j]-a[j]-3*c[j]+e[j])*t**3) for j in (0,1))
        def banda(i,a,b,k):
            z=[curva(i,a+(b-a)*n/3) for n in range(4)]; w0=w[i]+(w[i+1]-w[i])*a; w1=w[i]+(w[i+1]-w[i])*b; return d(peluda(z,[w0+(w1-w0)*n/3-k for n in range(4)],7))
        z=[curva(0,.76),curva(0,.9),curva(1,.03),curva(1,.18),curva(1,.34)]; B+=d(peluda(z,[w[1]-6]*5,7)); 
        if det: C+=banda(2,.0,.26,5)
    F+=d(pelota(512,440,104*g,96*g,24,16))+d(pelota(512,640,136*g,152*g,34,30))
    for m in (1,-1): F+=d(giro([(512+m*8,370),(512+m*62,372),(512+m*56,318),(512+m*24,306)]))
    s=f'<path d="{F}" fill="{halo}" stroke="{halo}" stroke-width="40" stroke-linejoin="round"/><path d="{F}" fill="{INK}"/><path d="{B}" fill="{NAR}"/><path d="{C}" fill="{CRE}"/>'
    if det:
        for m in (1,-1): s+=f'<circle cx="{512+m*70}" cy="386" r="11" fill="{ORO}"/><circle cx="{512+m*64}" cy="418" r="9" fill="{ORO}"/>'
    for m in (1,-1):
        X=lambda x:512+m*x
        s+=f'<circle cx="{X(32)}" cy="388" r="{25 if det else 33}" fill="{ORO}"/><circle cx="{X(32)}" cy="384" r="{12 if det else 14}" fill="{INK}"/>'
        s+=f'<path d="M512 574Q{X(60)} 486 {X(134)} 510Q{X(112)} 566 {X(134)} 616Q{X(60)} 640 512 574Z" fill="{ROJO}"/><path d="M{X(4)} 590L{X(30)} 720L{X(52)} 690L{X(80)} 700L{X(26)} 588Z" fill="{ROJO}"/>'
    return s+f'<circle cx="512" cy="570" r="27" fill="{ROJO}" stroke="{INK}" stroke-width="9"/>'
def dentro(x,k,y=512): return f'<g transform="translate(512 {y}) scale({k}) translate(-512 {-y})">{x}</g>'
def A(ch=False):
    """la telaraña y la katana parada detrás"""
    s=disco()+('' if ch else tela())+espada((512,1016),(512,6),32 if not ch else 44,o=20,curva=0,lm=.225,mango='#2f3b74')
    return svg(s+dentro(tarantula(FR,det=not ch,g=1 if not ch else 1.12),.88,480))
def objetos():
    I=INK;k=PAP; L=f'fill="none" stroke="{I}" stroke-width="7" stroke-linecap="round"'
    return [
     f'<path d="M-64 24Q-30 -4 0 -50Q30 -4 64 24Q0 50 -64 24Z" fill="{k}"/><path d="M-38 14Q0 30 38 14M-22 -10Q0 0 22 -10" {L}/>',
     f'<path d="M-42 -46H42Q66 0 42 46H-42Q-66 0 -42 -46Z" fill="{k}"/><path d="M-49 -26H49M-49 26H49" {L}/><circle r="13" fill="{I}"/>',
     ''.join(f'<g transform="scale({m} 1)"><path d="M-40 54L22 -34" stroke="{k}" stroke-width="13" stroke-linecap="round"/><path d="M12 -48Q58 -52 62 2Q42 -24 14 -22Z" fill="{k}"/></g>' for m in (1,-1)),
     f'<path d="M-20 -56H20V-44Q54 -34 54 2Q54 36 20 46V58H-20V46Q-54 36 -54 2Q-54 -34 -20 -44Z" fill="{k}"/><path d="M-46 -20H46M-50 2H50M-46 24H46" {L}/>',
     f'<path d="M-12 -46Q-12 -62 0 -62Q12 -62 12 -46Q40 -38 42 6L52 38H-52L-42 6Q-40 -38 -12 -46Z" fill="{k}"/><path d="M-40 12H40" {L}/><circle cy="50" r="12" fill="{k}"/>',
     f'<path d="M0 54L-66 -14Q0 -78 66 -14Z" fill="{k}"/><path d="M0 46L-36 -22M0 46L0 -34M0 46L36 -22" {L}/><circle cy="50" r="11" fill="{k}"/>']
def B(ch=False):
    """2: los seis objetos de los jefes alrededor"""
    if ch: s=disco()+espada((512,960),(512,62),40,o=18,curva=0,lm=.23,mango=INK); return svg(s+tarantula(FR,g=1.1,det=False))
    s=f'<circle cx="512" cy="512" r="492" fill="{INK}"/><circle cx="512" cy="512" r="470" fill="{ORO}"/><circle cx="512" cy="512" r="454" fill="{INK}"/><circle cx="512" cy="512" r="314" fill="{ORO}"/><circle cx="512" cy="512" r="300" fill="{ROJO}"/>'
    for i,o in enumerate(objetos()):
        a=math.radians(-60+i*60); s+=f'<g transform="translate({512+384*math.cos(a):.0f} {512+384*math.sin(a):.0f}) scale(.92)">{o}</g>'
    s+=espada((512,1012),(512,10),27,o=16,curva=0,lm=.2,mango=ROJO)
    return svg(s+f'<g transform="translate(512 512) scale(.67) translate(-512 -512)">{tarantula(FR)}</g>')
FR=[[(476,410),(405,320),(372,235),(400,140)],[(548,410),(619,320),(652,235),(624,140)]]
def C(ch=False):
    """3: el parry: frena el golpe con la katana y saltan chispas"""
    s=disco(); p=[]; q=[]
    for i in range(32):
        a=math.pi*i/16+.05; r=(340 if i%4==0 else 235) if i%2==0 else 95; p.append((512+r*math.cos(a)*1.25,226+r*math.sin(a)*.95)); q.append((512+r*.62*math.cos(a)*1.25,226+r*.62*math.sin(a)*.95))
    s+=f'<g clip-path="url(#k)"><path d="{d(p)}" fill="{ORO}"/><path d="{d(q)}" fill="#fff6dc"/></g>'
    e=espada((90,300),(960,170),34 if not ch else 46,o=20,curva=-16,lm=.25,mango=INK)
    return svg(s+e+dentro(tarantula([[(470,420),(380,395),(250,350),(184,226)],[(554,420),(650,385),(770,300),(808,140)]],det=not ch,g=1 if not ch else 1.12,t0=((-36,-50),(-215,-75),(-330,-50),(-405,60))),.88,600),'<clipPath id="k"><circle cx="512" cy="512" r="420"/></clipPath>')
def lisa(k):
    """la araña del escudo 2: silueta plana y lisa"""
    F=''
    for q in ([(480,470),(370,350),(330,220),(390,130)],[(470,490),(300,410),(195,330),(170,215)],[(470,520),(300,540),(185,610),(140,730)],[(480,540),(370,650),(310,790),(360,900)]):
        for z in (q,esp(q)): F+=d(peluda(z,[30*k,34*k,24*k,7*k]))
    F+=d(pelota(512,440,98*k**.5,92*k**.5,60,0))+d(pelota(512,632,132*k**.5,156*k**.5,60,0)); e=19*k**1.6
    s=f'<path d="{F}" fill="{ROJO}" stroke="{ROJO}" stroke-width="36" stroke-linejoin="round"/><path d="{F}" fill="{INK}"/>'
    for m in (1,-1): s+=f'<circle cx="{512+m*36}" cy="388" r="{e:.0f}" fill="{PAP}"/><path d="M512 634Q{512+m*50} 540 {512+m*82} 572Q{512+m*74} 630 {512+m*84} 696Q{512+m*50} 726 512 634Z" fill="{ROJO}"/>'
    return s
def E_(ch=False):
    """final: el dibujo del 2 con los objetos de la B"""
    c=lambda r,f:f'<circle cx="512" cy="512" r="{r}" fill="{f}"/>'
    if ch: return svg(c(496,INK)+c(450,ROJO)+espada((512,1012),(512,12),34,o=22,curva=0,filo=PAP,lomo=None,mango=INK,guarda=PAP,lm=.21,ink=ROJO)+dentro(lisa(1.3),.94,520))
    s=c(496,INK)+c(478,ROJO)+c(464,INK)+c(326,PAP)+c(314,INK)+c(304,ROJO)
    for i,o in enumerate(objetos()):
        a=math.radians(-60+i*60); s+=f'<g transform="translate({512+390*math.cos(a):.0f} {512+390*math.sin(a):.0f}) scale(.96)">{o}</g>'
    s+=espada((512,1014),(512,8),25,o=20,curva=0,filo=PAP,lomo=None,mango=INK,guarda=PAP,lm=.2,ink=ROJO)
    return svg(s+dentro(lisa(1.15),.64,520))
V={'A':A,'B':B,'C':C} if len(sys.argv)<3 else {'final':E_}; N={'final':'2 + B','A':'A. Telaraña y katana','B':'B. Los objetos de los jefes','C':'C. El parry'}
if __name__=='__main__':
    OUT=sys.argv[1]; f='/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'
    with sync_playwright() as p:
        b=p.chromium.launch(executable_path='/opt/pw-browsers/chromium'); pg=b.new_page(viewport={'width':1024,'height':1024})
        H=Image.new('RGB',(1860,880),'#24405c'); D=ImageDraw.Draw(H)
        for i,(k,v) in enumerate(V.items()):
            im=[]
            for ch in (False,True):
                t=v(ch); open(f'{OUT}/{k}{"_chico" if ch else ""}.svg','w').write(t); pg.set_content('<style>*{margin:0}svg{display:block;width:1024px;height:1024px}</style>'+t); im.append(Image.open(io.BytesIO(pg.screenshot(omit_background=True))).convert('RGBA'))
            G,S=im; G.save(f'{OUT}/{k}.png'); T=[16,24,32,48,64,128,256]; z=[(S if t<=48 else G).resize((t,t),Image.LANCZOS) for t in T]
            z[-1].save(f'{OUT}/{k}.ico',sizes=[(t,t) for t in T],append_images=z[:-1])
            x=30+i*610; D.text((x+290,46),N[k],font=ImageFont.truetype(f,36),fill='white',anchor='mm'); q=G.resize((580,580),Image.LANCZOS); H.paste(q,(x,90),q); X=x+120
            for t in (96,64,48,32): q=(S if t<=48 else G).resize((t,t),Image.LANCZOS); H.paste(q,(X,770-t//2),q); X+=t+34
        H.save(OUT+'/hoja.png'); b.close()
