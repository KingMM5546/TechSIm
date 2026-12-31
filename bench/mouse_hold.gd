extends RefCounted
## Use OS-relative motion when a physical button is down. A pen or keyboard
## pointer may send only absolute coordinates, so both event forms are valid.
var owner:Viewport
var anchor:=Vector2.ZERO
var travel:=Vector2.ZERO
var last:=Vector2.ZERO
var captured:=false
var saved_mode:=Input.MOUSE_MODE_VISIBLE

func begin(b,point:Vector2,mask:int):
	finish()
	owner=b.get_viewport()
	anchor=point
	last=point
	travel=Vector2.ZERO
	saved_mode=Input.mouse_mode
	if DisplayServer.has_feature(DisplayServer.FEATURE_MOUSE) and b.get_window().has_focus() and saved_mode!=Input.MOUSE_MODE_CAPTURED and (DisplayServer.mouse_get_button_state() & mask)!=0:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

func track(event:InputEventMouseMotion)->Vector2:
	var step:=event.relative
	if not captured and step==Vector2.ZERO: step=event.position-last
	last=event.position
	travel+=step
	return travel

func finish():
	if captured:
		Input.mouse_mode=saved_mode
		if is_instance_valid(owner) and owner.get_window().has_focus(): owner.warp_mouse(anchor)
	captured=false
	owner=null
