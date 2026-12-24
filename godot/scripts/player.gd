extends CharacterBody2D
class_name HollowPlayer

signal health_changed(current: int, maximum: int)
signal attack_requested(combo_step: int)
signal defeated

const SPEED := 280.0
const JUMP_VELOCITY := -680.0
const GRAVITY := 1500.0
const DODGE_SPEED := 650.0
const DODGE_DURATION := 0.18
const DODGE_COOLDOWN := 0.55
const COYOTE_TIME := 0.11
const JUMP_BUFFER_TIME := 0.12
const ATTACK_BUFFER_TIME := 0.14
const GROUND_ACCELERATION := 2400.0
const AIR_ACCELERATION := 1500.0
const GROUND_DECELERATION := 3000.0
const AIR_DECELERATION := 900.0
const MAX_HEALTH := 3
const WORLD_RIGHT := 2600

var health := MAX_HEALTH
var facing := 1
var dodge_time := 0.0
var dodge_cooldown := 0.0
var coyote_time := 0.0
var jump_buffer_time := 0.0
var attack_cooldown := 0.0
var attack_buffer_time := 0.0
var attack_visual_time := 0.0
var combo_chain_time := 0.0
var combo_step := 0
var invulnerability := 0.0
var touch_left := false
var touch_right := false
var touch_jump := false
var touch_jump_release_pending := false
var follow_camera: Camera2D
var camera_base_offset := Vector2(0, -80)
var camera_shake_time := 0.0
var camera_shake_strength := 0.0
var visual_time := 0.0

func _ready() -> void:
    _configure_inputs()
    _configure_camera()
    add_to_group("player")
    health_changed.emit(health, MAX_HEALTH)

func _configure_camera() -> void:
    follow_camera = Camera2D.new()
    follow_camera.name = "Camera2D"
    follow_camera.position_smoothing_enabled = true
    follow_camera.position_smoothing_speed = 5.0
    follow_camera.offset = camera_base_offset
    follow_camera.limit_left = 0
    follow_camera.limit_top = 0
    follow_camera.limit_right = WORLD_RIGHT
    follow_camera.limit_bottom = 720
    follow_camera.drag_horizontal_enabled = false
    follow_camera.drag_vertical_enabled = false
    add_child(follow_camera)
    follow_camera.make_current()

func _configure_inputs() -> void:
    var key_bindings := {
        "move_left": [KEY_A, KEY_LEFT],
        "move_right": [KEY_D, KEY_RIGHT],
        "jump": [KEY_SPACE, KEY_W, KEY_UP],
        "attack": [KEY_J],
        "dodge": [KEY_SHIFT],
        "pause_game": [KEY_ESCAPE]
    }
    for action in key_bindings:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        for key in key_bindings[action]:
            var event := InputEventKey.new()
            event.keycode = key
            _add_input_event_if_missing(action, event)

    var left_stick_left := InputEventJoypadMotion.new()
    left_stick_left.axis = JOY_AXIS_LEFT_X
    left_stick_left.axis_value = -1.0
    _add_input_event_if_missing("move_left", left_stick_left)

    var left_stick_right := InputEventJoypadMotion.new()
    left_stick_right.axis = JOY_AXIS_LEFT_X
    left_stick_right.axis_value = 1.0
    _add_input_event_if_missing("move_right", left_stick_right)

    _add_joypad_button("jump", JOY_BUTTON_A)
    _add_joypad_button("attack", JOY_BUTTON_X)
    _add_joypad_button("dodge", JOY_BUTTON_B)
    _add_joypad_button("pause_game", JOY_BUTTON_START)

    var dpad_left := InputEventJoypadButton.new()
    dpad_left.button_index = JOY_BUTTON_DPAD_LEFT
    _add_input_event_if_missing("move_left", dpad_left)
    var dpad_right := InputEventJoypadButton.new()
    dpad_right.button_index = JOY_BUTTON_DPAD_RIGHT
    _add_input_event_if_missing("move_right", dpad_right)

func _add_joypad_button(action: String, button_index: JoyButton) -> void:
    var event := InputEventJoypadButton.new()
    event.button_index = button_index
    _add_input_event_if_missing(action, event)

func _add_input_event_if_missing(action: String, event: InputEvent) -> void:
    for existing in InputMap.action_get_events(action):
        if existing.as_text() == event.as_text():
            return
    InputMap.action_add_event(action, event)

