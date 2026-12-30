# Opciones de logo, en vector. python3 opciones.py CARPETA
import math,random,sys,io
from PIL import Image
from playwright.sync_api import sync_playwright
OUT=sys.argv[1]; INK='#15121c'; PAP='#f6e6c4'; ROJO='#d5301f'; NAR='#f58a26'; ORO='#ffb52e'
R=random.Random(4)
def d(p,z=True): return 'M'+'L'.join(f'{x:.1f} {y:.1f}' for x,y in p)+('Z' if z else '')
def giro(p):
    # todas las piezas para el mismo lado, así al superponerse no dejan huecos
    return p if sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(p,p[1:]+p[:1]))>0 else p[::-1]
def svg(s,defs=''): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><defs>{defs}</defs>{s}</svg>'
def espada(a,b,w,filo='#f7f5ec',lomo='#a9b6c4',o=0,ink=INK,curva=26,mango='#2f3b74',guarda='#f0b43c',lm=.24,rombos=PAP):
    """katana de a (pomo) a b (punta)"""
    dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); u=(dx/L,dy/L); n=(-u[1],u[0])
    P=lambda t,k:(a[0]+dx*t+n[0]*(k+curva*math.sin(math.pi*t)),a[1]+dy*t+n[1]*(k+curva*math.sin(math.pi*t)))
    T=[lm+(.95-lm)*i/14 for i in range(15)]
    h=[P(t,-w) for t in T]+[P(1,-w*.9)]+[P(.975,w*.35)]+[P(t,w) for t in T[::-1]]
    s=f'<path d="{d(h)}" fill="{filo}" stroke="{ink}" stroke-width="{o}" stroke-linejoin="round"/>'
    if lomo: s+=f'<path d="{d([P(t,w) for t in T]+[P(t,w*.25) for t in T[::-1]])}" fill="{lomo}"/>'
    M=[lm*i/6 for i in range(7)]; s+=f'<path d="{d([P(t,-w*1.1) for t in M]+[P(t,w*1.1) for t in M[::-1]])}" fill="{mango}" stroke="{ink}" stroke-width="{o}" stroke-linejoin="round"/>'
    if rombos:
        for i in range(5):
            t=lm*(i+.6)/5.6; e=.016; s+=f'<path d="{d([P(t,-w*.75),P(t+e,0),P(t,w*.75),P(t-e,0)])}" fill="{rombos}"/>'
    c=P(lm,0); s+=f'<ellipse cx="{c[0]:.0f}" cy="{c[1]:.0f}" rx="{w*.75:.0f}" ry="{w*2.7:.0f}" transform="rotate({math.degrees(math.atan2(dy,dx)):.1f} {c[0]:.0f} {c[1]:.0f})" fill="{guarda}" stroke="{ink}" stroke-width="{o}"/>'
    return s
def peluda(q,ws,pelo=0,paso=26):
    """pata afinada que pasa por los puntos q, con curva suave"""
    p=[]
    for i in range(len(q)-1):
        a,b,c,e=q[max(0,i-1)],q[i],q[i+1],q[min(len(q)-1,i+2)]
        for k in range(12):
            t=k/12; f=lambda j:.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t*t+(3*b[j]-a[j]-3*c[j]+e[j])*t**3); p.append((f(0),f(1),ws[i]+(ws[i+1]-ws[i])*t))
    p.append((*q[-1],ws[-1])); L=[];M=[]
    for i,(x,y,w) in enumerate(p):
        x0,y0=p[max(0,i-1)][:2]; x1,y1=p[min(len(p)-1,i+1)][:2]; l=math.hypot(x1-x0,y1-y0); u=((x1-x0)/l,(y1-y0)/l)
        k=pelo*R.uniform(.5,1.2) if i%2 else 0
        L.append((x-u[1]*(w+k)+u[0]*k,y+u[0]*(w+k)+u[1]*k)); M.append((x+u[1]*(w+k)+u[0]*k,y-u[0]*(w+k)+u[1]*k))
    return giro(L+M[::-1])
def pelota(cx,cy,rx,ry,n,l):
    p=[]
    for i in range(n*2):
        a=math.pi*i/n; k=l*R.uniform(.6,1.2) if i%2 else 0; p.append((cx+(rx+k)*math.cos(a),cy+(ry+k)*math.sin(a)))
    return giro(p)
