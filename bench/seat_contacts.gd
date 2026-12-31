extends RefCounted
## A/B are fixture contacts on the component seat. Select the same physical
## features in the assembly and in the return well, even at different scales.
## Positions are fractions of each module's unturned X/Z bounds. The actual
## contact height comes from its surface, including thin ribbons and clips.
const Pieces=preload("res://bench/components.gd")
const PAIRS:={
	"console":[
		Vector4(.051,.534,.949,.49), Vector4(.681,.285,.935,.714),
		Vector4(.08,.128,.92,.872), Vector4(.121,.122,.746,.752)],
	"pc":[
		Vector4(.074,.145,.914,.143), Vector4(.493,.074,.493,.916),
		Vector4(.493,.074,.493,.916), Vector4(.451,.457,.917,.94),
		Vector4(.095,.114,.694,.736), Vector4(.111,.018,.889,.982),
		Vector4(.061,.085,.929,.929), Vector4(.068,.52,.932,.52)],
	"tv":[
		Vector4(.083,.835,.914,.835), Vector4(.13,.057,.868,.057),
		Vector4(.13,.057,.868,.057), Vector4(.108,.984,.876,.019)],
	"radio":[
		Vector4(.044,.584,.936,.443), Vector4(.278,.466,.967,.733),
		Vector4(.115,.493,.89,.493), Vector4(.032,.483,.966,.483)],
	"mouse":[
		Vector4(.322,.366,.946,.932), Vector4(.081,.507,.92,.507),
		Vector4(.094,.312,.91,.716)],
	"router":[
		Vector4(.033,.064,.968,.936), Vector4(.027,.179,.956,.18),
		Vector4(.343,.788,.661,.788)],
	"player":[
		Vector4(.031,.069,.974,.924), Vector4(.041,.493,.955,.493),
		Vector4(.076,.485,.478,.288)],
	"camera":[
		Vector4(.219,.092,.746,.908), Vector4(.185,.128,.819,.864),
		Vector4(.196,.238,.199,.776)],
	"keyboard":[
		Vector4(.041,.146,.955,.837), Vector4(.057,.088,.943,.908),
		Vector4(.039,.524,.967,.515)],
	"speaker":[
		Vector4(.043,.55,.96,.43), Vector4(.043,.55,.96,.43),
		Vector4(.048,.728,.608,.036)],
	"reader":[
		Vector4(.128,.186,.866,.265), Vector4(.117,.308,.953,.945),
		Vector4(.502,.287,.51,.756)],
	"phone":[
		Vector4(.039,.174,.958,.826), Vector4(.045,.121,.956,.925),
		Vector4(.294,.489,.71,.489)],
	"tablet":[
		Vector4(.035,.105,.956,.912), Vector4(.035,.105,.956,.912),
		Vector4(.322,.045,.691,.937)],
	"arcade":[
		Vector4(.112,.205,.898,.69), Vector4(.068,.252,.919,.767),
		Vector4(.098,.497,.902,.497)],
	"handheld":[
		Vector4(.187,.159,.953,.904), Vector4(.064,.07,.94,.936),
		Vector4(.521,.884,.919,.884)],
	"synth":[
		Vector4(.096,.27,.902,.693), Vector4(.433,.242,.922,.242),
		Vector4(.073,.242,.558,.242), Vector4(.122,.016,.869,.016)],
	"laptop":[
		Vector4(.172,.848,.797,.849), Vector4(.027,.277,.35,.909),
		Vector4(.975,.277,.656,.909), Vector4(.096,.089,.889,.089),
		Vector4(.096,.278,.889,.278)],
	"mini":[
		Vector4(.331,.919,.88,.085), Vector4(.242,.723,.926,.924),
		Vector4(.04,.089,.954,.897)],
	"gpu":[
		Vector4(.808,.177,.807,.727), Vector4(.041,.105,.957,.884),
		Vector4(.107,.098,.888,.1)]
}

static func _pin(subject:Node3D,box:AABB,surfaces:Dictionary,x:float,z:float)->Vector3:
	# Seam, circular recess or open screw hole? Prefer the neighbouring
	# rim of that same feature and never borrow the surface below it.
	for radius in [0.,.012,.029,.055,.086]:
		for i in (8 if radius else 1):
			var uv:=Vector2(x,z)+Vector2.from_angle(i*PI*.25)*float(radius)
			var point:=box.position+box.size*Vector3(uv.x,1.,uv.y)+Vector3.UP
			var best:=Vector3.INF
			for surface in subject.get_children():
				if not surface is MeshInstance3D or not surface.mesh or not surface.visible:continue
				var inv:Transform3D=surface.transform.affine_inverse()
				var ray:=inv.basis*Vector3.DOWN
				if surface.get_aabb().intersects_ray(inv*point,ray)==null:continue
				var mesh:Mesh=surface.mesh
				if not mesh in surfaces:surfaces[mesh]=mesh.generate_triangle_mesh()
				var hit:Dictionary=surfaces[mesh].intersect_ray(inv*point,ray)
				if not hit:continue
				var p:Vector3=surface.transform*hit.position
				if not best.is_finite() or p.y>best.y:best=p
			if best.is_finite():return best
	return Vector3.INF

static func pins(mount,id:String)->PackedVector3Array:
	if id not in mount.parts:return PackedVector3Array()
	var rule:=Vector4.ZERO
	if id.begins_with("td_aux"):rule=PAIRS[mount.kind][int(id.right(1))]
	elif id in ["motor_l","motor_r"]:
		var hand:=-1. if id=="motor_l" else 1.
		if not mount.out(id):
			var motor:=Vector3(hand*5.995,.599,1.133)
			var result:=PackedVector3Array()
			for i in 2:
				var pin:=Vector3(hand*(5.93+i*.796),.5845,2.444-i*.235)
				result.append((pin-motor).rotated(Vector3.UP,-hand*.303))
			return result
		rule=Vector4(.784,.974,.214,.974) if hand<0. else Vector4(.214,.974,.784,.974)
	else:return PackedVector3Array()
	var part:Node3D=mount.parts[id]
	var box:=Pieces.bounds(part)
	var a:=_pin(part,box,mount.surfaces,rule.x,rule.y)
	var b:=_pin(part,box,mount.surfaces,rule.z,rule.w)
	if not a.is_finite() or not b.is_finite():return PackedVector3Array()
	return PackedVector3Array([a,b])
