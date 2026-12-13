from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math, random
FONT="/usr/share/fonts/opentype/inter/InterDisplay-Black.otf"
import os
if not os.path.exists(FONT): FONT="/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
def font(sz): return ImageFont.truetype(FONT, sz)

def sea(w,h,top=(70,215,235),bot=(8,30,90)):
    img=Image.new("RGB",(w,h))
    px=img.load()
    for y in range(h):
        t=(y/h)**0.9
        c=tuple(int(top[i]+(bot[i]-top[i])*t) for i in range(3))
        for x in range(w): px[x,y]=c
    # light rays
    rays=Image.new("RGBA",(w,h),(0,0,0,0)); d=ImageDraw.Draw(rays)
    random.seed(4)
    for i in range(7):
        x=random.uniform(0.05,0.95)*w; ww=random.uniform(0.03,0.08)*w
        d.polygon([(x,0),(x+ww,0),(x+ww*2.2-0.25*w,h),(x-ww*1.2-0.25*w,h)],fill=(255,255,255,26))
    rays=rays.filter(ImageFilter.GaussianBlur(w/90))
    img=Image.alpha_composite(img.convert("RGBA"),rays)
    return img

def bubbles(img,n,seed=1):
    layer=Image.new("RGBA",img.size,(0,0,0,0)); d=ImageDraw.Draw(layer); w,h=img.size; random.seed(seed)
    for _ in range(n):
        r=random.uniform(0.006,0.022)*w; x=random.uniform(0,w); y=random.uniform(0,h)
        d.ellipse([x-r,y-r,x+r,y+r],outline=(255,255,255,170),width=max(2,int(r/5)),fill=(255,255,255,28))
        d.ellipse([x-r*0.5,y-r*0.6,x-r*0.15,y-r*0.25],fill=(255,255,255,200))
    img.alpha_composite(layer)

