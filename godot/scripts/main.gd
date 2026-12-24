extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/forest_boss.tscn")
const WORLD_WIDTH := 2600.0
const FLOOR_Y := 650.0
const SAVE_PATH := "user://echoes_save.cfg"
const CHECKPOINT_X := 1650.0

var player: HollowPlayer
var enemy: EchoStalker
var enemy_guardian: EchoStalker
var forest_boss: ForestWarden
var fragment_taken := false
var saved_enemy_defeated := false
var saved_guardian_defeated := false
var saved_boss_defeated := false
var saved_fragment_taken := false
var saved_motes_collected := [false, false]
var checkpoint_position := Vector2(120, 570)
var checkpoint_activated := false
var game_over := false
var contact_cooldown := 0.0
var fragment_counter: Label
var message_label: Label
var health_label: Label
var objective_label: Label
var enemy_health_label: Label
var boss_health_label: Label
var checkpoint_label: Label
var combo_label: Label
var combo_display_time := 0.0
var restart_button: Button
var pause_button: Button
var pause_panel: PanelContainer
var touch_controls_root: Node2D
var touch_control_buttons: Dictionary = {}
var audio_director: Node
var observed_boss_phase_two := false
var fragment_area := Rect2(2440, 520, 54, 70)
var healing_motes: Array[Rect2] = [Rect2(850, 555, 30, 42), Rect2(1900, 555, 30, 42)]
var motes_collected := {0: false, 1: false}
var memory_shards: Array[Rect2] = [Rect2(356, 494, 28, 28), Rect2(1036, 274, 28, 28), Rect2(1446, 364, 28, 28)]
var memory_shards_found := [false, false, false]
var memory_lore := [
    "A FLORESTA LEMBRA DO PRIMEIRO GUARDIÃO.",
    "AS RAÍZES GUARDAM NOMES QUE O MUNDO ESQUECEU.",
    "QUANDO O ÚLTIMO SINO SILENCIAR, O CAMINHO SE ABRIRÁ."
]
var memory_counter: Label
var thorn_zones: Array[Rect2] = [Rect2(590, 610, 90, 42), Rect2(1190, 610, 90, 42), Rect2(1710, 610, 90, 42)]

func _ready() -> void:
    audio_director = get_node_or_null("/root/AudioDirector")
    if is_instance_valid(audio_director):
        audio_director.call("start_ambience")
        audio_director.call("start_music")
    process_mode = Node.PROCESS_MODE_ALWAYS
    _load_checkpoint()
    _load_memory_shards()
    _load_combat_progress()
    _load_world_progress()
    _build_world()
    _build_hud()
    checkpoint_label.text = "MARCO  ATIVADO" if checkpoint_activated else "MARCO  NÃO ATIVADO"
    _spawn_characters()
    _build_touch_controls()
    get_viewport().size_changed.connect(_on_viewport_resized)
    queue_redraw()

func _build_world() -> void:
    _build_parallax()

    var ground := StaticBody2D.new()
    ground.position = Vector2(WORLD_WIDTH / 2.0, FLOOR_Y + 50.0)
    var shape := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = Vector2(WORLD_WIDTH, 100)
    shape.shape = rectangle
    ground.add_child(shape)
    add_child(ground)

    var platforms := [
        Vector3(370, 520, 180), Vector3(700, 455, 170),
        Vector3(865, 355, 130), Vector3(980, 535, 150),
        Vector3(1050, 300, 130), Vector3(1270, 500, 190),
        Vector3(1460, 390, 140), Vector3(1580, 470, 180),
        Vector3(1880, 440, 180), Vector3(2180, 520, 190)
    ]
    for platform_data in platforms:
        var platform := StaticBody2D.new()
        platform.position = Vector2(platform_data.x, platform_data.y)
        var platform_shape := CollisionShape2D.new()
        var platform_rect := RectangleShape2D.new()
        platform_rect.size = Vector2(platform_data.z, 24)
        platform_shape.shape = platform_rect
        platform.add_child(platform_shape)
        add_child(platform)


