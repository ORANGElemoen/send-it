class_name Autoloads
extends RefCounted
## Reaches the autoload singletons by path. Scripts with a class_name must use this (or
## get_node(^"/root/Name")) instead of naming Inventory, Vitals or Wallet directly: a
## direct name only compiles once the autoloads are known, which breaks any headless
## test that touches the class before then. tests/script_compile_test.gd enforces it.
## The results are untyped on purpose: calls on them are checked when they run.


static func _node(node_name: StringName) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node(NodePath("/root/%s" % node_name)) if tree != null else null


static func inventory() -> Node:
	return _node(&"Inventory")


static func vitals() -> Node:
	return _node(&"Vitals")


static func wallet() -> Node:
	return _node(&"Wallet")
