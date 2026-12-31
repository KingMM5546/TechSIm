extends RefCounted
## A small receipt from the instruments, printed on the Bench notebook.
## Use a completed trial only. Keep aggregate results, never raw key presses.
## The simulation still owns fault identity, grades and acceptable ranges.

# A field note explains how to interpret the measured return. It uses the
# model alone, so the clue cannot depend on which repair the game assigned.
const COMPARE:={
	"pad":"One quiet motor and a working input map point to one channel. If the lamp and both sticks stay dark, compare the incoming and outgoing supply.",
	"mouse":"Count one pulse for each wheel step. A low pulse count with accurate aim is different from a sensor dot that misses the target.",
	"keyboard":"Space has a contact at each end. A missed press never arrived. A held contact sent a press without a release. Try the two ends separately.",
	"arcade":"A lever at rest should read 0%. A direction held at rest is different from a gate that gives no response when you push into it.",
	"handheld":"Look at the right stick after you release it. Drift offsets the center. A short sweep can also come from losing travel at the far end.",
	"tv":"Check all four fields. A mark fixed in the same position across several pictures is evidence about the display path.",
	"console":"Compare heat at the chip with the speed and temperature of air leaving the case. A spinning fan can still move very little air.",
	"pc":"Read the core temperature beside the memory test. A hot core with both banks working suggests a different problem from missing or corrupt memory.",
	"radio":"RF lock means the tuner found a carrier. Listen for a steady return at the same preset. Losing audio alone narrows the search beyond the tuner.",
	"router":"Each position sends ten requests. Reception can weaken with distance. Compare how many replies make it back at each point.",
	"player":"A free motor can still spin when the tape stands still. Check the pitch against 3150 Hz. A lower tone means the tape is running slowly.",
	"camera":"Preview frames and saved shots test different paths. Try a stored picture when the preview fails, then check whether the shutter writes a new frame.",
	"speaker":"A full sweep tests three bands on each side. Look for the same band fading on both channels, or a single weak channel at one frequency.",
	"reader":"Back, Next and a tap should each change the page by one. If the count changes but old ink remains, compare input with display refresh.",
	"phone":"Test the plug at three positions. Power can still reach the phone while the data contacts lose their connection.",
	"tablet":"Check for gaps across all three bands. A break that repeats at the same position on a different stroke is stronger evidence than a single missed point.",
	"synth":"Play the same pitch repeatedly, then compare registers. Alternating lost notes can follow a voice in the circuit instead of a particular key.",
	"laptop":"Read RAM as bank A, bank B and both together. Compare the two fan speeds under the same load. A normal memory result can coexist with a stalled fan.",
	"mini":"Compare core temperature and fan speed under load. Check how the fan behaved at idle before deciding when it stopped.",
	"gpu":"Compare idle, 3D and video memory loads. A stable frame count can hide broken textures. Look for stripes before the chip gets hot."
}

static func take(m)->String:
	if m.mode!="response" or not m.complete:return ""
	var misses:int=m._attempts.values().count(false)
	match m.kind:
		"pad":
			if m.failed_wake():return "Power pressed   ·   No light or receiver link"
			if not m.alive():return "No light or return across 20 checks"
			return "Motors L %d%%   R %d%%   ·   %d weak input%s"%[roundi(m.motor_level(0)*100.),roundi(m.motor_level(1)*100.),misses,"" if misses==1 else "s"]
		"arcade","handheld":
			if not m.alive():return "No axis or button return"
			var id:="joystick" if m.kind=="arcade" else "right"
			var center:Vector2=m._stick_return(id,Vector2.ZERO)
			return "%s X at rest  %+d%%   ·   %d missed"%["Stick" if id=="joystick" else "Right",roundi(100.*center.x),misses]
		"mouse":
			return "Wheel %d/%d   ·   %s"%[m._returned_ticks,m._wheel_pulses,"No tracking" if not m.alive() else ("On target" if m._attempts.get("track",false) else "Sensor offset")]
		"keyboard":
			return "%d contacts   ·   %d missed   ·   %d held"%[m._visited_keys.size(),misses,int(m._sticky_space())]
		"synth":
			var notes:="%d presses   ·   %d missed"%[m._events,m._missed_notes]
			if m._missed_notes:notes+=" (A %d, B %d)"%[m._lost_voice_a,m._missed_notes-m._lost_voice_a]
			return notes+"   ·   Tone "+("OK" if m._reference_returned else "silent")
		"tv":
			return "4 patterns   ·   "+m.pattern_signal
		"camera":
			return "%d fps   ·   %d/%d saved"%[m.camera_fps(),m.writes,m.shots]
		"reader":
			var pages:="Back %d   Next %d   Tap %d"%m.page_steps
			if m.ghost_line:return pages+"   ·   old ink"
			return pages
		"router":
			return "Replies /10   Near %d   Mid %d   Far %d"%m.range_replies
		"phone":
			var powered:=0
			var linked:=0
			for pair in m.usb_samples:
				if pair&1:powered+=1
				if pair&2:linked+=1
			return "Power %d/3   ·   Data %d/3"%[powered,linked]
		"tablet":
			return "3 bands   ·   %s   ·   %d points"%[m.gap_count(),m.ink_valid.size()]
		"radio":return m.fm_log()
		"speaker":return m.bands_log()
		"player":
			return "Play %d Hz   ·   Motor %d rpm"%[m.play_sample.x,m.play_sample.y]
		"laptop":
			if not m.alive():return "No memory or fan response"
			var mem:="RAM %d/%d/%d GB"%m._memory_gb
			var cooling:="L/R %d/%d rpm"%m.stress_fans
			return "%s   ·   %s"%[mem,cooling]+("   ·   link errors" if m._bus_errors else "")
		"gpu":
			if not m.alive():return "No frame output"
			var fps:="fps   Idle %d   3D %d   VRAM %d"%m.frame_samples
			return fps+("   ·   stripes" if true in m.frame_artifacts else "")
		"pc","console","mini":
			if not m.alive():return "No return from the three sensors"
			var heat:String=m._sampled[1].replace("   "," ")
			if m.kind=="pc":
				return "%s   ·   %d GB   ·   %d %s"%[heat,m._memory_gb[2],m._memory_errors+m._bus_errors,"link errors" if m._bus_errors else "errors"]
			if m.kind=="mini":return "%s   ·   Fan %s"%[heat,m._sampled[0].get_slice(" / ",0)+" rpm"]
			return "%s   ·   %s"%[heat,m._sampled[2].replace("   ","  ")]
	return ""
