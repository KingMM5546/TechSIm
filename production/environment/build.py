"""Generate game-ready static meshes. Invoke from the repository root."""
import argparse
from kit import *
from architecture import shell
from service import desk
from garden import garden
from workwall import workwall
from rest import rest
import shutil

def workshop(f):
    shell(f)
    desk(f)
    workwall(f)
    rest(f)
    # Capture broad static shadow from the four separate potted plants.
    for x,z,s in [(-4.71,-3.385,1.14),(-4.712,3.386,.92),(4.72,-3.56,1.39),(4.71,-1.165,1.378)]:
        f.proxy((x,.148*s,z),(.28*s,.296*s,.28*s))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--only',choices=['garage','street'])
    parser.add_argument('--rays',type=int,default=72)
    parser.add_argument('--out',type=Path,default=OUT)
    args=parser.parse_args()
    if args.rays<0 or args.rays>512:parser.error('ray count must be between 0 and 512')
    args.out.mkdir(parents=True,exist_ok=True)
    if args.only!='street':
        shutil.copyfile(ART/'studio_small_08_1k.hdr',args.out/'atelier.hdr')
    for name,build in [('garage',workshop),('street',garden)]:
        if args.only and args.only!=name:continue
        f=Shop(args.out)
        build(f)
        f.bake(args.rays)
        f.save(args.out/(name+'.glb'))