func _build_parallax() -> void:
    var background := ParallaxBackground.new()
    background.name = "ParallaxBackground"
    background.scroll_ignore_camera_zoom = true
    background.layer = -10
    add_child(background)

    var distant_layer := ParallaxLayer.new()
    distant_layer.motion_scale = Vector2(0.16, 1.0)
    background.add_child(distant_layer)
    var distant_shapes := [
        PackedVector2Array([Vector2(0, 650), Vector2(210, 310), Vector2(430, 650)]),
        PackedVector2Array([Vector2(330, 650), Vector2(620, 250), Vector2(930, 650)]),
        PackedVector2Array([Vector2(820, 650), Vector2(1110, 330), Vector2(1390, 650)]),
        PackedVector2Array([Vector2(1300, 650), Vector2(1630, 270), Vector2(1950, 650)]),
        PackedVector2Array([Vector2(1850, 650), Vector2(2150, 315), Vector2(2450, 650)]),
        PackedVector2Array([Vector2(2250, 650), Vector2(2500, 260), Vector2(2750, 650)])
    ]
    for points in distant_shapes:
        var mountain := Polygon2D.new()
        mountain.polygon = points
        mountain.color = Color("142326")
        distant_layer.add_child(mountain)

    var near_layer := ParallaxLayer.new()
    near_layer.motion_scale = Vector2(0.38, 1.0)
    background.add_child(near_layer)
    for i in range(14):
        var x := float(i) * 205.0 - 60.0
        var trunk := Polygon2D.new()
        trunk.polygon = PackedVector2Array([
            Vector2(x, 650), Vector2(x + 34, 650),
            Vector2(x + 25, 365 + float(i % 3) * 35),
            Vector2(x + 10, 350 + float(i % 3) * 35)
        ])
        trunk.color = Color("1b302e")
        near_layer.add_child(trunk)
        var canopy := Polygon2D.new()
        canopy.polygon = PackedVector2Array([
            Vector2(x - 72, 410), Vector2(x + 17, 245 + float(i % 3) * 30),
            Vector2(x + 104, 410)
        ])
        canopy.color = Color("203b35")
        near_layer.add_child(canopy)

    var mist_layer := ParallaxLayer.new()
    mist_layer.motion_scale = Vector2(0.58, 1.0)
    background.add_child(mist_layer)
    for i in range(9):
        var mist := Polygon2D.new()
        var x := float(i) * 330.0
        mist.polygon = PackedVector2Array([
            Vector2(x, 585), Vector2(x + 95, 550),
            Vector2(x + 220, 562), Vector2(x + 310, 590),
            Vector2(x + 190, 605), Vector2(x + 65, 600)
        ])
        mist.color = Color(0.42, 0.72, 0.65, 0.055)
        mist_layer.add_child(mist)

