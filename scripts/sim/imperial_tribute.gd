class_name ImperialTribute
extends RefCounted
## The countdown to the next Imperial tribute, taking the payment, and what a
## nobles' favour can change: the day it is due, or the growth of the amount.
## Rules: hub/specs/imperial-tribute.md.

## The low Materials alert is due when exactly this many days are left.
const ALERT_DAYS := 3

var days_until_due: int = Balance.FIRST_TRIBUTE_DAYS
## Materials the next payment takes. It grows with every payment that is not held.
var amount: int = Balance.FIRST_TRIBUTE_AMOUNT
## Set by the first miss, which ends the game. Nothing sets it back.
var failed: bool = false
## This tribute has been delayed, so it cannot be delayed again. Whoever calls
## delay() checks that.
var is_delayed: bool = false
## The next payment will not make the amount grow.
var is_held: bool = false


## Called once at the start of every tick.
func count_down() -> void:
	days_until_due -= 1


func is_due() -> bool:
	return days_until_due <= 0


## Takes the whole amount, restarts the countdown, raises the amount for the
## next time unless it is held, and clears is_delayed and is_held. If there are
## too few Materials, takes nothing, sets `failed` and leaves the rest as it is.
## Returns the line for the events log. Does not check is_due(); the caller does.
func handle(stockpile: ResourceStockpile, day: int) -> String:
	if stockpile.subtract(ResourceStockpile.ResourceType.MATERIALS, amount):
		# Before the amount can grow, so that the line names what was just paid.
		var line := "Day %d: Imperial tribute of %d Materials paid." % [day, amount]
		days_until_due = Balance.TRIBUTE_INTERVAL
		if not is_held:
			amount += Balance.TRIBUTE_GROWTH
		is_delayed = false
		is_held = false
		return line
	failed = true
	return "Day %d: WARNING: Failed to pay Imperial tribute! Consequences incoming..." % day


## Meant to be asked once after each complete tick. The countdown is at
## ALERT_DAYS after one tick per tribute, or after two if a delay came once it was
## already there. The alert is then judged again on purpose, so no flag is needed.
func is_low_materials_alert(stockpile: ResourceStockpile) -> bool:
	return days_until_due == ALERT_DAYS and stockpile.materials < amount


## Puts this tribute off. Checks nothing; the caller does.
func delay() -> void:
	days_until_due += Balance.TRIBUTE_DELAY_DAYS
	is_delayed = true


## Keeps the next payment from raising the amount. Checks nothing; the caller does.
func hold() -> void:
	is_held = true
