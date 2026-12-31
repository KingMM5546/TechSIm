extends SceneTree
## Check the real Windows FileAccess semantics in the installed engine.
func _initialize():
	var test_root:=ProjectSettings.globalize_path("res://build/four/editor-test-profile").simplify_path().to_lower()
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture") or OS.get_environment("APPDATA").simplify_path().to_lower()!=test_root:
		quit(2)
		return
	var path:="user://session_probe_%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var file:=FileAccess.open(path,FileAccess.WRITE_READ)
	if file==null:
		quit(3)
		return
	var second:=FileAccess.open(path,FileAccess.READ_WRITE)
	print("second read-write ",second!=null)
	second=null
	second=FileAccess.open(path,FileAccess.WRITE_READ)
	print("second write-read ",second!=null)
	second=null
	var remove:=DirAccess.remove_absolute(path)
	file.close()
	var cleanup:=DirAccess.remove_absolute(path) if remove!=OK else FAILED
	print("remove held ",error_string(remove)," after close ",error_string(cleanup))
	if remove==OK or cleanup!=OK:
		print("FAIL Windows must protect the held marker and release it on close")
		quit(1)
		return
	print("PASS Windows handle protects an open file")
	quit()
