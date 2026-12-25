"""Original seamless parameter map, no external images, four periodic octave bands."""
import numpy as np
from PIL import Image
from pathlib import Path
rng=np.random.default_rng(62021)
N=256
def noise(period):
 a=rng.random((period,period));v=np.arange(N)*period/N
 i=np.floor(v).astype(int);f=v-i;f=f*f*(3-2*f)
 k=(i+1)%period
 return (a[i[:,None],i[None,:]]*(1-f[:,None])*(1-f[None,:])+
 a[k[:,None],i[None,:]]*f[:,None]*(1-f[None,:])+
 a[i[:,None],k[None,:]]*(1-f[:,None])*f[None,:]+
 a[k[:,None],k[None,:]]*f[:,None]*f[None,:])
channels=[.62*noise(8)+.26*noise(16)+.12*noise(32),noise(32),noise(64)]
Image.fromarray(np.uint8(np.clip(np.stack(channels,-1),0,1)*255+.5),'RGB').save('assets/textures/frontiers/terrain_variation.png')
