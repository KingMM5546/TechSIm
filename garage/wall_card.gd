extends Node3D
## A postcard chosen in the journal becomes part of the actual room.
const AT=Vector3(5.401,1.57,-.539)
const MAIL=Vector3(5.336,1.416,-1.738)
const SIZE=Vector3(.16,.485,.425)
var current:={}
var face:MeshInstance3D
var caption:Label3D
var ink:StandardMaterial3D
var pin:Node3D

func solid(hex:String)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=.84
	return m

func block(parent:Node,at:Vector3,dim:Vector3,color:String)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	var part:=BoxMesh.new()
	part.material=solid(color)
	part.size=dim
	obj.mesh=part
	parent.add_child(obj)
	obj.position=at
	return obj

func _ready():
	name="Pinned postcard"
	position=AT
	rotation=Vector3(0.,-PI*.5,-.072)
	block(self,Vector3(0.,0.,-.014),Vector3(.38,.44,.012),"263328")
	block(self,Vector3.ZERO,Vector3(.38,.44,.007),"ffefd2")
	block(self,Vector3(0,.025,.004),Vector3(.337,.335,.003),"275950")
	face=MeshInstance3D.new()
	add_child(face)
	var q:=QuadMesh.new()
	q.size=Vector2(.327,.327)
	ink=solid("ffffff")
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	ink.alpha_scissor_threshold=.28
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.emission_enabled=true
	ink.emission=Color.WHITE
	ink.emission_energy_multiplier=.165
	q.material=ink
	face.mesh=q
	face.position=Vector3(0,.025,.01)
	caption=Label3D.new()
	add_child(caption)
	caption.font_size=46
	caption.pixel_size=.00112
	caption.modulate=Color("23453c")
	caption.outline_size=0
	caption.position=Vector3(0,-.178,.009)
	pin=Node3D.new()
	add_child(pin)
	pin.position=Vector3(.009,.205,.018)
	var brass:=MeshInstance3D.new()
	pin.add_child(brass)
	var cap:=SphereMesh.new()
	cap.radius=.021
	cap.height=.037
	cap.radial_segments=16
	cap.rings=8
	cap.material=solid("db7a39")
	brass.mesh=cap
	hide()

func update_card(card:Dictionary):
	if current==card:return
	current=card.duplicate()
	visible=not current.is_empty()
	if not visible:return
	var tex:Texture2D=load("res://garage/portraits/"+str(current.who).to_lower()+".png")
	ink.albedo_texture=tex
	ink.emission_texture=tex
	caption.text=current.who+"   /   %02d"%(current.index+1)
