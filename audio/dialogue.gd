extends RefCounted
## Text and audio share a cue index. An actor speaks at the counter, not over
## a remote repair. The transcript remains available even if voices are muted.
const EVENTS:=["hello","back","thanks"]
const LINES:={
 "Maya": [
  "Hey! Got a minute?",
  "Hi, I got your text. How’d it go?",
  "Oh, that’s perfect. Thank you so much!"
 ],
 "Eli": [
  "Hey, uh, can you take a look at this?",
  "Hey, I’m here for my pickup.",
  "Oh, nice. Thanks!"
 ],
 "Jo": [
  "Hi! My neighbor told me about you.",
  "Hey, I’m back! Is it ready?",
  "Oh wow. You just saved my weekend."
 ],
 "Sam": [
  "Morning! You still taking repairs?",
  "Hey there. I got your message.",
  "That’s a relief. Appreciate it."
 ],
 "Nina": [
  "Hey, sorry. Is this a good time?",
  "Hi again! Do you need my ticket?",
  "Oh! Good as new."
 ],
 "Tess": [
  "Hey! Mind if I drop this off?",
  "I’m back. Here’s my ticket.",
  "Thanks! I owe you one."
 ],
 "Noah": [
  "Hey, I have a weird one for you.",
  "Hey, got your text. All good?",
  "Awesome, thanks!"
 ],
 "June": [
  "Hi! I hope you can help me out.",
  "Hey, how’d it go?",
  "That’s wonderful. Thanks so much."
 ],
 "Diego": [
  "Hey. You fix these, right?",
  "Hey! I’m here to pick up.",
  "That’s it! Works like a charm."
 ],
 "Mei": [
  "Hi! I live just down the street.",
  "Hey! Is mine ready yet?",
  "Thanks. Really appreciate it!"
 ],
 "Lena": [
  "Hey, I’m so glad you’re open.",
  "Hi again! I got the message.",
  "You’re a lifesaver. Thank you."
 ],
 "Arlo": [
  "Hey, how’s it going?",
  "Hi, I think you’ve got something for me.",
  "Perfect. Thanks a lot."
 ],
 "Eva": [
  "Oh good, you’re here!",
  "Hi, I got your message.",
  "Aw, thanks! I’ll tell my friends."
 ],
 "Malik": [
  "Hey! Can I leave this with you?",
  "Hey, is it good to go?",
  "Oh yeah! That’s way better."
 ],
 "Ren": [
  "Hi, I brought the whole thing.",
  "I’m back! Here’s my number.",
  "That’s great. Thank you."
 ],
 "Kit": [
  "Pine Street Parts, Kit speaking. What do you need?",
  "Hey! I’ve got your order.",
  "All yours! Give Bean a scratch for me."
 ],
 "Rosa": [
  "Hey! How’s the garage working out?",
  "Hey, got a second to talk rent?",
  "All settled. See you next Sunday!"
 ]
}
const Alt=preload("res://audio/neighborhood.gd")

static func choose(d:Dictionary,who:String,id:int,serial:=0)->int:
	if not d.has("skill"): return id
	if id==3: return 6
	if who=="Maya" and ((serial==1 and d.get("day",1)==1) or (id==0 and d.day==1)):
		return 7+id
	if who=="Rosa":
		if id==0 and d.home.tier==0 and d.day==7: return 6
		if id==0 and d.home.tier>0: return 7+mini(d.home.tier,2)-1
		if id==2 and d.day>=14: return 9
		return 3+id if floori(float(d.day)/7.)%2==0 or (id==1 and d.cents<18000) else id
	if who=="Kit":
		return 3+id if d.day%2==0 else id
	var n:int=d.skill.visits.get(who,0)
	return 3+id if (n+LINES.keys().find(who))%2==1 else id

static func line(who:String,slot:int) -> String:
	if not LINES.has(who) or slot<0: return ""
	if slot<EVENTS.size(): return LINES[who][slot]
	var lines:Array=Alt.LINES.get(who,[])
	return lines[slot-3] if slot-3<lines.size() else ""

static func path(who:String,slot:int) -> String:
	var id:String="alt"+str(slot) if slot>=3 else EVENTS[slot]
	return "res://assets/audio/neighbors/"+who.to_lower()+"_"+id+".wav"
