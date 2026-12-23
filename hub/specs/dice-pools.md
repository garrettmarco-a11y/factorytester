# Dice pools and rolls

A dice pool is a list of dice. The simulation rolls it to get a number, and the
interface shows it as short text such as `2D6+D10`.

Source: `DiceType`, `DicePool.roll` and `DicePool.__str__` in
`reference/grimdark_system_admin.py`.

Not covered here: how starting pools are generated, which pool belongs to which
governance area, and the need bonus (all `subordinates.md`).

## What the player sees

- Each subordinate's three pools appear as text on one line, for example
  `Logistics: 2D6 | Security: D3+D10 | Intelligence: D6`
  (`GDSAGui._update_subordinates`). This spec defines only the pool text; the
  line around it belongs to the subordinates display.
- The player never rolls directly, and individual die results are not shown.

## Class shape

`DicePool` extends `RefCounted` and lives in `scripts/sim/dice_pool.gd`. The
names below are the Godot form of the prototype's names.

| Prototype | Godot | Meaning |
| --- | --- | --- |
| `DiceType` | `enum DieType { D3 = 3, D6 = 6, D10 = 10 }` inside `DicePool` | The die types. The value is the number of sides. |
| `DicePool.dice` | `dice: Array[int]` holding `DieType` values, empty by default | The dice, in pool order. |
| `DicePool.roll()` | `roll(rng: RandomNumberGenerator) -> int` | Roll the pool. |
| `DicePool.__str__` | `_to_string() -> String`, so `str(pool)` works | The display text. |

## Rules

### R1. Die types
There are exactly three die types. Each gives a whole number from 1 to its
number of sides, both ends included, every value equally likely.
(`DiceType`, `DicePool.roll`)

| Die | Sides | Range |
| --- | --- | --- |
| D3 | 3 | 1 to 3 |
| D6 | 6 | 1 to 6 |
| D10 | 10 | 1 to 10 |

### R2. A roll is the sum of one draw per die
Every die in the pool is drawn once and the results are added. Nothing else is
added, removed, rerolled or capped. A pool of `n` dice therefore rolls at least
`n` and at most the sum of its sides. (`DicePool.roll`)

### R3. Draws happen in pool order
Dice are drawn from first to last in `dice`. They are not sorted or grouped
first, even though the display text is. (`DicePool.roll`)

### R4. An empty pool rolls 0
It makes no draws, so the generator's state does not change.
(`DicePool.roll`)

### R5. Display text
(`DicePool.__str__`)

1. An empty pool is `0`.
2. Otherwise, count the dice of each type.
3. Order the types by number of sides, smallest first: D3, D6, D10. Types with
   no dice are left out.
4. Write each type as `D` and its sides, for example `D6`. If there is more than
   one, put the count in front, for example `2D6`. A count of 1 is never written.
5. Join the parts with `+`, with no spaces.

### R6. Rolling and displaying do not change the pool
`dice` keeps the same contents and order after either call. Making the text
uses no random draws. (`DicePool.roll`, `DicePool.__str__`)

## Random draws, in order

| Call | Draws |
| --- | --- |
| `roll(rng)` | For each die in `dice`, first to last: one `rng.randi_range(1, sides)`. |
| `roll(rng)` on an empty pool | None. |
| `_to_string()` | None. |

Example: `[D10, D3, D6]` draws `randi_range(1, 10)`, then `randi_range(1, 3)`,
then `randi_range(1, 6)`.

## Edge cases

- **Order given differs from order shown.** `[D10, D6, D6]` draws the D10 first
  but shows `2D6+D10`.
- **Same dice, different order.** `[D6, D10]` and `[D10, D6]` show the same text,
  but can roll different totals from the same seed, because the draws are made in
  a different order.
- **Dice added later.** Both functions read `dice` when called, so a die appended
  to a pool counts from the next call. `[D6]` shows `D6`; after appending a D6 it
  shows `2D6`.
- **Large counts.** There is no limit on pool size. Twelve D6 show `12D6`.

## How to test

Tests go in `tests/test_dice_pool.gd`. They need no scene.

**Checking draws.** Use two generators with the same seed. Pass the first to
`roll`. On the second, make the expected `randi_range` calls by hand. The totals
must match, and so must the two generators' `state` values afterwards. The
matching `state` shows that no draw was missed or added. Run it for every seed
from 1 to 100: a wrong draw order can still give the right total on some seeds.

| Test | Rule | Input | Expected |
| --- | --- | --- | --- |
| T1 | R1 | The `DieType` values | Exactly D3 = 3, D6 = 6, D10 = 10 |
| T2 | R1 | One generator, seed 1. Roll `[D3]`, `[D6]` and `[D10]` 1000 times each | The set of results is exactly 1 to 3, 1 to 6 and 1 to 10 |
| T3 | R2, R3 | `[D10, D3, D6]`, seeds 1 to 100, two generators | Total and `state` match `randi_range(1, 10)`, `randi_range(1, 3)`, `randi_range(1, 6)` made in that order |
| T4 | R2 | `[D6, D6]`, seeds 1 to 100, two generators | Total and `state` match two `randi_range(1, 6)` calls (not one draw doubled) |
| T5 | R4 | `[]`, seed 1 | Returns 0; `rng.state` is the same before and after |
| T6 | R5 | `[]` | `0` |
| T7 | R5 | `[D3]`, `[D6]`, `[D10]` | `D3`, `D6`, `D10` |
| T8 | R5 | `[D6, D6]` | `2D6` |
| T9 | R5 | `[D10, D6, D6]` (mixed, out of order) | `2D6+D10` |
| T10 | R5 | `[D10, D6, D3, D6, D10, D6]` (mixed, out of order) | `D3+3D6+2D10` |
| T11 | R5 | Twelve D6 | `12D6` |
| T12 | R5 | `[D6]`, then append D6 | `D6`, then `2D6` |
| T13 | R6 | `[D10, D3, D6]`: roll it, then make its text | `dice` is still `[D10, D3, D6]`; the text is `D3+D6+D10` |

Worked sums, for checking by hand:

| Pool | Draws, in order | Total |
| --- | --- | --- |
| `[D10, D6, D6]` | 7, 2, 5 | 14 |
| `[D10, D3, D6]` | 1, 1, 1 | 3 (lowest possible) |
| `[D10, D3, D6]` | 10, 3, 6 | 19 (highest possible) |

## Open questions

Each has a default, so none of them blocks the builder.

1. **Names.** The order fixes only the class name `DicePool`. The enum, method
   and file names under "Class shape" are this spec's choice. Default: use them
   as written.
2. **Invalid dice.** The prototype does not check that a pool holds only D3, D6
   and D10. Default: add no check, and leave the result undefined.
3. **Empty pools in play.** No prototype code creates an empty pool; its starting
   pools always hold at least one die. Default: support empty pools as R4 and R5
   describe.
