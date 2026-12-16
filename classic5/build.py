"""Package an ipodvideo Rockbox zip with Classic 6 active at first boot."""
from pathlib import Path
import subprocess,tempfile,hashlib,re
import zipfile,sys,struct,math
src,dst=map(Path,sys.argv[1:])
here=Path(__file__).resolve().parent
files={}
def put(name,data):files['.rockbox/'+name]=data
cfg="""root menu order: database, videos, photos, podcasts, plugins, settings, shuffleall, wps, weather, coverflow, playlists, files, system_menu, bookmarks, shortcuts, recording, radio
sbs: /.rockbox/wps/Classic6.sbs
wps: /.rockbox/wps/Classic6.wps
fms: -
backdrop: -
foreground color: 111111
background color: FFFFFF
selector type: bar (gradient)
line selector start color: 65B9F7
line selector end color: 146CC3
line selector text color: FFFFFF
font: /.rockbox/fonts/16-Adobe-Helvetica-Bold.fnt
show icons: off
playlist viewer track display: title from tags
scrollbar: off
statusbar: top
list separator height: off
ui viewport: -
"""
put('config.cfg',cfg)
put('themes/Classic6.cfg',cfg)
root=here.parent
def extended(data, donor):
    # Keep the existing Latin metrics, fill gaps for Greek and Cyrillic.
    extra=(root/'fonts'/donor).read_bytes()
    present=set(map(int,re.findall(rb'^ENCODING (\d+)',data,re.M)))
    glyphs=[]
    for block in re.findall(rb'^STARTCHAR .*?^ENDCHAR\n',extra,re.M|re.S):
        enc=re.search(rb'^ENCODING (\d+)',block,re.M)
        if not enc:continue
        code=int(enc[1])
        if 0x370<=code<=0x52f and code not in present:
            glyphs.append(block)
            present.add(code)
    data=re.sub(rb'^CHARS (\d+)',lambda m:b'CHARS '+str(int(m[1])+len(glyphs)).encode(),data,flags=re.M)
    return data.replace(b'ENDFONT',b''.join(glyphs)+b'ENDFONT')
with tempfile.TemporaryDirectory() as tmp:
    notices=[]
    for font in ['18-Adobe-Helvetica-Bold','12-Adobe-Helvetica','16-Adobe-Helvetica-Bold','16-Adobe-Helvetica','24-Classic6']:
        srcfont='16-Adobe-Helvetica-Bold' if font=='24-Classic6' else font
        data=(root/'fonts'/(srcfont+'.bdf')).read_bytes()
        notices.append(data.split(b'STARTPROPERTIES')[0])
        if font.startswith('18-'):
            data=extended(data,'18-Fixed-Bold.bdf')
        elif not font.startswith('12-'):
            data=extended(data,'15-Adobe-Helvetica.bdf')
        if font=='24-Classic6':
            data=data.replace(b'FONT_ASCENT 13',b'FONT_ASCENT 17').replace(b'FONT_DESCENT 3',b'FONT_DESCENT 7')
        source=Path(tmp)/(font+'.bdf')
        source.write_bytes(data)
        subprocess.run([root/'tools/convbdf','-f',source],cwd=tmp,check=True)
        put('fonts/'+font+'.fnt',source.with_suffix('.fnt').read_bytes())
notices.append((root/'fonts/15-Adobe-Helvetica.bdf').read_bytes().split(b'STARTPROPERTIES')[0])
notices.append(b'Additional glyphs from 18-Fixed-Bold.bdf. Public domain font.')
put('docs/Classic6-fonts.txt',b'\n'.join(notices))
put('docs/Classic6.txt',(here/'README.md').read_bytes())
put('docs/COPYING', (root/'docs/COPYING').read_bytes())
files['Sync Weather.command']=(here/'Sync Weather.command').read_bytes()
for script in sorted((here/'Mac').glob('*')):
    if script.suffix in (".command", ".pl"):files['Mac/'+script.name]=script.read_bytes()
files['Install.txt']=(here/'Install.txt').read_bytes()
def blend(a,b,t):
    return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
