class_name SimTask
extends RefCounted
## A piece of work in one governance area: its progress, who works on it
## and what finishing it does. It is paying, granting, the response task, or
## plain (K2). Spec: hub/specs/tasks.md, rules K1, K3 (required progress) and K6.

## What a granting task gives. NONE means that the task is not a granting one.
enum Grant { NONE, INFORMANTS, SOLDIERS_FAVOUR, NOBLES_FAVOUR }

var id: String
var name: String
## The governance area: 0 Logistics, 1 Security, 2 Intelligence.
var area: int
var progress: int = 0
var required_progress: int = 10
## The ids of the workers, in the order they were assigned. No id is in it twice.
var assigned_subordinates: Array[String] = []
var description: String = ""
## Days needed for a duration-based task, or -1 for a skill-based one.
var duration_ticks: int = -1
## A ResourceStockpile.ResourceType, or -1 for none.
var payout_type: int = -1
## Paid each time the task is finished.
var payout_amount: int = 0
## True only for the response task, the one that stops a threat. Any number of
## workers may share it. It has no payout and no duration.
var is_response: bool = false
## Given each time the task is finished. A granting task repeats and takes any
## number of workers, like a paying one, but it has no payout.
var grant: Grant = Grant.NONE

## Read-only. A paying task repeats and takes any number of workers.
var is_paying: bool:
	get:
		return payout_amount > 0

## Read-only: worked out on each read, so assigning to it has no effect.
var is_complete: bool:
	get:
		return progress >= required_progress

## Read-only, like is_complete. At most 100.0.
var completion_percentage: float:
	get:
		# The prototype divides by zero here; the spec's default is 100.0.
		if required_progress == 0:
			return 100.0
		return minf(100.0, float(progress) / required_progress * 100.0)


## A duration of 0 or more replaces p_required_progress.
func _init(
	p_id: String,
	p_name: String,
	p_area: int,
	p_required_progress: int = 10,
	p_description: String = "",
	p_duration_ticks: int = -1,
	p_payout_type: int = -1,
	p_payout_amount: int = 0,
	p_is_response: bool = false,
	p_grant: Grant = Grant.NONE,
) -> void:
	id = p_id
	name = p_name
	area = p_area
	required_progress = p_duration_ticks if p_duration_ticks >= 0 else p_required_progress
	description = p_description
	duration_ticks = p_duration_ticks
	payout_type = p_payout_type
	payout_amount = p_payout_amount
	is_response = p_is_response
	grant = p_grant
