class_name RandomEvents
extends RefCounted
## The daily chance of a random event, and what each event does.
## Rules: hub/specs/random-events.md.

const DAILY_CHANCE := 0.1

## Event ids in draw order: `choose` uses its draw as an index into this list.
const EVENT_IDS: Array[String] = [
	"asteroid_mining",
	"food_riots",
	"equipment_malfunction",
	"merchant_convoy",
	"heretic_cell",
]

const EVENT_TEXTS := {
	"asteroid_mining": "Asteroid mining yields extra minerals!",
	"food_riots": "Food riots in the lower sectors - biologics consumed.",
	"equipment_malfunction": "Equipment malfunction - materials needed for repairs.",
	"merchant_convoy": "Merchant convoy arrives with trade opportunities.",
	"heretic_cell": "Heretic cell discovered in the manufacturing district.",
}


## Makes the day's one check. Returns the id of the event that happened, or ""
## for none.
func check(rng: RandomNumberGenerator, day: int, stock: ResourceStockpile, events_log: Array[String]) -> String:
	if rng.randf() >= DAILY_CHANCE:
		return ""
	var event_id := choose(rng)
	apply(event_id, rng, day, stock, events_log)
	return event_id


## Picks one event id with a single draw. All are equally likely.
func choose(rng: RandomNumberGenerator) -> String:
	return EVENT_IDS[rng.randi_range(0, EVENT_IDS.size() - 1)]


## Writes the event's log line and carries out its effect. An unknown id does
## nothing and makes no draw.
func apply(event_id: String, rng: RandomNumberGenerator, day: int, stock: ResourceStockpile, events_log: Array[String]) -> void:
	if not EVENT_TEXTS.has(event_id):
		return
	events_log.append("Day %d: %s" % [day, EVENT_TEXTS[event_id]])
	# `subtract` refuses a loss larger than the stock. The line above stays.
	match event_id:
		"asteroid_mining":
			stock.add(ResourceStockpile.ResourceType.MINERALS, rng.randi_range(3, 8))
		"food_riots":
			stock.subtract(ResourceStockpile.ResourceType.BIOLOGICS, rng.randi_range(5, 10))
		"equipment_malfunction":
			stock.subtract(ResourceStockpile.ResourceType.MATERIALS, rng.randi_range(3, 7))
