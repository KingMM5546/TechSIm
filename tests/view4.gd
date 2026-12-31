extends "res://tests/live4.gd"
## Each image comes directly from the in-game instrument, after moving its
## lens. Compare the fault with an intact assembly in the same lighting.
const Section=preload("res://bench/live/section.gd")
const Components=preload("res://bench/components.gd")
var photos:={}

func check_device(k:String,v:int):
	await setup(k,v)
	await Route.press(self,"connect")
	await Route.press(self,"visual")
	if errors:return
	context=k+" fault "+str(v)
	var view=dock.instruments.deck.driver.viewer
	for i in [0,1,2]:await Route.press(self,"zone"+str(i))
	await frames(9)
	var sample:Node3D=view.frame.find_child("ServiceDetail",true,false)
	expect(sample!=null and sample.get_child_count()>1,"service model present")
	if errors:return
	var bounds:AABB=sample.transform*Components.bounds(sample)
	expect(absf(bounds.get_center().x)<.05 and absf(bounds.get_center().z)<.06,"aligned "+str(bounds))
	expect(bounds.size.x<4.74 and bounds.size.z<4.28 and maxf(bounds.size.x,bounds.size.z)>2.,"visible fit "+str(bounds))
	expect(view.swatch.issue==v and dock.available("record"),"all three areas, appropriate observation")
	if capture:
		await RenderingServer.frame_post_draw
		var pic:Image=view.screen.get_texture().get_image()
		var region:=pic.get_region(Rect2i(88,62,303,324))
		if v==0:photos[k]=region
		else:
			expect(photos[k].get_data()!=region.get_data(),"different assembly when repaired")
		expect(pic.save_png(path+k+"-"+str(v)+".png")==OK,"instrument image")
		captures+=1
		if v==0:await snap(k+"-bench")
	expect(b.r.casefile.before.is_empty(),"viewer does not write evidence")
	await Route.press(self,"record")
	expect(b.r.casefile.before.get("visual",false),"recorded visible fault")

func run():
	path="res://build/four/sections/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	for k in Section.SAMPLE:
		for v in [0,7]:
			await check_device(k,v)
			if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("PASS service detail live ",count," checks, ",captures," captures")
	quit()
