extends "res://scripts/enemy.gd"
class_name ForestWarden

const MAX_HEALTH := 8
const PHASE_TWO_HEALTH := 4
const ARENA_LIMIT := 235.0

var phase_two := false
var attack_pattern := 0
var arena_origin := 0.0
var stagger_time := 0.0
var activated := false

func activate() -> void:
    activated = true
    attack_cooldown = 0.8
    queue_redraw()

func _ready() -> void:
    health = MAX_HEALTH
    patrol_origin = global_position.x
    arena_origin = global_position.x
    speed = 78.0
    target = get_tree().get_first_node_in_group("player") as Node2D

func _process(delta: float) -> void:
    if not alive or not activated:
        return
    hit_flash = maxf(0.0, hit_flash - delta)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    stagger_time = maxf(0.0, stagger_time - delta)
    knockback_velocity = move_toward(knockback_velocity, 0.0, 1100.0 * delta)
    if not is_instance_valid(target):
        target = get_tree().get_first_node_in_group("player") as Node2D

    phase_two = health <= PHASE_TWO_HEALTH
    var phase_speed := 1.45 if phase_two else 1.0
    var windup_duration := 0.48 if phase_two else 0.72
    var lunge_duration := 0.30 if phase_two else 0.24
    var lunge_speed := (470.0 if phase_two else 370.0) if attack_pattern == 1 else (390.0 if phase_two else 330.0)
    var horizontal_distance := INF
    var can_track := false
    if is_instance_valid(target):
        horizontal_distance = absf(target.global_position.x - global_position.x)
        can_track = absf(target.global_position.y - global_position.y) < 125.0 and horizontal_distance < 520.0

    if stagger_time > 0.0:
        pass
    elif attack_lunge > 0.0:
        attack_lunge = maxf(0.0, attack_lunge - delta)
        global_position.x += facing * lunge_speed * delta
    elif attack_windup > 0.0:
        attack_windup = maxf(0.0, attack_windup - delta)
        if attack_windup <= 0.0:
            attack_lunge = lunge_duration
            attack_cooldown = (1.05 if phase_two else 1.45)
            attack_pattern = (attack_pattern + 1) % 2
    elif can_track:
        var direction_to_player := signf(target.global_position.x - global_position.x)
        if direction_to_player != 0.0:
            facing = direction_to_player
        if horizontal_distance < (165.0 if phase_two else 145.0) and attack_cooldown <= 0.0:
            attack_windup = windup_duration
        elif horizontal_distance > 105.0:
            global_position.x += direction_to_player * speed * phase_speed * delta
    else:
        global_position.x += patrol_direction * speed * 0.45 * delta
        if absf(global_position.x - arena_origin) > 100.0:
            patrol_direction *= -1.0
            facing = patrol_direction

    global_position.x = clampf(global_position.x, arena_origin - ARENA_LIMIT, arena_origin + ARENA_LIMIT)
    global_position.x += knockback_velocity * delta
    queue_redraw()

func restore_defeated() -> void:
    activated = true
    health = 0
    alive = false
    hit_flash = 0.0
    attack_cooldown = 0.0
    attack_windup = 0.0
    attack_lunge = 0.0
    stagger_time = 0.0
    knockback_velocity = 0.0
    queue_redraw()

func receive_boss_hit(amount: int = 1) -> void:
    if not alive or not activated or stagger_time > 0.0:
        return
    health = maxi(0, health - amount)
    hit_flash = 0.18
    stagger_time = 0.12
    knockback_velocity = -facing * 95.0
    attack_windup = 0.0
    attack_lunge = 0.0
    if health <= 0:
        alive = false
        died.emit()
    queue_redraw()

func _draw() -> void:
    if not activated:
        draw_circle(Vector2(0, -30), 34.0, Color(0.28, 0.40, 0.36, 0.55))
        draw_circle(Vector2(0, -78), 8.0, Color(0.45, 0.62, 0.52, 0.35))
        return
    if not alive:
        draw_circle(Vector2(0, -28), 35.0, Color(0.45, 0.82, 0.68, 0.18))
        draw_circle(Vector2(0, -28), 17.0, Color(0.55, 0.94, 0.78, 0.22))
        return

    if attack_windup > 0.0:
        var pulse := 0.45 + 0.45 * sin(Time.get_ticks_msec() / 75.0)
        if attack_pattern == 0:
            draw_arc(Vector2(facing * 18.0, -34.0), 70.0, deg_to_rad(-62), deg_to_rad(62), 24, Color(1.0, 0.30, 0.22, pulse), 7.0, true)
            draw_circle(Vector2(0, -104), 9.0, Color(1.0, 0.34, 0.22, pulse))
        else:
            draw_arc(Vector2(0, -4), 58.0, 0.0, TAU, 28, Color(1.0, 0.55, 0.28, pulse), 6.0, true)
            draw_line(Vector2(-58, -4), Vector2(58, -4), Color(1.0, 0.55, 0.28, pulse), 4.0)
    var shell := Color("e8f0d4") if hit_flash > 0.0 else (Color("7f9272") if phase_two else Color("465d56"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(-40, -4), Vector2(-48, -52), Vector2(-27, -91),
        Vector2(0, -112), Vector2(29, -89), Vector2(48, -45),
        Vector2(39, 0), Vector2(12, -13), Vector2(-18, -12)
    ]), shell)
    draw_polygon(PackedVector2Array([
        Vector2(-31, -72), Vector2(-62, -116), Vector2(-19, -99),
        Vector2(-4, -119), Vector2(5, -92)
    ]), PackedColorArray([Color("273a35")]))
    draw_polygon(PackedVector2Array([
        Vector2(31, -72), Vector2(62, -116), Vector2(19, -99),
        Vector2(4, -119), Vector2(-5, -92)
    ]), PackedColorArray([Color("273a35")]))
    var eye_glow := Color("ff8a65") if phase_two else Color("b9f2d1")
    draw_circle(Vector2(-13, -72), 6.0, eye_glow)
    draw_circle(Vector2(13, -72), 6.0, eye_glow)
    draw_line(Vector2(facing * 25, -35), Vector2(facing * 74, -18), Color("b7c7a4"), 9.0)
    draw_circle(Vector2(0, -28), 13.0, Color(0.12, 0.20, 0.18, 0.9))
