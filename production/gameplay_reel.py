"""Join the five private Godot playthrough captures for local review.

Pass the release staging folder. Run record_reel.ps1 first for FirstShift,
Inspection, Future, Company and AtHome. Use --verify to decode and verify an existing
preview. The master uses actual engine footage, audio and in-game UI.
"""
from pathlib import Path
import argparse, hashlib, json, re, subprocess as sp, struct
import imageio_ffmpeg
import numpy as np

CHAPTERS = [('FirstShift','Monday on Pine Street'),
            ('Inspection','A desktop with two faults'),
            ('Future','Automation and custom PCs'),
            ('Company','From Pine & Third to Tramworks'),
            ('AtHome','Life between repairs')]
FPS = 30
def sha(path):
    with path.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def probe(movie):
    p=sp.run([ff,'-hide_banner','-i',str(movie)],capture_output=True)
    meta=p.stderr.decode('utf8',errors='replace')
    fmt=re.search(r'Video: (\w+).*?\b(\d{3,4})x(\d{3,4})\b.*?(\d+)\s+fps',meta)
    inc=re.search(r'Audio: (\w+).*?(\d{5}) Hz, stereo',meta)
    if not fmt or not inc:
        raise ValueError(meta[:900])
    return fmt.groups(),inc.groups(),meta

def clip_info(name,title):
    movie=work/(name+'.avi')
    log=work/(name+'.log')
    assert (work/(name+'.exit')).read_text(encoding="utf8").strip()=='0'
    report=log.read_text(encoding='utf8',errors='replace')
    assert re.search(r'^PASS ',report,re.M) and not re.search(r'SCRIPT ERROR|ERROR:|^FAIL|Parse Error|Failed to load',report,re.M),name
    end=int(re.search(r'End reel frame (\d+)',report).group(1))
    video,audio,_=probe(movie)
    assert video[0]=='mjpeg' and int(video[-1])==FPS and audio==('pcm_s16le','48000')
    assert int(video[1])*9==int(video[2])*16 and int(video[1])>=1280
    with movie.open('rb') as f:head=f.read(512)
    idx=head.index(b'avih')
    size=struct.unpack('<I',head[idx+24:idx+28])[0]
    assert size>=end-8 and size-end<180,(name,size,end)
    skip=6
    frames=min(size,end)-skip
    return {'name':name,'title':title,'source':movie.name,'width':int(video[1]),'height':int(video[2]),'source_frames':size,'frames':frames,'skip':skip,
            'sha256':sha(movie),'timecodes':re.findall(r'^Reel (.+?) (\d+(?:\.\d+)?) (\w+)\s*$',report,re.M)}

def render(infos):
    args=[ff,'-hide_banner','-nostdin','-loglevel','warning','-nostats','-stats_period','20','-stats','-n','-filter_complex_threads','2']
    meta=[';FFMETADATA1','title=TechSim | Neighborhood Repairs','album=Build 4 • Local playtest',
          'comment=Captured in the game using scripted inputs. Locations, waits and advanced checkpoints are staged.']
    start=0
    pipeline=[]
    for i,f in enumerate(infos):
        f['at']=start/FPS
        width=f['width'];height=f['height']
        assert (width,height)==(infos[0]['width'],infos[0]['height'])
        args+=['-threads','2','-i',str(work/f['source'])]
        n=f['frames']
        t=n/FPS
        skip=f['skip']
        meta+=['[CHAPTER]','TIMEBASE=1/30','START='+str(start),'END='+str(start+n),'title='+f['title']]
        pre=0.22 if i else 0.09
        fin=0.26 if i+1<len(infos) else .95
        video=(f'[{i}:v]trim=start_frame={skip}:end_frame={skip+n},setpts=PTS-STARTPTS,'
               f'scale=w=iw:h=ih:in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,'
               f'format=yuv420p,setsar=1,fade=in:st=0:d={pre},fade=out:st={t-fin:.5f}:d={fin}[v{i}]')
        sound=(f'[{i}:a]atrim=start_sample={skip*1600}:end_sample={(skip+n)*1600},asetpts=PTS-STARTPTS,'
               f'aresample=48000,apad=whole_len={n*1600},afade=in:st=0:d={pre},afade=out:st={t-fin:.5f}:d={fin}[a{i}]')
        pipeline.extend([video,sound])
        start+=n
    chain=''.join(f'[v{i}][a{i}]' for i in range(len(infos)))+f'concat=n={len(infos)}:v=1:a=1[main][sound]'
    pipeline.append(chain)
    chapterfile=work/'chapters.ffmetadata'
    chapterfile.write_text('\n'.join(meta)+'\n',encoding='utf8',newline='\n')
    args+=['-f','ffmetadata','-i',str(chapterfile),'-filter_complex',';'.join(pipeline),'-map','[main]','-map','[sound]',
           '-map_metadata',str(len(infos)),'-map_chapters',str(len(infos)),'-c:v','libx264','-profile:v','high',
           '-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709','-threads','4','-preset','medium','-crf','16',
           '-g','60','-keyint_min','15','-fps_mode','cfr','-r','30','-pix_fmt','yuv420p',
           '-c:a','aac','-b:a','224k','-ar','48000','-movflags','+faststart']
    tmp=release/'Preview.partial.mp4'
    assert not out.exists() and not tmp.exists()
    assert start>FPS*170
    (work/'reel-manifest.json').write_text(json.dumps(infos,indent=2,ensure_ascii=False),encoding='utf8')
    with (work/'encode.log').open('wb') as f:
        sp.run(args+[str(tmp)],stderr=f,stdout=f,check=True)
    tmp.rename(out)

