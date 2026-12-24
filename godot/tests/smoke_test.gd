extends SceneTree

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BOSS_SCENE := preload("res://scenes/forest_boss.tscn")

func _initialize() -> void:
    call_deferred("_run_checks")

func _run_checks() -> void:
    var player := PLAYER_SCENE.instantiate() as HollowPlayer
    root.add_child(player)
    await process_frame
    assert(player.is_in_group("player"), "Player must register in the player group")
    assert(player.health == player.MAX_HEALTH, "Player must start with full health")
    player.request_dodge()
    assert(player.dodge_time > 0.0, "Dodge input must start a dodge")
    player.request_attack()
    assert(player.combo_step == 1, "First melee input must start combo step one")
    player.attack_cooldown = 0.0
    player.request_attack()
    assert(player.combo_step == 2, "A timed follow-up must advance the melee combo")

    var boss := BOSS_SCENE.instantiate() as ForestWarden
    root.add_child(boss)
    await process_frame
    assert(boss.health == boss.MAX_HEALTH, "Forest Warden must start with full health")
    assert(not boss.activated, "Forest Warden must remain dormant before both sentries fall")
    boss.activate()
    assert(boss.activated, "Forest Warden must activate when requested")
    boss.receive_boss_hit(2)
    assert(boss.health == boss.MAX_HEALTH - 2, "Heavy combo finisher must deal two points of damage")

    print("ECHOES SMOKE TEST: player movement state and Forest Warden encounter passed")
    quit(0)
