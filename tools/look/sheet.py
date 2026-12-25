"""Puts pictures next to each other: sheet.py <out> <columns> <width of each> <picture…> (needs PIL)."""
import sys
from PIL import Image
out,cols,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); ims=[Image.open(p).convert('RGB') for p in sys.argv[4:]]
ims=[i.resize((w,round(i.height*w/i.width)),Image.LANCZOS) for i in ims]
rows=[ims[k:k+cols] for k in range(0,len(ims),cols)]; hs=[max(i.height for i in r) for r in rows]
o=Image.new('RGB',(cols*w+(cols-1)*8,sum(hs)+8*(len(rows)-1)),'#ff00ff'); y=0
for r,h in zip(rows,hs):
    for c,i in enumerate(r): o.paste(i,(c*(w+8),y))
    y+=h+8
o.save(out)
