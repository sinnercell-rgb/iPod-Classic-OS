"""Package an ipodvideo Rockbox zip with Classic 5 active at first boot."""
from pathlib import Path
import subprocess,tempfile
import zipfile,sys,struct,math
src,dst=map(Path,sys.argv[1:])
here=Path(__file__).resolve().parent
files={}
def put(name,data):files['.rockbox/'+name]=data
cfg="""sbs: /.rockbox/wps/Classic5.sbs
wps: /.rockbox/wps/Classic5.wps
fms: -
backdrop: -
foreground color: 151D28
background color: FFFFFF
selector type: bar (gradient)
line selector start color: 69B7F9
line selector end color: 1266BC
line selector text color: FFFFFF
font: /.rockbox/fonts/18-Adobe-Helvetica-Bold.fnt
show icons: off
scrollbar: off
statusbar: top
list separator height: off
ui viewport: -
"""
put('config.cfg',cfg)
put('themes/Classic5.cfg',cfg)
root=here.parent
with tempfile.TemporaryDirectory() as tmp:
    for font in ['18-Adobe-Helvetica-Bold','12-Adobe-Helvetica','16-Adobe-Helvetica-Bold']:
        source=root/'fonts'/(font+'.bdf')
        subprocess.run([root/'tools/convbdf','-f',source],cwd=tmp,check=True)
        put('fonts/'+font+'.fnt',(Path(tmp)/(font+'.fnt')).read_bytes())
put('docs/Classic5-fonts.txt',source.read_bytes().split(b'STARTPROPERTIES')[0])
put('docs/Classic5.txt',(here/'README.md').read_bytes())
put('docs/COPYING', (root/'docs/COPYING').read_bytes())
files['Install.txt']=(here/'Install.txt').read_bytes()
def blend(a,b,t):
    return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
def bmp(w,h,fn):
    data=b''.join(b''.join(bytes(fn(x,y)[::-1]) for x in range(w))+b'\0'*(-3*w%4) for y in reversed(range(h)))
    return struct.pack('<2sIHHIIIIHHIIIIII',b'BM',54+len(data),0,0,54,40,w,h,1,24,0,len(data),0,0,0,0)+data
def base(x,y):
    if y<25:return blend((255,255,255),(196,201,209),y/24)
    if y==25:return (143,150,159)
    return (255,255,255)
def note(x,y):
    return ((x-32)**2/12**2+(y-78)**2/9**2<=1 or (x-72)**2/12**2+(y-70)**2/9**2<=1 or
        37<=x<=43 and 29<=y<=78 or 77<=x<=83 and 21<=y<=70 or 37<=x<=83 and 36<=y+x*.2<=48)
def tile(x,y):
    if note(x,y):return (255,255,255)
    return blend((103,182,251),(18,87,163),y/107)
def symbol(x,y):
    i,y=divmod(y,108)
    X,Y=x-54,y-54
    r=math.hypot(X,Y)
    if i==0:return tile(x,y)
    if i==1:on=6<=abs(X)<32 and 6<=abs(Y)<32
    if i==2:on=13<r<28+8*(math.cos(8*math.atan2(X,Y))>.2)
    if i==3:on=-18<=X<=32 and abs(Y)<(32-X)*.65
    if i==4:on=abs(X)<35 and (-18<=Y<25 or -26<Y<-17 and X<-4)
    if i==5:on=r<24 or 30<r<34
    if i==6:on=r<7 or abs(Y)<abs(X) and (15<r<19 or 27<r<31 or 38<r<42)
    if i==7:on=abs(Y)<26 and abs((Y+9)%18-9)<4 and (-33<X<-24 or -16<X<33)
    if i==8:on=abs(r-32)<3 or (abs(X)<4 and -5<Y<20) or math.hypot(X,Y+16)<5
    if i==9:on=abs(Y)<5 and abs(X)<29 or abs(X+abs(Y)-30)<7 and abs(Y)<24
    colors=[(0,0,0),(101,75,185),(64,87,115),(6,143,146),(40,131,197),(208,54,67),(223,116,36),(29,106,179),(69,91,113),(16,144,122)]
    return (255,255,255) if on else blend(blend(colors[i],(255,255,255),.34),colors[i],y/107)
put('wps/Classic5/icons.bmp',bmp(108,1080,symbol))
put('wps/Classic5/header.bmp' ,bmp(320,240,base))
put('wps/Classic5/note.bmp',bmp(108,108,tile))
put('wps/Classic5/panel.bmp',bmp(139,214,lambda x,y:(165,174,184) if x==0 else blend((209,215,223),(255,255,255),min(1,(y+0.18*x)/150))))
for ext in ('sbs','wps'):put('wps/Classic5.'+ext,(here/('Classic5.'+ext)).read_bytes())
if src.resolve() == dst.resolve(): raise ValueError("Choose a separate output archive")
with zipfile.ZipFile(src) as z:
    if z.testzip() is not None or b'Target: ipodvideo\n' not in z.read('.rockbox/rockbox-info.txt'): raise ValueError("Expected an intact ipodvideo archive")
    if z.read('.rockbox/rockbox.ipod')[4:8]!=b'ipvd': raise ValueError("Unexpected device identifier")
    with zipfile.ZipFile(dst,'w',zipfile.ZIP_DEFLATED) as out:
        for name in z.namelist():
            if name not in files:out.writestr(name,z.read(name))
        for name,data in files.items():out.writestr(name,data)
