extends SceneTree
## The same measurements power the local companion and in-game field book.
const C=preload("res://shop/catalog.gd")
const P=preload("res://bench/teardown.gd")
const R=preload("res://shop/route.gd")
const D=preload("res://bench/diagnosis.gd")
const B=preload("res://bench/casebook.gd")
const V=preload("res://shop/dispatch.gd")

const Wave=preload("res://bench/signalscope.gd")

func encode_probe_frame(a:Dictionary)->Array:
	var rows:=[]
	for line in a.waves:
		var bytes:=PackedByteArray()
		bytes.resize(Wave.SAMPLES*2)
		for i in Wave.SAMPLES:bytes.encode_u16(i*2,roundi(1000.*line[i]))
		rows.append(Marshalls.raw_to_base64(bytes))
	return rows

func trace_set(k:String)->Dictionary:
	var r:Dictionary={"kind":k,"stage":"diagnose","casefile":{"variant":0,"serial":12}}
	var nominal:=Wave.make(r,true)
	var scope:={"period":Wave.period_ms(nominal),"events":nominal.events,"reference":encode_probe_frame(nominal),"frames":[]}
	for v in 8:
		r.casefile.variant=v
		scope.frames.append(encode_probe_frame(Wave.make(r)))
	return scope

func sample(k:String,v:int)->Dictionary:
	# The casebook models today's unguided Engineering tickets. Use their
	# real evidence rules for the displayed readings as well as intake().
	var r:Dictionary={"kind":k,"stage":"diagnose","casefile":D.fresh(v,true,false,12)}
	var out:Dictionary={}
	for id in D.PROBES:out[id]=D.reading(r,id)
	return out

# Ship the Engineering decision for every subset, using the exact same
# rule as the matching bench ticket. Bit order follows Casebook.PROBES.
func intake(k:String,v:int)->Array:
	var r:={"kind":k,"stage":"diagnose","tested":false,"casefile":D.fresh(v,true,false,12)}
	var eligible:=[]
	for mask in range(1,32):
		r.casefile.before={}
		for i in D.PROBES.size():
			if mask&(1<<i):D.observe(r,D.PROBES[i])
		if D.ready(r):eligible.append(mask)
	return eligible

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	var list:Array=[]
	for k in R.FIRST_PASS:
		var kit:Array=[]
		for n in C.KIT[k]:kit.append(C.TITLE[n])
		var cases:Array=[]
		for v in 8:
			var j:={"kind":k,"variant":v}
			cases.append({"variant":v,"key":B.lesson_key(k,v),"title":B.title(k,v),"lesson":B.lesson(k,v),
				"symptom":V.symptom(j),"complaint":V.complaint(j,R.complaint(k)),
				"readings":sample(k,v),"evidence":intake(k,v),"cost":P.kit_cost(v)})
		list.append({"kind":k,"model":C.MODEL[k],"device":C.DEVICE[k],"watts":D.WATTS[k],"tester":C.TESTER_NAME[C.TESTER[k]],
			"kit":kit,"module":"Right rumble motor" if k=="pad" else P.part_label({"kind":k},B.Modules.get_part(k)),
			"healthy":sample(k,-1),"cases":cases,"scope":trace_set(k)})
	var root_path:="res://build/four/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_path))
	var out=FileAccess.open(root_path+"cards.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(list,"\t",false))
	out.close()
	print("Exported ",list.size()," devices • ",list.size()*8," simulations")
	quit(0)
