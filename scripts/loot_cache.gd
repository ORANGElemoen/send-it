@tool
class_name LootCache
extends Node3D
## Loot on the wall. Climb close to it to take it.
## It adds value and weight, and weight makes every hold drain faster.

@export var item_name: String = "Supply bag"
@export_range(0, 30, 0.5) var weight_kg: float = 3.0
@export_range(0, 1000, 5) var value: int = 50

var _mesh: MeshInstance3D
var _label: Label3D
var _t := 0.0


func _ready() -> void:
	add_to_group("loot")
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	var s := 0.14 + weight_kg * 0.012
	box.size = Vector3(s, s * 1.2, s * 0.8)
	_mesh.mesh = box
	_mesh.position = Vector3(0, 0, 0.12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c0763c")
	mat.emission_enabled = true
	mat.emission = Color("f2c14e")
	mat.emission_energy_multiplier = 0.4
	_mesh.material_override = mat
	add_child(_mesh)
	_label = Label3D.new()
	_label.text = _title()
	_label.pixel_size = 0.0025
	_label.font_size = 48
	_label.outline_size = 12
	_label.position = Vector3(0, 0.22, 0.15)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_label)
	# The item's picture floating over the box, same as in the inventory.
	var pic := Sprite3D.new()
	pic.texture = UiStyle.item_icon(ItemDB.from_loot(item_name, weight_kg, value).id)
	pic.pixel_size = 0.0022
	pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pic.shaded = false
	pic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.position = Vector3(0, 0.46, 0.15)
	add_child(pic)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	# The climber only takes loot in the "loot" group: leave it on the wall if the pack is full.
	var inv := get_node_or_null(^"/root/Inventory")
	if inv != null:
		var loot := ItemDB.from_loot(item_name, weight_kg, value)
		var fits: bool = inv.pack_has_room_for(loot.id, int(loot.count))
		if fits != is_in_group(&"loot"):
			if fits:
				add_to_group(&"loot")
			else:
				remove_from_group(&"loot")
			_label.modulate = Color.WHITE if fits else Color(1, 0.5, 0.4)
			_label.text = _title() + ("" if fits else "\n(pack full)")
	_mesh.rotation.y = sin(_t * 1.5) * 0.4


func _title() -> String:
	return item_name if weight_kg < 0.1 else "%s  %s kg" % [item_name, String.num(weight_kg, 1)]
