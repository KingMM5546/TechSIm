"""Frame and light actual TechSim assembly meshes. Blender 5.2, offline Cycles.

The source pass is production/model_plates.gd, launched with --fixture using
the project Godot runner. It writes only raw mesh and material data to the
local build folder. Camera and light placement below are in centimetres.
No external assets, music, network request, model service or save data.

blender -b -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/model_plates.py -- --sample radio pc camera
blender -b -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/model_plates.py -- --publish --threads 2 --small-tiles --joint --samples 3

On the Windows project workstation, use build/playtest/run.ps1 with
--headless --quit-after 5000 -s production/model_plates.gd -- --fixture.
Use production/seat_plates.gd for the module series. A positional argument after
the Blender options is an individual device ID, e.g. radio or handheld.
Without an ID the full series renders. A successful publish atomically
installs the complete PNG file. Import step remains with the game build.

The 16 procedural boards use the existing S2 laminate surface as a subtle
substrate finish. The source board colors, contact and component geometry
are retained. Floating highlights and interaction markers are omitted.
"""
from pathlib import Path
import math
import sys
import json
import time
import struct
import tempfile
import argparse
import numpy as np
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "build/three/model_sources"
PREVIEW = ROOT / "build/three/model_previews"
PUBLISH = ROOT / "assets/plates/models"
CM = .01
# Horizontal coverage, azimuth from the lower edge, camera elevation, focus
# adjustment in the device's native x/y/z coordinates and aperture f-stop.
SHOTS = {
    "radio":(13.5, 12, 46, (1.28,0,.50), 7),
    "mouse":(7.5, 24, 47, (.33,0,.42), 8),
    "router":(11, -29, 43, (1.12,0,-.38), 7.2),
    "player":(12.05, 12, 49, (.53,0,2.86), 7.5),
    "camera":(9.6, 14, 53, (1.14,.05,-.25), 9),
    "keyboard":(17.35, -15, 36, (3.35,0,.31), 7.2),
    "speaker":(15, -25, 37, (-.32,0,.4), 6.6),
    "reader":(7.4, 37, 51, (-.36,0,-.24), 7.5),
    "phone":(7.7, -22, 39, (.36,0,0), 8.5),
    "tablet":(12.5, 41, 53, (-.5,0,.48), 6.8),
    "arcade":(9.8, -22, 47, (1.12,0,-.56), 7.6),
    "handheld":(10.6, 24, 39, (-1.63,0,.26), 6.5),
    "synth":(14.2, -25, 46, (.03,0,-.44), 6),
    "laptop":(13.6, 18, 45, (.46,0,-.27), 5.6),
    "mini":(15.8, 17, 43, (2,0,0), 5),
    "gpu":(15.3, -18, 45, (-1.43,0,0), 5.6),
    "console":(16.2, 29, 48, (1.41,.12,-.5), 5.8),
    "pc":(12.35, 14, 64, (.03,.01,-.12), 7.2),
    "tv":(21, -36, 45, (-.73,0,.54), 4.8)
}

# Keep the receiving latch/socket and the object being dragged readable
# together. These are measured anchor points from the actual 3D scene.
PAIR = {
    "arcade":"hook", "camera":"sensor_slot", "keyboard":"saddle",
    "router":"stud_a", "speaker":"header", "synth":"keybed",
    "tablet":"digitizer_jack"
}

def args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sample",action="store_true")
    parser.add_argument("--publish",action="store_true")
    parser.add_argument("--width",type=int)
    parser.add_argument("--samples",type=int)
    parser.add_argument("--threads",type=int,default=2)
    parser.add_argument("--tiles",action="store_true")
    parser.add_argument("--small-tiles",action="store_true",help="Use eight crop regions to bound OIDN memory")
    parser.add_argument("--joint",action="store_true",help="Denoise color and guiding passes jointly")
    parser.add_argument("--core-mask",type=lambda s:int(s,0),default=0,help="Optional Win32 processor mask for this process only")
    parser.add_argument("--tag",default="")
    parser.add_argument("models",nargs="*")
    return parser.parse_args(sys.argv[sys.argv.index("--")+1:])

def rgb(s):
    values=np.array([int(s[i:i+2],16)/255.0 for i in (0,2,4)])
    return tuple(np.power(values,2.2))

def xyz(p):
    return Vector((p[0],-p[2],p[1]))*CM

def node(graph,kind,**kw):
    n=graph.nodes.new(kind)
    for k,v in kw.items(): setattr(n,k,v)
    return n

