## Housekeeping uses the walk controller and the shared garage overlays. Customer
## devices stay on their own carry path. House activities never grant XP or cash.
extends RefCounted
const Home=preload("res://garage/home.gd")
const Decor=preload("res://garage/decor.gd")
const MOVABLE:={"local:cart":"chest","flower:leaf":"plant","switch:lamp":"lamp"}
const Bindings=preload("res://ui/bindings.gd")
const Catalog=preload("res://shop/catalog.gd")
const BLENDS:=["House blend","Dark roast","Decaf"]
const NOTES:=[
	"Toasted pecans and a little cocoa. The one Bean wakes up for.",
	"Smoky and bittersweet. The kitchen smells like a diner.",
	"Soft caramel and a hint of orange. A good last cup."
]
const LABELS:={
	"salvage":"Box of old leads","mail":"Letters from home","keepsake":"Read pinned card","ledger":"Household ledger","sofa":"Bean’s spot","bean":"Pet Bean","cart":"Rolling cabinet","clock":"Check planner",
	"drawings":"Repair journal","toolkit":"Tools","meter":"Multimeter",
	"lens":"Loupe","solder":"Solder reel","supplies":"Parts bins","iron":"Soldering iron",
	"scope":"Microscope","stock":"Supplies","library":"Service library","register":"Accounts",
	"printer":"Receipt printer","pencil":"Write a note","bell":"Ring bell","orders":"Orders"
}
const FIELD:={
	"salvage":"The old box is full of intermittent leads. A bad lead can fool you into blaming the device. A known working cable is one way to check that first impression.",
	"meter":"A meter can answer very different questions. The mode you select matters just as much as where you place the probes.",
	"lens":"Try the loupe on a connector. A cracked latch, a crooked ribbon or a bent pin often makes more sense up close.",
	"solder":"Compare the joints in a row. An odd shape can point to trouble, but appearance alone doesn’t prove a fault.",
	"iron":"Some fixes need a different joint or a replacement part. First, find a reason to suspect that part.",
	"scope":"Use magnification to compare neighboring components. Pay attention to gaps, uneven pads and tiny marks at the connectors.",
	"toolkit":"Length and thread matter. Look for a matching screw when you rebuild, even if it came from a different hole.",
	"compact":"A family computer from the eighties. Everything went into this little case, even the display.",
	"pocket":"The old buttons still have a little spring to them. The graphite pads under a button complete the circuit when you press.",
	"circuit":"Copper tracks connect the parts on a circuit board. Little plated holes called vias let a track continue on another layer.",
	"fan":"Air has to get out as well as in. A fan can spin while dust blocks the path through a heat sink."
}

const Interface=preload("res://ui/interface.gd")
var g
var ui:Interface
var life
var props


func attach(game):
	g=game
	ui=g.ui
	life=g.garage.living
	props=life.props
	if not props.committed.is_connected(_settle): props.committed.connect(_settle)
	if not life.activity.beat.is_connected(_beat): life.activity.beat.connect(_beat)


func _settle(cue:String,message:String):
	if not g.d.has("home") or not is_same(g.d.home,props.home): return
	g.sync_world()
	g.persist()
	if g.mode=="walk":
		g.cues.play(cue)
		if message: ui.toast(message)


func _beat(cue:String):
	if g.mode=="walk": g.cues.play(cue)


func _warn(reason:String):
	ui.toast(reason,false)
	g.cues.play("error")


