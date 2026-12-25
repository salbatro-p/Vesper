"""Original deterministic tileable PBR micro-surfaces for the VESPER Vault.
No external inputs. Heights are sampled periodically; normal and roughness
textures share the same UV field. Rebuild using Python, NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image
D=Path(__file__).resolve().parents[2]/'assets/textures/forge';D.mkdir(parents=True,exist_ok=True)
N=512
Y,X=np.mgrid[0:N,0:N]*2*np.pi/N
def save(arr,name):
 Image.fromarray(np.uint8(np.clip(arr,0,1)*255+.5)).save(D/name,optimize=True)
for i,id in enumerate(('gunmetal','bronze','silver')):
 rng=np.random.default_rng(9103+i)
 field=np.zeros((N,N));grain=np.zeros_like(field)
 for z in range(42):
  kx=int(rng.integers(1,37));ky=int(rng.integers(1,37));phase=rng.uniform(0,2*np.pi)
  field+=np.sin(kx*X+ky*Y+phase)/(1+kx+ky)**.55
 for z in range(24):
  kx=int(rng.integers(0,5));ky=int(rng.integers(18,185));phase=rng.uniform(0,2*np.pi)
  grain+=np.sin(kx*X+ky*Y+phase)/np.sqrt(ky)
 field/=max(np.std(field),1e-6);grain/=max(np.std(grain),1e-6)
 # Machined steel with pitting; bronze patina has more broad-scale variance,
 # silver is a finer directional polish. Multiplicative neutral albedo.
 h=(.011,.017,.007)[i]*field+(.010,.005,.012)[i]*grain
 h+=.003*rng.normal(size=(N,N))
 base=(.81,.85,.90)[i]+(.045,.067,.026)[i]*field+.022*grain
 rough=(.43,.52,.30)[i]+.063*field+.032*grain
 nx=-np.gradient(h,axis=1)*1.35;ny=-np.gradient(h,axis=0)*1.35
 # Use periodic central difference across texture seams.
 nx=-(np.roll(h,-1,1)-np.roll(h,1,1))*1.2
 ny=-(np.roll(h,-1,0)-np.roll(h,1,0))*1.2
 norm=np.stack((nx,ny,np.ones_like(h)),axis=-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
 save(np.stack([base,base,base],-1),id+'_albedo.png')
 save(norm*.5+.5,id+'_normal.png')
 save(np.stack([rough,rough,rough],-1),id+'_roughness.png')
 print(id, 'base range',base.min(),base.max(),'normal range',norm.min(),norm.max())
