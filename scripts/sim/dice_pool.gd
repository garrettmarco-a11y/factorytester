class_name DicePool
extends RefCounted
## A list of dice that can be rolled for a total and shown as text like "2D6+D10".
## Spec: hub/specs/dice-pools.md

## The value of each die type is its number of sides.
## Keep these smallest first: the display text lists types in this order.
enum DieType { D3 = 3, D6 = 6, D10 = 10 }

## The dice, as DieType values, in the order they are drawn.
var dice: Array[int] = []


## Draws each die once, first to last, and returns the sum. An empty pool
## returns 0 and makes no draws.
func roll(rng: RandomNumberGenerator) -> int:
	var total := 0
	for sides in dice:
		total += rng.randi_range(1, sides)
	return total


func _to_string() -> String:
	if dice.is_empty():
		return "0"
	var parts := PackedStringArray()
	for sides: int in DieType.values():
		var count := dice.count(sides)
		if count == 1:
			parts.append("D%d" % sides)
		elif count > 1:
			parts.append("%dD%d" % [count, sides])
	return "+".join(parts)
