extends Node
## Two decks share an uninterrupted playlist. All sound stays on game buses,
## with independent volume memory, short mix transitions and a final limiter.
const DIRECTORY := "res://assets/audio/"
const TRACKS := ["sunpatch","benchlight","porchlight","radio/00","radio/01","radio/02","radio/03","radio/04","radio/05","radio/06","radio/07","radio/08","radio/09","radio/10","radio/11","radio/12","radio/13","radio/14","radio/15","radio/16","radio/17","radio/18","radio/19","radio/20","radio/21"]
const TITLES := ["Sunpatch","Benchlight","Porchlight","Brass Contacts","Tin Roof Rain","Quiet Current","The Last Bus","Clover in the Drive","Bean Dreams","Corner Light","Faded Receipts","Sunflower Tape","Solder Smoke","Northbound","One More Box","Glass Counter","Pearl Street","Afternoon Shift","Pocket Change","Back Porch Swing","Fence Post Blues","Through the Pines","Sunday Flour","County Line","Closing Time"]
const GENRES := ["Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Lo-fi","Hip-hop","Hip-hop","Hip-hop","Hip-hop","Hip-hop","Hip-hop","Hip-hop","Country","Country","Country","Country","Country","Country"]
const CHANNELS := ["All","Lo-fi","Hip-hop","Country"]
const GROUPS := ["Music","Tools","Street","Interface","Voices"]
const Lines = preload("res://audio/dialogue.gd")
const Contact=preload("res://audio/contacts.gd")
const CONTROLS:=["cart_add","cart_remove","pass_job","review_many","quick_wait"]
const Actions = preload("res://audio/actions.gd")
const Extension=preload("res://audio/extension.gd")
const VARIANTS := {"step":8}
const LEVELS := {"step":-13.7,"slide":-9.8,"shut":-10.5,"connect":-6.0,"remove":-7.6,
    "release":-6.3,"close_case":-6.5,"toggle":-9.5,"bell":-12.5,"pickup":-10.0,
    "tray":-9.8,"laydown":-9.8,"align":-6.2}
const HOME := {"watering":-9.,"espresso":-11.5,"door_open":-11.8, "door_close":-11.2, "sip":-16.4, "rise":-14.3,
	"parcel":-9.8, "rent":-10., "swap":-10.5, "notes":-13., "knock":-13.}
const DRAWERS := ["slide","shut","drawer2","close2","dock_out","dock_in"]
const LAYERS := {"title":Vector2(-3.2,-15.2),"walk":Vector2(-5.6,-11.2),"bench":Vector2(-8.3,-18.1),
	"scope":Vector2(-11.2,-21.5),"pause":Vector2(-6.0,-15.8)}
var levels:={"Music":80,"Tools":85,"Street":75,"Interface":80,"Voices":85}
var speaker:AudioStreamPlayer
var narration:AudioStreamPlayer
var instruction:=""
var guide_level:=85
var voice_fade:=false
var duck:=0.
var current_line:=""
var voices:={}
var last_version:={}
var decks:Array[AudioStreamPlayer]=[]
var ambiance:AudioStreamPlayer
var deck:=0
var track:=0
var channel:=0
var repeating:=false
var paused:=false
var retune:=false
var retiring_gain:=0.

var elapsed:=0.0
var scene:="title"
var balance:Vector2=LAYERS.title
var pause_focus:=false
var focus_gain:=0.
var enabled:=false
var muted:=false:
	set(value):
		muted=value
		_apply_volume()
var fx_time:=0.
var rng:=RandomNumberGenerator.new()
var played:Dictionary={}
var voice_pool:=0
var bus_names:=[]
var mix_elapsed:=0.

# This index is shared with the opening scene. Decode streams before
# creating audio players rather than blocking the first interactive frame.
static func effects()->Dictionary:
	var library:=LEVELS.merged(Actions.UI).merged(Actions.BENCH).merged(Extension.UI).merged(Extension.TOOLS).merged(HOME).merged(Contact.LEVELS)
	var bank:={}
	for key in library:
		var paths:=PackedStringArray()
		for i in VARIANTS.get(key,1):
			var stem:String=key+str(i) if VARIANTS.has(key) else key
			var folder:="actions/" if not LEVELS.has(key) else ""
			if key=="bell":stem="arrival"
			if HOME.has(key):folder="home/"
			if Contact.LEVELS.has(key):folder="contact/"
			if Extension.UI.has(key) or Extension.TOOLS.has(key):folder="extension/"
			paths.append(DIRECTORY+folder+stem+".wav")
		var menu:bool=Actions.UI.has(key) or Extension.UI.has(key) or key in CONTROLS or key in ["bell","rent","notes"]
		bank[key]={"files":paths,"bus":"Interface" if menu else "Tools","db":library[key]}
	return bank

