class_name TutorialCombat
extends CombatWorld
## Combat for the Getting Started area: your weapons and a training dummy, no
## rivals. Named "CombatWorld" in the scene so Expedition.attach wires the
## hotbar to your hands the same way as in the canyon.

@export var dummy_path: NodePath

var dummy: TargetDummy


func _start(player: Player) -> void:
	combat.register(_climber)
	player_combat.setup(combat, _climber, player, _hud.flash)
	dummy = get_node(dummy_path)
	dummy.register(combat)


func _on_hit(target: Climber, kind: StringName, _slipped: bool) -> void:
	if dummy == null or target != dummy.climber:
		return
	var where := Combat.body_pos(target) + Vector3(0, 0.2, 0)
	var heavy := kind == Combat.AXE
	var text := {Combat.AXE: "Axe hit!", Combat.ROCK: "Rock hit!", Combat.GUN: "Flare hit!"}.get(kind, "Hit!") as String
	feel.hit(dummy.model(), where, heavy, text, ORANGE if heavy else YELLOW)
	CombatSfx.play(self, &"thunk" if heavy else &"crunch", where, 0.0 if heavy else -4.0)


func _on_blocked(_target: Climber, _reason: String) -> void:
	pass
