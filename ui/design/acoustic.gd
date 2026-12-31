extends RefCounted
## A separate measurement fixture. Its scale follows the studio camera so
## the distance handle remains usable while the chassis itself is rotated.
const GREEN:="195c51"
const BRASS:="ddb06a"
const DARK:="112027"
const PALE:="e9ddbf"
const GRILL:="65553f"
const STEEL:="93aaa4"

static func mount(builder)->Node3D:
	var stand:=Node3D.new()
	stand.name="ReferenceMicrophone"
	builder.disk(stand,Vector3(.0,-8.66,0.),2.26,.41,DARK)
	builder.disk(stand,Vector3(.0,-8.39,0.),2.17,.22,GREEN)
	builder.disk(stand,Vector3(.0,-8.25,0.),2.15,.07,BRASS)
	builder.disk(stand,Vector3(.0,-8.16,0.),2.03,.12,GREEN)
	builder.disk(stand,Vector3(.0,-7.97,0.),.63,.35,DARK)
	builder.disk(stand,Vector3(.0,-6.51,0.),.33,2.9,STEEL)
	builder.disk(stand,Vector3(.0,-4.07,0.),.24,2.4,DARK)
	for h in [-5.24,-4.86,-3.43]:
		builder.disk(stand,Vector3(.0,h,.0),.4,.21,BRASS)
	builder.flex(stand,[Vector3(-1.87,.32,0),Vector3(-1.86,-2.44,0),Vector3(-1.31,-3.09,0),Vector3(1.31,-3.09,0),Vector3(1.86,-2.44,0),Vector3(1.87,.32,0)],.21,BRASS)
	builder.flex(stand,[Vector3(-1.62,-.32,0.),Vector3(-1.63,-2.63,0.),Vector3(-.53,-3.81,.2),Vector3(-.58,-7.88,.32),Vector3(-2.66,-8.8,.5),Vector3(-4.9,-9.06,2.26)],.098,DARK)
	for sign0 in [-1.,1.]:
		builder.disk(stand,Vector3(sign0*1.66,.1,.0),.42,1.13,DARK).rotation.z=PI*.5
		builder.disk(stand,Vector3(sign0*2.21,.1,.0),.32,.32,BRASS).rotation.z=PI*.5
	builder.disk(stand,Vector3(.0,.33,0.),1.3,4.42,DARK)
	builder.disk(stand,Vector3(.0,.22,0.),1.35,1.61,GREEN)
	builder.disk(stand,Vector3(.0,1.99,0.),1.25,1.81,GRILL)
	for i in 7:
		builder.disk(stand,Vector3(0.,1.17+i*.264,0.),1.36-i*.006,.114,PALE)
	for i in 4:
		builder.disk(stand,Vector3(0.,-1.69+i*.292,0.),1.33,.16,STEEL)
	for h in [-1.92,-.55,1.,2.88]:
		builder.disk(stand,Vector3(.0,h,.0),1.37,.13,BRASS)
	builder.disk(stand,Vector3(.0,2.98,.0),1.24,.16,GREEN)
	builder.disk(stand,Vector3(.0,.19,1.36),.4,.12,BRASS).rotation.x=PI*.5
	builder.disk(stand,Vector3(.0,.19,1.43),.21,.1,DARK).rotation.x=PI*.5
	builder._pack(stand)
	return stand

static func at(distance:int)->Vector2:
	return Vector2(118.-(distance-2)*5.8,260.)

