"""take the pictures out of a .glb and point it at shared files"""
import json,struct,os,sys,hashlib
def rd(p):
    d=open(p,'rb').read();n=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+n]);return j,d[20+n+8:] if len(d)>20+n else b''
def slim(src,dst,texdir,rel,base=None):
    j,b=rd(src);bv=j.get('bufferViews',[]);drop=set()
    for i in j.get('images',[]):
        if 'bufferView' in i:
            v=bv[i['bufferView']];x=b[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']];drop.add(i.pop('bufferView'));e='.png' if 'png' in i.pop('mimeType') else '.jpg'
        else:p=os.path.normpath(os.path.join(base,i['uri']));x=open(p,'rb').read();e=os.path.splitext(p)[1]
        nm=os.path.splitext(i.get('name','t'))[0].split('.')[0]+e;
        alt='/home/claude/w/tex/'+nm[:-4]+'.jpg'
        if nm.startswith('Barrel_') and os.path.exists(alt):x=open(alt,'rb').read();nm=nm[:-4]+'.jpg'
        f=os.path.join(texdir,nm)
        if os.path.exists(f) and open(f,'rb').read()!=x:nm=hashlib.md5(x).hexdigest()[:5]+'_'+nm;f=os.path.join(texdir,nm)
        open(f,'wb').write(x);i['uri']=rel+nm
    out=b'';mp={};nb=[]
    for k,v in enumerate(bv):
        if k in drop:continue
        while len(out)%4:out+=b'\0'
        o=v.get('byteOffset',0);w=dict(v);w['byteOffset']=len(out);out+=b[o:o+v['byteLength']];mp[k]=len(nb);nb.append(w)
    for a in j.get('accessors',[]):
        if 'bufferView' in a:a['bufferView']=mp[a['bufferView']]
    j['bufferViews']=nb
    while len(out)%4:out+=b'\0'
    j['buffers']=[{'byteLength':len(out)}];s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
    open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(s)+len(out))+struct.pack('<I4s',len(s),b'JSON')+s+struct.pack('<I4s',len(out),b'BIN\0')+out)
