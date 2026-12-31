extends SceneTree
const Sim=preload("res://bench/micro.gd")
var checks:=0
var errors:=0
func expect(ok:bool,line:String):
	checks+=1
	if not ok:
		printerr("FAIL fixture ",line)
		errors+=1

func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():
		quit(2)
		return
	for cozy in [false,true]:
		actions(cozy)
		limits(cozy)
	round_trips()
	for index in 2:
		for upper in 110:
			var m:=new_link(false)
			Sim.flux(m,index)
			Sim.finish_heat(m,"solder",index,upper,false)
			expect(Sim.valid(m),"valid thermal outcome")
			expect(not Sim.complete(m),"verification separate")
			expect(m.damage==int(upper>=94),"excess damage threshold")
			expect(m.wear[1-index]==1,"other pad preserved")
			expect((m.joints[index]==Sim.SOUND)==(upper in range(57,77)),"target interval")
	print("PASS micro state ",checks," failures ",errors)
	quit(1 if errors else 0)

func new_link(cozy:bool)->Dictionary:
	var m:=Sim.fresh()
	for id in Sim.SETUP:Sim.toggle(m,id)
	for i in 2:Sim.finish_heat(m,"wick",i,65.,cozy)
	Sim.transfer(m,"board","tray")
	Sim.transfer(m,"tray","board")
	return m

func actions(cozy:bool):
	var m:=Sim.fresh()
	var original:=m.duplicate(true)
	expect(Sim.valid(m) and not Sim.complete(m),"fresh")
	expect(not Sim.valid({}) and not Sim.valid(null),"bad shape")
	expect(Sim.finish_heat(m,"wick",0,70.,cozy)=="blocked","fixture required")
	expect(not Sim.transfer(m,"board","tray"),"bonded")
	expect(m==original,"no state on blocked input")
	for id in Sim.SETUP:Sim.toggle(m,id)
	expect(Sim.finish_heat(m,"wick",0,8.,cozy)=="early" and m.wear==[0,0],"early")
	expect(Sim.finish_heat(m,"wick",0,66.,cozy)=="cleared","left joint")
	expect(not Sim.transfer(m,"board","tray"),"other joint still holds")
	expect(m.joints==[Sim.BARE,Sim.ORIGINAL] and m.wear==[1,0],"separate pads")
	expect(Sim.valid(m.duplicate(true)),"save partial")
	Sim.finish_heat(m,"wick",1,67.,cozy)
	expect(Sim.transfer(m,"board","tray") and Sim.valid(m),"removal")
	expect(not Sim.transfer(m,"board","tray"),"no duplicate")
	expect(Sim.transfer(m,"tray","board") and Sim.valid(m),"new link")
	expect(Sim.finish_heat(m,"solder",0,68.,cozy)=="cold","dry joint")
	expect(Sim.flux(m,1),"flux")
	expect(Sim.finish_heat(m,"solder",1,87.,cozy)=="bridge","bridge")
	expect(Sim.verify(m)=="short" and m.damage==0,"recoverable short")
	for i in 2:
		Sim.finish_heat(m,"wick",i,66.,cozy)
		Sim.flux(m,i)
		Sim.finish_heat(m,"solder",i,66.,cozy)
	expect(m.wear==[4,4] and m.damage==0,"one correction free")
	expect(not Sim.complete(m),"test required")
	expect(Sim.verify(m)=="pass" and Sim.complete(m),"verified")
	Sim.toggle(m,"earth")
	expect(Sim.finish_heat(m,"wick",1,100.,cozy)=="blocked" and Sim.complete(m),"interlock")
	Sim.toggle(m,"earth")
	Sim.finish_heat(m,"wick",1,100.,cozy)
	expect(not Sim.complete(m) and m.damage==1,"new wear invalidates verification")
	expect(Sim.valid(m) and m.burns==[0,1],"heat mark stays local")
	for i in 5:
		Sim.flux(m,1)
		Sim.finish_heat(m,"solder",1,66.,cozy)
		expect(Sim.verify(m)=="pass","recovery")
		Sim.finish_heat(m,"wick",1,66.,cozy)
		expect(Sim.valid(m),"repeated work")
	expect(m.damage>1 and m.wear[0]==4 and m.fatigue[1]>0,"repeated work persistent")
	var counterfeit:=m.duplicate(true)
	counterfeit.verified=true
	expect(not Sim.valid(counterfeit),"edited verification rejected")
	counterfeit=m.duplicate(true)
	counterfeit.damage=0
	expect(not Sim.valid(counterfeit),"damage cannot vanish")



