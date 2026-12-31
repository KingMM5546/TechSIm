extends "res://tests/build2.gd"
## Audio smoke tests through real buttons, plus every speech clip and bus.
func run():
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	var c=game.cues
	expect(game.shop.save_path==SAVE,"isolated fixture")
	var count_wav:=0
	for pool in c.voices.values():
		for v in pool:
			expect(v.stream and v.stream.get_length()>0.,"action WAV loaded")
			count_wav+=1
	var material:={}
	for id in New.SFX:
		for step in New.SFX[id]:
			var k:String="device_"+id+"_"+step
			expect(c.voices.has(k),"contact registered "+k)
			var digest:int=hash(c.voices[k][0].stream.data)
			expect(not material.has(digest),"distinct hardware cue "+k)
			material[digest]=true
	expect(material.size()==108,"all material contacts")
	for channel in c.GROUPS:
		var idx:=AudioServer.get_bus_index(channel)
		expect(idx>0 and AudioServer.get_bus_send(idx)=="Workshop","mixer "+channel)
	for title in c.TITLES:
		expect(c.song()==title and c.decks[c.deck].stream.get_length()>30.,"lo-fi "+title)
		c.next_song()
		await frames()
	expect(c.song()=="Sunpatch","playlist cycles")
	var people:=Catalog.NEIGHBORS+["Kit","Rosa"]
	var clips:={}
	for name_id in people:
		for index in 3:
			var path:String=game.Lines.path(name_id,index)
			var length:float=c.speak(name_id,index)
			expect(length>.28 and length<7.,"length "+path)
			expect(c.current_line==path and c.speaker.bus=="Voices","routing "+path)
			expect(c.speak(name_id,index)==0.,"no restart "+path)
			var wave:AudioStreamWAV=c.speaker.stream
			var checksum:int=hash(wave.data)
			expect(not clips.has(checksum),"unique recording "+name_id)
			clips[checksum]=true
			expect(game.Lines.line(name_id,index)!="","caption "+path)
	expect(clips.size()==51,"all speech")
	c._process(.14)
	expect(c.duck>0.,"music ducks under speech")
	c.speaker.stop()
	c._process(1.)
	expect(is_zero_approx(c.duck),"music returns to full gain")
	var memory=ConfigFile.new()
	c.adjust("Voices",0)
	c.save_levels(memory)
	c.adjust("Voices",80)
	c.configure(memory)
	expect(c.speak("Kit",0)==0. and not c.speaker.playing,"saved silent voice channel")
	c.adjust("Voices",85)
	c.played.clear()
	c.adjust("Interface",0)
	c.play("supply")
	c.play("pick")
	expect(c.played=={"pick":1},"interface alone muted")
	c.played.clear()
	c.adjust("Interface",80)
	c.adjust("Tools",0)
	c.play("pick")
	c.play("supply")
	expect(c.played=={"supply":1},"tools alone muted")
	c.played.clear()
	c.adjust("Tools",85)
	c.muted=true
	c.play("paid")
	c.speak("Rosa",2)
	expect(c.played.is_empty(),"mute covers voices")
	c.muted=false
	game.start(false)
	await frames()
	await key(KEY_ESCAPE)
	await interact("phone")
	c.played.clear()
	await button("T22 display flex")
	expect(c.played=={"review":1},"review only")
	await button("Add to cart")
	await button("Review cart")
	c.played.clear()
	await button("Buy for")
	var purchase:={"supply":1}
	purchase[game.Lines.path("Kit",6)]=1
	expect(c.played==purchase,"one purchase cue with Kit confirming")
	expect(game.d.cents==400 and game.d.stock.ribbon==0,"charge with no silent delivery")
	game.parts.buy()
	expect(game.d.cents==400 and c.played==purchase,"no repeat purchase")
	c.played.clear()
	game.ring()
	game.ring()
	expect(c.played=={"bell":1} and c.voices.bell[0].pitch_scale==1.,"one clean ding for simultaneous arrivals")
	expect(c.voices.bell[0].stream.resource_path=="res://assets/audio/arrival.wav","Chrome source")
	print("Audio ",count_wav," effects, ",clips.size()," speech clips and ",c.TRACKS.size()," tracks")
	await finish()