def fish(img,cx,cy,L,body,belly,fin,flip=False,stripes=None,glow=None):
    """cute fat fish, L = length"""
    layer=Image.new("RGBA",img.size,(0,0,0,0)); d=ImageDraw.Draw(layer)
    H=L*0.62; O=max(4,int(L*0.035)); dark=(20,18,50,255)
    s=-1 if flip else 1
    def X(dx): return cx+s*dx
    def ell(x0,y0,x1,y1,**k):
        a,b=X(x0),X(x1); d.ellipse([min(a,b),cy+y0,max(a,b),cy+y1],**k)
    def poly(pts,**k): d.polygon([(X(x),cy+y) for x,y in pts],**k)
    if glow:
        g=Image.new("RGBA",img.size,(0,0,0,0)); gd=ImageDraw.Draw(g)
        gd.ellipse([cx-L*0.75,cy-H*0.95,cx+L*0.75,cy+H*0.95],fill=glow+(150,))
        img.alpha_composite(g.filter(ImageFilter.GaussianBlur(L*0.12)))
    # tail, fins (outline by drawing bigger dark first)
    tail=[(-L*0.33,0),(-L*0.62,-H*0.42),(-L*0.55,0),(-L*0.62,H*0.42)]
    top=[(-L*0.12,-H*0.40),(L*0.02,-H*0.78),(L*0.2,-H*0.38)]
    bot=[(-L*0.05,H*0.38),(L*0.0,H*0.68),(L*0.16,H*0.36)]
    for pts in (tail,top,bot):
        poly(pts,fill=fin,outline=dark); d.line([(X(x),cy+y) for x,y in pts+[pts[0]]],fill=dark,width=O,joint="curve")
    ell(-L*0.42,-H*0.5,L*0.46,H*0.5,fill=body,outline=dark,width=O)
    # belly
    m=Image.new("L",img.size,0); md=ImageDraw.Draw(m)
    a,b=X(-L*0.42)+ (O if not flip else -O),X(L*0.46)-(O if not flip else -O)
    md.ellipse([min(a,b),cy-H*0.5+O,max(a,b),cy+H*0.5-O],fill=255)
    bl=Image.new("RGBA",img.size,(0,0,0,0)); bd=ImageDraw.Draw(bl)
    bd.ellipse([cx-L*0.6,cy+H*0.12,cx+L*0.6,cy+H*0.9],fill=belly)
    if stripes:
        for k in (-0.18,0.04):
            a,b=X(L*k),X(L*(k+0.09)); bd.rectangle([min(a,b),cy-H,max(a,b),cy+H],fill=stripes)
    layer.paste(bl,(0,0),Image.composite(bl.split()[3],Image.new("L",img.size,0),m))
    d=ImageDraw.Draw(layer)
    ell(-L*0.42,-H*0.5,L*0.46,H*0.5,outline=dark,width=O)
    # eye, cheek, smile
    ex=L*0.24; er=L*0.105
    ell(ex-er,-H*0.2-er,ex+er,-H*0.2+er,fill=(255,255,255,255),outline=dark,width=max(3,O//2))
    ell(ex-er*0.45,-H*0.2-er*0.55,ex+er*0.65,-H*0.2+er*0.55,fill=dark)
    ell(ex+er*0.05,-H*0.2-er*0.45,ex+er*0.4,-H*0.2-er*0.1,fill=(255,255,255,255))
    ell(L*0.14,H*0.02,L*0.26,H*0.14,fill=(255,130,150,210))
    a,b=X(L*0.27),X(L*0.40)
    d.arc([min(a,b),cy-H*0.02,max(a,b),cy+H*0.2],20 if not flip else 20,160,fill=dark,width=max(3,O//2))
    img.alpha_composite(layer)

def title(img,text,cx,cy,size,fill=(255,225,60),stroke=(25,20,70),shadow=True):
    d=ImageDraw.Draw(img); f=font(size); sw=max(6,size//9)
    if shadow: d.text((cx,cy+size*0.09),text,font=f,anchor="mm",fill=(10,10,40),stroke_width=sw,stroke_fill=(10,10,40))
    d.text((cx,cy),text,font=f,anchor="mm",fill=fill,stroke_width=sw,stroke_fill=stroke)
    # top shine
    d.text((cx,cy),text,font=f,anchor="mm",fill=fill)

def chest(img,cx,cy,w):
    d=ImageDraw.Draw(img,"RGBA"); h=w*0.7; dark=(20,18,50,255); O=max(4,int(w*0.04))
    g=Image.new("RGBA",img.size,(0,0,0,0)); ImageDraw.Draw(g).ellipse([cx-w,cy-h*1.4,cx+w,cy+h*0.6],fill=(255,220,80,150))
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(w*0.2))); d=ImageDraw.Draw(img,"RGBA")
    d.rounded_rectangle([cx-w/2,cy-h*0.1,cx+w/2,cy+h/2],radius=w*0.06,fill=(150,90,40),outline=dark,width=O)
    d.pieslice([cx-w/2,cy-h*0.75,cx+w/2,cy+h*0.35],180,360,fill=(180,110,50),outline=dark,width=O)
    d.rectangle([cx-w/2,cy-h*0.22,cx+w/2,cy-h*0.08],fill=(255,205,60),outline=dark,width=O)
    d.rectangle([cx-w*0.07,cy-h*0.3,cx+w*0.07,cy+h*0.05],fill=(255,225,90),outline=dark,width=O)
    random.seed(3)
    for i in range(7):
        x=cx+random.uniform(-w*0.4,w*0.4); r=w*0.07
        d.ellipse([x-r,cy-h*0.34-r,x+r,cy-h*0.34+r],fill=(255,215,60),outline=dark,width=max(2,O//2))

S=2
def finish(img,size,path):
    img.convert("RGB").resize(size,Image.LANCZOS).save(path)

# ---- icon 512
w=h=512*S
img=sea(w,h)
bubbles(img,26,2)
fish(img,w*0.50,h*0.40,w*0.74,(255,140,40,255),(255,225,150,255),(255,95,40,255),stripes=(255,255,255,255))
fish(img,w*0.18,h*0.72,w*0.22,(90,170,255,255),(200,235,255,255),(60,110,230,255),flip=True)
title(img,"DEEP",w*0.5,h*0.73,int(w*0.21))
title(img,"DIVE",w*0.5,h*0.89,int(w*0.21),fill=(255,255,255))
finish(img,(512,512),"/tmp/art/icon-512.png")

# ---- thumbnail 1
w,h=1920*S,1080*S
img=sea(w,h)
bubbles(img,60,5)
chest(img,w*0.80,h*0.86,w*0.16)
fish(img,w*0.70,h*0.40,w*0.42,(255,140,40,255),(255,225,150,255),(255,95,40,255),stripes=(255,255,255,255))
fish(img,w*0.50,h*0.90,w*0.13,(90,170,255,255),(200,235,255,255),(60,110,230,255))
fish(img,w*0.90,h*0.13,w*0.13,(255,210,60,255),(255,245,180,255),(255,170,30,255),flip=True,glow=(255,230,90))
fish(img,w*0.12,h*0.88,w*0.12,(200,110,255,255),(235,200,255,255),(150,70,230,255),glow=(210,130,255))
title(img,"DEEP",w*0.25,h*0.22,int(h*0.30))
title(img,"DIVE",w*0.25,h*0.50,int(h*0.30),fill=(255,255,255))
title(img,"CATCH RARE CREATURES!",w*0.275,h*0.72,int(h*0.068),fill=(140,255,180))
finish(img,(1920,1080),"/tmp/art/thumbnail-1.png")

# ---- thumbnail 2: depth layers
img=sea(w,h,top=(90,225,240),bot=(30,5,25))
bubbles(img,50,9)
names=[("LAKE",(120,230,150)),("SEA",(120,220,255)),("OCEAN",(110,160,255)),("ABYSS",(255,120,70)),("LOST CITY",(255,225,90))]
d=ImageDraw.Draw(img,"RGBA")
for i,(n,c) in enumerate(names):
    y=h*(0.16+i*0.17)
    d.line([(w*0.05,y),(w*0.40,y)],fill=c+(255,),width=10)
    title(img,n,w*0.14,y-h*0.045,int(h*0.07),fill=c,shadow=False)
fish(img,w*0.47,h*0.20,w*0.12,(255,140,40,255),(255,225,150,255),(255,95,40,255),stripes=(255,255,255,255),flip=True)
fish(img,w*0.47,h*0.52,w*0.15,(90,170,255,255),(200,235,255,255),(60,110,230,255))
fish(img,w*0.50,h*0.86,w*0.17,(255,210,60,255),(255,245,180,255),(255,170,30,255),flip=True,glow=(255,230,90))
title(img,"HOW DEEP",w*0.77,h*0.24,int(h*0.125))
title(img,"CAN YOU",w*0.77,h*0.40,int(h*0.125),fill=(255,255,255))
title(img,"DIVE?",w*0.77,h*0.61,int(h*0.22),fill=(140,255,180))
title(img,"7 WORLDS  •  70+ CREATURES",w*0.77,h*0.83,int(h*0.045),fill=(255,255,255))
finish(img,(1920,1080),"/tmp/art/thumbnail-2.png")
