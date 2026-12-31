"""Service manual • paired physical reference photographs for J1, L1, P1 and C1.

Run service_plates.gd with --fixture first. This reuses the lighting rig from
model_plates, the object hierarchy of the actual repair fixture, and the
seat_plates helpers for the separate alignment gauge and plated surfaces.
The two members of a pair share camera, lighting, circuit and focus depth.
Only the teaching poses and deposits change. No live job data is consulted.

Blender --background -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/service_plates.py -- --sample --joint --width 624
Blender --background -t 2 --factory-startup --disable-autoexec --python-exit-code 1 -P production/service_plates.py -- --publish --joint --small-tiles --samples 10
"""
from pathlib import Path
import math
import sys
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
sys.dont_write_bytecode=True
import seat_plates as tools
from seat_plates import INK, MINT, TIN, GOLD, BRASS, GREEN, SILK, BLACK, HOLE, CREAM
from seat_plates import camera, CM
camera.DATA=camera.ROOT/"build/four/service_sources"
camera.PREVIEW=camera.ROOT/"build/four/service_previews"
camera.PUBLISH=camera.ROOT/"assets/plates/fixtures"
COPPER=("517257",.30,.38)
FOREST=("1d4c41",.16,.42)
RESIST=("23493b",.19,.48)

def ink(f,copy,x,z,h,size,tone="e9dcbe",bold=0.):
    # Replace the non-mesh Label3D glyphs with silk-screen relief.
    # The default Blender digit 1 has no flag or foot at all. Use the
    # service lettering stencil so the 1 can be distinguished from an I.
    if len(copy)==2 and copy[1]=="1":
        ink(f,copy[0],x-size*.323,z,h,size,tone,bold)
        body=(tone,.12,.46)
        at=x+size*.277
        # The digit is one continuous foil. A compound made of three
        # coplanar bars would leave dark seams at the joins under Cycles.
        outline=[(-.214,.334),(.214,.334),(.214,.233),(.052,.233),
                 (.052,-.332),(-.049,-.332),(-.208,-.234),
                 (-.208,-.125),(-.052,-.213),(-.052,.233),(-.214,.233)]
        f.layers(body,[[f.point(at+a*size,z+b*size,h+y) for a,b in outline] for y in (-.002,.004)])
        return
    data=bpy.data.curves.new("Legend",type="FONT")
    data.body=copy
    data.align_x="CENTER"
    data.align_y="CENTER"
    data.size=size*CM
    data.space_character=1.055
    data.extrude=.0021*CM
    data.bevel_depth=.0019*CM
    data.offset=bold*CM
    clip=bpy.data.objects.new("Silkscreen "+copy,data)
    clip.location=f.point(x,z,h)
    f.sc.collection.objects.link(clip)
    data.materials.append(camera.material({"albedo":tone,"metal":.12,"rough":.46},f.palette))

def trace(f,x,z,X,Z,w=.042,y=0.,tone=COPPER):
    az=math.degrees(math.atan2(Z-z,X-x))
    f.slab((x+X)/2,(z+Z)/2,y,math.hypot(X-x,Z-z)+.024,w,.007,tone,.009,False,az)

def loom(f):
    f.slab(0,0,-.206,12.5,8.7,.146,("916c49",.1,.54),.11)
    f.slab(0,0,-.062,12.49,8.689,.062,FOREST,.11)
    for side in [-1.,1.]:
        f.slab(1.46,side*1.04,0,1.51,.036,.008,SILK,.002)
        f.slab(2.248,side*.704,0,.036,.683,.008,SILK,.002)
        f.slab(.007,side*1.04,0,.373,.036,.008,SILK,.002)
        f.slab(.76,side*.903,0,.044,.274,.01,SILK,.003)
        for angle in (-41,41):
            f.slab(.76+math.copysign(.049,angle),side*.880,0,.155,.032,.012,SILK,.002,False,side*angle)
        for n in range(6):
            a=-.97-.112*n
            b=side*(1.24+.117*n)
            trace(f,-4.3,b,a,b,.049)
            trace(f,a,b,a-.84,b+.84*side,.049)
            f.via(a-.84,b+.84*side,.0,.063,False)
        f.smd(1.398,side*1.663,0,6,.384,False)
        f.via(2.526,side*1.345,0,.082,False)
    for i in range(3):
        z=(i-1)*.308
        f.slab(1.951,z,.010,.451,.197,.125,TIN,.052)
        f.slab(2.189,z,.006,.238,.155,.024,BRASS,.018)
        trace(f,2.174,z,2.565,z,.093)
        trace(f,2.565,z,2.895,z*2,.097)
        trace(f,2.895,z*2,4.913,z*2,.097)
        f.via(3.252,z*2,0,.09,False)
    ink(f,"J1",-.788,1.101,.012,.504)
    for x in (-1.491,-1.275,-.211):
        f.via(x,1.087,.0,.057,False)
    return (5.536,10,52,(.076,-.057,.596),12.6)

