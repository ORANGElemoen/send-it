@tool
class_name LootCache
extends Node3D
## Loot on a wall or on the ground, shown as a slowly turning 3D model of the item.
## Get close to it to take it. Its name appears when you are near.
## It adds value and weight, and weight makes every hold drain faster.

@export var item_name: String = "Supply bag"
@export_range(0, 30, 0.5) var weight_kg: float = 3.0
@export_range(0, 1000, 5) var value: int = 50

## How close the camera has to be before the name shows (m).
const LABEL_RANGE := 9.0

var _model: Node3D
var _label: Label3D
var _t := 0.0
## What this cache holds (looked up once, not every frame).
var _loot: Dictionary
## Caches further than this from the camera don't animate or check the pack.
const ACTIVE_RANGE := 40.0


func _ready() -> void:
	add_to_group("loot")
	_loot = ItemDB.from_loot(item_name, weight_kg, value)
	_model = LootModel.build(_loot.id)
	_model.position = Vector3(0, 0, 0.2)
	add_child(_model)
	_label = Label3D.new()
	_label.text = _title()
	_label.pixel_size = 0.0016
	_label.font_size = 48
	_label.outline_size = 12
	_label.position = Vector3(0, 0.3, 0.2)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.visibility_range_end = LABEL_RANGE
	add_child(_label)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_squared_to(global_position) > ACTIVE_RANGE * ACTIVE_RANGE:
		return  # far away: nothing to show, and the pack can't have changed what you can reach
	_t += delta
	# The climber only takes loot in the "loot" group: leave it on the wall if the pack is full.
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null:
		var fits: bool = inv.pack_has_room_for(_loot.id, int(_loot.count))
		if fits != is_in_group(&"loot"):
			if fits:
				add_to_group(&"loot")
			else:
				remove_from_group(&"loot")
			_label.modulate = Color.WHITE if fits else Color(1, 0.5, 0.4)
			_label.text = _title() + ("" if fits else "\n(pack full)")
	_model.rotation.y = sin(_t * 1.2) * 0.7
	_model.position.y = sin(_t * 2.0) * 0.02


func _title() -> String:
	if ItemDB.from_loot(item_name, weight_kg, value).id == &"bolts":
		return "%d Bolts" % value
	return item_name if weight_kg < 0.1 else "%s  %s kg" % [item_name, String.num(weight_kg, 1)]
