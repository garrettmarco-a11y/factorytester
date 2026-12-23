class_name ResourceStockpile
extends RefCounted
## The hive's three stockpiles and their daily generation.
## Rules: hub/specs/resources.md.

enum ResourceType { MATERIALS, BIOLOGICS, MINERALS }

var materials: int = 50
var biologics: int = 30
var minerals: int = 20


## The name shown to the player, or "" for an unknown type.
static func type_name(type: int) -> String:
	match type:
		ResourceType.MATERIALS:
			return "Materials"
		ResourceType.BIOLOGICS:
			return "Biologics"
		ResourceType.MINERALS:
			return "Minerals"
	return ""


## Stock is never capped, and negative amounts are not checked for.
## An unknown type is ignored.
func add(type: int, amount: int) -> void:
	match type:
		ResourceType.MATERIALS:
			materials += amount
		ResourceType.BIOLOGICS:
			biologics += amount
		ResourceType.MINERALS:
			minerals += amount


## Takes the whole amount and returns true, or takes nothing and returns false
## if the stock is too low or the type is unknown.
func subtract(type: int, amount: int) -> bool:
	match type:
		ResourceType.MATERIALS:
			if materials >= amount:
				materials -= amount
				return true
		ResourceType.BIOLOGICS:
			if biologics >= amount:
				biologics -= amount
				return true
		ResourceType.MINERALS:
			if minerals >= amount:
				minerals -= amount
				return true
	return false


## Always makes three draws, in this order, so seeded games stay reproducible.
func generate_daily(rng: RandomNumberGenerator) -> void:
	add(ResourceType.MATERIALS, rng.randi_range(1, 3))
	add(ResourceType.BIOLOGICS, rng.randi_range(1, 2))
	add(ResourceType.MINERALS, rng.randi_range(0, 2))