func _physics_process(delta: float) -> void:
    visual_time += delta
    _update_camera_shake(delta)
    if health <= 0:
        velocity = Vector2.ZERO
        move_and_slide()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    attack_buffer_time = maxf(0.0, attack_buffer_time - delta)
    attack_visual_time = maxf(0.0, attack_visual_time - delta)
    combo_chain_time = maxf(0.0, combo_chain_time - delta)
    if combo_chain_time <= 0.0 and attack_cooldown <= 0.0:
        combo_step = 0
    invulnerability = maxf(0.0, invulnerability - delta)
    dodge_time = maxf(0.0, dodge_time - delta)
    dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
    jump_buffer_time = maxf(0.0, jump_buffer_time - delta)

    if is_on_floor():
        coyote_time = COYOTE_TIME
    else:
        coyote_time = maxf(0.0, coyote_time - delta)

    var axis := Input.get_axis("move_left", "move_right")
    if touch_left:
        axis -= 1.0
    if touch_right:
        axis += 1.0
    axis = clampf(axis, -1.0, 1.0)

    if axis != 0.0:
        facing = 1 if axis > 0.0 else -1

    if Input.is_action_just_pressed("jump") or touch_jump:
        jump_buffer_time = JUMP_BUFFER_TIME
        touch_jump = false

    if not is_on_floor():
        velocity.y += GRAVITY * delta

    if jump_buffer_time > 0.0 and coyote_time > 0.0:
        velocity.y = JUMP_VELOCITY
        jump_buffer_time = 0.0
        coyote_time = 0.0

    if (Input.is_action_just_released("jump") or touch_jump_release_pending) and velocity.y < 0.0:
        velocity.y *= 0.52
        touch_jump_release_pending = false

    if Input.is_action_just_pressed("dodge"):
        request_dodge()

    if dodge_time > 0.0:
        velocity.x = facing * DODGE_SPEED
    else:
        var acceleration := GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
        var deceleration := GROUND_DECELERATION if is_on_floor() else AIR_DECELERATION
        var target_speed := axis * SPEED
        var rate := acceleration if absf(axis) > 0.01 else deceleration
        velocity.x = move_toward(velocity.x, target_speed, rate * delta)

    if Input.is_action_just_pressed("attack"):
        attack_buffer_time = ATTACK_BUFFER_TIME
    if attack_buffer_time > 0.0 and attack_cooldown <= 0.0:
        request_attack()
        attack_buffer_time = 0.0

    move_and_slide()
    global_position.x = clampf(global_position.x, 20.0, WORLD_RIGHT - 20.0)
    queue_redraw()

func trigger_combat_feedback(strength: float = 2.8) -> void:
    camera_shake_time = maxf(camera_shake_time, 0.14)
    camera_shake_strength = maxf(camera_shake_strength, strength)
    if is_instance_valid(follow_camera):
        _update_camera_shake(0.0)

func _update_camera_shake(delta: float) -> void:
    if not is_instance_valid(follow_camera):
        return
    camera_shake_time = maxf(0.0, camera_shake_time - delta)
    if camera_shake_time <= 0.0:
        camera_shake_strength = 0.0
        follow_camera.offset = camera_base_offset
        return
    var fade := camera_shake_time / 0.24
    var phase := float(Time.get_ticks_msec()) * 0.075
    follow_camera.offset = camera_base_offset + Vector2(
        sin(phase) * camera_shake_strength * fade,
        cos(phase * 1.31) * camera_shake_strength * fade * 0.62
    )

func request_attack() -> void:
    if attack_cooldown > 0.0 or health <= 0:
        return
    if combo_chain_time > 0.0:
        combo_step = (combo_step % 3) + 1
    else:
        combo_step = 1
    var cooldowns := [0.38, 0.42, 0.58]
    attack_cooldown = cooldowns[combo_step - 1]
    combo_chain_time = 0.78
    attack_visual_time = 0.20 if combo_step == 3 else 0.17
    attack_requested.emit(combo_step)
    queue_redraw()

func request_dodge() -> void:
    if dodge_time > 0.0 or dodge_cooldown > 0.0 or health <= 0:
        return
    dodge_time = DODGE_DURATION
    dodge_cooldown = DODGE_COOLDOWN
    var audio_director := get_node_or_null("/root/AudioDirector")
    if is_instance_valid(audio_director):
        audio_director.call("play_dodge")
    invulnerability = 0.3
    velocity.x = facing * DODGE_SPEED

func set_touch(action: String, pressed: bool) -> void:
    match action:
        "left": touch_left = pressed
        "right": touch_right = pressed
        "jump":
            if pressed:
                touch_jump = true
            elif velocity.y < 0.0:
                touch_jump_release_pending = true

func restore_at_checkpoint(spawn_position: Vector2) -> void:
    global_position = spawn_position
    velocity = Vector2.ZERO
    health = MAX_HEALTH
    invulnerability = 1.2
    camera_shake_time = 0.0
    camera_shake_strength = 0.0
    if is_instance_valid(follow_camera):
        follow_camera.offset = camera_base_offset
    dodge_time = 0.0
    dodge_cooldown = 0.0
    coyote_time = 0.0
    jump_buffer_time = 0.0
    attack_cooldown = 0.0
    attack_buffer_time = 0.0
    combo_chain_time = 0.0
    combo_step = 0
    touch_left = false
    touch_right = false
    touch_jump = false
    touch_jump_release_pending = false
    health_changed.emit(health, MAX_HEALTH)
    queue_redraw()