func _spawn_characters() -> void:
    player = PLAYER_SCENE.instantiate() as HollowPlayer
    player.process_mode = Node.PROCESS_MODE_PAUSABLE
    player.position = checkpoint_position
    player.attack_requested.connect(_on_player_attack)
    player.health_changed.connect(_on_health_changed)
    player.defeated.connect(_on_player_defeated)
    add_child(player)

    enemy = ENEMY_SCENE.instantiate() as EchoStalker
    enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
    enemy.position = Vector2(1280, 590)
    enemy.died.connect(_on_enemy_died)
    add_child(enemy)

    enemy_guardian = ENEMY_SCENE.instantiate() as EchoStalker
    enemy_guardian.process_mode = Node.PROCESS_MODE_PAUSABLE
    enemy_guardian.position = Vector2(2040, 590)
    enemy_guardian.speed = 72.0
    enemy_guardian.died.connect(_on_enemy_died)
    add_child(enemy_guardian)

    forest_boss = BOSS_SCENE.instantiate() as ForestWarden
    forest_boss.process_mode = Node.PROCESS_MODE_PAUSABLE
    forest_boss.position = Vector2(2310, 590)
    forest_boss.died.connect(_on_boss_died)
    add_child(forest_boss)

    # Restore defeated encounters so leaving the game never resets chapter combat.
    if saved_enemy_defeated:
        enemy.restore_defeated()
    if saved_guardian_defeated:
        enemy_guardian.restore_defeated()
    if saved_enemy_defeated and saved_guardian_defeated:
        forest_boss.activate()
    if saved_boss_defeated:
        forest_boss.restore_defeated()
    _update_enemy_hud()
    if saved_boss_defeated:
        objective_label.text = "GUARDIÃO DERROTADO — RECUPERE O FRAGMENTO"
        message_label.text = "O CORAÇÃO DA FLORESTA SILENCIOU"
    elif saved_enemy_defeated and saved_guardian_defeated:
        objective_label.text = "O GUARDIÃO DESPERTOU — PREPARE-SE"
    elif saved_enemy_defeated or saved_guardian_defeated:
        objective_label.text = "UM VIGIA CAIU — RESTA OUTRO"
    if fragment_taken:
        game_over = true
        objective_label.text = "ECO RECUPERADO — CAPÍTULO CONCLUÍDO"
        message_label.text = "O PRIMEIRO FRAGMENTO DESPERTOU"
        restart_button.visible = true

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)

    var panel := PanelContainer.new()
    panel.position = Vector2(24, 20)
    panel.custom_minimum_size = Vector2(330, 92)
    root.add_child(panel)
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
    enemy_health_label.text = "VIGIAS  ♥ ♥ ♥  /  ♥ ♥ ♥"
    enemy_health_label.add_theme_font_size_override("font_size", 16)
    column.add_child(enemy_health_label)
    boss_health_label = Label.new()
    boss_health_label.text = "GUARDIÃO  ♥ ♥ ♥ ♥ ♥ ♥ ♥ ♥"
    boss_health_label.add_theme_font_size_override("font_size", 16)
    column.add_child(boss_health_label)
    checkpoint_label = Label.new()
    checkpoint_label.text = "MARCO  NÃO ATIVADO"
    checkpoint_label.add_theme_font_size_override("font_size", 14)
    column.add_child(checkpoint_label)

    message_label = Label.new()
    message_label.anchor_left = 0.5
    message_label.anchor_right = 0.5
    message_label.offset_left = -230
    message_label.offset_right = 230
    message_label.offset_top = 24
    message_label.offset_bottom = 62
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.text = "FLORESTA DOS ECOS  ·  CAPÍTULO I"
    message_label.add_theme_font_size_override("font_size", 20)
    root.add_child(message_label)

    combo_label = Label.new()
    combo_label.anchor_left = 0.5
    combo_label.anchor_right = 0.5
    combo_label.offset_left = -130
    combo_label.offset_right = 130
    combo_label.offset_top = 78
    combo_label.offset_bottom = 110
    combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    combo_label.add_theme_font_size_override("font_size", 18)
    combo_label.text = ""
    root.add_child(combo_label)

    memory_counter = Label.new()
    memory_counter.anchor_left = 1.0
    memory_counter.anchor_right = 1.0
    memory_counter.offset_left = -190
    memory_counter.offset_right = -24
    memory_counter.offset_top = 58
    memory_counter.offset_bottom = 88
    memory_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    memory_counter.text = "MEMÓRIA  " + str(memory_shards_found.count(true)) + "/3"
    memory_counter.add_theme_font_size_override("font_size", 16)
    root.add_child(memory_counter)

    fragment_counter = Label.new()
    fragment_counter.anchor_left = 1.0
    fragment_counter.anchor_right = 1.0
    fragment_counter.offset_left = -150
    fragment_counter.offset_right = -24
    fragment_counter.offset_top = 24
    fragment_counter.offset_bottom = 58
    fragment_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    fragment_counter.text = "ECO  1/1" if fragment_taken else "ECO  0/1"
    fragment_counter.add_theme_font_size_override("font_size", 20)
    root.add_child(fragment_counter)

    restart_button = Button.new()
    restart_button.text = "JOGAR NOVAMENTE"
    restart_button.anchor_left = 0.5
    restart_button.anchor_right = 0.5
    restart_button.anchor_top = 0.5
    restart_button.anchor_bottom = 0.5
    restart_button.offset_left = -120
    restart_button.offset_right = 120
    restart_button.offset_top = -32
    restart_button.offset_bottom = 32
    restart_button.visible = false
    restart_button.pressed.connect(func(): get_tree().reload_current_scene())
    root.add_child(restart_button)

    pause_button = Button.new()
    pause_button.text = "Ⅱ"
    pause_button.anchor_left = 1.0
    pause_button.anchor_right = 1.0
    pause_button.offset_left = -76
    pause_button.offset_right = -24
    pause_button.offset_top = 98
    pause_button.offset_bottom = 150
    pause_button.add_theme_font_size_override("font_size", 24)
    pause_button.pressed.connect(_toggle_pause)
    root.add_child(pause_button)

    pause_panel = PanelContainer.new()
    pause_panel.anchor_left = 0.5
    pause_panel.anchor_right = 0.5
    pause_panel.anchor_top = 0.5
    pause_panel.anchor_bottom = 0.5
    pause_panel.offset_left = -205
    pause_panel.offset_right = 205
    pause_panel.offset_top = -185
    pause_panel.offset_bottom = 185
    pause_panel.visible = false
    root.add_child(pause_panel)

    var pause_column := VBoxContainer.new()
    pause_column.add_theme_constant_override("separation", 14)
    pause_panel.add_child(pause_column)
    var pause_title := Label.new()
    pause_title.text = "JOGO PAUSADO"
    pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_title.add_theme_font_size_override("font_size", 24)
    pause_column.add_child(pause_title)
    var resume_button := Button.new()
    resume_button.text = "CONTINUAR"
    resume_button.pressed.connect(_toggle_pause)
    pause_column.add_child(resume_button)
    _add_audio_slider(pause_column, "VOLUME GERAL", "master", "set_master_volume")
    _add_audio_slider(pause_column, "MÚSICA", "music", "set_music_volume")
    _add_audio_slider(pause_column, "AMBIÊNCIA", "ambience", "set_ambience_volume")
    _add_audio_slider(pause_column, "EFEITOS", "sfx", "set_sfx_volume")
    var pause_restart := Button.new()
    pause_restart.text = "RECOMEÇAR REGIÃO"
    pause_restart.pressed.connect(func():
        get_tree().paused = false
        get_tree().reload_current_scene()
    )
    pause_column.add_child(pause_restart)

