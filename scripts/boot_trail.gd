extends RefCounted
## Tracks live in the scene. A fresh snowfall, sleep, or load starts a new trail.
const LIMIT := 48
var marks: Array[Dictionary] = []
var _day := -1
var _step := 0.0
var _left := true

func clear() -> void:
	marks.clear()
	_step = 0.0
	_left = true

func advance(day: int, snow: bool, previous: Vector2, current: Vector2, mounted: bool, dt: float) -> void:
	if _day!=day or not snow:
		if not marks.is_empty() or _step>0.0: clear()
		_day = day
		if not snow: return
	for m in marks: m.life -= dt
	while not marks.is_empty() and marks[0].life<=0.0: marks.pop_front()
	var travel := current-previous
	if travel.length_squared()>625.0:
		_step = 0.0
		return
	_step += travel.length()
	if _step < (14.0 if mounted else 9.5): return
	_step = 0.0
	var axis := travel.normalized()
	var off := axis.orthogonal()*(3.1 if mounted else 2.3)
	var feet := current+(off if _left else -off)
	_left = not _left
	if marks.size()>=LIMIT: marks.pop_front()
	marks.append({"at":feet.round(),"axis":axis,"life":25.0,"hoof":mounted})

func draw_underfoot(canvas: CanvasItem) -> void:
	for m in marks:
		var fade := clampf(m.life/8.0,0,1)
		var p: Vector2 = m.at
		var tip := p+Vector2(m.axis)*2.4
		canvas.draw_line(p+Vector2.DOWN,tip+Vector2.DOWN,Color(1,1,1,0.74*fade),3.8)
		canvas.draw_line(p,tip,Color(0.23,0.31,0.42,0.48*fade),3.0)
		if m.hoof: canvas.draw_circle(p,1.0,Color(0.97,0.99,1,fade))
