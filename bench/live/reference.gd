extends Node
## A camera's known-good image belongs to the active bench. A player can
## leave before it finishes loading. This small job owns only the resource
## request, so it may finish without holding the old UI, ticket or 3D scene.
const SOURCE:="res://assets/plates/garage/0.png"
var picture:Texture2D
var pending:=false
var released:=false

func start(tree:SceneTree):
	process_mode=Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(self)
	pending=ResourceLoader.exists(SOURCE,"Texture2D") and ResourceLoader.load_threaded_request(SOURCE,"Texture2D")==OK
	set_process(pending)

func _process(_delta:float):
	if not pending:return
	if ResourceLoader.load_threaded_get_status(SOURCE)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	_collect()
	set_process(false)
	if released:queue_free()

func _collect():
	# Every successful request gets exactly one matching get, even when
	# two consecutive camera tickets briefly overlap during a scene change.
	if not pending:return
	pending=false
	var image:=ResourceLoader.load_threaded_get(SOURCE) as Texture2D
	if not released:picture=image

func release():
	released=true
	picture=null
	if not pending and not is_queued_for_deletion():queue_free()

func _exit_tree():
	# During ordinary play the job remains under the root until collected.
	# A complete application exit may arrive earlier. Drain once at shutdown.
	released=true
	picture=null
	_collect()