func _add_audio_slider(parent: VBoxContainer, caption: String, category: String, setter_method: String) -> void:
    if not is_instance_valid(audio_director):
        return
    var row := VBoxContainer.new()
    row.add_theme_constant_override("separation", 2)
    var title := Label.new()
    title.text = caption
    title.add_theme_font_size_override("font_size", 13)
    row.add_child(title)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.05
    slider.custom_minimum_size = Vector2(280, 20)
    slider.value = float(audio_director.call("get_volume", category))
    slider.value_changed.connect(func(value: float):
        audio_director.call(setter_method, value)
    )
    row.add_child(slider)
    parent.add_child(row)

func _toggle_pause() -> void:
    if game_over:
        return
    var should_pause := not get_tree().paused
    get_tree().paused = should_pause
    pause_panel.visible = should_pause
    pause_button.text = "▶" if should_pause else "Ⅱ"

func _build_touch_controls() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 2
    layer.name = "TouchControls"
    add_child(layer)
    touch_controls_root = Node2D.new()
    touch_controls_root.name = "TouchControlsRoot"
    layer.add_child(touch_controls_root)

    _add_touch_button("◀", "move_left")
    _add_touch_button("▶", "move_right")
    _add_touch_button("ATACAR", "attack")
    _add_touch_button("ESQUIVA", "dodge")
    _add_touch_button("PULAR", "jump")
    _layout_touch_controls()

func _add_touch_button(caption: String, action: String) -> void:
    var button := TouchScreenButton.new()
    button.name = action
    button.action = action
    button.passby_press = true
    var hit_area := CircleShape2D.new()
    hit_area.radius = 49.0
    button.shape = hit_area

    var visual := Polygon2D.new()
    var points := PackedVector2Array()
    for point_index in range(32):
        var angle := TAU * float(point_index) / 32.0
        points.append(Vector2(cos(angle), sin(angle)) * 49.0)
    visual.polygon = points
    visual.color = Color(0.12, 0.22, 0.22, 0.72)
    button.add_child(visual)
    button.pressed.connect(_set_touch_button_state.bind(visual, true))
    button.released.connect(_set_touch_button_state.bind(visual, false))

    var outline := Line2D.new()
    outline.width = 3.0
    outline.default_color = Color(0.58, 0.88, 0.76, 0.9)
    outline.points = points + PackedVector2Array([points[0]])
    button.add_child(outline)

    var label := Label.new()
    label.text = caption
    label.position = Vector2(-48, -15)
    label.size = Vector2(96, 30)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 14 if caption.length() > 2 else 22)
    label.add_theme_color_override("font_color", Color("e4fff1"))
    button.add_child(label)
    touch_controls_root.add_child(button)
    touch_control_buttons[action] = button

func _set_touch_button_state(visual: Polygon2D, pressed: bool) -> void:
    if not is_instance_valid(visual):
        return
    visual.color = Color(0.25, 0.52, 0.42, 0.92) if pressed else Color(0.12, 0.22, 0.22, 0.72)
    visual.scale = Vector2.ONE * (1.08 if pressed else 1.0)

