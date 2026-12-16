"""Run from classic5 with an optional original RC2 header for comparison."""
from pathlib import Path
import tempfile,subprocess,sys,struct,hashlib
with tempfile.TemporaryDirectory() as d:
    root=Path(d)
    f=root/'XUHZ.m4a'
    f.write_bytes(b'size fixture')
    slots=[bytes(512)]*363
    paths=['f40/xuhz.m4a']+['f00/'+hashlib.sha256(str(i).encode()).hexdigest()[:8]+'.m4a' for i in range(180)]
    for leaf in paths:
        path=('/ipod_control/music/'+leaf).encode()
        h=5381
        for c in path:h=(33*h+c)&0xffffffff
        for n in range(32):
            idx=(h+n)%len(slots)
            if slots[idx][0]==0:break
        else:raise ValueError('test map full')
        slots[idx]=struct.pack('<8sI100s176s96s128s',b'COS6NAM2',f.stat().st_size,path,b'Morning Tide' if leaf==paths[0] else b'Other',b'Artist',b'Album')
    out=root/'classic-names.bin'
    out.write_bytes(b''.join(slots))
    for variant in sys.argv[1:]+['']:
        subprocess.run(['cc','-Wall','-Werror','test_paths.c','-o',root/'test']+(['-DREADER="'+str(Path(variant).resolve())+'"'] if variant else []),check=True)
        result=subprocess.run([root/'test',out,f])
        assert result.returncode==(3 if variant else 0)