func _ready():
	rng.randomize()
	for name_id in ["Workshop"]+GROUPS:
		if AudioServer.get_bus_index(name_id)<0:
			AudioServer.add_bus()
			var index:=AudioServer.bus_count-1
			AudioServer.set_bus_name(index,name_id)
			if name_id!="Workshop":
				AudioServer.set_bus_send(index,"Workshop")
			else:
				var limiter=AudioEffectHardLimiter.new()
				limiter.ceiling_db=-1.7
				limiter.release=.12
				AudioServer.add_bus_effect(index,limiter)
			bus_names.append(name_id)
	var bank:=effects()
	for key in bank:
		var pool:=[]
		for path in bank[key].files:
			var v:=voice(bank[key].bus)
			v.stream=load(path) as AudioStream
			v.volume_db=bank[key].db
			v.max_polyphony=2
			pool.append(v)
			voice_pool+=1
		voices[key]=pool
	speaker=voice("Voices")
	narration=voice("Workshop")
	speaker.volume_db=-3.0
	for i in 2: decks.append(voice("Music"))
	ambiance=voice("Street")
	var room:=load(DIRECTORY+"workshop.ogg") as AudioStreamOggVorbis
	room.loop=true
	ambiance.stream=room
	ambiance.volume_db=-70
	enabled=true
	_apply_volume()
	ambiance.play()
	_cue_track()
	set_process(true)

func voice(channel:String)->AudioStreamPlayer:
	var v:=AudioStreamPlayer.new()
	add_child(v)
	v.bus=channel
	return v

func shutdown():
	enabled=false
	set_process(false)
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream=null

func _exit_tree():
	shutdown()
	# Local nodes are re-created in tests and when returning to the title.
	for name_id in bus_names:
		var index:=AudioServer.get_bus_index(name_id)
		if index>0: AudioServer.remove_bus(index)

func configure(settings:ConfigFile):
	guide_level=clampi(int(settings.get_value("mix","Guidance",85)),0,100)
	for k in GROUPS:
		levels[k]=clampi(int(settings.get_value("mix",k,levels[k])),0,100)
	channel=clampi(int(settings.get_value("radio","channel",0)),0,CHANNELS.size()-1)
	repeating=bool(settings.get_value("radio","repeat",false))
	var saved:=clampi(int(settings.get_value("radio","track",0)),0,TRACKS.size()-1)
	if saved!=track and enabled:
		decks[deck].stop()
		track=saved
		_cue_track()
	if bool(settings.get_value("radio","paused",false))!=paused: pause_song()
	muted=settings.get_value("play","muted",false)
	_apply_volume()

func save_levels(settings:ConfigFile):
	settings.set_value("mix","Guidance",guide_level)
	for k in GROUPS: settings.set_value("mix",k,levels[k])
	settings.set_value("play","muted",muted)
	settings.set_value("radio","channel",channel)
	settings.set_value("radio","track",track)
	settings.set_value("radio","repeat",repeating)
	settings.set_value("radio","paused",paused)

func adjust(channel:String,value:int):
	if channel=="Guidance":
		guide_level=clampi(value,0,100)
		if narration and narration.playing:
			if guide_level==0:stop_narration(true)
			else:narration.volume_db=_guide_gain()
		return
	if channel not in GROUPS: return
	levels[channel]=clampi(value,0,100)
	_apply_volume()

func _apply_volume():
	if not enabled: return
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Workshop"),muted)
	for k in GROUPS:
		var index:=AudioServer.get_bus_index(k)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,levels[k]*.01)))
		AudioServer.set_bus_mute(index,levels[k]==0)

func sleeve()->String:
	return GENRES[track].to_lower().replace("-","")

func song()->String:
	return TITLES[track]

func playlist(station:int)->Array:
	var result:=[]
	if station<0 or station>=CHANNELS.size(): return result
	for i in TRACKS.size():
		if not station or CHANNELS[station]==GENRES[i]: result.append(i)
	return result

func running()->bool:
	return not paused and not muted and levels.Music>0

func pause_song():
	paused=not paused
	for v in decks: v.stream_paused=paused

func tune(index:int,station:int,automatic:=false):
	if not enabled or not index in playlist(station): return
	channel=station
	if paused: pause_song()
	retiring_gain=decks[deck].volume_db
	deck=1-deck
	track=index
	retune=not automatic
	_cue_track()