func _layout_touch_controls() -> void:
    if not is_instance_valid(touch_controls_root):
        return
    var viewport_size := get_viewport_rect().size
    var bottom := viewport_size.y - 88.0
    var positions := {
        "move_left": Vector2(72.0, bottom),
        "move_right": Vector2(184.0, bottom),
        "attack": Vector2(viewport_size.x - 280.0, bottom),
        "dodge": Vector2(viewport_size.x - 168.0, bottom),
        "jump": Vector2(viewport_size.x - 56.0, bottom)
    }
    for action in positions:
        var button: TouchScreenButton = touch_control_buttons.get(action)
        if is_instance_valid(button):
            button.position = positions[action]

func _resolve_lunge_contact(target: EchoStalker) -> bool:
    if contact_cooldown > 0.0 or not is_instance_valid(target):
        return false
    if not target.alive or target.attack_lunge <= 0.0:
        return false
    if player.global_position.distance_to(target.global_position) >= 58.0:
        return false

    if player.dodge_time > 0.0:
        _play_audio("play_perfect_dodge")
        player.combo_chain_time = maxf(player.combo_chain_time, 0.58)
        player.attack_cooldown = minf(player.attack_cooldown, 0.12)
        combo_display_time = 0.85
        combo_label.text = "ESQUIVA PERFEITA"
        message_label.text = "O INIMIGO FICOU EXPOSTO — ATAQUE!"
        contact_cooldown = 0.55
        return true

    var previous_health := player.health
    player.take_damage()
    if player.health < previous_health:
        _play_audio("play_damage")
        player.velocity.x = signf(player.global_position.x - target.global_position.x) * 260.0
        player.velocity.y = -175.0
    contact_cooldown = 0.9
    return true


func _play_audio(method_name: String) -> void:
    if is_instance_valid(audio_director) and audio_director.has_method(method_name):
        audio_director.call(method_name)

func _on_viewport_resized() -> void:
    _layout_touch_controls()
    queue_redraw()

func _on_player_attack(combo_step: int) -> void:
    if game_over:
        return
    combo_display_time = 0.9
    combo_label.text = "CORTE I" if combo_step == 1 else ("CORTE II" if combo_step == 2 else "FINALIZADOR")
    if is_instance_valid(audio_director):
        audio_director.call("play_attack", combo_step)
    var reach := 135.0 if combo_step == 3 else 100.0
    var damage := 2 if combo_step == 3 else 1
    for target in [enemy, enemy_guardian, forest_boss]:
        if not is_instance_valid(target) or not target.alive:
            continue
        if target == forest_boss and (enemy.alive or enemy_guardian.alive):
            continue
        if absf(target.global_position.x - player.global_position.x) <= reach and absf(target.global_position.y - player.global_position.y) < 100.0:
            if signf(target.global_position.x - player.global_position.x) == float(player.facing):
                var health_before: int = int(target.health)
                if target == forest_boss:
                    forest_boss.receive_boss_hit(damage)
                else:
                    target.receive_hit(damage)
                if target.health < health_before:
                    _play_audio("play_hit_confirm")
                    player.trigger_combat_feedback(4.2 if combo_step == 3 else 2.6)
    _update_enemy_hud()

func _update_enemy_hud() -> void:
    var first := "♥ ".repeat(enemy.health) + "♡ ".repeat(3 - enemy.health) if enemy.alive else "DERROTADO"
    var second := "♥ ".repeat(enemy_guardian.health) + "♡ ".repeat(3 - enemy_guardian.health) if enemy_guardian.alive else "DERROTADO"
    enemy_health_label.text = "VIGIAS  " + first + " / " + second
    boss_health_label.text = "GUARDIÃO  " + ("♥ ".repeat(forest_boss.health) + "♡ ".repeat(forest_boss.MAX_HEALTH - forest_boss.health) if forest_boss.alive else "DERROTADO")

func _on_enemy_died() -> void:
    saved_enemy_defeated = not enemy.alive
    saved_guardian_defeated = not enemy_guardian.alive
    _save_combat_progress()
    _update_enemy_hud()
    if not enemy.alive and not enemy_guardian.alive:
        forest_boss.activate()
        _play_audio("play_boss_awaken")
        objective_label.text = "O GUARDIÃO DESPERTOU — PREPARE-SE"
        message_label.text = "UMA PRESENÇA ANTIGA SE ERGUE"
    elif not enemy.alive or not enemy_guardian.alive:
        objective_label.text = "UM VIGIA CAIU — RESTA OUTRO"

