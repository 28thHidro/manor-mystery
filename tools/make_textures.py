import numpy as np, math
from PIL import Image, ImageFilter
import cairocffi as cairo
import os
OUT=os.path.join(os.path.dirname(__file__),'..','assets','textures')+os.sep
rng=np.random.default_rng(7)

def tile_noise(h,w,scale,octaves=5,seed=0):
    """Nhiễu fractal lặp liền mạch (tileable) bằng lọc tần số."""
    r=np.random.default_rng(seed)
    out=np.zeros((h,w))
    amp=1.0; tot=0
    for o in range(octaves):
        f=np.fft.fft2(r.standard_normal((h,w)))
        fy=np.fft.fftfreq(h)[:,None]; fx=np.fft.fftfreq(w)[None,:]
        d=np.sqrt(fx**2+fy**2)
        sig=scale*(2**o)
        filt=np.exp(-(d/sig)**2)
        n=np.real(np.fft.ifft2(f*filt))
        n=(n-n.mean())/(n.std()+1e-9)
        out+=n*amp; tot+=amp; amp*=0.5
    out/=tot
    return out

def normal_from_height(hm,strength=3.0):
    gy,gx=np.gradient(hm)
    # np.gradient không lặp biên, chấp nhận được ở 1-2 px
    nx=-gx*strength; ny=gy*strength; nz=np.ones_like(hm)
    l=np.sqrt(nx**2+ny**2+nz**2)
    n=np.stack([nx/l,ny/l,nz/l],-1)
    return Image.fromarray(((n*0.5+0.5)*255).astype(np.uint8))

def save(arr,name):
    Image.fromarray(np.clip(arr*255,0,255).astype(np.uint8)).save(OUT+name)

# ---------------- Sàn đá hoa cương caro chéo ----------------
def floor():
    N=1024
    y,x=np.mgrid[0:N,0:N]/N            # texture = 2m x 2m
    # xoay 45 độ: 2 ô kim cương mỗi chiều
    u=(x+y)*2.0; v=(x-y)*2.0
    cu=np.floor(u); cv=np.floor(v)
    checker=((cu+cv)%2==0)
    fu=u-cu; fv=v-cv
    edge=np.minimum(np.minimum(fu,1-fu),np.minimum(fv,1-fv))
    n1=tile_noise(N,N,0.02,5,1); n2=tile_noise(N,N,0.006,4,2)
    veins=1-(1-np.abs(np.sin((x*2+y*1.5)*math.pi*2+n1*4.0)))**10
    veins2=1-(1-np.abs(np.sin((x*5-y*3)*math.pi*2+n2*5.0)))**18
    light=np.stack([0.80,0.78,0.73],0)[:,None,None]*(0.92+0.06*n2) - 0.28*(1-veins)*np.array([0.55,0.55,0.6])[:,None,None] - 0.12*(1-veins2)
    dark=np.stack([0.13,0.13,0.15],0)[:,None,None]*(0.9+0.15*n1) + 0.16*(1-veins)*np.array([0.7,0.7,0.75])[:,None,None]
    col=np.where(checker[None],light,dark)
    grout=np.clip(edge/0.012,0,1)
    col=col*(0.35+0.65*grout[None])
    # bụi, vết mòn
    dirt=tile_noise(N,N,0.004,3,5)
    col*= (0.88+0.08*dirt)[None]
    img=np.moveaxis(col,0,-1)
    save(img,'floor_marble_albedo.png')
    hm=grout*1.0+0.02*n2
    normal_from_height(hm,4.0).save(OUT+'floor_marble_normal.png')
    # độ nhám: viền ô nhám hơn, mặt đá bóng hơn
    rough=0.35+0.4*(1-grout)+0.1*dirt
    save(np.repeat(np.clip(rough,0,1)[...,None],3,-1),'floor_marble_rough.png')

