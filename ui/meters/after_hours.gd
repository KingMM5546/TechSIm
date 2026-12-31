extends RefCounted
## After Hours. Single set of interface inks for the pull-out, evidence
## sheet, inspection guide and live readout. Instrument plastic and circuit
## markings deliberately retain their own physical materials.
const PANEL:=Color("0e2929f5")
const WELL:=Color("0b201e")
const RAISED:=Color("173735")
const TEXT:=Color("fff9eb")
const DETAIL:=Color("bdd5ca")
const ACCENT:=Color("b9edce")
const ERROR:=Color("ffb291")
const HAIR:=Color("365551")

static func sheet(h,bounds:Rect2):
	h.box(bounds,PANEL,12,7)
	h.outline(bounds,HAIR,12)

static func rule(h,x:float,y:float,width:float):
	h.draw_line(Vector2(x,y),Vector2(x+width,y),HAIR,1.)

static func stroke(h,rect:Rect2):
	h.draw_line(Vector2(rect.position.x+7.,rect.end.y-3.),rect.end-Vector2(7.,3.),ACCENT,2.)