def bmp(w,h,fn):
    data=b''.join(b''.join(bytes(fn(x,y)[::-1]) for x in range(w))+b'\0'*(-3*w%4) for y in reversed(range(h)))
    return struct.pack('<2sIHHIIIIHHIIIIII',b'BM',54+len(data),0,0,54,40,w,h,1,24,0,len(data),0,0,0,0)+data
def base(x,y):
    if y<20:return blend((255,255,255),(197,201,206),y/19)
    if y==20:return (130,136,142)
    return (255,255,255)
def playing(x,y):
    if 54<=x<=265 and 206<=y<=217:
        if x in (54,265) or y in (206,217):return (158,167,176)
        return blend((186,194,204),(244,247,250),(y-207)/9)
    return base(x,y)
def cover(x,y):
    i,y=divmod(y,240)
    sky,low,sun,land=[
        ((34,30,89),(255,114,77),(255,221,146),(40,21,65)),
        ((8,48,74),(49,204,194),(240,249,206),(4,53,94)),
        ((240,76,51),(255,200,102),(255,238,175),(108,28,66)),
        ((17,19,55),(134,91,193),(234,217,243),(17,12,53))][i]
    c=blend(sky,low,min(1,y/153))
    if (x-116)**2+(y-98)**2 < (47+7*i)**2: c=sun
    for j in range(5):
        edge=133+j*21+17*math.sin(x/49+j*2+i)+5*math.sin(x/14+i+j)
        if y>edge: c=blend(low,land,.35+.16*j)
    if i==1:
        r=math.hypot(x-118,y-122)
        c=blend(sky,low,y/240)
        if r<113:
            shine=.28*math.cos(2*math.atan2(y-122,x-118)+.6)**12
            c=blend((12,18,24),(170,208,215),shine+.06*(int(r)%3))
        if r<38:c=(227,85,54) if y<122 else (253,171,87)
        if r<4:c=(15,20,25)
    if i==2:
        c=blend(low,sky,y/240)
        for j in range(13):
            if y>61+11*j+27*math.cos(x/33+j/4):
                c=blend((251,224,174),(89,14,54),j/12)
    g=((x*177+y*271+x*y*3)%9)-4
    return tuple(min(255,max(0,k+g)) for k in c)
put('wps/Classic6/carousel.bmp',bmp(240,960,cover))
put('wps/Classic6/playing.bmp',bmp(320,240,playing))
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
    if i==10:
        if abs(X)<24 and abs(Y)<27: return tile(x*2-54,y*2-54)
        if abs(X)<26 and abs(Y)<29:return (255,255,255)
        if 28<abs(X)<48 and abs(Y)<33-abs(X)*.35:
            return (235,141,84) if X<0 else (109,179,164)
        return blend((25,33,49),(77,92,118),y/107)
    if i==11:
        on=(abs(Y)<28 and abs(X)<36 and (abs(Y)>23 or abs(X)>30) and not(abs(Y)>23 and x%12<6)) or (-10<X<18 and abs(Y)<(18-X)*.65)
        return (255,255,255) if on else blend((89,105,129),(15,22,32),y/107)
    if i==12:
        a=math.atan2(Y,X)+math.pi
        if r<12:return (255,190,20)
        if r<30+10*math.cos(10*a):return (255,130+int(60*math.cos(10*a)),15)
        return blend((96,183,250),(43,137,68),y/108)
    if i==13:
        on=(abs(X)<30 and abs(abs(Y)-min(19,abs(X)*1.1))<3) or (15<X<34 and abs(abs(Y)-19)<34-X and X>23)
        return (255,255,255) if on else blend((113,210,172),(10,122,104),y/108)
    if i==14:
        if math.hypot(X+14,Y+13)<21:return (255,203,39)
        if (math.hypot(X-6,Y)<19 or math.hypot(X+14,Y-10)<15 or math.hypot(X-23,Y-13)<12 or (-15<X<24 and 8<Y<25)):return (250,252,255)
        return blend((42,130,220),(100,207,251),y/108)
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
def panel(x,y):
    return (248,248,248)

