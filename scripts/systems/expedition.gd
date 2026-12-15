class_name Expedition
extends RefCounted
## One call to hook money, inventory, health and stamina into a scene with a player:
##   Expedition.attach(self, player, climber)
## Starts an expedition, binds Vitals, adds the vitals HUD and the inventory screen.
## The HUD handles going down (pack lost, "you went down" panel; R to go again).


static func attach(scene: Node, player: Player, climber: Climber, start := true) -> VitalsHud:
	if start:
		Inventory.begin_expedition()
	Vitals.reset()
	Vitals.bind(player, climber)
	var hud := VitalsHud.new()
	hud.player = player
	hud.climber = climber
	scene.add_child(hud)
	scene.add_child(InventoryScreen.new())
	return hud
