extends "res://tests/career4.gd"
## One full tour from the paid career, with automatic and hand deliveries.
const Survey=preload("res://campaign/survey.gd")

func load_route(label:String):
	var file:=FileAccess.open(progress_dir+label+".bin",FileAccess.READ)
	expect(file!=null,"Run career4 first")
	if failed:return
	d=file.get_var()
	file.close()
	shop.data=d
	shop.save_path=path
	valid()

func forged(values:Dictionary):
	var broken:=d.duplicate(true)
	broken.career.survey.merge(values,true)
	expect(not Journal.valid(broken),"reject invalid print file "+str(values))

func variety():
	var letters:={}
	for index in Survey.COUNT*4:
		var request={"field":index%Survey.COUNT,"index":index}
		var line:=Survey.letter(request)
		expect(not letters.has(line) and line.length()<=120,"four tours of distinct school mail")
		expect(not "first print" in line and line==Survey.letter(request),"order-safe mail, even if the key arrives late")
		letters[line]=true
	var variants:={}
	var sums:=0
	for i in 180:
		expect(sums==Survey.invested(i),"exact investment "+str(i))
		sums+=Survey.cost(i)
	for n in range(77,177):
		var preview:={"seed_value":n,"career":{},"tech":bool(n%2)}
		var last:=-1
		for season in 3:
			var order:={}
			var samples:={}
			for j in Survey.COUNT:
				preview.career.survey={"prints":season*Survey.COUNT+j}
				var p:=Survey.plan(preview)
				var off:=Survey.offset(preview)
				expect(Survey.drift(preview,-off)==0. and Survey.bounded(-off)==-off and Survey.drift(preview,Vector3i.ZERO)>40.,"every correction accessible")
				expect(not order.has(p.field) and p.field!=last and p.tier in [1,2,3] and p.id in Special.models(4),"sequenced")
				order[p.field]=true
				samples[p.id]=true
				variants[str(p.id)+str(p.tier)+str(p.qty)+str(p.field)]=true
				last=p.field
			expect(samples.size()==3 and order.size()==6,"all subjects")
	expect(variants.size()>145,"request diversity")
	print("Survey ",variants.size()," sky, model and support assignments across 300 sets")

func hand(id:String):
	if Orders.intake_closed(d):open_another_shift()
	if not failed:super(id)

func tour():
	load_route("after")
	if failed:return
	var before:Dictionary=d.duplicate(true)
	rejected(Survey.fund(d,0))
	expect(before==d,"no money before ending")
	load_route("endless")
	if failed:return
	var c:Dictionary=d.career
	var gap:Dictionary=d.duplicate(true)
	gap.cents=Survey.cost(0)+Firm.reserve(d)-1
	rejected(Survey.fund(gap,0))
	gap.cents+=1
	good(Survey.fund(gap,0))
	expect(gap.cents==Firm.reserve(d),"cent exact reserve")
	var capital:int=d.books.capital
	expect(not c.has("survey"),"legacy profile")
	rejected(Line.switch(d,"auto",-1))
	rejected(Line.switch(d,"counter",2))
	rejected(Survey.hang(d,2))
	rejected(Survey.fund(d,1))
	savepoints=true
	sim=true
	for i in 7:
		if failed:return
		scenario="Field "+str(i)
		var p:=Survey.plan(d)
		var available:int=d.cents
		if available<p.price+Firm.reserve(d):
			hand(Special.models(4)[i%3])
			available=d.cents
		if available<p.price+Firm.reserve(d):
			hand(Special.models(4)[(i+1)%3])
			available=d.cents
		good(Survey.fund(d,i))
		if failed:return
		rejected(Survey.fund(d,i))
		var delta:Vector3i=-Survey.offset(d)
		rejected(Survey.develop(d,i,delta))
		expect(available-d.cents==p.price,"charged once")
		expect(d.books.capital-capital==Survey.invested(i+1),"reconciles")
		expect(not Survey.progress(d).hand and not Survey.progress(d).sent and not Survey.progress(d).manual,"no retroactive credit")
		persist()
		if i==0:
			capture_at("survey-paid")
			forged({"job":[]})
			forged({"prints":-1})
			forged({"quality":[0,0,2,0,0,0]})
			forged({"wall":p.field})
			forged({"job":{"day":d.day,"alien":c.done[p.id]+1,"crew":0,"lab":3}})
			forged({"job":{"day":0,"crew":0,"lab":0,"alien":0}})
			forged({"quality":[0,false,0,0,0,0]})
			good(Line.switch(d,"pool",p.tier))
			good(Line.switch(d,"auto",1))
			if c.today+p.qty+2>=Line.LIMIT[5]:
				open_another_shift()
			work_time(640.)
			expect(Survey.progress(d).sent==p.qty and not Survey.progress(d).ready,"crew can only supply conventional leg")
			good(Line.switch(d,"auto",0))
		else:
			hand(Special.models(p.tier)[i%3])
			expect(Survey.progress(d).manual and not Survey.progress(d).ready,"hand route remains open")
		if failed:return
		var active:=Survey.progress(d)
		expect(Survey.supported(active) and not active.hand,"support satisfied before personal visit")
		persist()
		hand(p.id)
		if failed:return
		valid()
		expect(Survey.progress(d).hand and Survey.progress(d).ready,"two requirements")
		rejected(Survey.develop(d,i+1,delta))
		rejected(Survey.develop(d,i,delta+Vector3i(0,0,1)))
		rejected(Survey.develop(d,i,delta+Vector3i(0,4,0)))
		rejected(Survey.develop(d,i,Vector3i.ZERO))
		capture_at("survey-ready"+str(i))
		persist()
		good(Survey.develop(d,i,delta+Vector3i(int(i==0),0,0)))
		rejected(Survey.develop(d,i,delta))
		expect(c.survey.prints==i+1 and c.survey.wall==p.field and c.survey.quality[p.field]==(1 if not i else 2),"hang the correct result")
		if i==0:forged({"job":{},"wall":-2})
		persist()
		if i>=5:
			for k in 6:good(Survey.hang(d,k))
			persist()
			capture_at("survey-album"+str(i))
	expect(c.survey.quality==[2,2,2,2,2,2] and c.survey.prints==7,"exact replacement, six best exposures")
	expect(Firm.next(d)==["endless",0] and Firm.chapter(d)==8 and c.homecoming,"no change to story")
	print("Survey ",Survey.count(c)," prints, invested ",d.books.capital-capital," cents, cash ",d.cents)

func run():
	if not OS.get_cmdline_user_args().has("--fixture"):quit(2);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):progress_dir=arg.trim_prefix("--routes-at=")+"/"
	path="user://test_survey.save"
	d={"day":1,"phase":"morning","cents":0}
	variety()
	if not failed:tour()
	print("PASS" if not failed else "FAIL"," school observatory ",checks," checks, ",failed," errors")
	quit(int(failed>0))
