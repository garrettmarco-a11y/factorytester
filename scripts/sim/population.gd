class_name Population
extends RefCounted
## The people of the city, their daily meal and famine.
## Rules: hub/specs/resources.md, R8 to R12.

var size: int = Balance.POPULATION
## Hungry days in a row, up to and including the last meal.
var hungry_days: int = 0
## Whether the city has starved, which ends the game. Never set back to false.
var starved: bool = false


## The Biologics one full meal takes. A part of 1000 people eats nothing.
func food_needed() -> int:
	@warning_ignore("integer_division")
	return size / 1000 * Balance.BIOLOGICS_PER_THOUSAND


## One day's meal. Returns the lines for the events log, in order; the caller
## writes them. The day is used only in those lines.
func eat(stockpile: ResourceStockpile, day: int) -> Array[String]:
	var lines: Array[String] = []
	var needed := food_needed()
	var eaten := stockpile.take_up_to(ResourceStockpile.ResourceType.BIOLOGICS, needed)
	if eaten >= needed:
		hungry_days = 0
		return lines
	hungry_days += 1
	lines.append("Day %d: The city went hungry. It needed %d Biologics and had %d."
			% [day, needed, eaten])
	if hungry_days >= Balance.HUNGRY_DAYS_LIMIT:
		starved = true
		lines.append("Day %d: FAMINE: The city has starved." % day)
	return lines
