import numpy as np
from PIL import Image
A=lambda p:np.asarray(Image.open(p).convert("RGB"),np.float32)/255
def fig(name,k,x,y,w,h):
    im=Image.open(name).convert("RGBA"); s=k*1400/3524
    im=im.resize((round(im.width*s),round(im.height*s)),Image.LANCZOS)
    c=Image.new("RGBA",(w,h)); c.paste(im,(x,y)); a=np.asarray(c,np.float32)/255
    return a[...,:3],a[...,3:]
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def build(canvas,f,ox,oy,fade,out,gain,reach,low,size=None):
    base=A(canvas); h,w,_=base.shape; col,al=f
    y,x=np.mgrid[0:h,0:w].astype(np.float32); X=x+ox; Y=y+oy
    r=np.hypot(X-1107,(Y-700)*1.1)
    light=np.clip(gain*np.exp(-r/reach),0.16,1.0)
    light*=1-0.9*smooth(*low,Y)
    if fade: al=al*(1-smooth(*fade,x))[...,None]
    warm=np.array([1.0,0.93,0.82])
    g=col*light[...,None]*warm
    halo=(0.10*np.exp(-r/330))[...,None]*np.array([1,.72,.4])
    img=(base*0.9+halo)*(1-al)+g*al
    im=Image.fromarray((np.clip(img,0,1)*255).astype("uint8"))
    im.save(out+".png"); (im.resize(size,Image.LANCZOS) if size else im).save(out+".webp",quality=93,method=5)
build("ca.png",fig("Lf.png",2.05,-26,110,1080,1920),0,0,None,"adam",1.15,1500,(860,1120))
build("cg.png",fig("Rf.png",1.90,20,-146,2160,1215),1134,299,(1330,1690),"god",1.12,1900,(980,1330),(2560,1440))
