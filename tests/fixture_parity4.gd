extends "res://tests/live4.gd"
## The inspection camera must tell the same story as the parts jig, including
## both of the faults where an obscured link is deliberately ambiguous.
const Jig=preload("res://bench/jig.gd")
const Return=preload("res://bench/return_side.gd")
const Tray=preload("res://bench/jig_stock.gd")
var out:="res://build/four/parity/"
var reference:PackedByteArray=[]
var found:=0

func examine(v:int,mounted:=false):
	await setup("pad",v)
	if mounted:b.r.joint_mount=true
	await Route.press(self,"connect")
	await Route.press(self,"visual")
	if errors:return
	context="visual defect "+str(v)
	var view=dock.instruments.deck.driver.viewer
	var sensor:int=view.swatch.issue
	for i in [0,1,2]:await Route.press(self,"zone"+str(i))
	expect(dock.available("record"),"read all stations")
	var edge:=view.frame.find_child("P1",true,false) as MeshInstance3D
	var x=view.frame.find_child("J1 crop",true,false)
	expect(edge!=null and x!=null,"same edge and terminals")
	if errors:return
	var mat:=edge.material_override as ShaderMaterial
	var seed:=float(b.r.casefile.get("serial",1)%41)
	expect(mat.shader==Jig.Fingers and edge.mesh.size==Jig.FINGERS_SIZE,"shared strip")
	expect(mat.get_shader_parameter("sample_id")==seed,"same serial")
	expect(mat.get_shader_parameter("exposed")==(sensor in [1,6]),"residue only when visible")
	expect(is_instance_valid(x.find_child("ServiceMat_J1",true,false)) and is_instance_valid(x.find_child("ServiceMat_Plug_"+str(int(sensor==2)),true,false)),"shared assembly")
	expect((x.get_child(1).position.x< -1.5)==(v in [2,5]),"link obscured exactly by proud plug")
	var body:Node=view.frame.find_child("Tinned link",true,false)
	expect(is_instance_valid(body)==(mounted and not v in [2,5]),"Mount seen only when physically visible")
	var readable_labels:=0
	for node in view.frame.find_children("*","Label3D",true,false):
		if node.text=="P1     /     "+str(Return.TERMINALS):readable_labels+=1
	expect(readable_labels==1,"correct pin count")
	expect(b.r.casefile.before.is_empty(),"no automatic observation")
	if capture:
		for i in [0,1]:
			await Route.press(self,"zone"+str(i))
			await frames(18)
			await RenderingServer.frame_post_draw
			var pic:Image=view.screen.get_texture().get_image()
			expect(pic.save_png(out+"v%d-%d%s.png"%[v,i,"-tin" if mounted else ""])==OK,"save optical comparison")
			if i==1 and v==2 and not mounted:reference=pic.get_data()
			if i==1 and v==5:expect(reference==pic.get_data(),"both ambiguous returns are identical before measuring")
			captures+=1
	await Route.press(self,"record")
	found+=1

func run():
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	expect(Return.TERMINALS==13 and is_equal_approx(Return.SPACING,.504),"13 lands at 5.04 mm")
	expect(Tray.WIRE_COLORS.size()==3,"matched harness")
	for v in [1,2,3,4,5,6]:
		await examine(v)
		if errors:return
	for v in [3,5]:
		await examine(v,true)
		if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	expect(found==8 and (not capture or captures==16),"all cases complete")
	if errors:return
	print("PASS inspection parity ",found," cases ",count," checks, ",captures," captures")
	quit()

