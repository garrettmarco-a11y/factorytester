class_name ImperialTribute
extends RefCounted
## The countdown to the next Imperial tribute, and taking the payment.
## Rules: hub/specs/imperial-tribute.md.

## The low Materials alert is due when exactly this many days are left.
const ALERT_DAYS := 3

var days_until_due: int = Balance.FIRST_TRIBUTE_DAYS
## Materials the next payment takes. It grows with every payment.
var amount: int = Balance.FIRST_TRIBUTE_AMOUNT
## Set by the first miss, which ends the game. Nothing sets it back.
var failed: bool = false


## Called once at the start of every tick.
func count_down() -> void:
	days_until_due -= 1


func is_due() -> bool:
	return days_until_due <= 0


## Takes the whole amount, restarts the countdown and raises the amount for the
## next time. If there are too few Materials, takes nothing, sets `failed` and
## leaves the countdown and the amount as they are.
## Returns the line for the events log. Does not check is_due(); the caller does.
func handle(stockpile: ResourceStockpile, day: int) -> String:
	if stockpile.subtract(ResourceStockpile.ResourceType.MATERIALS, amount):
		# Before the amount grows, so that the line names what was just paid.
		var line := "Day %d: Imperial tribute of %d Materials paid." % [day, amount]
		days_until_due = Balance.TRIBUTE_INTERVAL
		amount += Balance.TRIBUTE_GROWTH
		return line
	failed = true
	return "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..." % day


## Meant to be asked once after each complete tick. The countdown is at
## ALERT_DAYS after only one tick per tribute, so no flag is needed.
func is_low_materials_alert(stockpile: ResourceStockpile) -> bool:
	return days_until_due == ALERT_DAYS and stockpile.materials < amount
