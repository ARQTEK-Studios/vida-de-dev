import struct, zlib
def read(path):
    d=open(path,'rb').read(); i=8; idat=b''; plte=trns=None
    while i<len(d):
        n=struct.unpack('>I',d[i:i+4])[0]; t=d[i+4:i+8]; c=d[i+8:i+8+n]; i+=12+n
        if t==b'IHDR': w,h,bd,ct,_,_,il=struct.unpack('>IIBBBBB',c)
        elif t==b'PLTE': plte=c
        elif t==b'tRNS': trns=c
        elif t==b'IDAT': idat+=c
    assert il==0 and bd==8 or (ct==3 and il==0), (path,bd,ct,il)
    nch={0:1,2:3,3:1,4:2,6:4}[ct]; raw=zlib.decompress(idat)
    stride=(w*nch*bd+7)//8; bpp=max(1,nch*bd//8); prev=bytearray(stride); rows=[]; p=0
    for y in range(h):
        f=raw[p]; line=bytearray(raw[p+1:p+1+stride]); p+=1+stride
        for x in range(stride):
            a=line[x-bpp] if x>=bpp else 0; b=prev[x]; c=prev[x-bpp] if x>=bpp else 0
            if f==1: line[x]=(line[x]+a)&255
            elif f==2: line[x]=(line[x]+b)&255
            elif f==3: line[x]=(line[x]+(a+b)//2)&255
            elif f==4:
                q=a+b-c; pa,pb,pc=abs(q-a),abs(q-b),abs(q-c)
                line[x]=(line[x]+(a if pa<=pb and pa<=pc else b if pb<=pc else c))&255
        prev=line; rows.append(line)
    out=[]
    for l in rows:
        r=[]
        for x in range(w):
            if ct==3:
                k=(l[x*bd//8]>>(8-bd-(x*bd)%8))&((1<<bd)-1)
                a=trns[k] if trns and k<len(trns) else 255
                r.append((*plte[3*k:3*k+3],a))
            else:
                v=l[x*nch:(x+1)*nch]
                r.append({6:lambda:tuple(v),2:lambda:(*v,255),0:lambda:(v[0],)*3+(255,),4:lambda:(v[0],)*3+(v[1],)}[ct]())
        out.append(r)
    return w,h,out
def write(path,w,h,rows):
    """rows: list of bytes, RGBA"""
    raw=b''.join(b'\0'+bytes(r) for r in rows)
    ch=lambda t,c: struct.pack('>I',len(c))+t+c+struct.pack('>I',zlib.crc32(t+c))
    open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+ch(b'IDAT',zlib.compress(raw,9))+ch(b'IEND',b''))
