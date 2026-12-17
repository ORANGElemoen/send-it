class_name TutorialCombat
extends CombatWorld
## Combat for the Getting Started area: your weapons and a training dummy, no
## rivals. Named "CombatWorld" in the scene so Expedition.attach wires the
## hotbar to your hands the same way as in the canyon.

@export var dummy_path: NodePath

## Pickups come back quickly here, so a missed throw never leaves you stuck.
const RESPAWN_SEC := 8.0

var dummy: TargetDummy


func _start(player: Player) -> void:
	combat.register(_climber)
	player_combat.setup(combat, _climber, player, _hud.flash)
	dummy = get_node(dummy_path)
	dummy.register(combat)
	# Rocks and the flare pistol are not in your kit: you find them, like in the
	# canyon. They come back after a while so you can try again.
	for spot in TrailheadBuilder.ROCK_SPOTS:
		_add_pickup(player, PlayerCombat.ROCK, spot, RESPAWN_SEC)
		_glow_at(pickups[-1])
	_add_pickup(player, GunDB.FLARE_PISTOL, TrailheadBuilder.FLARE_PISTOL_SPOT, RESPAWN_SEC)


func _on_hit(target: Climber, kind: StringName, _slipped: bool) -> void:
	if dummy == null or target != dummy.climber:
		return
	var where := Combat.body_pos(target) + Vector3(0, 0.2, 0)
	var heavy := kind == Combat.AXE
	player_combat.hit_marker(false)
	var text := {Combat.AXE: "Axe hit!", Combat.ROCK: "Rock hit!", Combat.GUN: "Flare hit!"}.get(kind, "Hit!") as String
	feel.hit(dummy.model(), where, heavy, text, ORANGE if heavy else YELLOW)
	CombatSfx.play(self, &"thunk" if heavy else &"crunch", where, 0.0 if heavy else -4.0)


func _on_blocked(_target: Climber, _reason: String) -> void:
	pass


## Rocks are small and pale, so each gets a warm light to find it by.
func _glow_at(pickup: WeaponPickup) -> void:
	var light := OmniLight3D.new()
	light.light_color = WeaponPickup.GLOW
	light.light_energy = 1.4
	light.omni_range = 2.2
	light.position = Vector3.UP * 0.5
	pickup.add_child(light)
