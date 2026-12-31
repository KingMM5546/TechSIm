extends RefCounted
## Finish numbers match the small-run mould library. Lighting is applied in
## the renderer, never baked to vertex paint. Text and lamps have no relief.
const SHADER=preload("res://bench/stock.gdshader")
const ABS=preload("res://assets/maps/workshop_resin.png")
const ALLOY=preload("res://assets/maps/workshop_alloy.png")
const MASK=preload("res://assets/maps/workshop_mask.png")
const SPEC=[
	[ABS, Vector4(.035,.46,.26,.39), Vector3(.16,.248,.306), Vector3(1.,.995,.98)],
	[ALLOY, Vector4(.674,.365,.179,.49), Vector3(.18,.148,.181), Vector3(.994,.996,1.)],
	[ABS, Vector4(.019,.723,.323,.317), Vector3(.178,.321,.274), Vector3(.946,.952,.964)],
	[ALLOY, Vector4(.325,.116,.012,.713), Vector3(.1,.029,.032), Vector3(.79,.882,.955)],
	[MASK, Vector4(.149,.404,.21,.372), Vector3(.197,.299,.224), Vector3(.848,.894,.842)]
]
static var shared:Dictionary={}

static func surface(finish:int,paint:=Color.WHITE)->ShaderMaterial:
	var spec:Array=SPEC[finish]
	if paint==Color.WHITE and shared.has(finish):return shared[finish]
	var m:=ShaderMaterial.new()
	m.shader=SHADER
	m.set_shader_parameter("relief",spec[0])
	m.set_shader_parameter("coating",spec[1])
	m.set_shader_parameter("grain",spec[2])
	m.set_shader_parameter("tint",spec[3]*Vector3(paint.r,paint.g,paint.b))
	if paint==Color.WHITE:shared[finish]=m
	return m
