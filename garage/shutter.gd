## Each of the six plates follows the centerline of the steel door track.
## Two glazed sections let a visitor be seen while the garage is closed.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const RADIUS := .621
const RETURN_Y := 2.556
const RETURN_Z := .24
const END := PI*.5*RADIUS
const PITCH := .531
const TRAVEL := RETURN_Y+END+.01
var _panels: Array[MeshInstance3D] = []
var _panes: Array[MeshInstance3D] = []
var _hatch := 0.
var _closed := false
var _position := -1.


func setup(original: Node3D) -> void:
	name = "Sectional track"
	original.get_node("Sectional door").hide()
	Pieces.attach(self,"Rails")
	for i in 6:
		var key := "Lower" if i==2 else ("Upper" if i==3 else "Panel")
		var plate := Pieces.attach(self,key)
		_panels.append(plate)
		if i in [2,3]:
			var pane := Pieces.attach(plate,"Pane",Vector3(2.029,.034 if i==2 else -.034,.012))
			_panes.append(pane)
	display(0.,true)


func hatch(dt: float, open: bool) -> void:
	var previous := _hatch
	_hatch = move_toward(_hatch,float(open),dt*1.67)
	if previous==_hatch: return
	for pane in _panes:
		pane.position.x = 2.029-1.986*smoothstep(.031,1.,_hatch)
		pane.position.z = .012+.081*smoothstep(0.,.279,_hatch)


func display(fraction: float, closed: bool) -> void:
	if _position==fraction and _closed==closed: return
	_position = fraction
	_closed = closed
	var extend := TRAVEL*smoothstep(0.,1.,fraction)
	for i in _panels.size():
		var s := (i+.5)*PITCH+extend
		var angle := clampf((s-RETURN_Y)/RADIUS,0,PI*.5)
		var y := minf(s,RETURN_Y)+RADIUS*sin(angle)
		var z := RETURN_Z+RADIUS*(1.-cos(angle))+maxf(0.,s-RETURN_Y-END)
		var panel := _panels[i]
		panel.position = Vector3(0,y,z)
		panel.rotation.x = angle
