import json,struct,sys
for f in sys.argv[1:]:
    d=open(f,'rb').read(); l=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+l])
    for m in j['materials']: m.pop('extensions',None)
    j.pop('extensionsUsed',None)
    nj=json.dumps(j,separators=(',',':')).encode(); nj+=b' '*((4-len(nj)%4)%4)
    rest=d[20+l:]; out=d[:12]+struct.pack('<II',len(nj),0x4E4F534A)+nj+rest
    out=out[:8]+struct.pack('<I',len(out))+out[12:]
    open(f,'wb').write(out); print(f,len(out))