def verify(infos):
    video,audio,meta=probe(out)
    assert video==('h264',str(infos[0]['width']),str(infos[0]['height']),'30') and audio==('aac','48000'),(video,audio)
    assert all(c['title'] in meta for c in infos)
    actual=(work/'decoded.txt')
    with actual.open('wb') as f:
        sp.run([ff,'-hide_banner','-nostdin','-v','error','-xerror','-threads','4','-i',str(out),'-map','0:v:0','-map','0:a:0','-progress','pipe:1','-f','null','-'],check=True,stdout=f)
    log=actual.read_text(encoding='ascii')
    assert 'progress=end' in log
    n=int(re.findall(r'^frame=(\d+)',log,re.M)[-1])
    assert abs(n-sum(c['frames'] for c in infos))<=1
    pipe=sp.Popen([ff,'-nostdin','-v','error','-i',str(out),'-map','0:a:0','-f','f32le','-ar','48000','pipe:1'],stdout=sp.PIPE)
    volumes=[]
    high=0.
    samples=0
    while block:=pipe.stdout.read(48000*8):
        pcm=np.frombuffer(block,'<f4')
        samples+=pcm.size//2
        assert np.all(np.isfinite(pcm))
        high=max(high,float(np.abs(pcm).max()))
        volumes.append(float(np.sqrt(np.mean(pcm**2))))
    assert pipe.wait()==0
    assert abs(samples/48000-n/FPS)<.12
    assert high < 1.003 and max(volumes)>.001 and np.median(volumes)>.0001,(high,min(volumes),max(volumes))
    for c in infos:
        assert max(volumes[int(c['at']):int(c['at']+c['frames']/FPS)])>.001
    receipt={'file':out.name,'sha256':sha(out),'bytes':out.stat().st_size,'format':video,'audio':audio,
             'audio_samples':samples,'peak':high,'video_frames':n,'seconds':n/FPS,
             'chapters':[(c['title'],c['at']) for c in infos]}
    (work/'preview.json').write_text(json.dumps(receipt,indent=2),encoding='utf8')
    print(json.dumps(receipt,indent=1))

if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('release',type=Path)
    ap.add_argument('--verify',action='store_true')
    ap.add_argument('--probe',action='store_true')
    p=ap.parse_args()
    release=p.release.resolve()
    work=release/'checks'
    out=release/'Preview.mp4'
    ff=imageio_ffmpeg.get_ffmpeg_exe()
    if p.probe:
        for name,title in CHAPTERS:
            if (work/(name+'.exit')).is_file():
                info=clip_info(name,title)
                del info['timecodes']
                print(info)
    else:
        if p.verify:infos=json.loads((work/'reel-manifest.json').read_text(encoding='utf8'))
        else:
            infos=[clip_info(name,title) for name,title in CHAPTERS]
            render(infos)
        verify(infos)

