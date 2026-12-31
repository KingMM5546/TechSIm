extends "res://tests/reflow_input.gd"
## All heat states, failure, verification, restart, and keyboard access,
## keeping current renders separate from earlier playtest reference frames.
func run():
	output="res://build/four/advanced/solder"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	await super()

