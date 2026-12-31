extends RefCounted
## Pine Street's correspondence follows the existing verified returns,
## renovations and rent ledger. Reading or pinning a note never grants money.
const Catalog=preload("res://shop/catalog.gd")
const FROM_HOME=["Rosa","Kit"]
const LETTERS={
	"Rosa":[
		["The spare key","The painted key is for the garage. I put your mail under the picture so Bean can’t get it. Sunday, bring $165 for the house and $15 for power. I’ll come to you.","dusk"],
		["The porch light","I could see your work light from the corner when I went home. First week paid. You can stop counting the till for tonight. I mean it.","key"],
		["That green wall","Found a receipt for the green paint under the stairs. The man who picked it out used to fix clocks in that room. Thought you’d like to know.","garage/1"],
		["Leave a light on","I walked past the garage the other night. For a second it sounded like all those little clocks were ticking again. You’ve made a good home of this place.","dusk"]
	],
	"Kit":[
		["A little trade secret","If someone says it only happens at home, ask what’s plugged in at home. Saved me a whole afternoon once. Call the yellow phone if you need parts.","kit"],
		["The good shelves","Thanks for keeping the old wood. My dad helped put those shelves up. He measured twice, cut three times and swore the house was crooked.","garage/1"],
		["A clean bench","You know what I like best about your precision station? You can let it do the screws and still be there to hear what the customer’s trying to tell you.","garage/2"],
		["An extra pair of hands","We put the delivery van in park and watched those two arms work through the open door. Bean was asleep. Toughest critic on the block.","garage/3"]
	],
	"Maya":[
		["Friday nights","It’s six of us and one couch on Fridays. I told everyone about the garage with the sleepy dog. Sorry if six more people turn up with stuff.","lofi"],
		["A very small fan club","Bean has a fan club. My little sister made a sign and then worried he wouldn’t be able to read it. She’s drawing him a picture now.","key"],
		["House rules","We made a new house rule. Everything goes on the shelf before anybody stands up off the couch. Lasted almost a whole night.","hiphop"]
	],
	"Eli":[
		["An important update","I have finally labeled the bag of cables under my desk. Every label says “probably fine.” Working on it.","path"],
		["Found it","Remember that noise I said was coming from my desk? Loose screw in the chair. You were right to ask about the chair.","lofi"],
		["Old habits","I actually drew a little map of what went where before I took my desk apart. First time I’ve ever had the right number of screws left. Zero.","dusk"]
	],
	"Jo":[
		["The good seat","We share a desk at my place. Whoever gets there first gets the chair with the back on it. Thanks for giving us one less thing to argue about.","key"],
		["Trade offer","If you ever need a second pair of hands moving that bench, give me a shout. I have access to a dolly and exactly one good knee.","country"],
		["One desk, two people","We turned the desk sideways. Turns out you can fit two chairs if you stop trying to sit on the same side. Still working on a third seat for Bean.","dusk"]
	],
	"Sam":[
		["On the air","That tune you had on in the garage stayed with me all the way to work. Found Pine FM on the drive home. My old truck sounds pretty good.","country"],
		["Weather report","I go past your door before most people get up. Saw the sun come through that maple this morning. Remind me to show you the picture.","dusk"],
		["Requested by a listener","Called in a song for the garage. The host asked who to dedicate it to. I’m afraid Bean got top billing.","country"]
	],
	"Nina":[
		["Just in time","I was thinking about replacing the whole thing. It’s a relief to have a place down the street where somebody will take a look first.","contacts"],
		["Small victory","I kept the little service slip. Just used the back of it to make a list of all the things I’m going to try fixing around the house.","lofi"],
		["A crooked shelf","The shelf I put up myself is holding three books and a plant. It’s a tiny bit crooked. I’m counting it.","key"]
	],
	"Tess":[
		["Coffee tab","I owe you a coffee. I know you’ve got a machine in there, but sometimes it’s nice when somebody else makes it.","lofi"],
		["My route","I started taking the long way home past your place. There’s always something interesting out on the bench. And usually a nose at the door.","dusk"],
		["The usual","I told them at the diner to put a mug aside for the person with the repair shop. You’ve got a usual now.","country"]
	],
	"Noah":[
		["Yes, I restarted it","I’ve started writing down the exact thing I did before something quit working. A weirdly high number of those stories start with me moving the desk.","harness"],
		["The ten-second version","Tried to explain a problem over the phone. Took ten minutes. Made a little video instead. Ten seconds. Wish I’d thought of that years ago.","visual"],
		["The new system","Every cable has a colored tag now. The orange ones are audio, blue is power. There’s one mystery cable left. I’m letting it have its secrets.","hiphop"]
	],
	"June":[
		["Room tone","I record at night when the street goes quiet. Sometimes the first thing on the tape is your garage door coming down. I’ve grown quite fond of that sound.","dusk"],
		["Take two","There’s a bird outside the booth that sings in the gaps between takes. I gave up trying to cut it out. It has wonderful timing.","lofi"],
		["A local pressing","I’m saving little sounds from the neighborhood. If you hear me at the counter asking you to ring the bell twice, that’s why.","key"]
	],
	"Diego":[
		["The mystery box","My cousin’s already asking if you take mystery boxes. I told him you’d probably prefer a description of what’s wrong.","kit"],
		["Saturday swap","I traded two things at the swap meet and came home with four. That’s how you know it’s been a good Saturday.","country"],
		["Worth saving","Found the same little radio my grandpa had. I’m going to hang on to that one. Even the cracked corner looks right.","dusk"]
	],
	"Mei":[
		["The short walk","I work from home. Walking to your shop and back was the first time I’d been outside today. I needed that.","key"],
		["Garden news","The first tomatoes are finally in. I’ll put a bag on the step if the squirrels leave any. No promises.","country"],
		["Good neighbors","We got the tomatoes. The squirrels got the strawberries. Pretty good deal for a first year, I think.","dusk"]
	],
	"Lena":[
		["Last night","I know everybody says it worked last night. I’ve started wondering what happens in our house between midnight and breakfast.","lofi"],
		["A suspect","Caught the cat sitting on my desk in the early hours. I’m not making any accusations yet.","key"],
		["Closed case","The cat likes the little pool of light under my desk lamp. I moved the lamp. I have my desk back.","dusk"]
	],
	"Arlo":[
		["New hobby","I’ve been collecting broken things for years. First time anyone’s suggested that finding out what happened might be the fun part.","card"],
		["Practice round","I took an old wind-up toy apart on a towel so the bits wouldn’t roll away. There are more springs in a duck than you’d think.","path"],
		["He walks","The tin duck walks again! A little to the left, but I remember him doing that when I was a kid.","country"]
	],
	"Eva":[
		["Word of mouth","I gave your address to the folks at the library. They’re always asking where they can take something without having to mail it away.","key"],
		["Reading list","I put a few books about how things work on the front table. They were all checked out before lunch.","lofi"],
		["Full house","We did a little show-and-tell at the library. One of the kids drew your whole garage from memory. Even got the dog in the right spot.","dusk"]
	],
	"Malik":[
		["In the queue","You learn a lot standing in line at your counter. Apparently half the neighborhood has a drawer of spare parts they can’t identify.","hiphop"],
		["Label maker","Borrowed a label maker. I ran out of tape before I ran out of mystery parts. Going to need a bigger drawer.","contacts"],
		["Community inventory","Between us we’ve found three spare remotes for the exact same TV. Now we just need to find somebody who owns that TV.","lofi"]
	],
	"Ren":[
		["All the pieces","I brought the whole thing because I was worried I’d leave out the one part you needed. Thanks for letting me talk it through.","path"],
		["Puzzle night","I started timing how long it takes me to sort a box of little parts by shape. This might be the most relaxing competitive sport in the world.","hiphop"],
		["The last piece","That little tray on your bench gave me an idea. We use a muffin tin for the pieces on puzzle night now. Nothing’s gone missing in weeks.","dusk"]
	]
}

static func count(d:Dictionary,who:String)->int:
	if who=="Rosa":return mini(4,1+floori(float(d.paid_through)/7.))
	if who=="Kit":return 1+d.home.tier
	if who not in Catalog.NEIGHBORS:return 0
	return mini(3,d.skill.visits.get(who,0))

static func total(d:Dictionary)->int:
	var number:=0
	for who in LETTERS:number+=count(d,who)
	return number

static func valid(d:Dictionary,pin:Variant)->bool:
	if not pin is Dictionary:return false
	if pin.is_empty():return true
	if pin.size()!=2 or not pin.get("who") is String or not pin.get("index") is int:return false
	return pin.index>=0 and pin.index<count(d,pin.who)