func heal(amount: int = 1) -> void:
    if health <= 0:
        return
    var previous_health := health
    health = mini(MAX_HEALTH, health + amount)
    if health != previous_health:
        health_changed.emit(health, MAX_HEALTH)
        queue_redraw()

func take_damage(amount: int = 1) -> void:
    if invulnerability > 0.0 or health <= 0:
        return
    var previous_health := health
    health = maxi(0, health - amount)
    invulnerability = 0.85
    if health < previous_health:
        camera_shake_time = 0.24
        camera_shake_strength = 9.0
    health_changed.emit(health, MAX_HEALTH)
    if health == 0:
        defeated.emit()

func _draw() -> void:
    var blink := invulnerability > 0.0 and int(Time.get_ticks_msec() / 90) % 2 == 0
    if blink:
        return

    var grounded := is_on_floor()
    var locomotion := clampf(absf(velocity.x) / SPEED, 0.0, 1.0)
    var bob_rate := 11.0 if locomotion > 0.15 else 2.6
    var bob_amount := 2.2 if locomotion > 0.15 else 0.9
    var body_bob := sin(visual_time * bob_rate) * bob_amount
    if not grounded:
        body_bob = -1.5
    var body_lean := clampf(velocity.x / SPEED, -1.0, 1.0) * 0.055
    var cloak_sway := sin(visual_time * 4.8) * 2.5 - clampf(velocity.x / SPEED, -1.0, 1.0) * 8.0

    draw_circle(Vector2(0, 3), 22.0, Color(0.015, 0.025, 0.03, 0.28))
    draw_set_transform(Vector2(0, -body_bob), -body_lean)
    draw_colored_polygon(PackedVector2Array([
        Vector2(-17, -43), Vector2(-23 + cloak_sway * 0.25, -20),
        Vector2(-29 + cloak_sway, 3), Vector2(-7 + cloak_sway * 0.6, -5),
        Vector2(18 + cloak_sway * 0.2, 1), Vector2(21, -24),
        Vector2(13, -48)
    ]), Color("17252c"))
    draw_line(Vector2(-17, -21), Vector2(-23 + cloak_sway, -1), Color(0.35, 0.62, 0.57, 0.7), 2.0)
    if dodge_time > 0.0:
        var trail_alpha := clampf(dodge_time / DODGE_DURATION, 0.0, 1.0)
        draw_line(Vector2(-facing * 12, -26), Vector2(-facing * 74, -26), Color(0.55, 0.96, 0.82, trail_alpha * 0.42), 15.0)
        draw_line(Vector2(-facing * 18, -43), Vector2(-facing * 58, -43), Color(0.78, 1.0, 0.9, trail_alpha * 0.6), 4.0)
    draw_colored_polygon(PackedVector2Array([
        Vector2(-23, -13), Vector2(-18, -48), Vector2(-8, -58),
        Vector2(12, -55), Vector2(22, -34), Vector2(27, 0),
        Vector2(8, -8), Vector2(-12, 2)
    ]), Color("202d35"))
    draw_circle(Vector2(0, -39), 17.0, Color("52636a"))
    draw_circle(Vector2(-6, -42), 3.8, Color("b8f4d2"))
    draw_circle(Vector2(7, -42), 3.8, Color("b8f4d2"))
    draw_line(Vector2(facing * 12, -20), Vector2(facing * 34, -12), Color("b8c8bd"), 5.0)
    if attack_visual_time > 0.0:
        var fade := clampf(attack_visual_time / 0.20, 0.0, 1.0)
        var slash_color := Color(0.72, 1.0, 0.86, fade)
        if combo_step == 1:
            draw_arc(Vector2(facing * 28, -31), 38.0, deg_to_rad(-68.0 if facing > 0 else 112.0), deg_to_rad(68.0 if facing > 0 else 248.0), 18, slash_color, 5.0, true)
            draw_line(Vector2(facing * 18, -22), Vector2(facing * 65, -53), Color(0.82, 1.0, 0.9, fade * 0.8), 3.0)
        elif combo_step == 2:
            draw_arc(Vector2(facing * 22, -38), 43.0, deg_to_rad(-155.0 if facing > 0 else -25.0), deg_to_rad(35.0 if facing > 0 else 205.0), 20, slash_color, 6.0, true)
            draw_line(Vector2(facing * 12, -12), Vector2(facing * 48, -70), Color(0.82, 1.0, 0.9, fade), 4.0)
        else:
            draw_arc(Vector2(facing * 30, -34), 55.0, deg_to_rad(-82.0 if facing > 0 else 98.0), deg_to_rad(82.0 if facing > 0 else 262.0), 24, Color(0.95, 1.0, 0.78, fade), 8.0, true)
            draw_line(Vector2(facing * 8, -8), Vector2(facing * 78, -66), Color(0.95, 1.0, 0.82, fade), 5.0)
    draw_set_transform(Vector2.ZERO, 0.0)
