extends "res://tests/career4.gd"
## A case may leave and come back. Distinct quality costs travel with it.
const Design=preload("res://shop/designs.gd")
const Merits=preload("res://shop/merits.gd")

func week():
	scenario="sunday"
	for key in ["paid","special","volume"]:
		var report:={"bills":Route.BILL,"paid":0,"special":0,"volume":0,"net":1800,"rush":0,"credit":0}
		expect(not Design.earned_week(report),"no fee")
		report[key]=1 if key=="paid" else 19800
		expect(Design.earned_week(report),"profit from "+key)
		report.credit=1900
		expect(not Design.earned_week(report),"debt excluded")
		report.credit=0
		d.last_week=report
		var b:Dictionary=Merits._book(d)
		b.flags.erase("patient")
		Merits.finish_week(d)
		expect(b.flags.get("patient",false),"planning ahead "+key)
		b.flags.erase("patient")
		d.last_week.rush=150
		Merits.finish_week(d)
		expect(not b.flags.get("patient",false),"no rush fees "+key)

func snapshot(label:String):
	var f:=FileAccess.open(progress_dir+label+".bin",FileAccess.READ)
	expect(f!=null,"prepare test data via career4")
	if failed:return
	d=f.get_var()
	f.close()
	shop.data=d
	shop.save_path=path
	shop.events.clear()
	valid()

func miss(s:Dictionary,which:int):
	var causes:=Kit.faults(s.id,s.roll)
	for i in 3:action(s,"run",i,Kit.input(s.id,i))
	action(s,"plug",-1,1)
	for i in Special.lock_count(s.id):action(s,"turn",i,1)
	action(s,"case",-1,1)
	for i in 3:action(s,"scan",i,Kit.pole(s.id,s.roll,i))
	var incorrect:=range(1,8).filter(func(j):return j!=causes)
	action(s,"select",-1,incorrect[which])
	action(s,"sign")
	expect(not s.signed and Special.mistakes(s)==1,"one distinct wrong call")

func issue(label:String):
	scenario=label
	snapshot(label)
	if failed:return
	var c:Dictionary=d.career
	var o:Dictionary=c.active.ticket.duplicate()
	var initial:int=d.cents
	var prior:int=c.perfect
	expect(Firm.next(d)[0]=="resume","active case wins")
	var found:=0
	for i in [0,0,1]:
		miss(c.active.state,i)
		found=i+1
		expect(Orders.corrections(c,o)==found,"count unique reports")
		good(Orders.give_back(d,o.id,o.roll))
		persist()
		expect(c.active.is_empty() and c.rework.has(o.id) and d.cents==initial,"unpaid unfinished case")
		expect(o==Orders.offer(d,o.id) and Orders.corrections(c,o)==found,"same issue still priced")
		good(Orders.sign(d,o.id,o.roll))
		expect(Special.mistakes(c.active.state)==0 and not c.active.state.survey,"work reset")
		expect(Orders.corrections(c,o)==found,"rework cannot restore precision bonus")
		persist()
		if failed:return
		if i==1:
			savepoints=true
			capture_at("rework-"+label)
	var note:Dictionary=c.rework[o.id]
	for patch in [{"day":d.day+1},{"roll":o.roll+1},{"refused":1},{"refused":1<<Kit.faults(o.id,o.roll)},{"slips":8},{"refused":0,"slips":0}]:
		var bad:=d.duplicate(true)
		bad.career.rework[o.id].merge(patch,true)
		expect(not Journal.valid(bad),"forged work history "+str(patch))
	expect(note.slips==0,"no physical defects so far")
	if o.id=="beacon":
		# The single artifact retains its ticket over a day boundary.
		good(Orders.give_back(d,o.id,o.roll))
		good(shop.close_day(true))
		good(shop.next_day())
		persist()
		good(shop.open())
		good(Firm.visit(d,2))
		# The beacon keeps its original serial. A different case paid
		# between packing and resuming it must not invalidate the save.
		var side:=Orders.offer(d,"whorl")
		good(Orders.sign(d,side.id,side.roll))
		restore(c.active.state)
		good(Orders.settle(d))
		prior+=1
		persist()
		expect(Orders.offer(d,o.id)==o and Orders.corrections(c,o)==2,"overnight beacon")
		good(Orders.sign(d,o.id,o.roll))
		if failed:return
	var price:int=Orders.payment(o.quote,found,d.tech)
	restore(c.active.state)
	good(Orders.settle(d))
	expect(c.perfect==prior and c.slips.front().slips==found and c.slips.front().earned==price,"precise receipt")
	expect(not c.rework.has(o.id),"settled")
	var next:=Orders.offer(d,o.id)
	if next:expect(not Orders.corrections(c,next),"new ticket has no deductions")
	persist()
	print(o.id," recovered ",price," with ",found," corrections instead of ",Orders.payment(o.quote,0,d.tech))

