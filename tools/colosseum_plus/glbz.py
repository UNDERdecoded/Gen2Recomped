# glbz.py: same-facing faces of ONE .glb lying in one plane (they flash). scan(file) -> list of (area, contrast, triA, triB)
import json,struct,io,sys,os,glob,math
import numpy as np
from PIL import Image
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def load(p):
    b=open(p,"rb").read(); o=12; js=None; bn=b""
    while o<len(b):
        n,t=struct.unpack_from("<II",b,o); c=b[o+8:o+8+n]; o+=8+n
        if t==0x4E4F534A: js=json.loads(c)
        elif t==0x004E4942: bn=c
    return js,bn
def acc(j,bn,i,raw=False):
    a=j["accessors"][i]; n=NC[a["type"]]; dt=np.dtype(CT[a["componentType"]]); v=j["bufferViews"][a["bufferView"]]
    off=v.get("byteOffset",0)+a.get("byteOffset",0); st=v.get("byteStride") or n*dt.itemsize
    r=np.ndarray((a["count"],n),dt,bn,off,(st,dt.itemsize)).copy()
    if raw: return r,off,st,dt
    if a.get("normalized"): r=r.astype(np.float64)/np.iinfo(dt).max
    return r
def loc(n):
    if "matrix" in n: return np.array(n["matrix"],float).reshape(4,4).T
    m=np.eye(4); x,y,z,w=n.get("rotation",[0,0,0,1]); s=n.get("scale",[1,1,1])
    R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
    m[:3,:3]=R*np.array(s); m[:3,3]=n.get("translation",[0,0,0]); return m
def worlds(j):
    W=[None]*len(j["nodes"]); ch={c for n in j["nodes"] for c in n.get("children",[])}
    def go(i,P):
        W[i]=P@loc(j["nodes"][i]); [go(c,W[i]) for c in j["nodes"][i].get("children",[])]
    [go(i,np.eye(4)) for i in range(len(j["nodes"])) if i not in ch]; return W