func _all_enemies_defeated() -> bool:
    return is_instance_valid(enemy) and is_instance_valid(enemy_guardian) and is_instance_valid(forest_boss) and not enemy.alive and not enemy_guardian.alive and not forest_boss.alive

func _on_boss_died() -> void:
    _play_audio("play_boss_defeat")
    saved_boss_defeated = true
    _save_combat_progress()
    _update_enemy_hud()
    objective_label.text = "GUARDIÃO DERROTADO — RECUPERE O FRAGMENTO"
    message_label.text = "O CORAÇÃO DA FLORESTA SILENCIOU"


func _on_health_changed(current: int, maximum: int) -> void:
    health_label.text = "VIDA  " + "♥ ".repeat(current) + "♡ ".repeat(maximum - current)

func _on_player_defeated() -> void:
    game_over = true
    message_label.text = "VOCÊ CAIU — RETORNANDO AO MARCO"
    await get_tree().create_timer(0.8).timeout
    if not is_instance_valid(player) or fragment_taken:
        return
    player.restore_at_checkpoint(checkpoint_position)
    contact_cooldown = 1.0
    game_over = false
    message_label.text = "A FLORESTA AINDA GUARDA SEUS ECOS"


func _load_combat_progress() -> void:
    var save := ConfigFile.new()
    if save.load(SAVE_PATH) != OK:
        return
    saved_enemy_defeated = bool(save.get_value("combat", "first_sentry_defeated", false))
    saved_guardian_defeated = bool(save.get_value("combat", "second_sentry_defeated", false))
    saved_boss_defeated = bool(save.get_value("combat", "forest_warden_defeated", false))

func _save_combat_progress() -> void:
    var save := ConfigFile.new()
    save.load(SAVE_PATH)
    save.set_value("combat", "first_sentry_defeated", saved_enemy_defeated)
    save.set_value("combat", "second_sentry_defeated", saved_guardian_defeated)
    save.set_value("combat", "forest_warden_defeated", saved_boss_defeated)
    save.save(SAVE_PATH)

func _load_world_progress() -> void:
    var save := ConfigFile.new()
    if save.load(SAVE_PATH) != OK:
        return
    saved_fragment_taken = bool(save.get_value("progress", "forest_fragment_taken", false))
    for index in range(saved_motes_collected.size()):
        saved_motes_collected[index] = bool(save.get_value("progress", "healing_mote_" + str(index), false))
    fragment_taken = saved_fragment_taken
    for index in range(saved_motes_collected.size()):
        motes_collected[index] = saved_motes_collected[index]

func _save_world_progress() -> void:
    var save := ConfigFile.new()
    save.load(SAVE_PATH)
    save.set_value("progress", "forest_fragment_taken", fragment_taken)
    for index in range(saved_motes_collected.size()):
        saved_motes_collected[index] = bool(motes_collected[index])
        save.set_value("progress", "healing_mote_" + str(index), saved_motes_collected[index])
    var result := save.save(SAVE_PATH)
    if result != OK:
        push_warning("Could not save forest world progress: " + error_string(result))

func _load_memory_shards() -> void:
    var save := ConfigFile.new()
    if save.load(SAVE_PATH) != OK:
        return
    for index in range(memory_shards_found.size()):
        memory_shards_found[index] = bool(save.get_value("memories", "shard_" + str(index), false))

func _save_memory_shards() -> void:
    var save := ConfigFile.new()
    save.load(SAVE_PATH)
    for index in range(memory_shards_found.size()):
        save.set_value("memories", "shard_" + str(index), memory_shards_found[index])
    save.save(SAVE_PATH)

func _load_checkpoint() -> void:
    var save := ConfigFile.new()
    if save.load(SAVE_PATH) == OK:
        checkpoint_position.x = clampf(float(save.get_value("progress", "checkpoint_x", 120.0)), 120.0, CHECKPOINT_X)
        checkpoint_activated = checkpoint_position.x >= CHECKPOINT_X
    if is_instance_valid(checkpoint_label):
        checkpoint_label.text = "MARCO  ATIVADO" if checkpoint_activated else "MARCO  NÃO ATIVADO"

func _activate_checkpoint() -> void:
    checkpoint_activated = true
    checkpoint_position = Vector2(CHECKPOINT_X, 570)
    var save := ConfigFile.new()
    save.load(SAVE_PATH)
    save.set_value("progress", "checkpoint_x", checkpoint_position.x)
    var result := save.save(SAVE_PATH)
    checkpoint_label.text = "MARCO  ATIVADO" if result == OK else "MARCO  ATIVO (SEM SALVAR)"
    message_label.text = "MARCO DE MEMÓRIA DESBLOQUEADO"
    queue_redraw()

