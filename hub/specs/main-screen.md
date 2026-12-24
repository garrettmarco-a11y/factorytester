# The main screen

One window shows the state of the game and lets the player run the clock, assign
subordinates to tasks, call in favours and start again.

**Authority.** The Godot game is the authority on its own behaviour. Most rules
came from the `GDSAGui` class in `reference/grimdark_system_admin.py`, which is now
only a record. Each of those names the function it was read from; a bare name such
as `_set_speed` means `GDSAGui._set_speed`.

`hub/decisions.md` overrides the prototype. Where a rule follows "Changes from the
prototype" there, it says **Changed** and names the entry. Where it follows "Stage B"
there, it says **Stage B** and names the entry; where it follows "Stage C", it says
**Stage C**, and where it follows "Stage D", **Stage D**. "Roadmap" means the acceptance
lines under "Stage C" in `hub/roadmap.md`, followed by the line's first words, and "Roadmap
D" means those under "Stage D". A rule marked "default" is a working choice, listed under
"Open questions".

| Entry in `hub/decisions.md` | Rules here |
|---|---|
| Default speed | M3, M5 |
| A chosen speed is visible while paused | M4 |
| The whole log can be read | M10 |
| A failed tribute ends the game | M3, M4, M9, M13, M15 |
| Low Materials alert | M14, M15 |
| Grammar | M2 |
| Stage B, "The population eats" and "Famine" | M2, M10, M13 |
| Stage B, "Tasks pay out and repeat" | M8, M9, M10 |
| Stage B, "Two paying tasks" and "The starting task list" | M8 |
| Stage B, "Tribute climbs" | M2, M14 |
| Stage C, "Threats count down" and "One threat at a time, to start" | M2, M8, M10, M16 |
| Stage C, "Raids strike once and leave" and "Riots last until put down" | M2, M8, M10 |
| Stage C, "Several subordinates may share a response task" | M8, M9 |
| Stage C, "Injury is temporary" | M7, M9 |
| Stage D, "Complexity deepens as the game goes on" | M2, M8, M10, M16 |
| Stage D, "Informants give earlier warning of threats" | M2 |
| Stage D, "Favours, not standing" and "Two factions to start" | M2, M8, M9, M17 |
| Stage D, "The soldiers' favour" and "The nobles' favour has two uses" | M2, M8, M17 |
| Stage D, "The low Materials alert is given again after a delay" | M14 |

Related specs:

- `daily-tick.md`: what a tick does, a new `GameState`, the log as a list.
- `tasks.md`: the starting tasks, the response task, payouts, several workers on one task,
  moving a busy subordinate, and when an assignment is accepted or refused.
- `subordinates.md`, `dice-pools.md`: needs, area names, how an injury is counted, and the
  text of a pool.
- `resources.md`, `imperial-tribute.md`, `random-events.md`: the values shown.
  `resources.md` also owns the population, the meal, famine and the `Balance` numbers.
  `imperial-tribute.md` also says when a tribute has failed and when Materials
  are low.
- `threats.md`: when a threat forms, counts down and strikes, what a riot does, the work
  freeze, and the log lines of all of these.
- `favours.md`: when the three later tasks arrive, what informants do, the banked favours, what
  each way of calling one in does, and the log lines of all of these.

## What the player sees

From top to bottom (`_create_widgets`):

1. The heading `GRIMDARK SYSTEM ADMIN`. The window title is
   `Grimdark System Admin`. (`__init__`, `_create_widgets`)
2. On the left, the status: the day, the tribute countdown, the population, what it
   eats each day, and warnings while the city is going hungry, while there is a threat,
   and while work is frozen. Below these, once the game has brought them: the informants, the
   favours banked with the soldiers and the nobles, and the buttons that call a favour in.
3. On the right, the controls: Play/Pause, Slow, Normal, Fast, the speed
   indicator, Single Tick and New Game.
4. Four tabs, in this order: Resources, Subordinates, Tasks, Events Log.
   Resources is open at launch.

The player can:

- run, pause and change the speed of the clock, or advance one day by hand;
- open any tab;
- choose a subordinate and a task on the Tasks tab and assign one to the other, and
  put several subordinates on the same paying task, one at a time;
- answer a threat the same way, with its task on the Tasks tab, also with subordinates who
  are busy elsewhere;
- work for informants and favours, on tasks that appear on the Tasks tab as the game goes on;
- call in a banked favour, with a button in the status;
- read the whole log, back to its first entry;
- start a new game.

At launch it is day 1, the clock is paused with Slow chosen, nothing is chosen in
the assignment boxes, and the log is empty. Pressing Play runs the clock at Slow.

Three things stop the clock by themselves, each with a message: Materials that are
too low 3 days before a tribute (M14), a tribute that was not paid, and a famine.
The last two end the game (M13).

A hungry day does not stop the clock and has no message. It shows in the status and
in the log. The same goes for everything a threat does, for a task that appears, and for a
favour that is called in (M16, M17). The screen gives no advice and no forecast.

## Rules

### M1. The screen holds no rules

The screen calls the simulation and shows its state. It uses only these calls to
change the game: (`_advance_tick`, `_assign_task`, `_new_game`)

| Player action | Call |
|---|---|
| A tick, from the clock or by hand | `game.advance_tick()` |
| Assign | `game.assign_subordinate_to_task(subordinate_id, task_id)` |
| Call in the garrison | `game.call_in_garrison()` |
| Delay the tribute | `game.call_in_tribute_delay()` |
| Hold the demand | `game.call_in_tribute_hold()` |
| Launch, and New Game | `GameState.new(rng)` |

These are six calls on the game, and the making of a new one. The three `call_in_` methods are
**Stage D** (Favours, not standing).

- It never sets a field of the simulation, and never decides for itself whether
  an assignment is allowed or a task is complete.
- It asks the simulation these questions, which change nothing:
  `game.is_game_over()`, `game.game_over_cause()`,
  `game.tribute.is_low_materials_alert(game.resources)`, `game.has_task(id)`,
  `game.can_call_in_garrison()`, `game.can_call_in_tribute_delay()` and
  `game.can_call_in_tribute_hold()`. It never works out
  an answer itself, for example from the days left, the Materials held, the number
  of hungry days or the number of favours.
- It shows how much the population eats by calling `game.population.food_needed()`,
  which changes nothing either. It never calls `eat`.
- It reads `threat`, `frozen_days`, `injured_days` and `tasks` to show them, and never to
  decide anything. In particular it reads `injured_days` only to word a line or a message
  (M7, M9). Whether an assignment is accepted is always the answer of the call in the
  table. It never calls `Threat.form`. **Stage C**
- It reads `informant_days`, `soldiers_favours`, `nobles_favours` and `tribute.is_held` to show
  them (M2), and the two numbers of favours and a task's `grant` to word a refusal (M9). It never
  decides anything from them, and it never reads `tribute.is_delayed` or `tribute.alert_passed`.
  **Stage D**
- `GameState` adds the starting tasks, the response task and the three later tasks itself
  (`tasks.md`, K5 and K3), so the screen has no version of `_initialize_game_tasks`.
- The main screen makes one `RandomNumberGenerator` at launch, calls
  `randomize()` on it once, and passes the same one to every `GameState`. The
  prototype likewise never reseeds. (`__init__`, `_new_game`)

### M2. Status

(`_update_status`)

| Line | Text |
|---|---|
| Day | `Day <day>` |
| Tribute, more than 3 days left | `Imperial Tribute Due: <days> <unit> (<amount> Materials)` |
| Tribute, 3 days or fewer left | `[!] Imperial Tribute Due: <days> <unit> (<amount> Materials)` |
| Population | `Population: <size>` |
| Food | `Food: <food> Biologics eaten each day` |
| Hunger, while `hungry_days` is above 0 | `[!] Hungry Days in a Row: <count> of <limit>` |
| Hunger, while `hungry_days` is 0 | empty |
| Threat, before it strikes | `[!] Threat: <size> <threat>, strikes in <n> <unit>` |
| Threat, once a riot has broken out | `[!] Threat: <size> riot, has lasted <n> <unit>` |
| Threat, with no threat | empty |
| Freeze, while `frozen_days` is above 0 | `[!] Work Frozen: paying tasks will not advance on the next day` |
| Freeze, while `frozen_days` is 0 | empty |
| Informants, while `informant_days` is above 0 | `Informants: active for <n> <unit>` |
| Informants, while `informant_days` is 0 | `Informants: not active` |
| Informants, before `Informant Network` has arrived | empty |
| Soldiers | `Soldiers' Favours: <count> of <limit>` |
| Soldiers, before `Court the Garrison` has arrived | empty |
| Nobles, with no hold waiting | `Nobles' Favours: <count> of <limit>` |
| Nobles, with a hold waiting | `Nobles' Favours: <count> of <limit> (hold waiting)` |
| Nobles, before `Court the Noble Houses` has arrived | empty |