func next_song(direction:=1,automatic:=false):
	var queue:=playlist(channel)
	var index:=queue.find(track)
	if not repeating or not automatic:
		index=posmod(index+direction,queue.size()) if index>=0 else 0
	tune(queue[index],channel,automatic)

func _cue_track():
	var v:=decks[deck]
	v.stop()
	v.stream=load(DIRECTORY+TRACKS[track]+".ogg")
	v.volume_db=-70
	v.play()
	elapsed=0

func _process(delta):
	if not enabled: return
	var v:=decks[deck]
	if not paused and (not v.playing or v.get_playback_position()>=v.stream.get_length()-2.85):
		next_song(1,true)
		v=decks[deck]
	var retiring:=decks[1-deck]
	elapsed+=0. if paused else delta
	mix_elapsed+=delta
	fx_time=maxf(0,fx_time-delta)
	balance=balance.lerp(LAYERS.get(scene,LAYERS.walk),1.-exp(-2.75*delta))
	focus_gain=move_toward(focus_gain,-18. if pause_focus else 0.,delta*36.)
	if voice_fade and narration.playing:
		narration.volume_db=move_toward(narration.volume_db,-65.,delta*440.)
		if narration.volume_db<=-64.:stop_narration(true)
	var dialogue:bool=((speaker.playing and levels.Voices>0) or (narration.playing and guide_level>0)) and not muted
	duck=move_toward(duck,4.4 if dialogue else 0.,delta*(29. if dialogue else 6.))
	var gain:=balance.x+focus_gain-duck-1.75*clampf(fx_time/.38,0.,1.)
	var w:=minf(1.,elapsed/(.34 if retune else (2.35 if retiring.playing else 1.36)))
	v.volume_db=gain+linear_to_db(maxf(.0005,sin(w*PI*.5)))
	if retiring.playing:
		if w>=1.0: retiring.stop()
		else: retiring.volume_db=minf(retiring_gain,gain)+linear_to_db(maxf(.0005,cos(w*PI*.5)))
	ambiance.volume_db=balance.y+focus_gain+linear_to_db(clampf(mix_elapsed/1.4,.0005,1.))

# One person has the floor at a time. Reading a ticket never triggers speech.
func _guide_gain()->float:
	return -1.8+linear_to_db(maxf(.0001,guide_level*.01))

func stop_narration(now:=false):
	if not narration or not narration.playing:return
	if now:
		narration.stop()
		voice_fade=false
	else:voice_fade=true

func narrate(id:String,from_seconds:=0.)->bool:
	if not enabled or muted or pause_focus or (speaker.playing and levels.Voices>0) or guide_level<=0:return false
	if not preload("res://audio/player_lines.gd").LINES.has(id):return false
	var path:=DIRECTORY+"coach/"+id+".ogg"
	var take:=load(path) as AudioStreamOggVorbis
	if not take:return false
	narration.stop()
	instruction=id
	voice_fade=false
	narration.stream=take
	narration.volume_db=_guide_gain()
	narration.play(from_seconds)
	played[path]=int(played.get(path,0))+1
	return true

func speak(who:String,slot:int) -> float:
	if not enabled or muted or levels.Voices==0 or Lines.line(who,slot).is_empty(): return 0.
	var path:=Lines.path(who,slot)
	if speaker.playing and current_line==path: return 0.
	var take:=load(path) as AudioStream
	if not take: return 0.
	stop_narration(true)
	speaker.stop()
	current_line=path
	speaker.stream=take
	speaker.play()
	played[path]=int(played.get(path,0))+1
	return take.get_length()

func play(cue:String):
	if not enabled or muted: return
	if not voices.has(cue):
		push_error("Unknown workshop sound "+cue)
		return
	var pool:Array=voices[cue]
	var pick:=rng.randi_range(0,pool.size()-1)
	if pool.size()>1 and last_version.get(cue,-1)==pick: pick=(pick+1)%pool.size()
	last_version[cue]=pick
	var v:AudioStreamPlayer=pool[pick]
	if levels[v.bus]==0: return
	if cue in DRAWERS:
		for key in DRAWERS: voices[key][0].stop()
	v.pitch_scale=1.0 if cue=="bell" else rng.randf_range(.976,1.024)
	v.play()
	played[cue]=int(played.get(cue,0))+1
	if cue not in ["step","volume","orbit_move","lab_pick","zoom","focus","slot","unslot"] and not cue.begins_with("sample_"):
		fx_time=.38
