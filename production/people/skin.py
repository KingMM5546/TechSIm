"""Skin the approved five original Runway meshes. Run from the repository root.

    python production/people/skin.py PATH_TO_RUNWAY_GLBS

Measurements in Fitting are in millimetres after rotating Raw by -90 degrees.
+Y up, +Z forward, +X character left. GLB and runtime units are metres.
"""
import argparse
from dataclasses import dataclass
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from meshio_ts import Raw
from fabrication import File, unit


@dataclass(frozen=True)
class Fitting:
    # Central joints given as (height, depth), outboard joints as (width, height, depth).
    pelvis: tuple
    waist: tuple
    chest: tuple
    neck: tuple
    head: tuple
    eyes: tuple       # Offset x, height, depth, z limit at spectacles
    mouth: tuple
    shoulder: tuple
    elbow: tuple
    wrist: tuple
    knuckle: tuple
    hip: tuple
    knee: tuple
    ankle: tuple
    toe: tuple
    girth: float      # Sleeve radius near the armpit
    pronated: bool = False


CAST = {
    "maya": Fitting((861,-15),(977,2),(1150,5),(1337,-20),(1415,-11),
                    (39,1507,65,110),(1438,85),
                    (157,1280,-36),(383,1267,-77),(589,1281,-78),(679,1281,-72),
                    (89,861,-14),(114,459,-16),(139,88,-55),(171,33,63),58),
    "eli":  Fitting((865,-7),(990,-9),(1184,-14),(1464,0),(1549,34),
                    (37,1637,124,132),(1569,151),
                    (210,1385,-25),(470,1357,-40),(696,1354,7),(813,1356,33),
                    (96,865,-5),(142,492,69),(134,92,-47),(170,35,76),86),
    "jo":   Fitting((837,1),(945,18),(1095,25),(1271,7),(1358,25),
                    (38,1424,93,123),(1364,105),
                    (150,1231,-17),(375,1228,-54),(580,1232,-65),(662,1230,-74),
                    (86,837,-2),(96,457,8),(122,89,-37),(152,36,77),52,True),
    "sam":  Fitting((785,-32),(940,-16),(1154,-26),(1446,2),(1542,21),
                    (42,1622,118,158),(1540,151),
                    (275,1360,-75),(505,1366,-109),(699,1382,-5),(811,1379,28),
                    (124,785,-28),(157,455,-32),(183,106,-60),(225,43,112),111),
    "nina": Fitting((861,-15),(995,2),(1171,9),(1354,-12),(1425,17),
                    (36,1505,87,95),(1435,101),
                    (156,1312,-28),(388,1326,-45),(595,1338,-44),(682,1332,-49),
                    (95,861,-14),(114,463,-23),(149,77,-62),(171,31,55),59,True),
}

# Asymmetric sleeves and a staggered stance. Positive width values mirror about X=0.
RIGHT = {
    "maya": {"shoulder": (157,1285,-30), "elbow": (383,1274,-77),
             "wrist": (589,1297,-68), "knuckle": (679,1297,-70),
             "knee": (105,459,-19), "ankle": (133,88,-57), "toe": (158,33,62)},
    "eli": {"elbow": (470,1363,-40), "wrist": (696,1373,7), "knuckle": (813,1381,34),
            "hip": (87,865,-7), "knee": (76,490,-34), "ankle": (59,92,-94), "toe": (91,35,30)},
    "jo": {"knee": (97,457,2), "ankle": (122,89,-44), "toe": (153,36,72)},
    "sam": {"knee": (153,455,-36), "ankle": (180,106,-63)},
}


