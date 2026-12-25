extends RefCounted
## Tests T1 to T23 and T26 to T35 of hub/specs/daily-tick.md. T24 and T25 are not
## here: they belong in tests/test_balance.gd.
## Each method starting with "test_" returns "" to pass, or a message to fail.

const LOGISTICS := Subordinate.GovernanceArea.LOGISTICS
const SECURITY := Subordinate.GovernanceArea.SECURITY
const INTELLIGENCE := Subordinate.GovernanceArea.INTELLIGENCE
const MATERIALS := ResourceStockpile.ResourceType.MATERIALS
const BIOLOGICS := ResourceStockpile.ResourceType.BIOLOGICS
const MINERALS := ResourceStockpile.ResourceType.MINERALS
const NONE := GameState.GameOverCause.NONE
const TRIBUTE := GameState.GameOverCause.TRIBUTE
const FAMINE := GameState.GameOverCause.FAMINE

# Scenarios A, B, C, D and E, copied from "The recorded scenarios" in the spec. They
# are recordings of this game. Never adjust them to fit the code.
#
# Each row of a DRAWS table is one tick: the sides of each die rolled for tasks,
# what those dice gave, the resource draws, the draws of the threat step, and the
# event draws. The dice of all workers on all tasks are in one list, in the order
# they are rolled. A pair in the threat step is who is injured: the result of
# randi_range(0, highest), then the highest. No event draws means that the event
# check is not made.

## One row per starting subordinate.
const A_CONSTRUCTION_DRAWS := [
	[1, 0, 1, 0.9795, 0.9308, 0.0822, 1, 5],
	[2, 1, 2, 0.0717, 1, 0.8351, 0.8512, 1],
	[1, 2, 1, 0.9816, 0.9827, 0.1674, 0, 0],
]

const A_DRAWS := [
	[[6, 10, 6], [3, 6, 4], [1, 2, 0], [0.4329], [0.9689]],
	[[6, 10, 6], [6, 3, 6], [1, 2, 2], [0.4801], [0.7347]],
	[[6, 10, 6], [6, 1, 5], [3, 2, 0], [0.0889], [0.5384]],
	[[6, 10, 6], [2, 4, 1], [2, 2, 2], [0.9948], [0.2658]],
	[[6, 10, 6], [6, 8, 6], [3, 2, 0], [0.2199], [0.3405]],
	[[6, 6, 10, 6], [1, 5, 6, 6], [1, 2, 1], [0.4392], [0.0135, 0, 8]],
	[[6, 10, 6], [4, 4, 5], [3, 2, 2], [0.3889], [0.0888, 2]],
	[[6, 6, 10, 6], [2, 3, 9, 1], [1, 2, 2], [0.0522, 0.3982, 0.5800], [0.9816]],
	[[6, 10, 6, 10], [1, 3, 3, 10], [2, 2, 1], [], [0.2526]],
	[[6, 10, 6, 10], [6, 3, 4, 8], [1, 1, 1], [0.7832], [0.2535]],
	[[6, 10, 6], [3, 8, 6], [2, 1, 2], [0.9678], [0.2809]],
	[[6, 6, 10, 6], [1, 4, 9, 1], [2, 1, 1], [0.3722], [0.0251, 1]],
	[[6, 6, 10, 6], [6, 1, 4, 4], [1, 2, 1], [0.2805], [0.5292]],
	[[6, 10, 6], [6, 7, 1], [1, 2, 0], [0.2241], [0.0733, 1]],
	[[6, 6, 10, 6], [1, 6, 6, 3], [3, 2, 1], [0.2137], [0.2206]],
	[[6, 6, 10, 6], [6, 6, 7, 2], [1, 2, 1], [0.6863], [0.1915]],
	[[6, 6, 10, 6], [2, 5, 8, 5], [3, 2, 0], [0.4738], [0.0282, 1]],
	[[6, 6, 10, 6], [6, 3, 2, 6], [2, 1, 2], [0.1127], [0.3632]],
]

const A_TASKS: Array[String] = ["quota", "harvest", "audit"]

