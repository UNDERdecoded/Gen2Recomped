# fixglb.py in.glb out.glb : same-facing faces in one plane set apart by a hair (the smaller face lies on top). Positions only: no new
# vertex, no new draw. Whole boxes are stretched (every vertex of the piece that lies in that plane moves), so no edge opens.
import sys,struct,json,os
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import glbz
from collections import defaultdict
def fix(src,dst,rounds=6):
    j,bn=glbz.load(src); bn=bytearray(bn); first=None; moved=set(); mx=0; dropped=0
    lift=None
    for rd in range(rounds):
        r,T=glbz.scan(j,bytes(bn),contrast=False)
        if first is None: first=(len(r),sum(x[0] for x in r))
        if not r: break
        P,C,U,M,V,prims,VN=T
        size=float((P.reshape(-1,3).max(0)-P.reshape(-1,3).min(0)).max()); d=0.04 if size>30 else (0.025 if size>8 else 0.015)
        # pieces = triangles joined by equal corners
        q=np.round(P/2e-3).astype(np.int64).reshape(-1,3); _,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1,3)
        par=list(range(inv.max()+1))
        def f(a):
            while par[a]!=a: par[a]=par[par[a]]; a=par[a]
            return a
        for a,b,c in inv: par[f(a)]=f(b); par[f(b)]=f(c)
        comp=np.array([f(a) for a in inv[:,0]])
        N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); A=np.linalg.norm(N,axis=1)/2; N=N/np.maximum(2*A,1e-12)[:,None]; N[(N*VN).sum(1)<0]*=-1; D=(N*P[:,0]).sum(1)
        # face groups: (piece, plane); a piece overlapping itself: flat patches joined by equal corners
        sel=sorted({x[2] for x in r}|{x[3] for x in r}); same={x[2] for x in r if comp[x[2]]==comp[x[3]]}|{x[3] for x in r if comp[x[2]]==comp[x[3]]}
        patch={}
        def group(i):
            if i in patch: return patch[i]
            on=np.nonzero((comp==comp[i])&((N@N[i])>.999)&(np.abs(P[:,0]@N[i]-D[i])<.013)&(A>1e-7))[0]
            if i not in same: 
                g=("c",int(comp[i]),int(on[0])); 
                for k in on: patch.setdefault(int(k),g) if int(k) not in same else None
                mem[g]=[int(k) for k in on]; patch[i]=g; return g
            # flood over shared CORNER INDEXES (one face as the exporter wrote it)
            seen={i}; st=[i]; vs=defaultdict(list)
            for k in on:
                for c in range(3): vs[(V[k][0],V[k][1+c])].append(int(k))
            while st:
                k=st.pop()
                for c in range(3):
                    for m in vs[(V[k][0],V[k][1+c])]:
                        if m not in seen: seen.add(m); st.append(m)
            g=("p",min(seen),0)
            for k in seen: patch[k]=g
            mem[g]=list(seen); return g
        mem={}; ov=defaultdict(set)
        dead=set()
        for ar,_,a,b,_ in r:
            if a in dead or b in dead: continue
            ga,gb=group(a),group(b)
            if ga==gb: # one face lies on itself: an exact double goes
                if sorted(inv[a])==sorted(inv[b]): dead.add(max(a,b))
                continue
            ov[ga].add(gb); ov[gb].add(ga)
        area={g:sum(A[k] for k in mem[g]) for g in ov}
        lev={}
        for g in sorted(ov,key=lambda g:(-area[g],g)):
            used={lev[o] for o in ov[g] if o in lev}; l=0
            while l in used or (used and l<max(used)): l+=1
            if used: l=max(used)+1
            lev[g]=min(l,5)
        W=glbz.worlds(j); mv={}
        for g,l in lev.items():
            if not l: continue
            k0=mem[g][0]; n=N[k0]; dd=D[k0]; off=n*(d*l)
            if g[0]=="c": hit=np.nonzero(comp==comp[k0])[0]
            else: hit=np.array(mem[g])
            for k in hit:
                for c in range(3):
                    if abs(P[k][c]@n-dd)<.013: mv.setdefault((int(V[k][0]),int(V[k][1+c])),{})[(g[0],g[1],tuple(np.round(n,2)))]=off
        for (pi,vi),os_ in mv.items():
            ni,pr,_=prims[pi]; w=np.eye(4) if "skin" in j["nodes"][ni] else W[ni]
            a=j["accessors"][pr["attributes"]["POSITION"]]; assert a["componentType"]==5126
            bv=j["bufferViews"][a["bufferView"]]; st=bv.get("byteStride") or 12; o=bv.get("byteOffset",0)+a.get("byteOffset",0)+vi*st
            key=(o,)
            v=np.array(struct.unpack_from("<3f",bn,o)); loc=np.linalg.inv(w[:3,:3])@sum(os_.values())
            struct.pack_into("<3f",bn,o,*(v+loc)); moved.add(o); mx=max(mx,float(np.linalg.norm(sum(os_.values()))))
        for k in dead:
            pi=int(V[k][0]); pr=prims[pi][1]; 
            if "indices" not in pr: continue
            base=int(np.nonzero(M==pi)[0][0]); a=j["accessors"][pr["indices"]]; bv=j["bufferViews"][a["bufferView"]]; dt=np.dtype(glbz.CT[a["componentType"]]); o=bv.get("byteOffset",0)+a.get("byteOffset",0)+(k-base)*3*dt.itemsize
            i0=bytes(bn[o:o+dt.itemsize]); bn[o:o+3*dt.itemsize]=i0*3; dropped+=1
        if not mv and not dead: break
    # two sheets without thickness back to back (a banner's front and back): both are drawn from both sides, so each goes a hair its own way
    sheets=0
    r,T=glbz.scan(j,bytes(bn),contrast=False,opp=True)
    if r:
        P,C,U,M,V,prims,VN=T
        q=np.round(P/2e-3).astype(np.int64).reshape(-1,3); _,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.reshape(-1,3)
        N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); N=N/np.maximum(np.linalg.norm(N,axis=1),1e-12)[:,None]; N[(N*VN).sum(1)<0]*=-1
        par=list(range(inv.max()+1))
        def f2(a):
            while par[a]!=a: par[a]=par[par[a]]; a=par[a]
            return a
        for a,b,c in inv: par[f2(a)]=f2(b); par[f2(b)]=f2(c)
        comp=np.array([f2(a) for a in inv[:,0]]); flat={}
        def isflat(k):
            c=comp[k]
            if c not in flat:
                p=P[comp==c].reshape(-1,3)@N[k]; flat[c]=float(p.max()-p.min())<.013
            return flat[c]
        W=glbz.worlds(j); done=set()
        vuse={}
        for k in range(len(V)):
            for c in range(3): vuse.setdefault((int(V[k][0]),int(V[k][1+c])),[]).append(k)
        opc=defaultdict(set)
        for ar,_,a,b,_ in r: opc[a]|=set(inv[b]); opc[b]|=set(inv[a])
        for ar,_,a,b,_ in r:
            if not (isflat(a) and isflat(b)) and not (set(inv[a])<=opc[a] and set(inv[b])<=opc[b]): continue # (or the very same corners: a tent's inside and outside)
            for k in (a,b):
                n=N[k]
                for c in range(3):
                    key=(int(V[k][0]),int(V[k][1+c]))
                    if key in done or any(N[m]@n<.99 for m in vuse[key]): continue
                    done.add(key); ni,pr,_=prims[key[0]]; w=np.eye(4) if "skin" in j["nodes"][ni] else W[ni]
                    ac=j["accessors"][pr["attributes"]["POSITION"]]; bv=j["bufferViews"][ac["bufferView"]]; o=bv.get("byteOffset",0)+ac.get("byteOffset",0)+key[1]*(bv.get("byteStride") or 12)
                    v=np.array(struct.unpack_from("<3f",bn,o)); struct.pack_into("<3f",bn,o,*(v+np.linalg.inv(w[:3,:3])@(n*.015))); moved.add(o); sheets+=1
    r,_=glbz.scan(j,bytes(bn),contrast=False)
    for n in j["meshes"]:
        for pr in n["primitives"]:
            a=j["accessors"][pr["attributes"]["POSITION"]]; p=glbz.acc(j,bytes(bn),pr["attributes"]["POSITION"]); a["min"]=[float(x) for x in p.min(0)]; a["max"]=[float(x) for x in p.max(0)]
    js=json.dumps(j,separators=(",",":")).encode(); js+=b" "*(-len(js)%4); bn+=b"\0"*(-len(bn)%4)
    out=struct.pack("<III",0x46546C67,2,28+len(js)+len(bn))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(bn),0x004E4942)+bytes(bn)
    if dst and (moved or dropped): open(dst,"wb").write(out)
    return first,(len(r),sum(x[0] for x in r)),len(moved),mx,dropped,sheets
if __name__=="__main__":
    for f in sys.argv[2:]: print(os.path.basename(f),fix(f,sys.argv[1]+"/"+os.path.basename(f)))
