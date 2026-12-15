extends Node
## Autoload "Wallet": the player's money (Bolts). Money is never carried in the
## pack, so it can't be lost on an expedition. Saved by Inventory with the stash.

signal money_changed(total: int)

const SYMBOL := "B"

var money := 0:
	set(v):
		money = maxi(v, 0)
		money_changed.emit(money)


func get_money() -> int:
	return money


func add_money(amount: int) -> void:
	if amount > 0:
		money += amount


## Pays if there's enough and returns true; otherwise changes nothing.
func spend_money(amount: int) -> bool:
	if amount < 0 or amount > money:
		return false
	money -= amount
	return true


static func format(amount: int) -> String:
	return "%s %d" % [SYMBOL, amount]
