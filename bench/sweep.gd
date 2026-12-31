extends RefCounted
## Periodic acquisition buffer for the opt-in two-channel service instrument.
## All coordinates here refer to simulated milliseconds and volts. It has
## read access to the device at connection and never commits a ticket.
const Signals=preload("res://bench/signalscope.gd")
const N=Signals.SAMPLES
const TIME=[.1,.2,.5,1.,2.,5.]
const VOLTS=[.02,.05,.1,.2,.5,1.,2.]
const GAIN_DEFAULT=5
const BASE_DEFAULT=4
const AUTO=0
const RISE=1
const FALL=2
const BLOCK=0.17
const NAMES=["Source","J1 jack","P1 edge","L1 out","C1 logic","Return"]
var models:=[]
var period:=1.
var offsets:Dictionary={}
var traces:Dictionary={}
var extrema:Dictionary={}
var gain:=GAIN_DEFAULT
var base:=BASE_DEFAULT
var ac:=false
var slope:=RISE
var trigger:=1.5
var jack:=[5,1]
var active:=0
var ghost:=false
var paused:=false
var rulers:=false
var cursor:=[.17,.57]
var phase:=0.
var locked:=false
var version:=0

func connect_case(r:Dictionary):
	models=[Signals.make(r),Signals.make(r,true)]
	period=Signals.period_ms(models[0])
	offsets.clear()
	traces.clear()
	extrema.clear()
	reset()

func reset():
	gain=GAIN_DEFAULT
	base=BASE_DEFAULT
	ac=false
	slope=RISE
	trigger=1.5
	jack=[5,1]
	active=0
	ghost=false
	paused=false
	rulers=false
	cursor=[.17,.57]
	phase=0.
	refresh()

func _acquire(pin:int):
	if traces.has(pin):return
	var v:=PackedFloat32Array()
	v.resize(N+1)
	var total:=0.
	var low:=INF
	var high:=-INF
	var model:Dictionary=models[int(pin>=6)]
	for i in N:
		var y:=Signals.volt(model,pin%6,period*i/N)
		low=minf(low,y)
		high=maxf(high,y)
		total+=y
		v[i]=y
	v[N]=v[0]
	traces[pin]=v
	extrema[pin]=Vector2(low,high)
	offsets[pin]=total/N

func adjust_lead(channel:int,pin:int):
	if channel not in [0,1] or pin<0 or pin>5:return
	active=channel
	if pin!=jack[channel]:
		jack[channel]=pin
		paused=false
		refresh()

func refresh():
	for ch in jack:
		_acquire(ch)
		_acquire(ch+6)
	locked=false
	if slope:
		# Trigger the first stable threshold crossing on A, then pre-roll
		# enough of the buffer to show the moments just before it.
		var level:=trigger+zero(jack[0])
		var data:PackedFloat32Array=traces[jack[0]]
		for i in N:
			var a:=data[i]
			var b:=data[i+1]
			var crossing:bool=(a<level and b>=level) if slope==RISE else (a>level and b<=level)
			if crossing:
				var x:=float(i)+(level-a)/(b-a)
				phase=period*x/N-span_ms()*BLOCK
				locked=true
				break
	version+=1

func scale_v()->float:
	return VOLTS[gain]

func span_ms()->float:
	return 10.*TIME[base]

func zero(pin:int)->float:
	return offsets[pin] if ac else 0.

func limits(channel:int)->Vector2:
	var j:int=jack[channel]
	return extrema[j]-Vector2.ONE*zero(j)

func set_ac(use_ac:bool):
	if use_ac==ac:return
	ac=use_ac
	trigger=.0 if ac else 1.5
	refresh()

func position(code:int)->int:
	if code==0:return gain
	if code==1:return base
	return clampi(roundi(trigger/quantum())+30 if ac else roundi(trigger/quantum()),0,last(code))

func quantum()->float:
	return .01 if ac else .1

func last(code:int)->int:
	return [VOLTS.size()-1,TIME.size()-1,60 if ac else 55][code]

func dial(code:int,notch:int):
	var n:=clampi(notch,0,last(code))
	if n==position(code):return
	match code:
		0:gain=n
		1:base=n
		2:trigger=float(n-(30 if ac else 0))*quantum()
	refresh()

func sweep(dt:float):
	if paused or locked:return
	phase=fposmod(phase+period*.29*dt,period)
	version+=1

func value(ch:int,x:float,ref:=false)->float:
	var pin:int=jack[ch]+(6 if ref else 0)
	var p:=fposmod((phase+x*span_ms())/period,1.)*N
	var i:=mini(N-1,int(p))
	var array:PackedFloat32Array=traces[pin]
	return lerpf(array[i],array[i+1],p-i)-zero(pin)

func level_y(v:float)->float:
	# One shared vertical scale for direct comparisons. In DC, zero is
	# two divisions above the floor. AC centers on each channel's mean.
	return (.5 if ac else .75)-v/(scale_v()*8.)

func times()->float:
	return absf(cursor[1]-cursor[0])*span_ms()

func delta(ch:int)->float:
	return value(ch,cursor[1])-value(ch,cursor[0])

func mark(index:int,x:float):
	cursor[index]=clampf(x,0.,1.)

