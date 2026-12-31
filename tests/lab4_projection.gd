extends "res://tests/exam_models3.gd"
## Refit and project the insulated probe contacts on every applicable
## inspection assembly at its actual opening pose. Includes both board faces.
const Gauge=preload("res://ui/contact_meter.gd")
var tested:=0
var layer:=[]
var seat_pairs:={}

func inspect_layer(upper:String):
	var r:Dictionary=game.bench.r
	var layers:Dictionary=Deep.COVERS.get(Deep.name_of(r),{})
	for lower in layers:
		if int(upper.right(1)) not in layers[lower]:continue
		var seat:=Deep.module_id(lower)
		if Deep.covering(r,seat):continue
		layer=[seat]
		await examine(false)
		layer.clear()

func capture_teardown(side:String):
	if side=="vacant":
		layer=["td_card"]
		await examine(true)
		layer.clear()
	if side!="reverse":return
	await examine(true)
	if game.bench.kind()=="pc":
		await Helper._studs(self,Deep.CARRIER)
		await Helper.use(self,Deep.CARRIER,"hand")
		layer=[Deep.CARRIER]
		await examine(true)
		layer.clear()
		await Helper.use(self,Deep.CARRIER,"hand")
		await Helper._studs(self,Deep.CARRIER)
	var r:Dictionary=game.bench.r
	var seats:=Deep.modules(r)
	if game.bench.kind()=="pad":seats=["motor_l","motor_r"]
	for seat in seats:
		expect(seat_pairs.get(Deep.name_of(r)+seat,0)==3,"mounted and removed probes "+Deep.name_of(r)+" "+seat)

func examine(reverse:bool):
	var b=game.bench
	var kind:=str(b.kind())
	if not b.parts:key(KEY_V)
	var r:Dictionary=b.r
	var before:=r.duplicate(true)
	var ids:=Notes.controls(r)
	if layer:
		expect(layer[0] in ids,"newly exposed seat "+kind+" "+layer[0])
		if errors:return
		ids=layer.duplicate()
	var guide=Guide.new()
	guide.attach(game)
	var ui=game.ui
	ui.page("Projection check","Inside "+kind,-1,540)
	var v=Model.new()
	v.setup(game)
	var meter=Gauge.new()
	ui.body.add_child(meter)
	meter.setup(game)
	for i in ids.size():
		var id:String=ids[i]
		guide.id=id
		var subject=guide.source(id)
		expect(is_instance_valid(subject),"target "+kind+" "+id)
		if errors:return
		v.read_model(id,subject,Notes.title(r,id),guide.describe(r),i,ids.size())
		expect(v.pieces>0,"mesh "+id)
		n+=1
		inspected(kind,id)
		if not Deep.probe(r,id):continue
		if id in Deep.modules(r) or id in ["motor_l","motor_r"]:
			expect(v.pins.size()==2,"model-specific contacts for "+kind+" "+id)
			var separated:bool=Deep.is_out(r,id) or id in r.removed
			expect(v.fitted!=separated and (Deep.probe(r,id)[0]=="OL")==separated,"reading tracks the physical seat "+kind+" "+id)
			seat_pairs[kind+id]=seat_pairs.get(kind+id,0) | (2 if separated else 1)
		v._process(1.)
		var leads=Guide.Contacts.new()
		leads.attach(v,meter,ui,id)
		meter.set_mode("Vf" if id in ["td_card","td_new_card"] else "Ω")
		leads.connect_leads()
		var label:String=kind+" "+id+" "+str(leads.tips)+" "+str(leads.handles)
		expect(not leads.clipped,"in frame "+label)
		expect(leads.handles[0].distance_to(leads.handles[1])>52.,"separate "+label)
		for section in 2:
			expect(leads._hit(leads.handles[section])==section,"tap target "+label)
			expect(leads._hit(leads.tips[section])==section,"pin target "+label)
		if v.fitted:
			v.flip()
			v._process(1.)
			leads._update_points()
			expect(leads.clipped and leads._hit(leads.handles[0])<0,"no probes through the enclosure "+id)
			v._reset()
			v._process(1.)
			leads._update_points()
			expect(not leads.clipped,"reset exposes mounted contacts "+id)
		tested+=1
		var capture_seat:bool=kind in ["keyboard","pc","speaker","mouse"] and id in Deep.modules(r)
		if "--layers" in OS.get_cmdline_user_args():
			capture_seat=(kind in ["console","pc"] and id in Deep.modules(r)) or layer and id!="td_card" or (kind=="pc" and id=="td_card")
		if capture and (capture_seat or "--all-seats" in OS.get_cmdline_user_args()):
			await process_frame
			await RenderingServer.frame_post_draw
			var path:="res://build/four/art/PhysicalInspection/" if "--mounted" in OS.get_cmdline_user_args() else "res://build/four/lab4/projections/"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
			root.get_texture().get_image().save_png(path+kind+("_out_" if Deep.is_out(r,id) or id in r.removed else "_")+id+".png")
		leads.free()
	expect(r==before,"no work or ticket changes")
	if reverse:print("Projected ",kind,". Running total ",tested," fixtures and ",seat_pairs.size()," probed seats")
	ui.clear()
	await process_frame