func input(event:InputEvent) -> bool:
	if not g.d.has("home"): return false
	if event is InputEventKey and event.pressed and not event.echo:
		var physical:int=event.physical_keycode if event.physical_keycode else event.keycode
		var key:=Bindings.logical(g.bindings,physical)
		if props.held:
			if key==KEY_ESCAPE:
				props.cancel()
				g.cues.play("cancel")
				ui.toast("Back in its old spot.")
				return true
			if key==KEY_E:
				_release()
				return true
		if life.busy() and key==KEY_E: return true
	if not event is InputEventMouseButton: return false
	if props.held:
		if not event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			_release()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			props.twist(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		return true
	if not event.pressed or life.busy(): return false
	if event.button_index==MOUSE_BUTTON_RIGHT:
		var place:String=life.aim()
		if MOVABLE.has(place):
			_furniture(MOVABLE[place])
			return true
		if not place.begins_with("thing:"): return false
		var id:=place.get_slice(":",1)
		var reason:String=props.take(id)
		if reason: _warn(reason)
		else:
			g.cues.play("pickup")
			ui.toast("Wheel to turn    ·    Release to place    ·    Esc to cancel")
		return true
	if event.button_index==MOUSE_BUTTON_LEFT:
		var place:String=life.aim()
		if place:
			g.interact(place)
			return true
	return false


func _release():
	var reason:String=props.release()
	if reason: _warn(reason)


func hint(here:String) -> String:
	if here in MOVABLE: return "Right click to rearrange"
	if here.begins_with("held:"): return "Wheel to turn    ·    Esc to cancel"
	if here.begins_with("thing:") and not g.d.get("carried",0): return "Hold right mouse to carry"
	if here.begins_with("flower:"):
		var id:=here.get_slice(":",1)
		if id in Home.PLANTS: return Home.PLANTS[id]
	return ""


func label(here:String,fallback:String) -> String:
	if here=="local:bean" and g.Firm.biscuit(g.d):return "Give Bean a biscuit"
	if here=="biscuits":
		if g.Firm.biscuit(g.d) or g.d.career.get("treat",{}).get("given",0)==g.d.day:return "Rosa’s dog biscuits"
		return "Take a biscuit for Bean"
	if not g.d.has("home"): return fallback
	var id:=here.get_slice(":",1)
	match here.get_slice(":",0):
		"local": return LABELS.get(id,fallback)
		"flower": return "Check plant" if g.d.home.watered.get(id,0)==g.d.day else "Water plant"
		"switch":
			var on:=Home.enabled(g.d.home,id)
			if id=="rug": return "Change rugs"
			if id=="frame": return "Straighten print" if on else "Tilt print"
			if id.begins_with("case"): return "Close display" if on else "Open display"
			if id.begins_with("record"): return "Close drawer" if on else "Open drawer"
			return Home.SWITCH.get(id,fallback)
		"thing":
			match id:
				"mug": return "Sip coffee" if g.d.home.coffee else "Empty mug"
				"guide": return "Shop handbook"
				"can": return "Watering round"
				_: return Home.THINGS.get(id,fallback)
		"held": return "Drop here" if props.legal else "Cancel move"
		"activity": return ""
	return fallback


func interact(place:String) -> bool:
	if not g.d.has("home"): return false
	if life.busy(): return true
	if props.held:
		_release()
		return true
	var id:=place.get_slice(":",1)
	match place.get_slice(":",0):
		"coffee": _coffee()
		"local": _local(id)
		"thing": _thing(id)
		"switch": _switch(id)
		"flower":
			if g.d.home.watered.get(id,0)==g.d.day: _rounds()
			else: _perform("water",id)
		_: return false
	return true


func _switch(id:String):
	var reason:String=props.passage(id)
	if reason:
		_warn(reason)
		return
	reason=Home.toggle(g.d.home,id)
	var cue:="toggle"
	var message:=""
	if id.begins_with("case") or id.begins_with("record"):
		var on:=Home.enabled(g.d.home,id)
		cue="slide" if on else "shut"
		if on: message="Hold right mouse to move an exhibit." if id.begins_with("case") else "My old tapes. Tune the stereo above to listen."
	elif id=="frame": cue="align"
	elif id=="rug": cue="furniture"
	elif id=="light": cue="wall_click" if Home.enabled(g.d.home,id) else "lamp_off"
	g.commit(reason,g.walk,message,cue)


func _perform(key:String,id:=""):
	if g.d.carried:
		_warn("Set the customer’s device on the shelf first.")
		return
	var state:Dictionary=g.d.home
	var reason:=""
	var message:=""
	var cue:="cup"
	match key:
		"water":
			reason=Home.water(state,id,g.d.day)
			cue="pickup"
			message=Home.PLANTS.get(id,"Plant")+" watered."
		"brew":
			reason=props.brew_guard()
			if not reason: reason=Home.brew(state)
			message=BLENDS[state.blend]+"    /    Three sips"
		"sip":
			if props.is_stacked("mug"):
				_warn("Move the item on top of your mug first.")
				return
			reason=Home.sip(state)
			message=["Last sip. Ready for a refill.","One sip left.","Two sips left."][state.coffee]
			cue="pickup" if life.moving else "sip"
		_: return
	g.commit(reason,func():
		g.walk()
		life.activity.start(key,id)
		g.sync_world(),message,cue)


func _local(id:String):
	match id:
		"bean":
			if g.d.carried:
				_warn("Leave the device on the shelf before petting Bean.")
				return
			if g.Firm.biscuit(g.d):g.house.treat()
			else:g.house.scratch()
		"bell": g.cues.play("bell")
		"register","ledger": g.desk.accounts()
		"mail","keepsake": g.letters.enter(id=="keepsake")
		"sofa": g.house.sofa()
		"pencil": g.notebook.open()
		"clock": g.desk.board()
		"drawings","library": g.desk.collection()
		"orders": g.parts.phone()
		"cart": _cart()
		"stock","supplies": _stock()
		"printer":
			if g.d.last:
				g.cues.play("slip")
				g.counter.slip(g.d.last,true,g.walk)
			else: ui.toast("The first receipt will print when a neighbor pays.")
		_: _guide(id)


func _thing(id:String):
	if not props.accessible(id):
		_warn("Open the display door first.")
		return
	match id:
		"mug":
			if g.d.home.coffee: _perform("sip")
			else: _mug()
		"tin0","tin1","tin2": _blend(int(id.right(1)))
		"cup","saucer": _coffee()
		"can": _rounds()
		"album","vinyl","tape": g.interact("radio")
		"guide": g.desk.controls()
		"parcel": _stock()
		_: _guide(id)


# Tabs indicate a choice with a baseline. Only an immediate action, such
# as brewing the selected blend, gets a solid mint button.
func _tab(row:Container,label:String,fn:Callable,selected:bool)->Button:
	var b:=ui.small_button(row,label,fn)
	b.custom_minimum_size.y=42.
	var bg:=ui.style(Color.TRANSPARENT,6)
	bg.content_margin_top=3.
	if selected:
		bg.border_width_bottom=2
		bg.border_color=ui.GREEN
		b.add_theme_color_override("font_color",ui.GREEN)
	b.add_theme_stylebox_override("normal",bg)
	return b


func _quiet_button(b:Button):
	b.add_theme_stylebox_override("normal",ui.style(Color.TRANSPARENT,7))
	b.add_theme_color_override("font_color",ui.SUB)


func _return():
	var b:=ui.slim(g.back_label(),g.navigate(g.walk))
	_quiet_button(b)


func _pair(caption:String,value:String,active:=true):
	var row:=ui.row()
	var left:=ui.label(row,caption,17,ui.INK if active else ui.SUB,ui.normal,HORIZONTAL_ALIGNMENT_LEFT)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ui.label(row,value,16,ui.GREEN if active else ui.SUB,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)


func _coffee(focus_blend:=false):
	if not focus_blend:g.cues.play("cup")
	var s:Dictionary=g.d.home
	g.page("Kitchen    /    Day %d"%g.d.day,"Coffee bar",-1,462)
	_pair("In your mug",["Empty","One sip left","Two sips left","Three sips left"][s.coffee])
	if s.coffee:ui.action("Take a sip",_perform.bind("sip"))
	ui.rule()
	ui.line("NEXT BREW",14,ui.GREEN,ui.tracked)
	var row:=ui.row()
	for i in 3:
		var b:=_tab(row,BLENDS[i],_blend.bind(i,true),s.blend==i)
		if i==s.blend and (focus_blend or not s.coffee):b.grab_focus()
	var note:=ui.line(NOTES[s.blend])
	note.custom_minimum_size.y=53
	if not s.coffee:ui.action("Brew   /   "+BLENDS[s.blend],_perform.bind("brew"))
	ui.rule()
	row=ui.row()
	ui.small_button(row,"Watering round",_rounds)
	ui.small_button(row,"Manage belongings",_cart)
	_return()


func _blend(index:int,ret:=false):
	if ret and g.d.home.blend==index:return
	g.d.home.blend=index
	g.commit("",_coffee.bind(true) if ret else g.walk,"" if ret else BLENDS[index]+" for the next pot.","slot")


func _mug():
	g.page("Kitchen    /    Empty mug","Time for a refill?",-1,429)
	ui.line("Use the machine by the stereo. Your mug will go under the spout.")
	ui.action("Find the coffee bar",g.desk.pin.bind("coffee"))
	ui.slim("Put the mug on the couch tray",_restore.bind("mug"))
	_return()


func _rounds():
	g.cues.play("notes")
	g.page("Day %d    /    Houseplants"%g.d.day,"Watering round",-1,442)
	var done:=0
	for id in Home.PLANTS:
		if g.d.home.watered.get(id,0)==g.d.day:done+=1
	_pair("Watered today","%d of %d"%[done,Home.PLANTS.size()])
	var meter:=ui.row()
	meter.add_theme_constant_override("separation",4)
	for i in Home.PLANTS.size():
		var segment:=ui.plate(meter,0,0,0,0,ui.GREEN if i<done else ui.EDGE,2)
		segment.custom_minimum_size.y=5.
		segment.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for id in Home.PLANTS:
		var fresh:bool=g.d.home.watered.get(id,0)==g.d.day
		_pair(Home.PLANTS[id],"Watered" if fresh else "Dry",fresh)
	ui.rule()
	if done==Home.PLANTS.size():
		ui.line("All seven have a new shoot. Come back tomorrow.")
	else:ui.line("Face a dry plant and press "+g.key(KEY_E)+" to pour. Look for a bright new shoot.")
	ui.slim("Put the can away",_restore.bind("can"))
	_return()


func _cart():
	g.cues.play("drawer2")
	g.page("Garage    /    Rolling cabinet","Belongings",-1,465)
	var n:int=g.d.home.places.size()
	_pair("Away from their usual spot",str(n))
	ui.action("Return individual items",_lost,n>0,n>0)
	ui.slim("Reset all loose items…",_confirm,false,n>0)
	ui.rule()
	ui.line("MOVING OBJECTS",14,ui.GREEN,ui.tracked)
	ui.line("Hold right mouse to lift an object. Turn it with the wheel. Release to place it or press Esc to cancel.")
	ui.action("Rearrange furniture",_furniture,n==0)
	var more:=ui.row()
	ui.small_button(more,"Review supplies",_stock)
	ui.small_button(more,"Watering round",_rounds)
	_return()


func _lost():
	g.page("Belongings    /    Return to shelf","Put it back",-1,451)
	g.back=_cart
	ui.line("Pick an item to return it to its usual spot.")
	var ids:=g.d.home.places.keys() as Array
	for i in range(0,ids.size(),2):
		var row=ui.row()
		for j in range(i,mini(i+2,ids.size())):
			var id:String=ids[j]
			ui.small_button(row,Home.THINGS[id],_restore.bind(id))
	ui.slim("Back",_cart)


func _confirm():
	g.page("Belongings    /    Reset","Tidy the room?",-1,446)
	ui.line("Return every loose item to its usual spot. Your furniture, upgrades and the contents of the mug stay as they are.")
	ui.action("Keep my layout",_cart)
	ui.slim("Return all loose items",_reset)
	g.back=_cart


func _restore(id:String):
	var reason:String=props.restore(id)
	g.commit(reason,g.walk,Home.THINGS[id]+" returned.","furniture_undo")


func _reset():
	props.reset()
	g.commit("",g.walk,"Loose items back in place.","furniture_undo")


func _guide(id:String):
	g.cues.play("guide_open")
	var heading:String=LABELS.get(id,Home.THINGS.get(id,"Tools"))
	var exhibit=preload("res://ui/exhibits.gd")
	var study:bool=id in exhibit.OPEN
	g.page("Display cabinet" if study else "Workshop    /    Field notes",heading,-1,448)
	ui.line(FIELD.get(id,""),18,ui.INK)
	if study:
		ui.action(exhibit.OPEN[id],func():exhibit.new().open(g,id,_guide.bind(id)))
		ui.line("Hold right mouse to lift this exhibit. Turn it with the wheel.",16)
		if g.d.home.places.has(id):ui.slim("Return to display",_restore.bind(id))
	else:
		ui.rule()
		if g.d.carried:ui.action("Use the workbench",g.open_bench)
		else:ui.action("Choose a job",g.counter.shelf)
	ui.slim("Repair journal",g.desk.collection)
	_return()


func _stock():
	g.cues.play("shelf")
	g.page("Workshop    /    Storage","Supplies",-1,442)
	for key in Catalog.ITEMS:
		if not g.d.stock.has(key):continue
		var count:int=g.d.stock[key]
		_pair(Catalog.TITLE[key],str(count) if count else "Out of stock",count>0)
		ui.line(Catalog.USE[key],16)
		ui.rule()
	ui.action("Call Kit",g.parts.phone)
	ui.slim("Manage belongings",_cart)
	_return()


func _furniture(item:="chest"):
	var layout:Dictionary=g.d.home.get("decor",Decor.fresh())
	g.cues.play("notes")
	g.page("Home    /    Floor plan","Rearrange",-1,454)
	var map:=Placement.new()
	map.attach(self,layout.places,item)
	var row:=ui.row()
	for id in ["chest","lamp","plant"]:
		var b:=_tab(row,{"chest":"Cabinet","lamp":"Lamp","plant":"Plant"}[id],_furniture.bind(id),id==item)
		if item==id:b.grab_focus()
	ui.line("Select a piece, then a free spot on the map or below. Stand clear of the new spot.",17)
	ui.rule()
	ui.line("CURRENT LOCATIONS",14,ui.GREEN,ui.tracked)
	for id in ["chest","lamp","plant"]:
		_pair(Decor.ITEMS[id],Decor.NAMES[layout.places[id]],id==item)
	ui.rule()
	ui.line("FREE SPOTS",14,ui.GREEN,ui.tracked)
	for slot in ["leaf","radio","window","vinyl","lounge"]:
		if slot in layout.places.values():continue
		var b:=ui.slim("Move to   /   "+Decor.NAMES[slot],_relocate.bind(item,slot))
		b.mouse_entered.connect(map.mark.bind(slot))
		b.focus_entered.connect(map.mark.bind(slot))
		b.mouse_exited.connect(map.mark.bind(""))
		b.focus_exited.connect(map.mark.bind(""))
	ui.slim("Undo last move",_relocate.bind("",""),false,not layout.prior.is_empty())
	_return()


func _relocate(item:String,slot:String):
	var layout:Dictionary=g.d.home.get("decor",Decor.fresh()).duplicate(true)
	var old:Dictionary=layout.places
	var at:Vector3=g.garage.body.position
	var here:=Vector2(at.x,at.z)
	var reason:=Decor.move_item(layout,item,slot,here) if item else Decor.undo(layout,here)
	if not reason: reason=props.can_move(old,layout.places)
	if reason:
		_warn(reason)
		return
	g.d.home.decor=layout
	g.commit("",g.walk,"New spot    /    "+str(Decor.NAMES[slot]) if item else "Back where it was.",
			"furniture" if item else "furniture_undo")


# The planner already draws the workbench, door and sofa at room scale.
# Put the movable pieces in that same coordinate system. Both control
# paths go through _relocate and its occupancy / player checks.
class Placement extends "res://ui/floor_plan.gd":
	var home
	var selection:=""
	var pieces:Dictionary={}

	func attach(parent,layout:Dictionary,item:String):
		home=parent
		ui=parent.ui
		g=parent.g
		pieces=layout
		selection=item
		name="PlaceFurniture"
		ui.modal.add_child(self)
		ui.rect(self,548,103,640,514)
		for slot in ["leaf","radio","window","vinyl","lounge"]:
			pins[slot]=ORIGIN+Decor.PADS[slot]*SCALE
		mouse_filter=MOUSE_FILTER_STOP
		mouse_exited.connect(func():mark(""))
		set_process(false)

	func mark(slot:String):
		if hot==slot:return
		hot=slot
		queue_redraw()

	func target(at:Vector2)->String:
		for slot in pins:
			if at.distance_to(pins[slot])<=26.:return slot
		return ""

	func _notification(what):
		if what==NOTIFICATION_APPLICATION_FOCUS_OUT:held=""

	func _gui_input(event):
		if not g.active_window or g.mode!="panel":return
		if event is InputEventMouseMotion:
			mark(target(event.position))
			# A list focus change only highlights a pad. Changing the map cursor
			# from a sibling button's hover callback can redirect its click.
			mouse_default_cursor_shape=CURSOR_POINTING_HAND if hot else CURSOR_ARROW
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			var slot:=target(event.position)
			if event.pressed:held=slot
			else:
				var down:=held
				held=""
				if down and down==slot:
					accept_event()
					var occupant=pieces.find_key(slot)
					if occupant==null:home._relocate(selection,slot)
					elif occupant!=selection:home._furniture(occupant)

	func _draw():
		if not home:return
		draw_style_box(ui.style(ui.SURFACE,15),Rect2(Vector2.ZERO,size))
		surface()
		draw_string(ui.tracked,Vector2(30,37),"FLOOR PLAN",HORIZONTAL_ALIGNMENT_LEFT,-1,14,ui.GREEN)
		draw_string(ui.medium,Vector2(190,37),"Moving the "+str(Decor.ITEMS[selection]).to_lower(),HORIZONTAL_ALIGNMENT_RIGHT,417,17,ui.INK)
		for slot in pins:
			var p:Vector2=pins[slot]
			var item=pieces.find_key(slot)
			var active:bool=item==selection
			var col:Color=ui.GREEN if active or hot==slot or item==null else ui.SUB
			draw_circle(p,22.,Color("000f0ef0"),true,-1.,true)
			draw_circle(p,20.,ui.GREEN if active else ui.DEEP,true,-1.,true)
			draw_circle(p,20.,col,false,1.8,true)
			if hot==slot:draw_circle(p,25.,ui.INK,false,2.,true)
			var ink:Color=ui.ON_ACCENT if active else col
			match item:
				"chest":
					for i in [-1,0,1]:shape(Rect2(p+Vector2(-11.,i*7.-2.5),Vector2(22,5)),ink,1)
				"plant":
					draw_line(p+Vector2(0,7),p+Vector2(0,-8),ink,2.,true)
					for leaf in [Vector2(-10,-7),Vector2(10,-10),Vector2(1,-13)]:
						var v:Vector2=leaf.orthogonal().normalized()*3.
						draw_colored_polygon(PackedVector2Array([p,p+leaf*.5+v,p+leaf,p+leaf*.5-v]),ink)
					shape(Rect2(p+Vector2(-7,4),Vector2(14,8)),ink,2)
				"lamp":
					draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-12),p+Vector2(6,-12),p+Vector2(11,-1),p+Vector2(-11,-1)]),ink)
					draw_line(p,p+Vector2(0,10),ink,2.4,true)
					draw_line(p+Vector2(-7,10),p+Vector2(7,10),ink,2.4,true)
				_:
					draw_line(p+Vector2(-9,0),p+Vector2(9,0),ink,2.5,true)
					draw_line(p+Vector2(0,-9),p+Vector2(0,9),ink,2.5,true)
		var note:="Choose a + to move the selected piece."
		if hot:
			var here=pieces.find_key(hot)
			note=("Free" if here==null else str(Decor.ITEMS[here]))+"    ·    "+str(Decor.NAMES[hot])
		draw_string(ui.medium,Vector2(20,481),note,HORIZONTAL_ALIGNMENT_CENTER,600,18,ui.INK)
