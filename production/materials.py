"""Fetch selected CC0 scan sources into the offline art workspace, never the project."""
from pathlib import Path
import requests,sys,zipfile,io
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
base=Path(sys.argv[1])
items='Wood049 Wood051 Wood066 WoodFloor040 WoodFloor051 WoodFloor055 Concrete034 Concrete030 Concrete022 Concrete042 Fabric030 Fabric036 Fabric048 Fabric019 Plaster001 Plaster004 Metal032 Metal034 Ground037 Grass001 Road007 Bricks059 Leather001 Rubber004'.split()
def get(i):
    suffix='_1K-JPG'
    try:
        if i.startswith('hdri'):
            name=i[5:]
            for size in ['1k']:
                dest=base/(name+'_'+size+'.hdr')
                if not dest.is_file():
                    link='https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/'+size+'/'+dest.name
                    resp=requests.get(link,timeout=40)
                    resp.raise_for_status()
                    dest.write_bytes(resp.content)
            return
        d=base/i
        if not d.is_dir() or not list(d.glob('*Color*jpg')):
            resp=requests.get('https://ambientcg.com/get?file='+i+suffix+'.zip',timeout=45)
            resp.raise_for_status()
            z=zipfile.ZipFile(io.BytesIO(resp.content))
            d.mkdir(exist_ok=True)
            for entry in z.namelist():
                if entry.lower().endswith('.jpg') and any(k in entry for k in ['Color','Roughness','NormalGL','AmbientOcclusion','Metalness','Displacement']):
                    (d/Path(entry).name).write_bytes(z.read(entry))
        pic=Image.open(next(d.glob('*Color*.jpg'))).resize((220,220))
        return (i,pic)
    except Exception as e:
        print(i,str(e)[:120],flush=True)
out=Image.new('RGB',(220*6,250*4),'white')
pen=ImageDraw.Draw(out)
for idx,pair in enumerate(ThreadPoolExecutor(3).map(get,['hdri:studio_small_08','hdri:stuttgart_suburbs','hdri:twilight_sunset']+items)):
    if pair:
        x=(idx-3)%6*220;y=(idx-3)//6*250
        out.paste(pair[1],(x,y))
        pen.text((x+10,y+221),pair[0],fill='black',font_size=16)
out.save(base/'scans.jpg')
