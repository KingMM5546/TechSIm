extends SceneTree
## Record model coordinate envelopes to validate interactive surfaces.
const Body=preload("res://bench/hardware.gd")
const Controller=preload("res://bench/controller.gd")
const Repair=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	call_deferred("run")

func run():
	for kind in Catalog.DEVICE:
		var mount=Node3D.new()
		root.add_child(mount)
		var builder=Controller.new() if kind=="pad" else Body.new(kind)
		builder.build(mount,Repair.fresh() if kind=="pad" else Service.fresh(kind),true,true,-1)
		for child in builder.pad.find_children("*","MeshInstance3D",true,false):
			if not child.mesh or not child.is_visible_in_tree():continue
			var x:Transform3D=builder.pad.global_transform.affine_inverse()*child.global_transform
			var bb:AABB=x*child.get_aabb()
			var faces:int=child.mesh.get_surface_count()
			print(kind," ",child.name," ",builder.pad.get_path_to(child)," ",x.origin," ",bb," rot ",x.basis.get_euler()," mats ",faces)
		mount.free()
	quit()
