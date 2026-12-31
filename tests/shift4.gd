extends "res://tests/rework4.gd"
## An Engineering shift ends intake at five. The accepted case belongs
## to the shop until settlement or a deliberate return, even overnight.

func verify_boundary(label:String):
	scenario=label
	snapshot(label)
	if failed:return
	var c:Dictionary=d.career
	var ticket:Dictionary=c.active.ticket.duplicate()
	var id:String=ticket.id
	var cash:int=d.cents
	var total:int=c.personal
	expect(d.tech and d.phase=="open" and d.time<Route.DAY_SECONDS,"real timed checkpoint")
	if failed:return
	good(Orders.give_back(d,id,ticket.roll))
	good(shop.tick(Route.DAY_SECONDS-d.time-.125))
	expect(not Orders.intake_closed(d),"4:59 PM")
	good(Orders.problem(d,id,ticket.roll))
	var last:=d.duplicate(true)
	good(shop.tick(.125))
	expect(Orders.intake_closed(d),"5:00 PM")
	for delay in [0.,.01,190.,900.]:
		good(shop.tick(delay))
		var snapshot_at_close:=d.duplicate(true)
		for n in range(1,c.optics+1):
			for model in Special.models(n):
				var proposal:=Orders.offer(d,model)
				expect(proposal and "5 PM" in Orders.problem(d,model,proposal.roll),"no new "+model)
				rejected(Orders.sign(d,model,proposal.roll))
		rejected(Orders.sign(d,id,ticket.roll))
		expect(snapshot_at_close==d,"failed intake never consumes a job or a fee")
	# Compare the same time and case against the untimed rule. No
	# fictional switch of difficulty is ever written to a player profile.
	var cozy:=d.duplicate(true)
	cozy.tech=false
	expect(not Orders.intake_closed(cozy),"Cozy has no time limit")
	good(Orders.sign(cozy,id,ticket.roll))
	expect(not cozy.career.active.state.tech,"Cozy contract retained")
	d=last
	shop.data=d
	c=d.career
	good(Orders.sign(d,id,ticket.roll))
	good(shop.tick(42.))
	persist()
	expect(Orders.intake_closed(d) and c.active.ticket==ticket,"reserved after five")
	good(Orders.bench_error(d))
	restore(c.active.state)
	if failed:return
	persist()
	good(Orders.settle(d))
	var paid:=Orders.payment(ticket.quote,0,true)
	expect(c.personal==total+1 and d.cents==cash+paid,"on-time booking gets the full earned fee")
	rejected(Orders.settle(d))
	rejected(Orders.sign(d,"loop",Orders.offer(d,"loop").roll))
	expect(d.cents==cash+paid,"no repeat award")
	persist()
	open_another_shift()
	if failed:return
	var open_case:=Orders.offer(d,"loop")
	expect(not Orders.intake_closed(d) and open_case.day==d.day,"tomorrow has fresh deliveries")
	good(Orders.sign(d,"loop",open_case.roll))
	persist()
	print(label," on time, after hours and reopened day ",d.day)

func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):progress_dir=arg.trim_prefix("--routes-at=")+"/"
	path="user://test_contract_hours.save"
	for id in ["tier-1","tier-2","tier-3","tier-4","beacon"]:
		if not failed:verify_boundary(id)
	print("PASS" if not failed else "FAIL"," contract days ",checks," checks, ",failed," errors")
	quit(int(failed>0))