def link(f):
    # The bright caps, stripe and dark crack are the pieces used in the game.
    ink(f,"L1",5.257,-4.121,.308,.539)
    if "_clip" not in f.kind:
        ink(f,"L1",5.528,-2.557,.968,.572,"dddfc9",.003)
    elif f.spec["clean"]:
        ink(f,"0R0",5.249,-2.557,.937,.544,"122421",.003)
    return (6.718,-9.5,53.5,(5.257,-2.611,.851),12.6)

def film():
    # One shared world-space grain and deposit field across the 13 fingers.
    # The real-time game uses its screen shader on top of a plated substrate.
    obj=next(o for o in bpy.context.scene.objects if o.name=="Seat c59a50")
    mat=obj.data.materials[0]
    g=mat.node_tree
    bsdf=g.nodes.get("Principled BSDF")
    link=g.links.new
    def noise(freq,detail):
        axis=camera.node(g,"ShaderNodeTexCoord")
        n=camera.node(g,"ShaderNodeTexNoise")
        link(axis.outputs["Object"],n.inputs["Vector"])
        n.inputs["Scale"].default_value=freq
        n.inputs["Detail"].default_value=detail
        n.inputs["Roughness"].default_value=.683
        return n.outputs["Fac"]
    def val(a,b,op):
        n=camera.node(g,"ShaderNodeMath",operation=op)
        link(a,n.inputs[0])
        if type(b) in (float,int):n.inputs[1].default_value=b
        else:link(b,n.inputs[1])
        return n.outputs[0]
    def colors(a,cols):
        n=camera.node(g,"ShaderNodeValToRGB")
        e=n.color_ramp.elements
        for i,(pos,tint) in enumerate(cols):
            p=e[i] if i<2 else e.new(pos)
            p.position=pos
            p.color=(*camera.rgb(tint),1.)
        link(a,n.inputs[0])
        return n.outputs["Color"]
    rough=val(noise(143,5.),val(noise(2700,3.),.44,"MULTIPLY"),"ADD")
    field=val(rough,.105,"SUBTRACT")
    tint=colors(field,[(.456,"f3c065"),(.58,"cda34f"),(.593,"865c36"),(.668,"543c27"),
                       (.69,"383c31"),(.704,"244c42"),(.74,"52876a"),(.789,"9bb382")])
    link(tint,bsdf.inputs["Base Color"])
    strength=camera.node(g,"ShaderNodeMapRange")
    for k,v in {"From Min":.565,"From Max":.68,"To Min":.23,"To Max":.84}.items():strength.inputs[k].default_value=v
    link(field,strength.inputs["Value"])
    link(strength.outputs[0],bsdf.inputs["Roughness"])
    link(val(val(strength.outputs[0],-1.0,"MULTIPLY"),.92,"ADD"),bsdf.inputs["Metallic"])
    bump=camera.node(g,"ShaderNodeBump")
    bump.inputs["Distance"].default_value=.00021
    bump.inputs["Strength"].default_value=.57
    link(field,bump.inputs["Height"])
    link(bump.outputs["Normal"],bsdf.inputs["Normal"])

def edge(f):
    assert f.spec["count"]==13
    _,y,z=f.spec["fingers"]
    for i in range(f.spec["count"]):
        x=f.spec["start"]+i*f.spec["spacing"]
        f.slab(x,z,y-.009,.303,2.724,.016,GOLD if f.spec["clean"] else ("c59a50",.59,.29),.092)
    ink(f,"P1",5.254,.571,.367,.602)
    return (8.919,4.15,59.,(5.329,2.894,.426),13.4)

def card(f):
    ink(f,"C1",-7.996,-3.837,.387,.545)
    ink(f,"K1",-4.518,3.041,.387,.545)
    return (12.998,7.75,59.,(-4.51,-.807,1.522),13.4)

STAGES={"j1":loom,"j1_ok":loom,"l1":link,"l1_ok":link,"l1_clip":link,
        "l1_clip_ok":link,"p1":edge,"p1_ok":edge,"c1":card,"c1_lift":card}

def stage(sc,kind):
    f=tools.Fixture(sc,kind)
    optics=f.end(STAGES[kind](f))
    if kind=="p1":film()
    return optics

if __name__=="__main__":camera.run(STAGES,stage)
