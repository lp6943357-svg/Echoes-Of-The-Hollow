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
var death_fade := 0.0
const STALKER_ART: Texture2D = preload("res://assets/art/characters/echo_stalker.svg")

const PATROL_RANGE := 125.0
const AGGRO_RANGE := 330.0
const CHASE_SPEED_MULTIPLIER := 1.35
const ATTACK_RANGE := 82.0

func _ready() -> void:
    patrol_origin = global_position.x
    target = get_tree().get_first_node_in_group("player") as Node2D

func _process(delta: float) -> void:
    if not alive:
        death_fade = minf(1.0, death_fade + delta * 1.8)
        queue_redraw()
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
    death_fade = 0.0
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
        death_fade = 0.0
        died.emit()
    queue_redraw()

func get_animation_state() -> String:
    if not alive:
        return "death"
    if hit_flash > 0.0:
        return "hurt"
    if attack_lunge > 0.0:
        return "lunge"
    if attack_windup > 0.0:
        return "windup"
    if is_instance_valid(target) and absf(target.global_position.x - global_position.x) < AGGRO_RANGE:
        return "chase"
    return "patrol"

func _draw() -> void:
    if not alive:
        var fade := clampf(death_fade, 0.0, 1.0)
        draw_circle(Vector2(0, -12), 17.0 + fade * 13.0, Color(0.35, 0.75, 0.62, 0.28 * (1.0 - fade)))
        draw_circle(Vector2(0, -26), 4.0 + fade * 8.0, Color(0.62, 1.0, 0.82, 0.38 * (1.0 - fade)))
        return
    var state := get_animation_state()
    var phase := visual_time * 8.5
    var bob := sin(phase) * 2.8 if state == "patrol" or state == "chase" else 0.0
    var body_scale := Vector2.ONE
    var lean := 0.0
    match state:
        "patrol":
            body_scale = Vector2(1.0 + sin(phase) * 0.035, 1.0 - sin(phase) * 0.035)
        "chase":
            body_scale = Vector2(0.96 + absf(sin(phase * 1.5)) * 0.09, 1.03)
            lean = facing * 0.12
        "windup":
            var anticipation := 1.0 - attack_windup / 0.42
            body_scale = Vector2(1.0 + anticipation * 0.14, 1.0 - anticipation * 0.10)
            lean = -facing * (0.10 + anticipation * 0.10)
        "lunge":
            var launch := clampf(attack_lunge / 0.22, 0.0, 1.0)
            body_scale = Vector2(1.18 - launch * 0.08, 0.82 + launch * 0.12)
            lean = facing * 0.22
        "hurt":
            body_scale = Vector2(0.88, 1.08)
            lean = -facing * 0.14
    draw_circle(Vector2(0, 2), 24.0, Color(0.01, 0.02, 0.025, 0.32))
    if attack_windup > 0.0:
        var charge := 1.0 - attack_windup / 0.42
        var warning_alpha := 0.42 + 0.5 * (attack_windup / 0.42)
        draw_arc(Vector2(facing * 15.0, -45.0), 38.0, deg_to_rad(-58), deg_to_rad(58), 18, Color(1.0, 0.42, 0.28, warning_alpha), 4.0, true)
        draw_circle(Vector2(facing * 43.0, -45.0), 4.0 + charge * 3.0, Color(1.0, 0.48, 0.30, warning_alpha))
        draw_line(Vector2(facing * 18.0, 1.0), Vector2(facing * 76.0, 1.0), Color(1.0, 0.38, 0.25, warning_alpha * 0.65), 3.0)
    if attack_lunge > 0.0:
        var alpha := clampf(attack_lunge / 0.22, 0.0, 1.0)
        draw_line(Vector2(-facing * 12.0, -42.0), Vector2(-facing * 58.0, -42.0), Color(1.0, 0.58, 0.38, alpha * 0.55), 10.0)
    draw_set_transform(Vector2(0, -bob), lean, Vector2(-facing * body_scale.x, body_scale.y))
    var tint := Color(1.0, 0.82, 0.72, 1.0) if hit_flash > 0.0 else Color.WHITE
    draw_texture_rect(STALKER_ART, Rect2(-49.0, -92.0, 98.0, 92.0), false, tint)
    draw_set_transform(Vector2.ZERO, 0.0)
    for index in range(health):
        draw_circle(Vector2(-12 + index * 12, -101), 3.0, Color("f3b4a5"))
