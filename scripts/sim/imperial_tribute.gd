class_name ImperialTribute
extends RefCounted
## The countdown to the next Imperial tribute, and taking the payment.
## Rules: hub/specs/imperial-tribute.md.

const DAYS_AFTER_PAID := 30
const DAYS_AFTER_MISSED := 7

var days_until_due: int = 7
## Materials taken by each payment. Nothing in the game changes it.
var amount: int = 30


## Called once at the start of every tick.
func count_down() -> void:
	days_until_due -= 1


func is_due() -> bool:
	return days_until_due <= 0


## Takes the whole amount, or nothing if there are too few Materials, and
## restarts the countdown. Returns the line for the events log.
## Does not check is_due(); the caller does.
func handle(stockpile: ResourceStockpile, day: int) -> String:
	if stockpile.subtract(ResourceStockpile.ResourceType.MATERIALS, amount):
		days_until_due = DAYS_AFTER_PAID
		return "Day %d: Imperial tribute of %d Materials paid." % [day, amount]
	days_until_due = DAYS_AFTER_MISSED
	return "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..." % day
