extends Node2D
## Short, original procedural work feedback. No resource or progress mutations.
const DURATION := 0.34
var remaining := 0.0
var origin := Vector2.ZERO
var tint := Color("#e9c77f")
var force := 0.0
var tool := ""
var _sound: AudioStreamPlayer
var _streams: Dictionary = {}
var pickups: Array[Dictionary] = []
var _font := SystemFont.new()

func _ready() -> void:
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	z_index = 30
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -12.0
	add_child(_sound)

func strike(at: Vector2, id: String) -> void:
	origin = at
	tool = id
	remaining = DURATION
	force = 2.2 if id in ["axe", "build", "pickaxe"] else 0.65
	tint = {
		"water": Color("#91e6f8"), "seed": Color("#e2c179"),
		"sapling": Color("#acd27e"), "sickle": Color("#eae59a"),
		"axe": Color("#f3b773"), "fertilizer": Color("#a7d88b"),
		"feed": Color("#e5c678"), "collect": Color("#fff4d4")
	}.get(id, Color("#f6d58b"))
	if DisplayServer.get_name() != "headless":
		var strong := force > 1.0
		var key := "water" if id == "water" else ("strong" if strong else "soft")
		if not _streams.has(key):
			_streams[key] = _make_sound(key)
		_sound.stream = _streams[key]
		_sound.play()
	queue_redraw()

func pickup(at: Vector2, label: String) -> void:
	if pickups.size() >= 3:
		pickups.pop_front()
	for point in pickups:
		if at.distance_to(point.pos) < 64:
			point.pos.y -= 13
	pickups.append({"pos":at, "text":label, "age":0.0})
	queue_redraw()

func advance(delta: float) -> void:
	if remaining <= 0.0 and pickups.is_empty():
		return
	for index in range(pickups.size()-1,-1,-1):
		pickups[index].age += delta
		if pickups[index].age >= 1.12:
			pickups.remove_at(index)
	remaining = maxf(0.0, remaining - delta)
	queue_redraw()

func shake() -> Vector2:
	var ratio := remaining / DURATION
	return Vector2(sin(remaining * 140.0), cos(remaining * 103.0)) * force * ratio * ratio

func _draw() -> void:
	for point in pickups:
		var age: float = point.age
		var visible_alpha := 1.0 - smoothstep(0.76,1.12,age)
		var at: Vector2 = point.pos - Vector2(99,25 + roundi(15 * (1.0 - exp(-4.0*age))))
		draw_string_outline(_font,at,point.text,HORIZONTAL_ALIGNMENT_CENTER,198,12,4, Color(0.12,0.19,0.16,visible_alpha))
		draw_string(_font,at,point.text,HORIZONTAL_ALIGNMENT_CENTER,198,12,Color(1.0,0.92,0.65,visible_alpha))
	if remaining <= 0.0:
		return
	var t := 1.0 - remaining / DURATION
	var center := origin - Vector2(0, 8)
	var fade := 1.0 - t
	var ring := Color(tint, fade * 0.78)
	draw_arc(center, 5.0 + t * 14.0, 0, TAU, 20, ring, 1.0, true)
	for i in range(9):
		var angle := TAU * float(i) / 9.0 + 0.35
		var travel := 6.0 + t * (14.0 + float(i % 3) * 5.0)
		var p := center + Vector2.from_angle(angle) * travel + Vector2(0, t * t * 8.0)
		var s := 2.0 if i % 3 == 0 else 1.5
		draw_rect(Rect2(p.round(), Vector2(s, s)), Color(tint, fade))
	if t < 0.24:
		draw_line(center - Vector2(5, 0), center + Vector2(5, 0), Color("#fff8da"), 2)
		draw_line(center - Vector2(0, 5), center + Vector2(0, 5), Color("#fff8da"), 2)

func _make_sound(kind: String) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count := int(0.115 * stream.mix_rate)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8921
	for i in range(count):
		var t := float(i) / stream.mix_rate
		var env := exp(-t * (48.0 if kind == "strong" else 34.0))
		var freq := 96.0 if kind == "strong" else (430.0 if kind == "water" else 210.0)
		var wave := rng.randf_range(-1.0, 1.0) * 0.58 + sin(TAU * freq * t) * 0.42
		var sample := int(clampf(wave * env * 0.7, -1.0, 1.0) * 32767.0)
		samples.encode_s16(i * 2, sample)
	stream.data = samples
	return stream
