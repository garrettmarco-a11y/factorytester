class_name ImperialTribute
extends RefCounted
## The countdown to the next Imperial tribute, and taking the payment.
## Rules: hub/specs/imperial-tribute.md.

const DAYS_AFTER_PAID := 30
## The low Materials alert is due when exactly this many days are left.
const ALERT_DAYS := 3

var days_until_due: int = 7
## Materials taken by each payment. Nothing in the game changes it.
var amount: int = 30
## Set by the first miss, which ends the game. Nothing sets it back.
var failed: bool = false


## Called once at the start of every tick.
func count_down() -> void:
	days_until_due -= 1


func is_due() -> bool:
	return days_until_due <= 0


## Takes the whole amount and restarts the countdown. If there are too few
## Materials, takes nothing, sets `failed` and leaves the countdown as it is.
## Returns the line for the events log. Does not check is_due(); the caller does.
func handle(stockpile: ResourceStockpile, day: int) -> String:
	if stockpile.subtract(ResourceStockpile.ResourceType.MATERIALS, amount):
		days_until_due = DAYS_AFTER_PAID
		return "Day %d: Imperial tribute of %d Materials paid." % [day, amount]
	failed = true
	return "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..." % day


## Meant to be asked once after each complete tick. The countdown is at
## ALERT_DAYS after only one tick per tribute, so no flag is needed.
func is_low_materials_alert(stockpile: ResourceStockpile) -> bool:
	return days_until_due == ALERT_DAYS and stockpile.materials < amount
