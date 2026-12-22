"""Texture cho biệt thự mở rộng: sàn gỗ, giấy dán tường các phòng, đá ngoài, mái,
cỏ, sỏi, ván gác mái, đá hầm, gạch bếp. Chạy: python3 tools/make_textures2.py"""
import numpy as np, math
import cairocffi as cairo
from make_textures import tile_noise, normal_from_height, save, OUT

def paper_wall(name, base, motif_col, stripe=False, N=(512,1152)):
    """Tường 2m x 4.5m: ốp gỗ dưới + giấy dán tường (màu tuỳ phòng)."""
    W,H=N
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(s)
    c.set_source_rgb(*base); c.paint()
    if stripe:
        for i in range(0,W,64):
            c.set_source_rgba(*motif_col,0.55); c.rectangle(i,0,10,H); c.fill()
            c.set_source_rgba(*motif_col,0.25); c.rectangle(i+22,0,3,H); c.fill()
    else:
        def motif(cx,cy,sc):
            c.save(); c.translate(cx,cy); c.scale(sc,sc); c.set_source_rgba(*motif_col,0.7)
            for sd in (-1,1):
                c.save(); c.scale(sd,1)
                c.move_to(0,-60); c.curve_to(30,-50,40,-20,18,0); c.curve_to(40,20,30,50,0,62); c.curve_to(10,30,8,-30,0,-60); c.fill()
                c.move_to(6,-10); c.curve_to(44,-40,60,-10,46,10); c.curve_to(40,-4,26,-8,6,-10); c.fill()
                c.restore()
            c.restore()
        for row in range(-1,H//120+2):
            for col in range(-1,W//128+2):
                motif(col*128+(64 if row%2 else 0),row*120,0.5)
    img=np.frombuffer(s.get_data(),np.uint8).reshape(H,W,4)[...,[2,1,0]].astype(float)/255
    yy=np.arange(H)[:,None]*(4.5/H); hf=4.5-yy
    img*=(0.84+0.1*tile_noise(H,W,0.01,4,hash(name)%97)[...,None])
    img*=(0.7+0.3*(hf/4.5)**0.5)[...,None]
    gy,gx=np.mgrid[0:H,0:W]; grain=tile_noise(H,W,0.004,4,21)
    wood=np.array([0.20,0.11,0.06])*(0.75+0.35*(np.sin(gx/W*40+grain*6)*0.5+0.5)[...,None])
    hm=np.zeros((H,W))
    for y0,y1,sh,h in [(0,0.16,0.55,0.6),(0.16,1.25,1.0,0),(1.25,1.33,1.3,0.9),(4.25,4.5,0.8,0.8)]:
        r=(hf[:,0]>=y0)&(hf[:,0]<y1); img[r]=wood[r]*sh; hm[r]=h
    save(img,name+'_albedo.png'); normal_from_height(hm,3.0).save(OUT+name+'_normal.png')

def parquet():
    N=512; gy,gx=np.mgrid[0:N,0:N]/N   # 1.6m
    pw=1/8; plank=np.floor(gx/pw); off=(plank%2)*0.5
    row=np.floor((gy+off*0.4)/0.4)
    n=tile_noise(N,N,0.01,4,51); seed=np.sin(plank*12.9+row*78.2)*43758.5%1
    streak=np.sin(gy*N*0.9+n*6+seed*20)*0.5+0.5
    col=np.array([0.34,0.19,0.10])*(0.7+0.25*seed[...,None])*(0.8+0.25*streak[...,None])
    fx=(gx%pw)/pw; fy=((gy+off*0.4)%0.4)/0.4
    gap=np.clip(np.minimum(np.minimum(fx,1-fx)*pw*N/2,np.minimum(fy,1-fy)*0.4*N/2),0,1)
    col*=(0.4+0.6*gap)[...,None]; col*=(0.88+0.1*tile_noise(N,N,0.004,3,52))[...,None]
    save(col,'parquet_albedo.png'); normal_from_height(gap+0.02*n,3).save(OUT+'parquet_normal.png')

def blocks(name, N, bw, bh, base, var, mortar, rough=0.5, seed=1, jitter=0.0):
    gy,gx=np.mgrid[0:N,0:N]/N
    row=np.floor(gy/bh); off=(row%2)*0.5*bw
    colx=np.floor((gx+off)/bw)
    rnd=np.sin(row*91.7+colx*13.1+seed)*43758.5%1
    fx=((gx+off)%bw)/bw; fy=(gy%bh)/bh
    e=np.minimum(np.minimum(fx,1-fx)*bw,np.minimum(fy,1-fy)*bh)*N
    edge=np.clip((e-1.5)/3.0,0,1)
    n=tile_noise(N,N,0.02,5,seed); n2=tile_noise(N,N,0.004,3,seed+1)
    col=np.array(base)*(1-var+var*2*rnd[...,None])*(0.85+0.15*n[...,None])*(0.9+0.12*n2[...,None])
    col=col*edge[...,None]+np.array(mortar)*(1-edge[...,None])*(0.85+0.15*n2[...,None])
    save(col,name+'_albedo.png'); normal_from_height(edge*0.8+rough*0.05*n,3).save(OUT+name+'_normal.png')

def grass():
    N=512; n=tile_noise(N,N,0.03,5,61); n2=tile_noise(N,N,0.3,2,62); d=tile_noise(N,N,0.008,3,63)
    col=np.array([0.13,0.16,0.08])*(0.75+0.3*n[...,None]+0.15*n2[...,None])
    col=col*(d[...,None]>-0.6)+np.array([0.2,0.16,0.1])*(d[...,None]<=-0.6)   # mảng đất trơ
    save(col,'grass_albedo.png')

def gravel():
    N=512; n=tile_noise(N,N,0.25,2,71); n2=tile_noise(N,N,0.06,3,72)
    col=np.array([0.36,0.34,0.31])*(0.75+0.2*n[...,None]+0.12*n2[...,None])
    save(col,'gravel_albedo.png'); normal_from_height(n*0.5,3).save(OUT+'gravel_normal.png')

def planks(name, base, N=512, seed=81):
    gy,gx=np.mgrid[0:N,0:N]/N; pw=1/5; p=np.floor(gx/pw)
    rnd=np.sin(p*37.1+seed)*43758.5%1; n=tile_noise(N,N,0.01,4,seed)
    streak=np.sin(gy*N*0.5+n*8+rnd*30)*0.5+0.5
    col=np.array(base)*(0.65+0.3*rnd[...,None])*(0.8+0.25*streak[...,None])
    fx=(gx%pw)/pw; gap=np.clip(np.minimum(fx,1-fx)*pw*N/2.5,0,1)
    col*=(0.35+0.65*gap)[...,None]
    knots=tile_noise(N,N,0.05,2,seed+3)>2.2; col[knots]*=0.5
    save(col,name+'_albedo.png'); normal_from_height(gap+0.03*n,3).save(OUT+name+'_normal.png')

def kitchen_tile():
    N=512; gy,gx=np.mgrid[0:N,0:N]/N; k=8
    ch=((np.floor(gx*k)+np.floor(gy*k))%2==0)
    f=np.minimum(np.minimum((gx*k)%1,1-(gx*k)%1),np.minimum((gy*k)%1,1-(gy*k)%1))
    edge=np.clip(f*N/k/2.5,0,1); n=tile_noise(N,N,0.006,3,91)
    col=np.where(ch[...,None],np.array([0.75,0.72,0.64]),np.array([0.12,0.11,0.11]))*(0.9+0.1*n[...,None])
    col=col*edge[...,None]+np.array([0.3,0.28,0.25])*(1-edge[...,None])
    save(col,'kitchen_tile_albedo.png')

def plaster():
    N=256; n=tile_noise(N,N,0.02,5,101); n2=tile_noise(N,N,0.003,3,102)
    col=np.array([0.55,0.5,0.42])*(0.9+0.06*n[...,None]+0.08*(n2[...,None]<-1.0)*-1)
    save(col,'plaster_albedo.png')

paper_wall('wall_green',(0.30,0.33,0.30),(0.47,0.46,0.36))
paper_wall('wall_red',(0.32,0.10,0.10),(0.5,0.32,0.2))
paper_wall('wall_blue',(0.17,0.21,0.28),(0.40,0.44,0.5),stripe=True)
paper_wall('wall_cream',(0.52,0.47,0.38),(0.62,0.55,0.42),stripe=True)
parquet()
blocks('stone_ext',512,0.5,0.25,[0.42,0.40,0.36],0.12,[0.25,0.24,0.22],seed=3)
blocks('roof_slate',512,0.25,0.12,[0.14,0.15,0.17],0.18,[0.06,0.06,0.07],seed=5)
blocks('cellar_stone',512,0.33,0.2,[0.30,0.27,0.23],0.25,[0.14,0.13,0.11],rough=1.5,seed=7)
grass(); gravel()
planks('attic_planks',[0.30,0.22,0.15])
kitchen_tile(); plaster()
print('ok')
