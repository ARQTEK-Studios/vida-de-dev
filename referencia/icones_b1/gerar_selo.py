import os, sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import png
rows="""...OOOOOOOOOO...
..OLLLLLLLLLLO..
.OLDDDDDDDDDDLO.
OLDDDDCCCCDDDDLO
OLDDDCCDDCCDDDLO
OLDDDCCDDCCDDDLO
OLDGGGGGGGGGGDLO
OLDGGGGOOGGGGDLO
OLDGGGGOOGGGGDLO
OLDGGGGOOGGGGDLO
OLDGGGGGGGGGGDLO
OLDSSSSSSSSSSDLO
OLDDDDDDDDDDDDLO
.OLDDDDDDDDDDLO.
..OLLLLLLLLLLO..
...OOOOOOOOOO...""".split()
pal={'O':'2a1f3d','L':'b48be5','D':'0c1426','C':'f4e4be','G':'f8bc45','S':'c98a2e'}
assert len(rows)==16 and all(len(r)==16 and r==r[::-1] for r in rows)
png.write(sys.argv[1],16,16,[b''.join(bytes.fromhex(pal[c])+b'\xff' if c in pal else b'\0\0\0\0' for c in r) for r in rows])
