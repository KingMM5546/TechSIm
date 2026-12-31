extends "res://tests/instruments.gd"
const Stage=preload("res://ui/design/model.gd")
const Commission=preload("res://lab/commission.gd")
var stage:=Stage.new()
var paper:=Control.new()
var output:="res://build/three/design/"

func paint():
	paper.draw_rect(Rect2(0,0,1280,720),Color("101e1c"))
	paper.draw_rect(Stage.VIEW,Color("3a7166"))
	if stage.texture():paper.draw_texture_rect(stage.texture(),Stage.VIEW,false)
	for slot in 6:
		var pt:=stage.anchor(slot)
		var hit:=stage.hit(pt)
		paper.draw_circle(pt,7.,Color("eed068") if hit==slot else Color("cb5826"))
		paper.draw_string(ThemeDB.fallback_font,pt+Vector2(-5.,5.),str(slot),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.BLACK)
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	paper.size=Vector2(1280,720)
	root.add_child(paper)
	stage.attach(paper,true)
	paper.draw.connect(paint)
	for i in 3:
		var t:=Time.get_ticks_msec()
		stage.rebuild(Commission.fresh(i).draft,Commission.BRIEFS[i].model)
		print("Assemble ",i," in ",Time.get_ticks_msec()-t," ms.")
		for reveal in [0.,.16,1.]:
			stage.tower.expose(reveal)
			for part in stage.Service.BAYS:
				expect(stage._bounds[part][0].transform.is_equal_approx(Transform3D.IDENTITY),"portfolio opens panel only")
		for style in 3:
			stage.show(style)
			paper.queue_redraw()
			await frames(3)
			if capture:
				await RenderingServer.frame_post_draw
				var shot:=root.get_texture().get_image().get_region(Rect2i(Stage.VIEW))
				expect(shot.save_png(output+"rig%d%d.png"%[i,style])==OK,"proof")
			var hits:=[]
			for slot in 6:
				var pt:=stage.anchor(slot)
				hits.append(stage.hit(pt))
				expect(Stage.VIEW.has_point(pt),"within preview")
			print(i," View ",style," hits ",hits)
			if style==2:
				print("Sites ",stage.sites().keys())
				expect(hits==[5,1,2,3,4,5],"cooler hides the CPU")
				expect(stage.sites().size()==5 and not stage.sites().has("site0"),"only exposed markers")
				expect(not stage.transfer(0) and not stage.transfer(1),"no extraction through the cooler")
				expect(stage.transfer(5),"lift cooler")
				expect(stage.hit(stage.anchor(0))==0 and stage.sites().has("site0"),"exposes CPU")
				expect(stage.transfer(5),"refit cooler")
			if style==0:expect(hits==[3,3,3,3,3,3],"closed panel shields inside")
		stage.rotate(Vector2(228.,139.))
		stage.magnify(2.)
		stage.home()
	clearance()
	paper.free()
	await frames()
	print("PASS studio model ",count," errors ",errors)
	quit(0)


func clearance():
	var draft:Dictionary=Commission.fresh(0).draft
	for tier in 4:
		context="Side opening, size "+str(tier)
		draft.parts.fill(tier)
		stage.rebuild(draft,"Fit")
		stage.reduced=true
		stage.show(0)
		stage.reduced=false
		stage.show(2)
		for tick in 32:
			stage.step(1./60.,false)
			for id in stage.Service.BAYS:
				expect(stage._bounds[id][0].transform.is_equal_approx(Transform3D.IDENTITY),"no free extraction")
		var back:=stage.Service.BAYS.duplicate()
		back.reverse()
		for slot in stage.Service.BAYS+back:
			var fitted:bool=slot in stage.rig.out
			expect(stage.transfer(slot),"legal transfer "+str(slot))
			expect(stage.tower.mounts.get_parent()==stage.tower.body,"standoffs remain on chassis")
			for tick in 28:
				stage.step(1./60.,false)
				expect(not stage.tower.panel.visible,"keep lid clear")
				var node:Node3D=stage._bounds[slot][0]
				var box:AABB=node.transform*stage._bounds[slot][1]
				if box.end.x>=9.57 and box.position.x<=10.67:
					var ok:=box.position.y>=2.51 and box.end.y<=32.56 and box.position.z>=-15.44 and box.end.z<=14.43
					expect(ok,"slot %d tick %d %s"%[slot,tick,str(box)])
					if errors:return
			expect(stage.moving<0 and (slot in stage.rig.out)!=fitted,"complete transfer")
			if not fitted:
				expect(stage.well(slot).has_point(stage.anchor(slot)),"real part in matching well")
				expect(not stage.seated(),"not ready for power")
			else:
				expect(stage._bounds[slot][0].transform.is_equal_approx(Transform3D.IDENTITY),"return to original pose")
		stage.show(0)
		for i in 19:stage.step(1./60.,false)
		stage.show(2)
		expect(stage.transfer(5),"queue lift")
		for i in 45:
			stage.step(1./60.,false)
			expect(not stage.tower.panel.visible or stage.travel==0.,"delayed lift clears cover")
		expect(stage.transfer(5),"return lift")
		stage.show(0)
		for i in 45:
			stage.step(1./60.,false)
			expect(not stage.tower.panel.visible or stage.moving<0,"no closing on a moving part")
		expect(stage.seated(),"closed and ready")
		stage.show(2)
		stage.transfer(5)
		stage.step(.033,false)
		stage.transfer(5)
		stage.show(0)
		for i in 45:stage.step(1./60.,false)
		expect(stage.seated() and stage._slide==0.,"cancel queued lift and reclose while opening")

