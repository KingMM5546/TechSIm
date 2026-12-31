extends RefCounted
## The lab print, glass plate and framed copy share the same coordinates.
## Each stroke is a line through guide stars in the 428 px science field.
const FIELDS=[
	[
		[Vector2(-72,-1),Vector2(-112,33),Vector2(-163,15),Vector2(-179,-31),Vector2(-141,-73),Vector2(-96,-61),Vector2(-72,-1),Vector2(95,51),Vector2(132,99),Vector2(158,94),Vector2(170,53),Vector2(119,38),Vector2(99,60)],
		[Vector2(76,46),Vector2(69,77),Vector2(42,65),Vector2(53,38)],
		[Vector2(-147,-28),Vector2(-124,-42),Vector2(-108,-22),Vector2(-135,-11),Vector2(-147,-28)]],
	[
		[Vector2(-42,-6),Vector2(-91,-65),Vector2(-168,-83),Vector2(-176,-117),Vector2(-135,-89),Vector2(-76,-92),Vector2(-42,-6),Vector2(-24,-28),Vector2(47,-17),Vector2(78,-81),Vector2(122,-106),Vector2(153,-83),Vector2(151,-51),Vector2(199,-31),Vector2(184,-6),Vector2(132,1),Vector2(100,55),Vector2(116,105),Vector2(85,108),Vector2(58,60),Vector2(-27,66),Vector2(-65,105),Vector2(-103,94),Vector2(-67,57),Vector2(-42,-6)],
		[Vector2(92,-87),Vector2(72,-39),Vector2(81,5),Vector2(110,-34),Vector2(119,-82)],
		[Vector2(-19,64),Vector2(-36,99),Vector2(-9,109),Vector2(7,68)],
		[Vector2(79,88),Vector2(53,100),Vector2(43,66)],
		[Vector2(130,-58),Vector2(143,-54)]],
	[
		[Vector2(-181,32),Vector2(-158,-62),Vector2(-108,-90),Vector2(154,-72),Vector2(179,-43),Vector2(173,72),Vector2(118,87),Vector2(-165,57),Vector2(-181,32),Vector2(115,53),Vector2(118,87)],
		[Vector2(115,53),Vector2(125,-37),Vector2(154,-72)],
		[Vector2(36,-79),Vector2(3,-137),Vector2(-67,-143),Vector2(-20,-83)],
		[Vector2(-122,61),Vector2(-108,91),Vector2(-81,91),Vector2(-69,68)],
		[Vector2(61,79),Vector2(74,107),Vector2(95,104),Vector2(102,82)],
		[Vector2(-138,-39),Vector2(-141,4),Vector2(-81,7),Vector2(-77,-37)],
		[Vector2(-32,-31),Vector2(-33,15),Vector2(32,19),Vector2(41,-26)],
		[Vector2(-142,131),Vector2(155,145)]],
	[
		[Vector2(-143,-39),Vector2(-42,-51),Vector2(82,-38),Vector2(74,43),Vector2(33,93),Vector2(-57,100),Vector2(-116,61),Vector2(-143,-39),Vector2(-53,-22),Vector2(82,-38)],
		[Vector2(83,-21),Vector2(146,-31),Vector2(170,13),Vector2(134,57),Vector2(66,57)],
		[Vector2(-80,-72),Vector2(-90,-111),Vector2(-56,-139)],
		[Vector2(-15,-61),Vector2(12,-106),Vector2(-9,-160)],
		[Vector2(-151,103),Vector2(-54,126),Vector2(52,124),Vector2(122,99)]],
	[
		[Vector2(-4,-162),Vector2(-86,-61),Vector2(-47,-62),Vector2(-121,15),Vector2(-66,8),Vector2(-159,88),Vector2(-27,66),Vector2(-33,126),Vector2(24,124),Vector2(18,73),Vector2(146,90),Vector2(62,5),Vector2(108,9),Vector2(44,-60),Vector2(83,-48),Vector2(-4,-162)],
		[Vector2(-174,126),Vector2(-33,126),Vector2(24,124),Vector2(146,137)]],
	[
		[Vector2(-81,121),Vector2(-11,-66),Vector2(80,113),Vector2(-81,121)],
		[Vector2(-42,16),Vector2(59,74),Vector2(-62,78),Vector2(26,11),Vector2(-42,16)],
		[Vector2(-75,-139),Vector2(-112,-72),Vector2(-83,-16)],
		[Vector2(-122,-148),Vector2(-166,-71),Vector2(-132,28)],
		[Vector2(54,-131),Vector2(97,-76),Vector2(66,-14)],
		[Vector2(109,-149),Vector2(159,-70),Vector2(116,23)]]
]
static func points(which:int)->Array:
	var set_:={}
	for stroke in FIELDS[which]:
		for v in stroke:set_[v]=true
	return set_.keys()

static func path(which:int)->String:
	return "res://assets/observatory/field%d.webp"%which
