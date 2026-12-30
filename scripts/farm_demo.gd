extends Node2D

const MAP_SIZE := Vector2(960, 640)
var player := Vector2(480, 320)
var facing := Vector2.DOWN
var moving := false
var walk_time := 0.0
var camera: Camera2D

func _ready() -> void:
	camera = Camera2D.new()
	camera.position = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP_SIZE.x)
	camera.limit_bottom = int(MAP_SIZE.y)
	add_child(camera)
	camera.make_current()

func _physics_process(delta: float) -> void:
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	moving = direction != Vector2.ZERO
	if moving:
		facing = direction.normalized()
		var speed := 150.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 85.0
		player += facing * speed * delta
		walk_time += delta * 12.0
	player = player.clamp(Vector2(12, 22), MAP_SIZE - Vector2(12, 12))
	camera.position = player.round()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("#83b65b"))
	for y in range(0, 640, 16):
		for x in range(0, 960, 16):
			if (x * 7 + y * 13) % 48 == 0:
				draw_rect(Rect2(x + 4, y + 6, 2, 3), Color("#699b49"))
	draw_rect(Rect2(450, 0, 60, 640), Color("#d4b780"))
	draw_rect(Rect2(0, 350, 960, 32), Color("#d4b780"))
	for y in range(240, 336, 16):
		for x in range(272, 416, 16):
			draw_rect(Rect2(x, y, 15, 15), Color("#98643e"))
			draw_rect(Rect2(x + 2, y + 3, 11, 2), Color("#795032"))
	draw_rect(Rect2(610, 220, 160, 112), Color("#578fba"))
	draw_rect(Rect2(618, 228, 144, 96), Color("#73b5d2"))
	for x in range(630, 750, 28):
		draw_rect(Rect2(x, 270, 15, 2), Color("#b3dce1"))
	for p in [Vector2(90, 100), Vector2(170, 180), Vector2(820, 100), Vector2(870, 440), Vector2(100, 500), Vector2(240, 540)]:
		draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 24)), Color("#785033"))
		draw_rect(Rect2(p + Vector2(-20, -25), Vector2(40, 32)), Color("#3e793e"))
		draw_rect(Rect2(p + Vector2(-13, -32), Vector2(26, 30)), Color("#579a48"))
	var p := player.round()
	var step := int(sin(walk_time) * 3.0) if moving else 0
	draw_rect(Rect2(p + Vector2(-7, -4), Vector2(14, 5)), Color("#567a42"))
	draw_rect(Rect2(p + Vector2(-5, -9 + step), Vector2(4, 9)), Color("#414b59"))
	draw_rect(Rect2(p + Vector2(1, -9 - step), Vector2(4, 9)), Color("#414b59"))
	draw_rect(Rect2(p + Vector2(-7, -18), Vector2(14, 10)), Color("#4777ad"))
	draw_rect(Rect2(p + Vector2(-6, -29), Vector2(12, 12)), Color("#e8b68a"))
	draw_rect(Rect2(p + Vector2(-7, -30), Vector2(14, 4)), Color("#69492f"))
	if facing.y >= 0:
		draw_rect(Rect2(p + Vector2(-4, -24), Vector2(2, 2)), Color("#392d29"))
		draw_rect(Rect2(p + Vector2(2, -24), Vector2(2, 2)), Color("#392d29"))