def material(row,cache):
    key=tuple(row.get(k) for k in ("metal","rough","albedo","tag","base_map","normal","vertex","triplanar"))+("col" in row,)
    if key in cache: return cache[key]
    m=bpy.data.materials.new(row.get("tag","") or f"Bench finish {len(cache):02d}")
    if m.node_tree is None: m.use_nodes=True
    g=m.node_tree
    link=g.links.new
    bsdf=g.nodes.get("Principled BSDF")
    met=row.get("metal",.035)
    rough=row.get("rough",.58)
    if row.get("tag","")=="Mat": rough=.77
    bsdf.inputs["Metallic"].default_value=met
    bsdf.inputs["Base Color"].default_value=(*rgb(row.get("albedo","ffffff")),1.0)
    bsdf.inputs["IOR"].default_value=1.465
    if row.get("vertex") and "col" in row:
        c=node(g,"ShaderNodeVertexColor",layer_name="Finish")
        link(c.outputs["Color"],bsdf.inputs["Base Color"])
        if abs(met-.15)<.001 and row.get("triplanar"):
            # Match the existing S2 laminated finish on procedural substrates.
            # Retain the current board hue, raised tracks and physical layout.
            coord=node(g,"ShaderNodeTexCoord")
            texture=node(g,"ShaderNodeTexImage")
            texture.image=bpy.data.images.load(str(ROOT/"assets/device/console_inside_S2 main laminate_Base.jpg"),check_existing=True)
            link(coord.outputs["Generated"],texture.inputs["Vector"])
            mix=node(g,"ShaderNodeMixRGB",blend_type="MIX")
            mix.inputs[0].default_value=.365
            link(c.outputs["Color"],mix.inputs[1])
            link(texture.outputs["Color"],mix.inputs[2])
            link(mix.outputs["Color"],bsdf.inputs["Base Color"])
    if row.get("base_map","").startswith("res://") and "uv" in row:
        path=ROOT / row["base_map"][6:]
        if path.is_file():
            im=node(g,"ShaderNodeTexImage")
            im.image=bpy.data.images.load(str(path),check_existing=True)
            link(im.outputs["Color"],bsdf.inputs["Base Color"])
    # Fine mould grain breaks up the warm and cool reflections. Geometry and
    # vertex colors stay identical to the in-game board.
    uvw=node(g,"ShaderNodeTexCoord")
    grain=node(g,"ShaderNodeTexNoise")
    link(uvw.outputs["Object"],grain.inputs["Vector"])
    grain.inputs["Scale"].default_value=6600 if met>.5 else 4300
    grain.inputs["Detail"].default_value=1.6
    grain.inputs["Roughness"].default_value=.67
    spread=node(g,"ShaderNodeMapRange")
    spread.inputs["To Min"].default_value=max(.09,rough*.58-.099)
    spread.inputs["To Max"].default_value=min(.85,rough*.93+.115)
    link(grain.outputs["Fac"],spread.inputs["Value"])
    link(spread.outputs["Result"],bsdf.inputs["Roughness"])
    micro=node(g,"ShaderNodeBump")
    micro.inputs["Distance"].default_value=.000026 if met>.5 else .000052
    micro.inputs["Strength"].default_value=.32 if met>.5 else .48
    link(grain.outputs["Fac"],micro.inputs["Height"])
    if row.get("normal","").startswith("res://") and not row.get("triplanar") and "uv" in row:
        path=ROOT / row["normal"][6:]
        if path.is_file():
            im=node(g,"ShaderNodeTexImage")
            im.image=bpy.data.images.load(str(path),check_existing=True)
            im.image.colorspace_settings.name="Non-Color"
            nm=node(g,"ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value=min(.4,.5*row.get("normal_level",.4))
            link(im.outputs["Color"],nm.inputs["Color"])
            link(nm.outputs["Normal"],micro.inputs["Normal"])
    link(micro.outputs["Normal"],bsdf.inputs["Normal"])
    if met<.5 and rough<.7:
        bsdf.inputs["Coat Weight"].default_value=.145
        bsdf.inputs["Coat Roughness"].default_value=.265
    cache[key]=m
    return m

def unpack(scene,kind,visitor=None):
    spec=json.loads((DATA/f"{kind}.json").read_text(encoding="utf8"))
    raw=(DATA/f"{kind}.dat").read_bytes()
    cache={}
    faces=0
    axis=np.array([[1.,0.,0.],[0.,0.,1.],[0.,-1.,0.]],dtype=np.float32)
    for k,row in enumerate(spec["rows"]):
        if row.get("name","").endswith("_dashes"): continue
        def array(key,stride,dtype="<f4"):
            off,length=row[key]
            return np.frombuffer(raw,dtype=dtype,count=length//4,offset=off).reshape(-1,stride)
        basis=np.asarray(row["matrix"],dtype=np.float32)@axis
        co=(array("co",3)@basis+np.asarray(row["pos"],dtype=np.float32)@axis)*CM
        normal=array("n",3)@np.linalg.inv(basis).T if "n" in row else None
        tris=array("f",3,"<i4").copy() if "f" in row else np.arange(len(co),dtype=np.int32).reshape(-1,3)
        if normal is not None:
            normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1.e-8)
            a,b,c=co[tris[:,0]],co[tris[:,1]],co[tris[:,2]]
            wrong=np.einsum("ij,ij->i",np.cross(b-a,c-a),normal[tris[:,0]])<0
            tris[wrong]=tris[wrong,::-1]
        else: tris=tris[:,::-1].copy()
        faces+=len(tris)
        mesh=bpy.data.meshes.new(f"{kind} {row['name']} {k:03d}")
        mesh.vertices.add(len(co))
        mesh.vertices.foreach_set("co",co.reshape(-1))
        mesh.loops.add(tris.size)
        mesh.loops.foreach_set("vertex_index",tris.reshape(-1))
        mesh.polygons.add(len(tris))
        mesh.polygons.foreach_set("loop_start",np.arange(len(tris),dtype=np.int32)*3)
        mesh.polygons.foreach_set("use_smooth",np.ones(len(tris),dtype=bool))
        mesh.update(calc_edges=True)
        if normal is not None: mesh.normals_split_custom_set_from_vertices(normal.tolist())
        if "col" in row and row.get("vertex"):
            col=array("col",4).copy()
            if row.get("srgb"): col[:,:3]=np.power(np.clip(col[:,:3],0,1),2.2)
            col[:,:3]*=np.asarray(rgb(row.get("albedo","ffffff")),dtype=np.float32)
            colors=mesh.color_attributes.new(name="Finish",type="FLOAT_COLOR",domain="POINT")
            colors.data.foreach_set("color",col.reshape(-1))
        if "uv" in row:
            uv=array("uv",2)[tris.reshape(-1)].copy()
            uv[:,1]=1.-uv[:,1]
            mesh.uv_layers.new(name="UVMap").data.foreach_set("uv",uv.reshape(-1))
        mesh.materials.append(material(row,cache))
        obj=bpy.data.objects.new(row["name"],mesh)
        scene.collection.objects.link(obj)
        if visitor: visitor(obj,row)
    print(f"{kind}: {faces:,} triangles, {len(cache)} materials, {spec['purpose']} @ {spec['focus']}",flush=True)
    return spec,cache

def render_tiles(sc,kind,columns=2):
    """Keep the ray and denoising buffers under a quarter frame plus a guard.

    Each region is rendered through the SAME lens on the full sensor. The
    linear samples only share a narrow, smooth transition through the guard.
    AgX runs once, on the final film. Only fresh scene pixels are involved.
    """
    r=sc.render
    width,height=r.resolution_x,r.resolution_y
    assert width%columns==0 and height%2==0
    size_x,size_y=width//columns,height//2
    guard=min(44 if columns==2 else 32,size_y//6,size_x//6)
    film=np.zeros((height,width,4),dtype=np.float32)
    target=r.filepath
    r.use_border=True
    r.use_crop_to_border=True
    r.image_settings.file_format="OPEN_EXR"
    r.image_settings.color_depth="16"
    r.image_settings.exr_codec="ZIP"
    r.image_settings.color_mode="RGBA"
    r.use_persistent_data=True
    # Smaller borders permit a single internal tile in Cycles.
    sc.cycles.use_auto_tile=False
    def band(i,step,count):
        return max(0,i*step-guard),min(count*step,(i+1)*step+guard)
    def weight(i,step,count):
        start,end=band(i,step,count)
        x=np.arange(start,end,dtype=np.float32)+.5
        def blend(u):
            t=np.clip(.5+u/guard,0.,1.)
            return t*t*(3.-2.*t)
        result=np.ones(end-start,dtype=np.float32)
        if i>0: result*=blend(x-i*step)
        if i+1<count: result*=1.-blend(x-(i+1)*step)
        return result
    def coord(i,span):
        return min(1.,max(0.,(float(i)+.125)/span)) if i else 0.
    PREVIEW.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(prefix=f"{kind}_film_",dir=PREVIEW) as tmp:
        for j in range(2):
            y0,y1=band(j,size_y,2)
            for i in range(columns):
                x0,x1=band(i,size_x,columns)
                r.border_min_x=coord(x0,width)
                r.border_max_x=coord(x1,width)
                r.border_min_y=coord(y0,height)
                r.border_max_y=coord(y1,height)
                r.filepath=str(Path(tmp)/f"sample_{j}_{i}.exr")
                bpy.ops.render.render(write_still=True)
                tile=bpy.data.images.load(r.filepath,check_existing=False)
                assert tuple(tile.size)==(x1-x0,y1-y0),(tuple(tile.size),(x0,y0,x1,y1))
                rgba=np.empty((y1-y0,x1-x0,4),dtype=np.float32)
                tile.pixels.foreach_get(rgba.reshape(-1))
                bpy.data.images.remove(tile)
                rgba*=weight(i,size_x,columns)[None,:,None]
                rgba*=weight(j,size_y,2)[:,None,None]
                film[y0:y1,x0:x1,:]+=rgba
                del rgba
                print(f"{kind} frame {j*columns+i+1}/{2*columns}",flush=True)
    r.use_persistent_data=False
    r.use_border=False
    r.use_crop_to_border=False
    r.filepath=target
    r.image_settings.file_format="PNG"
    r.image_settings.color_depth="8"
    r.image_settings.color_mode="RGB"
    assert np.isfinite(film).all() and np.allclose(film[:,:,3],1.,atol=.001)
    out=bpy.data.images.new(kind+" final",width,height,alpha=True,float_buffer=True)
    out.pixels.foreach_set(film.reshape(-1))
    out.save_render(filepath=target,scene=sc)
    bpy.data.images.remove(out)

def shoot(kind,cfg,stage=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    sc.render.engine="CYCLES"
    sc.cycles.device="CPU"
    sc.render.threads_mode="FIXED"
    sc.render.threads=cfg.threads
    sc.render.resolution_x=cfg.width or (2048 if cfg.publish else 864)
    sc.render.resolution_y=sc.render.resolution_x*9//16
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="PNG"
    sc.render.image_settings.color_mode="RGB"
    sc.render.image_settings.color_depth="8"
    sc.render.image_settings.compression=22
    sc.render.film_transparent=False
    sc.cycles.samples=cfg.samples or (3 if cfg.publish else 4)
    sc.cycles.use_denoising=True
    sc.cycles.denoiser="OPENIMAGEDENOISE"
    # Use all three normal, albedo and radiance passes. Combining their
    # denoising retains the final high-quality pass with less scratch RAM.
    if cfg.joint: sc.cycles.denoising_prefilter="FAST"
    sc.cycles.max_bounces=2
    sc.cycles.diffuse_bounces=1
    sc.cycles.glossy_bounces=1
    sc.cycles.transmission_bounces=1
    sc.cycles.use_auto_tile=True
    sc.cycles.tile_size=768
    sc.cycles.sample_clamp_indirect=2.2
    sc.cycles.sample_clamp_direct=8.
    sc.cycles.use_adaptive_sampling=False
    sc.cycles.seed=155
    sc.view_settings.view_transform="AgX"
    sc.view_settings.look="AgX - Medium High Contrast"
    sc.view_settings.exposure=-.25
    w=sc.world=bpy.data.worlds.new("Late afternoon ambient")
    if w.node_tree is None: w.use_nodes=True
    bg=w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value=(.265,.328,.346,1)
    bg.inputs["Strength"].default_value=.42
    if stage:
        spec,cache,shot=stage(sc,kind)
    else:
        spec,cache=unpack(sc,kind)
        shot=SHOTS[kind]
    width,az,el,shift,aperture=shot
    span=width*CM
    aim=xyz(spec["focus"])+xyz(shift)
    az,el=map(math.radians,[az,el])
    right=Vector((math.cos(az),math.sin(az),0))
    back=Vector((-math.sin(az),math.cos(az),0))
    up=Vector((0,0,1))
    camera=bpy.data.cameras.new("Macro 80 mm")
    eye=sc.camera=bpy.data.objects.new("Service view",camera)
    sc.collection.objects.link(eye)
    camera.lens=80.
    camera.clip_start=.003
    camera.clip_end=3.
    camera.sensor_width=36.
    distance=span*camera.lens/camera.sensor_width
    eye.location=aim+(-back*math.cos(el)+up*math.sin(el))*distance
    eye.rotation_euler=(aim-eye.location).to_track_quat("-Z","Y").to_euler()
    camera.dof.use_dof=True
    if not stage and kind in PAIR:
        contact=xyz(spec["targets"][spec["purpose"]])
        socket=xyz(spec["targets"][PAIR[kind]])
        distance=(contact.lerp(socket,.445)-eye.location).dot((aim-eye.location).normalized())
    camera.dof.focus_distance=distance+CM*spec.get("focus_offset",0.)
    camera.dof.aperture_fstop=aperture
    camera.dof.aperture_blades=9
    def lamp(name,x,y,z,w,h,energy,tone):
        data=bpy.data.lights.new(name,"AREA")
        data.shape="RECTANGLE"
        data.size=span*w
        data.size_y=span*h
        data.energy=energy*span*span
        data.color=tone
        light=bpy.data.objects.new(name,data)
        sc.collection.objects.link(light)
        light.location=aim+(right*x+back*y+up*z)*span
        light.rotation_euler=(aim-light.location).to_track_quat("-Z","Y").to_euler()
    lamp("Window",-1.08,.65,.95,1.16,.85,51,(1.,.694,.412))
    lamp("Raking amber",-.93,.75,.35,.72,.17,15,(1.,.421,.105))
    lamp("Cool edge",1.2,.81,.68,.25,.88,30,(.071,.78,.886))
    lamp("Soft card",.285,-.52,1.24,1.52,.94,17,(1.,.859,.761))
    if kind=="pc" and not stage:
        lamp("Through the chassis",-.33,.14,.72,.49,.59,10,(1.,.74,.44))
        lamp("RAM edge",.365,-.106,.57,.16,.461,2.3,(.19,.75,.918))
    if stage:
        lamp("Socket glint",.35,-.38,.315,.41,.13,2.17,(1.,.743,.425))
        if kind=="pc":
            lamp("Memory fill",-.142,-.431,.216,.68,.353,2.41,(.561,.833,1.))
            lamp("Contact edge",.386,-.127,.446,.216,.239,1.26,(1.,.739,.391))
        if kind in {"pc","tablet","tv","synth","laptop","mini","reader","console","handheld","phone","player","radio","mouse"}:
            lamp("Inspection strip",-.07,-.47,.042,.57,.118,1.08,(1.,.795,.556))
    bpy.ops.mesh.primitive_plane_add(size=2,location=(0,0,(spec["box"][0][1]-.02)*CM))
    mat=bpy.context.object
    mat.name="Deep green inspection felt"
    mat.data.materials.append(material({"tag":"Mat","albedo":"1f463e","rough":.78},cache))
    directory=PUBLISH if cfg.publish else PREVIEW
    directory.mkdir(parents=True,exist_ok=True)
    target=directory/(kind+cfg.tag+".png")
    print(f"Starting {kind}, {sc.render.resolution_x} x {sc.render.resolution_y}, {sc.cycles.samples} samples",flush=True)
    PREVIEW.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=f"{kind}_publish_",dir=PREVIEW) as tmp:
        # Publish only complete, checked PNG files. Both directories are on
        # the project volume so the final rename is atomic for importers.
        scratch=Path(tmp)/target.name
        sc.render.filepath=str(scratch)
        if cfg.tiles or cfg.small_tiles: render_tiles(sc,kind,4 if cfg.small_tiles else 2)
        else: bpy.ops.render.render(write_still=True)
        with scratch.open("rb") as stream:
            h=stream.read(24)
            assert h[:8]==b"\x89PNG\r\n\x1a\n",target
            assert struct.unpack(">II",h[16:24])==(sc.render.resolution_x,sc.render.resolution_y),target
            stream.seek(-8,2)
            assert stream.read(4)==b"IEND",target
        scratch.replace(target)

def run(shots,stage=None):
    cfg=args()
    if cfg.core_mask and sys.platform=="win32":
        # No changes to the machine, power plan or other running programs.
        # This is only relevant for running a background renderer on a CPU
        # with a mix of performance and efficiency cores.
        if cfg.core_mask.bit_count()>cfg.threads: raise ValueError("Too many CPUs")
        import ctypes
        kernel32=ctypes.windll.kernel32
        kernel32.GetCurrentProcess.restype=ctypes.c_void_p
        kernel32.SetProcessAffinityMask.argtypes=[ctypes.c_void_p,ctypes.c_size_t]
        if not kernel32.SetProcessAffinityMask(kernel32.GetCurrentProcess(),cfg.core_mask):
            raise RuntimeError("The requested CPUs are unavailable")
    for kind in cfg.models or shots.keys():
        start=time.monotonic()
        if kind not in shots: raise ValueError(kind)
        shoot(kind,cfg,stage)
        print(f"Done {kind} {time.monotonic()-start:.1f}s",flush=True)

if __name__=="__main__":
    run(SHOTS)