esp=lambda q:[(1024-x,y) for x,y in q]
def mon():
    """escudo de familia: araña desde arriba, plana, con la katana cruzada por detrás"""
    s=f'<circle cx="512" cy="512" r="490" fill="{INK}"/><circle cx="512" cy="512" r="452" fill="{ROJO}"/><circle cx="512" cy="512" r="418" fill="none" stroke="{PAP}" stroke-width="14"/>'
    s+=espada((512,1000),(512,20),25,o=20,curva=0,filo=PAP,lomo=None,mango=INK,guarda=PAP,rombos=PAP,lm=.23,ink=ROJO)
    F=''
    for q in ([(480,470),(370,350),(330,220),(390,130)],[(470,490),(300,410),(195,330),(170,215)],[(470,520),(300,540),(185,610),(140,730)],[(480,540),(370,650),(310,790),(360,900)]):
        for z in (q,esp(q)): F+=d(peluda(z,[30,34,24,7]))
    F+=d(pelota(512,440,98,92,60,0))+d(pelota(512,632,132,156,60,0))
    s+=f'<path d="{F}" fill="{ROJO}" stroke="{ROJO}" stroke-width="34" stroke-linejoin="round"/><path d="{F}" fill="{INK}"/>'
    for m in (1,-1): s+=f'<circle cx="{512+m*34}" cy="384" r="19" fill="{PAP}"/><path d="M512 634Q{512+m*50} 540 {512+m*82} 572Q{512+m*74} 630 {512+m*84} 696Q{512+m*50} 726 512 634Z" fill="{ROJO}"/>'
    return svg(s)
def ojos():
    """la cara en la oscuridad: vincha, ocho ojos y el filo delante"""
    s=f'<rect x="24" y="24" width="976" height="976" rx="210" fill="{INK}"/><g clip-path="url(#c)"><rect width="1024" height="1024" fill="url(#f)"/>'
    s+=f'<path d="{d(pelota(512,620,430,440,46,46))}" fill="#1b1723"/>'
    s+=f'<path d="M0 330Q512 170 1024 330L1024 190Q512 40 0 190Z" fill="{ROJO}"/><path d="M0 330Q512 170 1024 330L1024 296Q512 136 0 296Z" fill="#8f1a17"/><circle cx="512" cy="172" r="52" fill="{PAP}"/>'
    def o(x,y,r):
        t=''
        for m in (1,-1):
            c=512+m*x; t+=f'<circle cx="{c}" cy="{y}" r="{r*1.35:.0f}" fill="{ORO}" opacity=".13"/><circle cx="{c}" cy="{y}" r="{r}" fill="url(#o)"/><circle cx="{c}" cy="{y}" r="{r*.6:.0f}" fill="{INK}"/><circle cx="{c-r*.24:.0f}" cy="{y-r*.28:.0f}" r="{r*.2:.0f}" fill="#fff8e6"/>'
        return t
    s+=o(152,480,138)+o(376,420,72)+o(392,600,50)+o(140,680,44)
    s+=espada((-190,1010),(1030,690),40,o=22,curva=30,lm=.2)+'</g>'
    s+=f'<rect x="24" y="24" width="976" height="976" rx="210" fill="none" stroke="{INK}" stroke-width="30"/>'
    return svg(s,'<clipPath id="c"><rect x="24" y="24" width="976" height="976" rx="210"/></clipPath><linearGradient id="f" x2="0" y2="1"><stop stop-color="#f2703a"/><stop offset="1" stop-color="#7c1a20"/></linearGradient><radialGradient id="o"><stop offset=".55" stop-color="#ff8a1e"/><stop offset="1" stop-color="#ffd25a"/></radialGradient>')
def tinta():
    """pincel: sol rojo de un trazo sobre papel y la araña colgando de su hilo con la katana"""
    s=f'<rect x="28" y="28" width="968" height="968" rx="150" fill="{INK}"/><rect x="58" y="58" width="908" height="908" rx="124" fill="{PAP}"/>'
    p=[];q=[]
    for i in range(91):
        a=math.radians(-60+i*3.72); w=54*(1-.75*(i/90)**2)+R.uniform(-3,3); p.append((512+(335+w)*math.cos(a),520+(335+w)*math.sin(a))); q.append((512+(335-w)*math.cos(a),520+(335-w)*math.sin(a)))
    s+=f'<path d="{d(p+q[::-1])}" fill="{ROJO}"/><path d="M512 58L512 470" stroke="{INK}" stroke-width="11"/>'
    s+=espada((872,850),(140,190),25,o=0,curva=-22,filo=INK,lomo=None,mango=INK,guarda=ROJO,rombos=PAP,lm=.23)
    F='';B=''
    for z in ([(500,600),(400,520),(350,390),(400,290)],[(490,620),(330,590),(230,500),(215,385)],[(490,650),(330,690),(250,790),(268,890)],[(500,670),(420,760),(400,860),(440,930)]):
        for y in (z,esp(z)):
            F+=d(peluda(y,[24,27,19,4],9)); B+=d(peluda([y[1],((y[1][0]+y[2][0])/2,(y[1][1]+y[2][1])/2)],[27,24],7))
    F+=d(pelota(512,470,118,136,26,30))+d(pelota(512,650,88,82,22,14))
    s+=f'<path d="{F}" fill="{PAP}" stroke="{PAP}" stroke-width="22" stroke-linejoin="round"/><path d="{F}" fill="{INK}"/><path d="{B}" fill="{NAR}"/>'
    for m in (1,-1): s+=f'<circle cx="{512+m*34}" cy="686" r="22" fill="{ORO}"/><circle cx="{512+m*34}" cy="688" r="11" fill="{INK}"/><path d="M512 566Q{512+m*50} 516 {512+m*88} 530Q{512+m*74} 566 {512+m*88} 602Q{512+m*50} 612 512 566Z" fill="{ROJO}"/>'
    return svg(s)
