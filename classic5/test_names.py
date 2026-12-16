"""Generate a small synthetic Apple database and check the RC2 Mac importer."""
from pathlib import Path
from struct import pack
import subprocess,sys
root=Path(sys.argv[1])
root.mkdir(parents=True,exist_ok=True)
helper=Path(__file__).parent/'Mac/ClassicNames.pl'
def chunk(name,header,body,kind=0):
    return pack('<4sIII',name,header,header+len(body),kind).ljust(header,b'\0')+body
def text(kind,value,fmt):
    data=value.encode('utf-8' if fmt==2 else 'utf-16-le')
    return chunk(b'mhod',24,pack('<4I',fmt,len(data),0,0)+data,kind)
def track(folder,name,title,fmt=1,artist='The Waves',album='Blue Sky'):
    path=f':iPod_Control:Music:{folder}:{name}'
    body=b''.join(text(i+1,s,fmt) for i,s in enumerate([title,path,album,artist]))
    src=root/path[1:].replace(':','/')
    if folder=='F02': body+=text(22,'Various Artists',fmt)
    record=bytearray(chunk(b'mhit',0xf4,body,5 if folder=='F02' else 4))
    record[36:40]=pack('<I',src.stat().st_size if src.exists() else 0)
    return bytes(record)
items=[track('F00','ABCD.mp3','First Light'),track('F01','ABCD.mp3','Second Wind',2),
       track('F00','EFGH.mp3','Wrong Title'),track('F02','WXYZ.m4a','Αθήνα',1,'Ελένη','Νύχτα'),
       track('F00','ZZZZ.mp3','A'*174+'ή'),track('F03','DUPL.mp3','One'),track('F03','DUPL.mp3','Two')]
mhlt=pack('<4sII',b'mhlt',92,len(items)).ljust(92,b'\0')+b''.join(items)
db=bytearray(chunk(b'mhbd',104,chunk(b'mhsd',96,mhlt,1)))
db[20:24]=pack('<I',1)
src=root/'iTunesDB'
out=root/'classic-names.bin'
src.write_bytes(db)
subprocess.run(['perl',helper,src,out],check=True)
raw=out.read_bytes()
assert len(raw)==11*512 and raw.count(b'COS6NAM2')==5
assert b'Various Artists' in raw
assert b'First Light' in raw and b'Second Wind' in raw and 'Αθήνα'.encode() in raw
assert b'dupl.mp3' not in raw and b'A'*174+b'\0' in raw
assert src.read_bytes()==db
for broken in (db[:-1],b'BAD!'+db[4:],db[:204]+b'\xff'*4+db[208:]):
    (root/'bad.db').write_bytes(broken)
    assert subprocess.run(['perl',helper,root/'bad.db',root/'bad.idx'],capture_output=True).returncode
    assert not (root/'bad.idx').exists()
assert subprocess.run(['perl',helper,src,out],capture_output=True).returncode and out.read_bytes()==raw
print("Importer OK")
