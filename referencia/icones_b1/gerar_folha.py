import sys, os, glob, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import png
ROOT=sys.argv[1]; OUT=sys.argv[2]; K=2.77
A=ROOT+'/assets/art/'
# 5x7 font, columns as bit rows
F={}
def g(ch,s): F[ch]=s.split('/')
for l in """A .###./#...#/#...#/#####/#...#/#...#/#...#
B ####./#...#/####./#...#/#...#/#...#/####.
C .###./#...#/#..../#..../#..../#...#/.###.
D ####./#...#/#...#/#...#/#...#/#...#/####.
E #####/#..../####./#..../#..../#..../#####
F #####/#..../####./#..../#..../#..../#....
G .###./#...#/#..../#.###/#...#/#...#/.###.
H #...#/#...#/#####/#...#/#...#/#...#/#...#
I .###./..#../..#../..#../..#../..#../.###.
J ..###/...#./...#./...#./...#./#..#./.##..
K #...#/#..#./#.#../##.../#.#../#..#./#...#
L #..../#..../#..../#..../#..../#..../#####
M #...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#
N #...#/##..#/#.#.#/#..##/#...#/#...#/#...#
O .###./#...#/#...#/#...#/#...#/#...#/.###.
P ####./#...#/#...#/####./#..../#..../#....
Q .###./#...#/#...#/#...#/#.#.#/#..#./.##.#
R ####./#...#/#...#/####./#.#../#..#./#...#
S .####/#..../#..../.###./....#/....#/####.
T #####/..#../..#../..#../..#../..#../..#..
U #...#/#...#/#...#/#...#/#...#/#...#/.###.
V #...#/#...#/#...#/#...#/#...#/.#.#./..#..
W #...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#
X #...#/#...#/.#.#./..#../.#.#./#...#/#...#
Y #...#/#...#/.#.#./..#../..#../..#../..#..
Z #####/....#/...#./..#../.#.../#..../#####
0 .###./#...#/#..##/#.#.#/##..#/#...#/.###.
1 ..#../.##../..#../..#../..#../..#../.###.
2 .###./#...#/....#/...#./..#../.#.../#####
3 ####./....#/....#/.###./....#/....#/####.
4 ...#./..##./.#.#./#..#./#####/...#./...#.
5 #####/#..../####./....#/....#/#...#/.###.
6 .###./#..../#..../####./#...#/#...#/.###.
7 #####/....#/...#./..#../.#.../.#.../.#...
8 .###./#...#/#...#/.###./#...#/#...#/.###.
9 .###./#...#/#...#/.####/....#/....#/.###.
. ...../...../...../...../...../.##../.##..
, ...../...../...../...../.##../..#../.#...
: ...../.##../.##../...../.##../.##../.....
- ...../...../...../#####/...../...../.....
_ ...../...../...../...../...../...../#####
( ...#./..#../.#.../.#.../.#.../..#../...#.
) .#.../..#../...#./...#./...#./..#../.#...
/ ....#/....#/...#./..#../.#.../#..../#....
+ ...../..#../..#../#####/..#../..#../.....
% ##..#/##..#/...#./..#../.#.../#..##/#..##
! ..#../..#../..#../..#../..#../...../..#..
= ...../...../#####/...../#####/...../.....""".split('\n'):
    g(l[0],l[2:])
F[' ']=['.....']*7
class C:
    def __init__(s,w,h,bg):
        s.w,s.h=w,h; s.d=bytearray(bytes((*bg,255))*(w*h))
    def px(s,x,y,c,a=255):
        if 0<=x<s.w and 0<=y<s.h:
            i=(y*s.w+x)*4
            for k in range(3): s.d[i+k]=(c[k]*a+s.d[i+k]*(255-a)+127)//255
    def rect(s,x,y,w,h,c):
        for yy in range(y,y+h):
            for xx in range(x,x+w): s.px(xx,yy,c)
    def text(s,x,y,t,c,z=2):
        for ch in t.upper():
            for r,row in enumerate(F[ch]):
                for q,v in enumerate(row):
                    if v=='#': s.rect(x+q*z,y+r*z,z,z,c)
            x+=6*z
    def save(s,p): png.write(p,s.w,s.h,[s.d[y*s.w*4:(y+1)*s.w*4] for y in range(s.h)])
