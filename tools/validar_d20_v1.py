from pathlib import Path
from PIL import Image
import json,math
ROOT=Path(__file__).resolve().parents[1]; D=ROOT/'assets/art/ui/d20_v1'; M=json.loads((D/'manifest.json').read_text())
count=0
def ck(v,s):
    global count
    assert v,s
    count+=1
def load(name,size):
    im=Image.open(D/name); ck(im.mode=='RGBA',name+' alpha');ck(im.size==size,name+' size');im.load();return im
def cell(im,i,cols):
    x=i%cols*192;y=i//cols*192;return im.crop((x,y,x+192,y+192))
roll=load('dado_rolagem.png',(1536,768))
ck(sorted(M['face_number_map'])==list(range(1,21)),'faces map')
face_images=[]
for face in range(1,21):
    settle=load(f'dado_assentar_{face:02}.png',(768,576))
    last=load(f'dado_face_{face:02}.png',(192,192))
    ck(cell(settle,0,4).tobytes()==cell(roll,31,8).tobytes(),'continuidade da rolagem')
    ck(cell(settle,11,4).tobytes()==last.tobytes(),'continuidade final')
    ck(last.getbbox() is not None,'sprite não vazio')
    box=last.getbbox();ck(box[0]>0 and box[1]>0 and box[2]<192 and box[3]<192,'margens alpha')
    face_images.append(last)
ck(len(set(im.tobytes() for im in face_images))==20,'faces distintas')
for key in M['fx']['keys']:
    im=load(f'fx_{key}.png',(768,768))
    ck(cell(im,0,4).getbbox() is not None,'efeito inicial')
    ck(cell(im,15,4).getbbox() is None,'efeito termina transparente')
load('plataforma.png',(320,80))
for k in ('validar','canary','urgente','alerta','check','dado'):load('icone_'+k+'.png',(20,20))
ck(len(list(D.glob('*.png')))==52,'total de PNG')
for p in sorted(D.glob('*.png')):
    imp=Path(str(p)+'.import')
    ck(imp.exists(),str(p)+' importado')
    s=imp.read_text()
    for linha in ['compress/mode=0','mipmaps/generate=false','process/fix_alpha_border=false']:
        ck(linha in s.splitlines(),str(p)+' '+linha)
print(f'Assets: {count} verificações, 0 falhas.')
