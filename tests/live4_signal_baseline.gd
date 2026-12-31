extends "res://tests/live4.gd"
## Frozen before/after check. Run with --before only against the previous meter.
const KINDS=["tv","camera","radio","player","speaker","router","reader","tablet","phone"]
func run():
	var mounted:=0
	for kind in KINDS:
		await setup(kind)
		await Route.press(self,"connect")
		await Route.press(self,"response")
		if errors:return
		var d=dock.instruments.deck
		var live:bool=dock.instruments.operating()
		var mapped:=false
		var lcd:=false
		if live:
			for id in d.areas:
				if dock.at(Route.point(self,id))==id:mapped=true
			for child in d.root.get_children():
				if child is SubViewport and child.size.x>0 and child.size.y>0:lcd=true
		print("BENCH ",kind," live=",live," mapped=",mapped," lcd=",lcd)
		if live and mapped and lcd:mounted+=1
		expect(not dock.available("record"),"fresh control lock")
		if errors:return
	if ui:ui.free()
	if b:b.free()
	await frames()
	print("MEASURE mounted devices ",mounted," / ",KINDS.size())
	if "--before" not in OS.get_cmdline_user_args():
		expect(mounted==KINDS.size(),"All nine devices on their live display")
	if not errors:quit()
