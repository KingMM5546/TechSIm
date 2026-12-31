extends "res://tests/house.gd"
## Exercise the unchanged pre-workshop suite in an isolated location.
func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	var dir:="res://build/four/economy/archive-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))!=OK:quit(3);return
	path=dir+"career.save"
	shop.save_path=path
	run.call_deferred()