## Day, the progress of the tasks above in order, the progress of the response
## task, of `informants` and of `garrison`, the progress of `nobles` with what it
## needs, Materials, Biologics, Minerals, days until due, amount, hungry days, the
## threat with its days_left and riot_days, frozen_days, the injured_days of each
## subordinate, informant_days, the soldiers' and the nobles' favours, and whether
## the tribute is delayed and held. "-" means that the task is not there, or that
## there is no threat.
const A_STATES := [
	[2, 3, 10, 1, "-", "-", "-", "-", 51, 28, 20, 6, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[3, 9, 0, 2, "-", "-", "-", "-", 52, 38, 22, 5, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[4, 0, 6, 3, "-", "-", "-", "-", 67, 36, 22, 4, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[5, 2, 11, 4, "-", "-", "-", "-", 69, 34, 24, 3, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[6, 8, 0, 5, "-", "-", "-", "-", 72, 44, 24, 2, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[7, 14, 12, 5, "-", "-", "-", "-", 73, 42, 33, 1, 30, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[8, 0, 0, 5, "-", "-", "-", "0/20", 58, 52, 35, 10, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[9, 5, 10, 5, 0, 0, "-", "0/20", 59, 50, 37, 9, 40, 0, "small riot, 3, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[10, 6, 0, 5, 10, 0, "-", "0/20", 61, 60, 38, 8, 40, 0, "small riot, 2, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[11, 12, 7, 5, "-", 0, 0, "0/20", 62, 57, 39, 7, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[12, 0, 0, 5, "-", 0, 0, "0/20", 76, 66, 41, 6, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[13, 5, 10, 5, "-", 0, 0, "0/20", 78, 63, 42, 5, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[14, 12, 0, 5, "-", 0, 0, "0/20", 79, 73, 43, 4, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[15, 0, 8, 5, "-", 0, 0, "0/20", 92, 71, 43, 3, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[16, 7, 0, 5, "-", 0, 0, "0/20", 95, 81, 44, 2, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[17, 0, 9, 5, "-", 0, 0, "0/20", 108, 79, 45, 1, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[18, 7, 0, 5, "-", 0, 0, "0/20", 71, 89, 45, 10, 50, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[19, 0, 8, 5, "-", 0, 0, "0/20", 85, 86, 47, 9, 50, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
]

const A_LOG := [
	"Day 2: Administrator Vex made 3 progress on Foundry Quota",
	"Day 2: Strategos Korrath made 10 progress on Hydroponics Harvest",
	"Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 3: Administrator Vex made 6 progress on Foundry Quota",
	"Day 3: Strategos Korrath made 9 progress on Hydroponics Harvest",
	"Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 4: Administrator Vex made 6 progress on Foundry Quota",
	"Day 4: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 4: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: Administrator Vex made 2 progress on Foundry Quota",
	"Day 5: Strategos Korrath made 5 progress on Hydroponics Harvest",
	"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Administrator Vex made 6 progress on Foundry Quota",
	"Day 6: Strategos Korrath made 14 progress on Hydroponics Harvest",
	"Day 6: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Task 'Test Action: Administrative Audit' completed!",
	"Day 7: Administrator Vex made 1 progress on Foundry Quota",
	"Day 7: Courtier Illyana made 5 progress on Foundry Quota",
	"Day 7: Strategos Korrath made 12 progress on Hydroponics Harvest",
	"Day 7: Asteroid mining yields extra minerals!",
	"Day 8: Administrator Vex made 4 progress on Foundry Quota",
	"Day 8: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 8: Strategos Korrath made 9 progress on Hydroponics Harvest",
	"Day 8: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: NEW TASK: Court the Noble Houses is now available.",
	"Day 8: Heretic cell discovered in the manufacturing district.",
	"Day 9: Administrator Vex made 2 progress on Foundry Quota",
	"Day 9: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 9: Strategos Korrath made 10 progress on Hydroponics Harvest",
	"Day 9: THREAT: A small riot is forming. It strikes in 3 days.",
	"Day 9: NEW TASK: Informant Network is now available.",
	"Day 10: Administrator Vex made 1 progress on Foundry Quota",
	"Day 10: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 10: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 10: Courtier Illyana made 10 progress on Put Down the Riot",
	"Day 11: Administrator Vex made 6 progress on Foundry Quota",
	"Day 11: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 11: Courtier Illyana made 8 progress on Put Down the Riot",
	"Day 11: Task 'Put Down the Riot' completed!",
	"Day 11: The small riot was averted.",
	"Day 11: NEW TASK: Court the Garrison is now available.",
	"Day 12: Administrator Vex made 3 progress on Foundry Quota",
	"Day 12: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 12: Strategos Korrath made 14 progress on Hydroponics Harvest",
	"Day 12: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 13: Administrator Vex made 1 progress on Foundry Quota",
	"Day 13: Courtier Illyana made 4 progress on Foundry Quota",
	"Day 13: Strategos Korrath made 10 progress on Hydroponics Harvest",
	"Day 13: Merchant convoy arrives with trade opportunities.",
	"Day 14: Administrator Vex made 6 progress on Foundry Quota",
	"Day 14: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 14: Strategos Korrath made 8 progress on Hydroponics Harvest",
	"Day 14: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 15: Administrator Vex made 6 progress on Foundry Quota",
	"Day 15: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 15: Strategos Korrath made 8 progress on Hydroponics Harvest",
	"Day 15: Merchant convoy arrives with trade opportunities.",
	"Day 16: Administrator Vex made 1 progress on Foundry Quota",
	"Day 16: Courtier Illyana made 6 progress on Foundry Quota",
	"Day 16: Strategos Korrath made 9 progress on Hydroponics Harvest",
	"Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 17: Administrator Vex made 6 progress on Foundry Quota",
	"Day 17: Courtier Illyana made 6 progress on Foundry Quota",
	"Day 17: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 17: Strategos Korrath made 9 progress on Hydroponics Harvest",
	"Day 18: Administrator Vex made 2 progress on Foundry Quota",
	"Day 18: Courtier Illyana made 5 progress on Foundry Quota",
	"Day 18: Strategos Korrath made 13 progress on Hydroponics Harvest",
	"Day 18: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 18: Imperial tribute of 40 Materials paid.",
	"Day 18: Merchant convoy arrives with trade opportunities.",
	"Day 19: Administrator Vex made 6 progress on Foundry Quota",
	"Day 19: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 19: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 19: Strategos Korrath made 8 progress on Hydroponics Harvest",
]

const B_DRAWS := [
	[[3, 10, 10, 6], [3, 8, 7, 2], [3, 1, 2], [0.7902], [0.6303]],
	[[3, 10, 10, 6], [2, 3, 8, 6], [3, 2, 1], [0.8951], [0.7448]],
	[[3, 10, 10, 6], [3, 8, 7, 3], [2, 1, 1], [0.0086, 0.6407, 0.9035, 0.8906], [0.0863, 1]],
	[[10, 6, 6], [3, 2, 5], [2, 2, 1], [], [0.8429]],
	[[10, 6, 6], [2, 3, 2], [1, 2, 0], [], [0.5261]],
	[[10, 6, 3, 10], [6, 6, 1, 2], [3, 2, 2], [], [0.5856]],
	[[10, 6, 6], [10, 5, 6], [3, 1, 0], [0.4165], []],
]

const B_TASKS: Array[String] = ["sweep", "crop"]

const B_STATES := [
	[2, 11, 11, "-", "-", "-", "-", 28, 0, 2, 6, 30, 1, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[3, 16, 27, "-", "-", "-", "-", 31, 0, 3, 5, 30, 2, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[4, 20, 0, 0, 0, "-", "-", 33, 22, 4, 4, 30, 0, "small bandit, 3, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[5, 20, 12, 0, 0, "-", "-", 35, 20, 5, 3, 30, 0, "small bandit, 2, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[6, 20, 21, 0, 0, "-", "-", 36, 18, 5, 2, 30, 0, "small bandit, 1, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[7, 20, 0, "-", 0, 0, "-", 24, 41, 7, 1, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[8, 20, 23, "-", 0, 0, "-", 27, 38, 7, 0, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
]

const B_LOG := [
	"Day 2: Agent Two made 11 progress on Sweep",
	"Day 2: Agent One made 11 progress on Crop",
	"Day 2: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 3: Agent Two made 5 progress on Sweep",
	"Day 3: Agent One made 16 progress on Crop",
	"Day 3: The city went hungry. It needed 4 Biologics and had 2.",
	"Day 4: Agent Two made 11 progress on Sweep",
	"Day 4: Task 'Sweep' completed!",
	"Day 4: Agent One made 12 progress on Crop",
	"Day 4: Task 'Crop' completed! +25 Biologics.",
	"Day 4: THREAT: A small outland bandit raid is forming. It strikes in 3 days.",
	"Day 4: NEW TASK: Informant Network is now available.",
	"Day 4: Merchant convoy arrives with trade opportunities.",
	"Day 5: Agent One made 7 progress on Crop",
	"Day 5: Agent Two made 5 progress on Crop",
	"Day 6: Agent One made 7 progress on Crop",
	"Day 6: Agent Two made 2 progress on Crop",
	"Day 7: Agent One made 14 progress on Crop",
	"Day 7: Task 'Crop' completed! +25 Biologics.",
	"Day 7: Agent Two made 3 progress on Stop the Bandit Raid",
	"Day 7: The small outland bandit raid struck and took 15 Materials.",
	"Day 7: NEW TASK: Court the Garrison is now available.",
	"Day 8: Agent One made 17 progress on Crop",
	"Day 8: Agent Two made 6 progress on Crop",
	"Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
]

const C_DRAWS := [
	[[10, 6], [5, 2], [1, 1, 2], [0.5512], [0.7972]],
	[[10, 6], [8, 3], [2, 2, 1], [0.6524], [0.1029]],
	[[10, 6], [10, 4], [1, 1, 2], [0.8439], [0.4000]],
	[[10, 6], [7, 4], [2, 1, 2], [0.9325], [0.5231]],
	[[10, 6], [5, 4], [1, 1, 1], [0.7310], [0.1316]],
	[[10, 6], [7, 2], [3, 2, 0], [0.0403, 0.7828, 0.0407, 0.7046], [0.0139, 0, 4]],
	[[10, 6, 6], [8, 1, 2], [1, 2, 0], [], [0.0182, 1]],
	[[10, 6], [4, 6], [2, 1, 1], [], [0.4540]],
	[[10, 6, 6], [10, 6, 1], [3, 2, 1], [], [0.3501]],
	[[10, 6], [1, 2], [1, 1, 2], [0.3707], [0.9266]],
	[[10, 6, 6], [7, 5, 4], [3, 1, 2], [0.9879], [0.0153, 1]],
	[[10, 6], [1, 5], [2, 2, 1], [], []],
]

const C_TASKS: Array[String] = ["ore", "tally"]

const C_STATES := [
	[2, 9, 1, "-", "-", "-", "-", 11, 32, 2, 6, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[3, 0, 2, "-", "-", "-", "-", 23, 30, 3, 5, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[4, 16, 3, "-", "-", "-", "-", 24, 27, 5, 4, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[5, 0, 4, "-", "-", "-", "-", 36, 24, 7, 3, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[6, 11, 5, "-", "-", "-", "-", 37, 21, 8, 2, 30, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[7, 0, 6, 0, 0, "-", "-", 50, 19, 12, 1, 30, 0, "small gang, 3, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[8, 13, 6, 0, 0, "-", "0/20", 21, 17, 12, 10, 40, 0, "small gang, 2, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[9, 0, 6, 0, 0, "-", "0/20", 33, 14, 13, 9, 40, 0, "small gang, 1, 0", 0, [0, 0], 0, [0, 0], [false, false]],
	[10, 19, 6, "-", 0, 0, "0/20", 36, 0, 14, 8, 40, 0, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[11, 0, 6, "-", 0, 0, "0/20", 47, 0, 16, 7, 40, 1, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[12, 18, 6, "-", 0, 0, "0/20", 50, 0, 18, 6, 40, 2, "-", 0, [0, 0], 0, [0, 0], [false, false]],
	[13, 0, 6, "-", 0, 0, "0/20", 62, 0, 19, 5, 40, 3, "-", 0, [0, 0], 0, [0, 0], [false, false]],
]

const C_LOG := [
	"Day 2: Agent One made 9 progress on Ore",
	"Day 2: Agent Two made 1 progress on Tally",
	"Day 3: Agent One made 13 progress on Ore",
	"Day 3: Task 'Ore' completed! +10 Materials.",
	"Day 3: Agent Two made 1 progress on Tally",
	"Day 4: Agent One made 16 progress on Ore",
	"Day 4: Agent Two made 1 progress on Tally",
	"Day 5: Agent One made 13 progress on Ore",
	"Day 5: Task 'Ore' completed! +10 Materials.",
	"Day 5: Agent Two made 1 progress on Tally",
	"Day 6: Agent One made 11 progress on Ore",
	"Day 6: Agent Two made 1 progress on Tally",
	"Day 7: Agent One made 11 progress on Ore",
	"Day 7: Task 'Ore' completed! +10 Materials.",
	"Day 7: Agent Two made 1 progress on Tally",
	"Day 7: Task 'Tally' completed!",
	"Day 7: THREAT: A small underhive gang raid is forming. It strikes in 3 days.",
	"Day 7: NEW TASK: Informant Network is now available.",
	"Day 7: Asteroid mining yields extra minerals!",
	"Day 8: Agent One made 11 progress on Ore",
	"Day 8: Agent Two made 2 progress on Ore",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: NEW TASK: Court the Noble Houses is now available.",
	"Day 8: Merchant convoy arrives with trade opportunities.",
	"Day 9: Agent One made 12 progress on Ore",
	"Day 9: Task 'Ore' completed! +10 Materials.",
	"Day 10: Agent One made 18 progress on Ore",
	"Day 10: Agent Two made 1 progress on Ore",
	"Day 10: The small underhive gang raid struck and took 12 Biologics.",
	"Day 10: NEW TASK: Court the Garrison is now available.",
	"Day 11: Agent One made 5 progress on Ore",
	"Day 11: Task 'Ore' completed! +10 Materials.",
	"Day 11: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 12: Agent One made 14 progress on Ore",
	"Day 12: Agent Two made 4 progress on Ore",
	"Day 12: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 12: Merchant convoy arrives with trade opportunities.",
	"Day 13: Agent One made 8 progress on Ore",
	"Day 13: Task 'Ore' completed! +10 Materials.",
	"Day 13: The city went hungry. It needed 4 Biologics and had 2.",
	"Day 13: FAMINE: The city has starved.",
]

const D_CONSTRUCTION_DRAWS := [
	[2, 1, 2, 0.0920, 1, 0.0926, 1, 0.8233, 4],
	[2, 2, 1, 0.1539, 2, 0.6570, 0.5824, 5],
	[0, 2, 0, 0.3448, 0.5596, 0.5077, 2],
]

const D_DRAWS := [
	[[10, 6, 10, 10], [5, 5, 5, 3], [3, 2, 0], [0.0399, 0.4443, 0.7947], [0.0603, 0, 6]],
	[[10, 6, 10, 10], [5, 6, 7, 4], [1, 1, 0], [], [0.9984]],
	[[10, 6, 10, 10], [9, 2, 4, 3], [3, 2, 2], [], [0.0388, 0, 4]],
	[[10, 6, 10, 10], [8, 3, 3, 6], [3, 2, 0], [0.7047], [0.7450]],
	[[], [], [1, 2, 2], [0.9422, [2, 2]], [0.7714]],
	[[10, 6, 10, 10], [3, 4, 1, 4], [1, 1, 2], [0.5628], [0.9154]],
	[[], [], [1, 1, 0], [0.9769, [0, 1]], [0.2190]],
	[[10, 10], [1, 3], [3, 1, 2], [0.3510], [0.7929]],
	[[10], [10], [3, 2, 2], [0.4998], [0.3506]],
	[[3, 10], [3, 1], [1, 2, 1], [0.0035], [0.4325]],
	[[10, 6, 3, 10], [3, 1, 2, 4], [3, 1, 1], [0.8174], [0.8758]],
	[[10, 6, 3], [1, 2, 2], [2, 2, 0], [0.1234], [0.9292]],
	[[10, 6, 10, 10, 3], [10, 2, 6, 1, 1], [3, 1, 1], [0.2971], [0.8615]],
	[[10, 6, 10, 10], [1, 1, 9, 3], [2, 1, 0], [0.1723], [0.0355, 1]],
	[[10, 6, 10, 10, 3], [6, 6, 3, 9, 3], [2, 1, 2], [0.5406], [0.7983]],
]

const D_TASKS: Array[String] = ["quota", "harvest", "audit"]

const D_STATES := [
	[2, 10, 8, 0, 0, 0, "-", "-", 53, 28, 26, 6, 30, 0, "small riot, 3, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[3, 0, 0, 1, 0, 0, "-", "-", 66, 37, 26, 5, 30, 0, "small riot, 2, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[4, 11, 7, 2, 0, 0, "-", "-", 69, 35, 32, 4, 30, 0, "small riot, 1, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[5, 0, 0, 3, 0, 0, "-", "-", 84, 45, 32, 3, 30, 0, "small riot, 0, 1", 1, [0, 0, 0], 0, [0, 0], [false, false]],
	[6, 0, 0, 4, 0, 0, "-", "-", 85, 43, 34, 2, 30, 0, "small riot, 0, 2", 0, [0, 0, 3], 0, [0, 0], [false, false]],
	[7, 7, 5, 4, 0, 0, "-", "-", 86, 40, 36, 1, 30, 0, "small riot, 0, 3", 1, [0, 0, 2], 0, [0, 0], [false, false]],
	[8, 7, 5, 4, 0, 0, "-", "0/20", 57, 37, 36, 10, 40, 0, "small riot, 0, 4", 0, [3, 0, 1], 0, [0, 0], [false, false]],
	[9, 7, 9, 4, 0, 0, "-", "0/20", 60, 20, 38, 9, 40, 0, "small riot, 0, 5", 0, [2, 0, 0], 0, [0, 0], [false, false]],
	[10, 7, 9, 5, 10, 0, "-", "0/20", 63, 2, 40, 8, 40, 0, "small riot, 0, 6", 0, [1, 0, 0], 0, [0, 0], [false, false]],
	[11, 7, 12, 5, 11, 0, "-", "0/20", 64, 0, 41, 7, 40, 0, "small riot, 0, 7", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[12, 11, 14, 5, "-", 0, 0, "0/20", 67, 0, 42, 6, 40, 1, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[13, 14, 0, 5, "-", 0, 0, "0/20", 69, 10, 42, 5, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[14, 0, 8, 5, "-", 0, 0, "0/20", 84, 7, 43, 4, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[15, 2, 0, 5, "-", 0, 0, "0/20", 86, 16, 43, 3, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[16, 14, 0, 5, "-", 0, 0, "0/20", 88, 25, 45, 2, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
]

const D_LOG := [
	"Day 2: Administrator Vex made 10 progress on Foundry Quota",
	"Day 2: Strategos Korrath made 8 progress on Hydroponics Harvest",
	"Day 2: THREAT: A small riot is forming. It strikes in 3 days.",
	"Day 2: NEW TASK: Informant Network is now available.",
	"Day 2: Asteroid mining yields extra minerals!",
	"Day 3: Administrator Vex made 11 progress on Foundry Quota",
	"Day 3: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 3: Strategos Korrath made 11 progress on Hydroponics Harvest",
	"Day 3: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 4: Administrator Vex made 11 progress on Foundry Quota",
	"Day 4: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 4: Asteroid mining yields extra minerals!",
	"Day 5: Administrator Vex made 11 progress on Foundry Quota",
	"Day 5: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 5: Strategos Korrath made 9 progress on Hydroponics Harvest",
	"Day 5: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: The small riot has broken out.",
	"Day 5: The riot froze work. Paying tasks will not advance tomorrow.",
	"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: The riot injured Courtier Illyana, who cannot be assigned for 3 days.",
	"Day 7: Administrator Vex made 7 progress on Foundry Quota",
	"Day 7: Strategos Korrath made 5 progress on Hydroponics Harvest",
	"Day 7: The riot froze work. Paying tasks will not advance tomorrow.",
	"Day 8: The riot injured Administrator Vex, who cannot be assigned for 3 days.",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: NEW TASK: Court the Noble Houses is now available.",
	"Day 9: Strategos Korrath made 4 progress on Hydroponics Harvest",
	"Day 9: The riot destroyed 14 Biologics.",
	"Day 10: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 10: Task 'Test Action: Administrative Audit' completed!",
	"Day 10: Strategos Korrath made 10 progress on Put Down the Riot",
	"Day 10: The riot destroyed 16 Biologics.",
	"Day 11: Courtier Illyana made 3 progress on Hydroponics Harvest",
	"Day 11: Strategos Korrath made 1 progress on Put Down the Riot",
	"Day 11: The riot destroyed 0 Biologics.",
	"Day 12: Administrator Vex made 4 progress on Foundry Quota",
	"Day 12: Courtier Illyana made 2 progress on Hydroponics Harvest",
	"Day 12: Strategos Korrath made 4 progress on Put Down the Riot",
	"Day 12: Task 'Put Down the Riot' completed!",
	"Day 12: The small riot was put down after 7 days.",
	"Day 12: NEW TASK: Court the Garrison is now available.",
	"Day 12: The city went hungry. It needed 4 Biologics and had 1.",
	"Day 13: Administrator Vex made 3 progress on Foundry Quota",
	"Day 13: Courtier Illyana made 2 progress on Hydroponics Harvest",
	"Day 13: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 14: Administrator Vex made 12 progress on Foundry Quota",
	"Day 14: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 14: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 14: Courtier Illyana made 1 progress on Hydroponics Harvest",
	"Day 15: Administrator Vex made 2 progress on Foundry Quota",
	"Day 15: Strategos Korrath made 12 progress on Hydroponics Harvest",
	"Day 15: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 15: Merchant convoy arrives with trade opportunities.",
	"Day 16: Administrator Vex made 12 progress on Foundry Quota",
	"Day 16: Strategos Korrath made 12 progress on Hydroponics Harvest",
	"Day 16: Courtier Illyana made 3 progress on Hydroponics Harvest",
	"Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.",
]

const E_CONSTRUCTION_DRAWS := [
	[2, 2, 2, 0.7265, 0.3126, 0.8206, 3],
	[2, 0, 0, 0.3694, 0.4916, 0.7577, 1],
	[0, 0, 1, 0.3550, 0.0523, 1, 0.0674, 0, 0],
]

const E_DRAWS := [
	[[10, 10], [10, 6], [1, 2, 2], [0.0649, 0.4793, 0.1202], [0.2036]],
	[[10, 10], [2, 5], [3, 2, 1], [], [0.2603]],
	[[10, 10], [4, 3], [2, 1, 0], [], [0.6471]],
	[[10, 10], [10, 5], [2, 2, 0], [], [0.8412]],
	[[10, 3], [1, 1], [1, 2, 0], [0.6605], [0.3272]],
	[[10, 3, 6, 3], [9, 3, 4, 2], [3, 1, 0], [0.8869, [1, 2]], [0.0344, 1]],
	[[3, 10], [2, 10], [2, 2, 0], [0.3749], [0.5245]],
	[[3, 10], [3, 4], [2, 2, 0], [0.5004], [0.5242]],
	[[10, 6, 3], [5, 1, 2], [2, 2, 0], [0.8478], [0.9701]],
	[[10, 6, 3], [5, 5, 1], [2, 1, 1], [0.7521], [0.5351]],
	[[10, 3, 6, 3], [6, 1, 2, 2], [3, 1, 1], [0.7421], [0.9347]],
	[[10, 3, 6, 3], [7, 2, 2, 1], [3, 2, 0], [0.1768], [0.5664]],
	[[10, 3, 6, 3], [1, 1, 6, 2], [3, 1, 1], [0.4886], [0.4921]],
	[[10, 3, 6, 3], [3, 2, 2, 2], [1, 1, 1], [0.5042], [0.2843]],
	[[10, 3, 6, 3], [3, 2, 2, 3], [1, 2, 1], [0.0737, 0.5248, 0.4139, 0.8122], [0.3923]],
	[[3, 10], [2, 9], [2, 1, 0], [], [0.4129]],
	[[3, 10], [1, 9], [2, 2, 0], [0.1097], [0.1284]],
	[[3, 10, 10], [2, 1, 7], [2, 1, 0], [0.6495], [0.5955]],
	[[3, 10, 10], [1, 5, 7], [1, 2, 2], [0.9209], [0.7377]],
	[[3, 10, 10], [1, 5, 7], [3, 2, 1], [0.3305], [0.5336]],
	[[3, 10, 10], [2, 8, 1], [1, 1, 2], [0.6512], [0.6957]],
	[[10, 10, 6, 3], [6, 3, 2, 2], [2, 1, 0], [0.9131], [0.0266, 0, 7]],
]

const E_TASKS: Array[String] = ["quota", "harvest", "audit"]

const E_STATES := [
	[2, 10, 6, 1, 0, 0, "-", "-", 51, 28, 22, 6, 30, 0, "large riot, 4, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[3, 10, 8, 2, 5, 0, "-", "-", 54, 26, 23, 5, 30, 0, "large riot, 3, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[4, 10, 12, 3, 8, 0, "-", "-", 56, 23, 23, 4, 30, 0, "large riot, 2, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[5, 10, 0, 4, 13, 0, "-", "-", 58, 33, 23, 3, 30, 0, "large riot, 1, 0", 0, [0, 0, 0], 0, [0, 0], [false, false]],
	[6, 10, 0, 5, 14, 1, "-", "-", 59, 31, 23, 2, 30, 0, "large riot, 0, 1", 1, [0, 0, 0], 0, [0, 0], [false, false]],
	[7, 10, 0, 5, 23, 0, "-", "-", 62, 28, 23, 1, 30, 0, "large riot, 0, 2", 0, [0, 3, 0], 15, [0, 0], [false, false]],
	[8, 12, 0, 5, "-", 0, 0, "0/20", 34, 26, 23, 10, 40, 0, "-", 0, [0, 2, 0], 14, [0, 0], [false, false]],
	[9, 0, 0, 5, "-", 0, 0, "4/20", 48, 24, 23, 9, 40, 0, "-", 0, [0, 1, 0], 13, [0, 0], [false, false]],
	[10, 0, 0, 5, "-", 0, 0, "12/20", 50, 22, 23, 8, 40, 0, "-", 0, [0, 0, 0], 12, [0, 0], [false, false]],
	[11, 0, 0, 5, "-", 0, 0, "0/30", 52, 19, 24, 7, 40, 0, "-", 0, [0, 0, 0], 11, [0, 1], [false, false]],
	[12, 0, 0, 5, "-", 0, 0, "11/30", 55, 16, 25, 6, 40, 0, "-", 0, [0, 0, 0], 10, [0, 0], [false, true]],
	[13, 0, 0, 5, "-", 0, 0, "23/30", 58, 14, 25, 5, 40, 0, "-", 0, [0, 0, 0], 9, [0, 0], [false, true]],
	[14, 0, 0, 5, "-", 0, 0, "0/40", 61, 11, 26, 4, 40, 0, "-", 0, [0, 0, 0], 8, [0, 1], [false, true]],
	[15, 0, 3, 5, "-", 0, 6, "0/40", 62, 8, 27, 8, 40, 0, "-", 0, [0, 0, 0], 7, [0, 0], [true, true]],
	[16, 0, 6, 5, 0, 0, 13, "0/40", 63, 6, 28, 7, 40, 0, "small gang, 6, 0", 0, [0, 0, 0], 6, [0, 0], [true, true]],
	[17, 0, 6, 5, 9, 0, 0, "0/40", 65, 3, 28, 6, 40, 0, "small gang, 5, 0", 0, [0, 0, 0], 5, [1, 0], [true, true]],
	[18, 1, 0, 5, "-", 0, 0, "0/40", 67, 13, 28, 5, 40, 0, "-", 0, [0, 0, 0], 4, [0, 0], [true, true]],
	[19, 3, 8, 5, "-", 0, 0, "0/40", 69, 10, 28, 4, 40, 0, "-", 0, [0, 0, 0], 3, [0, 0], [true, true]],
	[20, 4, 0, 5, "-", 0, 0, "0/40", 70, 20, 30, 3, 40, 0, "-", 0, [0, 0, 0], 2, [0, 0], [true, true]],
	[21, 10, 7, 5, "-", 0, 0, "0/40", 73, 18, 31, 2, 40, 0, "-", 0, [0, 0, 0], 1, [0, 0], [true, true]],
	[22, 0, 8, 5, "-", 0, 0, "0/40", 86, 15, 33, 1, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [true, true]],
	[23, 0, 14, 5, "-", 7, 0, "0/40", 48, 12, 40, 10, 40, 0, "-", 0, [0, 0, 0], 0, [0, 0], [false, false]],
]

const E_LOG := [
	"Day 2: Administrator Vex made 10 progress on Foundry Quota",
	"Day 2: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 2: THREAT: A large riot is forming. It strikes in 4 days.",
	"Day 2: NEW TASK: Informant Network is now available.",
	"Day 3: Strategos Korrath made 2 progress on Hydroponics Harvest",
	"Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 3: Administrator Vex made 5 progress on Put Down the Riot",
	"Day 4: Strategos Korrath made 4 progress on Hydroponics Harvest",
	"Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 4: Administrator Vex made 3 progress on Put Down the Riot",
	"Day 5: Strategos Korrath made 10 progress on Hydroponics Harvest",
	"Day 5: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 5: Administrator Vex made 5 progress on Put Down the Riot",
	"Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit",
	"Day 6: Task 'Test Action: Administrative Audit' completed!",
	"Day 6: Administrator Vex made 1 progress on Put Down the Riot",
	"Day 6: Strategos Korrath made 1 progress on Informant Network",
	"Day 6: The large riot has broken out.",
	"Day 6: The riot froze work. Paying tasks will not advance tomorrow.",
	"Day 7: Administrator Vex made 9 progress on Put Down the Riot",
	"Day 7: Strategos Korrath made 3 progress on Informant Network",
	"Day 7: Courtier Illyana made 6 progress on Informant Network",
	"Day 7: Task 'Informant Network' completed! Informants are active for 15 days.",
	"Day 7: The riot injured Strategos Korrath, who cannot be assigned for 3 days.",
	"Day 7: Merchant convoy arrives with trade opportunities.",
	"Day 8: Courtier Illyana made 2 progress on Foundry Quota",
	"Day 8: Administrator Vex made 10 progress on Put Down the Riot",
	"Day 8: Task 'Put Down the Riot' completed!",
	"Day 8: The large riot was put down after 2 days.",
	"Day 8: NEW TASK: Court the Garrison is now available.",
	"Day 8: Imperial tribute of 30 Materials paid.",
	"Day 8: NEW TASK: Court the Noble Houses is now available.",
	"Day 9: Courtier Illyana made 3 progress on Foundry Quota",
	"Day 9: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 9: Administrator Vex made 4 progress on Court the Noble Houses",
	"Day 10: Administrator Vex made 5 progress on Court the Noble Houses",
	"Day 10: Courtier Illyana made 3 progress on Court the Noble Houses",
	"Day 11: Administrator Vex made 5 progress on Court the Noble Houses",
	"Day 11: Courtier Illyana made 6 progress on Court the Noble Houses",
	"Day 11: Task 'Court the Noble Houses' completed! +1 nobles' favour.",
	"Day 11: A nobles' favour was called in. The next tribute paid will not make the amount grow.",
	"Day 12: Administrator Vex made 6 progress on Court the Noble Houses",
	"Day 12: Strategos Korrath made 1 progress on Court the Noble Houses",
	"Day 12: Courtier Illyana made 4 progress on Court the Noble Houses",
	"Day 13: Administrator Vex made 7 progress on Court the Noble Houses",
	"Day 13: Strategos Korrath made 2 progress on Court the Noble Houses",
	"Day 13: Courtier Illyana made 3 progress on Court the Noble Houses",
	"Day 14: Administrator Vex made 1 progress on Court the Noble Houses",
	"Day 14: Strategos Korrath made 1 progress on Court the Noble Houses",
	"Day 14: Courtier Illyana made 8 progress on Court the Noble Houses",
	"Day 14: Task 'Court the Noble Houses' completed! +1 nobles' favour.",
	"Day 14: A nobles' favour was called in. The tribute is due 5 days later.",
	"Day 15: Administrator Vex made 3 progress on Hydroponics Harvest",
	"Day 15: Strategos Korrath made 2 progress on Court the Garrison",
	"Day 15: Courtier Illyana made 4 progress on Court the Garrison",
	"Day 16: Administrator Vex made 3 progress on Hydroponics Harvest",
	"Day 16: Strategos Korrath made 2 progress on Court the Garrison",
	"Day 16: Courtier Illyana made 5 progress on Court the Garrison",
	"Day 16: THREAT: A small underhive gang raid is forming. It strikes in 6 days.",
	"Day 17: Strategos Korrath made 2 progress on Court the Garrison",
	"Day 17: Task 'Court the Garrison' completed! +1 soldiers' favour.",
	"Day 17: Administrator Vex made 9 progress on Stop the Gang Raid",
	"Day 17: A soldiers' favour was called in. The garrison made 12 progress on Stop the Gang Raid.",
	"Day 17: Task 'Stop the Gang Raid' completed!",
	"Day 17: The small underhive gang raid was averted.",
	"Day 18: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 18: Administrator Vex made 9 progress on Hydroponics Harvest",
	"Day 18: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 19: Courtier Illyana made 2 progress on Foundry Quota",
	"Day 19: Administrator Vex made 1 progress on Hydroponics Harvest",
	"Day 19: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 20: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 20: Administrator Vex made 5 progress on Hydroponics Harvest",
	"Day 20: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 20: Task 'Hydroponics Harvest' completed! +12 Biologics.",
	"Day 21: Courtier Illyana made 1 progress on Foundry Quota",
	"Day 21: Administrator Vex made 5 progress on Foundry Quota",
	"Day 21: Strategos Korrath made 7 progress on Hydroponics Harvest",
	"Day 22: Courtier Illyana made 2 progress on Foundry Quota",
	"Day 22: Administrator Vex made 8 progress on Foundry Quota",
	"Day 22: Task 'Foundry Quota' completed! +12 Materials.",
	"Day 22: Strategos Korrath made 1 progress on Hydroponics Harvest",
	"Day 23: Strategos Korrath made 6 progress on Hydroponics Harvest",
	"Day 23: Administrator Vex made 3 progress on Informant Network",
	"Day 23: Courtier Illyana made 4 progress on Informant Network",
	"Day 23: Imperial tribute of 40 Materials paid.",
	"Day 23: Asteroid mining yields extra minerals!",
]

const MISSED_DAY_2 := "Day 2: WARNING: Failed to pay Imperial tribute! Consequences incoming..."
const PAID_DAY_2 := "Day 2: Imperial tribute of 30 Materials paid."
const HUNGRY_DAY_2 := "Day 2: The city went hungry. It needed 4 Biologics and had %d."
const FAMINE_DAY_2 := "Day 2: FAMINE: The city has starved."
const CONVOY_DAY_2 := "Day 2: Merchant convoy arrives with trade opportunities."
const INFORMANTS_DAY_2 := "Day 2: NEW TASK: Informant Network is now available."
const NOBLES_DAY_2 := "Day 2: NEW TASK: Court the Noble Houses is now available."
const RAID_DAY_3 := "Day 3: The small outland bandit raid struck and took 15 Materials."
const INFORMANTS_DAY_3 := "Day 3: NEW TASK: Informant Network is now available."
const GARRISON_DAY_3 := "Day 3: NEW TASK: Court the Garrison is now available."
const NOBLES_DAY_3 := "Day 3: NEW TASK: Court the Noble Houses is now available."

## The seeds that make these threats on the first day of a test state.
const SMALL_GANG_SEED := 63
const SMALL_BANDIT_SEED := 85
const SMALL_RIOT_SEED := 18
## The seeds from 1 to 100 with which a threat forms on a first day with a full
## meal and no task rolls.
const FORMING_SEEDS := [2, 18, 24, 26, 63, 77, 85]

## Lowest and highest size for each event that has one, by its position in the draw.
const EVENT_SIZES := {0: [3, 8]}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _pool(dice: Array[int]) -> DicePool:
	var pool := DicePool.new()
	pool.dice = dice
	return pool


## The spec's standard setup: one subordinate and no tasks.
func _state() -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.subordinates = [
		Subordinate.new("agent", "Test Administrator", _pool([6]), _pool([6]), _pool([6])),
	]
	state.tasks = []
	return state


func _amounts(state: GameState) -> Array:
	return [state.resources.materials, state.resources.biologics, state.resources.minerals]


func _task_ids(tasks: Array[SimTask]) -> Array:
	var ids := []
	for task in tasks:
		ids.append(task.id)
	return ids


func _subordinate_ids(state: GameState) -> Array:
	var ids := []
	for subordinate in state.subordinates:
		ids.append(subordinate.id)
	return ids


## Which tasks are active, and who is on each.
func _workers(state: GameState) -> Array:
	var rows := []
	for task in state.tasks:
		rows.append([task.id, task.assigned_subordinates.duplicate()])
	return rows


func _current_tasks(state: GameState) -> Array:
	var ids := []
	for subordinate in state.subordinates:
		ids.append(subordinate.current_task)
	return ids


func _injured_days(state: GameState) -> Array:
	var days := []
	for subordinate in state.subordinates:
		days.append(subordinate.injured_days)
	return days


## The soldiers' favours, then the nobles'.
func _favours(state: GameState) -> Array:
	return [state.soldiers_favours, state.nobles_favours]


func _delayed_and_held(state: GameState) -> Array:
	return [state.tribute.is_delayed, state.tribute.is_held]


## The threat as the state tables write it, or "-" for none.
func _threat_text(state: GameState) -> String:
	if state.threat == null:
		return "-"
	var kinds := {
		Threat.Kind.GANG_RAID: "gang", Threat.Kind.BANDIT_RAID: "bandit", Threat.Kind.RIOT: "riot",
	}
	return "%s %s, %d, %d" % ["large" if state.threat.is_large else "small",
			kinds[state.threat.kind], state.threat.days_left, state.threat.riot_days]


## The draws of the forming check on a day with a full meal. Returns whether a
## threat forms.
func _draw_forming(by_hand: RandomNumberGenerator) -> bool:
	if by_hand.randf() >= 0.08:
		return false
	if by_hand.randf() >= 0.5:
		by_hand.randf()
	by_hand.randf()
	return true


func _lines_with(state: GameState, text: String) -> Array:
	var lines := []
	for line in state.events_log:
		if line.contains(text):
			lines.append(line)
	return lines


## Returns "" if type and value are equal, or a message starting with the label.
func _expect(label: String, actual: Variant, expected: Variant) -> String:
	if typeof(actual) == typeof(expected) and actual == expected:
		return ""
	return "%s: expected %s, got %s" % [label, str(expected), str(actual)]


## Takes [label, actual, expected] rows and returns the first difference.
func _expect_all(rows: Array) -> String:
	for row: Array in rows:
		var error := _expect(row[0], row[1], row[2])
		if error != "":
			return error
	return ""


## Every value of a new game in G1, except the generator.
func _check_new_game(label: String, state: GameState) -> String:
	var tasks := []
	for task in state.tasks:
		tasks.append([task.id, task.progress, task.assigned_subordinates.duplicate(),
				task.is_response, task.grant])
	return _expect_all([
		[label + " day", state.day, 1],
		[label + " resources", _amounts(state), [50, 30, 20]],
		[label + " population size", state.population.size, 4000],
		[label + " hungry_days", state.population.hungry_days, 0],
		[label + " starved", state.population.starved, false],
		[label + " subordinates", _subordinate_ids(state), ["vex", "korrath", "illyana"]],
		[label + " current tasks", _current_tasks(state), ["", "", ""]],
		[label + " tasks", tasks, [["quota", 0, [], false, SimTask.Grant.NONE],
				["harvest", 0, [], false, SimTask.Grant.NONE],
				["audit", 0, [], false, SimTask.Grant.NONE]]],
		[label + " has informants", state.has_task("informants"), false],
		[label + " has garrison", state.has_task("garrison"), false],
		[label + " has nobles", state.has_task("nobles"), false],
		[label + " completed_tasks", state.completed_tasks.size(), 0],
		[label + " events_log", state.events_log.size(), 0],
		[label + " days until due", state.tribute.days_until_due, 7],
		[label + " amount", state.tribute.amount, 30],
		[label + " failed", state.tribute.failed, false],
		[label + " delayed, held", _delayed_and_held(state), [false, false]],
		[label + " threat", _threat_text(state), "-"],
		[label + " frozen_days", state.frozen_days, 0],
		[label + " injured_days", _injured_days(state), [0, 0, 0]],
		[label + " informant_days", state.informant_days, 0],
		[label + " favours", _favours(state), [0, 0]],
		[label + " cause", state.game_over_cause(), NONE],
		[label + " is_game_over", state.is_game_over(), false],
	])


func test_t1_new_game() -> String:
	var rng := _rng(8)
	var state := GameState.new(rng)
	var error := _check_new_game("T1", state)
	if error != "":
		return error
	return _expect_all([
		["T1 rng is the one passed in", state.rng == rng, true],
		["T1 next draw", rng.randi_range(1, 1000), 10],
	])


func test_t2_test_state_does_not_leak() -> String:
	var state := _state()
	var other := GameState.new(RandomNumberGenerator.new())
	return _expect_all([
		["T2 subordinates", _subordinate_ids(state), ["agent"]],
		["T2 tasks", _task_ids(state.tasks), []],
		["T2 other subordinates", _subordinate_ids(other), ["vex", "korrath", "illyana"]],
		["T2 other tasks", _task_ids(other.tasks), ["quota", "harvest", "audit"]],
	])


func _second() -> Subordinate:
	return Subordinate.new("second", "Second Administrator", _pool([10]), _pool([10]), _pool([10]))


func _third() -> Subordinate:
	return Subordinate.new("third", "Third Administrator", _pool([3]), _pool([3]), _pool([3]))


## The setup of T3 with these payouts, after its tested tick on day 3. Null if an
## assignment was refused.
func _forge_and_farm_after_tick(forge_pays: int, farm_pays: int) -> GameState:
	var state := _state()
	state.subordinates.append(_second())
	state.add_task("forge", "Forge", LOGISTICS, 1, "", -1, MATERIALS, forge_pays)
	state.add_task("farm", "Farm", LOGISTICS, 1, "", -1, BIOLOGICS, farm_pays)
	state.rng.seed = SMALL_BANDIT_SEED
	state.advance_tick()

	state.events_log.clear()
	state.resources.materials = 37
	state.resources.biologics = 0
	state.resources.minerals = 20
	state.population.hungry_days = 2
	state.tribute.days_until_due = 1
	state.threat.days_left = 1
	for pair: Array in [["agent", "forge"], ["second", "farm"]]:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return null
	state.rng.seed = 112
	state.advance_tick()
	return state


func test_t3_step_order() -> String:
	var state := _forge_and_farm_after_tick(5, 3)
	if state == null:
		return "T3: an assignment was refused"
	var progress := []
	for task in state.tasks:
		progress.append(task.progress)
	return _expect_all([
		["T3 log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Forge",
			"Day 3: Task 'Forge' completed! +5 Materials.",
			"Day 3: Second Administrator made 1 progress on Farm",
			"Day 3: Task 'Farm' completed! +3 Biologics.",
			RAID_DAY_3,
			GARRISON_DAY_3,
			"Day 3: Imperial tribute of 30 Materials paid.",
			NOBLES_DAY_3,
			"Day 3: Merchant convoy arrives with trade opportunities.",
		]],
		["T3 day", state.day, 3],
		["T3 tasks", _workers(state), [["forge", []], ["farm", []], ["informants", []],
				["garrison", []], ["nobles", []]]],
		["T3 progress", progress, [0, 0, 0, 0, 0]],
		["T3 current tasks", _current_tasks(state), ["", ""]],
		["T3 completed_tasks", _task_ids(state.completed_tasks), []],
		["T3 threat", _threat_text(state), "-"],
		["T3 days until due", state.tribute.days_until_due, 10],
		["T3 amount", state.tribute.amount, 40],
		["T3 hungry_days", state.population.hungry_days, 0],
		["T3 cause", state.game_over_cause(), NONE],
		["T3 resources", _amounts(state), [0, 0, 21]],
		["T3 next draw", state.rng.randi_range(1, 1000), 182],
	])


func test_t4_income_counts_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.materials = 29
		state.tribute.days_until_due = 1
		state.rng.seed = seed_value
		state.advance_tick()
		var forms := seed_value in FORMING_SEEDS
		var first := 1 if forms else 0
		var before := [INFORMANTS_DAY_2] if forms else []
		var error := _expect_all([
			["T4 seed %d tribute lines" % seed_value, _lines_with(state, "tribute"), [PAID_DAY_2]],
			["T4 seed %d threat line first" % seed_value,
					state.events_log[0].contains("THREAT"), forms],
			["T4 seed %d log after the threat line" % seed_value,
					Array(state.events_log.slice(first, first + before.size() + 2)),
					before + [PAID_DAY_2, NOBLES_DAY_2]],
			["T4 seed %d tasks" % seed_value, _task_ids(state.tasks),
					["response", "informants", "nobles"] if forms else ["nobles"]],
		])
		if error != "":
			return error
	return ""


func test_t5_not_due_yet() -> String:
	var state := _state()
	state.tribute.days_until_due = 2
	state.rng.seed = 1
	state.advance_tick()
	var error := _expect_all([
		["T5 tick 1 days until due", state.tribute.days_until_due, 1],
		["T5 tick 1 log", Array(state.events_log), []],
	])
	if error != "":
		return error
	state.advance_tick()
	return _expect_all([
		["T5 tick 2 days until due", state.tribute.days_until_due, 10],
		["T5 tick 2 amount", state.tribute.amount, 40],
		["T5 tick 2 log", Array(state.events_log), [
			"Day 3: THREAT: A large outland bandit raid is forming. It strikes in 4 days.",
			INFORMANTS_DAY_3,
			"Day 3: Imperial tribute of 30 Materials paid.",
			NOBLES_DAY_3,
		]],
		["T5 tick 2 tasks", _task_ids(state.tasks), ["response", "informants", "nobles"]],
	])


func test_t6_overdue_counter() -> String:
	var state := _state()
	state.tribute.days_until_due = 0
	state.rng.seed = 1
	state.advance_tick()
	var error := _expect_all([
		["T6 tribute lines", _lines_with(state, "tribute"), [PAID_DAY_2]],
		["T6 days until due", state.tribute.days_until_due, 10],
		["T6 amount", state.tribute.amount, 40],
		["T6 log", Array(state.events_log), [PAID_DAY_2, NOBLES_DAY_2]],
		["T6 tasks", _task_ids(state.tasks), ["nobles"]],
	])
	if error != "":
		return error

	state = _state()
	state.tribute.days_until_due = 0
	state.resources.materials = 0
	state.rng.seed = 1
	state.advance_tick()
	return _expect_all([
		["T6 missed, log", Array(state.events_log), [MISSED_DAY_2]],
		["T6 missed, days until due", state.tribute.days_until_due, -1],
		["T6 missed, amount", state.tribute.amount, 30],
		["T6 missed, cause", state.game_over_cause(), TRIBUTE],
		["T6 missed, tasks", _task_ids(state.tasks), []],
	])


func test_t7_draw_table() -> String:
	var turns_not_taken := 0
	var threats := 0
	var events := 0
	for seed_value in range(1, 101):
		var state := _state()
		state.subordinates.append(_second())
		state.subordinates.append(_third())
		state.add_task("a", "A", LOGISTICS, 100)
		state.add_task("b", "B", LOGISTICS, 100)
		state.add_task("c", "C", LOGISTICS, 8, "", -1, MINERALS, 1)
		for pair: Array in [["agent", "a"], ["second", "c"], ["third", "c"]]:
			if not state.assign_subordinate_to_task(pair[0], pair[1]):
				return "T7: assigning %s to %s was refused" % pair
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var roll := by_hand.randi_range(1, 6)
		var c_progress := by_hand.randi_range(1, 10)
		if c_progress < 8:
			c_progress += by_hand.randi_range(1, 3)
		else:
			turns_not_taken += 1
		if c_progress >= 8:
			c_progress = 0
		by_hand.randi_range(1, 3)
		by_hand.randi_range(1, 2)
		by_hand.randi_range(0, 2)
		var forms := _draw_forming(by_hand)
		if forms:
			threats += 1
		if by_hand.randf() < 0.1:
			events += 1
			var event := by_hand.randi_range(0, 2)
			if EVENT_SIZES.has(event):
				by_hand.randi_range(EVENT_SIZES[event][0], EVENT_SIZES[event][1])
		var error := _expect_all([
			["T7 seed %d progress of a" % seed_value, state.tasks[0].progress, roll],
			["T7 seed %d progress of b" % seed_value, state.tasks[1].progress, 0],
			["T7 seed %d progress of c" % seed_value, state.tasks[2].progress, c_progress],
			["T7 seed %d threat is set" % seed_value, state.threat != null, forms],
			["T7 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return _expect_all([
		["T7 seeds in which third takes no turn", turns_not_taken, 32],
		["T7 seeds in which a threat forms", threats, 12],
		["T7 seeds in which an event happens", events, 15],
	])


## The first task in `tasks` that is the response task, or null.
func _response_task(state: GameState) -> SimTask:
	for task in state.tasks:
		if task.is_response:
			return task
	return null


## The task in `tasks` with this id, or null.
func _task(state: GameState, id: String) -> SimTask:
	for task in state.tasks:
		if task.id == id:
			return task
	return null


## The progress of the task in `tasks` with this id, or "-" if it is not there.
func _progress_of(state: GameState, id: String) -> Variant:
	var task := _task(state, id)
	if task == null:
		return "-"
	return task.progress


## A new game with seed 28, played for 40 ticks. Before each tick illyana answers
## a threat that nobody is on, and then everyone free and uninjured is assigned.
## Returns [label, value] rows, or an empty list if an assignment was refused.
func _play_t8() -> Array:
	var state := GameState.new(_rng(28))
	var materials_after_tribute := []
	for tick in range(1, 41):
		var response := _response_task(state)
		if response != null and response.assigned_subordinates.is_empty() \
				and not state.subordinates[2].is_injured:
			if not state.assign_subordinate_to_task("illyana", response.id):
				return []
		for subordinate in state.subordinates:
			if subordinate.current_task != "" or subordinate.is_injured:
				continue
			var task_id := "quota" if subordinate.id == "vex" else "harvest"
			if not state.assign_subordinate_to_task(subordinate.id, task_id):
				return []
		state.advance_tick()
		if tick in [7, 17, 27, 37]:
			materials_after_tribute.append(state.resources.materials)
	var arrived_progress := []
	for id: String in ["informants", "nobles", "garrison"]:
		arrived_progress.append(_progress_of(state, id))
	return [
		["day", state.day],
		["cause", state.game_over_cause()],
		["hungry lines", _lines_with(state, "went hungry")],
		["resources", _amounts(state)],
		["days until due", state.tribute.days_until_due],
		["amount", state.tribute.amount],
		["tribute lines", _lines_with(state, "tribute")],
		["Materials after ticks 7, 17, 27 and 37", materials_after_tribute],
		["hungry_days", state.population.hungry_days],
		["threat", _threat_text(state)],
		["frozen_days", state.frozen_days],
		["injured_days", _injured_days(state)],
		["days on which a threat forms", _days_of(state, "THREAT: ")],
		["days on which a threat is averted", _days_of(state, " was averted.")],
		["raid lines", _lines_with(state, " struck ")],
		["outbreak lines", _lines_with(state, "has broken out")],
		["put-down lines", _lines_with(state, "was put down")],
		["arrival lines", _lines_with(state, "NEW TASK: ")],
		["tasks at the end", _task_ids(state.tasks)],
		["progress of the tasks that arrived", arrived_progress],
		["informant_days", state.informant_days],
		["favours", _favours(state)],
		["events_log", Array(state.events_log)],
		["progress and workers", _progress_and_workers(state)],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["rng.state", state.rng.state],
	]


## The start of each line that contains this text, such as "Day 7".
func _days_of(state: GameState, text: String) -> Array:
	return _lines_with(state, text).map(func(line: String) -> String: return line.get_slice(":", 0))


func test_t8_same_seed_same_result() -> String:
	var first := _play_t8()
	var second := _play_t8()
	if first.is_empty() or second.is_empty():
		return "T8: an assignment was refused"
	# The first rows of _play_t8, in the same order.
	var expected := [41, NONE, [], [128, 44, 69], 7, 70, [
		"Day 8: Imperial tribute of 30 Materials paid.",
		"Day 18: Imperial tribute of 40 Materials paid.",
		"Day 28: Imperial tribute of 50 Materials paid.",
		"Day 38: Imperial tribute of 60 Materials paid.",
	], [72, 90, 108, 113], 0, "-", 0, [0, 0, 0],
		["Day 7", "Day 17", "Day 23", "Day 27"], ["Day 10", "Day 26"],
		["Day 21: The large underhive gang raid struck and took 30 Biologics."],
		["Day 31: The large riot has broken out."],
		["Day 33: The large riot was put down after 2 days."],
		[
			"Day 7: NEW TASK: Informant Network is now available.",
			"Day 8: NEW TASK: Court the Noble Houses is now available.",
			"Day 10: NEW TASK: Court the Garrison is now available.",
		],
		["quota", "harvest", "audit", "informants", "nobles", "garrison"], [0, 0, 0], 0, [0, 0],
	]
	for i in expected.size():
		var error := _expect("T8 " + first[i][0], first[i][1], expected[i])
		if error != "":
			return error
	for i in first.size():
		var error := _expect("T8 second run, %s" % first[i][0], second[i][1], first[i][1])
		if error != "":
			return error
	return ""


func test_t9_log_is_never_trimmed() -> String:
	var state := _state()
	state.add_task("watch", "Long Watch", LOGISTICS, 10, "", 1000)
	if not state.assign_subordinate_to_task("agent", "watch"):
		return "T9: assigning agent to watch was refused"
	state.rng.seed = 1
	for tick in range(1, 201):
		var before := state.events_log.duplicate()
		# So that no tribute is missed and no day is hungry, whatever the seed.
		state.resources.materials = 1000
		state.resources.biologics = 1000
		state.advance_tick()
		if state.events_log.slice(0, before.size()) != before:
			return "T9 tick %d: earlier log lines changed" % tick
	for line in state.events_log:
		if not line.begins_with("Day "):
			return "T9: line does not start with 'Day ': %s" % line
	for riot_day in range(61, 202):
		if _lines_with(state, "Day %d: The riot " % riot_day).is_empty():
			return "T9: the riot wrote no line on day %d" % riot_day
	return _expect_all([
		["T9 number of lines", state.events_log.size(), 253],
		["T9 threat", _threat_text(state), "small riot, 0, 141"],
		["T9 outbreak lines", _lines_with(state, "has broken out"),
				["Day 61: The small riot has broken out."]],
		["T9 first injury", _lines_with(state, "The riot injured Test Administrator")[0],
				"Day 62: The riot injured Test Administrator, who cannot be assigned for 3 days."],
		["T9 progress of watch", state.tasks[0].progress, 61],
		["T9 first line", state.events_log[0],
				"Day 2: Test Administrator made 1 progress on Long Watch"],
		["T9 day", state.day, 201],
		["T9 amount", state.tribute.amount, 230],
		["T9 is_game_over", state.is_game_over(), false],
	])


func test_t10_no_scene() -> String:
	if (Engine.get_main_loop() as SceneTree).current_scene != null:
		return "T10: a scene is loaded, so this test shows nothing"
	var state := GameState.new(RandomNumberGenerator.new())
	state.advance_tick()
	return _expect("T10 day", state.day, 2)


# The recorded scenarios.

## Compares one draw with the table. The message blames the generator, because
## the simulation is not involved.
func _check_draw(label: String, actual: Variant, expected: Variant) -> String:
	var same: bool
	if expected is float:
		same = absf(actual - expected) <= 0.0001
	else:
		same = actual == expected
	if same:
		return ""
	return ("%s: GODOT'S GENERATOR HAS CHANGED, the simulation is not at fault. "
			+ "Record the tables again (hub/specs/daily-tick.md). Expected %s, got %s") % [
			label, str(expected), str(actual)]


## Makes the draws of three starting subordinates and compares them.
func _check_construction_draws(label: String, rng: RandomNumberGenerator, rows: Array) -> String:
	for row: Array in rows:
		for i in row.size():
			var actual: Variant
			if row[i] is float:
				actual = rng.randf()
			else:
				# The last draw is the need. The others are die types.
				actual = rng.randi_range(0, 5 if i == row.size() - 1 else 2)
			var error := _check_draw("%s construction draw %s" % [label, str(row)], actual, row[i])
			if error != "":
				return error
	return ""


## Makes the draws of every tick in the table and compares them.
func _check_tick_draws(label: String, rng: RandomNumberGenerator, rows: Array) -> String:
	for tick in range(1, rows.size() + 1):
		var row: Array = rows[tick - 1]
		var actual := []
		for sides: int in row[0]:
			actual.append(rng.randi_range(1, sides))
		actual.append(rng.randi_range(1, 3))
		actual.append(rng.randi_range(1, 2))
		actual.append(rng.randi_range(0, 2))
		var threat := []
		for draw: Variant in row[3]:
			if draw is Array:
				threat.append(draw[0])
				actual.append(rng.randi_range(0, draw[1]))
			else:
				threat.append(draw)
				actual.append(rng.randf())
		var event: Array = row[4]
		if not event.is_empty():
			actual.append(rng.randf())
		if event.size() > 1:
			actual.append(rng.randi_range(0, 2))
		if event.size() > 2:
			var sizes: Array = EVENT_SIZES[event[1]]
			actual.append(rng.randi_range(sizes[0], sizes[1]))
		var expected: Array = row[1] + row[2] + threat + event
		for i in expected.size():
			var error := _check_draw("%s tick %d draw %d" % [label, tick, i + 1], actual[i], expected[i])
			if error != "":
				return error
	return ""


## Ticks once per row of `states`, comparing every column after each tick.
## `actions` maps a tick to what is done after it, as _do_all takes it.
## The game must be over, with this cause, from tick `over_from` on, or never if
## that is 0. `after_tick` is called with the tick and the state before those
## actions, and returns "" or a message.
func _check_ticks(label: String, state: GameState, task_ids: Array[String], states: Array, actions: Dictionary, over_from: int = 0, cause: GameState.GameOverCause = NONE, after_tick: Callable = Callable()) -> String:
	# Completed tasks leave `tasks`, so keep hold of them from the start.
	var by_id := {}
	for task in state.tasks + state.completed_tasks:
		by_id[task.id] = task
	var columns: Array = ["day"] + Array(task_ids) + ["response", "informants", "garrison",
			"nobles", "Materials", "Biologics", "Minerals", "days until due", "amount",
			"hungry days", "threat", "frozen", "injured", "informant days", "favours",
			"delayed, held"]
	for tick in range(1, states.size() + 1):
		state.advance_tick()
		var actual := [state.day]
		for id in task_ids:
			actual.append(by_id[id].progress)
		# Each threat has a new response task, and the other three arrive later.
		for id: String in ["response", "informants", "garrison"]:
			actual.append(_progress_of(state, id))
		# Finishing `nobles` raises what it needs.
		var nobles := _task(state, "nobles")
		actual.append("-" if nobles == null else "%d/%d" % [nobles.progress, nobles.required_progress])
		actual.append_array(_amounts(state))
		actual.append(state.tribute.days_until_due)
		actual.append(state.tribute.amount)
		actual.append(state.population.hungry_days)
		actual.append(_threat_text(state))
		actual.append(state.frozen_days)
		actual.append(_injured_days(state))
		actual.append(state.informant_days)
		actual.append(_favours(state))
		actual.append(_delayed_and_held(state))
		if states[tick - 1].size() != columns.size():
			return "%s: row %d of the table has the wrong number of columns" % [label, tick]
		for i in columns.size():
			var error := _expect("%s tick %d, %s" % [label, tick, columns[i]], actual[i], states[tick - 1][i])
			if error != "":
				return error
		var cause_error := _expect("%s tick %d, game_over_cause" % [label, tick],
				state.game_over_cause(), cause if over_from > 0 and tick >= over_from else NONE)
		if cause_error != "":
			return cause_error
		if after_tick.is_valid():
			var extra_error: String = after_tick.call(tick, state)
			if extra_error != "":
				return extra_error
		var action_error := _do_all("%s after tick %d" % [label, tick], state, actions.get(tick, []))
		if action_error != "":
			return action_error
	return ""


## Does each action in turn: a [subordinate, task] assignment, or a
## [method, values] call as _check_call takes it. Returns "" if all were accepted.
func _do_all(label: String, state: GameState, actions: Array) -> String:
	for action: Array in actions:
		var error := _check_call(label, state, action[0], action[1]) if action[1] is Array \
				else _assign_all(label, state, [action])
		if error != "":
			return error
	return ""


## Calls in a favour, which must be accepted and make no draws. `expected` is what
## the state must be straight after it: day, favours, days until due, amount,
## delayed and held, the threat, the progress of the response task, and vex's task.
func _check_call(label: String, state: GameState, method: String, expected: Array) -> String:
	var rng_state := state.rng.state
	var accepted: bool = state.call(method)
	return _expect_all([
		["%s, %s()" % [label, method], accepted, true],
		["%s, rng.state after %s()" % [label, method], state.rng.state, rng_state],
		["%s, values after %s()" % [label, method], [
			state.day, _favours(state), state.tribute.days_until_due, state.tribute.amount,
			_delayed_and_held(state), _threat_text(state), _progress_of(state, "response"),
			state.subordinates[0].current_task,
		], expected],
	])


## Makes each [subordinate, task] assignment in turn. Returns "" if all were
## accepted.
func _assign_all(label: String, state: GameState, pairs: Array) -> String:
	for pair: Array in pairs:
		if not state.assign_subordinate_to_task(pair[0], pair[1]):
			return "%s: assigning %s to %s was refused" % [label, pair[0], pair[1]]
	return ""


func _check_end(label: String, state: GameState, log_lines: Array, completed: Array, by_hand: RandomNumberGenerator) -> String:
	for i in mini(state.events_log.size(), log_lines.size()):
		var error := _expect("%s log line %d" % [label, i + 1], state.events_log[i], log_lines[i])
		if error != "":
			return error
	return _expect_all([
		[label + " number of log lines", state.events_log.size(), log_lines.size()],
		[label + " completed_tasks", _task_ids(state.completed_tasks), completed],
		[label + " final rng.state (a draw was missed or added)", state.rng.state, by_hand.state],
	])


func test_t11_scenario_a() -> String:
	var by_hand := _rng(997)
	var error := _check_construction_draws("T11", by_hand, A_CONSTRUCTION_DRAWS)
	if error == "":
		error = _check_tick_draws("T11", by_hand, A_DRAWS)
	if error != "":
		return error

	var state := GameState.new(_rng(997))
	error = _assign_all("T11 at the start", state,
			[["vex", "quota"], ["korrath", "harvest"], ["illyana", "audit"]])
	if error == "":
		error = _check_ticks("T11", state, A_TASKS, A_STATES, {
			2: [["korrath", "harvest"]],
			3: [["vex", "quota"]],
			5: [["korrath", "harvest"], ["illyana", "quota"]],
			7: [["vex", "quota"], ["korrath", "harvest"], ["illyana", "quota"]],
			8: [["illyana", "response"]],
			9: [["korrath", "harvest"]],
			10: [["illyana", "quota"]],
			11: [["vex", "quota"], ["korrath", "harvest"], ["illyana", "quota"]],
			13: [["korrath", "harvest"]],
			14: [["vex", "quota"], ["illyana", "quota"]],
			15: [["korrath", "harvest"]],
			16: [["vex", "quota"], ["illyana", "quota"]],
			17: [["korrath", "harvest"]],
		})
	if error == "":
		error = _check_end("T11", state, A_LOG, ["audit"], by_hand)
	if error != "":
		return error
	return _expect("T11 tasks at the end", _workers(state), [["quota", []], ["harvest", ["korrath"]],
			["nobles", []], ["informants", []], ["garrison", []]])


## The subordinates of scenarios B and C, with no tasks and no Minerals.
func _agents_state(materials: int, biologics: int) -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	var one := Subordinate.new("one", "Agent One", _pool([10, 6]), _pool([6]), _pool([3]), "Rare spices")
	one.need_fulfilled = true
	var two := Subordinate.new("two", "Agent Two", _pool([6]), _pool([3, 10]), _pool([6]))
	state.subordinates = [one, two]
	state.tasks = []
	state.resources.materials = materials
	state.resources.biologics = biologics
	state.resources.minerals = 0
	return state


func test_t12_scenario_b() -> String:
	var by_hand := _rng(88)
	var error := _check_tick_draws("T12", by_hand, B_DRAWS)
	if error != "":
		return error

	var state := _agents_state(25, 0)
	state.add_task("sweep", "Sweep", SECURITY, 20)
	state.add_task("crop", "Crop", LOGISTICS, 30, "", -1, BIOLOGICS, 25)
	error = _assign_all("T12 at the start", state, [["one", "crop"], ["two", "sweep"]])
	if error != "":
		return error
	state.rng.seed = 88
	error = _check_ticks("T12", state, B_TASKS, B_STATES, {
		3: [["one", "crop"], ["two", "crop"]],
		5: [["two", "response"]],
		6: [["one", "crop"], ["two", "crop"]],
	}, 7, TRIBUTE)
	if error == "":
		error = _check_end("T12", state, B_LOG, ["sweep"], by_hand)
	if error == "":
		error = _expect("T12 tasks at the end", _workers(state),
				[["crop", ["one", "two"]], ["informants", []], ["garrison", []]])
	if error == "":
		error = _check_ten_more_ticks("T12", state, B_TASKS, B_STATES.back(), TRIBUTE)
	if error != "":
		return error
	return _check_end("T12 after ten more ticks,", state, B_LOG, ["sweep"], by_hand)


func test_t13_scenario_c() -> String:
	var by_hand := _rng(43)
	var error := _check_tick_draws("T13", by_hand, C_DRAWS)
	if error != "":
		return error

	var state := _agents_state(10, 35)
	state.add_task("ore", "Ore", LOGISTICS, 20, "", -1, MATERIALS, 10)
	state.add_task("tally", "Tally", LOGISTICS, 10, "", 6)
	error = _assign_all("T13 at the start", state, [["one", "ore"], ["two", "tally"]])
	if error != "":
		return error
	state.rng.seed = 43
	error = _check_ticks("T13", state, C_TASKS, C_STATES, {
		2: [["one", "ore"]],
		4: [["one", "ore"]],
		6: [["one", "ore"], ["two", "ore"]],
		8: [["one", "ore"], ["two", "ore"]],
		10: [["one", "ore"], ["two", "ore"]],
	}, 12, FAMINE)
	if error == "":
		error = _check_end("T13", state, C_LOG, ["tally"], by_hand)
	if error == "":
		error = _expect_all([
			["T13 tasks at the end", _workers(state),
					[["ore", []], ["informants", []], ["nobles", []], ["garrison", []]]],
			["T13 current tasks at the end", _current_tasks(state), ["", ""]],
		])
	if error == "":
		error = _assign_all("T13 after the famine", state, [["one", "ore"]])
	if error == "":
		error = _check_ten_more_ticks("T13", state, C_TASKS, C_STATES.back(), FAMINE)
	if error != "":
		return error
	return _check_end("T13 after ten more ticks,", state, C_LOG, ["tally"], by_hand)


func test_t29_scenario_d() -> String:
	var by_hand := _rng(286)
	var error := _check_construction_draws("T29", by_hand, D_CONSTRUCTION_DRAWS)
	if error == "":
		error = _check_tick_draws("T29", by_hand, D_DRAWS)
	if error != "":
		return error

	var state := GameState.new(_rng(286))
	error = _assign_all("T29 at the start", state, [["vex", "quota"], ["korrath", "harvest"]])
	if error == "":
		error = _check_ticks("T29", state, D_TASKS, D_STATES, {
			1: [["illyana", "audit"]],
			2: [["vex", "quota"], ["korrath", "harvest"]],
			4: [["vex", "quota"], ["korrath", "harvest"]],
			8: [["korrath", "response"], ["illyana", "audit"]],
			9: [["illyana", "harvest"]],
			10: [["vex", "quota"]],
			11: [["korrath", "harvest"]],
			12: [["korrath", "harvest"], ["illyana", "harvest"]],
			13: [["vex", "quota"]],
			14: [["korrath", "harvest"], ["illyana", "harvest"]],
		}, 0, NONE, _check_d_workers)
	if error == "":
		error = _check_end("T29", state, D_LOG, ["audit"], by_hand)
	if error != "":
		return error
	return _expect("T29 tasks at the end", _workers(state), [["quota", ["vex"]], ["harvest", []],
			["informants", []], ["nobles", []], ["garrison", []]])


## Who is on each task while someone is injured and after korrath has moved to the
## response task, and that the audit refuses illyana while injured.
func _check_d_workers(tick: int, state: GameState) -> String:
	var workers := {
		5: [["quota", ["vex"]], ["harvest", ["korrath"]], ["audit", []], ["response", []],
				["informants", []]],
		6: [["quota", ["vex"]], ["harvest", ["korrath"]], ["audit", []], ["response", []],
				["informants", []]],
		7: [["quota", []], ["harvest", ["korrath"]], ["audit", []], ["response", []],
				["informants", []], ["nobles", []]],
		9: [["quota", []], ["harvest", []], ["response", ["korrath"]],
				["informants", []], ["nobles", []]],
	}
	if not workers.has(tick):
		return ""
	var label := "T29 tick %d, " % tick
	var error := _expect_all([
		[label + "workers", _workers(state), workers[tick]],
		[label + "illyana's current_task", state.subordinates[2].current_task, ""],
	])
	if error != "" or tick == 9:
		return error
	var before := _snapshot(state)
	return _expect_all([
		[label + "illyana to audit", state.assign_subordinate_to_task("illyana", "audit"), false],
		[label + "state after the refusal", _snapshot(state), before],
	])


func test_t35_scenario_e() -> String:
	var by_hand := _rng(977)
	var error := _check_construction_draws("T35", by_hand, E_CONSTRUCTION_DRAWS)
	if error == "":
		error = _check_tick_draws("T35", by_hand, E_DRAWS)
	if error != "":
		return error

	var state := GameState.new(_rng(977))
	error = _assign_all("T35 at the start", state,
			[["vex", "quota"], ["korrath", "harvest"], ["illyana", "audit"]])
	if error == "":
		error = _check_ticks("T35", state, E_TASKS, E_STATES, {
			1: [["vex", "response"]],
			4: [["korrath", "informants"]],
			5: [["illyana", "informants"]],
			6: [["illyana", "quota"]],
			7: [["vex", "nobles"]],
			8: [["illyana", "nobles"]],
			9: [["korrath", "nobles"]],
			10: [["call_in_tribute_hold", [11, [0, 0], 7, 40, [false, true], "-", "-", ""]],
					["vex", "nobles"], ["korrath", "nobles"], ["illyana", "nobles"]],
			13: [["call_in_tribute_delay", [14, [0, 0], 9, 40, [true, true], "-", "-", ""]],
					["vex", "harvest"], ["korrath", "garrison"], ["illyana", "garrison"]],
			15: [["vex", "response"]],
			16: [["call_in_garrison", [17, [0, 0], 6, 40, [true, true], "-", "-", ""]],
					["vex", "harvest"], ["korrath", "harvest"], ["illyana", "quota"]],
			17: [["vex", "harvest"], ["korrath", "harvest"]],
			19: [["vex", "quota"], ["korrath", "harvest"]],
			21: [["vex", "informants"], ["illyana", "informants"]],
		})
	if error == "":
		error = _check_end("T35", state, E_LOG, ["audit"], by_hand)
	if error != "":
		return error
	return _expect("T35 tasks at the end", _workers(state), [["quota", []], ["harvest", ["korrath"]],
			["informants", ["vex", "illyana"]], ["garrison", []], ["nobles", []]])


## Ticks ten times after the end of the game. Every column stays as in `row`.
func _check_ten_more_ticks(label: String, state: GameState, task_ids: Array[String], row: Array, cause: GameState.GameOverCause) -> String:
	var same_rows := []
	for i in 10:
		same_rows.append(row)
	return _check_ticks(label + " after the end,", state, task_ids, same_rows, {}, 1, cause)


# Game over.

const PUSH_LINES := [
	"Day 2: Test Administrator made 4 progress on Last Push",
	"Day 2: Task 'Last Push' completed!",
]


## The setup of T14 with these values, after its one tick. Null if the
## assignment was refused.
func _push_state_after_tick(materials: int, biologics: int = 30, hungry_days: int = 0, days_until_due: int = 1) -> GameState:
	var state := _state()
	state.resources.materials = materials
	state.resources.biologics = biologics
	state.population.hungry_days = hungry_days
	state.tribute.days_until_due = days_until_due
	state.add_task("push", "Last Push", LOGISTICS, 1)
	if not state.assign_subordinate_to_task("agent", "push"):
		return null
	state.rng.seed = 2187
	state.advance_tick()
	return state


## The state of the generator after the draws of that tick. A famine stops the
## day before the forming check, and a missed tribute before the event check.
func _push_rng_state(cause: GameState.GameOverCause) -> int:
	var by_hand := _rng(2187)
	by_hand.randi_range(1, 6)
	by_hand.randi_range(1, 3)
	by_hand.randi_range(1, 2)
	by_hand.randi_range(0, 2)
	if cause != FAMINE:
		by_hand.randf()
	if cause == NONE:
		by_hand.randf()
		by_hand.randi_range(0, 2)
	return by_hand.state


## Everything about that tick. `log_end` is what follows the two task lines. The
## amount grows when the tribute is paid, and then `nobles` arrives.
func _check_push(label: String, state: GameState, resources: Array, days_until_due: int, amount: int, hungry_days: int, cause: GameState.GameOverCause, log_end: Array) -> String:
	var next_draws := {NONE: 838, TRIBUTE: 602, FAMINE: 640}
	return _expect_all([
		[label + "day", state.day, 2],
		[label + "resources", _amounts(state), resources],
		[label + "days until due", state.tribute.days_until_due, days_until_due],
		[label + "amount", state.tribute.amount, amount],
		[label + "failed", state.tribute.failed, cause == TRIBUTE],
		[label + "population size", state.population.size, 4000],
		[label + "hungry_days", state.population.hungry_days, hungry_days],
		[label + "starved", state.population.starved, cause == FAMINE],
		[label + "cause", state.game_over_cause(), cause],
		[label + "is_game_over", state.is_game_over(), cause != NONE],
		[label + "tasks", _task_ids(state.tasks), ["nobles"] if amount > 30 else []],
		[label + "completed_tasks", _task_ids(state.completed_tasks), ["push"]],
		[label + "current_task", _current_tasks(state), [""]],
		[label + "threat", _threat_text(state), "-"],
		[label + "frozen_days", state.frozen_days, 0],
		[label + "log", Array(state.events_log), PUSH_LINES + log_end],
		[label + "rng.state", state.rng.state, _push_rng_state(cause)],
		[label + "next draw", state.rng.randi_range(1, 1000), next_draws[cause]],
	])


func test_t14_failing_tick() -> String:
	# [materials, resources after, days until due, amount, cause, end of the log]
	for case: Array in [
		[26, [29, 28, 21], 0, 30, TRIBUTE, [MISSED_DAY_2]],
		[27, [0, 28, 21], 10, 40, NONE, [PAID_DAY_2, NOBLES_DAY_2, CONVOY_DAY_2]],
	]:
		var state := _push_state_after_tick(case[0])
		if state == null:
			return "T14: assigning agent to push was refused"
		var error := _check_push("T14 Materials %d, " % case[0], state, case[1], case[2], case[3],
				0, case[4], case[5])
		if error != "":
			return error
	return ""


## Everything that must stay the same after game over, as [label, value] rows.
func _snapshot(state: GameState) -> Array:
	var subordinates := []
	for subordinate in state.subordinates:
		subordinates.append([subordinate.id, subordinate.current_task, subordinate.injured_days])
	return [
		["day", state.day],
		["days until due", state.tribute.days_until_due],
		["amount", state.tribute.amount],
		["failed", state.tribute.failed],
		["delayed, held", _delayed_and_held(state)],
		["population size", state.population.size],
		["hungry_days", state.population.hungry_days],
		["starved", state.population.starved],
		["cause", state.game_over_cause()],
		["resources", _amounts(state)],
		["threat", _threat_text(state)],
		["frozen_days", state.frozen_days],
		["informant_days", state.informant_days],
		["favours", _favours(state)],
		["tasks", _progress_and_workers(state)],
		["completed_tasks", _task_ids(state.completed_tasks)],
		["subordinates", subordinates],
		["events_log", state.events_log.duplicate()],
		["rng.state", state.rng.state],
	]


## Compares _snapshot with an earlier one.
func _check_as_noted(label: String, state: GameState, noted: Array) -> String:
	var now := _snapshot(state)
	for i in noted.size():
		var error := _expect("%s, %s" % [label, noted[i][0]], now[i][1], noted[i][1])
		if error != "":
			return error
	return ""


## Ticks this many times. Everything in _snapshot must stay as it was.
func _check_nothing_changes(label: String, state: GameState, ticks: int) -> String:
	var noted := _snapshot(state)
	for tick in range(1, ticks + 1):
		state.advance_tick()
		var error := _check_as_noted("%s extra tick %d" % [label, tick], state, noted)
		if error != "":
			return error
	return ""


## Adds task `later` to a game that is over and ticks ten more times.
func _check_later_is_not_worked(label: String, state: GameState) -> String:
	state.add_task("later", "Later", LOGISTICS, 10)
	if not state.assign_subordinate_to_task("agent", "later"):
		return label + ": assigning agent to later was refused"
	var error := _check_nothing_changes(label, state, 10)
	if error != "":
		return error
	return _expect_all([
		[label + " progress of later", state.tasks[0].progress, 0],
		[label + " later is assigned to", _workers(state), [["later", ["agent"]]]],
	])


func test_t15_nothing_changes_after_a_miss() -> String:
	var state := _push_state_after_tick(26)
	if state == null:
		return "T15: assigning agent to push was refused"
	var error := _check_later_is_not_worked("T15", state)
	if error != "":
		return error
	return _expect_all([
		["T15 day", state.day, 2],
		["T15 days until due", state.tribute.days_until_due, 0],
		["T15 resources", _amounts(state), [29, 28, 21]],
		["T15 number of log lines", state.events_log.size(), 3],
		["T15 last line", state.events_log[-1], MISSED_DAY_2],
	])


func test_t16_a_miss_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.materials = 26
		state.tribute.days_until_due = 1
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var income := by_hand.randi_range(1, 3)
		by_hand.randi_range(1, 2)
		by_hand.randi_range(0, 2)
		var forms := _draw_forming(by_hand)
		var error := _expect_all([
			["T16 seed %d forms a threat" % seed_value, forms, seed_value in FORMING_SEEDS],
			["T16 seed %d number of lines" % seed_value, state.events_log.size(), 3 if forms else 1],
			["T16 seed %d threat line first" % seed_value,
					state.events_log[0].contains("THREAT"), forms],
			["T16 seed %d informants line" % seed_value, state.events_log.find(INFORMANTS_DAY_2),
					1 if forms else -1],
			["T16 seed %d tasks" % seed_value, _task_ids(state.tasks),
					["response", "informants"] if forms else []],
			["T16 seed %d last line" % seed_value, state.events_log[-1], MISSED_DAY_2],
			["T16 seed %d Materials" % seed_value, state.resources.materials, 26 + income],
			["T16 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return ""


func test_t17_new_game_after_game_over() -> String:
	# [cause, resources after the first game's tick, its log, resources after the
	# second game's tick]
	for case: Array in [
		[TRIBUTE, [2, 28, 20], [MISSED_DAY_2], [53, 27, 28]],
		[FAMINE, [52, 0, 20], [HUNGRY_DAY_2 % 2, FAMINE_DAY_2], [53, 27, 21]],
	]:
		var label := "T17 %s" % ("tribute" if case[0] == TRIBUTE else "famine")
		var rng := _rng(8)
		var first := GameState.new(rng)
		if case[0] == TRIBUTE:
			first.resources.materials = 0
			first.tribute.days_until_due = 1
		else:
			first.resources.biologics = 0
			first.population.hungry_days = 2
		first.advance_tick()
		var error := _expect_all([
			[label + ", first game's cause", first.game_over_cause(), case[0]],
			[label + ", first game's resources", _amounts(first), case[1]],
			[label + ", first game's log", Array(first.events_log), case[2]],
		])
		if error != "":
			return error

		var second := GameState.new(rng)
		error = _check_new_game(label + ", second game's", second)
		if error != "":
			return error
		second.advance_tick()
		error = _expect_all([
			[label + ", second game's day after a tick", second.day, 2],
			[label + ", second game's days until due after a tick", second.tribute.days_until_due, 6],
			[label + ", second game's resources after a tick", _amounts(second), case[3]],
			[label + ", second game's hungry_days after a tick", second.population.hungry_days, 0],
			[label + ", first game's day", first.day, 2],
			[label + ", first game is still over", first.game_over_cause(), case[0]],
		])
		if error != "":
			return error
	return ""


func test_t18_a_payout_a_raid_and_a_tribute() -> String:
	# [forge pays, farm pays, cause, resources, hungry_days, days until due,
	# amount, threat, tasks, lines after the four task lines, next draw]
	for case: Array in [
		[5, 3, NONE, [0, 0, 21], 0, 10, 40, "-", ["forge", "farm", "informants", "garrison", "nobles"], [
			RAID_DAY_3,
			GARRISON_DAY_3,
			"Day 3: Imperial tribute of 30 Materials paid.",
			NOBLES_DAY_3,
			"Day 3: Merchant convoy arrives with trade opportunities.",
		], 182],
		[5, 2, FAMINE, [45, 0, 21], 3, 0, 30, "small bandit, 1, 0", ["forge", "farm", "response", "informants"], [
			"Day 3: The city went hungry. It needed 4 Biologics and had 3.",
			"Day 3: FAMINE: The city has starved.",
		], 275],
		[4, 3, TRIBUTE, [29, 0, 21], 0, 0, 30, "-", ["forge", "farm", "informants", "garrison"], [
			RAID_DAY_3,
			GARRISON_DAY_3,
			"Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		], 275],
	]:
		var label := "T18 Forge %d, Farm %d, " % [case[0], case[1]]
		var state := _forge_and_farm_after_tick(case[0], case[1])
		if state == null:
			return label + "an assignment was refused"
		var error := _expect_all([
			[label + "cause", state.game_over_cause(), case[2]],
			[label + "resources", _amounts(state), case[3]],
			[label + "hungry_days", state.population.hungry_days, case[4]],
			[label + "days until due", state.tribute.days_until_due, case[5]],
			[label + "amount", state.tribute.amount, case[6]],
			[label + "threat", _threat_text(state), case[7]],
			[label + "tasks", _task_ids(state.tasks), case[8]],
			[label + "log after the task lines", Array(state.events_log.slice(4)), case[9]],
			[label + "next draw", state.rng.randi_range(1, 1000), case[10]],
		])
		if error != "":
			return error
	return ""


# Famine.

func test_t19_starving_day() -> String:
	# [biologics, resources after, hungry_days, cause, end of the log]
	for case: Array in [
		[1, [53, 0, 21], 3, FAMINE, [HUNGRY_DAY_2 % 3, FAMINE_DAY_2]],
		[2, [53, 0, 21], 0, NONE, [CONVOY_DAY_2]],
	]:
		var state := _push_state_after_tick(50, case[0], 2, 5)
		if state == null:
			return "T19: assigning agent to push was refused"
		var error := _check_push("T19 Biologics %d, " % case[0], state, case[1], 4, 30, case[2],
				case[3], case[4])
		if error != "":
			return error
	return ""


func test_t20_nothing_changes_after_a_famine() -> String:
	var state := _push_state_after_tick(50, 1, 2, 5)
	if state == null:
		return "T20: assigning agent to push was refused"
	var error := _check_later_is_not_worked("T20", state)
	if error != "":
		return error
	error = _expect_all([
		["T20 day", state.day, 2],
		["T20 days until due", state.tribute.days_until_due, 4],
		["T20 resources", _amounts(state), [53, 0, 21]],
		["T20 hungry_days", state.population.hungry_days, 3],
		["T20 starved", state.population.starved, true],
		["T20 number of log lines", state.events_log.size(), 4],
		["T20 last line", state.events_log[-1], FAMINE_DAY_2],
	])
	if error != "":
		return error
	state.resources.materials = 1000
	state.resources.biologics = 1000
	return _check_nothing_changes("T20 with late food,", state, 1)


func test_t21_famine_on_the_day_a_tribute_is_due() -> String:
	# [materials, resources after]
	for case: Array in [[1000, [1003, 0, 21]], [0, [3, 0, 21]]]:
		var state := _push_state_after_tick(case[0], 1, 2, 1)
		if state == null:
			return "T21: assigning agent to push was refused"
		var error := _check_push("T21 Materials %d, " % case[0], state, case[1], 0, 30, 3, FAMINE,
				[HUNGRY_DAY_2 % 3, FAMINE_DAY_2])
		if error != "":
			return error
	return ""


func test_t22_hungry_on_the_day_a_tribute_is_due() -> String:
	# [materials, resources after, days until due, amount, cause, lines after the hungry line]
	for case: Array in [
		[26, [29, 0, 21], 0, 30, TRIBUTE, [MISSED_DAY_2]],
		[27, [0, 0, 21], 10, 40, NONE, [PAID_DAY_2, NOBLES_DAY_2, CONVOY_DAY_2]],
	]:
		var state := _push_state_after_tick(case[0], 1, 1, 1)
		if state == null:
			return "T22: assigning agent to push was refused"
		var error := _check_push("T22 Materials %d, " % case[0], state, case[1], case[2], case[3], 2,
				case[4], [HUNGRY_DAY_2 % 3] + case[5])
		if error != "":
			return error
	return ""


func test_t23_a_famine_for_any_roll() -> String:
	for seed_value in range(1, 101):
		var state := _state()
		state.resources.biologics = 1
		state.population.hungry_days = 2
		state.rng.seed = seed_value
		state.advance_tick()

		var by_hand := _rng(seed_value)
		var materials := by_hand.randi_range(1, 3)
		var biologics := by_hand.randi_range(1, 2)
		var minerals := by_hand.randi_range(0, 2)
		var error := _expect_all([
			["T23 seed %d log" % seed_value, Array(state.events_log),
					[HUNGRY_DAY_2 % (1 + biologics), FAMINE_DAY_2]],
			["T23 seed %d resources" % seed_value, _amounts(state), [50 + materials, 0, 20 + minerals]],
			["T23 seed %d threat" % seed_value, _threat_text(state), "-"],
			["T23 seed %d rng.state" % seed_value, state.rng.state, by_hand.state],
		])
		if error != "":
			return error
	return ""


# Threats that strike, stay open or are stopped in time.

## A test state on day 2, with the threat that forms with this seed and an empty
## log. Nobody is assigned.
func _state_with_threat(threat_seed: int, with_second: bool = false) -> GameState:
	var state := _state()
	if with_second:
		state.subordinates.append(_second())
	state.rng.seed = threat_seed
	state.advance_tick()
	state.events_log.clear()
	return state


func _set_resources(state: GameState, materials: int, biologics: int, minerals: int) -> void:
	state.resources.materials = materials
	state.resources.biologics = biologics
	state.resources.minerals = minerals


func test_t26_a_response_task_on_the_strike_day() -> String:
	var progress_line := "Day 3: Test Administrator made 4 progress on Stop the Bandit Raid"
	# [progress at the start, progress after, resources, days until due, amount,
	# cause, log, draws as in the DRAWS tables, next draw, tasks]
	for case: Array in [
		[8, 12, [0, 28, 21], 10, 40, NONE, [
			progress_line,
			"Day 3: Task 'Stop the Bandit Raid' completed!",
			"Day 3: The small outland bandit raid was averted.",
			GARRISON_DAY_3,
			"Day 3: Imperial tribute of 30 Materials paid.",
			NOBLES_DAY_3,
			"Day 3: Merchant convoy arrives with trade opportunities.",
		], [[6], [4], [3, 2, 1], [0.5230], [0.0729, 1]], 838, ["informants", "garrison", "nobles"]],
		[7, 11, [15, 28, 21], 0, 30, TRIBUTE, [
			progress_line,
			RAID_DAY_3,
			GARRISON_DAY_3,
			"Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		], [[6], [4], [3, 2, 1], [], []], 640, ["informants", "garrison"]],
	]:
		var label := "T26 progress %d, " % case[0]
		var by_hand := _rng(2187)
		var error := _check_tick_draws(label, by_hand, [case[7]])
		if error != "":
			return error

		var state := _state_with_threat(SMALL_BANDIT_SEED)
		_set_resources(state, 27, 30, 20)
		state.tribute.days_until_due = 1
		state.threat.days_left = 1
		var response := _response_task(state)
		response.progress = case[0]
		error = _assign_all(label, state, [["agent", "response"]])
		if error != "":
			return error
		state.rng.seed = 2187
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), case[6]],
			[label + "required", response.required_progress, 12],
			[label + "progress after", response.progress, case[1]],
			[label + "resources", _amounts(state), case[2]],
			[label + "days until due", state.tribute.days_until_due, case[3]],
			[label + "amount", state.tribute.amount, case[4]],
			[label + "cause", state.game_over_cause(), case[5]],
			[label + "threat", _threat_text(state), "-"],
			[label + "tasks", _task_ids(state.tasks), case[9]],
			[label + "completed_tasks", _task_ids(state.completed_tasks), []],
			[label + "current_task", _current_tasks(state), [""]],
			[label + "rng.state", state.rng.state, by_hand.state],
			[label + "next draw", state.rng.randi_range(1, 1000), case[8]],
		])
		if error != "":
			return error
	return ""


func test_t27_lost_food_is_missed_the_next_day() -> String:
	# [name, threat seed, Biologics, seed, resources after day 3, threat after day 3,
	# resources after day 4, threat after day 4, frozen_days after day 4, log of
	# day 3, log of day 4, next draw, tasks after day 4]
	for case: Array in [
		["gang raid", SMALL_GANG_SEED, 17, 11, [52, 0, 20], "-", [55, 0, 22], "small riot, 3, 0", 0, [
			"Day 3: The small underhive gang raid struck and took 14 Biologics.",
			GARRISON_DAY_3,
		], [
			"Day 4: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 4: THREAT: A small riot is forming. It strikes in 3 days.",
		], 49, ["informants", "garrison", "response"]],
		["riot", SMALL_RIOT_SEED, 8, 15, [51, 0, 20], "small riot, 0, 1", [53, 0, 21], "small riot, 0, 2", 1, [
			"Day 3: The small riot has broken out.",
			"Day 3: The riot destroyed 5 Biologics.",
		], [
			"Day 4: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 4: The riot froze work. Paying tasks will not advance tomorrow.",
		], 145, ["response", "informants"]],
	]:
		var label := "T27 %s, " % case[0]
		var state := _state_with_threat(case[1])
		_set_resources(state, 50, case[2], 20)
		state.threat.days_left = 1
		state.rng.seed = case[3]
		state.advance_tick()
		var error := _expect_all([
			[label + "day 3 log", Array(state.events_log), case[9]],
			[label + "day 3 resources", _amounts(state), case[4]],
			[label + "day 3 hungry_days", state.population.hungry_days, 0],
			[label + "day 3 threat", _threat_text(state), case[5]],
		])
		if error != "":
			return error
		state.advance_tick()
		error = _expect_all([
			[label + "whole log", Array(state.events_log), case[9] + case[10]],
			[label + "day 4 resources", _amounts(state), case[6]],
			[label + "day 4 hungry_days", state.population.hungry_days, 1],
			[label + "day 4 threat", _threat_text(state), case[7]],
			[label + "day 4 frozen_days", state.frozen_days, case[8]],
			[label + "day 4 tasks", _task_ids(state.tasks), case[12]],
			[label + "next draw", state.rng.randi_range(1, 1000), case[11]],
		])
		if error != "":
			return error
	return ""


## The common end of both cases of T28: ten more ticks, then a new game with the
## same generator.
func _check_over_then_new_game(label: String, first: GameState, resources: Array, next_draw: int) -> String:
	var threat := _threat_text(first)
	var cause := first.game_over_cause()
	var error := _check_nothing_changes(label, first, 10)
	if error != "":
		return error

	var second := GameState.new(first.rng)
	error = _check_new_game(label + ", second game's", second)
	if error != "":
		return error
	second.advance_tick()
	return _expect_all([
		[label + ", second game's log", Array(second.events_log), []],
		[label + ", second game's threat", _threat_text(second), "-"],
		[label + ", second game's resources", _amounts(second), resources],
		[label + ", second game's next draw", second.rng.randi_range(1, 1000), next_draw],
		[label + ", first game's day", first.day, 3],
		[label + ", first game is still over", first.game_over_cause(), cause],
		[label + ", first game's threat", _threat_text(first), threat],
	])


func test_t28_famine_with_a_raid_due() -> String:
	var state := _forge_and_farm_after_tick(5, 2)
	if state == null:
		return "T28 famine: an assignment was refused"
	state.add_task("later", "Later", LOGISTICS, 10)
	var error := _assign_all("T28 famine", state, [["agent", "later"], ["second", "response"]])
	if error != "":
		return error
	error = _expect_all([
		["T28 famine, cause", state.game_over_cause(), FAMINE],
		["T28 famine, day", state.day, 3],
		["T28 famine, days until due", state.tribute.days_until_due, 0],
		["T28 famine, amount", state.tribute.amount, 30],
		["T28 famine, resources", _amounts(state), [45, 0, 21]],
		["T28 famine, hungry_days", state.population.hungry_days, 3],
		["T28 famine, threat", _threat_text(state), "small bandit, 1, 0"],
		["T28 famine, frozen_days", state.frozen_days, 0],
		["T28 famine, injured_days", _injured_days(state), [0, 0]],
		["T28 famine, tasks", _progress_and_workers(state), [
			["forge", 0, 1, []], ["farm", 0, 1, []],
			["response", 0, 12, ["second"]], ["informants", 0, 10, []], ["later", 0, 10, ["agent"]],
		]],
		["T28 famine, log lines", state.events_log.size(), 6],
	])
	if error != "":
		return error
	return _check_over_then_new_game("T28 famine", state, [53, 28, 21], 134)


func test_t28_missed_tribute_during_a_riot() -> String:
	var by_hand := _rng(1)
	var error := _check_tick_draws("T28 tribute", by_hand, [[[6], [4], [1, 2, 1], [0.5098], []]])
	if error != "":
		return error

	var state := _state_with_threat(SMALL_RIOT_SEED, true)
	_set_resources(state, 20, 30, 20)
	state.tribute.days_until_due = 1
	state.threat.days_left = 0
	state.threat.riot_days = 2
	state.subordinates[1].injured_days = 3
	error = _assign_all("T28 tribute", state, [["agent", "response"]])
	if error != "":
		return error
	state.rng.seed = 1
	state.advance_tick()
	state.add_task("later", "Later", LOGISTICS, 10)
	error = _expect_all([
		["T28 tribute, log", Array(state.events_log), [
			"Day 3: Test Administrator made 4 progress on Put Down the Riot",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
			"Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		]],
		["T28 tribute, cause", state.game_over_cause(), TRIBUTE],
		["T28 tribute, day", state.day, 3],
		["T28 tribute, days until due", state.tribute.days_until_due, 0],
		["T28 tribute, amount", state.tribute.amount, 30],
		["T28 tribute, resources", _amounts(state), [21, 28, 21]],
		["T28 tribute, hungry_days", state.population.hungry_days, 0],
		["T28 tribute, threat", _threat_text(state), "small riot, 0, 3"],
		["T28 tribute, frozen_days", state.frozen_days, 1],
		["T28 tribute, injured_days", _injured_days(state), [0, 2]],
		["T28 tribute, tasks", _progress_and_workers(state),
				[["response", 4, 12, ["agent"]], ["informants", 0, 10, []], ["later", 0, 10, []]]],
		["T28 tribute, rng.state", state.rng.state, by_hand.state],
	])
	if error != "":
		return error
	return _check_over_then_new_game("T28 tribute", state, [53, 27, 22], 250)


## The id, progress, required progress and workers of each active task.
func _progress_and_workers(state: GameState) -> Array:
	var rows := []
	for task in state.tasks:
		rows.append([task.id, task.progress, task.required_progress,
				task.assigned_subordinates.duplicate()])
	return rows


# Informants, favours and arrivals within the day.

## Adds `garrison` or `nobles` as in hub/specs/favours.md, F1. Logs nothing.
func _add_courting_task(state: GameState, id: String, progress: int = 0) -> void:
	if id == "garrison":
		state.add_task("garrison", "Court the Garrison", INTELLIGENCE, 15,
				"Win a favour from the soldiers of the garrison", -1, -1, 0, false,
				SimTask.Grant.SOLDIERS_FAVOUR)
	else:
		state.add_task("nobles", "Court the Noble Houses", INTELLIGENCE, 20,
				"Win a favour from the noble houses", -1, -1, 0, false, SimTask.Grant.NOBLES_FAVOUR)
	state.tasks[-1].progress = progress


func test_t30_the_stage_d_day() -> String:
	var by_hand := _rng(361)
	var error := _check_tick_draws("T30", by_hand,
			[[[6, 10, 3], [1, 4, 1], [2, 1, 1], [0.0464, 0.3467, 0.8901], [0.0433, 1]]])
	if error != "":
		return error

	# [progress of informants, informant_days after, threat, informants after,
	# second's task after, log]
	for case: Array in [
		[9, 15, "small riot, 6, 0", ["informants", 0, 10, []], "", [
			"Day 3: Test Administrator made 1 progress on Stop the Bandit Raid",
			"Day 3: Task 'Stop the Bandit Raid' completed!",
			"Day 3: The small outland bandit raid was averted.",
			"Day 3: Second Administrator made 4 progress on Informant Network",
			"Day 3: Task 'Informant Network' completed! Informants are active for 15 days.",
			"Day 3: Third Administrator made 1 progress on Forge",
			"Day 3: NEW TASK: Court the Garrison is now available.",
			"Day 3: THREAT: A small riot is forming. It strikes in 6 days.",
			"Day 3: Imperial tribute of 30 Materials paid.",
			"Day 3: NEW TASK: Court the Noble Houses is now available.",
			"Day 3: Merchant convoy arrives with trade opportunities.",
		]],
		[0, 0, "small riot, 3, 0", ["informants", 4, 10, ["second"]], "informants", [
			"Day 3: Test Administrator made 1 progress on Stop the Bandit Raid",
			"Day 3: Task 'Stop the Bandit Raid' completed!",
			"Day 3: The small outland bandit raid was averted.",
			"Day 3: Second Administrator made 4 progress on Informant Network",
			"Day 3: Third Administrator made 1 progress on Forge",
			"Day 3: NEW TASK: Court the Garrison is now available.",
			"Day 3: THREAT: A small riot is forming. It strikes in 3 days.",
			"Day 3: Imperial tribute of 30 Materials paid.",
			"Day 3: NEW TASK: Court the Noble Houses is now available.",
			"Day 3: Merchant convoy arrives with trade opportunities.",
		]],
	]:
		var label := "T30 informants at %d, " % case[0]
		var state := _state_with_threat(SMALL_BANDIT_SEED, true)
		state.subordinates.append(_third())
		state.add_task("forge", "Forge", LOGISTICS, 10, "", -1, MATERIALS, 5)
		_set_resources(state, 50, 30, 20)
		state.tribute.days_until_due = 1
		state.informant_days = 1
		_task(state, "response").progress = 11
		_task(state, "informants").progress = case[0]
		error = _assign_all(label, state,
				[["agent", "response"], ["second", "informants"], ["third", "forge"]])
		if error != "":
			return error
		state.rng.seed = 361
		state.advance_tick()
		error = _expect_all([
			[label + "informant_days", state.informant_days, case[1]],
			[label + "threat", _threat_text(state), case[2]],
			[label + "log", Array(state.events_log), case[5]],
			[label + "tasks", _progress_and_workers(state), [
				case[3], ["forge", 1, 10, ["third"]], ["garrison", 0, 15, []],
				["response", 0, 12, []], ["nobles", 0, 20, []],
			]],
			[label + "current tasks", _current_tasks(state), ["", case[4], "forge"]],
			[label + "day", state.day, 3],
			[label + "resources", _amounts(state), [22, 27, 21]],
			[label + "days until due", state.tribute.days_until_due, 10],
			[label + "amount", state.tribute.amount, 40],
			[label + "favours", _favours(state), [0, 0]],
			[label + "completed_tasks", _task_ids(state.completed_tasks), []],
			[label + "rng.state", state.rng.state, by_hand.state],
			[label + "next draw", state.rng.randi_range(1, 1000), 324],
		])
		if error != "":
			return error
	return ""


func test_t31_a_nobles_favour_on_tribute_day() -> String:
	var hold_line := "Day 2: A nobles' favour was called in. The next tribute paid will not make the amount grow."
	# [name, Materials, is_held before, last line of the tick, days until due,
	# amount, cause, whether the hold is accepted, next draw]
	for case: Array in [
		["paid", 50, false, PAID_DAY_2, 10, 40, NONE, true, 52],
		["paid with a hold", 50, true, PAID_DAY_2, 10, 30, NONE, true, 52],
		["missed", 20, false, MISSED_DAY_2, 0, 30, TRIBUTE, false, 926],
	]:
		var label := "T31 %s, " % case[0]
		var state := _state()
		_add_courting_task(state, "nobles", 19)
		state.resources.materials = case[1]
		state.tribute.is_held = case[2]
		state.tribute.days_until_due = 1
		var error := _assign_all(label, state, [["agent", "nobles"]])
		if error != "":
			return error
		state.rng.seed = 1
		state.advance_tick()
		var log_lines := [
			"Day 2: Test Administrator made 4 progress on Court the Noble Houses",
			"Day 2: Task 'Court the Noble Houses' completed! +1 nobles' favour.",
			case[3],
		]
		error = _expect_all([
			[label + "log", Array(state.events_log), log_lines],
			[label + "resources", _amounts(state), [21, 28, 21]],
			[label + "favours", _favours(state), [0, 1]],
			[label + "days until due", state.tribute.days_until_due, case[4]],
			[label + "amount", state.tribute.amount, case[5]],
			[label + "is_held", state.tribute.is_held, false],
			[label + "cause", state.game_over_cause(), case[6]],
			[label + "tasks", _progress_and_workers(state), [["nobles", 0, 30, []]]],
		])
		if error != "":
			return error

		var rng_state := state.rng.state
		var accepted := state.call_in_tribute_hold()
		error = _expect_all([
			[label + "call_in_tribute_hold()", accepted, case[7]],
			[label + "is_held after the call", state.tribute.is_held, case[7]],
			[label + "favours after the call", _favours(state), [0, 0] if case[7] else [0, 1]],
			[label + "log after the call", Array(state.events_log),
					log_lines + ([hold_line] if case[7] else [])],
			[label + "rng.state after the call", state.rng.state, rng_state],
			[label + "next draw", state.rng.randi_range(1, 1000), case[8]],
		])
		if error != "":
			return error
	return ""


func test_t32_a_soldiers_favour_on_the_strike_day() -> String:
	var garrison_lines := [
		"Day 3: Test Administrator made 4 progress on Court the Garrison",
		"Day 3: Task 'Court the Garrison' completed! +1 soldiers' favour.",
	]
	# [name, threat seed, resources, threat after the tick, whether the call is
	# accepted, soldiers' favours after it, frozen_days after it, rest of the log
	# of the tick, lines of the call, next draw]
	for case: Array in [
		["bandit raid", SMALL_BANDIT_SEED, [36, 28, 21], "-", false, 1, 0, [RAID_DAY_3], [], 926],
		["riot", SMALL_RIOT_SEED, [51, 28, 21], "small riot, 0, 1", true, 0, 1, [
			"Day 3: The small riot has broken out.",
			"Day 3: The riot froze work. Paying tasks will not advance tomorrow.",
		], [
			"Day 3: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.",
			"Day 3: Task 'Put Down the Riot' completed!",
			"Day 3: The small riot was put down after 1 day.",
		], 52],
	]:
		var label := "T32 %s, " % case[0]
		var state := _state_with_threat(case[1])
		_add_courting_task(state, "garrison", 14)
		_set_resources(state, 50, 30, 20)
		state.threat.days_left = 1
		var error := _assign_all(label, state, [["agent", "garrison"]])
		if error != "":
			return error
		state.rng.seed = 1
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), garrison_lines + case[7]],
			[label + "resources", _amounts(state), case[2]],
			[label + "threat", _threat_text(state), case[3]],
			[label + "favours", _favours(state), [1, 0]],
		])
		if error != "":
			return error

		var rng_state := state.rng.state
		var accepted := state.call_in_garrison()
		error = _expect_all([
			[label + "call_in_garrison()", accepted, case[4]],
			[label + "favours after the call", _favours(state), [case[5], 0]],
			[label + "threat after the call", _threat_text(state), "-"],
			[label + "frozen_days after the call", state.frozen_days, case[6]],
			[label + "tasks after the call", _task_ids(state.tasks), ["informants", "garrison"]],
			[label + "log after the call", Array(state.events_log), garrison_lines + case[7] + case[8]],
			[label + "rng.state after the call", state.rng.state, rng_state],
			[label + "next draw", state.rng.randi_range(1, 1000), case[9]],
		])
		if error != "":
			return error
	return ""


func test_t33_a_famine_on_the_day_a_threat_is_averted() -> String:
	var averted_lines := [
		"Day 3: Test Administrator made 4 progress on Stop the Bandit Raid",
		"Day 3: Task 'Stop the Bandit Raid' completed!",
		"Day 3: The small outland bandit raid was averted.",
		GARRISON_DAY_3,
	]
	# [Biologics, cause, resources, hungry_days, days until due, amount, tasks, rest
	# of the log, next draw]
	for case: Array in [
		[0, FAMINE, [1001, 0, 21], 3, 0, 30, ["informants", "garrison"], [
			"Day 3: The city went hungry. It needed 4 Biologics and had 2.",
			"Day 3: FAMINE: The city has starved.",
		], 490],
		[5, NONE, [971, 3, 21], 0, 10, 40, ["informants", "garrison", "nobles"], [
			"Day 3: Imperial tribute of 30 Materials paid.",
			NOBLES_DAY_3,
		], 52],
	]:
		var label := "T33 Biologics %d, " % case[0]
		var state := _state_with_threat(SMALL_BANDIT_SEED)
		_set_resources(state, 1000, case[0], 20)
		state.population.hungry_days = 2
		state.tribute.days_until_due = 1
		state.informant_days = 5
		_task(state, "response").progress = 11
		var error := _assign_all(label, state, [["agent", "response"]])
		if error != "":
			return error
		state.rng.seed = 1
		state.advance_tick()
		error = _expect_all([
			[label + "log", Array(state.events_log), averted_lines + case[7]],
			[label + "cause", state.game_over_cause(), case[1]],
			[label + "resources", _amounts(state), case[2]],
			[label + "hungry_days", state.population.hungry_days, case[3]],
			[label + "days until due", state.tribute.days_until_due, case[4]],
			[label + "amount", state.tribute.amount, case[5]],
			[label + "threat", _threat_text(state), "-"],
			[label + "informant_days", state.informant_days, 4],
			[label + "tasks", _task_ids(state.tasks), case[6]],
			[label + "next draw", state.rng.randi_range(1, 1000), case[8]],
		])
		if error != "":
			return error
	return ""


## Asks whether each favour can be called in, and calls each one in. All six must
## return false and leave everything as noted.
func _check_calls_refused(label: String, state: GameState, noted: Array) -> String:
	for method: String in [
		"can_call_in_garrison", "can_call_in_tribute_delay", "can_call_in_tribute_hold",
		"call_in_garrison", "call_in_tribute_delay", "call_in_tribute_hold",
	]:
		var error := _expect("%s, %s()" % [label, method], state.call(method), false)
		if error == "":
			error = _check_as_noted("%s after %s()" % [label, method], state, noted)
		if error != "":
			return error
	return ""


func test_t34_nothing_can_be_called_in_after_the_end() -> String:
	# [cause, Materials, Biologics, hungry_days, resources after, threat, log]
	for case: Array in [
		[TRIBUTE, 0, 30, 0, [1, 27, 21], "small bandit, 2, 0", [
			"Day 3: WARNING: Failed to pay Imperial tribute! Consequences incoming...",
		]],
		[FAMINE, 50, 0, 2, [51, 0, 21], "small bandit, 3, 0", [
			"Day 3: The city went hungry. It needed 4 Biologics and had 1.",
			"Day 3: FAMINE: The city has starved.",
		]],
	]:
		var label := "T34 %s" % ("tribute" if case[0] == TRIBUTE else "famine")
		var first := _state_with_threat(SMALL_BANDIT_SEED, true)
		_add_courting_task(first, "garrison")
		_add_courting_task(first, "nobles")
		first.soldiers_favours = 1
		first.nobles_favours = 2
		first.informant_days = 5
		first.tribute.days_until_due = 1
		_set_resources(first, case[1], case[2], 20)
		first.population.hungry_days = case[3]
		first.rng.seed = 1
		first.advance_tick()
		var error := _expect_all([
			[label + ", cause", first.game_over_cause(), case[0]],
			[label + ", resources", _amounts(first), case[4]],
			[label + ", threat", _threat_text(first), case[5]],
			[label + ", log", Array(first.events_log), case[6]],
			[label + ", informant_days", first.informant_days, 4],
			[label + ", favours", _favours(first), [1, 2]],
			[label + ", days until due", first.tribute.days_until_due, 0],
			[label + ", amount", first.tribute.amount, 30],
			[label + ", delayed, held", _delayed_and_held(first), [false, false]],
		])
		if error != "":
			return error

		first.add_task("later", "Later", LOGISTICS, 10)
		error = _assign_all(label, first, [["agent", "later"], ["second", "response"]])
		if error != "":
			return error
		var noted := _snapshot(first)
		error = _check_calls_refused(label, first, noted)
		if error != "":
			return error
		for tick in range(1, 11):
			var tick_label := "%s extra tick %d" % [label, tick]
			first.advance_tick()
			error = _check_as_noted(tick_label, first, noted)
			if error == "":
				error = _check_calls_refused(tick_label, first, noted)
			if error != "":
				return error

		var second := GameState.new(first.rng)
		error = _check_new_game(label + ", second game's", second)
		if error != "":
			return error
		second.advance_tick()
		error = _expect_all([
			[label + ", second game's log", Array(second.events_log), []],
			[label + ", second game's tasks", _task_ids(second.tasks), ["quota", "harvest", "audit"]],
			[label + ", second game's resources", _amounts(second), [51, 28, 22]],
			[label + ", second game's next draw", second.rng.randi_range(1, 1000), 972],
			[label + ", first game's day", first.day, 3],
			[label + ", first game is still over", first.game_over_cause(), case[0]],
			[label + ", first game's favours", _favours(first), [1, 2]],
			[label + ", first game's informant_days", first.informant_days, 4],
		])
		if error != "":
			return error
	return ""