def tela():
    """telaraña como guardamano (tsuba) dorado, con la katana cruzada y dos ojos"""
    s=f'<circle cx="512" cy="512" r="484" fill="{INK}"/><circle cx="512" cy="512" r="440" fill="#262033"/>'
    N=8; A=[math.radians(22.5+i*360/N) for i in range(N)]
    for a in A: s+=f'<path d="M512 512L{512+445*math.cos(a):.0f} {512+445*math.sin(a):.0f}" stroke="{ORO}" stroke-width="20"/>'
    for r in (170,290,405):
        p='';
        for i in range(N):
            a,b=A[i],A[(i+1)%N]; m=a+math.pi/N; p+=(f'M{512+r*math.cos(a):.0f} {512+r*math.sin(a):.0f}' if not i else '')+f'Q{512+r*.74*math.cos(m):.0f} {512+r*.74*math.sin(m):.0f} {512+r*math.cos(b):.0f} {512+r*math.sin(b):.0f}'
        s+=f'<path d="{p}" fill="none" stroke="{ORO}" stroke-width="20" stroke-linejoin="round"/>'
    s+=f'<circle cx="512" cy="512" r="462" fill="none" stroke="{ORO}" stroke-width="36"/><circle cx="512" cy="512" r="484" fill="none" stroke="{INK}" stroke-width="16"/>'
    s+=espada((130,930),(930,70),34,o=26,curva=26,lm=.25,mango=ROJO)
    F=''
    for z in ([(470,480),(360,370),(330,280),(372,190)],[(460,500),(300,440),(220,370),(200,280)],[(460,530),(300,560),(220,640),(205,730)],[(470,550),(380,660),(350,760),(396,850)]):
        for y in (z,esp(z)): F+=d(peluda(y,[27,30,21,6],8))
    F+=d(pelota(512,450,92,86,20,14))+d(pelota(512,610,126,142,26,24))
    s+=f'<path d="{F}" fill="{ROJO}" stroke="{INK}" stroke-width="40" stroke-linejoin="round"/><path d="{F}" fill="{ROJO}"/>'
    for m in (1,-1): s+=f'<circle cx="{512+m*36}" cy="408" r="24" fill="{ORO}"/><circle cx="{512+m*36}" cy="405" r="12" fill="{INK}"/>'
    return svg(s)
V={'mon':mon(),'ojos':ojos(),'tinta':tinta(),'tela':tela()}
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/opt/pw-browsers/chromium'); pg=b.new_page(viewport={'width':1024,'height':1024})
    for k,v in V.items():
        open(f'{OUT}/{k}.svg','w').write(v); pg.set_content('<style>*{margin:0}svg{display:block;width:1024px;height:1024px}</style>'+v); Image.open(io.BytesIO(pg.screenshot(omit_background=True))).convert('RGBA').save(f'{OUT}/{k}.png')
    b.close()

# la araña del juego (figura.py de las láminas: hacer('L1','arana',az=14,el=10,px=1300))
A=Image.open(OUT+'/modelo.png').convert('RGBA'); A=A.resize((1000,round(1000*A.height/A.width)),Image.LANCZOS)
from PIL import ImageDraw
E=2048; c=Image.new('RGBA',(E,E)); D=ImageDraw.Draw(c)
D.ellipse((60,60,E-60,E-60),fill=INK); D.ellipse((112,112,E-112,E-112),fill='#f0b43c'); D.ellipse((112,112,E-112,E-112),fill='#ee6a2c'); D.ellipse((420,240,E-420,1450),fill='#ffc65a')
m=Image.new('L',(E,E)); ImageDraw.Draw(m).ellipse((112,112,E-112,E-112),fill=255); s=Image.new('RGBA',(E,E)); ImageDraw.Draw(s).ellipse((-300,1330,E+300,2900),fill='#8f2420'); c.paste(s,(0,0),Image.composite(m,Image.new('L',(E,E)),s.split()[3]))
c=c.resize((1024,1024),Image.LANCZOS); c.alpha_composite(A,(12,110)); c.save(OUT+'/modelo_logo.png')