func limits(cozy:bool):
	var window:=Sim.window(cozy)
	for i in 2:
		var m:=new_link(cozy)
		var base:=m.duplicate(true)
		for value in [NAN,INF,-INF,-1.]:
			expect(Sim.finish_heat(m,"solder",i,value,cozy)=="blocked","nonfinite reading rejected")
			expect(m==base,"invalid heat never commits a mark")
		for energy in [window.x,window.y]:
			m=base.duplicate(true)
			Sim.flux(m,i)
			expect(Sim.finish_heat(m,"solder",i,energy,cozy)=="flow","inclusive band")
		for drive in range(1,10):
			var dwell:=1./drive
			expect(Sim.heat(0,drive,dwell)>Sim.heat(1,drive,dwell),"independent thermal lag")
			expect(Sim.heat(i,drive,0.)==0. and Sim.heat(i,drive,30.)==100.,"finite scale")
		expect(Sim.heat(i,0,1.)==0. and Sim.heat(i,10,1.)==0.,"out-of-range dial")
		for id in Sim.SETUP:
			m=base.duplicate(true)
			Sim.toggle(m,id)
			var unplugged:=m.duplicate(true)
			expect(not Sim.flux(m,i) and Sim.verify(m)=="blocked","independent interlock")
			expect(not Sim.transfer(m,"board","tray") and m==unplugged,"interlock prevents movement")
		m=base.duplicate(true)
		Sim.flux(m,i)
		Sim.finish_heat(m,"solder",i,float(window.x)-.5,cozy)
		expect(m.joints[i]==Sim.COLD and m.damage==0,"cold recoverable edge")
		Sim.finish_heat(m,"wick",i,65.,cozy)
		Sim.flux(m,i)
		Sim.finish_heat(m,"solder",i,float(window.y)+.5,cozy)
		expect(m.joints[i]==Sim.BRIDGE and m.damage==0,"bridge recoverable edge")
		Sim.finish_heat(m,"wick",i,65.,cozy)
		expect(m.damage==(0 if cozy else 1),"cozy grace for repeated cycles")
		Sim.flux(m,i)
		Sim.finish_heat(m,"solder",i,100.,cozy)
		expect(Sim.valid(m) and m.burns[i]==1 and m.fatigue[i]==(0 if cozy else 1),"fatigue and scorch persist")

func round_trips():
	var m:=new_link(false)
	for i in 2:
		Sim.flux(m,i)
		Sim.finish_heat(m,"solder",i,65.,false)
	Sim.verify(m)
	var copy=bytes_to_var(var_to_bytes(m))
	expect(Sim.valid(copy) and Sim.complete(copy),"binary persistence")
	for field in ["joints","wear","burns","fatigue","flux"]:
		for wrong in [null,0,"",[],[true],[0,0,0],["a","b"]]:
			var bad:=m.duplicate(true)
			bad[field]=wrong
			expect(not Sim.valid(bad),"malformed "+field)
	for field in Sim.SETUP+["verified"]:
		var bad:=m.duplicate(true)
		bad[field]=1
		expect(not Sim.valid(bad),"boolean required "+field)
	var malformed:=m.duplicate(true)
	malformed.wear[0]=3
	expect(not Sim.valid(malformed),"bonded pad must have finished cycle")
	malformed=m.duplicate(true)
	malformed.fatigue=[1,0]
	malformed.damage=1
	expect(not Sim.valid(malformed),"wear requires repeated work")
	malformed=m.duplicate(true)
	malformed.flux=[true,false]
	expect(not Sim.valid(malformed),"finished joint cannot retain coat")
	malformed=m.duplicate(true)
	malformed.link="original"
	expect(not Sim.valid(malformed),"replacement must be fitted")