def tris(j,bn):
    W=worlds(j); P=[];C=[];U=[];M=[];V=[];pid=0; prims=[]
    for ni,n in enumerate(j["nodes"]):
        if "mesh" not in n: continue
        w=np.eye(4) if "skin" in n else W[ni]
        for pr in j["meshes"][n["mesh"]]["primitives"]:
            A=pr["attributes"]; p=acc(j,bn,A["POSITION"]).astype(float); p=p@w[:3,:3].T+w[:3,3]
            ix=acc(j,bn,pr["indices"]).ravel().astype(int) if "indices" in pr else np.arange(len(p))
            c=acc(j,bn,A["COLOR_0"])[:,:3].astype(float) if "COLOR_0" in A else np.ones((len(p),3))
            if c.max()>1.01: c=c/255
            u=acc(j,bn,A["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in A else np.zeros((len(p),2))
            nr=acc(j,bn,A["NORMAL"]).astype(float)@w[:3,:3].T if "NORMAL" in A else np.zeros((len(p),3))
            t=ix[:len(ix)//3*3].reshape(-1,3)
            P.append(p[t]);C.append(c[t]);U.append(u[t]);M.append(np.full(len(t),pid));V.append(np.concatenate([np.full((len(t),1),pid),t],1)); prims.append((ni,pr,nr[t].mean(1))); pid+=1
    if not P: return None
    return np.concatenate(P),np.concatenate(C),np.concatenate(U),np.concatenate(M),np.concatenate(V),prims,np.concatenate([q[2] for q in prims])
class Tex:
    def __init__(s,j,bn): s.j,s.bn,s.c=j,bn,{}
    def at(s,pr,uv):
        m=s.j["materials"][pr["material"]] if "material" in pr else {}; pb=m.get("pbrMetallicRoughness",{}); f=np.array(pb.get("baseColorFactor",[1,1,1,1])[:3]); bt=pb.get("baseColorTexture")
        if not bt: return f**(1/2.2)
        i=s.j["textures"][bt["index"]]["source"]
        if i not in s.c:
            im=s.j["images"][i]; v=s.j["bufferViews"][im["bufferView"]]; o=v.get("byteOffset",0)
            s.c[i]=np.asarray(Image.open(io.BytesIO(s.bn[o:o+v["byteLength"]])).convert("RGB").resize((64,64),Image.BOX)).astype(float)/255
        a=s.c[i]; return a[int(math.floor((uv[1]%1)*63.99)),int(math.floor((uv[0]%1)*63.99))]*f**(1/2.2)
def clip(a,b):
    def ar(p): return sum(p[k][0]*p[(k+1)%len(p)][1]-p[(k+1)%len(p)][0]*p[k][1] for k in range(len(p)))/2
    if ar(b)<0: b=b[::-1]
    o=list(a)
    for e in range(3):
        p,q=b[e],b[(e+1)%3]; i=o;o=[]
        if not i: return 0,None
        S=[(q[0]-p[0])*(r[1]-p[1])-(q[1]-p[1])*(r[0]-p[0]) for r in i]
        for k in range(len(i)):
            r,s=i[k],i[(k+1)%len(i)]; x,y=S[k],S[(k+1)%len(i)]
            if x>=0:o.append(r)
            if (x>=0)!=(y>=0): t=x/(x-y);o.append((r[0]+(s[0]-r[0])*t,r[1]+(s[1]-r[1])*t))
    if len(o)<3: return 0,None
    return abs(ar(o)),(sum(x[0] for x in o)/len(o),sum(x[1] for x in o)/len(o))
def scan(j,bn,eps=0.012,mina=0.02,contrast=True,opp=False):
    T=tris(j,bn)
    if T is None: return [],None
    P,C,U,M,V,prims,VN=T
    N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); L=np.linalg.norm(N,axis=1); ok=L>1e-5; N[ok]/=L[ok][:,None]
    fl=(N*VN).sum(1)<0; N[fl]*=-1
    if opp: SG=np.where((N@np.array([1,1.013,1.027]))<0,-1,1); N=N*SG[:,None]
    D=(N*P[:,0]).sum(1)
    if contrast: tex=Tex(j,bn)
    B={}
    kn=np.round(N/0.02).astype(int); kd=np.floor(D/eps).astype(int)
    for i in np.nonzero(ok)[0]: B.setdefault((*kn[i],),{}).setdefault(kd[i],[]).append(i)
    out=[]
    for kk,byd in B.items():
        for d,l in byd.items():
            up=byd.get(d+1,[]); al=l+up
            if len(al)<2: continue
            ax=int(np.argmax(np.abs(N[l[0]]))); uv=[a for a in range(3) if a!=ax]; q=P[al][:,:,uv]; lo=q.min(1); hi=q.max(1); idx=np.array(al)
            for a in range(len(l)):
                s=a+1; m=(lo[s:,0]<hi[a,0]-1e-4)&(hi[s:,0]>lo[a,0]+1e-4)&(lo[s:,1]<hi[a,1]-1e-4)&(hi[s:,1]>lo[a,1]+1e-4)&(np.abs(D[idx[s:]]-D[idx[a]])<eps)
                if opp: m&=SG[idx[s:]]!=SG[idx[a]]
                for b in np.nonzero(m)[0]+s:
                    x,c=clip([tuple(r) for r in q[a]],[tuple(r) for r in q[b]])
                    x/=max(abs(N[idx[a]][ax]),.3)
                    if x>mina:
                        ia,ib=idx[a],idx[b]; ct=1.0
                        if contrast:
                            def col(i,t):
                                A=np.array([[t[0][0],t[1][0],t[2][0]],[t[0][1],t[1][1],t[2][1]],[1,1,1]])
                                try:w=np.linalg.solve(A,np.array([c[0],c[1],1]))
                                except Exception:w=np.ones(3)/3
                                return tex.at(prims[M[i]][1],w@U[i])*np.clip(w@C[i],0,1)**(1/2.2)
                            ct=float(np.abs(col(ia,q[a])-col(ib,q[b])).max())
                        out.append((x,ct,ia,ib,abs(D[ia]-D[ib])))
    return out,T
if __name__=="__main__":
    fo=sys.argv[1]; fs=sorted(glob.glob(fo+"/*.glb")); k,n=int(sys.argv[2]),int(sys.argv[3]); fs=fs[k::n]
    w=open(sys.argv[4],"w")
    for f in fs:
        try:
            j,bn=load(f); r,_=scan(j,bn); a=sum(x[0] for x in r); v=sum(x[0] for x in r if x[1]>.05)
            if a>0: w.write(f"{os.path.basename(f)}\t{len(r)}\t{a:.1f}\t{v:.1f}\t{'skin' if j.get('skins') else ''}\n"); w.flush()
        except Exception as e: w.write(f"{os.path.basename(f)}\tERR {e!r}\n")
