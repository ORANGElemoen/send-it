class_name Expedition
extends RefCounted
## One call to hook money, inventory, health and stamina into a scene with a player:
##   Expedition.attach(self, player, climber)
## Starts an expedition, binds Vitals, adds the vitals HUD and the inventory screen.
## The HUD handles going down (pack lost, "you went down" panel; / to go again).


static func attach(scene: Node, player: Player, climber: Climber, start := true) -> VitalsHud:
	if start:
		Autoloads.inventory().begin_expedition()
	Autoloads.vitals().reset()
	Autoloads.vitals().bind(player, climber)
	Expedition.apply_skills(climber)
	DebugPanel.attach(scene, climber)
	var hud := VitalsHud.new()
	hud.player = player
	hud.climber = climber
	scene.add_child(hud)
	var bag := InventoryScreen.new()
	bag.player = player
	scene.add_child(bag)
	Interactor.attach(scene, player, bag)
	# The world map (M), in scenes with the 1 km world.
	var terrain := scene.find_children("*", "WorldTerrain", true, false)
	if not terrain.is_empty():
		var map := WorldMapScreen.new()
		map.name = "WorldMap"
		map.player = player
		map.terrain = terrain[0] as WorldTerrain
		var st := scene.find_children("*", "MapStages", true, false)
		if not st.is_empty():
			map.stages = st[0] as MapStages
		scene.add_child(map)
	var lamp := Headlamp.new()
	lamp.player = player
	scene.add_child(lamp)
	# Combat: hits on the ground cost health (on a wall they only drain grip).
	var world := scene.get_node_or_null(^"CombatWorld") as CombatWorld
	if world != null and world.combat != null:
		world.combat.hit_landed.connect(Callable(Autoloads.vitals(), &"on_hit"))
		# Weapons show in the HUD's hotbar instead of combat's own text line.
		hud.combat_world = world
		world.show_info = false
		# Hotbar selection -> the weapon in your hands, if combat offers an equip hook.
		var pc: Node = world.player_combat
		if pc != null and pc.has_method(&"equip"):
			Autoloads.inventory().equipped_changed.connect(Callable(pc, &"equip"))
			pc.call(&"equip", Autoloads.inventory().equipped_item())
	return hud


## Skills learned at the tent's learning bench that change how this climber climbs.
static func apply_skills(climber: Climber) -> void:
	var learning := climber.get_node_or_null(^"/root/Learning")
	if learning != null:
		climber.drain_scale = float(learning.call(&"grip_drain_scale"))
