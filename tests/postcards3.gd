extends "res://tests/factory3.gd"
## A week of earned visits, a real pin and a staged walk up to the key rail.
const Post=preload("res://shop/letters.gd")
const Card=preload("res://garage/wall_card.gd")

func all_letters():
	var d:Dictionary=game.d.duplicate(true)
	d.skill.visits.clear()
	d.paid_through=0
	d.home.tier=0
	expect(Post.total(d)==2,"two introductory letters")
	expect(not Post.valid(d,{"who":"Kit","index":1}),"before renovation")
	expect(not Post.valid(d,{"who":"Rosa","index":1}),"before first payment")
	var text:={}
	for name in Catalog.NEIGHBORS:
		for i in 4:
			d.skill.visits[name]=i
			expect(Post.count(d,name)==i,"return count")
			expect(not Post.valid(d,{"who":name,"index":i}),"future card locked")
	for i in 4:
		d.paid_through=i*7
		d.home.tier=i
		expect(Post.count(d,"Kit")==i+1 and Post.count(d,"Rosa")==i+1,"shop and rent")
	expect(Post.total(d)==53,"all 53 cards represented")
	var book=game.letters
	for n in Post.LETTERS:
		for i in Post.LETTERS[n].size():
			var c:Array=Post.LETTERS[n][i]
			expect(Post.valid(d,{"who":n,"index":i}),"earned card")
			expect(not c[1] in text,"unique writing")
			text[c[1]]=true
			expect(ResourceLoader.exists("res://garage/portraits/"+str(n).to_lower()+".png"),"portrait")
			expect(ResourceLoader.exists("res://assets/plates/"+c[2]+".png"),"picture")
			var width:float=game.ui.display_font.get_string_size(c[0],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
			expect(width<=395.,"heading fits "+c[0])
			var body:float=book.pencil.get_multiline_string_size(c[1],HORIZONTAL_ALIGNMENT_LEFT,525.,18).y
			expect(body<=146.,"text fits "+c[0]+" "+str(body))
	expect(text.size()==53,"post complete")

func aim_at(eye:Vector3,to:Vector3):
	var room=game.garage
	room.body.position=eye-Vector3.UP*1.63
	room.body.rotation.y=atan2(eye.x-to.x,eye.z-to.z)
	room.camera.rotation.x=asin((to-eye).normalized().y)
	await frames(4)

func run():
	tech=true
	folder="res://build/three/letters/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	await button("Continue")
	all_letters()
	if errors:return
	var book=game.letters
	var d:Dictionary=game.d
	var before:int=d.cents
	await key(KEY_TAB)
	await snap("01_planner")
	await button("Letters")
	await snap("02_friends")
	await button("Rosa")
	expect(book.index==1,"rent paid")
	await snap("03_rosa")
	await button("Earlier card")
	expect(book.index==0,"earlier letter")
	await button("Later card")
	expect(book.index==1,"next letter")
	await button("Kit")
	expect(book.index==1,"renovation")
	await snap("04_kit")
	await button("Maya")
	await snap("05_maya")
	var expected:={"who":"Maya","index":book.index}
	await button("Pin card")
	await snap("06_pin")
	check_data()
	expect(game.garage.living.card.visible and d.skill.postcard==expected,"3D card matches selection")
	expect(not Post.valid(d,{"who":"Kit","index":3}),"later upgrade blocked")
	var bad:Dictionary=d.duplicate(true)
	bad.skill.postcard={"who":"Kit","index":3}
	expect(not Journal.valid(bad),"bad save rejected")
	var resume=Season.new()
	resume.save_path=SAVE
	good(resume.load_game())
	expect(resume.data.skill.postcard==expected,"selected letter retained")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await aim_at(Vector3(3.015,1.632,-1.44),Vector3(5.366,1.877,-1.13))
	await snap("07_wall")
	await aim_at(Vector3(4.227,1.632,-.914),Card.AT)
	await snap("08_keepsake")
	expect(game.garage.station()=="local:keepsake","pinned card target "+game.garage.station())
	await key(KEY_E)
	expect(game.mode=="letters" and book.who=="Maya","read wall letter")
	await button("Unpin")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and not game.garage.living.card.visible,"empty pin")
	await aim_at(Vector3(3.754,1.632,-1.966),Card.MAIL)
	await snap("09_latch")
	expect(game.garage.station()=="local:mail","mail target "+game.garage.station())
	await key(KEY_E)
	expect(game.mode=="letters","read mail")
	await key(KEY_ESCAPE)
	await aim_at(Vector3(3.754,1.632,-1.966),Vector3(5.394,2.076,-1.761))
	expect(game.garage.station()=="local:ledger","ledger target")
	expect(d.cents==before,"no payouts")
	check_data()
	await finish()
