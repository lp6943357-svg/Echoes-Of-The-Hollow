extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BOSS_SCENE := preload("res://scenes/forest_boss.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")



func _has_key(action: String, keycode: Key) -> bool:
    for event in InputMap.action_get_events(action):
        if event is InputEventKey and event.keycode == keycode:
            return true
    return false

func _has_joypad_button(action: String, button_index: JoyButton) -> bool:
    for event in InputMap.action_get_events(action):
        if event is InputEventJoypadButton and event.button_index == button_index:
            return true
    return false

func _has_joypad_axis(action: String, axis: JoyAxis, value: float) -> bool:
    for event in InputMap.action_get_events(action):
        if event is InputEventJoypadMotion and event.axis == axis and is_equal_approx(event.axis_value, value):
            return true
    return false

func _initialize() -> void:
    call_deferred("_run_checks")

func _run_checks() -> void:
    var player := PLAYER_SCENE.instantiate() as HollowPlayer
    root.add_child(player)
    assert(player.is_in_group("player"), "Player must register in the player group")
    assert(player.health == player.MAX_HEALTH, "Player must start with full health")
    assert(player.get_animation_state() == "fall", "Player should expose a falling state before ground contact")
    player.dodge_time = 0.1
    assert(player.get_animation_state() == "dodge", "Dodge must take visual priority over locomotion")
    player.dodge_time = 0.0
    player.attack_visual_time = 0.1
    player.combo_step = 2
    assert(player.get_animation_state() == "attack_2", "Combo strikes must select distinct attack animation states")
    player.attack_visual_time = 0.0
    player.hurt_reaction_time = 0.1
    assert(player.get_animation_state() == "hurt", "Damage must trigger a dedicated hurt pose")
    player.hurt_reaction_time = 0.0
    assert(_has_joypad_button("jump", JOY_BUTTON_A), "Controller A must trigger jump")
    assert(_has_joypad_button("attack", JOY_BUTTON_X), "Controller X must trigger attack")
    assert(_has_joypad_button("dodge", JOY_BUTTON_B), "Controller B must trigger dodge")
    assert(_has_joypad_button("pause_game", JOY_BUTTON_START), "Controller Start must toggle pause")
    assert(_has_key("pause_game", KEY_ESCAPE), "Escape must toggle pause on desktop")
    assert(_has_joypad_button("move_left", JOY_BUTTON_DPAD_LEFT), "Controller D-pad must move left")
    assert(_has_joypad_button("move_right", JOY_BUTTON_DPAD_RIGHT), "Controller D-pad must move right")
    assert(_has_joypad_axis("move_left", JOY_AXIS_LEFT_X, -1.0), "Left stick must move left")
    assert(_has_joypad_axis("move_right", JOY_AXIS_LEFT_X, 1.0), "Left stick must move right")
    assert(absf(player.JUMP_VELOCITY) >= 670.0, "Jump height must clear the first raised platform")
    var follow_camera := player.get_node_or_null("Camera2D") as Camera2D
    assert(follow_camera != null, "Player must have a follow camera")
    assert(follow_camera.offset.y == -80.0, "Camera must frame the player above the lower third of the screen")
    player.take_damage()
    assert(player.health == player.MAX_HEALTH - 1, "Taking a hit must reduce player health")
    assert(player.camera_shake_time > 0.0, "Taking a hit must trigger brief camera shake feedback")
    player.restore_at_checkpoint(Vector2.ZERO)
    assert(player.camera_shake_time == 0.0, "Respawning must clear camera shake")
    assert(follow_camera.offset == player.camera_base_offset, "Respawning must restore the camera framing")
    player.invulnerability = 0.0
    player.take_damage(player.health)
    player._physics_process(0.05)
    assert(player.visual_time >= 0.05, "The player presentation clock must advance with physics for procedural locomotion animation")
    assert(player.camera_shake_time > 0.0, "A lethal hit must still animate its impact shake")
    assert(follow_camera.offset != player.camera_base_offset, "The camera must shake even when the hit is lethal")
    player.restore_at_checkpoint(Vector2.ZERO)
    player.request_dodge()
    assert(player.dodge_time > 0.0, "Dodge input must start a dodge")
    player.request_attack()
    assert(player.combo_step == 1, "First melee input must start combo step one")
    player.attack_cooldown = 0.0
    player.request_attack()
    assert(player.combo_step == 2, "A timed follow-up must advance the melee combo")
    player.attack_cooldown = 0.0
    player.request_attack()
    assert(player.combo_step == 3, "The third timed input must reach the combo finisher")
    player.combo_step = 1
    player.combo_chain_time = 0.6
    player.attack_cooldown = 0.08
    player.attack_buffer_time = HollowPlayer.ATTACK_BUFFER_TIME
    player._physics_process(0.016)
    assert(player.combo_step == 1 and player.attack_buffer_time > 0.0, "Buffered attack input must wait while the current strike recovers")
    player.attack_cooldown = 0.0
    player._physics_process(0.016)
    assert(player.combo_step == 2 and player.attack_buffer_time == 0.0, "Buffered attack input must chain as soon as recovery ends")

    var stalker := ENEMY_SCENE.instantiate() as EchoStalker
    root.add_child(stalker)
    assert(stalker.get_animation_state() == "patrol", "Stalker should expose its idle patrol animation state")
    stalker.attack_windup = 0.2
    assert(stalker.get_animation_state() == "windup", "Stalker must expose its attack anticipation state")
    stalker.attack_windup = 0.0
    stalker.attack_lunge = 0.1
    assert(stalker.get_animation_state() == "lunge", "Stalker must expose its attack launch state")
    stalker.attack_lunge = 0.0
    stalker.receive_hit(2)
    assert(stalker.get_animation_state() == "hurt", "Stalker damage must select a hurt animation state")
    assert(stalker.health == 1, "Combo-scaled damage must reduce a stalker by two health")
    stalker.restore_defeated()
    assert(not stalker.alive and stalker.health == 0, "Restoring a defeated sentry must clear its combat state")

    var boss := BOSS_SCENE.instantiate() as ForestWarden
    root.add_child(boss)
    assert(boss.health == boss.MAX_HEALTH, "Forest Warden must start with full health")
    assert(not boss.activated, "Forest Warden must remain dormant before both sentries fall")
    boss.activate()
    assert(boss.activated, "Forest Warden must activate when requested")
    boss.receive_boss_hit(2)
    assert(boss.health == boss.MAX_HEALTH - 2, "Heavy combo finisher must deal two points of damage")
    assert(not boss.phase_two, "Boss should not enter phase two above its threshold")
    boss.stagger_time = 0.0
    boss.receive_boss_hit(2)
    assert(boss.health == boss.PHASE_TWO_HEALTH, "Boss health should reach the phase transition threshold")
    boss._process(0.016)
    assert(boss.visual_time > 0.0, "Forest Warden breathing and core animation clock must advance")
    boss.restore_defeated()
    assert(not boss.alive and boss.health == 0 and boss.activated, "Restoring a defeated boss must preserve its defeated state")
    assert(boss.phase_two, "Boss must enter its aggressive second phase at half health")

    var audio_director := root.get_node_or_null("AudioDirector")
    assert(audio_director != null, "Audio director autoload must be registered")
    assert(audio_director.has_method("play_attack") and audio_director.has_method("set_master_volume"), "Audio director must expose semantic playback and volume controls")
    var original_master_volume: float = audio_director.get_volume("master")
    audio_director.set_master_volume(0.37)
    assert(is_equal_approx(audio_director.get_volume("master"), 0.37), "Audio master volume must update immediately")
    audio_director.set_master_volume(original_master_volume)
    audio_director.set_music_volume(0.41)
    assert(is_equal_approx(audio_director.get_volume("music"), 0.41), "Music volume must be independently adjustable")
    audio_director.set_music_volume(0.65)
    audio_director.set_sfx_volume(0.52)
    assert(is_equal_approx(audio_director.get_volume("sfx"), 0.52), "SFX volume must be independently adjustable")
    audio_director.set_sfx_volume(0.8)
    audio_director.play_attack(3)
    audio_director.play_hit_confirm()
    audio_director.play_dodge()
    audio_director.play_perfect_dodge()
    audio_director.play_damage()
    audio_director.play_memory_shard()
    audio_director.play_healing_pickup()
    audio_director.play_boss_awaken()
    audio_director.play_boss_phase_change()
    audio_director.play_boss_defeat()
    audio_director.start_music()
    audio_director.start_ambience()
    var main_scene := MAIN_SCENE.instantiate()
    root.add_child(main_scene)
    # Keep later interaction checks independent from a previously completed local save.
    main_scene.game_over = false
    var parallax := main_scene.get_node_or_null("ParallaxBackground") as ParallaxBackground
    assert(parallax != null, "Forest region must include a parallax background")
    assert(parallax.get_child_count() == 3, "Forest region must use three parallax depth layers")
    assert(main_scene.ambient_mist.size() == 12, "Forest must contain twelve independently animated mist banks")
    var mist_before: Vector2 = main_scene.ambient_mist[0].position
    main_scene._animate_forest(0.25)
    assert(main_scene.ambient_mist[0].position != mist_before, "Forest mist must drift over time")
    assert(main_scene.memory_shards.size() == 3, "Forest region must contain three hidden memory shards")
    assert(main_scene.memory_shards[0].has_point(Vector2(370, 508)), "First memory shard must be collectible while standing on the first platform")
    assert(main_scene.memory_shards[1].has_point(Vector2(1050, 288)), "Second memory shard must reward reaching the upper secret perch")
    assert(main_scene.memory_shards[2].has_point(Vector2(1460, 378)), "Third memory shard must reward reaching the second hidden perch")
    assert(main_scene.get_child_count() > 10, "Forest region must instantiate its traversal platforms and gameplay actors")
    assert(main_scene.process_mode == Node.PROCESS_MODE_ALWAYS, "Pause controller input must remain active while the tree is paused")
    assert(main_scene.player.process_mode == Node.PROCESS_MODE_PAUSABLE, "Player simulation must stop while paused")
    assert(main_scene.enemy.process_mode == Node.PROCESS_MODE_PAUSABLE, "Enemy simulation must stop while paused")
    assert(main_scene.thorn_zones.size() == 3, "Forest region must include three visible thorn hazards")
    assert(main_scene.touch_controls_root != null, "Android touch controls must have a dedicated root")
    assert(main_scene.touch_control_buttons.size() == 5, "Android must expose five simultaneous touch actions")
    main_scene.player.global_position = main_scene.enemy.global_position + Vector2(-35, 0)
    main_scene.player.facing = 1
    main_scene.player.camera_shake_time = 0.0
    main_scene.player.camera_shake_strength = 0.0
    var enemy_health_before_strike: int = main_scene.enemy.health
    main_scene._on_player_attack(3)
    assert(main_scene.enemy.health == enemy_health_before_strike - 2, "A correctly facing finisher must deal its heavy damage")
    assert(main_scene.player.camera_shake_time > 0.0 and main_scene.player.camera_shake_strength >= 4.2, "A confirmed finisher hit must trigger stronger camera feedback")
    for action in ["move_left", "move_right", "attack", "dodge", "jump"]:
        var touch_button: TouchScreenButton = main_scene.touch_control_buttons[action]
        assert(touch_button != null and touch_button.action == action, "Touch control must map to its matching input action: " + action)
        assert(InputMap.has_action(action), "Every touch control must target a configured input action: " + action)
        assert(touch_button.passby_press, "Touch controls must support sliding a finger between controls")
        assert(touch_button.shape is CircleShape2D, "Touch controls must use independent circular hit areas")
        assert(touch_button.shape.radius >= 45.0, "Touch hit areas must remain comfortable for phone screens")
    assert(main_scene.pause_button.offset_top >= main_scene.memory_counter.offset_bottom + 8, "Pause button must not overlap the memory counter on the mobile HUD")
    assert(main_scene.memory_counter.text == "MEMÓRIA  " + str(main_scene.memory_shards_found.count(true)) + "/3", "Memory HUD must restore the saved collection count on startup")
    main_scene.motes_collected[0] = true
    main_scene.fragment_taken = true
    main_scene._save_world_progress()
    main_scene.motes_collected[0] = false
    main_scene.fragment_taken = false
    main_scene._load_world_progress()
    assert(main_scene.motes_collected[0], "Collected healing motes must persist after reloading the region")
    assert(main_scene.fragment_taken, "The recovered chapter fragment must persist after reloading the region")
    main_scene.motes_collected[0] = false
    main_scene.fragment_taken = false
    main_scene._save_world_progress()
    main_scene.player.global_position = main_scene.memory_shards[0].get_center()
    main_scene._process(0.016)
    assert(main_scene.memory_shards_found[0], "Touching a memory shard must collect it")
    assert(main_scene.memory_counter.text == "MEMÓRIA  1/3", "Memory HUD must update after collection")
    assert(main_scene.message_label.text == main_scene.memory_lore[0], "Collecting a memory shard must reveal its narrative fragment")
    main_scene.memory_shards_found[0] = false
    main_scene._load_memory_shards()
    assert(main_scene.memory_shards_found[0], "Collected memory shards must persist in the local save")
    main_scene.player.global_position = main_scene.enemy.global_position + Vector2(-35, 0)
    main_scene.player.facing = 1
    main_scene.player.dodge_time = 0.12
    main_scene.player.invulnerability = 0.25
    main_scene.enemy.attack_lunge = 0.18
    main_scene.contact_cooldown = 0.0
    var health_before_dodge: int = main_scene.player.health
    assert(main_scene._resolve_lunge_contact(main_scene.enemy), "A close enemy lunge during dodge must be recognized")
    assert(main_scene.player.health == health_before_dodge, "A perfectly timed dodge must avoid damage")
    assert(main_scene.player.combo_chain_time >= 0.58, "A perfect dodge must extend the counterattack combo window")
    assert(main_scene.player.attack_cooldown <= 0.12, "A perfect dodge must accelerate the next counterattack")
    assert(main_scene.combo_label.text == "ESQUIVA PERFEITA", "A perfect dodge must show clear combat feedback")
    main_scene.contact_cooldown = 0.0
    main_scene.player.dodge_time = 0.0
    main_scene.enemy.attack_lunge = 0.18
    main_scene.player.global_position = main_scene.enemy.global_position + Vector2(-35, 0)
    main_scene.player.invulnerability = 0.0
    var health_before_hit: int = main_scene.player.health
    assert(main_scene._resolve_lunge_contact(main_scene.enemy), "A close lunge outside dodge must connect")
    assert(main_scene.player.health == health_before_hit - 1, "A missed dodge must still take damage")
    main_scene._activate_checkpoint()
    assert(main_scene.checkpoint_label.text == "MARCO  ATIVADO", "Checkpoint activation must update the HUD")
    main_scene.memory_shards_found[0] = false
    main_scene._load_memory_shards()
    assert(main_scene.memory_shards_found[0], "Activating a checkpoint must not erase collected memory shards")

    main_scene.game_over = false
    main_scene.player.health = main_scene.player.MAX_HEALTH
    main_scene.player.invulnerability = 0.75
    main_scene.player.global_position = Vector2(2200, 851)
    main_scene._process(0.016)
    assert(main_scene.player.health == 0, "Falling out of the world must defeat the player even during hit invulnerability")
    assert(main_scene.game_over, "Falling out of the world must enter the defeat and respawn flow")

    print("ECHOES SMOKE TEST: player, camera feedback, fall recovery, combo, boss phases and forest parallax passed")
    quit(0)
