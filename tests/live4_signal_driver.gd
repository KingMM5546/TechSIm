extends RefCounted
## Player-facing physical regions only. Used in the all-device and rendering runs.
const Route=preload("res://tests/live4_driver.gd")

static func response(t,delay:=0.):
	if t.errors:return
	match t.game.bench.kind():
		"reader":
			for id in ["next","tap","previous"]:await Route.press(t,id,delay)
		"tablet":
			var c:=Route.point(t,"canvas")
			var s:=Route.span(t,"canvas")
			var pts:=[]
			for i in 21:
				var u:=i*.05
				pts.append(c+s*Vector2(-.428+.856*u,.168*cos(3.*PI*u)+.076*sin(4.*PI*u)))
			await Route.path(t,pts,delay*.16)
		"tv":
			for i in 4:await Route.press(t,"pattern"+str(i),delay)
		"camera":
			for id in ["finder","focus","capture","review"]:await Route.press(t,id,delay)
		"radio":
			for i in 3:await Route.press(t,"preset"+str(i),delay)
		"speaker":
			var c:=Route.point(t,"tuner")
			var x:=Route.span(t,"tuner").x
			await Route.path(t,[c,c-Vector2(x,0.),c+Vector2(.44*x,0.),c+Vector2(x,0.)],delay*1.5)
		"player":
			for id in ["rewind","forward","play"]:await Route.press(t,id,delay)
		"router":
			var c:=Route.point(t,"range")
			var v:=Vector2(.408*Route.span(t,"range").x,0.)
			await Route.path(t,[c-v,c,c+v],delay*2.)
		"phone":
			var c:=Route.point(t,"plug")
			var s:=Route.span(t,"plug")
			var grip:=c-Vector2(0.,s.y*.61)
			var side:=Vector2(s.x*.459,0.)
			await Route.path(t,[c,grip,grip+side,grip-side,grip],delay)
		_:t.expect(false,"unknown device for signal driver")