def hx(h): return tuple(bytes.fromhex(h))
cache={}
def load(p):
    if p not in cache: cache[p]=png.read(p)
    return cache[p]
def nearest(img,dw,dh):
    w,h,p=img
    return dw,dh,[[p[int((y+.5)*h/dh)][int((x+.5)*w/dw)] for x in range(dw)] for y in range(dh)]
def linear(img,dw,dh):
    w,h,p=img; out=[]
    for y in range(dh):
        v=(y+.5)*h/dh-.5; y0=math.floor(v); fy=v-y0; r=[]
        for x in range(dw):
            u=(x+.5)*w/dw-.5; x0=math.floor(u); fx=u-x0
            s=[0,0,0,0]
            for yy,wy in ((y0,1-fy),(y0+1,fy)):
                for xx,wx in ((x0,1-fx),(x0+1,fx)):
                    q=p[min(max(yy,0),h-1)][min(max(xx,0),w-1)]
                    for k in range(4): s[k]+=q[k]*wx*wy
            r.append(tuple(int(k+.5) for k in s))
        out.append(r)
    return dw,dh,out
def blit(c,img,x,y,tint):
    w,h,p=img
    for j in range(h):
        for i in range(w):
            q=p[j][i]
            if q[3]: c.px(x+i,y+j,[int(q[k]*tint[k]+.5) for k in range(3)],q[3])
W=(1,1,1)
def tint(h): return tuple(v/255 for v in hx(h))
LOCK=(.5,.5,.55)
# entry: (file, logical w, logical h, tint, flag, note, pre-reduce)
def e(path,lw,lh=None,t=W,flag=False,note='',pre=None):
    return dict(path=path,lw=lw,lh=lh or lw,t=t,flag=flag,note=note,pre=pre)
home='ui/celular_v4/icones/'; hud='ui/hud_v1/icones/'; ev='ui/evolucao_v1/icones/'; gl='ui/celular_v4/glifos/'; ex='ui/expediente_v4/icones/'
HOME=[e(home+n+'.png',38,t=LOCK if n in('startup','imoveis','casa','mochila') else W,flag='MILD',note='LOCKED' if n in('startup','imoveis','casa','mochila') else '')
      for n in 'linkadao empregos banco mensagens agenda saude startup garagem imoveis casa mochila estudos evolucao'.split()]
CREAM=tint('f4e4be')
HUD=[e(hud+n+'.png',16) for n in ('sol','lua')]+[e(hud+n+'.png',16,t=CREAM,note='CREAM TINT') for n in ('pausa','normal','rapido','muito_rapido')]
HUD+=[e(ev+n+'.png',16,flag=True) for n in ('energia','humor')]+[e(hud+'estresse.png',16)]
HUD+=[e(hud+n+'.png',16) for n in ('celular','trabalhar')]+[dict(e(hud+n+'.png',28,note='PAUSE MENU, EST. 28'),gold=(n=='continuar')) for n in ('continuar','opcoes','salvar')]
G=lambda n,s,**k: e(gl+n+'.png',s,flag=True,**k)
LINK=[G('maleta',20),G('maleta',14),G('prancheta',16),G('prancheta',14),G('calendario',16),G('calendario',14),G('aguardando',16),G('aguardando',14),
 G('positivo',16),G('positivo',14),G('negativo',16),G('negativo',14),G('contratado',14),G('rejeitado',14),G('proxima-etapa',14),G('filtro',14),G('voltar',14),
 G('busca',16,note='CODE PRE-HALVES TO 16',pre=16),e('linkadao/ui/icone_filtro.png',12,note='FILTER PANEL'),e('linkadao/ui/marca.png',68,15,note='WORDMARK')]
LOGOS=[e('linkadao/logos/'+os.path.basename(p),40) for p in sorted(glob.glob(A+'linkadao/logos/*.png'))]
KAN=[e(ex+'relogio.png',16,t=tint('ffd166'),note='HEADER'),e(ex+'energia.png',16,t=tint('5ee0a0'),note='HEADER'),e(ex+'estresse.png',16,t=tint('ef6f8f'),note='HEADER'),
 e(ex+'cadeado.png',16,t=tint('ef6f8f'),note='NO-ENERGY LOCK')]+[e(ex+n+'.png',16,note='BUTTON') for n in ('zlack','pausa','relogio','check','casa','celular','menu')]