func _process(delta: float) -> void:
    if Input.is_action_just_pressed("pause_game"):
        _toggle_pause()
        return
    if get_tree().paused:
        return
    contact_cooldown = maxf(0.0, contact_cooldown - delta)
    combo_display_time = maxf(0.0, combo_display_time - delta)
    if combo_display_time <= 0.0 and is_instance_valid(combo_label):
        combo_label.text = ""
    if game_over or not is_instance_valid(player):
        return
    if is_instance_valid(forest_boss) and forest_boss.phase_two and not observed_boss_phase_two:
        observed_boss_phase_two = true
        _play_audio("play_boss_phase_change")
    if not checkpoint_activated and player.global_position.x >= CHECKPOINT_X:
        _activate_checkpoint()
    if player.global_position.y > 850:
        # Falling out of the world is a guaranteed defeat, not a normal hit.
        # Clear hit invulnerability so the death/respawn flow cannot be bypassed.
        player.invulnerability = 0.0
        player.take_damage(player.health)
        return
    if contact_cooldown <= 0.0:
        for target in [enemy, enemy_guardian, forest_boss]:
            if _resolve_lunge_contact(target):
                break
    if contact_cooldown <= 0.0:
        for thorn_zone in thorn_zones:
            if thorn_zone.has_point(player.global_position):
                var previous_health := player.health
                player.take_damage()
                if player.health < previous_health:
                    _play_audio("play_damage")
                    var hazard_center := thorn_zone.get_center().x
                    player.velocity.x = signf(player.global_position.x - hazard_center) * 300.0
                    player.velocity.y = -220.0
                    message_label.text = "ESPINHOS DA FLORESTA — CUIDADO"
                    contact_cooldown = 0.9
                break
    for shard_index in range(memory_shards.size()):
        if memory_shards_found[shard_index]:
            continue
        if memory_shards[shard_index].has_point(player.global_position):
            memory_shards_found[shard_index] = true
            _save_memory_shards()
            var found_count := memory_shards_found.count(true)
            memory_counter.text = "MEMÓRIA  " + str(found_count) + "/3"
            message_label.text = memory_lore[shard_index]
            _play_audio("play_memory_shard")
            queue_redraw()
    for mote_index in range(healing_motes.size()):
        if motes_collected[mote_index]:
            continue
        if healing_motes[mote_index].has_point(player.global_position):
            motes_collected[mote_index] = true
            _save_world_progress()
            var old_health := player.health
            player.heal(1)
            if player.health > old_health:
                _play_audio("play_healing_pickup")
            message_label.text = "ECO RESTAURADO — VIDA RECUPERADA" if player.health > old_health else "ECO RESTAURADO — VIDA COMPLETA"
            queue_redraw()
    if fragment_taken:
        return
    if _all_enemies_defeated() and fragment_area.has_point(player.global_position):
        fragment_taken = true
        _save_world_progress()
        fragment_counter.text = "ECO  1/1"
        objective_label.text = "ECO RECUPERADO — CAPÍTULO CONCLUÍDO"
        message_label.text = "O PRIMEIRO FRAGMENTO DESPERTOU"
        game_over = true
        restart_button.visible = true
        queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(0, 0, WORLD_WIDTH, 720), Color("0b1519"))
    for i in range(34):
        var x := float(i) * 79.0 + float((i * 37) % 29)
        var y := 110.0 + float((i * 53) % 280)
        var twinkle := 0.25 + 0.25 * sin(Time.get_ticks_msec() / 470.0 + float(i))
        draw_circle(Vector2(x, y), 1.5 if i % 4 else 2.2, Color(0.65, 0.88, 0.76, twinkle))
    draw_rect(Rect2(0, FLOOR_Y, WORLD_WIDTH, 70), Color("202b2b"))
    for thorn_zone in thorn_zones:
        var thorn_base := thorn_zone.position.x
        for spike_index in range(6):
            var spike_x := thorn_base + float(spike_index) * 15.0
            draw_colored_polygon(PackedVector2Array([
                Vector2(spike_x, FLOOR_Y + 2), Vector2(spike_x + 7.0, FLOOR_Y - 24),
                Vector2(spike_x + 14.0, FLOOR_Y + 2)
            ]), Color("718879"))
        draw_line(Vector2(thorn_base - 4, FLOOR_Y + 3), Vector2(thorn_base + thorn_zone.size.x + 4, FLOOR_Y + 3), Color("b1c6a5"), 2.0)
    for i in range(58):
        var x := float(i) * 46.0
        draw_line(Vector2(x, FLOOR_Y), Vector2(x + 12, FLOOR_Y - 18 - float(i % 4) * 5), Color("526451"), 3.0)
    for perch in [Vector2(370, 520), Vector2(1050, 300), Vector2(1460, 390)]:
        draw_circle(Vector2(perch.x, perch.y - 18), 17.0, Color(0.52, 0.92, 0.78, 0.10))
        draw_line(Vector2(perch.x - 28, perch.y - 12), Vector2(perch.x + 28, perch.y - 12), Color(0.55, 0.88, 0.72, 0.34), 2.0)
    for i in range(7):
        var plant_x := 155.0 + float(i) * 365.0
        var plant_height := 16.0 + float(i % 3) * 6.0
        draw_line(Vector2(plant_x, FLOOR_Y + 1), Vector2(plant_x - 7, FLOOR_Y - plant_height), Color("536f60"), 3.0)
        draw_line(Vector2(plant_x, FLOOR_Y + 1), Vector2(plant_x + 9, FLOOR_Y - plant_height - 5), Color("6c8a70"), 3.0)
        draw_circle(Vector2(plant_x + 15, FLOOR_Y - 12), 5.0, Color("a4d4ad"))
        draw_circle(Vector2(plant_x + 15, FLOOR_Y - 12), 2.0, Color("d7f5c9"))
    draw_line(Vector2(CHECKPOINT_X - 32, 650), Vector2(CHECKPOINT_X - 32, 555), Color("536f60"), 7.0)
    draw_line(Vector2(CHECKPOINT_X + 32, 650), Vector2(CHECKPOINT_X + 32, 555), Color("536f60"), 7.0)
    draw_arc(Vector2(CHECKPOINT_X, 557), 32.0, PI, TAU, 18, Color("8aa99a"), 5.0, true)
    draw_line(Vector2(CHECKPOINT_X, 650), Vector2(CHECKPOINT_X, 555), Color(0.42, 0.86, 0.72, 0.75), 4.0)
    draw_circle(Vector2(CHECKPOINT_X, 548), 13.0, Color(0.48, 0.96, 0.78, 0.2))
    draw_circle(Vector2(CHECKPOINT_X, 548), 6.0, Color("a7f3cf") if checkpoint_activated else Color("526b65"))
    for landmark_x in [850.0, 1680.0, 2350.0]:
        draw_circle(Vector2(landmark_x, 610), 5.0, Color(0.55, 0.82, 0.72, 0.25))
    for shard_index in range(memory_shards.size()):
        if memory_shards_found[shard_index]:
            continue
        var shard_center: Vector2 = memory_shards[shard_index].position + memory_shards[shard_index].size / 2.0
        var shard_pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() / 210.0 + float(shard_index) * 1.7)
        draw_circle(shard_center, 20.0 * shard_pulse, Color(0.58, 0.78, 1.0, 0.13))
        draw_colored_polygon(PackedVector2Array([shard_center + Vector2(0, -15), shard_center + Vector2(10, 0), shard_center + Vector2(0, 15), shard_center + Vector2(-10, 0)]), Color("a9d9ff"))
        draw_line(shard_center + Vector2(0, -9), shard_center + Vector2(0, 9), Color(0.9, 0.97, 1.0, 0.8), 2.0)
    for mote_index in range(healing_motes.size()):
        if motes_collected[mote_index]:
            continue
        var mote_center: Vector2 = healing_motes[mote_index].position + healing_motes[mote_index].size / 2.0
        var pulse := 0.78 + 0.22 * sin(Time.get_ticks_msec() / 260.0 + float(mote_index))
        draw_circle(mote_center, 19.0 * pulse, Color(0.55, 0.95, 0.82, 0.12))
        draw_circle(mote_center, 8.0 * pulse, Color("b7ffdf"))
    if not fragment_taken and _all_enemies_defeated():
        draw_circle(fragment_area.position + fragment_area.size / 2.0, 24.0, Color(0.56, 0.94, 0.78, 0.16))
        draw_circle(fragment_area.position + fragment_area.size / 2.0, 12.0, Color("a7f3cf"))
