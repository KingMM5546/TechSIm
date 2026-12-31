extends RefCounted
## Route normal input through the viewport, including the app's HUD handling.
## The caller parks the four screws and equips the pick first.
static func button(b,p:Vector2,down:bool,index:=MOUSE_BUTTON_LEFT):
	var e:=InputEventMouseButton.new()
	e.button_index=index
	e.position=p
	e.global_position=p
	e.pressed=down
	b.get_viewport().push_input(e,true)

static func motion(b,p:Vector2,last:Vector2,mask:=MOUSE_BUTTON_MASK_LEFT):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.relative=p-last
	e.button_mask=mask
	b.get_viewport().push_input(e,true)

static func trace(b,reverse:=false,steps:=144) -> bool:
	if not b.seam_ready() or b.seam_active(): return false
	var route:PackedVector2Array=b.seam_path(reverse,steps)
	if route.is_empty(): return false
	button(b,route[0],true)
	var last:=route[0]
	for i in range(1,route.size()):
		motion(b,route[i],last)
		last=route[i]
		if b.r.stage=="inside": break
	button(b,last,false)
	return b.r.stage=="inside" and not b.seam_active()
