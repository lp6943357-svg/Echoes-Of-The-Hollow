extends "res://scripts/enemy.gd"
class_name ForestWarden

const MAX_HEALTH := 8
const WARDEN_ART: Texture2D = preload("res://assets/art/characters/forest_warden.svg")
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
    visual_time += delta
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
            draw_arc(Vector2(facing * 18.0, -75.0), 70.0, deg_to_rad(-62), deg_to_rad(62), 24, Color(1.0, 0.30, 0.22, pulse), 7.0, true)
            draw_circle(Vector2(0, -145), 9.0, Color(1.0, 0.34, 0.22, pulse))
        else:
            draw_arc(Vector2(0, -4), 58.0, 0.0, TAU, 28, Color(1.0, 0.55, 0.28, pulse), 6.0, true)
    var breathe := sin(visual_time * (2.2 if phase_two else 1.35))
    var body_scale := Vector2(1.0 + breathe * 0.025, 1.0 - breathe * 0.025)
    var body_angle := sin(visual_time * 0.8) * 0.018
    var body_offset := Vector2(0.0, sin(visual_time * 1.7) * 2.2)
    if attack_windup > 0.0:
        var anticipation := 1.0 - attack_windup / (0.48 if phase_two else 0.72)
        body_scale += Vector2(anticipation * 0.08, -anticipation * 0.07)
        body_angle -= facing * anticipation * 0.045
    elif attack_lunge > 0.0:
        body_scale = Vector2(1.12, 0.90)
        body_angle = facing * 0.08
    if hit_flash > 0.0:
        body_scale = Vector2(0.94, 1.06)
    var tint := Color(1.0, 0.82, 0.72, 1.0) if hit_flash > 0.0 else Color.WHITE
    if phase_two:
        tint = Color(1.12, 0.84, 0.76, 1.0)
    # The Warden breathes slowly; the core pulses harder after its phase change.
    var core_alpha := 0.28 + 0.18 * (0.5 + 0.5 * sin(visual_time * (5.0 if phase_two else 2.8)))
    draw_circle(Vector2(0, -112) + body_offset, 28.0, Color(0.48, 0.96, 0.76, core_alpha))
    draw_set_transform(body_offset, body_angle, Vector2(-facing * body_scale.x, body_scale.y))
    draw_texture_rect(WARDEN_ART, Rect2(-104.0, -210.0, 208.0, 210.0), false, tint)
    draw_set_transform(Vector2.ZERO, 0.0)
