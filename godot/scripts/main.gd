extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var player: HollowPlayer
var enemy: EchoStalker
var fragment_taken := false
var game_over := false
var contact_cooldown := 0.0
var fragment_counter: Label
var message_label: Label
var health_label: Label
var objective_label: Label
var enemy_health_label: Label
var restart_button: Button
var fragment_area := Rect2(1030, 470, 54, 70)

func _ready() -> void:
    _build_world()
    _spawn_characters()
    _build_hud()
    _build_touch_controls()
    get_viewport().size_changed.connect(queue_redraw)

func _build_world() -> void:
    var ground := StaticBody2D.new()
    ground.position = Vector2(640, 650)
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(1280, 100)
    shape.shape = rectangle
    ground.add_child(shape)
    add_child(ground)

    for platform_data in [
        Vector3(370, 520, 180), Vector3(700, 455, 170), Vector3(980, 535, 150)
    ]:
        var platform := StaticBody2D.new()
        platform.position = Vector2(platform_data.x, platform_data.y)
        var platform_shape := CollisionShape2D.new()
        var platform_rect := RectangleShape2D.new()
        platform_rect.size = Vector2(platform_data.z, 24)
        platform_shape.shape = platform_rect
        platform.add_child(platform_shape)
        add_child(platform)

func _spawn_characters() -> void:
    player = PLAYER_SCENE.instantiate() as HollowPlayer
    player.position = Vector2(120, 570)
    player.attack_requested.connect(_on_player_attack)
    player.health_changed.connect(_on_health_changed)
    player.defeated.connect(_on_player_defeated)
    add_child(player)

    enemy = ENEMY_SCENE.instantiate() as EchoStalker
    enemy.position = Vector2(760, 590)
    enemy.died.connect(_on_enemy_died)
    add_child(enemy)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(24, 20)
    panel.custom_minimum_size = Vector2(330, 92)
    layer.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)
    health_label = Label.new()
    health_label.add_theme_font_size_override("font_size", 22)
    health_label.text = "VIDA  ♥ ♥ ♥"
    column.add_child(health_label)
    objective_label = Label.new()
    objective_label.text = "DERROTE A CRIATURA"
    objective_label.add_theme_font_size_override("font_size", 16)
    column.add_child(objective_label)
    enemy_health_label = Label.new()
    enemy_health_label.text = "CRIATURA  ♥ ♥ ♥"
    enemy_health_label.add_theme_font_size_override("font_size", 16)
    column.add_child(enemy_health_label)

    message_label = Label.new()
    message_label.position = Vector2(450, 28)
    message_label.size = Vector2(400, 42)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.text = "FLORESTA DOS ECOS  ·  CAPÍTULO I"
    message_label.add_theme_font_size_override("font_size", 20)
    layer.add_child(message_label)

    var fragment_text := Label.new()
    fragment_text.position = Vector2(1060, 24)
    fragment_text.text = "ECO  0/1"
    fragment_text.add_theme_font_size_override("font_size", 20)
    layer.add_child(fragment_text)
    fragment_counter = fragment_text

    restart_button = Button.new()
    restart_button.text = "JOGAR NOVAMENTE"
    restart_button.position = Vector2(520, 390)
    restart_button.size = Vector2(240, 64)
    restart_button.visible = false
    restart_button.pressed.connect(func(): get_tree().reload_current_scene())
    layer.add_child(restart_button)

func _build_touch_controls() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 2
    add_child(layer)
    _add_touch_button(layer, "◀", Vector2(28, 590), "left", true)
    _add_touch_button(layer, "▶", Vector2(112, 590), "right", true)
    _add_touch_button(layer, "PULAR", Vector2(1050, 590), "jump", false)
    _add_touch_button(layer, "ESQUIVA", Vector2(920, 590), "dodge", false)
    _add_touch_button(layer, "ATACAR", Vector2(790, 590), "attack", false)

func _add_touch_button(layer: CanvasLayer, caption: String, at: Vector2, action: String, hold: bool) -> void:
    var button := Button.new()
    button.text = caption
    button.position = at
    button.size = Vector2(76, 76) if caption.length() <= 2 else Vector2(112, 76)
    button.add_theme_font_size_override("font_size", 16)
    button.modulate = Color(0.8, 0.92, 0.88, 0.82)
    layer.add_child(button)
    if hold:
        button.button_down.connect(func(): player.set_touch(action, true))
        button.button_up.connect(func(): player.set_touch(action, false))
    elif action == "jump":
        button.pressed.connect(func(): player.set_touch("jump", true))
    elif action == "attack":
        button.pressed.connect(player.request_attack)
    elif action == "dodge":
        button.pressed.connect(player.request_dodge)

func _on_player_attack() -> void:
    if game_over or not is_instance_valid(enemy) or not enemy.alive:
        return
    var reach := 100.0
    if absf(enemy.global_position.x - player.global_position.x) <= reach and absf(enemy.global_position.y - player.global_position.y) < 100.0:
        if signf(enemy.global_position.x - player.global_position.x) == float(player.facing):
            enemy.receive_hit()
        enemy_health_label.text = "CRIATURA  " + "♥ ".repeat(enemy.health) + "♡ ".repeat(3 - enemy.health)

func _on_enemy_died() -> void:
    objective_label.text = "FRAGMENTO DISPONÍVEL — SIGA À DIREITA"
    enemy_health_label.text = "CRIATURA DERROTADA"

func _on_health_changed(current: int, maximum: int) -> void:
    health_label.text = "VIDA  " + "♥ ".repeat(current) + "♡ ".repeat(maximum - current)

func _on_player_defeated() -> void:
    game_over = true
    message_label.text = "VOCÊ CAIU"
    restart_button.visible = true

func _process(delta: float) -> void:
    contact_cooldown = maxf(0.0, contact_cooldown - delta)
    if game_over or not is_instance_valid(player):
        return
    if player.global_position.y > 850:
        player.take_damage(player.health)
        return
    if enemy != null and enemy.alive and contact_cooldown <= 0.0 and player.global_position.distance_to(enemy.global_position) < 48.0:
        player.take_damage()
        contact_cooldown = 0.9
    if fragment_taken:
        return
    if enemy != null and not enemy.alive and fragment_area.has_point(player.global_position):
        fragment_taken = true
        fragment_counter.text = "ECO  1/1"
        objective_label.text = "ECO RECUPERADO — CAPÍTULO CONCLUÍDO"
        message_label.text = "O PRIMEIRO FRAGMENTO DESPERTOU"
        game_over = true
        restart_button.visible = true

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("0b1519"))
    for i in range(9):
        var x := float(i) * 170.0
        draw_colored_polygon(PackedVector2Array([
            Vector2(x - 80, 650), Vector2(x + 25, 290 + (i % 3) * 45),
            Vector2(x + 120, 650)
        ]), Color(0.08, 0.16, 0.17, 0.72))
        draw_line(Vector2(x + 25, 330 + (i % 3) * 45), Vector2(x + 25, 650), Color("263e3c"), 5.0)
    draw_rect(Rect2(0, 650, 1280, 70), Color("202b2b"))
    for i in range(28):
        var x := float(i) * 49.0
        draw_line(Vector2(x, 650), Vector2(x + 12, 632 - float(i % 4) * 5), Color("526451"), 3.0)
    if not fragment_taken and enemy != null and not enemy.alive:
        draw_circle(fragment_area.position + fragment_area.size / 2.0, 20.0, Color(0.56, 0.94, 0.78, 0.22))
        draw_circle(fragment_area.position + fragment_area.size / 2.0, 9.0, Color("a7f3cf"))
