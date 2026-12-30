# Dibuja el logo del juego (araña con katana sobre sol rojo) en SVG y lo pasa a PNG e ICO.
# python3 logo.py CARPETA_SALIDA    (pip: pillow playwright)
import math,random,sys,io
from PIL import Image
from playwright.sync_api import sync_playwright
OUT=sys.argv[1]
INK='#14111b'; PELO='#2d2735'; LUZ='#544a60'; NAR='#f58a26'; NARS='#c9591a'; CRE='#f9e3b4'; ROJO='#dd3327'; ROJOS='#96201f'
def arma(chico):
    R=random.Random(5); s=[]; O=16 if not chico else 22
    def pol(p,f,o=O,extra=''): s.append(f'<path d="M'+'L'.join(f'{x:.1f} {y:.1f}' for x,y in p)+f'Z" fill="{f}" stroke="{INK}" stroke-width="{o}" stroke-linejoin="round" {extra}/>')
    def raw(x): s.append(x)
    def borde(a,b,wa,wb,lado,paso,largo):
        """borde peludo de a hacia b"""
        dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); ux,uy=dx/L,dy/L; nx,ny=-uy*lado,ux*lado; n=max(2,round(L/paso)); p=[]
        for i in range(n):
            t=i/n; w=wa+(wb-wa)*t; x,y=a[0]+dx*t+nx*w,a[1]+dy*t+ny*w; p.append((x,y))
            t2=(i+.95)/n; w=wa+(wb-wa)*t2+largo*R.uniform(.6,1.15); p.append((a[0]+dx*t2+nx*w+ux*largo*.6,a[1]+dy*t2+ny*w+uy*largo*.6))
        p.append((b[0]+nx*wb,b[1]+ny*wb)); return p
    def tramo(a,b,wa,wb,col,o=O,paso=36,largo=15):
        if chico: largo*=.7; paso*=1.5
        p=borde(a,b,wa,wb,1,paso,largo)+borde(a,b,wa,wb,-1,paso,largo)[::-1]; pol(p,col,o)
    mez=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    def miembro(ts,paso=30,largo=15,bolas=()):
        """varios tramos con un solo contorno: primero la tinta de todos, después los colores"""
        k=[]
        for a,b,wa,wb,col in ts:
            q=(paso*1.5,largo*.5) if chico else (paso,largo); k.append((borde(a,b,wa,wb,1,*q)+borde(a,b,wa,wb,-1,*q)[::-1],col))
        # la rodilla: una bola que tapa el quiebre
        bo=[(c,rr,col) for c,rr,col in bolas]
        for c,rr,_ in bo: raw(f'<circle cx="{c[0]}" cy="{c[1]}" r="{rr+O}" fill="{INK}"/>')
        for q,_ in k: pol(q,INK,O*2)
        for q,c in k: pol(q,c,0)
        for c,rr,col in bo:
            n=11; pp=[]
            for i in range(n):
                a=2*math.pi*i/n; pp.append((c[0]+rr*.97*math.cos(a),c[1]+rr*.97*math.sin(a))); a+=math.pi/n; pp.append((c[0]+rr*1.13*math.cos(a),c[1]+rr*1.13*math.sin(a)))
            pol(pp,col,0)
    def pata(q,w):
        """q: cadera, rodilla, tobillo, punta"""
        c,r,t,f=q
        T=[(t,f,w*.68,w*.3,PELO),(mez(r,t,.9),mez(t,f,.45),w*.74,w*.6,CRE),(r,t,w*.95,w*.76,PELO),(mez(r,t,.62),mez(r,t,1.0),w*.82,w*.76,NAR),(c,r,w*.95,w,PELO),(mez(c,r,.72),r,w,w*1.05,NAR),(r,mez(r,t,.26),w*1.05,w*.95,NAR)]
        if chico: T=[T[0],T[2],T[3],T[4],T[5],T[6]]
        miembro(T,bolas=[(r,w*1.06,NAR),(t,w*.68,CRE)] if not chico else [(r,w*1.06,NAR)])
    esp=lambda q:[(1024-x,y) for x,y in q]
    # sol
    raw(f'<circle cx="512" cy="500" r="446" fill="{INK}"/><circle cx="512" cy="500" r="420" fill="url(#sol)"/>')
    if not chico:
        raw(f'<circle cx="512" cy="500" r="396" fill="none" stroke="{CRE}" stroke-width="7" opacity=".55"/>')
    # patas de atrás hacia adelante
    P=[[(420,480),(262,205),(120,300),(44,480)],[(390,540),(180,400),(80,570),(46,760)],[(400,610),(222,600),(150,780),(136,960)]]
    if chico: P=[[(420,480),(215,180),(90,330),(50,560)],[(400,600),(170,560),(130,760),(150,960)]]
    for q in P:
        w=35 if not chico else 58; pata(q,w); pata(esp(q),w)
    # abdomen y cabeza peludos
    def bola(cx,cy,rx,ry,n,l,col,o=O):
        p=[]
        for i in range(n):
            a=2*math.pi*i/n; p.append((cx+rx*math.cos(a),cy+ry*math.sin(a))); a+=math.pi/n; k=l*R.uniform(.7,1.2); p.append((cx+(rx+k)*math.cos(a),cy+(ry+k)*math.sin(a)))
        pol(p,col,o)
    n=1 if not chico else .6
    if chico: raw('<g transform="translate(512 520) scale(1.3) translate(-512 -540)">')
    bola(512,392,170,140,int(44*n),34,PELO)
    bola(512,530,194,176,int(40*n),26,PELO)
    # quelíceros
    for m in (1,-1):
        X=lambda x:512+m*x
        raw(f'<path d="M{X(66)} 760 Q{X(96)} 850 {X(38)} 900 Q{X(40)} 830 {X(20)} 770Z" fill="{INK}" stroke="{INK}" stroke-width="{O}" stroke-linejoin="round"/>')
        raw(f'<path d="M{X(4)} 600 Q{X(70)} 560 {X(122)} 612 Q{X(142)} 720 {X(82)} 792 Q{X(30)} 812 {X(8)} 770Z" fill="{"#6b4a40" if not chico else "#8a5f4c"}" stroke="{INK}" stroke-width="{O}"/>')
        if not chico:
            for x,y in((40,650),(78,690),(48,725),(92,640)): raw(f'<path d="M{X(x)} {y}l{m*5} 24l{m*7} -24" fill="{INK}"/>')
    # franja crema de la cara
    pol(borde((330,560),(512,604),-10,-10,1,30,24)+borde((512,604),(694,560),-10,-10,1,30,24)+[(690,530),(512,560),(334,530)],CRE,O*.7)
    # vincha y moño
    raw('<g transform="translate(512 372) scale(.86) translate(-512 -372)">')
    raw(f'<path d="M318 414 Q512 330 706 414 L698 356 Q512 268 326 356Z" fill="{ROJO}" stroke="{INK}" stroke-width="{O}" stroke-linejoin="round"/>')
    for m in (1,-1):
        X=lambda x:512+m*x
        raw(f'<path d="M{X(10)} 300 Q{X(90)} 190 {X(206)} 206 Q{X(176)} 262 {X(200)} 322 Q{X(96)} 356 {X(10)} 318Z" fill="{ROJO}" stroke="{INK}" stroke-width="{O}" stroke-linejoin="round"/>')
        if not chico: raw(f'<path d="M{X(40)} 306 Q{X(110)} 262 {X(150)} 266 Q{X(110)} 290 {X(40)} 306Z" fill="{ROJOS}"/>')
    raw(f'<rect x="474" y="268" width="76" height="80" rx="26" fill="{ROJO}" stroke="{INK}" stroke-width="{O}"/>')
    raw('</g>')
    # ojos
    def ojo(x,y,r):
        for m in (1,-1):
            cx=512+m*x; raw(f'<circle cx="{cx}" cy="{y}" r="{r}" fill="#ffb52e" stroke="{INK}" stroke-width="{O*.8}"/><circle cx="{cx}" cy="{y}" r="{r*(.5 if chico else .64):.0f}" fill="{INK}"/><circle cx="{cx-r*.22:.0f}" cy="{y-r*.26:.0f}" r="{r*.24:.0f}" fill="#fff8e6"/>')
    if chico: ojo(88,480,88); raw('</g>')
    else: ojo(158,540,28); ojo(70,574,27); ojo(166,456,38); ojo(70,480,62)
    # katana
    h0,h1=(552,948),(672,694); tip=(872,60)
    ax,ay=tip[0]-h1[0],tip[1]-h1[1]; L=math.hypot(ax,ay); ux,uy=ax/L,ay/L; nx,ny=-uy,ux; W=23 if not chico else 38
    P=lambda t,k:(h1[0]+ax*t+nx*k-(ux*0)+nx*18*math.sin(math.pi*t),h1[1]+ay*t+ny*k+ny*18*math.sin(math.pi*t))
    izq=[P(i/12*.93,-W) for i in range(13)]; der=[P(i/12*.93,W) for i in range(13)]+[P(.965,W*.55),P(1.0,-W*.75)]
    pol(izq+der[::-1],'#f7f5ec',O*1.1)
    med=[P(i/12*.93,-W+W*.8) for i in range(13)]; raw('<path d="M'+'L'.join(f'{x:.1f} {y:.1f}' for x,y in izq+med[::-1])+'Z" fill="#a9b6c4"/>')
    # patas delanteras que agarran el mango
    w=36
    if not chico:
        for q in ([(350,650),(284,776),(404,862),(530,880)],[(752,630),(846,740),(778,830),(700,790)]):
            c,r,t,f=q; miembro([(t,f,w*.8,w*.55,PELO),(mez(r,t,.8),mez(t,f,.3),w*.82,w*.75,CRE),(r,t,w*.92,w*.8,PELO),(c,r,w,w,PELO),(mez(c,r,.72),r,w,w*1.05,NAR),(r,mez(r,t,.3),w*1.05,w*.95,NAR)],bolas=[(r,w*1.06,NAR),(t,w*.8,CRE)])
    e=(h0[0]-h1[0],h0[1]-h1[1]); l=math.hypot(*e); e=(e[0]/l,e[1]/l); g=(-e[1],e[0]); K=25 if not chico else 36
    pol([(h1[0]+g[0]*K,h1[1]+g[1]*K),(h0[0]+g[0]*K,h0[1]+g[1]*K),(h0[0]-g[0]*K,h0[1]-g[1]*K),(h1[0]-g[0]*K,h1[1]-g[1]*K)],'#3c4a86')
    if not chico:
        for i in range(1,5):
            c=mez(h1,h0,i/5+.02); pol([(c[0]+g[0]*17,c[1]+g[1]*17),(c[0]+e[0]*13,c[1]+e[1]*13),(c[0]-g[0]*17,c[1]-g[1]*17),(c[0]-e[0]*13,c[1]-e[1]*13)],CRE,0)
    if not chico:
        for c,d in (((520,882),(604,874)),((736,806),(646,768))): miembro([(c,d,w*.72,w*.5,PELO)],24,10)
    a=math.degrees(math.atan2(g[1],g[0])); raw(f'<ellipse cx="{h1[0]}" cy="{h1[1]}" rx="{66 if not chico else 80}" ry="22" transform="rotate({a:.1f} {h1[0]} {h1[1]})" fill="#f0b43c" stroke="{INK}" stroke-width="{O}"/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><defs><radialGradient id="sol" cx=".5" cy=".42" r=".62"><stop offset="0" stop-color="#ffcf6b"/><stop offset=".5" stop-color="#f2703a"/><stop offset="1" stop-color="#c3281f"/></radialGradient></defs>'+''.join(s)+'</svg>'
g,c=arma(False),arma(True)
open(OUT+'/logo.svg','w').write(g)
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/opt/pw-browsers/chromium'); pg=b.new_page(viewport={'width':1024,'height':1024})
    def foto(v):
        pg.set_content('<style>*{margin:0}svg{display:block;width:1024px;height:1024px}</style>'+v); return Image.open(io.BytesIO(pg.screenshot(omit_background=True))).convert('RGBA')
    G,C=foto(g),foto(c); b.close()
G.save(OUT+'/logo_1024.png')
T=[16,24,32,48,64,128,256]; ims=[(C if t<=48 else G).resize((t,t),Image.LANCZOS) for t in T]
ims[-1].save(OUT+'/logo.ico',sizes=[(t,t) for t in T],append_images=ims[:-1]); ims[-1].save(OUT+'/icono_256.png')
# hoja de prueba
H=Image.new('RGB',(1500,760),'#1f4e79'); H.paste(Image.new('RGB',(750,760),'#e8e8e8'),(750,0)); q=G.resize((720,720)); H.paste(q,(10,20),q)
x=770
for t,i in zip(T,ims):
    H.paste(i,(x,40),i) if t<256 else H.paste(i,(780,440),i); x+=t+14
for k,t in enumerate((0,1,2,3)):
    z=ims[t].resize((150,150),Image.NEAREST); H.paste(z,(770+k*170,240),z)
H.save('/tmp/logo/hoja.png')
