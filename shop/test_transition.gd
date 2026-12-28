extends SceneTree
## Godot --headless --script shop/test_transition.gd
## Run the real bench command graph with both drivers in both handling modes.
## Validate the ledger and reload its isolated save after every command.
## This exercises game rules and persistence, not mouse picking or rendering.

const Shop := preload("res://shop/shop.gd")
const Repair := preload("res://bench/repair.gd")
var shop := Shop.new()
var actions := 0
var errors := 0


func _initialize() -> void:
	shop.save_path = "user://transition-test-%d.save" % OS.get_process_id()
	for tech in [false, true]:
		if not route(tech):
			fail("The shift did not finish with $74.50.")
	if FileAccess.file_exists(shop.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shop.save_path))
	if actions != 126:
		fail("Expected 126 action checkpoints.")
	print("Repair → shop → reload: ", actions, " checkpoints, ", errors, " failures")
	quit(1 if errors else 0)


func fail(message: String) -> void:
	push_error(message)
	errors += 1


func ok(reason: String) -> void:
	if not reason.is_empty():
		fail(reason)


func act(id: String, tool := "hand", end := "", rise := 0.0, selected := -1, reject := false) -> void:
	var repair: Dictionary = shop.job(shop.data.carried).repair
	var before := repair.duplicate(true)
	var result := Repair.apply(repair, id, tool, shop.data.tech, shop.data.powered, end, rise, selected)
	if reject == result[0] or (reject and before != repair):
		fail("Unexpected action %s %s" % [id, result])
	ok(shop.commit_repair())
	if not Repair.valid(repair, shop.data.layout):
		fail("Invalid bench record for " + id)
	var state := shop.data.duplicate(true)
	ok(shop.save_game())
	ok(shop.load_game())
	if shop.data != state:
		fail("Lost state on reload after " + id)
	actions += 1


func screws(loosen: bool) -> void:
	var count := 0
	var target := 0 if loosen else 2
	for i in 4:
		# The command decides how far a turn moves. Count until the screw
		# reaches its target, with a bound to catch blocked progression.
		for attempt in 3:
			if shop.job(shop.data.carried).repair.turns[i] == target:
				break
			if loosen:
				act("screw%d" % i, "driver", "", 35.0)
			else:
				act("screw%d" % i, "driver", "", 0.0, i)
			count += 1
		if shop.job(shop.data.carried).repair.turns[i] != target:
			fail("Screw %d is stuck." % i)
	if count != (4 if shop.data.powered else 8):
		fail("Unexpected driver action count.")
	print("Tech " if shop.data.tech else "Cozy ", "loosen " if loosen else "tighten ", count)


func route(tech: bool) -> bool:
	ok(shop.begin(tech, Repair.layout()))
	ok(shop.accept(Repair.fresh()))
	ok(shop.accept(Repair.fresh()))
	ok(shop.batch())
	for i in [1, 2]:
		ok(shop.take(i))
		act("power")
		if tech:
			act("screw1", "driver", "", 23.0, -1, true)
		screws(true)
		act("rear", "pick")
		for part in ["battery", "motor_l", "motor_r", "board", "board", "motor_r", "motor_l", "battery"]:
			act(part)
		act("plug", "tweezers", "socket")
		act("lead", "pick")
		act("cover")
		screws(false)
		act("power")
		for control in Repair.CHECKS:
			act(control)
		ok(shop.store_device())
		ok(shop.tick(30.0))
		ok(shop.take(i))
		ok(shop.pay())
		if shop.data.last.score != 100:
			fail("The full test procedure missed a verification step.")
		if i == 1:
			ok(shop.buy(false))
			ok(shop.sleep_night())
	return shop.data.cents == 7450
