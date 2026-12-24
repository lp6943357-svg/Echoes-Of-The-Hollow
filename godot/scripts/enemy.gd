extends Node2D
class_name EchoStalker

signal died

var health := 3
var patrol_origin := 0.0
var patrol_direction := -1.0
var speed := 58.0
var alive := true
var hit_flash := 0.0
var visual_time := 0.0
var facing := -1.0
var attack_cooldown := 0.0
var attack_windup := 0.0
var attack_lunge := 0.0
var knockback_velocity := 0.0
var target: Node2D

const PATROL_RANGE := 125.0
const AGGRO_RANGE := 330.0
const CHASE_SPEED_MULTIPLIER := 1.35
const ATTACK_RANGE := 82.0

func _ready() -> void:
    patrol_origin = global_position.x
    target = get_tree().get_first_node_in_group("player") as Node2D

func _process(delta: float) -> void:
    if not alive:
        return

    visual_time += delta
    hit_flash = maxf(0.0, hit_flash - delta)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    knockback_velocity = move_toward(knockback_velocity, 0.0, 900.0 * delta)

    if not is_instance_valid(target):
        target = get_tree().get_first_node_in_group("player") as Node2D

    var horizontal_distance := INF
    var can_track := false
    if is_instance_valid(target):
        horizontal_distance = absf(target.global_position.x - global_position.x)
        can_track = absf(target.global_position.y - global_position.y) < 100.0 and horizontal_distance <= AGGRO_RANGE

    if attack_lunge > 0.0:
        attack_lunge = maxf(0.0, attack_lunge - delta)
        global_position.x += facing * speed * 3.0 * delta
    elif attack_windup > 0.0:
        attack_windup = maxf(0.0, attack_windup - delta)
        if attack_windup == 0.0:
            attack_lunge = 0.22
            attack_cooldown = 1.15
    elif can_track:
        var direction_to_player := signf(target.global_position.x - global_position.x)
        if direction_to_player != 0.0:
            facing = direction_to_player
        if horizontal_distance <= ATTACK_RANGE and attack_cooldown <= 0.0:
            attack_windup = 0.42
        elif horizontal_distance > 62.0:
            global_position.x += direction_to_player * speed * CHASE_SPEED_MULTIPLIER * delta
    else:
        global_position.x += patrol_direction * speed * delta
        if absf(global_position.x - patrol_origin) > PATROL_RANGE:
            patrol_direction *= -1.0
            facing = patrol_direction

    global_position.x = clampf(global_position.x, patrol_origin - 215.0, patrol_origin + 215.0)
    global_position.x += knockback_velocity * delta
    queue_redraw()

func restore_defeated() -> void:
    health = 0
    alive = false
    hit_flash = 0.0
    attack_cooldown = 0.0
    attack_windup = 0.0
    attack_lunge = 0.0
    knockback_velocity = 0.0
    queue_redraw()

func receive_hit(amount: int = 1) -> void:
    if not alive:
        return
    health = maxi(0, health - amount)
    hit_flash = 0.16
    knockback_velocity = -facing * 150.0
    attack_windup = 0.0
    attack_lunge = 0.0
    if health <= 0:
        alive = false
        died.emit()
    queue_redraw()

func _draw() -> void:
    if not alive:
        draw_circle(Vector2(0, -12), 13.0, Color(0.35, 0.55, 0.48, 0.35))
        return

    var bob := sin(visual_time * 5.2) * 1.8 if attack_windup <= 0.0 and attack_lunge <= 0.0 else 0.0
    var lean := -facing * 0.10 if attack_windup > 0.0 else (facing * 0.16 if attack_lunge > 0.0 else 0.0)
    draw_circle(Vector2(0, 2), 23.0, Color(0.01, 0.02, 0.025, 0.28))
    if attack_windup > 0.0:
        var charge := 1.0 - attack_windup / 0.42
        var warning_alpha := 0.42 + 0.5 * (attack_windup / 0.42)
        draw_arc(Vector2(facing * 15.0, -23.0), 38.0, deg_to_rad(-58), deg_to_rad(58), 18, Color(1.0, 0.42, 0.28, warning_alpha), 4.0, true)
        draw_circle(Vector2(facing * 43.0, -23.0), 4.0 + charge * 3.0, Color(1.0, 0.48, 0.30, warning_alpha))
        draw_line(Vector2(facing * 18.0, 1.0), Vector2(facing * 76.0, 1.0), Color(1.0, 0.38, 0.25, warning_alpha * 0.65), 3.0)
    if attack_lunge > 0.0:
        var lunge_alpha := clampf(attack_lunge / 0.22, 0.0, 1.0)
        draw_line(Vector2(-facing * 12.0, -22.0), Vector2(-facing * 58.0, -22.0), Color(1.0, 0.58, 0.38, lunge_alpha * 0.55), 10.0)
        draw_line(Vector2(-facing * 8.0, -38.0), Vector2(-facing * 42.0, -38.0), Color(1.0, 0.82, 0.64, lunge_alpha * 0.7), 3.0)

    draw_set_transform(Vector2(0, -bob), lean)
    var body_color := Color("e8fff0") if hit_flash > 0.0 else Color("713f4c")
    draw_circle(Vector2(0, -23), 23.0, body_color)
    draw_circle(Vector2(-8, -27), 4.0, Color("f4c4a1"))
    draw_circle(Vector2(8, -27), 4.0, Color("f4c4a1"))
    draw_polygon(PackedVector2Array([Vector2(-17,-7),Vector2(-29,8),Vector2(-5,0)]), PackedColorArray([Color("3a2735")]))
    draw_polygon(PackedVector2Array([Vector2(17,-7),Vector2(29,8),Vector2(5,0)]), PackedColorArray([Color("3a2735")]))
    draw_line(Vector2(-10, -2), Vector2(-13, 7), Color("2b202c"), 4.0)
    draw_line(Vector2(10, -2), Vector2(13, 7), Color("2b202c"), 4.0)
    draw_set_transform(Vector2.ZERO, 0.0)
    for i in range(health):
        draw_circle(Vector2(-12 + i * 12, -59), 3.0, Color("f3b4a5"))
