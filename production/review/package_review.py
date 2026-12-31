"""Offline catalog for authorized local review. No server or remote asset URLs."""
from pathlib import Path
import sys,base64,shutil,json,subprocess
home=Path(__file__).absolute().parent
src=Path(sys.argv[1])
dest=Path(sys.argv[2])
for folder in ('audio','library','models','game','imagegen','viewer'):
 (dest/folder).mkdir(parents=True,exist_ok=True)
web=src/'web'
exe=web/'esbuild/package/esbuild.exe'
three=web/'three/package'
shutil.copyfile(three/'LICENSE',dest/'viewer/THREE-license.txt')
shutil.copyfile(home/'showcase.html',dest/'TechSim.html')
subprocess.run([exe,home/'studio.js','--bundle','--minify','--format=iife','--alias:three/addons='+str(three/'examples/jsm'),'--alias:three='+str(three),'--outfile='+str(dest/'viewer/studio.js')],check=True)
models=[]
def insert(key,title,notes,game=False):
 name=('play_'+key) if game else key
 file=Path('assets/props' if game else src)/(key+'.glb')
 if not file.is_file():return
 path=('game/' if game else 'models/')+key+'.glb'
 shutil.copyfile(file,dest/path)
 (dest/'library'/(name+'.js')).write_bytes(b'window.techsimModel="'+base64.b64encode(file.read_bytes())+b'";')
 models.append([name,title,notes,path,0 if game else -90])
for key,title,notes in [
 ('scope','Microscope','Binocular optics and a cast ivory frame.'),
 ('phone','Supply phone','Original output. Compare the keypad with the fitted version below.'),
 ('plant','Rubber tree','A potted tree for the service counter.'),
 ('pup','Sleeping beagle','The little dog beside the sofa.')]:insert(key,title,notes)
for key in ['maya','eli','jo','sam','nina']:
 insert(key,key.title(),'Original neutral pose, before skeleton and walk animation.')
for key,title in [('scope','Bench optics'),('phone','Keypad refit'),('plant','Counter plant'),('pup','Shop dog'),('gamepad','ARC R1'),('console','ARC S2'),('pc','Grove C1'),('tv','Lumen T22')]:
 insert(key,title,{'phone':'Twelve physical keycaps and a new bezel.','gamepad':'Original controller made from the ImageGen studies.'}.get(key,'Scaled and optimized for the garage.'),True)
music=[('sunpatch','Sun through the shutters','Opening the shop'),('benchlight','Under the magnifier','Quiet work at the bench'),('porchlight','Last pickup','Closing time')]
effects=[('drawer','Drawer open'),('slideshut','Drawer close'),('jack','Seat connector'),('unjack','Release connector'),('shell','Case clips'),('fastener','Precision driver'),('reservoir','Screws in tray'),('cradle','Controller on pad'),('switch','Lamp switch'),('paper','Ticket printer'),('bell','Customer bell'),('selector','Meter dial')]
for k,*rest in music+effects:shutil.copyfile(src/(k+'.mp3'),dest/'audio'/(k+'.mp3'))
for k,*_ in music:
 if Path('assets/audio',k+'.ogg').is_file():
    shutil.copyfile(Path('assets/audio',k+'.ogg'),dest/'audio'/(k+'-lofi.ogg'))
refs=[]
for k,t in [('R01-board','Logic board'),('R02-teardown','Battery and motors'),('R03-controller','Front and rear'),('R04-console','ARC S2'),('R05-pc','Grove C1'),('R06-tv','Lumen T22'),('R07-supplies','Workbench supplies'),('E01-neighborhood','Across the street'),('E02-rug','Counter rug'),('E03-oak','Oak bark'),('E04-oak-twigs','Leaf clusters')]:
 shutil.copyfile(src.parent/'ArtReview/assets'/(k+'.png'),dest/'imagegen'/(k+'.png'))
 refs.append((k,t))
(dest/'viewer/catalog.js').write_text('window.techsim='+json.dumps(dict(models=models,music=music,effects=effects,refs=refs))+';',encoding='utf8')
print(len(models),'models prepared',dest/'TechSim.html')