The lines are always in this order: day, tribute, population, food, hunger, threat,
freeze, informants, soldiers, nobles. The population, food and hunger lines are **Stage B** ("The population eats" and
"Famine"). The threat and freeze lines are **Stage C** ("Threats count down", "Riots last until
put down"), and the last three are **Stage D**. In a new game the lines after the tribute read
`Population: 4,000`, `Food: 4 Biologics eaten each day` and six empty lines.

- `<days>` is `tribute.days_until_due` and `<amount>` is `tribute.amount`.
- `[!] ` stands for the prototype's warning emoji.
- `<unit>` is `day` when `<days>` is exactly 1, and `days` for every other number,
  including 0. **Changed** (Grammar): the prototype always writes `days`.
- After a payment the line shows the next tribute at once, for example
  `Imperial Tribute Due: 10 days (40 Materials)`. **Stage B** (Tribute climbs) With a hold
  waiting the amount is the same as before. **Stage D** (The nobles' favour has two uses)
- After a delay it shows the new countdown at once, so its mark can go away and come back later.
  It does not say that the tribute was delayed. (Default, open question 27)
- After a missed tribute the countdown stays at 0 with the amount that was missed, so
  for the first one the line reads `[!] Imperial Tribute Due: 0 days (30 Materials)`
  until a new game. **Changed** (A failed tribute ends the game): the prototype never
  shows 0.
- After a famine it stays as the last day left it, for example
  `[!] Imperial Tribute Due: 2 days (40 Materials)`.
- The mark on the tribute line depends only on the days left, not on whether there are
  enough Materials.
- `<size>` is `population.size` with a comma between thousands: `0`, `999`, `1,000`,
  `4,000`, `1,234,567`. No other number on the screen gets commas.
- `<food>` is `population.food_needed()`.
- `<count>` is `population.hungry_days` and `<limit>` is `Balance.HUNGRY_DAYS_LIMIT`,
  so the line reads `[!] Hungry Days in a Row: 1 of 3`, then `2 of 3`, and `3 of 3`
  when the city has starved. A day with a full meal empties it.
- The panel only shows these values. It does not compare the count with the limit, or
  the Biologics held with the food needed.
- The hunger, threat, freeze, informants, soldiers and nobles lines keep their place while they
  are empty, so nothing below the status moves when one appears or goes away. For the soldiers and
  nobles lines this includes the height of their buttons (M17). (Default, open questions 14
  and 28)

**The threat line.** **Stage C** (Threats count down; Roadmap, "A threat is announced")

- It describes `game.threat`. It is empty when that is `null`.
- `<size>` is `large` when `threat.is_large` is `true`, otherwise `small`.

| `threat.kind` | `<threat>` |
|---|---|
| `GANG_RAID` | `underhive gang raid` |
| `BANDIT_RAID` | `outland bandit raid` |
| `RIOT` | `riot` |

- `threat.riot_days` alone chooses between the two forms. While it is 0, `<n>` is
  `threat.days_left`. While it is above 0, `<n>` is `threat.riot_days`.
- `<unit>` is `day` when `<n>` is exactly 1, otherwise `days`. (Grammar)
- So a small riot reads `strikes in 3 days`, `2 days`, `1 day`, and then
  `[!] Threat: small riot, has lasted 1 day` on the day it breaks out, `2 days` on the
  next, and so on until it is put down.
- On the day a raid strikes or a threat is averted the line is empty, unless a new threat
  formed that same day after one was averted. Then it shows the new one.
- It has its `[!]` mark for the whole life of the threat, whatever the size or the days.
- It does not say how far the response task is, or what will be lost.

**The freeze line.** **Stage C** (Riots last until put down; Roadmap, "A work freeze")

- It depends on `game.frozen_days` alone, not on whether there is a threat.
- After a freeze it is shown for one day: `frozen_days` is 1 after the day of the freeze
  and 0 again after the day that was lost.
- After game over, the threat and freeze lines stay as the last day left them.

**The informants line.** **Stage D** (Informants give earlier warning of threats; Roadmap D,
"Finishing `Informant Network`")

- Whether the task has arrived is the answer of `game.has_task("informants")`. The task never
  leaves the list, so once the line is there it stays until New Game.
- `<n>` is `informant_days`, and `<unit>` is `day` for 1, otherwise `days`. (Grammar)
- On the day the task is finished the line reads `active for 15 days`, and one less each day after.
  Today is one of these days (`favours.md`, F3). So at `active for 1 day` the last covered day has
  just been played: a threat that forms on the next tick has the ordinary warning, and the line then
  reads `Informants: not active`.
- It has no `[!]` mark, in either form.
- Informants also change the threat line, with no rule of its own: a threat that forms while they
  are active starts at `strikes in 6 days` or `7 days`.

**The two favour lines.** **Stage D** (Favours, not standing; Roadmap D, "The status panel shows
the banked favours")

- Whether they are shown is the answer of `game.has_task("garrison")` and
  `game.has_task("nobles")`. Each depends on its own task only. Once there, a line stays until New
  Game.
- `<count>` is `game.soldiers_favours` or `game.nobles_favours`. `<limit>` is
  `Balance.FAVOUR_LIMIT`. So the lines go from `0 of 2` to `2 of 2`.
- ` (hold waiting)` is there exactly while `game.tribute.is_held` is `true`: from the press until
  that tribute is paid. It is also shown with `0 of 2`.
- The lines name neither the price of the next favour, which is on the Tasks tab, nor what a favour
  does.
- After game over the three lines stay as the last day left them.

### M3. The clock

The clock always has a chosen speed, and is either running or paused.
(`__init__`, `_set_speed`, `_start_automation`)

| Speed | Wait before each tick |
|---|---|
| Slow | 2 seconds |
| Normal | 1 second |
| Fast | 0.5 seconds |

What each control does. "Game over" means that `game.is_game_over()` is `true`;
the clock is then always paused.

| Control | Paused | Running | Game over |
|---|---|---|---|
| Play/Pause | The clock runs at the chosen speed. The first tick comes after one full wait, not at once. | The clock pauses. The current wait is thrown away. The speed is kept. | Nothing. Disabled. |
| Slow, Normal or Fast, not the chosen speed | That speed is chosen. The clock stays paused. | That speed is chosen. The current wait is thrown away and a full wait at the new speed starts. The clock keeps running. | Nothing. Disabled. |
| The button of the chosen speed | Disabled. | Disabled. | Nothing. Disabled. |
| Single Tick | One tick at once. The clock stays paused. | One extra tick at once. The current wait goes on unchanged, so the next automatic tick comes when it would have anyway. If the tick brings the alert or the end of the game, the clock pauses (M13, M14). | Nothing. Disabled. |
| New Game, then No | Nothing | Nothing. The clock keeps running and the wait is unchanged. | Nothing. The game is still over. |
| New Game, then Yes | New game, paused, with Slow chosen. | New game, paused, with Slow chosen. The wait is thrown away. | New game, paused, with Slow chosen. Every control works again. |

(`_toggle_play_pause`, `_start_automation`, `_pause_automation`,
`_stop_automation`, `_set_speed`, `_advance_tick`, `_new_game`)

- **Launch:** the clock is paused with Slow chosen, so Play runs it at Slow.
  **Changed** (Default speed): in the prototype no speed is chosen at launch, and
  Play does nothing until the player picks one. (`__init__`, `_start_automation`)
- **There is no "no speed" state.** `TickClock.Speed.NONE` is removed, because
  nothing can choose it any more.
- **After an automatic tick** the display is refreshed and a new full wait
  starts, unless the tick paused the clock (M13, M14). (`_automated_tick`,
  `_schedule_next_tick`)
- **Slow frames.** A wait gives at most one tick, however late it is noticed.
  Missed ticks are never made up. (`_automated_tick`)
- **Opening a tab** does not affect the clock.
- **An open window does not stop the clock.** It goes on ticking behind an
  assignment message or the New Game question. (`_assign_task`, `_new_game`) See
  open question 2, and M15 for what follows from it.

### M4. What the clock controls show

(`_create_widgets`, `_update_speed_buttons`)

| | Paused | Running | Game over |
|---|---|---|---|
| Play/Pause button | `Play` | `Pause` | `Play`, disabled |
| Speed indicator | `Speed: Slow (paused)`, `Speed: Normal (paused)` or `Speed: Fast (paused)` | `Speed: Slow`, `Speed: Normal` or `Speed: Fast` | as when paused |
| Speed buttons | the chosen speed's button is disabled, the other two enabled | the same | all three disabled |
| Single Tick | enabled | enabled | disabled |
| New Game | enabled | enabled | enabled |

- **Changed** (A chosen speed is visible while paused): the prototype's indicator
  says `Speed: Paused` and it marks no button while paused.
- The mark on the chosen speed's button is that it is disabled, paused or running.
- The game-over column is **Changed** (A failed tribute ends the game).
- Fixed texts: `Automation:` above Play/Pause and the speed buttons, `Manual:`
  above Single Tick, and the buttons `Slow`, `Normal`, `Fast`, `Single Tick` and
  `New Game`.

### M5. New Game

(`_new_game`)

1. Ask. Title `New Game`, text `Are you sure you want to start a new game?`, with
   a Yes and a No.
2. **No**, or closing the question: nothing changes.
3. **Yes:** throw away any waiting message (M15), replace the game with
   `GameState.new(rng)`, set the clock to paused with Slow chosen, and refresh.

- These are kept: the open tab, and what is chosen in the two assignment boxes.
- The speed is not kept. **Changed** (Default speed): the prototype keeps the last
  chosen speed.
- New Game works the same after game over (M13).

### M6. Resources tab

Heading `RESOURCE STOCKPILES`, then three lines, always all shown, in this order.
(`_create_resources_tab`, `_update_resources`)

```
Materials: <amount>
Biologics: <amount>
Minerals: <amount>
```

### M7. Subordinates tab

Heading `YOUR SUBORDINATES`, then one entry per subordinate, in the order of
`game.subordinates`, in a list that scrolls.
(`_create_subordinates_tab`, `_update_subordinates`)

| Line | Text | Left out when |
|---|---|---|
| 1 | `<name>`, `<name> (Working on: <task name>)` or `<name> (Injured: <n> <unit>)` | The bracketed part is left out when `injured_days` is 0 and `current_task` is `""`. |
| 2 | `Logistics: <pool> \| Security: <pool> \| Intelligence: <pool>` | never |
| 3 | `Need: <need> (fulfilled)` or `Need: <need> (not fulfilled)` | The whole line is left out when `need` is `""`, even if `need_fulfilled` is true. |

- In line 2 the separators are a space, a vertical bar and a space.
- `<pool>` is `str(pool)` (`dice-pools.md`, R5).
- `(fulfilled)` and `(not fulfilled)` stand for the prototype's tick and cross
  emoji.
- `current_task` holds an id. Show the display name of the task with that id.
- **Injured.** While `injured_days` is above 0, the injury stands where a current task
  would. `<n>` is `injured_days`, and `<unit>` is `day` for 1 and `days` otherwise. So the
  name is followed by ` (Injured: 3 days)` after the day of the injury, then `2 days`,
  then `1 day`, and then by nothing: they can be assigned again. **Stage C** (Injury is
  temporary; Roadmap, "An injured subordinate")
- The game never leaves an injured subordinate on a task. If a test sets both, show only
  the injury.
- The other lines are the same for an injured subordinate.

### M8. Tasks tab: the list

A new game lists `Foundry Quota`, `Hydroponics Harvest` and
`Test Action: Administrative Audit`, in that order. **Stage B** (The starting task
list)

Heading `ACTIVE TASKS`, then the assignment row (M9), then one entry per task in
`game.tasks`, in that order, in a list that scrolls.
(`_create_tasks_tab`, `_update_tasks`)

| Line | Text | Left out when |
|---|---|---|
| 1 | `<task name> (<area name>)` | never |
| 2 | A progress bar from 0 to 100 set to `completion_percentage`, and beside it `<progress>/<required_progress> (<percentage>%)` | never |
| 3 | `Pays: <payout_amount> <resource name>` | the task does not pay: `payout_amount` is 0 |
| 4 | `Assigned to: <name>`, or `Assigned to: <name>, <name>` and so on | `assigned_subordinates` is empty |
| 5 | `Description: <description>` | `description` is `""` |

- `<percentage>` always has one decimal: `0.0`, `8.3`, `80.0`.
- The percentage is shown once. Turn off the bar's own number.
- Line 3 is **Stage B** (Tasks pay out and repeat). `<resource name>` is
  `ResourceStockpile.type_name(payout_type)`, so the two paying tasks show
  `Pays: 12 Materials` and `Pays: 12 Biologics`. It is shown whether or not anyone is
  assigned. The audit has no such line.
- `assigned_subordinates` holds ids, in the order they were assigned. Line 4 shows
  the display names in that order, with a comma and a space between them. (`tasks.md`,
  K1 and K7)
- **A paying task that has just paid** is still in its place in the list, at
  `0/15 (0.0%)`, with no `Assigned to:` line. The player never sees it at 100%.
  **Stage B** (Tasks pay out and repeat)
- **A task that does not pay** leaves the list in the tick that completes it, so the
  player never sees it at 100% either. Completed tasks are not shown on this tab.

**The response task.** **Stage C** (Threats count down; Roadmap, "Each threat adds")

While there is a threat, its task is in `game.tasks`. It is added at the end, and tasks that
arrive later come after it: on the day of the first threat `Informant Network` is below it. The
list and the task box show it wherever it stands. It is shown by the table above like any
other task, with no special case. For example, with two workers:

```
Stop the Bandit Raid (Security)
4/12 (33.3%)
Assigned to: Strategos Korrath, Administrator Vex
Description: Drive off the outland bandits before they raid the Materials stores
```

- It has no `Pays:` line. The three names and descriptions are in `tasks.md`, K3.
- A riot that breaks out changes nothing in the entry.
- **When it goes away,** by being finished or by a raid striking, the refresh after that
  tick no longer lists it. The player never sees it at 100%. The names of its workers no
  longer have a "Working on" part. What the boxes show is in M9.
- **A garrison call that ends the threat** removes it at once, in the refresh after the press and
  not after the next tick. The same holds for the choices in the task box. **Stage D** (The
  soldiers' favour; Roadmap D, "A soldiers' favour")
- **A garrison call that does not end it** adds 12 to its progress, and its workers stay.
- If another threat forms on the day one is averted, the old entry is gone and the new
  one is at the end of the list, at 0.0% with no `Assigned to:` line.

**Tasks that arrive.** **Stage D** (Complexity deepens as the game goes on; Roadmap D, "A new game
shows only" and "All three are Intelligence tasks")

`Informant Network`, `Court the Garrison` and `Court the Noble Houses` are not in the list of a new
game. Each is there after the tick that brings it (`favours.md`, F2), as the last entry and the
last choice at that moment, and stays until New Game. They too need no special case. For example:

```
Court the Garrison (Intelligence)
12/15 (80.0%)
Assigned to: Administrator Vex, Strategos Korrath, Courtier Illyana
Description: Win a favour from the soldiers of the garrison
```

- They have no `Pays:` line: `payout_amount` is 0. What a task gives is in its description only.
  (Default, open question 29)
- One that has just been finished is still in its place, at 0.0% with no `Assigned to:` line, like
  a paying task.
- **The nobles' price rises.** The entry shows the task's present `required_progress`: `0/20 (0.0%)`
  when it arrives, `0/30 (0.0%)` after the first favour, then `0/40 (0.0%)`. Calling a favour in does
  not change it. (The nobles' favour has two uses; `favours.md`, F5)
- A task whose bank is full looks like any other in the list and in the box. (Default, open
  question 30)

### M9. Tasks tab: assigning

One row: `Assign Task:`, the subordinate box, `to`, the task box, and an `Assign`
button. (`_create_tasks_tab`)

**The choices** are the display names of every entry in `game.subordinates` and
in `game.tasks`, in those orders. Busy and injured subordinates and taken tasks are
included, and nothing in the box marks them.
(`_update_comboboxes`)

**What is chosen** is empty at launch. After that only the player changes it. A
refresh, a tick, an assignment and a new game all leave it alone, even when the
chosen task is no longer among the choices; its name then stays visible in the
box. (`_update_comboboxes` replaces only the choices.)

A task that arrives therefore changes only the number of choices. The chosen task stays chosen, and
an empty box stays empty. **Stage D** (Complexity deepens as the game goes on)

A payout therefore leaves both boxes as they were. The paying task is still among the
choices, so one press of Assign puts the same subordinate on the same task again.
**Stage B** (Tasks pay out and repeat)

**A chosen response task that goes away.** **Stage C** (Threats count down)

| Afterwards | The task box | Pressing Assign |
|---|---|---|
| No threat | Still shows its name, which is no longer among the choices | Sends the same ids as before. The simulation refuses it, with the message for a refusal. |
| A new threat, on the same day or later | Its task is the chosen one, and the box shows the new name | Assigns to the new task |

- This follows from two things: the tab keeps a choice by id, and every response task has
  the id `response` (`tasks.md`, "Edge cases").
- **The name the tab keeps is the last one shown.** When the chosen id is among the choices
  at a refresh, keep that task's present name. Otherwise, once the second threat had gone,
  the box would go back to the name of the first.
- The subordinate box never changes because of a threat.
- The table is the same when a garrison call ended the threat. It then holds at once, before the
  next tick. **Stage D** (The soldiers' favour)

**Several subordinates on one paying task.** One press assigns one subordinate. To add
another, the player chooses that one in the first box, leaves the task box alone, and
presses Assign again. Each press gives the ordinary success message, naming only the
subordinate just assigned. The response task and the three later tasks work the same way. After a payout everyone
on the task is free, and one press assigns again only the one still in the box. The
screen does not count workers: the call in M1 decides what is accepted. (`tasks.md`, K7)

**Pressing Assign** (`_assign_task`):

| Case | Title | Message | Refresh |
|---|---|---|---|
| Either box is empty, or both | `Assignment` | `Please select both a subordinate and a task` | no |
| The call returns `true` | `Assignment` | `<subordinate name> assigned to <task name>` | yes |
| The call returns `false`, and the subordinate's `injured_days` is above 0 | `Assignment Failed` | `<subordinate name> is injured and cannot be assigned for <n> <unit>` | no |
| The call returns `false`, no injury, and the task is a faction's with a full bank | `Assignment Failed` | `<task name> cannot be assigned while the bank of <faction> favours is full` | no |
| The call returns `false`, any other case | `Assignment Failed` | `Could not assign subordinate to task` | no |
| The game is over (M13), whatever is chosen | none | none | no |

- With a box empty, or after game over, the simulation is not called.
- After game over the Assign button is disabled. The two boxes still work and keep
  their choices. **Changed** (A failed tribute ends the game).
- **Moving a busy subordinate.** Assigning someone busy to the response task moves them
  there (`tasks.md`, K7). The message is the ordinary success message, and does not name
  the task they left. The refresh shows the move in both tabs. Every other assignment of a
  busy subordinate is refused, in the words of the table. **Stage C** (Several subordinates may share
  a response task)
- **Injured.** `<n>` is `injured_days` and `<unit>` is `day` for 1, otherwise `days`. The
  screen always makes the call first, and reads `injured_days` only after a `false`, to
  choose the words. The message is the same whichever task was asked for, even one that is
  gone. **Stage C** (Injury is temporary)
- **A full bank.** **Stage D** (Favours, not standing; Roadmap D, "Finishing `Court the
  Garrison`"; the wording is a default, open question 26)
  - The task is the one in `game.tasks` with the id that was asked for. It is a faction's with a full
    bank in these two cases:

    | `task.grant` | and | `<faction>` |
    |---|---|---|
    | `SOLDIERS_FAVOUR` | `soldiers_favours` is `Balance.FAVOUR_LIMIT` or more | `soldiers'` |
    | `NOBLES_FAVOUR` | `nobles_favours` is `Balance.FAVOUR_LIMIT` or more | `nobles'` |

  - So the message is `Court the Garrison cannot be assigned while the bank of soldiers' favours is
    full`, or `Court the Noble Houses cannot be assigned while the bank of nobles' favours is full`,
    each on one line and with no full stop.
  - As with an injury, the screen makes the call first and reads these only after a `false`, to
    choose the words. It never keeps an assignment back because a bank is full.
  - The message for an injury comes first. With a full bank the message is this one also for a
    subordinate who is busy elsewhere, because freeing them would not help. (Default, open question
    31)
  - `Informant Network` has no bank, so it never gives this message.
- Each message has one OK button. Closing it does nothing else.
- Refresh first, then show the message. The prototype does it the other way
  round, because its message holds up the code that follows; the Godot one does
  not.

### M10. Events Log tab

Heading `EVENTS LOG`, then the log text. (`_create_events_tab`, `_update_events`)

- It shows every entry of `game.events_log`, however many there are, and scrolls
  back to the first. **Changed** (The whole log can be read): the prototype shows
  only the latest 50.
- The oldest is at the top and the newest at the bottom, one entry per line. Long
  entries wrap at word boundaries.
- Entries are shown exactly as they are in the list. A `[` is not treated as
  formatting.
- An empty log shows nothing.
- Payout, hungry and famine lines need nothing special. They are shown as they are,
  like every other line, for example
  `Day 4: Task 'Foundry Quota' completed! +12 Materials.` and
  `Day 16: FAMINE: The city has starved.` **Stage B** (Tasks pay out and repeat;
  Famine)
- Threat lines are shown as they are too, with no mark or colour of their own, for example
  `Day 2: THREAT: A small riot is forming. It strikes in 3 days.` `threats.md` (H9) owns
  their words. **Stage C** (Threats count down)
- The lines for a task that arrives, for one that gives informants or a favour, and for a favour
  called in are shown as they are too, for example
  `Day 2: NEW TASK: Informant Network is now available.` `favours.md` (F9) owns their words.
  **Stage D** (Roadmap D, "A new game shows only" and "The status panel shows the banked favours")
- The lines of a call are there right after the press, with the day that is shown, below those of
  the last tick.

**Where the view is after a refresh.** **Changed** (The whole log can be read):
the prototype jumps to the end every time.

| Before the refresh | After it |
|---|---|
| The view is at the end | It is at the new end, so the newest entry is visible. |
| The player has scrolled up, by any amount | The same lines are in the same place. New entries are added below, out of view. |
| The log is shorter than the view | This counts as being at the end. When the log outgrows the view, the view follows. |
| New Game, wherever the view was | The log is empty, and the view follows the end again. |

- Scrolling back down to the end makes the view follow again.
- A refresh with no new entry does not move the view.
- **While the tab is hidden** the same rules hold. The place is the one the player
  left. If that was the end, opening the tab shows the newest entry. If they had
  scrolled up, opening it shows the same lines as before.
- **The first time the tab is opened** it is at the end, however many ticks came
  before.

### M11. When the display refreshes

A refresh updates everything at once: the status, all four tabs, the choices in
both boxes, and the clock controls. (`_update_display`)

| When | What is refreshed | Function |
|---|---|---|
| Launch | everything | `__init__` |
| After each tick, automatic or by hand | everything | `_advance_tick` |
| After a successful assignment | everything | `_assign_task` |
| After a new game | everything | `_new_game` |
| After a favour is called in | everything | M17 |
| A press of a favour button that the simulation refuses | nothing | M17 |
| Play, Pause, or choosing a speed | the clock controls only | `_start_automation`, `_pause_automation`, `_set_speed` |
| A press that is ignored after game over | nothing | M13 |

- After a tick, the order is: ask whether the game is over and whether the alert is
  due (M1), pause the clock if either answer is `true`, refresh, then show the
  message. The player therefore
  sees the new day and the paused clock behind the message.
- Tabs that are not open are refreshed too.
- A refresh does not change which tab is open.
- Entries for the old state are gone when the refresh returns. They are never
  shown together with the new ones.

### M12. Look

- Godot `Control` nodes, filling the window.
- A readable dark theme: light text on a dark background. Headings, subordinate
  names and task names stand out from the lines under them.
- Exact colours, fonts and sizes are free. For reference, the prototype's window
  is 1200 by 800, with white text on `#2b2b2b`.
  (`__init__`, `_setup_styles`)

### M13. Game over

**Changed** (A failed tribute ends the game) and **Stage B** (Famine). There are two
ways to lose and no way to win. In the prototype a missed tribute only logs a line,
and play goes on.

After each tick, automatic or by hand, the screen asks `game.is_game_over()`. If
it is `true`:

1. The clock pauses. The chosen speed stays in the indicator.
2. Everything is refreshed. After a missed tribute, the countdown shows 0 days and the
   last line of the log is the missed line from `imperial-tribute.md`. After a famine,
   the hunger line reads `[!] Hungry Days in a Row: 3 of 3` and the last two lines of
   the log are the hungry line and the famine line from `resources.md`.
3. One message appears, with an OK button that only closes it. The screen picks its
   text from `game.game_over_cause()` and from nothing else:

| `game_over_cause()` | Title | Text |
|---|---|---|
| `TRIBUTE` | `Game Over` | `The Imperial tribute was not paid. The game is over. Press New Game to play again.` |
| `FAMINE` | `Game Over` | `The city starved. The game is over. Press New Game to play again.` |

Until a new game is confirmed, and the same after both:

- Play/Pause, Slow, Normal, Fast, Single Tick, Assign and the three favour buttons are
  disabled and do nothing. The main screen also ignores these presses if they arrive anyway: it
  changes nothing, refreshes nothing and shows no message.
- New Game works. After Yes everything is enabled again. After No the game is
  still over.
- The tabs can be opened, the lists and the log can be scrolled, and the two
  assignment boxes can be used.
- The message does not come back, because no further tick can happen.
- **The informants and favour lines** stay as the last day left them, and so do the favour buttons
  that are shown, now disabled whatever is banked. New Game empties the lines and hides the
  buttons. **Stage D** (`favours.md`, "Edge cases")
- **With a threat open,** its line, its task and its workers, the freeze line and the
  injuries stay on screen as the last day left them, until New Game clears them. After a
  famine the countdown shows the same days as the day before, because that day never
  reached the threat step. The message does not mention the threat. (`threats.md`, H1)
  **Stage C**

**Who knows what.** The main screen gives the clock controls the answer as an
argument, because they never see the game. The Tasks tab already gets the game in
`refresh`, and reads `game.is_game_over()` there. The status panel needs neither: its three
buttons follow the `can_` methods, which are `false` after game over. None of them decides
anything, and all three still report every press. Only the main screen ignores presses.

### M14. Low Materials alert

**Changed** (Low Materials alert). The prototype has a pop-up for this that can
never appear; see "Left out". Stage B leaves the rule as it was, but the amount it
names now grows: 30 for the first tribute, 40 for the second, and so on (Tribute
climbs). Stage D lets it come a second time for a tribute that was delayed (The low
Materials alert is given again after a delay).

After each tick, automatic or by hand, the screen asks
`game.tribute.is_low_materials_alert(game.resources)`. If it is `true` and the game is
not over:

1. The clock pauses and keeps the chosen speed. If it was paused already, it
   stays paused.
2. Everything is refreshed.
3. One message appears, with an OK button that only closes it:

| Title | Text |
|---|---|
| `Low Materials` | `The Imperial tribute is due in <days> days. It needs <amount> Materials, and you have <materials>.` |

- `<days>` is `tribute.days_until_due`, which is always 3 here, `<amount>` is
  `tribute.amount`, and `<materials>` is `resources.materials` after the tick.
- The question is asked only after a tick. A refresh, an assignment, a favour called in, Play
  and New Game never ask it. Without a delay the countdown is at 3 after only one tick per
  tribute, so the alert appears at most once.
- **After a delay it is given again.** The owner decided this: if a tribute is delayed, the alert
  comes when the new countdown reaches 3 days with Materials still below the amount due. A tribute
  can be delayed once, so the alert appears at most twice for it. **Stage D** (The low Materials
  alert is given again after a delay; Roadmap D, "After a tribute is delayed")

  | The delay is called in with | Alert before it | Alert after it |
  |---|---|---|
  | 4 days or more left | none yet | once, at 3 days, if Materials are short then |
  | 3 days or fewer left | given at 3 days, if Materials were short then | once more, when the countdown is back at 3 days, if Materials are short then |

- The screen has no part in this. It asks the same question after every tick and keeps no note of
  earlier alerts. It relies on `is_low_materials_alert` being `true` whenever the countdown is at 3
  with Materials below the amount.
- A delay called in right after the alert's OK is the use the alert is made for: the countdown goes
  from 3 to 8.
- Afterwards play goes on as usual. Play runs the clock at the chosen speed after
  a full wait, and nothing else is disabled.
- The alert is about the Materials held now, not a forecast. They may still grow
  to the amount in the last 3 days.
- **If the city starves on that same day,** only the game-over message appears. The
  simulation still answers `true` (`imperial-tribute.md`, "Edge cases"), and the
  screen leaves the alert out, because no tribute will be collected any more.

### M15. Windows that overlap

The clock can run behind an assignment message or the New Game question, so the
alert or the game-over message, for either ending, can come due while a window is
open. Only one window is shown at a time, and the later message waits. In every row
the clock pauses, and the screen behind is refreshed, at the tick and not when the
message appears.

| Open window | Comes due | What the player sees |
|---|---|---|
| Assignment message | alert or game over | The assignment message stays. When it is closed, the new message appears. |
| New Game question | alert or game over | The question stays. After No, or closing it, the new message appears. After Yes the waiting message is thrown away, because it is about the old game, and the new game starts as usual. |
| Alert | - | Nothing can come due. The clock is paused, and an open window blocks the controls behind it. |
| Game over message | - | Nothing can come due. |

- "Closed" means with its button, with the window's X, or with Escape.
- An assignment message and the New Game question never wait, because the player
  cannot press Assign or New Game behind an open window.
- If several messages wait, they appear one after another, oldest first. The
  player cannot bring this about, but no message may replace another.

### M16. Threats open no window

**Stage C** (Threats count down). A threat that forms, counts down, strikes or is averted,
a riot, a freeze and an injury open no message and do not stop the clock. The player sees
them in the status, the two lists and the log, all from the refresh after that tick. The
roadmap asks for no more. (Open question 16)

The windows of M13 and M14 come as before on a day that also has a threat. A bandit raid
can be the reason that Materials are low at 3 days, or that a tribute is missed.

A task that arrives, a task that gives informants or a favour, and informants that run out open no
window and do not stop the clock either. **Stage D** (Roadmap D, "A new game shows only", which asks
for a log line; default, open question 25)

### M17. Calling a favour in

**Stage D** (Favours, not standing; The soldiers' favour; The nobles' favour has two uses; Roadmap
D, "The status panel shows the banked favours")

Three buttons in the status panel, each to the right of its faction's line:

| Button | Line | Shown when | Enabled when | Call |
|---|---|---|---|---|
| `Call In Garrison` | soldiers | `has_task("garrison")` | `can_call_in_garrison()` | `call_in_garrison()` |
| `Delay Tribute` | nobles | `has_task("nobles")` | `can_call_in_tribute_delay()` | `call_in_tribute_delay()` |
| `Hold Demand` | nobles, after `Delay Tribute` | `has_task("nobles")` | `can_call_in_tribute_hold()` | `call_in_tribute_hold()` |

- A button is shown exactly when its line is. While it cannot be used it is still shown, disabled.
- The panel asks the methods in the table at every refresh. It does not look at the favours, the
  threat or the tribute to find the answer itself. What makes each `true` is in `favours.md`, F6 to
  F8. For the player it comes to this:

| Button | Disabled when |
|---|---|
| `Call In Garrison` | no soldiers' favour is banked, or there is no threat, or the game is over |
| `Delay Tribute` | no nobles' favour is banked, or this tribute was already delayed, or the game is over |
| `Hold Demand` | no nobles' favour is banked, or a hold is waiting, or the game is over |

**Pressing one:**

1. The panel sends its signal. It changes nothing itself.
2. The main screen ignores it if the game is over (M13). Otherwise it makes the call, once.
3. If the call returns `true`, everything is refreshed. If it returns `false`, nothing happens: no
   refresh and no message. In play this cannot come about, because the button is disabled.

- **No question comes first and no message after.** The new lines in the log and the panel show the
  result. (Default, open question 25)
- **One press uses one favour.** The buttons do not move when a line changes, so a second click in the
  same place never lands on another button: `Hold Demand` is disabled right after it is used, and
  `Delay Tribute` too. `Call In Garrison` stays enabled while the threat goes on and another favour is
  banked, so a second press there uses the second favour.
- **The clock is not touched.** It stays running or paused, and the wait goes on unchanged. The day,
  the resources and the generator do not change.
- After a call the screen does not ask whether the game is over or the alert is due. No call can
  bring either about.
- Behind an open window the buttons cannot be pressed, like every other control.
- What is chosen in the two assignment boxes stays (M9).

## Edge cases

- **Finished task still chosen.** If it pays, it is still in the list and pressing
  Assign works. If it does not, which today means the audit, pressing Assign gives
  `Assignment Failed`, and after a new game the same choice is valid again.
  (`_update_comboboxes`, `_assign_task`, `_new_game`; Stage B, "Tasks pay out and
  repeat")
- **Assigning the same pair twice.** The simulation returns `true`, so the
  success message appears again. (`_assign_task`) The name is still in the
  `Assigned to:` line only once.
- **Freed without taking a turn.** When one worker's roll finishes a paying task, those
  after them have no progress line that day. They still leave the `Assigned to:` line
  with the others. (`tasks.md`, K8)
- **Everything pays on one day.** Each payout has its own log line. The Resources tab
  shows only the totals after the whole day, meal and tribute included.
- **Assigning while the clock runs.** Allowed. It counts from the next tick.
  (`_assign_task`)
- **Single Tick pressed quickly.** Each press is one full tick.
  (`_advance_tick`)
- **Finished response task still chosen.** Pressing Assign gives the ordinary refusal until
  another threat forms (M9). After New Game the box still shows the name.
- **Moved off a task as its last worker.** The entry of the task they left keeps its
  progress and has no `Assigned to:` line. (`tasks.md`, K11)
- **Injured while on a task.** Their name leaves the `Assigned to:` line in the same
  refresh that shows the injury. (`threats.md`, H7)
- **Injured, and the game is over.** Assign is disabled, so there is no message (M13).
- **Assigning someone to a paying task while work is frozen.** Accepted, with the ordinary
  success message. (`tasks.md`, K7)
- **A threat averted and another formed on the same day.** The threat line, the last entry
  and the task box all show the new one. Only the log shows that there were two.
- **New Game with a threat, a freeze or an injury.** All are gone at once: both lines are
  empty, the list has three tasks, and nobody is injured. Only the choices in the boxes
  are kept (M5).
- **New Game with informants, favours, a delay or a hold.** All are gone at once: the three lines
  are empty, the three buttons are hidden, and the later tasks are not in the list. Each arrives
  again when something in the new game calls for it. (`daily-tick.md`, G8)
- **A later task still chosen after New Game.** The box shows its name, which is not among the
  choices, and Assign gives the ordinary refusal. When the task arrives in the new game it is the
  chosen one again. (M9)
- **Two arrivals on one day.** Both are in the list, in the order they came, and each has its log
  line. (`daily-tick.md`, G5)
- **A favour earned today.** The count goes up in the refresh after that tick. If there is a threat,
  `Call In Garrison` is enabled from then on. (Stage D, "Favours, not standing")
- **A soldiers' favour with no threat.** The button stays disabled until a threat forms, and is
  enabled in the refresh after that tick. (Stage D, "The soldiers' favour")
- **The garrison ends the threat with subordinates on its task.** They are free at once in both
  tabs, and can be assigned before the next tick. (`favours.md`, "Edge cases")
- **The garrison puts down a riot that froze work or injured someone.** The threat line is empty.
  The freeze line and the injury stay until their day has passed. (`favours.md`, "Edge cases")
- **A delay and a hold on one tribute.** Both show at once: the longer countdown, and
  ` (hold waiting)`. (`favours.md`, F7 and F8)
- **A favour called in behind a full bank.** The count goes to `1 of 2`, and the faction's task can
  be assigned at once. (Roadmap D, "Finishing `Court the Garrison`")
- **A delay on the last day.** The line goes from `[!] Imperial Tribute Due: 1 day (40 Materials)` to
  `Imperial Tribute Due: 6 days (40 Materials)`. (Stage D, "The nobles' favour has two uses")
- **Tribute paid.** The countdown goes from `1 day` to `10 days`, the amount shown goes
  up by 10 unless a hold was waiting, and the mark goes away. (`_update_status`; Stage B,
  "Tribute climbs"; Stage D, "The nobles' favour has two uses")
- **Tribute missed.** The countdown goes from `1 day` to `0 days`, the mark stays,
  and the game is over (M13).
- **Exactly enough Materials at 3 days.** With 30 held and 30 due there is no
  alert. With 29 there is. For the second tribute the same holds at 40 and 39.
- **Food again after a hungry day.** The hunger line is empty after the first full
  meal, whatever it said before. (Stage B, "Famine")
- **Famine on the day tribute is due.** The tribute line shows `0 days`, but nothing
  was collected or missed. The message is the one for famine. (`daily-tick.md`, "Edge
  cases")
- **New Game after hungry days or a famine.** The new city is fed: the hunger line is
  empty.
- **Assigning when the countdown is at 3.** The display is refreshed, but the alert
  does not come again (M14).
- **New Game while running at Fast.** The new game is paused with Slow chosen.
- **New Game while scrolled up in the log.** The new log is followed from its
  first entry (M10).
- **No subordinates or no tasks.** The list and its box are empty, and the rest
  works as usual. (`_update_subordinates`, `_update_tasks`)
- **More than 50 log entries.** All are shown. The prototype drops the first at
  51 (`_update_events`).
- **An id with nobody behind it.** Only a test can set this up. Show the id
  itself in place of the name, also when it is one of several in an `Assigned to:`
  line. This is a porting choice: the prototype stores
  names, so it always has one to show.
- **Closing the window** ends the game with no question. The prototype stops the
  clock first (`main.on_closing`); in Godot quitting is enough.

## Left out

| In the prototype | Why it is left out |
|---|---|
| The pop-up "Warning: Insufficient materials for Imperial tribute!" (`_advance_tick`) | It can never appear. It needs a counter of 0 or less after a tick, and the tick always resets the counter first. The alert in M14 takes its place, with its own text and 3 days before the tribute. |
| Typing in the two assignment boxes (`_create_tasks_tab`) | They accept free text only because they were not set to read-only. Text that is not a real name is always refused. The player picks from the list. See open question 1. |
| Typing in the log (`_create_events_tab`) | Same cause. Anything typed is wiped by the next refresh. The log is read-only. |
| `Imperial Tribute Due: 7 days` without the amount, and the other first texts (`_create_widgets`, `_create_resources_tab`) | They are replaced before the window appears. |
| `_initialize_game_tasks` | `GameState` does this (`tasks.md`, K5). |
| Emoji | Plain text is used instead: `[!]`, `(fulfilled)`, `(not fulfilled)`, `Play`, `Pause`. |
| Exact colours, fonts, sizes and spacers (`_setup_styles`, `_create_widgets`) | Not required; see M12. |

## Parts that can be built separately

Parts 1 to 8 are built and merged:

| Part | Rules | Files |
|---|---|---|
| 1. Clock | M3 | `scripts/ui/tick_clock.gd`, `tests/test_tick_clock.gd` |
| 2. Status panel | M2 | `scenes/ui/status_panel.tscn`, `scripts/ui/status_panel.gd`, `tests/test_status_panel.gd` |
| 3. Clock controls | M4 | `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd`, `tests/test_clock_panel.gd` |
| 4. Resources tab | M6 | `scenes/ui/resources_tab.tscn`, `scripts/ui/resources_tab.gd`, `tests/test_resources_tab.gd` |
| 5. Subordinates tab | M7 | `scenes/ui/subordinates_tab.tscn`, `scripts/ui/subordinates_tab.gd`, `tests/test_subordinates_tab.gd` |
| 6. Tasks tab | M8, M9 except the messages | `scenes/ui/tasks_tab.tscn`, `scripts/ui/tasks_tab.gd`, `tests/test_tasks_tab.gd` |
| 7. Events Log tab | M10 | `scenes/ui/events_tab.tscn`, `scripts/ui/events_tab.gd`, `tests/test_events_tab.gd` |
| 8. Main screen | M1, M5, the messages in M9, M11, M12 | `scenes/main.tscn`, `scripts/main.gd`, `scenes/ui/theme.tres`, `tests/test_main_screen.gd` |

Stage Q changed them in five parts, which are also built and merged: Q1, the wording of
M2; Q2, the whole log of M10; Q3, the default speed and the paused indicator of M3 to
M5; Q4, the Assign button after game over; Q5, game over, the alert and the waiting
messages of M13 to M15.

Stage B changed them in three parts, which are also built and merged: B1, the payouts and
several workers in the Tasks tab; B2, population, food and hunger in the status panel; B3,
the famine ending on the main screen.

Stage C changed them in four parts, which are also built and merged: C1, the threat and freeze
lines in the status panel; C2, injuries in the Subordinates tab; C3, the name a chosen response
task keeps in the box; C4, the wording of a refusal on the main screen.

### Stage D changes

"The simulation" means the code orders that change `scripts/sim/` for Stage D. (`hub/roadmap.md`,
Stage D, "Order of work")

| Part | Rules | Files | Existing tests it breaks and must update | New tests | Must be merged first |
|---|---|---|---|---|---|
| D0. New values, **in the simulation orders themselves** | none | `tests/test_main_screen.gd` | The seven listed below | none | Nothing |
| D1. Status panel | M2, and the panel's half of M17 | `scenes/ui/status_panel.tscn`, `scripts/ui/status_panel.gd`, `tests/test_status_panel.gd` | The three listed below | T55 to T57 | `informant_days`, `soldiers_favours`, `nobles_favours`, `has_task`, the three `can_call_in_` methods, `tribute.is_delayed`, `tribute.is_held`, `SimTask.Grant` and `Balance.FAVOUR_LIMIT` |
| D2. Tasks tab | M8, M9 except the messages | `tests/test_tasks_tab.gd` | None | T58, T59 | The names above, and `call_in_garrison` |
| D3. Main screen | M1, M9 (the messages), M11, M13, M14, M16, M17 | `scenes/main.tscn`, `scripts/main.gd`, `tests/test_main_screen.gd` | None. T24, T33, T40, T41, T49 and T53 ask for more | T60 to T66; H1 to H4 and W9, by hand | The whole simulation, and D1 |

- **All three parts need the simulation first.** Without it their files do not even load, because
  the names in the last column are missing.
- **D1 and D2 share no file** and can be built side by side. D3 does not need D2.
- **D3 comes last,** and soon after D1. In between, the three buttons are shown and enabled as they
  should be, but pressing one does nothing.
- D2 changes no code. The Tasks tab already shows the later tasks as M8 says and keeps the choices
  as M9 says. The tests hold it to that.
- D3 also corrects the comment above `_tick` in `scripts/main.gd`, which says that the alert comes
  once per tribute.
- D0 and D3 share `tests/test_main_screen.gd`, so they cannot be built side by side.
- Before D1 is merged nothing on screen is wrong, only missing: the later tasks show up and can be
  assigned as soon as the simulation has them, and a full bank gives the ordinary refusal.
- The clock, the clock controls, the Resources tab, the Subordinates tab and the Events Log tab need
  no change, and neither do their tests.

**Existing test methods that break.** Found by running the whole suite on a throwaway build, first
with the Stage D simulation alone and then with these interface changes too.

| File | Methods | Because of | Updated in |
|---|---|---|---|
| `tests/test_main_screen.gd` | `test_t40_game_over_by_famine`, `test_t49_a_threat_forms`, `test_t50_moving_busy_subordinates_and_a_threat_averted`, `test_t51_a_small_gang_raid_strikes`, `test_t51_a_large_bandit_raid_strikes`, `test_t52_a_riot`, `test_t54_famine_with_a_threat_open` | the simulation: an arrival line in the log, or a later task in the list and the box | D0 |
| `tests/test_status_panel.gd` | `test_m2_order_of_the_lines`, `test_t45_threat_line`, `test_t46_freeze_line` | the panel has ten children. Two of them are rows with no `text`, so the helper `_check_threat_and_freeze` stops on a script error. It must read the ten labels by name | D1 |
| `tests/test_tasks_tab.gd` | none | | |

- In D0 only logs, lists of tasks and numbers of choices change. No draw, resource, day, message or
  progress in any existing test does, so seed 2 and all the day seeds are kept.
- `tests/run_tests.gd` can count a method that stops on a script error as passed. Search the
  output for `SCRIPT ERROR` as well as `FAIL`.

### How the parts connect

These names are porting choices. They are fixed here so that the parts can be
built apart and still fit.

**`TickClock`** extends `RefCounted`. It knows nothing about the game.

| Member | Meaning |
|---|---|
| `enum Speed { SLOW, NORMAL, FAST }` | `NONE` is removed |
| `speed: Speed`, `running: bool` | Start as `SLOW` and `false` |
| `set_speed(new_speed: Speed) -> void` | Choose a speed; if running, start a new wait |
| `toggle() -> void` | Play or pause |
| `stop() -> void` | Pause and throw away the wait; keep the speed |
| `advance(seconds: float) -> bool` | Add time to the wait. When the wait is over, return `true` and start a new wait from zero. Otherwise, or when paused, return `false`. |

**Panels and tabs.** Every root is a `Control` node.

| Part | Method | Signals |
|---|---|---|
| Resources, Subordinates, Events Log | `refresh(game: GameState) -> void` | none |
| Status | `refresh(game: GameState) -> void`. It also reads `has_task` and the three `can_call_in_` methods, for the buttons. | `garrison_pressed`, `delay_pressed`, `hold_pressed`, with no arguments |
| Tasks | `refresh(game: GameState) -> void`. It also reads `game.is_game_over()`, to disable Assign. | `assign_requested(subordinate_id: String, task_id: String)`, with `""` for an empty box |
| Clock controls | `refresh(clock: TickClock, game_over: bool = false) -> void`. The caller says whether the game is over. | `play_pause_pressed`, `speed_pressed(speed: TickClock.Speed)`, `tick_pressed`, `new_game_pressed` |

**The main screen** owns the generator, the `GameState`, the `TickClock` and the
two dialogs. It connects the signals and has these methods:

| Method | Meaning |
|---|---|
| `start(rng: RandomNumberGenerator) -> void` | Make the game with this generator and a new `TickClock`, empty the list of waiting messages, and refresh. `_ready` calls it with a new, randomized generator. A confirmed New Game calls it with the same one as before. |
| `_process(delta: float) -> void` | If `clock.advance(delta)` is `true`, do one tick as in M11. |
| `show_waiting_message() -> void` | If neither dialog is visible and a message is waiting, put the oldest one in `%MessageDialog` and open it. Otherwise do nothing. Tests call it by this name. |

The three signals of the status panel are connected in `scenes/main.tscn` to
`_on_status_panel_garrison_pressed`, `_on_status_panel_delay_pressed` and
`_on_status_panel_hold_pressed`.

The main screen keeps the waiting messages in a list. Every message goes through
that list: add it, then call `show_waiting_message()`. With no window open it
therefore appears at once.

**Node names used by tests.** Each has "Access as Unique Name" turned on.

| Scene | Nodes |
|---|---|
| Status | `%DayLabel`, `%TributeLabel`, `%PopulationLabel`, `%FoodLabel`, `%HungerLabel`, `%ThreatLabel`, `%FreezeLabel`, `%InformantsLabel` (`Label`, one line each, from top to bottom), then the rows `SoldiersRow` with `%SoldiersLabel` and `%GarrisonButton`, and `NoblesRow` with `%NoblesLabel`, `%DelayButton` and `%HoldButton` (`HBoxContainer`, `Label`, `Button`) |
| Clock controls | `%PlayPauseButton`, `%SlowButton`, `%NormalButton`, `%FastButton`, `%SpeedLabel`, `%TickButton`, `%NewGameButton` |
| Resources | `%MaterialsLabel`, `%BiologicsLabel`, `%MineralsLabel` |
| Subordinates | `%List`, with one child per subordinate |
| Tasks | `%List`, with one child per task; `%SubordinateBox`, `%TaskBox` (`OptionButton`), `%AssignButton` |
| Events Log | `%LogText` (`RichTextLabel`, BBCode off) |
| Main | `%StatusPanel`, `%ClockPanel`, `%Tabs` (`TabContainer`), `%ResourcesTab`, `%SubordinatesTab`, `%TasksTab`, `%EventsTab`, `%MessageDialog` (`AcceptDialog`), `%NewGameDialog` (`ConfirmationDialog`) |

### Notes for the builder

Checked in Godot 4.8 stable:

- **Tests run before the scene tree is active.** In `tests/run_tests.gd`, a node
  added to `root` is not inside the tree: `_ready` does not run, `@onready`
  variables stay null, `Timer.start` and `popup_centered` report errors. So:
  - Look nodes up with `get_node("%Name")` when they are used, not with
    `@onready`.
  - Make signal connections in the scene file, or in `start` or `refresh` guarded
    against connecting twice, not in `_ready`.
  - Use `_process` and `TickClock`, not a `Timer`.
  - Set a dialog's title and text first, then open it only if
    `is_inside_tree()`.
  - A dialog's `visible` can still be set to `true` and `false` there. That sends
    no `visibility_changed`, so T35 calls `show_waiting_message()` itself.
- **`OptionButton` chooses the first item by itself** when an item is added to an
  empty one, and `clear()` loses the choice. After refilling a box, restore the
  choice by id. If nothing is chosen, use `select(-1)`. If the chosen task is
  gone, use `select(-1)` and then set `text` to its name. The tab therefore keeps
  the chosen id and name itself.
- **`queue_free` leaves the old entries in the list** until the end of the frame.
  Use `remove_child` and then `free`.

These were tried in Godot 4.8 stable for the Stage Q changes, with throwaway code
in a running scene tree:

- **The log follows the end by itself, if text is only ever added.** Keep
  `scroll_following` on, and remove the code that moves the scroll bar. In
  `refresh`, join all entries with line breaks and compare the result with
  `get_parsed_text()`:
  - if the new text starts with the shown text, pass only the rest to `add_text`,
    and nothing if there is no rest;
  - otherwise call `clear()` first, and then add all of it.

  `RichTextLabel` then keeps the view in place after the player scrolls up, and
  follows again once they return to the end. This also works while the tab is
  hidden. `clear()` makes it follow the end again, which is what New Game needs.
- **Setting `text` does not work for this.** It jumps to the end even when the
  player has scrolled up.
- **A second dialog over an open one prints an error:** `Attempting to make child
  window exclusive, but the parent window already has another exclusive child.`
  Opening `%MessageDialog` again with a new text prints nothing, but the first
  message is lost. That is why messages wait (M15).
- **When to show the next message.** Connect `visibility_changed` of both dialogs
  to `show_waiting_message` in the scene file, as a deferred connection
  (`flags=3`). It must be deferred:
  - on Yes, the question is hidden before `confirmed` is sent, so without the
    delay the old game's message would open before the new game starts;
  - on No, X or Escape, `canceled` is sent before the dialog is hidden, so
    `canceled` is not a signal to open the next one.

Tried in Godot 4.8 stable for the Stage B changes, in a running scene tree:

- **An empty `Label` keeps the height of one line.** For the hunger line, set `text` to
  `""` and leave the label visible. Hiding it made the status panel 27 pixels shorter,
  and the tabs, with the log in them, moved up and down by that much.

Tried in Godot 4.8 stable for the Stage C changes, in a running scene tree of 1152 by 648:

- **There is room for the two new lines.** The status panel is 185 high with seven lines,
  which leaves 377 for the tabs and 282 for the log text.
- **The longest texts fit.** The freeze line needs 476 of the 594 pixels the panel has, and
  `[!] Threat: large underhive gang raid, strikes in 4 days` needs 409. Neither pushes the
  clock controls aside.

Tried in Godot 4.8 stable for the Stage D changes, in a running scene tree of 1152 by 648, which is
the default size of the window:

- **Keep the height of the two rows.** A hidden button gives up its height, so give `SoldiersRow` and
  `NoblesRow` a `custom_minimum_size` of 33 high, the height of a button in `theme.tres`. Leave the
  rows and their labels visible at all times, set a label's `text` to `""` before its task has
  arrived, and set `visible` on the buttons only.
- **Keep the buttons in place.** Give `%SoldiersLabel` and `%NoblesLabel` a `custom_minimum_size` 290
  wide. The longest text, `Nobles' Favours: 2 of 2 (hold waiting)`, needs 284. Without this, pressing
  `Hold Demand` widens the label and pushes `Delay Tribute` under the pointer, and a double click then
  uses a second favour.
- **It all fits.** The panel is 286 high, with or without the new lines and buttons. The tabs begin
  at 356, are 276 high and end at 632, inside the window. The nobles row needs 549 of the 594 pixels
  the panel has. The clock controls stay where they were.
- **The tabs are 101 pixels shorter than in Stage C.** The log text is 181 high, and the list on the
  Tasks tab 134, which is little more than one entry. Both scroll. (Open question 28)

## How to test

### Headless tests

Each test instantiates its own scene, does not add it to the tree, and calls
`free()` on it at the end. A test "presses" a button with `pressed.emit()`. This
works even on a disabled button, so check `disabled` separately.

The seeded values were produced in Godot 4.8 stable, by running the interface on a
throwaway copy of the simulation with the Stage D rules. They hold for the numbers in
`Balance` today: if the owner tunes one, the tests that depend on it change with it.
Texts are compared whole.

"Seed 2 game" means `GameState.new(rng)` with a generator with `seed = 2`. Its
subordinates are listed in `subordinates.md`, T4. The texts of a list entry are
the `text` values of the labels under it, from top to bottom.

"Day seed N" means: after the game is made, set `game.rng.seed = N`. The subordinates are
then still those of seed 2, and only the days depend on N. The threat and favour tests use this.

"Add `informants`" (or `garrison`, or `nobles`) means calling `game.add_task` with the values in
`favours.md`, F1. This logs nothing.

**Clock: `tests/test_tick_clock.gd`** (M3)

| Test | Steps, on a new `TickClock` | Expected |
|---|---|---|
| T1 | none | `speed` `SLOW`, `running` `false` |
| T2, Play runs at Slow | `toggle()`, `advance(1.5)`, `advance(0.5)` | `speed` `SLOW`, `running` `true`; `false`, `true` |
| T3 | `set_speed(NORMAL)`, `advance(10.0)` | `speed` `NORMAL`, `running` `false`; returns `false` |
| T4 | `set_speed(SLOW)`, `toggle()`, `advance(1.5)`, `advance(0.5)`, `advance(1.5)`, `advance(0.5)` | `false`, `true`, `false`, `true` |
| T5 | As T4 with `NORMAL`: `advance(0.5)`, `advance(0.5)` | `false`, `true` |
| T6 | As T4 with `FAST`: `advance(0.25)`, `advance(0.25)` | `false`, `true` |
| T7, pause drops the wait | `SLOW`, `toggle()`, `advance(1.5)`, `toggle()`, `advance(5.0)`, `toggle()`, `advance(1.5)`, `advance(0.5)` | `false`, `false`, `false`, `true` |
| T8, a new speed restarts the wait | `SLOW`, `toggle()`, `advance(1.5)`, `set_speed(NORMAL)`, `advance(0.5)`, `advance(0.5)` | `running` stays `true`; `false`, `false`, `true` |
| T9, no catching up | `FAST`, `toggle()`, `advance(10.0)`, `advance(0.25)`, `advance(0.25)` | `true`, `false`, `true` |
| T10, stop keeps the speed | `FAST`, `toggle()`, `advance(0.25)`, `stop()`, `toggle()`, `advance(0.25)`, `advance(0.25)` | After `stop()`: `running` `false`, `speed` `FAST`. Then `true` for `running`. The three calls to `advance` return `false`, `false`, `true` |

**Status: `tests/test_status_panel.gd`** (M2)

**T11.** Refresh with a seed 2 game, then set `day`, `tribute.days_until_due` and
`tribute.amount` directly and refresh again for each row.

| Day | Days | Amount | Day text | Tribute text |
|---|---|---|---|---|
| 1 | 7 | 30 | `Day 1` | `Imperial Tribute Due: 7 days (30 Materials)` |
| 4 | 4 | 30 | `Day 4` | `Imperial Tribute Due: 4 days (30 Materials)` |
| 5 | 3 | 30 | `Day 5` | `[!] Imperial Tribute Due: 3 days (30 Materials)` |
| 6 | 2 | 30 | `Day 6` | `[!] Imperial Tribute Due: 2 days (30 Materials)` |
| 7 | 1 | 30 | `Day 7` | `[!] Imperial Tribute Due: 1 day (30 Materials)` |
| 8 | 0 | 30 | `Day 8` | `[!] Imperial Tribute Due: 0 days (30 Materials)` |
| 8 | 10 | 40 | `Day 8` | `Imperial Tribute Due: 10 days (40 Materials)` |

**T36, population and food.** The three texts are those of `%PopulationLabel`,
`%FoodLabel` and `%HungerLabel`. Use one panel and one seed 2 game for all of it.

1. Refresh with the new game: `Population: 4,000`, `Food: 4 Biologics eaten each day`
   and `""`.
2. For each row, set `resources.biologics`, call
   `game.population.eat(game.resources, 2)` and refresh. The first two texts never
   change.

| Biologics before the meal | `hungry_days` after it | Hunger text |
|---|---|---|
| 0 | 1 | `[!] Hungry Days in a Row: 1 of 3` |
| 3 | 2 | `[!] Hungry Days in a Row: 2 of 3` |
| 4 | 0 | `""` |
| 5 | 0 | `""` |
| 0 | 1 | `[!] Hungry Days in a Row: 1 of 3` |
| 1 | 2 | `[!] Hungry Days in a Row: 2 of 3` |
| 2 | 3 | `[!] Hungry Days in a Row: 3 of 3` |

3. For each row, set `population.size` and refresh:

| `size` | Population text | Food text |
|---|---|---|
| 0 | `Population: 0` | `Food: 0 Biologics eaten each day` |
| 999 | `Population: 999` | `Food: 0 Biologics eaten each day` |
| 1000 | `Population: 1,000` | `Food: 1 Biologics eaten each day` |
| 12000 | `Population: 12,000` | `Food: 12 Biologics eaten each day` |
| 1234567 | `Population: 1,234,567` | `Food: 1234 Biologics eaten each day` |

A refresh changes nothing in the game: `size`, `hungry_days`, `starved`, the resources
and `rng.state` are the same before and after each one.

**T45, the threat line.** The text of `%ThreatLabel`. Use one panel and one seed 2 game for
all rows, in this order. For each, set `game.threat` to a new `Threat` with these values and
refresh.

| `kind` | `is_large` | `days_left` | `riot_days` | Threat text |
|---|---|---|---|---|
| `threat` is `null` (the new game) | | | | `""` |
| `GANG_RAID` | `false` | 3 | 0 | `[!] Threat: small underhive gang raid, strikes in 3 days` |
| `GANG_RAID` | `true` | 4 | 0 | `[!] Threat: large underhive gang raid, strikes in 4 days` |
| `GANG_RAID` | `false` | 6 | 0 | `[!] Threat: small underhive gang raid, strikes in 6 days` |
| `GANG_RAID` | `true` | 7 | 0 | `[!] Threat: large underhive gang raid, strikes in 7 days` |
| `BANDIT_RAID` | `false` | 2 | 0 | `[!] Threat: small outland bandit raid, strikes in 2 days` |
| `BANDIT_RAID` | `true` | 1 | 0 | `[!] Threat: large outland bandit raid, strikes in 1 day` |
| `RIOT` | `false` | 3 | 0 | `[!] Threat: small riot, strikes in 3 days` |
| `RIOT` | `true` | 1 | 0 | `[!] Threat: large riot, strikes in 1 day` |
| `RIOT` | `false` | 0 | 1 | `[!] Threat: small riot, has lasted 1 day` |
| `RIOT` | `true` | 0 | 2 | `[!] Threat: large riot, has lasted 2 days` |
| `RIOT` | `true` | 0 | 11 | `[!] Threat: large riot, has lasted 11 days` |
| `threat` is `null` | | | | `""` |

In every row the label is `visible`, the freeze text is `""`, and the other eight lines are
those of the new game, the last three `""`. A refresh changes no field of the threat, and `rng.state` is the
same.

**T46, the freeze line.** With no threat, set `game.frozen_days` to 0, 1, 2 and 0 and refresh
after each. The text of `%FreezeLabel` is `""`, then twice
`[!] Work Frozen: paying tasks will not advance on the next day`, then `""`. The label is
always `visible`, and the threat text is `""`. `frozen_days` is not changed by a refresh.

The children of the panel are, in this order, `DayLabel`, `TributeLabel`, `PopulationLabel`,
`FoodLabel`, `HungerLabel`, `ThreatLabel`, `FreezeLabel`, `InformantsLabel`, `SoldiersRow` and
`NoblesRow`. The children of `SoldiersRow` are `SoldiersLabel` and `GarrisonButton`, and those of
`NoblesRow` are `NoblesLabel`, `DelayButton` and `HoldButton`. The buttons read `Call In Garrison`,
`Delay Tribute` and `Hold Demand`.

**T55, the informants line.** The text of `%InformantsLabel`. Use one panel for all rows, in this
order.

| Step | Informants text |
|---|---|
| a seed 2 game | `""` |
| add `informants` | `Informants: not active` |
| `informant_days` 15 | `Informants: active for 15 days` |
| `informant_days` 2 | `Informants: active for 2 days` |
| `informant_days` 1 | `Informants: active for 1 day` |
| `informant_days` 0 | `Informants: not active` |
| a new `GameState` | `""` |

In every row the label is `visible`, the soldiers and nobles texts are `""`, and all three buttons
are hidden (`visible` is `false`). A refresh does not change `informant_days` or `rng.state`.

**T56, the favour lines and the buttons.** Use one panel for all rows, in this order, and a new seed 2
game for each. "Added" says which of `garrison` and `nobles` to add. "Threat" means setting
`game.threat` to a small riot with `days_left` 3. "Other" gives fields to set to `true`. A button is
hidden, or shown and disabled, or shown and enabled.

| Added | Soldiers | Nobles | Threat | Other | Soldiers text | Garrison button | Nobles text | Delay button | Hold button |
|---|---|---|---|---|---|---|---|---|---|
| none | 1 | 1 | yes | | `""` | hidden | `""` | hidden | hidden |
| `garrison` | 0 | 0 | no | | `Soldiers' Favours: 0 of 2` | disabled | `""` | hidden | hidden |
| `garrison` | 1 | 0 | no | | `Soldiers' Favours: 1 of 2` | disabled | `""` | hidden | hidden |
| `garrison` | 1 | 0 | yes | | `Soldiers' Favours: 1 of 2` | enabled | `""` | hidden | hidden |
| `garrison` | 2 | 0 | yes | | `Soldiers' Favours: 2 of 2` | enabled | `""` | hidden | hidden |
| `garrison` | 0 | 0 | yes | | `Soldiers' Favours: 0 of 2` | disabled | `""` | hidden | hidden |
| `nobles` | 0 | 0 | no | | `""` | hidden | `Nobles' Favours: 0 of 2` | disabled | disabled |
| `nobles` | 0 | 1 | no | | `""` | hidden | `Nobles' Favours: 1 of 2` | enabled | enabled |
| `nobles` | 0 | 2 | no | | `""` | hidden | `Nobles' Favours: 2 of 2` | enabled | enabled |
| `nobles` | 0 | 1 | no | `tribute.is_delayed` | `""` | hidden | `Nobles' Favours: 1 of 2` | disabled | enabled |
| `nobles` | 0 | 1 | no | `tribute.is_held` | `""` | hidden | `Nobles' Favours: 1 of 2 (hold waiting)` | enabled | disabled |
| `nobles` | 0 | 2 | no | `tribute.is_delayed`, `tribute.is_held` | `""` | hidden | `Nobles' Favours: 2 of 2 (hold waiting)` | disabled | disabled |
| `nobles` | 0 | 0 | no | `tribute.is_held` | `""` | hidden | `Nobles' Favours: 0 of 2 (hold waiting)` | disabled | disabled |
| both | 2 | 2 | yes | | `Soldiers' Favours: 2 of 2` | enabled | `Nobles' Favours: 2 of 2` | enabled | enabled |
| both | 2 | 2 | yes | `tribute.failed` | `Soldiers' Favours: 2 of 2` | disabled | `Nobles' Favours: 2 of 2` | disabled | disabled |
| both | 2 | 2 | yes | `population.starved` | `Soldiers' Favours: 2 of 2` | disabled | `Nobles' Favours: 2 of 2` | disabled | disabled |
| none | 0 | 0 | no | | `""` | hidden | `""` | hidden | hidden |

In every row both labels are `visible` and the informants text is `""`. A refresh changes none of the
fields named here, and `rng.state` is the same. In the first row only a test can have the favours.

**T57, the signals.** Refresh with the game of the row "both, 2, 2, yes" with nothing under "Other",
and press each of the three buttons once. Each sends its own signal once and no other. The favours,
the tribute, the threat and the log are the same afterwards: the panel makes no call.

**Clock controls: `tests/test_clock_panel.gd`** (M4)

**T12.** Refresh with a clock in each state. "Over" is the `game_over` argument.

| Clock | Over | Play/Pause | Speed label | Disabled buttons |
|---|---|---|---|---|
| new | `false` | `Play` | `Speed: Slow (paused)` | Slow |
| Normal, paused | `false` | `Play` | `Speed: Normal (paused)` | Normal |
| Fast, paused | `false` | `Play` | `Speed: Fast (paused)` | Fast |
| Slow, running | `false` | `Pause` | `Speed: Slow` | Slow |
| Normal, running | `false` | `Pause` | `Speed: Normal` | Normal |
| Fast, running | `false` | `Pause` | `Speed: Fast` | Fast |
| Fast, run and then paused | `false` | `Play` | `Speed: Fast (paused)` | Fast |
| new | `true` | `Play` | `Speed: Slow (paused)` | Play/Pause, Slow, Normal, Fast, Single Tick |
| Fast, paused | `true` | `Play` | `Speed: Fast (paused)` | Play/Pause, Slow, Normal, Fast, Single Tick |

Every other button is enabled, and New Game is enabled in every row. Also take one
panel from each row to every other row: nothing may be left over from the row
before. Leaving out the argument gives the same result as `false`.

**T13.** Press each button once. Each sends its own signal once and no other. The
speed buttons send `SLOW`, `NORMAL` and `FAST`.

**Resources: `tests/test_resources_tab.gd`** (M6)

**T14.** With a new game the texts are `Materials: 50`, `Biologics: 30` and
`Minerals: 20`. Set the amounts to 0, 7 and 1200 and refresh: `Materials: 0`,
`Biologics: 7`, `Minerals: 1200`.

**Subordinates: `tests/test_subordinates_tab.gd`** (M7)

**T15.** Seed 2 game, nobody assigned. `%List` has three children with exactly
these texts:

```
Administrator Vex
Logistics: 2D6 | Security: D3 | Intelligence: 2D3

Strategos Korrath
Logistics: 2D3 | Security: D6+D10 | Intelligence: D6
Need: Personal guard detail (not fulfilled)

Courtier Illyana
Logistics: D6+D10 | Security: D10 | Intelligence: 2D3
Need: Luxurious quarters (not fulfilled)
```

Vex has no need, so that entry has no third line.

**T16.** Assign `illyana` to `audit`, and set `need_fulfilled` to `true` for all
three. Refresh. The first line for Illyana is
`Courtier Illyana (Working on: Test Action: Administrative Audit)` and the last is
`Need: Luxurious quarters (fulfilled)`. Vex still has two lines. `%List` still has
three children, not six.

**T47, injured.** Seed 2 game. For each row, set the `injured_days` of `korrath` and refresh
the same tab. The first line of that entry:

| `injured_days` | First line |
|---|---|
| 3 | `Strategos Korrath (Injured: 3 days)` |
| 2 | `Strategos Korrath (Injured: 2 days)` |
| 1 | `Strategos Korrath (Injured: 1 day)` |
| 0 | `Strategos Korrath` |

Every other text is that of T15 in all four rows. A refresh does not change `injured_days`.

Then set the `injured_days` of `korrath` to 1 and their `current_task` to `quota`, which only
a test can do, and assign `vex` to `quota`. The first lines are
`Administrator Vex (Working on: Foundry Quota)`, `Strategos Korrath (Injured: 1 day)` and
`Courtier Illyana`.

**Tasks: `tests/test_tasks_tab.gd`** (M8, M9)

**T17.** Seed 2 game. `%List` has three children with exactly these texts:

```
Foundry Quota (Logistics)
0/15 (0.0%)
Pays: 12 Materials
Description: Run the foundries to add Materials to the stockpile

Hydroponics Harvest (Logistics)
0/15 (0.0%)
Pays: 12 Biologics
Description: Bring in the hydroponics crop to add Biologics to the stockpile

Test Action: Administrative Audit (Intelligence)
0/5 (0.0%)
Description: Development test: completes after exactly five simulation ticks.
```

In the test, take the three descriptions from the tasks themselves
(`"Description: " + task.description`), because `tasks.md` owns their wording. The same
goes for every other test here that compares a whole entry.

**T18.** Set the progress of `quota` to 10, `harvest` to 1 and `audit` to 4, and
assign `illyana` to `audit`. Refresh. The progress texts are `10/15 (66.7%)`,
`1/15 (6.7%)` and `4/5 (80.0%)`, and the bar values match them to within 0.1. Only the
`audit` entry has an `Assigned to: Courtier Illyana` line, between its progress and its
description. Every entry has four lines.

**T19.** Set the `description` of `quota` to `""` and refresh. Its entry is exactly
`Foundry Quota (Logistics)`, `0/15 (0.0%)`, `Pays: 12 Materials`.

**T37, one, two and three workers.** Seed 2 game. Assign to `quota` in this order,
refreshing after each. Each assignment returns `true`.

| Assign | Line 4 of the `quota` entry |
|---|---|
| `illyana` | `Assigned to: Courtier Illyana` |
| `vex` | `Assigned to: Courtier Illyana, Administrator Vex` |
| `korrath` | `Assigned to: Courtier Illyana, Administrator Vex, Strategos Korrath` |

The entry always has five lines. The other four are those of T17, and so are the whole
entries of the other two tasks. If the first name is ever Vex, the names followed the
order of `subordinates`.

For the edge case "an id with nobody behind it", set the `assigned_subordinates` of
`quota` to `["ghost"]` and refresh: line 4 is `Assigned to: ghost`.

**T20.** After the first refresh, both boxes have nothing chosen (`selected` is
-1). The subordinate box lists the three names and the task box the three task names,
in order. Assign `vex` to `quota` and refresh: the choices are the same.

**T21.** Press Assign with both boxes empty: the signal carries `""` and `""`.
Choose Courtier Illyana only: `illyana` and `""`. Choose the audit as well:
`illyana` and `audit`. To choose in a test, call `select(index)` and then
`item_selected.emit(index)`.

**T22.** With both chosen as at the end of T21, refresh: both choices are the
same. Assign `illyana` to `audit` in the game, tick five times and refresh. The
task box has two choices, its `text` is still
`Test Action: Administrative Audit`, and Assign still sends `illyana` and `audit`.
Refresh with a new `GameState`: three choices, and the audit is the selected one.
No threat forms in those five days and no tribute is due, so no task arrives.

**T48, the response task, and what is left when it goes.** Seed 2 game, one tab. The tests
add and remove the task themselves, with
`add_task("response", <name>, Subordinate.GovernanceArea.SECURITY, <required>, <description>,
-1, -1, 0, true)`. Refresh after each step, and then press Assign.

| Step | `%List` | Task box: choices, `selected`, `text` | Assign sends |
|---|---|---|---|
| Add `Stop the Gang Raid`, 12, `Test one`. Set its progress to 5. Assign `korrath`, then `vex`, to `response` | four entries; the last is the one below | 4, -1, `""` | `""`, `""` |
| Choose Strategos Korrath, and the fourth task | the same | 4, 3, `Stop the Gang Raid` | `korrath`, `response` |
| Set the `injured_days` of `korrath` to 3 | the same | the same; the subordinate box still has three choices, with Korrath selected | the same |
| Remove the last task from `tasks` | three entries | 3, -1, `Stop the Gang Raid` | the same |
| Add `Put Down the Riot`, 24, `Test two` | four entries; the last is `Put Down the Riot (Security)`, `0/24 (0.0%)`, `Description: Test two` | 4, 3, `Put Down the Riot` | the same |
| Remove the last task again | three entries | 3, -1, `Put Down the Riot` | the same |
| Refresh with a new `GameState` | those of T17 | 3, -1, `Put Down the Riot` | the same |

The entry in the first step is exactly:

```
Stop the Gang Raid (Security)
5/12 (41.7%)
Assigned to: Strategos Korrath, Administrator Vex
Description: Test one
```

If the box shows `Stop the Gang Raid` after the sixth step, the tab kept the name of the
first threat.

**T58, tasks that arrive.** Seed 2 game, one tab. Refresh, and choose Courtier Illyana and Hydroponics
Harvest. Do the steps in order, and refresh after each. "New" is the last entry.

| Step | `%List` | Task box: choices, `selected`, `text` |
|---|---|---|
| Add `informants` | four entries; new: `Informant Network (Intelligence)`, `0/10 (0.0%)`, its description | 4, 1, `Hydroponics Harvest` |
| Add `garrison` | five; new: `Court the Garrison (Intelligence)`, `0/15 (0.0%)`, its description | 5, 1, `Hydroponics Harvest` |
| Add `nobles` | six; new: `Court the Noble Houses (Intelligence)`, `0/20 (0.0%)`, its description | 6, 1, `Hydroponics Harvest` |
| Set the progress of `nobles` to 12, and assign `korrath`, then `vex`, to it | six; the last is the one below | the same |
| Choose the sixth task | the same | 6, 5, `Court the Noble Houses` |
| Free both, and set `nobles` to progress 0 and `required_progress` 30, as finishing it does | six; the last has `0/30 (0.0%)` and no `Assigned to:` line | the same |

After each of the first three steps Assign sends `illyana` and `harvest`. The first three entries are
always those of T17. No new entry has a `Pays:` line. The entry of the fourth step is exactly:

```
Court the Noble Houses (Intelligence)
12/20 (60.0%)
Assigned to: Strategos Korrath, Administrator Vex
Description: Win a favour from the noble houses
```

**T59, a garrison call that ends the threat.** Seed 2 game with day seed 63. Tick once, which brings
`response` and `informants`. Add `garrison` and set `soldiers_favours` to 1. Refresh a new tab, choose
Strategos Korrath and Stop the Gang Raid, assign `korrath` to `response` in the game and refresh: the
list has six entries, the fourth with `Assigned to: Strategos Korrath`, and the task box is 6, 3,
`Stop the Gang Raid`.

Call `game.call_in_garrison()`, which returns `true`, and refresh, with no tick:

- the list has five entries: those of T17, `Informant Network` and `Court the Garrison`;
- the task box is 5, -1, `Stop the Gang Raid`, and the subordinate box still shows Strategos Korrath;
- Assign still sends `korrath` and `response`.

**Events Log: `tests/test_events_tab.gd`** (M10)

**T23.** Replace `events_log` with the given lines and refresh. Read
`get_parsed_text()` and compare every line.

| Log | Shown |
|---|---|
| empty | nothing |
| `line 1` to `line 51` | all 51, from `line 1` |
| `line 1` to `line 200` | all 200, from `line 1` |
| one line, `Day 2: [b]x[/b]` | `Day 2: [b]x[/b]` |

Do this once with a new tab for each row, and once with one tab that goes through
all the rows and back to the empty log. On the one tab, refresh twice for each row:
no line may appear twice. After each refresh `events_log` itself is unchanged.

Scrolling cannot be checked here, because nothing is laid out outside the tree.
See S1 to S9.

**Tasks tab after game over: `tests/test_tasks_tab.gd`** (M9, M13)

**T29.** Seed 2 game. Refresh: Assign is enabled. Choose Courtier Illyana and the
audit, set `game.tribute.failed` to `true` and refresh: Assign is disabled, both
boxes are enabled and both choices are the same. Refresh with a new `GameState`:
Assign is enabled, and the choices are still the same.

**Main screen: `tests/test_main_screen.gd`** (M1, M3, M5, M9, M11)

Each test instantiates `scenes/main.tscn` and calls `start(rng)` with seed 2. "Day"
means the
text of the day label. "Message" means the title and text of `%MessageDialog`,
compared whole. The dialog keeps its last title and text after it is closed, so
set both to `""` before a step that must not show a message. "The hunger line" is the
text of `%HungerLabel`, and "1 of 3" stands for `[!] Hungry Days in a Row: 1 of 3`. "The
threat line" and "the freeze line" are the texts of `%ThreatLabel` and `%FreezeLabel`. "The
favour part" is the texts of `%InformantsLabel`, `%SoldiersLabel` and `%NoblesLabel`, and for each
of the three buttons whether it is hidden, disabled or enabled. "The favour part is empty" means
three times `""` and three hidden buttons.

With this seed, and while nobody works on a paying task, the city goes hungry on Day 14
and starves on Day 16. Tests that go further set Biologics to 1000 after `start`.

In T24 to T44 no threat forms before the game ends or a new one starts, except in the last
two rows of T35: a small bandit raid forms there on Day 2, because the city is hungry. It
does not change what those rows check. T49 to T54 are the ones about threats, and T60 to T66 the
ones about favours.

**What arrives in the tests that run whole ticks.** (Stage D, "Complexity deepens as the game goes
on") Each was run again with the Stage D rules.

| Test | Ticks | Arrives |
|---|---|---|
| T22 (Tasks tab), T25, T28, T38 | 5 | nothing |
| T26, T30, T39, T44 | 2, 4, 1, 1 | nothing |
| T31 | 16 | `nobles` on Day 8 |
| T32, and T33 after it | 7 | nothing: the tribute is missed |
| T34 | 2, in the new game | only the day and the controls are checked |
| T35 | 4, or 3 in the last two rows | nothing, and `informants` on Day 2 in the last two rows |
| T40, and T41 after it | 15 | `nobles` on Day 8 |
| T42 | 15 | `nobles` on Day 8 |
| T43 | 14 | `nobles` on Day 8 |
| T49, T54 | 1, 2 | `informants` on Day 2 |
| T50 | 4 | `informants` on Day 2, `garrison` on Day 5 |
| T51 | 4 and 5 | `informants` on Day 2, `garrison` on the day of the strike |
| T52 | 9 | `informants` on Day 2, `nobles` on Day 8, `garrison` on Day 10 |
| T53 | 5 | `informants` on Day 2 |

Where it says nothing arrives, no value changes. In T31, T42 and T43 a task arrives, but no value in
those tests shows it.

**T24, launch.** `%Tabs` has the titles `Resources`, `Subordinates`, `Tasks` and
`Events Log`, and the first is open. Day is `Day 1`, and the texts of T11 (first
row), T12 (first row), T14, T15, T17 and T36 (step 1) are shown. The threat and freeze
lines are empty, and so is the favour part.

**T25, the clock table.** In order, on one screen:

| Step | Day after it | Clock controls after it |
|---|---|---|
| `_process(10.0)` | `Day 1` | `Play`, `Speed: Slow (paused)`, Slow disabled |
| Press Single Tick | `Day 2` | the same |
| Press Play, `_process(1.5)` | `Day 2` | `Pause`, `Speed: Slow`, Slow disabled |
| Press Single Tick | `Day 3` | the same |
| `_process(0.5)` (the wait was not restarted) | `Day 4` | the same |
| `_process(1.5)`, press Fast, `_process(0.25)` | `Day 4` | `Pause`, `Speed: Fast`, Fast disabled |
| `_process(0.25)` | `Day 5` | the same |
| Press Pause, `_process(10.0)` | `Day 5` | `Play`, `Speed: Fast (paused)`, Fast disabled |
| Press Normal, `_process(10.0)` | `Day 5` | `Play`, `Speed: Normal (paused)`, Normal disabled |
| Press Play, `_process(0.5)` | `Day 5` | `Pause`, `Speed: Normal`, Normal disabled |
| `_process(0.5)` | `Day 6` | the same |

No message is set in any step.

**T26, New Game.** Choose and assign `illyana` to `audit`, press Fast, press Play,
call `_process(0.5)` twice, open the Tasks tab, and press New Game. The dialog has
the title and text in M5.

- Emit the dialog's `canceled` signal: `Day 3`, still running, `Speed: Fast`.
- Press New Game again and emit `confirmed`: `Day 1`, `Materials: 50`, an empty
  log, the three tasks of T17, nobody assigned, `Play`, `Speed: Slow (paused)`, only Slow
  disabled, the Tasks tab still open, and both choices still in their boxes.
  `_process(10.0)` leaves it at `Day 1`.
- Press Play and `_process(1.5)`: `Day 1`. `_process(0.5)`: `Day 2`. The new game
  runs at Slow, although Fast was chosen before.

**T27, messages.** In order, pressing Assign each time:

| Chosen | Message |
|---|---|
| nothing | `Assignment`: `Please select both a subordinate and a task` |
| Courtier Illyana only | the same |
| Courtier Illyana and the audit | `Assignment`: `Courtier Illyana assigned to Test Action: Administrative Audit` |
| the same again | the same success message |
| Courtier Illyana and Foundry Quota | `Assignment Failed`: `Could not assign subordinate to task` (Illyana is busy) |
| Administrator Vex and the audit | the same refusal (the audit takes only one) |

After the third row, and with no tick, the Subordinates tab shows Illyana working
on the audit and the Tasks tab shows the audit assigned to Illyana. The day and
the log do not change in any row.

**T28, walkthrough.** Choose Courtier Illyana and the audit, press Assign, press
Play, then call `_process(2.0)` five times. After each call:

| Call | Day | Tribute line | Audit | Materials | Biologics | Minerals |
|---|---|---|---|---|---|---|
| 1 | `Day 2` | `Imperial Tribute Due: 6 days (30 Materials)` | `1/5 (20.0%)` | 51 | 27 | 20 |
| 2 | `Day 3` | `Imperial Tribute Due: 5 days (30 Materials)` | `2/5 (40.0%)` | 54 | 25 | 20 |
| 3 | `Day 4` | `Imperial Tribute Due: 4 days (30 Materials)` | `3/5 (60.0%)` | 56 | 22 | 22 |
| 4 | `Day 5` | `[!] Imperial Tribute Due: 3 days (30 Materials)` | `4/5 (80.0%)` | 59 | 20 | 22 |
| 5 | `Day 6` | `[!] Imperial Tribute Due: 2 days (30 Materials)` | not in the list | 61 | 17 | 22 |

The hunger line is empty after every call. The log then shows exactly:

```
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
```

Illyana's entry no longer has a "Working on" part. Pressing Assign again, with the
choices unchanged, gives the refusal message, because the audit does not repeat.

**T38, a payout, and the same pair again.** Choose Administrator Vex and Foundry Quota
and press Assign: `Assignment`: `Administrator Vex assigned to Foundry Quota`. Clear the
message and press Single Tick three times:

| Day | Foundry Quota: progress and `Assigned to:` line | Materials | Biologics | Minerals |
|---|---|---|---|---|
| `Day 2` | `7/15 (46.7%)`, `Assigned to: Administrator Vex` | 51 | 28 | 20 |
| `Day 3` | `12/15 (80.0%)`, `Assigned to: Administrator Vex` | 53 | 26 | 22 |
| `Day 4` | `0/15 (0.0%)`, no such line | 67 | 24 | 24 |

On `Day 4` the Tasks tab is exactly that of T17 and the Subordinates tab exactly that of
T15. No message was set by a tick. The boxes still show `Administrator Vex` and
`Foundry Quota`. The log is exactly:

```
Day 2: Administrator Vex made 7 progress on Foundry Quota
Day 3: Administrator Vex made 5 progress on Foundry Quota
Day 4: Administrator Vex made 5 progress on Foundry Quota
Day 4: Task 'Foundry Quota' completed! +12 Materials.
```

Press Assign once, touching neither box: the same success message, and the entry has
`Assigned to: Administrator Vex` again at `0/15 (0.0%)`. Clear the message and press
Single Tick twice. After the first, the progress is `7/15 (46.7%)`. After the second,
the Tasks tab is that of T17 again, the resources are 83, 20 and 26, and the log has
these three more lines:

```
Day 5: Administrator Vex made 7 progress on Foundry Quota
Day 6: Administrator Vex made 11 progress on Foundry Quota
Day 6: Task 'Foundry Quota' completed! +12 Materials.
```

**T39, three subordinates, one press each.** Choose Foundry Quota. Then choose Strategos
Korrath and press Assign, Courtier Illyana and press Assign, Administrator Vex and press
Assign. The messages are `Assignment`: `<name> assigned to Foundry Quota`, each with its
own name only. The entry then has
`Assigned to: Strategos Korrath, Courtier Illyana, Administrator Vex`, and all three
subordinates have ` (Working on: Foundry Quota)` after their name.

Clear the message and press Single Tick: `Day 2`, resources 63, 28 and 21, no message.
The Tasks tab is that of T17 and the Subordinates tab that of T15. The log is exactly:

```
Day 2: Strategos Korrath made 4 progress on Foundry Quota
Day 2: Courtier Illyana made 14 progress on Foundry Quota
Day 2: Task 'Foundry Quota' completed! +12 Materials.
```

Vex took no turn and is free all the same. Press Assign once:
`Administrator Vex assigned to Foundry Quota`, and the entry has
`Assigned to: Administrator Vex` alone.

**T30, the alert.** After `start`, set `game.resources.materials` to the first
column. Then do four ticks: once with Play and `_process(2.0)` four times, and
once, on a new screen, with four presses of Single Tick.

| Materials at the start | After the fourth tick | Message | Clock controls |
|---|---|---|---|
| 20 | `Day 5`, `Materials: 29` | `Low Materials`: `The Imperial tribute is due in 3 days. It needs 30 Materials, and you have 29.` | `Play`, `Speed: Slow (paused)`, only Slow disabled, both ways |
| 21 | `Day 5`, `Materials: 30` | none | With Play: `Pause`, `Speed: Slow`. By hand: `Play`, `Speed: Slow (paused)`. |

No message is set by the first three ticks. In both rows the tribute line after the
fourth is `[!] Imperial Tribute Due: 3 days (30 Materials)`.

**T31, once per tribute.** Start with 20 Materials and 1000 Biologics. Press Fast, press
Play and call `_process(0.5)` four times: the alert of T30, with `Play` and
`Speed: Fast (paused)`. Clear the message, then:

| Step | Day | Tribute line | Materials | Message |
|---|---|---|---|---|
| `_process(10.0)` | `Day 5` | `[!] Imperial Tribute Due: 3 days (30 Materials)` | 29 | none |
| Assign Courtier Illyana to the audit | `Day 5` | the same | 29 | only the assignment message; clear it |
| Press Play, `_process(0.5)` | `Day 6` | `[!] Imperial Tribute Due: 2 days (30 Materials)` | 31 | none |
| `_process(0.5)` | `Day 7` | `[!] Imperial Tribute Due: 1 day (30 Materials)` | 32 | none |
| `_process(0.5)` | `Day 8` | `Imperial Tribute Due: 10 days (40 Materials)` | 5 | none |
| `_process(0.5)` six times | `Day 14` | `Imperial Tribute Due: 4 days (40 Materials)` | 18 | none after any of them |
| `_process(0.5)` | `Day 15` | `[!] Imperial Tribute Due: 3 days (40 Materials)` | 19 | `Low Materials`: `The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 19.` |

The clock runs from the third row to the row for `Day 14`. After the last row it is
paused: `Play` and `Speed: Fast (paused)`.

**T43, the second tribute, at 40 Materials.** After `start`, set Biologics to 1000 and
Materials to the first column. Then do 14 ticks: once with Play and `_process(2.0)`, and
once, on a new screen, with Single Tick.

| Materials at the start | After the 14th tick | Message | Clock controls |
|---|---|---|---|
| 40 | `Day 15`, `Materials: 39` | `Low Materials`: `The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 39.` | `Play`, `Speed: Slow (paused)`, both ways |
| 41 | `Day 15`, `Materials: 40` | none | With Play: `Pause`, `Speed: Slow`. By hand: `Play`, `Speed: Slow (paused)`. |

No message is set by the first 13 ticks. In both rows the tribute line after the last is
`[!] Imperial Tribute Due: 3 days (40 Materials)`.

**T32, game over by a missed tribute.** Set `game.resources.materials` to 0 after
`start`. Press Single Tick three times. Choose Courtier Illyana and the audit, and press
Assign. Press
Play and call `_process(2.0)`: `Day 5`, and the alert, ending in `you have 9.`
Clear the message, press Play, and call `_process(2.0)` twice: `Day 7`, no message.
Call it once more:

- `Day 8`, `[!] Imperial Tribute Due: 0 days (30 Materials)`, `Materials: 15`,
  `Biologics: 12`, `Minerals: 24`, and an empty hunger line;
- the message `Game Over`: `The Imperial tribute was not paid. The game is over.
  Press New Game to play again.` (one line, with single spaces);
- `Play`, `Speed: Slow (paused)`; Play/Pause, Slow, Normal, Fast, Single Tick and
  Assign are disabled, and New Game is enabled;
- the audit is at `4/5 (80.0%)`, with `Assigned to: Courtier Illyana`;
- the log is exactly:

```
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 7: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 8: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 8: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

**T33, blocked controls.** Go on from T32. Choose Administrator Vex, who is free, and
Foundry Quota, and clear the message. Then press Play/Pause, Slow, Normal, Fast, Single
Tick, Assign, `%GarrisonButton`, `%DelayButton` and `%HoldButton`, one at a time, with
`_process(10.0)` after each. After each one, these
are all as they were: the day, the resources, the log, all ten status lines, the three favour
buttons, the texts
of the Subordinates and Tasks tabs, the clock controls, `clock.speed`, `clock.running`,
`game.rng.state`, `game.threat`, `game.frozen_days`, `game.informant_days`, both numbers of favours,
`tribute.days_until_due`, `tribute.is_delayed`, `tribute.is_held` and everyone's `injured_days`. No
message is set. (Here the three favour buttons are hidden. T66 does the same with them shown.)

**T34, New Game after game over.** Go on from T33.

- Press New Game and emit `canceled`: still `Day 8`, with the same buttons
  disabled.
- Press New Game and emit `confirmed`: `Day 1`, `Materials: 50`, an empty log,
  `Speed: Slow (paused)`, only Slow disabled, and Assign enabled.
- Press Assign: `Assignment`: `Administrator Vex assigned to Foundry Quota`.
- Press Play and `_process(2.0)`: `Day 2`. Press Single Tick: `Day 3`. Press Fast:
  `Speed: Fast`.

**T40, game over by famine.** Change nothing after `start` and assign nobody. Press Play
and call `_process(2.0)` 15 times.

| Call | Day | Hunger line | Materials | Biologics | Minerals | Message |
|---|---|---|---|---|---|---|
| 12 | `Day 13` | empty | 47 | 1 | 29 | none |
| 13 | `Day 14` | 1 of 3 | 48 | 0 | 29 | none |
| 14 | `Day 15` | 2 of 3 | 49 | 0 | 30 | none |
| 15 | `Day 16` | 3 of 3 | 52 | 0 | 31 | `Game Over`: `The city starved. The game is over. Press New Game to play again.` |

Before call 12 the hunger line is empty and there is no message. The clock still runs after
call 14: `Pause`, `Speed: Slow`. After call 15:

- the tribute line is `[!] Imperial Tribute Due: 2 days (40 Materials)`, the population
  and food lines are those of T36, step 1, and the threat and freeze lines are empty;
- the informants and soldiers lines are empty, the nobles line is `Nobles' Favours: 0 of 2`, the
  garrison button is hidden and the other two are disabled;
- the Tasks tab has four entries, the last `Court the Noble Houses (Intelligence)`, `0/20 (0.0%)` and
  its description;
- the clock controls and the disabled buttons are those listed in T32;
- the log is exactly:

```
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 14: The city went hungry. It needed 4 Biologics and had 2.
Day 14: Heretic cell discovered in the manufacturing district.
Day 15: The city went hungry. It needed 4 Biologics and had 2.
Day 16: The city went hungry. It needed 4 Biologics and had 1.
Day 16: FAMINE: The city has starved.
```

Clear the message and call `show_waiting_message()`: none. The game-over message came
once.

**T41, blocked controls and New Game after a famine.** Go on from T40.

- Do the steps of T33. The result is the same: nothing changes and no message is set.
- Press New Game and emit `canceled`: still `Day 16`, with the same buttons disabled.
- Press New Game and emit `confirmed`: `Day 1`,
  `Imperial Tribute Due: 7 days (30 Materials)`, empty hunger, threat and freeze lines, an empty
  favour part,
  resources 50, 30 and 20, an empty log, the tasks of T17, `Speed: Slow (paused)`, only
  Slow disabled,
  Assign enabled, and no message.
- Press Assign: `Assignment`: `Administrator Vex assigned to Foundry Quota`. Press Play
  and `_process(2.0)`: `Day 2`.

**T42, a full meal clears the hunger line.** Press Single Tick 13 times: `Day 14`, 1 of 3.
Choose Administrator Vex and Hydroponics Harvest, press Assign and clear the message. Press
Single Tick twice:

| Day | Hunger line | Hydroponics Harvest | Materials | Biologics | Minerals | Message |
|---|---|---|---|---|---|---|
| `Day 15` | 2 of 3 | `10/15 (66.7%)` | 50 | 0 | 29 | none |
| `Day 16` | empty | `0/15 (0.0%)` | 53 | 10 | 30 | none |

The last four lines of the log are:

```
Day 15: Administrator Vex made 10 progress on Hydroponics Harvest
Day 15: The city went hungry. It needed 4 Biologics and had 1.
Day 16: Administrator Vex made 10 progress on Hydroponics Harvest
Day 16: Task 'Hydroponics Harvest' completed! +12 Biologics.
```

**T44, famine on a day that has something else.** For each row, start a new screen, set
`population.hungry_days` to 2, Biologics and Materials to 0, and `days_until_due` as
given. Press Single Tick once: `Day 2`.

| `days_until_due` before | Tribute line after | Message |
|---|---|---|
| 4 | `[!] Imperial Tribute Due: 3 days (30 Materials)` | the famine message of T40 |
| 1 | `[!] Imperial Tribute Due: 0 days (30 Materials)` | the famine message of T40 |

In the first row `is_low_materials_alert(game.resources)` is `true`, but clearing the
message and calling `show_waiting_message()` shows no alert. In the second there is no
tribute line in the log.

**T35, waiting messages.** Set a dialog's `visible` directly to stand for an open
window. Each row starts with a new screen, 20 Materials and three presses of Single
Tick, except the last two.

| Steps | Message |
|---|---|
| Set the question `visible`, press Single Tick | none; `Day 5` |
| then hide it, call `show_waiting_message()` | the alert of T30 |
| then clear it, call `show_waiting_message()` | none |
| Press Assign with nothing chosen, set the message dialog `visible`, press Single Tick | still `Assignment`: `Please select both a subordinate and a task`; `Day 5` |
| then hide it, call `show_waiting_message()` | the alert of T30 |
| Set the question `visible`, press Single Tick, hide it, emit `confirmed`, call `show_waiting_message()` | none; `Day 1` |
| New screen, 0 Biologics, two presses of Single Tick. Set the question `visible`, press Single Tick | none; `Day 4` |
| then hide it, call `show_waiting_message()` | the famine message of T40 |

Rows that begin with "then" go on from the row above.

**Threats on the main screen** (M1, M2, M7 to M10, M13, M16)

These use a day seed. "Response" is the entry of the response task on the Tasks tab, found by its name, because
`Informant Network` comes after it. No tick sets a message
in T49 to T52, and the clock controls do not change at a tick.

**T49, a threat forms: panel, list and log on the same tick.** For each row, start a new
screen, set the day seed, press Play and call `_process(2.0)` once: `Day 2`.

| Day seed | Threat line | Response: name and progress | Resources |
|---|---|---|---|
| 63 | `[!] Threat: small underhive gang raid, strikes in 3 days` | `Stop the Gang Raid (Security)`, `0/12 (0.0%)` | 52, 27, 20 |
| 24 | `[!] Threat: large underhive gang raid, strikes in 4 days` | `Stop the Gang Raid (Security)`, `0/24 (0.0%)` | 51, 28, 21 |
| 85 | `[!] Threat: small outland bandit raid, strikes in 3 days` | `Stop the Bandit Raid (Security)`, `0/12 (0.0%)` | 51, 27, 21 |
| 2 | `[!] Threat: large outland bandit raid, strikes in 4 days` | `Stop the Bandit Raid (Security)`, `0/24 (0.0%)` | 52, 28, 20 |
| 18 | `[!] Threat: small riot, strikes in 3 days` | `Put Down the Riot (Security)`, `0/12 (0.0%)` | 51, 27, 21 |
| 480 | `[!] Threat: large riot, strikes in 4 days` | `Put Down the Riot (Security)`, `0/24 (0.0%)` | 51, 27, 20 |

- The Tasks tab has five entries: the three of T17, then the response task, whose third and
  last line is its description, then `Informant Network (Intelligence)`, `0/10 (0.0%)` and its
  description. The task box has five choices, and nothing is chosen.
- The log is exactly two lines, for example, with day seed 63:

  ```
  Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
  Day 2: NEW TASK: Informant Network is now available.
  ```

- The informants line is `Informants: not active`. The other two are empty and no favour button is
  shown.
- The freeze line is empty, the clock still runs (`Pause`, `Speed: Slow`), and there is no
  message.

**T50, moving busy subordinates, two workers, and a threat averted.** Day seed 118. Press
Single Tick: `Day 2`, and
`[!] Threat: small outland bandit raid, strikes in 3 days`. Assign Strategos Korrath, then
Administrator Vex, to Foundry Quota. Then:

| Step | Threat line | Foundry Quota: progress, `Assigned to:` | Response: progress, `Assigned to:` |
|---|---|---|---|
| Single Tick, `Day 3` | `... strikes in 2 days` | `7/15 (46.7%)`, `Strategos Korrath, Administrator Vex` | `0/12 (0.0%)`, no such line |
| Assign Strategos Korrath to Stop the Bandit Raid | the same | `7/15 (46.7%)`, `Administrator Vex` | `0/12 (0.0%)`, `Strategos Korrath` |
| Single Tick, `Day 4` | `... strikes in 1 day` | `12/15 (80.0%)`, `Administrator Vex` | `4/12 (33.3%)`, `Strategos Korrath` |
| Assign Administrator Vex to Stop the Bandit Raid | the same | `12/15 (80.0%)`, no such line | `4/12 (33.3%)`, `Strategos Korrath, Administrator Vex` |
| Single Tick, `Day 5` | empty | `12/15 (80.0%)`, no such line | not in the list |

`...` stands for `[!] Threat: small outland bandit raid,`; the test compares the whole line.

- The two messages are the ordinary ones: `Assignment`:
  `Strategos Korrath assigned to Stop the Bandit Raid`, and the same with
  `Administrator Vex`.
- The first lines of the Subordinates tab, before any tick:

| After the assignment of | Vex | Korrath | Illyana |
|---|---|---|---|
| Korrath | `Administrator Vex (Working on: Foundry Quota)` | `Strategos Korrath (Working on: Stop the Bandit Raid)` | `Courtier Illyana` |
| Vex | `Administrator Vex (Working on: Stop the Bandit Raid)` | the same | the same |

- After `Day 5` the resources are 59, 20 and 22, the Subordinates tab is that of T15, and the
  Tasks tab has five entries, the last two `Informant Network` and `Court the Garrison`, both at
  0.0%. The task box has five choices, `selected` is -1 and its
  `text` is `Stop the Bandit Raid`. The subordinate box shows `Administrator Vex`.
- The log is exactly:

```
Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Strategos Korrath made 2 progress on Foundry Quota
Day 3: Administrator Vex made 5 progress on Foundry Quota
Day 4: Administrator Vex made 5 progress on Foundry Quota
Day 4: Strategos Korrath made 4 progress on Stop the Bandit Raid
Day 5: Strategos Korrath made 6 progress on Stop the Bandit Raid
Day 5: Administrator Vex made 3 progress on Stop the Bandit Raid
Day 5: Task 'Stop the Bandit Raid' completed!
Day 5: The small outland bandit raid was averted.
Day 5: NEW TASK: Court the Garrison is now available.
```

- Press Assign, touching neither box: `Assignment Failed`:
  `Could not assign subordinate to task`. Choose Foundry Quota and press it again:
  `Assignment`: `Administrator Vex assigned to Foundry Quota`.

**T51, raids that strike.** For each row, start a new screen, set the day seed, press Play and
call `_process(2.0)` once. Assign Administrator Vex to the response task and clear the
message. Call `_process(2.0)` until the raid has struck.

*Day seed 63, a small gang raid:*

| Day | Threat line | Response progress | Materials | Biologics | Minerals |
|---|---|---|---|---|---|
| `Day 3` | `[!] Threat: small underhive gang raid, strikes in 2 days` | `2/12 (16.7%)` | 55 | 24 | 25 |
| `Day 4` | `[!] Threat: small underhive gang raid, strikes in 1 day` | `5/12 (41.7%)` | 57 | 21 | 26 |
| `Day 5` | empty | not in the list | 58 | 3 | 28 |

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Administrator Vex made 2 progress on Stop the Gang Raid
Day 3: Asteroid mining yields extra minerals!
Day 4: Administrator Vex made 3 progress on Stop the Gang Raid
Day 5: Administrator Vex made 2 progress on Stop the Gang Raid
Day 5: The small underhive gang raid struck and took 15 Biologics.
Day 5: NEW TASK: Court the Garrison is now available.
```

*Day seed 2, a large bandit raid:*

| Day | Threat line | Response progress | Materials | Biologics | Minerals |
|---|---|---|---|---|---|
| `Day 3` | `[!] Threat: large outland bandit raid, strikes in 3 days` | `2/24 (8.3%)` | 54 | 26 | 22 |
| `Day 4` | `[!] Threat: large outland bandit raid, strikes in 2 days` | `3/24 (12.5%)` | 57 | 23 | 22 |
| `Day 5` | `[!] Threat: large outland bandit raid, strikes in 1 day` | `6/24 (25.0%)` | 58 | 21 | 24 |
| `Day 6` | empty | not in the list | 30 | 18 | 24 |

```
Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Administrator Vex made 2 progress on Stop the Bandit Raid
Day 4: Administrator Vex made 1 progress on Stop the Bandit Raid
Day 5: Administrator Vex made 3 progress on Stop the Bandit Raid
Day 6: Administrator Vex made 3 progress on Stop the Bandit Raid
Day 6: The large outland bandit raid struck and took 30 Materials.
Day 6: NEW TASK: Court the Garrison is now available.
```

In both, after the strike: the clock still runs, there is no message, the Subordinates tab is that
of T15, and the Tasks tab has five entries: those of T17, `Informant Network` at `0/10 (0.0%)` and
`Court the Garrison` at `0/15 (0.0%)`. The task box has five choices, with nothing
selected, and still shows the name of the response task. Pressing Assign gives the ordinary
refusal.

**T52, a riot: injury, freeze, refusals, and putting it down.** Day seed 1816443. Set
Biologics to 1000 after `start`. Press Single Tick three times: `Day 4`. Assign Courtier
Illyana, then Administrator Vex, to Foundry Quota. After each further Single Tick:

| Day | Threat line: `[!] Threat: small riot, ...` | Freeze line | Foundry Quota: progress, `Assigned to:` | First line of Illyana | Materials | Biologics | Minerals |
|---|---|---|---|---|---|---|---|
| `Day 5` | `has lasted 1 day` | empty | `5/15 (33.3%)`, `Administrator Vex` | `Courtier Illyana (Injured: 3 days)` | 60 | 989 | 24 |
| `Day 6` | `has lasted 2 days` | shown | `13/15 (86.7%)`, `Administrator Vex` | `Courtier Illyana (Injured: 2 days)` | 61 | 986 | 26 |
| `Day 7` | `has lasted 3 days` | empty | `13/15 (86.7%)`, `Administrator Vex` | `Courtier Illyana (Injured: 1 day)` | 63 | 973 | 28 |
| `Day 8` | `has lasted 4 days` | empty | `0/15 (0.0%)`, no such line | `Courtier Illyana` | 46 | 958 | 28 |

"Shown" is `[!] Work Frozen: paying tasks will not advance on the next day`. After Days 2, 3
and 4 the threat line ends in `strikes in 3 days`, `2 days` and `1 day`. The response task
is at `0/12 (0.0%)` throughout. On every day the subordinate box has three choices, with
Courtier Illyana among them.

These presses of Assign are made after the tick of the day given. None of the refusals
changes anything on screen but the message.

| Day | Chosen | Message |
|---|---|---|
| 5 | Courtier Illyana and Foundry Quota | `Assignment Failed`: `Courtier Illyana is injured and cannot be assigned for 3 days` |
| 5 | Courtier Illyana and the audit | the same |
| 5 | Courtier Illyana and Put Down the Riot | the same |
| 5 | Administrator Vex, who is busy, and the audit | `Assignment Failed`: `Could not assign subordinate to task` |
| 6 | Courtier Illyana and Foundry Quota | `Assignment Failed`: `Courtier Illyana is injured and cannot be assigned for 2 days` |
| 7 | Courtier Illyana and Foundry Quota | `Assignment Failed`: `Courtier Illyana is injured and cannot be assigned for 1 day` |
| 8 | Courtier Illyana and Foundry Quota | `Assignment`: `Courtier Illyana assigned to Foundry Quota` |
| 8 | Strategos Korrath and Put Down the Riot | `Assignment`: `Strategos Korrath assigned to Put Down the Riot` |
| 8 | Administrator Vex and Put Down the Riot | `Assignment`: `Administrator Vex assigned to Put Down the Riot` |

Press Single Tick twice more:

| Day | Threat line | Freeze line | Foundry Quota | Response | Materials | Biologics | Minerals |
|---|---|---|---|---|---|---|---|
| `Day 9` | `[!] Threat: small riot, has lasted 5 days` | shown | `9/15 (60.0%)`, `Assigned to: Courtier Illyana` | `9/12 (75.0%)`, `Assigned to: Strategos Korrath, Administrator Vex` | 48 | 956 | 29 |
| `Day 10` | empty | empty | the same | not in the list | 50 | 954 | 31 |

After `Day 10` the last three entries of the Tasks tab are `Informant Network`,
`Court the Noble Houses` and `Court the Garrison`, in that order, all at 0.0%. The task box has six
choices, nothing selected, and shows `Put Down the Riot`.

The log is then exactly:

```
Day 2: THREAT: A small riot is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 5: Courtier Illyana made 3 progress on Foundry Quota
Day 5: Administrator Vex made 2 progress on Foundry Quota
Day 5: The small riot has broken out.
Day 5: The riot injured Courtier Illyana, who cannot be assigned for 3 days.
Day 6: Administrator Vex made 8 progress on Foundry Quota
Day 6: The riot froze work. Paying tasks will not advance tomorrow.
Day 7: The riot destroyed 10 Biologics.
Day 8: Administrator Vex made 6 progress on Foundry Quota
Day 8: Task 'Foundry Quota' completed! +12 Materials.
Day 8: The riot destroyed 12 Biologics.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 9: Courtier Illyana made 9 progress on Foundry Quota
Day 9: Strategos Korrath made 8 progress on Put Down the Riot
Day 9: Administrator Vex made 1 progress on Put Down the Riot
Day 9: The riot froze work. Paying tasks will not advance tomorrow.
Day 10: Strategos Korrath made 7 progress on Put Down the Riot
Day 10: Task 'Put Down the Riot' completed!
Day 10: The small riot was put down after 5 days.
Day 10: NEW TASK: Court the Garrison is now available.
```

**T53, game over with a riot, a freeze and an injury, then New Game.** Do T52 up to `Day 5`,
without its extra presses of Assign. Set Materials to 0 and `tribute.days_until_due` to 1.
Assign Strategos Korrath to Put Down the Riot, clear the message and press Single Tick:

- `Day 6`, `[!] Imperial Tribute Due: 0 days (30 Materials)`, and the message for a missed
  tribute of T32, once;
- `[!] Threat: small riot, has lasted 2 days`, and the freeze line is shown;
- the response task is at `5/12 (41.7%)` with `Assigned to: Strategos Korrath`, Foundry Quota
  at `13/15 (86.7%)` with `Assigned to: Administrator Vex`, and Illyana's first line is
  `Courtier Illyana (Injured: 2 days)`;
- resources 3, 987 and 24, and the buttons of T32;
- the informants line is `Informants: not active`, the other two are empty, and no favour button is
  shown;
- the last three lines of the log are:

```
Day 6: Strategos Korrath made 5 progress on Put Down the Riot
Day 6: The riot froze work. Paying tasks will not advance tomorrow.
Day 6: WARNING: Failed to pay Imperial tribute! Consequences incoming...
```

Then do the steps of T33: nothing changes. For this test, leave the boxes as they are, with
Strategos Korrath and Put Down the Riot chosen. Press New Game and emit `confirmed`:

- `Day 1`, empty hunger, threat and freeze lines, an empty favour part, resources 50, 30 and 20, an
  empty log and no message;
- the Tasks tab is that of T17, the first lines of the Subordinates tab are the three names
  alone, and `threat` is `null`;
- the task box has three choices, `selected` is -1, and its `text` is `Put Down the Riot`.
  Pressing Assign gives the ordinary refusal. With Foundry Quota chosen instead it gives
  `Assignment`: `Strategos Korrath assigned to Foundry Quota`.

**T54, a famine with a threat open.** Day seed 63. Press Single Tick: `Day 2`. Assign Strategos
Korrath to Stop the Gang Raid and clear the message. Set `population.hungry_days` to 2 and
Biologics to 0, and press Single Tick: `Day 3`, 3 of 3, and the famine message of T40.

- The threat line is still `[!] Threat: small underhive gang raid, strikes in 3 days`. The
  response task is at `11/12 (91.7%)` with `Assigned to: Strategos Korrath`.
- Resources are 53, 0 and 22. The log is exactly:

```
Day 2: THREAT: A small underhive gang raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Strategos Korrath made 11 progress on Stop the Gang Raid
Day 3: The city went hungry. It needed 4 Biologics and had 1.
Day 3: FAMINE: The city has starved.
```

**Informants and favours on the main screen** (M1, M2, M8 to M11, M13, M14, M16, M17)

The three button columns are for `%GarrisonButton`, `%DelayButton` and `%HoldButton`.

**T60, from the first arrival to the first favours.** Day seed 440. After `start`, set Materials to
100 and Biologics to 1000, and choose Foundry Quota in the task box. Press Single Tick nine times.
After Days 2, 5 and 8 assign all three to the task that has just arrived, in the order Administrator
Vex, Strategos Korrath, Courtier Illyana: `Informant Network`, `Court the Garrison` and
`Court the Noble Houses`. Clear the message after each.

| Day | Threat line | Informants line | Soldiers line | Nobles line | Buttons | Resources |
|---|---|---|---|---|---|---|
| 1 | empty | empty | empty | empty | hidden, hidden, hidden | 100, 1000, 20 |
| 2 | bandit raid, `3 days` | `Informants: not active` | empty | empty | hidden, hidden, hidden | 103, 997, 22 |
| 3 | bandit raid, `2 days` | `Informants: active for 15 days` | empty | empty | hidden, hidden, hidden | 104, 994, 22 |
| 4 | bandit raid, `1 day` | `Informants: active for 14 days` | empty | empty | hidden, hidden, hidden | 105, 991, 22 |
| 5 | empty | `Informants: active for 13 days` | `Soldiers' Favours: 0 of 2` | empty | disabled, hidden, hidden | 91, 989, 24 |
| 6 | empty | `Informants: active for 12 days` | `Soldiers' Favours: 0 of 2` | empty | disabled, hidden, hidden | 93, 987, 26 |
| 7 | empty | `Informants: active for 11 days` | `Soldiers' Favours: 1 of 2` | empty | disabled, hidden, hidden | 94, 985, 26 |
| 8 | empty | `Informants: active for 10 days` | `Soldiers' Favours: 1 of 2` | `Nobles' Favours: 0 of 2` | disabled, disabled, disabled | 66, 983, 26 |
| 9 | empty | `Informants: active for 9 days` | `Soldiers' Favours: 1 of 2` | `Nobles' Favours: 0 of 2` | disabled, disabled, disabled | 68, 980, 27 |
| 10 | riot, `6 days` | `Informants: active for 8 days` | `Soldiers' Favours: 1 of 2` | `Nobles' Favours: 1 of 2` | enabled, enabled, enabled | 69, 977, 31 |

"Bandit raid" stands for `[!] Threat: small outland bandit raid, strikes in ...` and "riot" for
`[!] Threat: small riot, strikes in ...`; the test compares whole lines. The row for Day 1 is what
the setup leaves, with the three resources read from the game, because setting them does not refresh.

- No tick sets a message, and the clock controls are those of T12, first row, throughout. Do Day 2
  again on a new screen with Play and `_process(2.0)`: the clock still runs, and there is no message.
- **The boxes.** After Day 2, before the first assignment, the task box has five choices and still
  shows `Foundry Quota`, with `selected` 0. After Day 5, before the next, it shows
  `Informant Network`, with `selected` 3; before the raid struck that was 4. After Day 8 it has six
  choices and shows `Court the Garrison`. After Day 10 it has seven and shows
  `Court the Noble Houses`.
- **The entries after those of T17:**

| Day | Entries, in order |
|---|---|
| 2, 3 and 4 | `Stop the Bandit Raid` 0/12, `Informant Network` 0/10 |
| 5 | `Informant Network` 0/10, `Court the Garrison` 0/15 |
| 6 | `Informant Network` 0/10, `Court the Garrison` `12/15 (80.0%)` with `Assigned to: Administrator Vex, Strategos Korrath, Courtier Illyana` |
| 7 | as on Day 5 |
| 8 | the same two, `Court the Noble Houses` 0/20 |
| 9 | the same, with `Court the Noble Houses` at `12/20 (60.0%)` and all three on it, in the same order |
| 10 | `Informant Network` 0/10, `Court the Garrison` 0/15, `Court the Noble Houses` `0/30 (0.0%)`, `Put Down the Riot` 0/12 |

- After Days 3, 7 and 10 the Subordinates tab is that of T15: everyone is free.
- The log is exactly:

```
Day 2: THREAT: A small outland bandit raid is forming. It strikes in 3 days.
Day 2: NEW TASK: Informant Network is now available.
Day 3: Administrator Vex made 2 progress on Informant Network
Day 3: Strategos Korrath made 4 progress on Informant Network
Day 3: Courtier Illyana made 5 progress on Informant Network
Day 3: Task 'Informant Network' completed! Informants are active for 15 days.
Day 5: The small outland bandit raid struck and took 15 Materials.
Day 5: NEW TASK: Court the Garrison is now available.
Day 6: Administrator Vex made 3 progress on Court the Garrison
Day 6: Strategos Korrath made 6 progress on Court the Garrison
Day 6: Courtier Illyana made 3 progress on Court the Garrison
Day 7: Administrator Vex made 3 progress on Court the Garrison
Day 7: Task 'Court the Garrison' completed! +1 soldiers' favour.
Day 8: Imperial tribute of 30 Materials paid.
Day 8: NEW TASK: Court the Noble Houses is now available.
Day 9: Administrator Vex made 4 progress on Court the Noble Houses
Day 9: Strategos Korrath made 4 progress on Court the Noble Houses
Day 9: Courtier Illyana made 4 progress on Court the Noble Houses
Day 9: Merchant convoy arrives with trade opportunities.
Day 10: Administrator Vex made 5 progress on Court the Noble Houses
Day 10: Strategos Korrath made 1 progress on Court the Noble Houses
Day 10: Courtier Illyana made 3 progress on Court the Noble Houses
Day 10: Task 'Court the Noble Houses' completed! +1 nobles' favour.
Day 10: THREAT: A small riot is forming. It strikes in 6 days.
Day 10: Asteroid mining yields extra minerals!
```

"The Day 10 game" in the tests below is this one, with the message cleared. Its log is "the log of
T60".

**T61, a garrison call that ends the threat, with its task chosen in the box.** The Day 10 game.
Choose Strategos Korrath and Put Down the Riot and press Assign:
`Assignment`: `Strategos Korrath assigned to Put Down the Riot`. The task box is 7 choices, `selected`
6. Clear the message, note `rng.state`, and press `%GarrisonButton`. With no tick:

- still `Day 10`; the threat line is empty, and `game.threat` is `null`;
- `Soldiers' Favours: 0 of 2`, the garrison button is disabled, the other two are enabled, and the
  informants and nobles lines are those of Day 10;
- the Tasks tab has six entries, without `Put Down the Riot`. The task box has six choices,
  `selected` is -1 and `text` is `Put Down the Riot`;
- the first lines of the Subordinates tab are the three names alone: Korrath is free;
- the resources are 69, 977 and 31, and `rng.state` has not moved;
- no message, and the clock controls are the same;
- the log is that of T60 and then:

```
Day 10: A soldiers' favour was called in. The garrison made 12 progress on Put Down the Riot.
Day 10: Task 'Put Down the Riot' completed!
Day 10: The small riot was averted.
```

Press Assign, touching neither box: the ordinary refusal. Clear it and press `%GarrisonButton` again:
nothing changes, no line is added and no message is set. Press Single Tick: `Day 11`, resources 70,
974 and 32, an empty threat line, `Informants: active for 7 days`, and no new line in the log.

**T62, two calls on one large threat.** Day seed 2. Add `garrison`, set `soldiers_favours` to 2 and
press Single Tick: `Day 2`, `[!] Threat: large outland bandit raid, strikes in 4 days`,
`Informants: not active`, `Soldiers' Favours: 2 of 2`, the garrison button enabled, the other two
hidden. Assign Strategos Korrath to Stop the Bandit Raid and clear the message. Press
`%GarrisonButton` twice.

| After | Soldiers line | Garrison button | Threat line | Stop the Bandit Raid | Task box |
|---|---|---|---|---|---|
| the first press | `Soldiers' Favours: 1 of 2` | enabled | the same | `12/24 (50.0%)`, `Assigned to: Strategos Korrath` | 6, 4, `Stop the Bandit Raid` |
| the second press | `Soldiers' Favours: 0 of 2` | disabled | empty | not in the list | 5, -1, `Stop the Bandit Raid` |

Both leave `Day 2`, the resources 52, 28 and 20, and no message. After the first Korrath's first line
is `Strategos Korrath (Working on: Stop the Bandit Raid)`, after the second `Strategos Korrath`. The log
is exactly:

```
Day 2: THREAT: A large outland bandit raid is forming. It strikes in 4 days.
Day 2: NEW TASK: Informant Network is now available.
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 2: A soldiers' favour was called in. The garrison made 12 progress on Stop the Bandit Raid.
Day 2: Task 'Stop the Bandit Raid' completed!
Day 2: The large outland bandit raid was averted.
```

**T63, a hold and a delay, while the clock runs.** The Day 10 game. Set `nobles_favours` to 2, press
Play and call `_process(1.5)`. Then, in order:

| Step | Day | Tribute line | Nobles line | Delay button | Hold button |
|---|---|---|---|---|---|
| Press `%HoldButton` | `Day 10` | `Imperial Tribute Due: 8 days (40 Materials)` | `Nobles' Favours: 1 of 2 (hold waiting)` | enabled | disabled |
| Press `%HoldButton` again | the same | the same | the same | the same | the same |
| Press `%DelayButton` | `Day 10` | `Imperial Tribute Due: 13 days (40 Materials)` | `Nobles' Favours: 0 of 2 (hold waiting)` | disabled | disabled |
| Press `%DelayButton` again | the same | the same | the same | the same | the same |
| `_process(0.25)` | the same | the same | the same | the same | the same |
| `_process(0.25)` (the wait was not restarted) | `Day 11` | `Imperial Tribute Due: 12 days (40 Materials)` | `Nobles' Favours: 0 of 2 (hold waiting)` | disabled | disabled |
| Press Pause. Set `nobles_favours` and `days_until_due` to 1. Single Tick | `Day 12` | `Imperial Tribute Due: 10 days (40 Materials)` | `Nobles' Favours: 1 of 2` | enabled | enabled |
| Set `days_until_due` to 1 and Materials to 100. Single Tick | `Day 13` | `Imperial Tribute Due: 10 days (50 Materials)` | `Nobles' Favours: 1 of 2` | enabled | enabled |

- After each of the first four steps the clock controls are `Pause`, `Speed: Slow`, with Slow
  disabled, the resources are 69, 977 and 31, the soldiers line and the garrison button are those of
  Day 10, `rng.state` has not moved, and there is no message.
- The task box shows `Court the Noble Houses` throughout, and its entry still says `0/30 (0.0%)`.
- After Day 12 the Materials are 32, and after Day 13 they are 62.
- The log is that of T60 and then:

```
Day 10: A nobles' favour was called in. The next tribute paid will not make the amount grow.
Day 10: A nobles' favour was called in. The tribute is due 5 days later.
Day 12: Imperial tribute of 40 Materials paid.
Day 13: Imperial tribute of 40 Materials paid.
```

**T64, a full bank.** The Day 10 game, with `soldiers_favours` set to 2. In order, choosing both and
pressing Assign each time:

| Chosen | Message |
|---|---|
| Administrator Vex and Court the Garrison | `Assignment Failed`: `Court the Garrison cannot be assigned while the bank of soldiers' favours is full` |
| Administrator Vex and Court the Noble Houses | `Assignment`: `Administrator Vex assigned to Court the Noble Houses` |
| Administrator Vex, now busy, and Court the Garrison | the message of the first row |
| Strategos Korrath, with `injured_days` set to 2, and Court the Garrison | `Assignment Failed`: `Strategos Korrath is injured and cannot be assigned for 2 days` |

The refusals change nothing on screen but the message. Then press `%GarrisonButton`:
`Soldiers' Favours: 1 of 2`, and the riot is averted as in T61. Courtier Illyana and Court the
Garrison: `Assignment`: `Courtier Illyana assigned to Court the Garrison`.

Again with the Day 10 game, and `nobles_favours` set to 2. Administrator Vex and Court the Noble Houses:
`Assignment Failed`: `Court the Noble Houses cannot be assigned while the bank of nobles' favours is
full` (one line). Administrator Vex and Court the Garrison: the ordinary success message. Press
`%DelayButton`: `Nobles' Favours: 1 of 2`, with the delay button disabled and the hold button
enabled. Courtier Illyana and Court the Noble Houses:
`Assignment`: `Courtier Illyana assigned to Court the Noble Houses`.

**T65, the alert after a delay.** For each row, start a new screen with 20 Materials and 1000 Biologics,
as in T31. Press Single Tick until the day given, clearing the alert of Day 5 and any other message.
Set `nobles_favours` to 1 and press `%DelayButton`. If a number of Materials is given, set it then.
Go on with Single Tick, clearing each message, to Day 23.

| Delay on | Alert on Day 15, before the delay | Tribute line after the press | Materials set | Message on Day 20 | Day 23 |
|---|---|---|---|---|---|
| Day 14, 4 days left | not reached | `Imperial Tribute Due: 9 days (40 Materials)` | | the alert, `you have 33.` | the missed tribute |
| Day 15, 3 days left | yes, `you have 19.` | `Imperial Tribute Due: 8 days (40 Materials)` | | the alert, `you have 33.` | the missed tribute |
| Day 17, 1 day left | yes, `you have 19.` | `Imperial Tribute Due: 6 days (40 Materials)` | | the alert, `you have 33.` | the missed tribute |
| Day 15, 3 days left | yes, `you have 19.` | `Imperial Tribute Due: 8 days (40 Materials)` | 100 | none: `Materials: 114` | paid |
| Day 17, 1 day left | yes, `you have 19.` | `Imperial Tribute Due: 6 days (40 Materials)` | 100 | none: `Materials: 108` | paid |

- "The alert" is `Low Materials`:
  `The Imperial tribute is due in 3 days. It needs 40 Materials, and you have 33.`
- The press itself sets no message, also on Day 15, and leaves the Materials as they are: 18, 19 and
  25 on Days 14, 15 and 17.
- On Day 20 the tribute line is `[!] Imperial Tribute Due: 3 days (40 Materials)`. No other tick after
  the press sets a message, except the last in the first three rows. In the first row that includes
  Day 15.
- "The missed tribute" is the message of T32, with
  `[!] Imperial Tribute Due: 0 days (40 Materials)` and `Materials: 38`. "Paid" is no message and
  `Imperial Tribute Due: 10 days (50 Materials)`, with `Materials: 79` in the fourth row and `73` in the
  fifth.
- Do the second row once more with the clock: press Play after the delay and call `_process(2.0)` five
  times. After the fifth it is `Day 20`, the alert is set, and the clock is paused: `Play`,
  `Speed: Slow (paused)`.

**T66, game over with favours banked, then New Game.** The Day 10 game, with both numbers of favours
set to 2. Make the changes and press Single Tick: `Day 11`.

| Changes | Tribute line | Hunger line | Threat line | Resources | Message |
|---|---|---|---|---|---|
| Materials 0, `days_until_due` 1 | `[!] Imperial Tribute Due: 0 days (40 Materials)` | empty | `[!] Threat: small riot, strikes in 5 days` | 1, 974, 32 | the missed tribute of T32 |
| Biologics 0, `population.hungry_days` 2 | `Imperial Tribute Due: 7 days (40 Materials)` | 3 of 3 | `[!] Threat: small riot, strikes in 6 days` | 70, 0, 32 | the famine of T40 |

In both:

- `Informants: active for 7 days`, `Soldiers' Favours: 2 of 2` and `Nobles' Favours: 2 of 2`. All
  three favour buttons are shown and disabled, and the other buttons are those of T32;
- after the log of T60 there is one more line in the first,
  `Day 11: WARNING: Failed to pay Imperial tribute! Consequences incoming...`, and two in the second:

  ```
  Day 11: The city went hungry. It needed 4 Biologics and had 1.
  Day 11: FAMINE: The city has starved.
  ```

- then do the steps of T33, leaving the boxes as they are: nothing changes and no message is set;
- press New Game and emit `confirmed`: `Day 1`, `Imperial Tribute Due: 7 days (30 Materials)`, empty
  hunger, threat and freeze lines, an empty favour part, resources 50, 30 and 20, an empty log, the
  Tasks tab of T17 and no message. The task box has three choices, `selected` is -1 and `text` is
  `Court the Noble Houses`. Pressing Assign gives the ordinary refusal.

**By reading the code** (M1). No file in `scripts/ui/`, nor `scripts/main.gd`,
sets a field of a simulation object or calls one of its methods that changes
state, other than the six calls in M1. None of them compares the days left or
the Materials held to decide on the alert or the end of the game, or compares the
hungry days with the limit: the main screen asks the first three questions in M1, the Tasks
tab asks `is_game_over()`, the status panel asks `has_task` and the three `can_call_in_` methods, and
the clock controls use only their argument. `soldiers_favours` and `nobles_favours` are read only in
the status panel, for the text of a line, and in `scripts/main.gd` after an assignment has returned
`false`, for the text of the message. The text and state of a favour button come from nothing else. `injured_days` is
read only in the Subordinates tab, for the text of an entry, and in `scripts/main.gd` after
the call in M1 has returned `false`, for the text of the message. Nothing opens a window or
stops the clock because of a threat, an arrival or a favour. The food
needed and the two limits are not written out as numbers. Nothing in `scripts/sim/` names a file or class
from the interface.

### Checks that need a running scene tree

The headless runner lays nothing out and opens no window, so it can check which
lines the log holds (T23) and which message waits (T35), but not scrolling or real
windows. The builder runs the steps below with throwaway code that is not
committed, and reports the results.

How: write a script that extends `SceneTree` and run it with
`godot --headless -s <file>`. It works without a display. The headless window is
64 by 64, so make it larger: await one `process_frame`, set `root.size` to
`Vector2i(1152, 648)`, and only then add the scene. Set before the first frame,
the size is lost and the log gets a height of 0. Check that
`%LogText.size.y` is above 0 while its tab is open. Await a few `process_frame`
signals after every step.

**Scrolling (M10).** Add `scenes/main.tscn` to `root`. To add entries, append to
`game.events_log` and refresh the Events Log tab. `bar` is
`%LogText.get_v_scroll_bar()`. "At the end" means
`bar.value >= bar.max_value - bar.page`. "Not moved" means that `bar.value` is
exactly the same.

| Check | Steps | Expected |
|---|---|---|
| S1, first opening | With Resources open, add 200 entries. Open Events Log. | At the end |
| S2, following | Add 1 entry. Refresh again with nothing new. | At the end after both |
| S3, scrolled up | Set `bar.value` to 0 and add 9 entries. Set it to 500 and add 2. | Not moved: 0, then 500. `bar.max_value` grows. |
| S4, hidden while scrolled up | At 500, open Resources, add 18 entries, open Events Log. | Not moved: 500 |
| S5, following again | Set `bar.value` to `bar.max_value`, then add 1 entry. | At the end |
| S6, hidden at the end | Open Resources, add 29 entries, open Events Log. | At the end |
| S7, mouse wheel | Push 3 wheel-up events over the log and add 2 entries. Push 30 wheel-down events and add 2. | Not moved after the first two; at the end after the last two |
| S8, New Game while scrolled up | Set `bar.value` to 100, confirm New Game, add 3 entries, then 97 more. Do it again with Resources open from just after the scrolling until all the entries are added. | With 3 entries all are visible. With 100, at the end, both times. |
| S9, long entries | Add an entry of 200 words while scrolled up, and another while at the end. | Not moved; at the end |

**The lines that come and go (M2).** Add `scenes/main.tscn` to `root` and call `start` with seed 2.

| Check | Steps | Expected |
|---|---|---|
| H1 | Set Biologics to 0. Open Events Log, add 200 entries as above, and set `bar.value` to 500. Press Single Tick twice, set Biologics to 50 and press it again. | The hunger line is empty, 1 of 3, 2 of 3, empty. A small bandit raid and `Informants: not active` also show from the first tick on. `%Tabs.global_position`, `%Tabs.size` and `bar.value` are the same all four times. |
| H2 | Set day seed 1816443 and Biologics to 1000. Open Events Log, add 200 entries, and set `bar.value` to 500. Press Single Tick nine times. | The threat line is empty, then for a small riot `strikes in 3 days`, `2 days`, `1 day`, `has lasted 1 day`, and so on to `6 days`. The freeze line is shown after the fourth, seventh and eighth ticks only. The informants line is there from the first tick on, and the nobles line with its two buttons from the seventh. The position and size of `%Tabs` and of `%ClockPanel`, and `bar.value`, are the same all ten times. No window opens. |
| H3 | Note the position and size of `%Tabs` and `%ClockPanel` in a new game. Add `informants`, `garrison` and `nobles`. Set `informant_days` to 15, both numbers of favours to 2, `tribute.is_held` to `true`, `hungry_days` to 2, `frozen_days` to 1, and `game.threat` to a large gang raid with `days_left` 7. Add a response task of 24 with progress 0. Refresh everything by pressing Assign for a pair that is accepted. | All ten lines and three buttons show. `%Tabs` and `%ClockPanel` have not moved or changed size, and `%Tabs` ends at or above 632, inside the window. No button overlaps a label, another button or `%ClockPanel`. |
| H4 | Go on from H3 with the assignment message closed and `tribute.is_held` set back to `false`, refreshed. Push real mouse clicks to `root`: two on the middle of `%HoldButton`, two on `%DelayButton`, two on `%GarrisonButton`. | After the first two, `nobles_favours` is 1, `is_held` is `true` and `is_delayed` is `false`. After the next two it is 0 and `is_delayed` is `true`. After the last two `soldiers_favours` is 0 and the threat is gone. No button moved, nor did `%Tabs`, and no window opened. |

**Windows (M15).** Add `scenes/main.tscn` to `root`, call `start` with seed 2, set
Materials to 0 and press Single Tick three times. The next tick brings the alert,
and three more after it bring the end of the game. For W7 and W8, set Biologics to 0
instead and press Single Tick twice; the next tick brings the famine. A small bandit raid is
on screen by then, and changes nothing here. No step may print an error.

| Check | Steps | Expected |
|---|---|---|
| W1 | Press Assign with nothing chosen, do a tick, press OK. | The assignment message stays until OK; then the alert is visible. After its OK no window is open. |
| W2 | As W1, but close the first with X: `notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)` on the dialog. | The same |
| W3 | Press New Game, do a tick, answer No. Do it again, closing with X. | Only the question is visible, and the day behind it is `Day 5`; then the alert |
| W4 | Press New Game, do a tick, answer Yes. | `Day 1`, no window open, and none later |
| W5 | Go on to `Day 7`, press Play and New Game, let the tick to `Day 8` come, answer No. | Only the question; then the game-over message, once |
| W6 | With a message open, push a mouse click on the New Game button to `root`. Close the message and click again. | Nothing; then the question opens |
| W7 | Press Play and New Game, let the tick to `Day 4` come, answer No. Do it again, closing with X, and again with Yes. | Only the question, and the clock stops; then the famine message, once. After Yes: `Day 1` and no message. |
| W8 | Press Play, press Assign with nothing chosen, let the tick to `Day 4` come, press OK. | The assignment message stays until OK; then the famine message |
| W9 | On a new screen add `nobles` and set `nobles_favours` to 1. Set Materials to 0 and press Single Tick four times. With the alert open, push a mouse click on `%DelayButton` to `root`. Press OK and click again. Press Single Tick five times. | The first click does nothing. The second gives `Imperial Tribute Due: 8 days (30 Materials)` and opens no window. The next four ticks open none. The fifth, on `Day 10`, opens the alert again: `It needs 30 Materials, and you have 20.` |

### What a person must look at

Run the game in a window.

- **P1.** All text is readable: light on dark, nothing cut off or overlapping, on
  every tab. Headings and names stand out.
- **P2.** The layout follows "What the player sees": status on the left, controls
  on the right, tabs below.
- **P3.** Against a watch, ten ticks take about 20 seconds on Slow, 10 on Normal
  and 5 on Fast.
- **P4.** The disabled speed button looks different from the other two, paused and
  running, and the indicator with ` (paused)` is not cut off.
- **P5.** All messages and the New Game question appear in front, can be read, and
  close with their buttons. This includes the alert and both game-over messages.
- **P6.** In a small window, the Subordinates and Tasks lists scroll to their last
  line.
- **P7.** With more than a screenful of log entries, the newest is visible after
  each tick, and also when the Events Log tab is opened after ticks that happened
  while another tab was open. After scrolling up with the wheel or the bar, the
  text stays still while the clock runs, and the first entry can be reached. Back
  at the end, the view follows again.
- **P8.** Lists do not flicker or show old and new entries together on Fast.
- **P9.** All ten status lines can be read, and none is cut off. Nothing below them moves
  when a line or a favour button appears or goes away.
- **P10.** An injured subordinate can be told from a busy one at a glance on the
  Subordinates tab.
- **P11.** The three favour buttons stand clearly with their own line, a disabled one can be told from
  an enabled one, and their words say what they do.
- **P12.** With everything showing, the status does not look crowded, and the list on the Tasks tab and
  the log are still comfortable to use in the 276 pixels left for the tabs. Try it at the default
  size and with the window made larger.

### Walkthrough for a person

Dice pools, needs and resource amounts differ each time, because the generator is
randomized. A threat can form on any day. Until step 20 ignore it, unless a step says
otherwise. If a riot freezes work or injures someone a step needs, start again with New
Game.

**Tasks and payouts**

1. **Launch.** The screen shows `Day 1`,
   `Imperial Tribute Due: 7 days (30 Materials)`, `Population: 4,000`,
   `Food: 4 Biologics eaten each day`, `Speed: Slow (paused)`, Slow disabled, and the
   Resources tab with 50, 30 and 20.
2. **Press Fast, then Slow.** The indicator says `Speed: Fast (paused)` and then
   `Speed: Slow (paused)`, and the disabled button changes with it. The day does
   not change.
3. **Open Tasks.** There are three tasks at 0.0%: Foundry Quota, Hydroponics Harvest and
   the audit. The first two have a `Pays:` line. Both boxes are empty.
4. **Assign.** Choose `Courtier Illyana` and `Test Action: Administrative Audit`
   and press Assign. The message says
   `Courtier Illyana assigned to Test Action: Administrative Audit`. Close it. The
   audit now has the line `Assigned to: Courtier Illyana`.
5. **Two on one task.** Assign `Administrator Vex` to `Foundry Quota`, and then
   `Strategos Korrath`. It now has the line
   `Assigned to: Administrator Vex, Strategos Korrath`.
6. **Press Play.** The button now says `Pause`, the indicator says `Speed: Slow`,
   and Slow is disabled. Every 2 seconds the day goes up by one and the audit gains
   20.0%.
7. **Payout.** After a few days Foundry Quota is back at 0.0% with nobody assigned. Press
   Pause and open Events Log: a line ends in
   `Task 'Foundry Quota' completed! +12 Materials.` On Subordinates, Vex and Korrath have
   no "Working on" part.
8. **Again.** Go back to Tasks. The boxes still show Korrath and Foundry Quota. Press
   Assign once: Korrath is on it again, alone.
9. **The audit.** Press Single Tick until `Day 6`. The audit leaves the list, and the log
   has `Day 6: Task 'Test Action: Administrative Audit' completed!`.
10. **Tribute.** Press Single Tick until `Day 7`: the line has its `[!]` mark and says
    `1 day`. Press it again: the tribute is paid and the line says
    `10 days (40 Materials)`. A line about the nobles and two disabled buttons appear in the
    status, and `Court the Noble Houses` is last in the list. No message appears, and the tabs do
    not move. Leave it alone until step 32.
11. **Read the log.** Assign whoever is free, press Play, and open Events Log. When the
    text fills the tab, scroll up: it stays still while the day goes on. Scroll to the
    end: it follows again.
12. **New Game.** Press Fast. While it runs, press New Game and Yes. It is `Day 1`,
    `Speed: Slow (paused)`, and the log is empty.

**Famine: assign nobody**

13. **Hunger.** Press Single Tick until the status shows
    `[!] Hungry Days in a Row: 1 of 3`. This usually takes until about Day 13. No message
    appears, the tabs do not move, and the log says that the city went hungry. (In about
    9 games in 100 the `Low Materials` message comes on Day 15. Close it and go on.)
14. **Famine behind a window.** Press Single Tick once more: `2 of 3`. Press Play, then
    New Game, and leave the question open. After one more day the clock stops at `3 of 3`.
    Answer No: the message says `The city starved.`
15. **Game over.** Close it. Only New Game, the tabs, the lists and the two boxes
    respond. The last line of the log is the famine.
16. **New Game,** then Yes. It is `Day 1`, the hunger line is empty, and all the controls
    work.

**A failed tribute: grow food and make no Materials**

17. **Harvest only.** On Subordinates, find the one with the best Logistics dice. Assign
    that one to `Hydroponics Harvest`, and again after each payout. Nobody works on
    Foundry Quota. When a threat forms, put the other two on its task. Use Slow, or Single
    Tick.
18. **Alert.** On Day 25, or in some games Day 15, the clock pauses and the
    `Low Materials` message names 3 days, the amount due and the Materials you hold. Close
    it and press Play. It does not come back before that tribute.
19. **Game over.** Three days later the tribute cannot be paid, unless Materials caught up
    in time. The message says `The Imperial tribute was not paid.`, and the last line of
    the log is the missed tribute.

**Threats: seeing one, answering it, ignoring one**

20. **Wait for one.** Press New Game and Yes. Put the subordinate with the best Logistics
    dice on `Hydroponics Harvest`, the second best on `Foundry Quota` and the third on
    `Hydroponics Harvest`. Assign each again after a payout. Press Single Tick until the
    status shows a line that starts with `[!] Threat:`.
    **If none has formed yet,** go on: no day is certain to bring one. About half the games
    have one by Day 10 and four in five by Day 20. If the game ends first, press New Game
    and do this step again.
21. **See it.** The line names the size, the kind and 3 days for a small one or 4 for a large
    one. No message appears. Near the end of the log a line starts with `THREAT:` and says the
    same, and the next says that `Informant Network` is now available. On Tasks there is a
    Security task, at 0 of 12 or 0 of 24, with `Informant Network` below it. The status says
    `Informants: not active`.
22. **Answer it.** Choose a subordinate who is working, and the new task, and press Assign.
    The message is the usual one. That subordinate is now on the new task in both tabs, and
    the task they left has kept its progress. Do the same with the other two.
23. **Averted.** Press Single Tick. Each day the line counts down, to `1 day` at the end, and
    the task gains progress. When it is finished, the line is empty, the task is gone, all
    three are free, and the log says that the threat was averted and that `Court the Garrison` is
    now available. The status shows `Soldiers' Favours: 0 of 2` with a disabled button. The task box still shows
    the name of the task, and pressing Assign says
    `Could not assign subordinate to task`. (If a new threat formed that very day, the line,
    the list and the box show that one instead.)
24. **Ignore one.** Go on as in step 20 until the next threat, and leave its task alone.
    After `1 day`, press Single Tick once more.
    - *A raid:* the line is empty, the task is gone, and the log says what was taken.
    - *A riot:* the line says `has lasted 1 day`, and the task stays.

    If it was a raid, wait for another threat, until you have seen a riot.
25. **A riot goes on.** Keep pressing Single Tick. The count goes up every day, and the log
    has one new harm each day. After `The riot froze work.` the line
    `[!] Work Frozen: paying tasks will not advance on the next day` is there for one day,
    and on the next day the two paying tasks do not move. The tabs do not move either.
26. **An injured subordinate.** When the log says that the riot injured someone, open
    Subordinates: the name is followed by `(Injured: 3 days)`, with no task. On Tasks, that
    name is still in the box. Choose it and any task, and press Assign: the message says who
    is injured and for how many days. Press Single Tick three times. The tab says `2 days`,
    then `1 day`, then nothing, and Assign works again.
    If the city starves before anyone is hurt, start again from step 20.
27. **Put it down,** if the riot still lasts: assign everyone who is not injured to
    `Put Down the Riot` and press Single Tick until the line is empty. The log says after how
    many days.
28. **New Game** during a threat, then Yes. The threat and freeze lines are empty, there are
    three tasks, and nobody is injured. The lines about informants and favours and their buttons
    are gone.

**Favours: earning them and calling them in**

29. **The city runs on two.** From step 28, put the best Logistics dice on `Hydroponics Harvest` and
    the second best on `Foundry Quota`, and assign them again after each payout. The third is for the
    new tasks. Put all three on every threat, and send each back when it is over. If the game
    ends before a step is done, press New Game and go on from here.
30. **Informants.** When `Informant Network` is in the list and no threat is left, put the third on
    it. When it is finished, the log says `Informants are active for 15 days.`, the status says the
    same, and the task is back at 0.0%. With Single Tick the number goes down by one each day.
31. **A soldiers' favour.** Put the third on `Court the Garrison`, again after it is finished, until
    the status says `Soldiers' Favours: 2 of 2`. If no threat is there, the button beside it is
    disabled. Now assign the third to the same task once more: the message says that the bank of
    soldiers' favours is full.
32. **A nobles' favour.** After a tribute has been paid, put the third on `Court the Noble Houses`.
    It needs 20. When it is finished, the status says `Nobles' Favours: 1 of 2`, both buttons beside
    it are enabled, and the task says `0/30`.
33. **Hold.** Press `Hold Demand`. No message appears, the day does not change, the line says
    `0 of 2 (hold waiting)`, and the log has a line about it. When the tribute is next paid, the amount
    in the status is the same as before and `(hold waiting)` is gone.
34. **Delay.** Earn another favour, and press `Delay Tribute`. The days in the tribute line go up by 5
    at once. If you do it when the `Low Materials` message has just been closed and Materials are still
    short 5 days later, the message comes again.
35. **The garrison.** Assign the third to `Informant Network` whenever it is not active, and wait for a
    threat. If informants were active when it formed, it says 6 days, or 7 for a large one. The
    button beside the soldiers is now enabled. Assign someone to the threat's task, stay on the Tasks
    tab and press `Call In Garrison`. A small threat is gone at once, without a tick: the line is
    empty, the task is out of the list, and whoever was on it is free. For a large one the task gains
    12; press again if there is another favour.
36. **While the clock runs.** With a favour banked, press Play on Slow and use it just after a tick. The
    next day comes when it would have anyway.
37. **New Game,** then Yes. No line about informants or favours is left, and no button.

Each of these figures is from 1,000 seeded games. All but the row for steps 29 to 31 were measured for
Stage C. They still hold, because nobody works on the later tasks in them, and then Stage D changes no
draw (`daily-tick.md`, "Random draws, in order").

| Played as in | Result |
|---|---|
| steps 13 to 15 | all ended in famine, between Day 9 and Day 18, and half of them by Day 15; 94 had the alert, all on Day 15 |
| steps 17 to 19, assigning the harvester again on the day of a payout or a recovery | 993 brought the alert and ended in a missed tribute, 984 of them on Day 28 and 9 on Day 18; the other 7 starved |
| step 20 | 535 had a threat by Day 10, 794 by Day 20 and 909 by Day 30; in 9 the game ended before any |
| steps 20 to 23, with all three on the first threat from the day it formed | 990 had one; 987 were averted before the strike, and the 3 others were large |
| steps 29 to 31, for at most 80 days: the third keeps informants active, then banks two soldiers' favours, then two nobles' favours, and harvests when there is nothing else | 983 had informants, half of those by Day 16; 969 a soldiers' favour, half by Day 21; 935 two of them, half by Day 26; 933 a nobles' favour, half by Day 19; 883 had a soldiers' favour and a threat at the same time |
| step 20, ignoring every threat | someone was injured in 764, half of those by Day 25; in the other 236 the game ended first |

## Open questions

Each has a default, so none of them blocks the builder.

1. **Pick from a list, or allow typing?** The prototype's boxes accept typed text.
   Default: pick from the list only.
2. **Should the clock stop while an assignment message or the New Game question is
   open?** The prototype has no code to stop it, but this was read from the code,
   not watched on a real message window. Default: it keeps running.
3. **Should a finished audit be cleared from the task box?** Default: no, as in the
   prototype. Assigning it is refused. A paying task never leaves the list. The same
   default is used for a response task that is gone.
4. **Is the plain text in place of emoji acceptable?** Default: `[!]`,
   `(fulfilled)` and `(not fulfilled)`.
5. **Names.** The file, class, method, signal and node names under "Parts that
   can be built separately" are this spec's choice. Default: use them as written.
6. **Should New Game go back to Slow, or keep the last speed?** The decision says
   that a new game starts with Slow chosen, which is read here as covering New
   Game as well as launch. Default: back to Slow.
7. **Are the texts of the new status lines right?** The roadmap asks for
   population and food on screen, but gives no words. Default: `Population: 4,000`,
   `Food: 4 Biologics eaten each day` and `[!] Hungry Days in a Row: 1 of 3`.
8. **Is a disabled button the right mark for the chosen speed while paused?**
   Default: yes, the same as while running.
9. **Are the texts of the alert and the two game-over messages right?** Default: as in
   M13 and M14.
10. **Should a message wait while another window is open?** Default: yes, and it is
    thrown away if New Game is confirmed first (M15). A player who answers Yes
    then never sees that the old game had ended.
11. **Should a task show its payout, and in what words?** Default: yes, on its own line,
    `Pays: 12 Materials`.
12. **Should the alert appear on the day the city starves?** Default: no. The game is
    over, so only the game-over message appears.
13. **Should one press assign everyone who was on a task before the payout?** With
    several workers the player presses once for each. Default: one press, one
    subordinate.
14. **Should the space of the hunger line be kept while the city is fed?** Default: yes,
    so that the tabs do not move when it appears.
15. **Should other numbers have a comma between thousands?** Default: no, only the
    population.
16. **Should a threat open a message or stop the clock?** The roadmap asks only for the log
    and the screen. Default: neither, at any point: forming, strike, outbreak, freeze or
    injury. On Fast a small threat strikes a second and a half after it is announced.
17. **Are the texts of the threat and freeze lines right?** Default: as in M2.
18. **Should the threat line stand out more as the strike comes near?** Default: no. It has
    the same `[!]` mark from the first day to the last.
19. **Should a large riot, or the harm it did today, be described further on screen?**
    Default: no. The size and the days are shown, and the log has the rest.
20. **Is `(Injured: 3 days)` the right mark?** Default: yes, in place of the current task.
21. **Should an injured subordinate be left out of the box, or marked in it?** Default:
    neither. They stay among the choices like a busy one, and the refusal says why.
22. **Should the message say that a busy subordinate was moved, and from which task?**
    Default: no. It is the ordinary success message.
23. **Should the box keep `response` chosen when a new threat forms?** Default: yes. The
    choice is kept by id, so the box shows the new threat's task, and one press of Assign
    sends the chosen subordinate there.
24. **Should the freeze line say which day is lost?** Default: no. It says `on the next day`,
    which is right only while `Balance.FREEZE_DAYS` is 1.

New in Stage D. The owner has settled one that would have stood here: the low Materials alert **is**
given again after a delay (M14).

25. **Should there be a question before a favour is used, or a message after?** And should a task that
    arrives, or a favour that is earned, open a message or stop the clock? Default: none of these. The
    status, the lists and the log show it. A press by mistake cannot be taken back.
26. **Are the words right?** Default: the lines `Informants: active for 15 days`,
    `Informants: not active`, `Soldiers' Favours: 1 of 2` and `Nobles' Favours: 1 of 2 (hold waiting)`;
    the buttons `Call In Garrison`, `Delay Tribute` and `Hold Demand`; and the message
    `Court the Garrison cannot be assigned while the bank of soldiers' favours is full`.
27. **Should the screen say that a tribute was already delayed?** Default: no. The `Delay Tribute`
    button is disabled, and the log has the line.
28. **Is it right to keep the space of the new lines from Day 1?** It leaves 276 pixels for the tabs at
    the default window size, against 377 before, and the Tasks tab then shows little more than one task
    at a time. Default: yes, so that nothing moves when a line appears. The other ways are a larger
    default window, or letting the tabs move down once for each line.
29. **Should an entry say what a task gives,** as `Pays:` does? Default: no. The description says it.
30. **Should a task whose bank is full be marked in the list?** Default: no. The status shows
    `2 of 2`, and the refusal says why.
31. **What does the message say if the bank is full and the subordinate is busy as well?** Default: that
    the bank is full. The simulation gives no reason, and freeing the subordinate would not help.
32. **Should a disabled favour button say why it is disabled?** Default: no.
33. **Should the informants line change on the last covered day?** `active for 1 day` is shown once that
    day has been played, so the next threat has the ordinary warning. Default: no, it counts today, as
    `favours.md` does.
