extends SceneTree
const Growth=preload("res://shop/workshop.gd")
const Catalog=preload("res://shop/catalog.gd")
const Prices=preload("res://shop/pricing.gd")
var checks:=0
var failed:=0

func expect(yes:bool,detail:String):
	checks+=1
	if not yes:
		if failed==0:printerr("FAIL "+detail)
		failed+=1

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for tech in [false,true]:
		for late in [0,1,6,9,10,11,129]:
			var d:={"tech":tech,"version":Growth.SAVE_VERSION,"skill":Growth.fresh(),"books":{"paid":late,"late":late},"rep":maxi(0,50-late*5)}
			var j:={"name":"Maya"}
			var value:int=d.rep
			expect(Growth.valid_standing(d),"previous format loads")
			for n in 120:
				var behind:bool=tech and (n<15 or n%9==0)
				var score:=99 if n%3==0 else (96 if n%2==0 else 89)
				var s:Dictionary=Prices.result(score,3500,behind)
				s.xp=5
				Growth.standing(d,j,s)
				if score==99:expect(s.tip==875 and s.total==4375,"perfect tip is unconditional")
				if behind:expect(s.reputation==-5 and not s.regular,"late penalties")
				var recovery:=not behind and score>=95
				expect(s.xp==5+int(n>0 and value>=45 and recovery),"regular bonus")
				value=clampi(value+(-5 if behind else (2 if tech and recovery else 0)),0,50)
				Growth.credit_standing(d,s)
				d.books.late+=int(behind)
				d.books.paid+=1
				d.skill.visits[j.name]=n+1
				expect(d.rep==value and Growth.valid_standing(d),"standing after return #%d   %s   %d   %d vs %d"%[n,tech,late,value,d.rep])
				var bad:=d.duplicate(true)
				bad.rep-=1
				expect(not Growth.valid_standing(bad),"wrong balance")
	print("Standing ",checks," checks / ",failed," errors")
	quit(int(failed>0))