func clean_return():
	scenario="unique parcel before any correction"
	snapshot("beacon")
	if failed:return
	var original:Dictionary=d.career.active.ticket.duplicate()
	var bank:int=d.cents
	var perfect:int=d.career.perfect
	var first:=Special.fresh(original.id,original.roll,d.tech)
	action(d.career.active.state,"run",0,Kit.input(original.id,0))
	good(Orders.give_back(d,original.id,original.roll))
	persist()
	good(shop.close_day(true))
	good(shop.next_day())
	persist()
	good(shop.load_game())
	d=shop.data
	var c:Dictionary=d.career
	expect(d.day>original.day and Orders.offer(d,original.id)==original,"repacked clean beacon keeps its exact day and transit number")
	if failed:return
	expect(not Orders.corrections(c,original) and d.cents==bank,"no corrections, charge or free money for a return")
	for patch in [{"day":d.day+1},{"roll":original.roll+1},{"refused":0,"slips":0},{"slips":0}]:
		var corrupt:=d.duplicate(true)
		corrupt.career.rework[original.id].merge(patch,true)
		expect(not Journal.valid(corrupt),"reject forged reservation "+str(patch))
	good(shop.open())
	good(Firm.visit(d,2))
	var extra:=Orders.offer(d,"whorl")
	good(Orders.sign(d,extra.id,extra.roll))
	restore(c.active.state)
	good(Orders.settle(d))
	persist()
	var old:int=d.cents
	good(Orders.sign(d,original.id,original.roll))
	expect(c.active.state==first and c.active.ticket==original,"clean unpack resets progress but preserves every calibration")
	persist()
	restore(c.active.state)
	good(Orders.settle(d))
	var reward:=Orders.payment(original.quote,0,d.tech)
	expect(c.perfect==perfect+2 and d.cents==old+reward and c.slips.front().earned==reward,"full clean grant once")
	expect(not c.rework.has(original.id) and not Orders.offer(d,original.id),"retire the only beacon")
	rejected(Orders.settle(d))
	persist()
	print("Clean beacon held across days ",original.day," and ",d.day,". Award ",reward)

func rollover():
	snapshot("endless")
	if Orders.intake_closed(d):open_another_shift()
	var c:Dictionary=d.career
	var main_id:String=Special.models(4)[0]
	var other_id:String=Special.models(3)[0]
	var anchor:=Orders.offer(d,main_id)
	var other:=Orders.offer(d,other_id)
	good(Firm.visit(d,2))
	for o in [anchor,other]:
		good(Orders.sign(d,o.id,o.roll))
		expect(not Orders.corrections(c,o),"separate offer")
		miss(c.active.state,0)
		good(Orders.give_back(d,o.id,o.roll))
	expect(c.rework.size()==2,"independent offers")
	good(Orders.sign(d,main_id,anchor.roll))
	good(shop.close_day(true))
	good(shop.next_day())
	persist()
	expect(c.rework.keys()==[main_id] and Orders.corrections(c,anchor)==1,"overnight signed ticket")
	expect(Orders.corrections(c,Orders.offer(d,other_id))==0,"new day and new offer")
	good(Orders.give_back(d,main_id,anchor.roll))
	expect(c.rework.is_empty() and Orders.offer(d,main_id)!=anchor,"old case left, no carried costs")
	persist()

# The original thirteen paid offers can miss one of the seven calibration
# tools. Find an earned later ticket that actually needs a contact clean.
func cleaning_ticket():
	snapshot("endless")
	if failed:return
	if Orders.intake_closed(d):open_another_shift()
	for n in 8:
		for tier in [3,2,1]:
			for id in Special.models(tier):
				var o:Dictionary=Orders.offer(d,id)
				if not o:continue
				var affected:=Kit.faults(id,o.roll)
				for i in 3:
					if (affected&(1<<i)) and Kit.repair(id,i)=="clean":
						if d.career.site!=2:good(Firm.visit(d,2))
						good(Orders.sign(d,id,o.roll))
						valid()
						savepoints=true
						capture_at("extra-clean")
						print("Cleaning guide ",id," day ",d.day," module ",i)
						return
		open_another_shift()
		if failed:return
	expect(false,"contact cleaning unavailable over eight shifts")

func run():
	if not OS.get_cmdline_user_args().has("--fixture"):quit(2);return
	path="user://test_rework.save"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):progress_dir=arg.trim_prefix("--routes-at=")+"/"
	snapshot("endless")
	if not failed:week()
	for label in ["tier-1","tier-2","tier-3","tier-4","beacon"]:
		if not failed:issue(label)
	if not failed:clean_return()
	if not failed:rollover()
	if not failed:cleaning_ticket()
	print("PASS" if not failed else "FAIL"," return costs ",checks," checks, ",failed," errors")
	quit(int(failed>0))
