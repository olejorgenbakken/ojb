import sys
from PIL import Image,ImageDraw
out,cols,*f=sys.argv[1:]; cols=int(cols); ims=[Image.open(x).convert('RGB') for x in f]; w=max(i.width for i in ims); h=max(i.height for i in ims); r=-(-len(ims)//cols)
o=Image.new('RGB',(cols*(w+6),r*(h+22)),'white'); d=ImageDraw.Draw(o)
for k,(i,n) in enumerate(zip(ims,f)): x,y=k%cols*(w+6),k//cols*(h+22); o.paste(i,(x,y)); d.text((x+2,y+h+4),n.split('/')[-1],fill='black')
o.save(out)