SEAL=[e(home+'selo_cadeado.png',16,note='NEW - NOT WIRED YET')]
SECTIONS=[('PHONE HOME',HOME,'0c1426'),('NEW LOCK SEAL',SEAL,'0c1426'),('HOUSE HUD',HUD,'0c1426'),('LINKADAO',LINK,'0c1426'),('KANBAN',KAN,'140c2e'),('LINKADAO COMPANY LOGOS',LOGOS,'0c1426')]
CREME=hx('f4e4be'); GREY=hx('9a96ab'); RED=hx('ff6b7d'); GOLD=hx('f8bc45')
def header(c,title,n,tot):
    c.text(24,16,f'{title}   PAGE {n}/{tot}',GOLD,3)
    c.text(24,46,'2400X1080, VIEW AT 100%.  A=IN GAME NOW  B=NATIVE SIZE NEAREST  C=NATIVE SIZE LINEAR.  SCALE 2.77.  SIZES: NATIVE / LOGICAL (SCREEN PX)',CREME,2)
def cell(c,en,x,y):
    img=load(A+en['path']); nw,nh=img[0],img[1]
    d=os.path.basename(en['path'])
    c.text(x,y,d,CREME,2)
    if en['flag']: c.text(x+len(d)*12+12,y,'JAGGED (MILD)' if en['flag']=='MILD' else 'JAGGED',RED,2)
    sw,sh=round(en['lw']*K),round(en['lh']*K)
    c.text(x,y+20,f"{nw}X{nh} / {en['lw']}X{en['lh']} ({sw}X{sh})  X{sw/nw:.2f}",GREY,2)
    if en['note']: c.text(x,y+40,en['note'],GREY,2)
    a=nearest(nearest(img,en['pre'],en['pre']) if en['pre'] else img,sw,sh)
    bw,bh=round(nw*K),round(nh*K)
    ims=[a,nearest(img,bw,bh),linear(img,bw,bh)]
    colw=max(130,bw+24,sw+24)
    for i,(lab,im) in enumerate(zip('ABC',ims)):
        cx=x+i*colw
        if sw>150: cx=x
        yy=y+66+(i*(sh+10) if sw>150 else 0); c.text(cx,yy,lab,GOLD,2)
        if en.get('gold'): c.rect(cx+18,yy,im[0],im[1],hx('f8bc45'))
        blit(c,im,cx+18,yy,en['t'])
i=next(k for k,x in enumerate(LINK) if x['path'].endswith('marca.png')); LINK.insert(16,LINK.pop(i))
pages=[]
for title,items,bg in SECTIONS:
    if title=='NEW LOCK SEAL': continue
    if title=='PHONE HOME': items=items+SEAL
    cols,rows=(4,4) if 'LOGOS' not in title else (4,4)
    colsz=590; rowsz=250
    per=cols*rows
    for i in range(0,len(items),per): pages.append((title,items[i:i+per],bg,colsz,rowsz,cols))
for n,(title,items,bg,cw,rh,cols) in enumerate(pages,1):
    c=C(2400,1080,hx(bg)); header(c,title,n,len(pages))
    for i,en in enumerate(items):
        cell(c,en,24+(i%cols)*cw,78+(i//cols)*rh)
    if title=='PHONE HOME' and any(x['path'].endswith('selo_cadeado.png') for x in items):
        # composite preview: locked icons at 38 with the seal at 16, bottom right
        bx,by=24+2*cw,78+3*rh
        c.text(bx,by,'PREVIEW: SEAL ON LOCKED APPS (NOT WIRED)',GOLD,2)
        for j,nm in enumerate(('imoveis','casa','mochila','startup')):
            px_=bx+j*140
            blit(c,nearest(load(A+home+nm+'.png'),105,105),px_,by+30,LOCK)
            blit(c,nearest(load(A+home+'selo_cadeado.png'),44,44),px_+105-44,by+30+105-44,W)
    slug=title.lower().replace(' ','-')
    c.save(f'{OUT}/icon-sheet-{n:02d}-{slug}.png'); print(n,title,len(items))

