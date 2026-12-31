extends SceneTree
## Run from the repository root with Godot --headless --script shop/test_shop.gd.
## Command-level fixtures inject completed bench actions, never fabricated money,
## elapsed stamps, receipts, ready states or payments. This is not a UI test.

const Shop := preload("res://shop/shop.gd")
const LAYOUT := {"driver": 0, "pick": 1, "tweezers": 2, "insert": 5}
const NEW := {
	"stage": "diagnose", "tested": false, "routed": false, "connected": false,
	"checks": [], "reopens": 0, "turns": [2, 2, 2, 2], "removed": []
}
const ALL := ["left", "right", "dpad", "buttons", "led"]
const NO_LED := ["left", "right", "dpad", "buttons"]

var shop := Shop.new()
var checks := 0
var failures := 0


func _initialize() -> void:
	shop.save_path = "user://ledger-test-%d.save" % OS.get_process_id()
	print("TechSim ledger fixtures / ", Engine.get_version_info().string)
	for scenario in [_two_day_shift, _reverse_order, _late_rework, _ready_reopen, _grades, _bad_snapshots]:
		check(scenario.call() == true, "Completed " + scenario.get_method())
	if FileAccess.file_exists(shop.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shop.save_path))
	print("Ledger: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(result: bool, message: String) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error(message)


func ok(result: String) -> void:
	check(result.is_empty(), "Expected valid command. " + result)


func rejected(action: Callable) -> void:
	var before := shop.data.duplicate(true)
	check(not action.call().is_empty(), "Expected a rejection")
	check(shop.data == before, "Rejected command changed the ledger")


func round_trip() -> void:
	var before := shop.data.duplicate(true)
	ok(shop.save_game())
	var path := shop.save_path
	shop = Shop.new()
	shop.save_path = path
	ok(shop.load_game())
	check(shop.data == before, "Reload changed the saved data")


func open_both(tech: bool) -> void:
	ok(shop.begin(tech, LAYOUT, 2))
	shop.data.delays = [30, 10]
	rejected(shop.buy.bind(false))
	ok(shop.accept(NEW))
	ok(shop.accept(NEW))
	rejected(shop.accept.bind(NEW))
	rejected(shop.take.bind(1))
	ok(shop.batch())
	rejected(shop.batch)


func pass_bench(controls: Array = ALL, routed: bool = true) -> void:
	var repair: Dictionary = shop.job(shop.data.carried).repair
	repair.merge({
		"stage": "test", "tested": true, "connected": true, "routed": routed,
		"turns": [2, 2, 2, 2], "checks": controls.duplicate(), "removed": []
	}, true)
	ok(shop.commit_repair())


func _two_day_shift() -> bool:
	open_both(false)
	ok(shop.take(2))
	rejected(shop.take.bind(1))
	shop.job(2).repair.merge({"stage": "inside", "turns": [0, 0, 0, 0], "removed": ["battery"]}, true)
	ok(shop.commit_repair())
	shop.data.layout.driver = 8
	shop.data.layout.tweezers = 6
	ok(shop.store_device())
	round_trip()
	ok(shop.take(1))
	check(shop.job(1).repair == NEW, "Loose parts leaked between tickets")
	pass_bench()
	rejected(shop.pay)
	ok(shop.store_device())
	ok(shop.tick(29.99))
	check(shop.data.pickups.is_empty(), "Early customer return")
	ok(shop.tick(0.01))
	check(shop.data.pickups == [{"id": 1, "name": "Maya"}], "Missing timed pickup")
	ok(shop.take(2))
	rejected(shop.pay)
	ok(shop.store_device())
	ok(shop.take(1))
	ok(shop.pay())
	check(shop.data.last.score == 100 and shop.data.cents == 5575, "Cozy first payout")
	rejected(shop.pay)
	rejected(shop.take.bind(1))
	ok(shop.buy(false))
	rejected(shop.buy.bind(true))
	check(shop.data.cents == 3075 and shop.data.ordered and not shop.data.powered, "Standard order")
	round_trip()
	ok(shop.sleep_night())
	check(shop.data.powered and not shop.data.ordered and shop.data.queue.is_empty(), "Morning delivery")
	check(shop.data.layout.driver == 8 and shop.data.layout.tweezers == 6, "Tool layout reset")
	ok(shop.take(2))
	check(shop.job(2).repair.removed == ["battery"], "Lost loose battery overnight")
	pass_bench()
	ok(shop.store_device())
	ok(shop.tick(10.0))
	ok(shop.take(2))
	ok(shop.pay())
	check(shop.data.cents == 7450 and shop.data.rep == 45, "Two-day closing totals")
	check(shop.data.last.day == 2 and shop.receipt(1).day == 1, "Original receipt changed")
	round_trip()
	rejected(shop.pay)
	print("Cozy / $12.00 → $55.75 → $30.75 → $74.50 / layout + parts restored")
	return true


func _reverse_order() -> bool:
	open_both(true)
	for i in [1, 2]:
		ok(shop.take(i))
		pass_bench(NO_LED)
		ok(shop.store_device())
		ok(shop.tick(2.0))
	ok(shop.tick(8.0))
	check(shop.data.pickups == [{"id": 2, "name": "Eli"}], "Front customer should be Eli")
	ok(shop.take(1))
	rejected(shop.pay)
	ok(shop.store_device())
	ok(shop.sleep_night())
	round_trip()
	check(shop.data.pickups.map(func(j): return j.id) == [2, 1], "Return order changed overnight")
	for i in [2, 1]:
		ok(shop.take(i))
		ok(shop.pay())
		check(shop.data.last.score == 99 and not shop.data.last.late, "Ready date changed")
		rejected(shop.pay)
	check(shop.data.cents == 9950 and shop.data.rep == 50, "Perfect payout after sleep")
	print("Tech / reversed pickup #002 → #001 / 99% both / $99.50 / 50 rep")
	return true


func _late_rework() -> bool:
	ok(shop.begin(true, LAYOUT, 2))
	ok(shop.accept(NEW))
	ok(shop.batch())
	ok(shop.take(1))
	pass_bench([], false)
	var provisional := shop.receipt(1)
	check(provisional.score == 76 and provisional.fee == 1750, "Missing routing and checks")
	check(provisional.care == 4 and provisional.verification == 2, "Score breakdown")
	ok(shop.tick(1499.9))
	check(not shop.closed() and shop.clock_text() == "4:59 PM", "Closed too soon")
	ok(shop.tick(0.1))
	check(shop.closed() and shop.clock_text() == "5:00 PM", "Incorrect 5 PM boundary")
	rejected(shop.accept.bind(NEW))
	pass_bench(NO_LED)
	ok(shop.store_device())
	ok(shop.tick(30.0))
	ok(shop.take(1))
	ok(shop.pay())
	var slip: Dictionary = shop.data.last
	check(slip.score == 99 and slip.tip == 875 and slip.total == 4375, "Late Perfect payout")
	check(slip.late and shop.data.rep == 45, "Missing late reputation penalty")
	ok(shop.buy(true))
	rejected(shop.buy.bind(true))
	check(shop.data.powered and not shop.data.ordered and shop.data.cents == 2575, "Rush total")
	ok(shop.sleep_night())
	check(shop.data.queue == ["Eli"] and shop.clock_text() == "9:00 AM", "Missing unissued walk-in")
	check(shop.data.powered and not shop.data.ordered and shop.data.cents == 2575, "Double delivery")
	round_trip()
	print("Tech / 76% → 99% / late Perfect $43.75, −5 rep / rush $25.75 remaining")
	return true


func _ready_reopen() -> bool:
	open_both(true)
	shop.data.delays = [10, 10]
	for i in [1, 2]:
		ok(shop.take(i))
		pass_bench()
		ok(shop.store_device())
	ok(shop.tick(10.0))
	check(shop.data.pickups.front().id == 1, "Arrival ties must use lower ticket number")
	ok(shop.take(1))
	shop.job(1).repair.merge({"stage": "loosen", "tested": false, "checks": [], "reopens": 1}, true)
	ok(shop.commit_repair())
	check(not shop.job(1).ready and shop.receipt(1).is_empty(), "Stale verification on rework")
	rejected(shop.pay)
	ok(shop.sleep_night())
	round_trip()
	pass_bench()
	rejected(shop.pay)
	ok(shop.store_device())
	check(shop.job(1).late and shop.data.pickups.size() == 2, "Rework claim or deadline error")
	ok(shop.take(1))
	ok(shop.pay())
	check(shop.data.rep == 45 and shop.data.pickups.front().id == 2, "Duplicate claim")
	return true


func _grades() -> bool:
	# These eight combinations exhaust this fault's reachable scores.
	open_both(false)
	ok(shop.take(1))
	for row in [
		[false, [], 76, "Disappointing", 1750],
		[false, ["led"], 77, "Disappointing", 1750],
		[false, NO_LED, 83, "Good", 3500],
		[false, ALL, 84, "Good", 3500],
		[true, ["left", "right", "dpad"], 92, "Good", 3500],
		[true, ["led"], 93, "Good", 3500],
		[true, NO_LED, 99, "Perfect", 4375],
		[true, ALL, 100, "Perfect", 4375]
	]:
		pass_bench(row[1], row[0])
		var slip := shop.receipt(1)
		check(slip.score == row[2], "Incorrect points")
		check(slip.grade == row[3], "Incorrect grade")
		check(slip.total == row[4], "Incorrect total")
		check(slip.connection + slip.reassembly + slip.care + slip.verification == slip.score,
			"Breakdown must match score")
	check(shop.data.cents == 1200, "Provisional receipt issued a payment")
	return true


func _bad_snapshots() -> bool:
	open_both(false)
	rejected(shop.take.bind(0))
	rejected(shop.take.bind(3))
	rejected(shop.tick.bind(-1.0))
	rejected(shop.tick.bind(NAN))
	ok(shop.take(1))
	pass_bench()
	ok(shop.store_device())
	ok(shop.tick(30.0))
	ok(shop.take(1))
	ok(shop.pay())
	round_trip()
	# Negative controls edit only the test save. Every failure must keep the
	# previously loaded run intact, including the already collected payment.
	for corrupt in [
		func(s): s.jobs[1].id = 1,
		func(s): s.cents += 4375,
		func(s): s.pickups.append({"id": 1, "name": "Maya"}),
		func(s): s.layout.driver = s.layout.pick,
		func(s): s.jobs[1].repair.turns.pop_back(),
		func(s): s.jobs[1].repair.removed = ["phantom"],
		func(s): s.jobs[1].repair.checks = ["left", "left"],
		func(s): s.jobs[0].repair.connected = false,
		func(s): s.jobs[0].slip.total = 0,
		func(s): s.jobs[1].name = 3,
		func(s): s.jobs[1].repair.stage = 8,
		func(s): s.version = "invalid",
		func(s): s.version = 0
	]:
		var damaged := shop.data.duplicate(true)
		corrupt.call(damaged)
		var file := FileAccess.open(shop.save_path, FileAccess.WRITE)
		file.store_var(damaged)
		file.close()
		rejected(shop.load_game)
	var truncated := FileAccess.open(shop.save_path, FileAccess.WRITE)
	truncated.store_32(1000)
	truncated.store_32(0)
	truncated.close()
	rejected(shop.load_game)
	print("Invalid IDs, payments, slots, parts, claims, receipts, versions and truncated saves rejected")
	return true
