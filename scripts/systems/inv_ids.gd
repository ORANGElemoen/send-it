class_name InvIds
extends RefCounted
## The Inventory autoload's container ids and constants, for scripts that can't name the
## autoload directly (see Autoloads). Must match inventory.gd; tests/audit_fixes_test.gd checks.

enum { PACK, POUCH, STASH, BELT }
const BELT_SLOTS := 5
const NAMES: Array[String] = ["pack", "pouch", "stash", "belt"]
const AXE := &"climbing_axe"
