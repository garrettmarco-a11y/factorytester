class_name Subordinate
extends RefCounted
## An agent the player governs through: one dice pool per governance area, and
## at most one need. Spec: hub/specs/subordinates.md

enum GovernanceArea { LOGISTICS, SECURITY, INTELLIGENCE }

const NEED_BONUS := 2
const SECOND_DIE_CHANCE := 0.3

## Id and display name of each starting subordinate, in creation order.
const STARTING_IDENTITIES: Array[Array] = [
	["vex", "Administrator Vex"],
	["korrath", "Strategos Korrath"],
	["illyana", "Courtier Illyana"],
]

## The needs a subordinate can start with. "" means no need.
## The order matters: a seeded draw is an index into this list.
const NEEDS: Array[String] = [
	"Luxurious quarters",
	"Rare spices",
	"Combat stimulants",
	"Information network access",
	"Personal guard detail",
	"",
]

var id: String
var name: String
var logistics: DicePool
var security: DicePool
var intelligence: DicePool
## "" means no need.
var need: String
var need_fulfilled: bool = false
## The id of the assigned task, or "" for none.
var current_task: String = ""
## Days until they can be assigned again. 0 when uninjured.
var injured_days: int = 0
## Read-only: worked out from injured_days on each read.
var is_injured: bool:
	get:
		return injured_days > 0


func _init(
	p_id: String,
	p_name: String,
	p_logistics: DicePool,
	p_security: DicePool,
	p_intelligence: DicePool,
	p_need: String = "",
) -> void:
	id = p_id
	name = p_name
	logistics = p_logistics
	security = p_security
	intelligence = p_intelligence
	need = p_need


## The name shown to the player, or "" for an unknown area.
static func area_name(area: int) -> String:
	match area:
		GovernanceArea.LOGISTICS:
			return "Logistics"
		GovernanceArea.SECURITY:
			return "Security"
		GovernanceArea.INTELLIGENCE:
			return "Intelligence"
	return ""


## Creates the three subordinates a new game starts with. The order of the
## draws is fixed by rule S5, so seeded games stay reproducible.
static func generate_starting(rng: RandomNumberGenerator) -> Array[Subordinate]:
	var subordinates: Array[Subordinate] = []
	for identity in STARTING_IDENTITIES:
		var pools: Array[DicePool] = []
		for i in 3:
			var pool := DicePool.new()
			pool.dice.append(_draw_die(rng))
			pools.append(pool)
		for pool in pools:
			if rng.randf() < SECOND_DIE_CHANCE:
				pool.dice.append(_draw_die(rng))
		var drawn_need := NEEDS[rng.randi_range(0, NEEDS.size() - 1)]
		subordinates.append(
			Subordinate.new(identity[0], identity[1], pools[0], pools[1], pools[2], drawn_need)
		)
	return subordinates


## The subordinate's own pool for the area, not a copy. An unknown area is
## treated as Intelligence.
func get_stat(area: int) -> DicePool:
	match area:
		GovernanceArea.LOGISTICS:
			return logistics
		GovernanceArea.SECURITY:
			return security
	return intelligence


## Rolls the area's pool. A fulfilled need adds its bonus once per roll, not
## once per die, and is not used up.
func roll_for_area(area: int, rng: RandomNumberGenerator) -> int:
	var bonus := NEED_BONUS if need_fulfilled else 0
	return get_stat(area).roll(rng) + bonus


## Starts the full count of days again, even if already injured. The caller takes
## them off their task, because the task holds their id too.
func injure() -> void:
	injured_days = Balance.INJURY_DAYS


## One day of recovery. Does nothing when uninjured.
func recover_one_day() -> void:
	if injured_days > 0:
		injured_days -= 1


static func _draw_die(rng: RandomNumberGenerator) -> int:
	var types := DicePool.DieType.values()
	return types[rng.randi_range(0, types.size() - 1)]