def ramp(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def diffuse(vertices, faces, weights):
    """Weld UV seams for smoothing only, retaining the original UVs and topology."""
    _, inv = np.unique(vertices.round(3), return_inverse=True, axis=0)
    inv = inv.reshape(-1)
    f = inv[faces]
    n = int(inv.max())+1
    i, j = f.reshape(-1), np.roll(f,1,axis=1).reshape(-1)
    adj = coo_matrix((np.ones_like(i, dtype=float), (i,j)), (n,n)).tocsr()
    adj = adj+adj.T
    adj = adj.multiply(1/np.maximum(adj.sum(axis=1).A,1)).tocsr()
    w = np.zeros((n,weights.shape[1]))
    np.add.at(w,inv,weights)
    w /= np.maximum(1,np.bincount(inv))[:,None]
    for _ in range(3):
        w = w*.63 + (adj @ w)*.37
    return w[inv]


def build_rig(name, raw):
    fit = CAST[name]
    joints = {}
    parents = {}
    channels = {}
    v = raw.v * 1000
    x, y, z = v.T
    if name == "jo":
        # Jo's boot heels are 2 cm off the floor in the source stance.
        y -= ramp(175,70,y) * ramp(71,-97,z) * 21
        y -= min(y)
    raw.v = v * .001

    def bone(label, parent, point, weight):
        assert label not in joints and (not parent or parent in joints)
        joints[label] = np.array(point if len(point) == 3 else (0,*point), dtype=float)
        parents[label] = parent
        channels[label] = weight

    # The lower edges of the shirts stay with the waist. Keep the collar out of head turns.
    split = x - (33*ramp(851,558,y) if name == "eli" else 0)
    inseam = ramp(-5,51,np.abs(split))
    if name == "eli":
        # The right turned-in trouser leg crosses x=0 at the cuff.
        inseam = np.maximum(inseam,ramp(fit.pelvis[0]-52,fit.pelvis[0]-139,y))
    to_leg = ramp(fit.pelvis[0]+58,fit.pelvis[0]-112,y)*inseam
    to_spine = ramp(fit.waist[0]-79,fit.waist[0]+85,y)
    to_chest = ramp(fit.chest[0]-115,fit.chest[0]+73,y)
    to_neck = ramp(fit.neck[0]-48,fit.neck[0]+40,y) * ramp(140,69,np.abs(x))
    to_head = ramp(fit.head[0]-74,fit.head[0]+24,y)
    # Chin, beard and hair move rigidly with the face.
    to_head = np.maximum(to_head,ramp(fit.head[0]-107,fit.head[0]-15,y)*ramp(36,90,z))
    if name == "maya":
        ponytail = ramp(-85,-119,z)*ramp(1260,1312,y)*ramp(103,57,np.abs(x))
        to_head = np.maximum(to_head,ponytail)
        to_neck = np.maximum(to_neck,ponytail)
    to_head *= ramp(200,145,np.abs(x))
    to_neck = np.maximum(to_head,to_neck)
    shoulder_x, shoulder_y, _ = fit.shoulder
    r = fit.girth
    # Bias the sleeve towards its hinge underneath, preserving shoulder width at rest.
    arm = ramp(shoulder_x-r*.78,shoulder_x+r*.74,np.abs(x))
    arm *= ramp(shoulder_y-r*1.74,shoulder_y-r*.81,y)
    arm *= 1-to_neck
    collar = ramp(51,shoulder_x+26,np.abs(x))*ramp(shoulder_y-r*1.93,shoulder_y+3,y)
    trunk = (1-to_leg)*(1-arm)*(1-to_neck)
    bone("Pelvis",None,fit.pelvis,trunk*(1-to_spine))
    bone("Spine","Pelvis",fit.waist,trunk*to_spine*(1-to_chest))
    bone("Chest","Spine",fit.chest,trunk*to_chest*(1-collar))
    bone("Neck","Chest",fit.neck,to_neck*(1-to_head))
    bone("Head","Neck",fit.head,to_neck*to_head)
    eye_x, eye_y, eye_z, glass_z = fit.eyes
    bone("Lids","Head",(eye_y-3,eye_z),np.zeros(len(v)))
    bone("Smile","Head",fit.mouth,np.zeros(len(v)))

    for s, suffix in [(-1,"R"),(1,"L")]:
        def joint(key):
            pos = RIGHT.get(name,{}).get(key,getattr(fit,key)) if s < 0 else getattr(fit,key)
            return np.array(pos)*[s,1,1]

        def side(key):
            return key+"_"+suffix

        sx = x*s
        mask = sx > 0
        thigh = joint("hip")
        knee = joint("knee")
        ankle = joint("ankle")
        toe = joint("toe")
        lower = ((split > 0) if s > 0 else (split <= 0))*to_leg
        shin = ramp(knee[1]+85,knee[1]-85,y)
        foot = ramp(ankle[1]+61,ankle[1]-21,y)
        tip = ramp(toe[2]-45,toe[2]+32,z)
        bone(side("Thigh"),"Pelvis",thigh,lower*(1-shin))
        bone(side("Shin"),side("Thigh"),knee,lower*shin*(1-foot))
        bone(side("Foot"),side("Shin"),ankle,lower*shin*foot*(1-tip))
        bone(side("Toe"),side("Foot"),toe,lower*shin*foot*tip)

        shoulder = joint("shoulder")
        elbow = joint("elbow")
        wrist = joint("wrist")
        knuckle = joint("knuckle")
        # Local palm coordinates distinguish thumbs from the fingers even on the two
        # pronated hands. A second hinge closes the fingertips around the handles.
        along = unit(knuckle-wrist)
        up = np.array([0.,0.,1.]) if fit.pronated else np.array([0.,1.,0.])
        thumb_dir = unit(up-up.dot(along)*along)
        span = np.linalg.norm(knuckle-wrist)
        dist = ((v-wrist) @ along)/span
        top = ((v-wrist) @ thumb_dir)/span
        thumb = ramp(.24,.52,top)*ramp(1.27,.98,dist)
        fingers = ramp(.82,1.17,dist)
        tips = ramp(1.24,1.58,dist)
        upper = mask*arm
        arm_axis = sx-abs(elbow[0])
        elbow_zone = 40 if r < 70 else 59
        bicep = ramp(-2*elbow_zone,.2*elbow_zone,arm_axis)
        forearm = ramp(-.2*elbow_zone,2*elbow_zone,arm_axis)
        twist = ramp(10,abs(wrist[0]-elbow[0])-15,arm_axis)
        hand = ramp(-.4,.28,dist)
        palm = upper*bicep*forearm*hand
        bone(side("Clavicle"),"Chest",(65*s,shoulder_y+14,fit.chest[1]),
             mask*trunk*to_chest*collar)
        bone(side("Arm"),side("Clavicle"),shoulder,upper*(1-bicep))
        bone(side("Elbow"),side("Arm"),elbow,upper*bicep*(1-forearm))
        bone(side("Forearm"),side("Arm"),elbow,upper*bicep*forearm*(1-hand)*(1-twist))
        bone(side("Roll"),side("Forearm"),(elbow+wrist)*.5,upper*bicep*forearm*(1-hand)*twist)
        bone(side("Hand"),side("Roll"),wrist,palm*(1-thumb)*(1-fingers))
        bone(side("Knuckle"),side("Hand"),knuckle,palm*(1-thumb)*fingers*(1-tips))
        bone(side("Finger"),side("Knuckle"),knuckle+along*span*.42,palm*(1-thumb)*fingers*tips)
        bone(side("Thumb"),side("Hand"),wrist+span*(.42*along+.28*thumb_dir),palm*thumb)

    weights = diffuse(v,raw.faces,np.stack(list(channels.values()),axis=1))
    # Keep the painted eyes and smile within the exact facial areas, with glasses excluded.
    offset = abs(abs(x)-eye_x)
    lid = ramp(31,13,offset)*ramp(23,8,abs(y-eye_y))
    lid *= ramp(eye_z-25,eye_z-12,z)*ramp(glass_z+2,glass_z-4,z)
    smile = ramp(55,36,abs(x))*ramp(10,29,abs(x))*ramp(33,7,abs(y-fit.mouth[0]))
    smile *= ramp(fit.mouth[1]-58,fit.mouth[1]-24,z)
    head = weights[:,list(joints).index("Head")].copy()
    weights[:,list(joints).index("Lids")] = head*lid
    weights[:,list(joints).index("Smile")] = head*smile
    weights[:,list(joints).index("Head")] = head*(1-lid-smile)
    # glTF interoperable four influences per vertex, largest first.
    indices = np.argsort(-weights,axis=1,kind="stable")[:,:4]
    weights = np.take_along_axis(weights,indices,axis=1)
    assert weights.sum(1).min() > .65 and weights.min() > -1.e-6
    weights = np.maximum(weights,0)
    weights /= weights.sum(1,keepdims=True)
    assert np.isfinite(weights).all() and np.allclose(weights.sum(1),1)
    assert len(np.unique(indices[weights>.05])) == len(joints)
    return joints, parents, indices, weights


def export(name, source, destination):
    raw = Raw(source/(name+".glb")).orient(-90)
    if not 1.60 < raw.v[:,1].max() < 1.85:
        raise ValueError(f"Source {name} has unexpected height")
    joints, parents, indices, weights = build_rig(name,raw)
    file = File()
    file.j["asset"]["generator"] = "TechSim / customer rig"
    node = {}
    matrices = []
    for label, xyz in joints.items():
        parent = parents[label]
        offset = xyz-(joints[parent] if parent else 0)
        child = file.put("nodes",{"name":label,"translation":(offset*.001).tolist()})
        node[label] = child
        if parent:
            file.j["nodes"][node[parent]].setdefault("children",[]).append(child)
        inv = np.eye(4)
        inv[3,:3] = -.001*xyz
        matrices.append(inv.ravel())
    skin = file.put("skins",{"name":"Customer","skeleton":node["Pelvis"],
                "joints":list(node.values()),"inverseBindMatrices":file.data(matrices)})
    textures = [raw.img(i).resize((size,size),Image.Resampling.LANCZOS)
                for i,size in enumerate([2048,512,1024])]
    material = file.material(name.title(),"ffffff",metal=.75,rough=1.,albedo=textures[0],
                             orm=textures[1],normal=textures[2],normal_scale=.78)
    mesh = file.put("meshes",{"name":name.title(),
             "primitives":[{"material":material,"indices":file.data(raw.faces.reshape(-1),"u2"),
              "attributes":{"POSITION":file.data(raw.v,target="POSITION"),
                            "NORMAL":file.data(unit(raw.normal @ raw.rot.T)),
                            "TEXCOORD_0":file.data(raw.uv),
                            "JOINTS_0":file.data(indices,"u1"),
                            "WEIGHTS_0":file.data(weights)}}]})
    model = file.put("nodes",{"name":name.title(),"mesh":mesh,"skin":skin})
    file.j["scenes"][0]["nodes"] = [node["Pelvis"],model]
    file.save(destination/(name+".glb"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("--out",type=Path,default=Path("assets/people"))
    parser.add_argument("--only",choices=CAST)
    args = parser.parse_args()
    for role in [args.only] if args.only else CAST:
        export(role,args.source,args.out)
