import numpy as np, trimesh, time
from PIL import Image
from scipy.spatial import cKDTree
from scipy import ndimage
t0=time.time()
# --- model gốc (mịn) ---
hi=list(trimesh.load('sau_raw.glb').geometry.values())[0]
tex=np.asarray(hi.visual.material.baseColorTexture.convert('RGB')).astype(np.float32)
H,W=tex.shape[:2]
pts,fidx=trimesh.sample.sample_surface_even(hi, 3_000_000) if False else trimesh.sample.sample_surface(hi, 3_000_000)
bary=trimesh.triangles.points_to_barycentric(hi.triangles[fidx], pts)
uv=(hi.visual.uv[hi.faces[fidx]]*bary[:,:,None]).sum(1)
px=np.clip((uv[:,0]*(W-1)).round().astype(int),0,W-1); py=np.clip(((1-uv[:,1])*(H-1)).round().astype(int),0,H-1)
cols=tex[py,px]
tree=cKDTree(pts)
print('samples', len(pts), round(time.time()-t0,1),'s')
# --- model nhẹ (UV giống bản Mixamo) ---
lo=trimesh.load('mixamo/BaSau.obj', process=False, force='mesh')
V=lo.vertices; F=lo.faces; UV=lo.visual.uv
S=1024
out=np.zeros((S,S,3),np.float32); filled=np.zeros((S,S),bool)
T=UV[F]*[S-1,S-1]; T[:,:,1]=(S-1)-T[:,:,1]
P=V[F]
qpos=[]; qpix=[]
for i in range(len(F)):
    t=T[i]; x0,y0=np.floor(t.min(0)).astype(int); x1,y1=np.ceil(t.max(0)).astype(int)
    xs,ys=np.meshgrid(np.arange(max(x0,0),min(x1,S-1)+1),np.arange(max(y0,0),min(y1,S-1)+1))
    xs=xs.ravel(); ys=ys.ravel()
    if xs.size==0: continue
    a,b,c=t
    den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(den)<1e-12: continue
    px_=xs+0.5; py_=ys+0.5
    w0=((b[1]-c[1])*(px_-c[0])+(c[0]-b[0])*(py_-c[1]))/den
    w1=((c[1]-a[1])*(px_-c[0])+(a[0]-c[0])*(py_-c[1]))/den
    w2=1-w0-w1
    m=(w0>=-0.02)&(w1>=-0.02)&(w2>=-0.02)
    if not m.any(): continue
    pos=w0[m,None]*P[i,0]+w1[m,None]*P[i,1]+w2[m,None]*P[i,2]
    qpos.append(pos); qpix.append(np.stack([ys[m],xs[m]],1))
qpos=np.concatenate(qpos); qpix=np.concatenate(qpix)
print('texels', len(qpos), round(time.time()-t0,1),'s')
d,ii=tree.query(qpos, k=4)
w=1.0/(d+1e-6); w/=w.sum(1,keepdims=True)
c=(cols[ii]*w[:,:,None]).sum(1)
out[qpix[:,0],qpix[:,1]]=c; filled[qpix[:,0],qpix[:,1]]=True
_,idx=ndimage.distance_transform_edt(~filled, return_indices=True)
out=out[idx[0],idx[1]]
Image.fromarray(np.clip(out,0,255).astype(np.uint8)).save('sau_baked_1k.png')
print('done', round(time.time()-t0,1),'s', 'coverage', filled.mean().round(3))