def polished(x,y):

    i,y=divmod(y,108)
    X,Y=x-54,y-54
    d=math.hypot(max(abs(X)-35,0),max(abs(Y)-35,0))-11
    bg=panel(x,y)
    if d>0:return blend(bg,(50,60,78),max(0,1-d/6)*.23)
    c=symbol(x,108*i+y)
    if c==(255,255,255):return (250,250,247)
    c=blend(c,(255,255,255),.25 if Y < -5-X*X/150 else .01)
    return blend(c,bg,.35) if d>-1 else c
def fallback(x,y):
    if x<6 or x>=122:return (255,255,255)
    top=3+(121-x)*9//116
    h=122-2*top
    v=y-top
    if v<0 or v>h+26:return (255,255,255)
    c=tile((x-6)*108//116,min(v,2*h-1-v)*108//h)
    return c if v<h else blend((255,255,255),c,.3*((h+27-v)/27)**2)
def progress(x,y):
    return blend((107,202,255),(18,97,192),y/9)
put('wps/Classic6/progress.bmp',bmp(210,10,progress))
put('wps/Classic6/icons.bmp',bmp(108,1620,polished))

def battery(x,y):
    i,y=divmod(y,14)
    if (x<28 and (x in (0,27) or y in (0,13))) or (x>=28 and 4<=y<=9):
        return (70,75,82)
    if x>=28:return (255,0,255)
    if x in (1,26) or y in (1,12) or x>2+round(23*i/10):return (246,248,250)
    return blend((246,135,125),(173,27,22),y/13) if i<2 else blend((171,228,124),(37,143,32),y/13)
def transport(x,y):
    i,y=divmod(y,14)
    lit=(i==0 and 1<x<13 and abs(y-6.5)<(14-x)*.58 or i==1 and x in (2,3,4,8,9,10))
    return (23,125,214) if lit else (255,0,255)
put('wps/Classic6/battery.bmp',bmp(30,154,battery))
put('wps/Classic6/play.bmp',bmp(14,28,transport))
put('rocks/demos/pictureflow_emptyslide.bmp',bmp(100,100,lambda x,y:tile(x+4,y+4)))
put('wps/Classic6/header.bmp'  ,bmp(320,240,base))
put('wps/Classic6/note.bmp',bmp(128,150,fallback))
put('wps/Classic6/panel.bmp',bmp(139,214,panel))
for ext in ('sbs','wps'):put('wps/Classic6.'+ext,(here/('Classic6.'+ext)).read_bytes())
if src.resolve() == dst.resolve(): raise ValueError("Choose a separate output archive")
with zipfile.ZipFile(src) as z:
    if z.testzip() is not None or b'Target: ipodvideo\n' not in z.read('.rockbox/rockbox-info.txt'): raise ValueError("Expected an intact ipodvideo archive")
    if z.read('.rockbox/rockbox.ipod')[4:8]!=b'ipvd': raise ValueError("Unexpected device identifier")
    with zipfile.ZipFile(dst,'w',zipfile.ZIP_DEFLATED) as out:
        for name in z.namelist():
            if name.startswith('.rockbox/themes/rockbox_'):
                out.writestr(name.replace('rockbox_', 'system_'), z.read(name))
                continue
            if name in {'.rockbox/rocks/demos/logo.rock', '.rockbox/rocks/demos/pictureflow_splash.bmp'}:continue
            if name not in files:out.writestr(name,z.read(name))
        for name,data in files.items():
            entry=zipfile.ZipInfo(name)
            entry.create_system=3
            entry.external_attr=(0o100755 if name.endswith('.command') else 0o100644)<<16
            out.writestr(entry,data,compress_type=zipfile.ZIP_DEFLATED)

with zipfile.ZipFile(dst,'a',zipfile.ZIP_DEFLATED) as out:
    manifest=''.join(hashlib.sha256(out.read(n)).hexdigest()+'  '+n+'\n'
                     for n in sorted(out.namelist()) if n.startswith('.rockbox/') and not n.endswith('/'))
    out.writestr('Firmware.sha256',manifest.encode())
