extends Node2D
class_name EchoStalker

signal died

var health := 3
var patrol_origin := 0.0
var patrol_direction := -1.0
var speed := 58.0
var alive := true
var hit_flash := 0.0

func _ready() -> void:
    patrol_origin = global_position.x

func _process(delta: float) -> void:
    if not alive:
        return
    hit_flash = maxf(0.0, hit_flash - delta)
    global_position.x += patrol_direction * speed * delta
    if absf(global_position.x - patrol_origin) > 125.0:
        patrol_direction *= -1.0
    queue_redraw()

func receive_hit() -> void:
    if not alive:
        return
    health -= 1
    hit_flash = 0.16
    if health <= 0:
        alive = false
        died.emit()
        queue_redraw()

func _draw() -> void:
    if not alive:
        draw_circle(Vector2(0, -12), 13.0, Color(0.35, 0.55, 0.48, 0.35))
        return
    var body_color := Color("d7f0d2") if hit_flash > 0.0 else Color("713f4c")
    draw_circle(Vector2(0, -23), 23.0, body_color)
    draw_circle(Vector2(-8, -27), 4.0, Color("f4c4a1"))
    draw_circle(Vector2(8, -27), 4.0, Color("f4c4a1"))
    draw_polygon(PackedVector2Array([Vector2(-17,-7),Vector2(-29,8),Vector2(-5,0)]), PackedColorArray([Color("3a2735")]))
    draw_polygon(PackedVector2Array([Vector2(17,-7),Vector2(29,8),Vector2(5,0)]), PackedColorArray([Color("3a2735")]))
    for i in range(health):
        draw_circle(Vector2(-12 + i * 12, -59), 3.0, Color("f3b4a5"))