# ---------------- Tường: ốp gỗ dưới, giấy dán tường hoa văn trên ----------------
def damask(w,h):
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); c=cairo.Context(s)
    c.set_source_rgb(0.30,0.33,0.30); c.paint()
    # sọc mờ
    for i in range(0,w,16):
        c.set_source_rgba(1,1,1,0.025 if (i//16)%2 else 0.0); c.rectangle(i,0,8,h); c.fill()
    def motif(cx,cy,sc):
        c.save(); c.translate(cx,cy); c.scale(sc,sc)
        c.set_source_rgba(0.47,0.46,0.36,0.75)
        for side in (-1,1):
            c.save(); c.scale(side,1)
            c.move_to(0,-60); c.curve_to(30,-50,40,-20,18,0); c.curve_to(40,20,30,50,0,62)
            c.curve_to(10,30,8,-30,0,-60); c.fill()
            c.move_to(6,-10); c.curve_to(44,-40,60,-10,46,10); c.curve_to(40,-4,26,-8,6,-10); c.fill()
            c.arc(34,34,6,0,2*math.pi); c.fill()
            c.restore()
        c.arc(0,0,7,0,2*math.pi); c.set_source_rgba(0.55,0.52,0.38,0.8); c.fill()
        c.restore()
    for row in range(-1,h//120+2):
        for col in range(-1,w//128+2):
            cx=col*128+(64 if row%2 else 0); cy=row*120
            motif(cx,cy,0.55)
    buf=np.frombuffer(s.get_data(),np.uint8).reshape(h,w,4)[...,[2,1,0]].astype(float)/255
    return buf

def wall():
    W,H=512,1152          # 2m x 4.5m
    img=np.zeros((H,W,3))
    m_per_px=4.5/H
    yy=np.arange(H)[:,None]*m_per_px     # tính từ trên xuống (m)
    height_from_floor=4.5-yy
    paper=damask(W,H)
    aging=tile_noise(H,W,0.01,4,11)
    paper*= (0.85+0.08*aging)[...,None]
    # tối dần lên trần
    paper*= (0.7+0.3*(height_from_floor/4.5)**0.5)[...,None]
    img[:]=paper
    # gỗ
    gy,gx=np.mgrid[0:H,0:W]
    grain=tile_noise(H,W,0.004,4,21)
    wood_base=np.array([0.20,0.11,0.06])
    streak=np.sin((gx/W*40+grain*6))*0.5+0.5
    wood=wood_base*(0.75+0.35*streak[...,None])*(0.9+0.15*grain[...,None])
    hmap=np.zeros((H,W))
    def band(y0,y1,shade,h):
        r=(height_from_floor[:,0]>=y0)&(height_from_floor[:,0]<y1)
        img[r]=wood[r]*shade; hmap[r]=h
    band(0,0.16,0.55,0.6)          # chân tường
    band(0.16,1.25,1.0,0.0)        # ván ốp
    band(1.25,1.33,1.3,0.9)        # nẹp ngang
    band(4.25,4.5,0.8,0.8)         # phào trần
    # ô ván chìm: 2 ô mỗi 2m
    pw=W//2
    for k in range(2):
        x0=k*pw+22; x1=(k+1)*pw-22
        r=(height_from_floor[:,0]>0.28)&(height_from_floor[:,0]<1.12)
        rr=np.where(r)[0]
        if len(rr)==0: continue
        y0,y1=rr.min(),rr.max()
        img[y0:y1,x0:x1]*=0.78
        hmap[y0:y1,x0:x1]=-0.5
        for (a,b) in [(y0,y0+5),(y1-5,y1)]:
            img[a:b,x0:x1]*=1.35
        img[y0:y1,x0:x0+5]*=1.3; img[y0:y1,x1-5:x1]*=0.7
    save(img,'wall_manor_albedo.png')
    hmap+=0.03*aging
    normal_from_height(hmap,3.0).save(OUT+'wall_manor_normal.png')

# ---------------- Thảm đỏ viền vàng ----------------
def carpet():
    W,H=512,1024     # 2m x 4m
    gy,gx=np.mgrid[0:H,0:W]
    base=np.array([0.42,0.06,0.07])
    n=tile_noise(H,W,0.01,4,31); fib=tile_noise(H,W,0.2,2,32)
    img=base*(0.85+0.12*n[...,None]+0.06*fib[...,None])
    border=(gx<40)|(gx>W-40)
    inner=((gx>48)&(gx<56))|((gx>W-56)&(gx<W-48))
    gold=np.array([0.62,0.45,0.18])
    img[border]=np.array([0.28,0.05,0.06])*(0.9+0.1*n[border][...,None])
    img[inner]=gold*(0.9+0.15*n[inner][...,None])
    # hoa văn thoi giữa thảm
    u=(gx-W/2)/90.0; v=((gy%256)-128)/90.0
    diamond=np.abs(u)+np.abs(v)
    ring=(np.abs(diamond-0.8)<0.05)|(np.abs(diamond-0.45)<0.04)
    img[ring&~border]=gold*0.85
    dot=diamond<0.12
    img[dot]=gold
    # lặp chấm dọc viền
    bead=(np.abs(gx-20)<6)&(((gy%48)-24)**2<36) | (np.abs(gx-(W-20))<6)&(((gy%48)-24)**2<36)
    img[bead]=gold*0.9
    save(img,'carpet_red_albedo.png')

# ---------------- Gỗ sẫm cho đồ nội thất ----------------
def wood():
    N=512
    gy,gx=np.mgrid[0:N,0:N]
    n=tile_noise(N,N,0.006,4,41)
    streak=np.sin(gx/N*math.pi*2*18+n*5)*0.5+0.5
    img=np.array([0.24,0.13,0.07])*(0.7+0.4*streak[...,None])*(0.9+0.15*n[...,None])
    save(img,'wood_dark_albedo.png')

if __name__ == "__main__":
    floor(); wall(); carpet(); wood(); print("ok")
