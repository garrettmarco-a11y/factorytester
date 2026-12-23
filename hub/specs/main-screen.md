# The main screen

One window shows the state of the game and lets the player run the clock, assign
subordinates to tasks and start again.

Source: the `GDSAGui` class in `reference/grimdark_system_admin.py`. Each rule
names the function it was read from. In this file a bare name such as
`_set_speed` means `GDSAGui._set_speed`.

Related specs:

- `daily-tick.md`: what a tick does, a new `GameState`, the log as a list.
- `tasks.md`: the starting tasks, and when an assignment is accepted or refused.
- `subordinates.md`, `dice-pools.md`: needs, area names, and the text of a pool.
- `resources.md`, `imperial-tribute.md`, `random-events.md`: the values shown.

## What the player sees

From top to bottom (`_create_widgets`):

1. The heading `GRIMDARK SYSTEM ADMIN`. The window title is
   `Grimdark System Admin`. (`__init__`, `_create_widgets`)
2. On the left, the status: the day and the tribute countdown.
3. On the right, the controls: Play/Pause, Slow, Normal, Fast, the speed
   indicator, Single Tick and New Game.
4. Four tabs, in this order: Resources, Subordinates, Tasks, Events Log.
   Resources is open at launch.

The player can:

- run, pause and change the speed of the clock, or advance one day by hand;
- open any tab;
- choose a subordinate and a task on the Tasks tab and assign one to the other;
- start a new game.

At launch it is day 1, the clock is paused, no speed is chosen, nothing is chosen
in the assignment boxes, and the log is empty.

## Rules

### M1. The screen holds no rules

The screen calls the simulation and shows its state. It uses only these calls to
change the game: (`_advance_tick`, `_assign_task`, `_new_game`)

| Player action | Call |
|---|---|
| A tick, from the clock or by hand | `game.advance_tick()` |
| Assign | `game.assign_subordinate_to_task(subordinate_id, task_id)` |
| Launch, and New Game | `GameState.new(rng)` |

- It never sets a field of the simulation, and never decides for itself whether
  an assignment is allowed or a task is complete.
- `GameState` adds the starting tasks itself (`tasks.md`, K5), so the screen has
  no version of `_initialize_game_tasks`.
- The main screen makes one `RandomNumberGenerator` at launch, calls
  `randomize()` on it once, and passes the same one to every `GameState`. The
  prototype likewise never reseeds. (`__init__`, `_new_game`)

### M2. Status

(`_update_status`)

| Line | Text |
|---|---|
| Day | `Day <day>` |
| Tribute, more than 3 days left | `Imperial Tribute Due: <days> days (<amount> Materials)` |
| Tribute, 3 days or fewer left | `[!] Imperial Tribute Due: <days> days (<amount> Materials)` |

- `<days>` is `tribute.days_until_due` and `<amount>` is `tribute.amount`.
- `[!] ` stands for the prototype's warning emoji.
- The word is always `days`, so one day left reads `1 days`.
- The mark depends only on the days left, not on whether there are enough
  Materials.

### M3. The clock

The clock has a chosen speed, which may be "none", and is either running or
paused. (`__init__`, `_set_speed`, `_start_automation`)

| Speed | Wait before each tick |
|---|---|
| None | no ticks |
| Slow | 2 seconds |
| Normal | 1 second |
| Fast | 0.5 seconds |

What each control does. "Paused" covers a speed chosen but not running.

| Control | No speed chosen | Paused, speed chosen | Running |
|---|---|---|---|
| Play/Pause | Nothing. No message; the clock stays paused. | The clock runs at the chosen speed. The first tick comes after one full wait, not at once. | The clock pauses. The current wait is thrown away. The speed is kept. |
| Slow, Normal or Fast, not the chosen speed | That speed is chosen. The clock stays paused. | That speed is chosen. The clock stays paused. | That speed is chosen. The current wait is thrown away and a full wait at the new speed starts. The clock keeps running. |
| The button of the chosen speed | Not possible | Nothing changes. | Its button is disabled. |
| Single Tick | One tick at once. The clock stays paused, with no speed chosen. | One tick at once. The clock stays paused. | One extra tick at once. The current wait goes on unchanged, so the next automatic tick comes when it would have anyway. |
| New Game, then No | Nothing | Nothing | Nothing. The clock keeps running and the wait is unchanged. |
| New Game, then Yes | New game. The clock stays paused, with no speed chosen. | New game. The clock stays paused and the speed is kept. | New game. The clock stops, the wait is thrown away, and the speed is kept. |

(`_toggle_play_pause`, `_start_automation`, `_pause_automation`,
`_stop_automation`, `_set_speed`, `_advance_tick`, `_new_game`)

- **Launch:** no speed is chosen, so Play does nothing until the player picks
  one. (`__init__`, `_start_automation`) See open question 1.
- **After an automatic tick** the display is refreshed and a new full wait
  starts. (`_automated_tick`, `_schedule_next_tick`)
- **Slow frames.** A wait gives at most one tick, however late it is noticed.
  Missed ticks are never made up. (`_automated_tick`)
- **Opening a tab** does not affect the clock.
- **Messages do not stop the clock.** No code pauses it for a message or for the
  New Game question. (`_assign_task`, `_new_game`) See open question 5.

### M4. What the clock controls show

(`_create_widgets`, `_update_speed_buttons`)

| | Paused, or no speed chosen | Running |
|---|---|---|
| Play/Pause button | `Play` | `Pause` |
| Speed indicator | `Speed: Paused` | `Speed: Slow`, `Speed: Normal` or `Speed: Fast` |
| Speed buttons | all three enabled | the active speed's button is disabled, the other two enabled |

- Choosing a speed while paused changes nothing visible. See open question 2.
- Play/Pause, Single Tick and New Game are never disabled.
- Fixed texts: `Automation:` above Play/Pause and the speed buttons, `Manual:`
  above Single Tick, and the buttons `Slow`, `Normal`, `Fast`, `Single Tick` and
  `New Game`.

### M5. New Game

(`_new_game`)

1. Ask. Title `New Game`, text `Are you sure you want to start a new game?`, with
   a Yes and a No.
2. **No**, or closing the question: nothing changes.
3. **Yes:** stop the clock, replace the game with `GameState.new(rng)`, and
   refresh.

These are kept: the last chosen speed, the open tab, and what is chosen in the
two assignment boxes.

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
| 1 | `<name>`, or `<name> (Working on: <task name>)` | The bracketed part is left out when `current_task` is `""`. |
| 2 | `Logistics: <pool> \| Security: <pool> \| Intelligence: <pool>` | never |
| 3 | `Need: <need> (fulfilled)` or `Need: <need> (not fulfilled)` | The whole line is left out when `need` is `""`, even if `need_fulfilled` is true. |

- In line 2 the separators are a space, a vertical bar and a space.
- `<pool>` is `str(pool)` (`dice-pools.md`, R5).
- `(fulfilled)` and `(not fulfilled)` stand for the prototype's tick and cross
  emoji.
- `current_task` holds an id. Show the display name of the task with that id.

### M8. Tasks tab: the list

Heading `ACTIVE TASKS`, then the assignment row (M9), then one entry per task in
`game.tasks`, in that order, in a list that scrolls.
(`_create_tasks_tab`, `_update_tasks`)

| Line | Text | Left out when |
|---|---|---|
| 1 | `<task name> (<area name>)` | never |
| 2 | A progress bar from 0 to 100 set to `completion_percentage`, and beside it `<progress>/<required_progress> (<percentage>%)` | never |
| 3 | `Assigned to: <subordinate name>` | `assigned_subordinate` is `""` |
| 4 | `Description: <description>` | `description` is `""` |

- `<percentage>` always has one decimal: `0.0`, `8.3`, `80.0`.
- The percentage is shown once. Turn off the bar's own number.
- `assigned_subordinate` holds an id. Show the display name of the subordinate
  with that id.
- Completed tasks are not shown on this tab. A task leaves the list in the tick
  that completes it, so the player never sees it at 100%.

### M9. Tasks tab: assigning

One row: `Assign Task:`, the subordinate box, `to`, the task box, and an `Assign`
button. (`_create_tasks_tab`)

**The choices** are the display names of every entry in `game.subordinates` and
in `game.tasks`, in those orders. Busy subordinates and taken tasks are included.
(`_update_comboboxes`)

**What is chosen** is empty at launch. After that only the player changes it. A
refresh, a tick, an assignment and a new game all leave it alone, even when the
chosen task is no longer among the choices; its name then stays visible in the
box. (`_update_comboboxes` replaces only the choices.)

**Pressing Assign** (`_assign_task`):

| Case | Title | Message | Refresh |
|---|---|---|---|
| Either box is empty, or both | `Assignment` | `Please select both a subordinate and a task` | no |
| The call returns `true` | `Assignment` | `<subordinate name> assigned to <task name>` | yes |
| The call returns `false` | `Assignment Failed` | `Could not assign subordinate to task` | no |

- With a box empty, the simulation is not called.
- Each message has one OK button. Closing it does nothing else.
- Refresh first, then show the message. The prototype does it the other way
  round, because its message holds up the code that follows; the Godot one does
  not.

### M10. Events Log tab

Heading `EVENTS LOG`, then the log text. (`_create_events_tab`, `_update_events`)

- It shows the last 50 entries of `game.events_log`, or all of them if there are
  50 or fewer.
- The oldest shown is at the top and the newest at the bottom, one entry per
  line. Long entries wrap at word boundaries.
- After every refresh the view is scrolled to the end, even if the player had
  scrolled up.
- Entries are shown exactly as they are in the list. A `[` is not treated as
  formatting.
- An empty log shows nothing.

### M11. When the display refreshes

A refresh updates everything at once: the status, all four tabs, the choices in
both boxes, and the clock controls. (`_update_display`)

| When | What is refreshed | Function |
|---|---|---|
| Launch | everything | `__init__` |
| After each tick, automatic or by hand | everything | `_advance_tick` |
| After a successful assignment | everything | `_assign_task` |
| After a new game | everything | `_new_game` |
| Play, Pause, or choosing a speed | the clock controls only | `_start_automation`, `_pause_automation`, `_set_speed` |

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

## Edge cases

- **Finished task still chosen.** Pressing Assign gives `Assignment Failed`.
  After a new game the same choice is valid again. (`_update_comboboxes`,
  `_assign_task`, `_new_game`)
- **Assigning the same pair twice.** The simulation returns `true`, so the
  success message appears again. (`_assign_task`)
- **Assigning while the clock runs.** Allowed. It counts from the next tick.
  (`_assign_task`)
- **Single Tick pressed quickly.** Each press is one full tick.
  (`_advance_tick`)
- **Tribute handled.** The countdown goes from `1 days` to `30 days` or `7 days`
  and the mark goes away. It never shows 0. (`_update_status`;
  `imperial-tribute.md`, R9)
- **No subordinates or no tasks.** The list and its box are empty, and the rest
  works as usual. (`_update_subordinates`, `_update_tasks`)
- **Exactly 50 and 51 log entries.** At 50 all are shown. At 51 the first is not.
  (`_update_events`)
- **An id with nobody behind it.** Only a test can set this up. Show the id
  itself in place of the name. This is a porting choice: the prototype stores
  names, so it always has one to show.
- **Closing the window** ends the game with no question. The prototype stops the
  clock first (`main.on_closing`); in Godot quitting is enough.

## Left out

| In the prototype | Why it is left out |
|---|---|
| The pop-up "Warning: Insufficient materials for Imperial tribute!" (`_advance_tick`) | It can never appear. It needs a counter of 0 or less after a tick, and the tick always resets the counter first. See open question 3. |
| Typing in the two assignment boxes (`_create_tasks_tab`) | They accept free text only because they were not set to read-only. Text that is not a real name is always refused. The player picks from the list. See open question 4. |
| Typing in the log (`_create_events_tab`) | Same cause. Anything typed is wiped by the next refresh. The log is read-only. |
| `Imperial Tribute Due: 7 days` without the amount, and the other first texts (`_create_widgets`, `_create_resources_tab`) | They are replaced before the window appears. |
| `_initialize_game_tasks` | `GameState` does this (`tasks.md`, K5). |
| Emoji | Plain text is used instead: `[!]`, `(fulfilled)`, `(not fulfilled)`, `Play`, `Pause`. |
| Exact colours, fonts, sizes and spacers (`_setup_styles`, `_create_widgets`) | Not required; see M12. |

## Parts that can be built separately

Each row can be its own order. No two rows share a file. Part 1 needs nothing
else, and part 3 needs only part 1. The others need the simulation classes to be
merged first.

| Part | Rules | Files |
|---|---|---|
| 1. Clock | M3 | `scripts/ui/tick_clock.gd`, `tests/test_tick_clock.gd` |
| 2. Status panel | M2 | `scenes/ui/status_panel.tscn`, `scripts/ui/status_panel.gd`, `tests/test_status_panel.gd` |
| 3. Clock controls, needs part 1 | M4 | `scenes/ui/clock_panel.tscn`, `scripts/ui/clock_panel.gd`, `tests/test_clock_panel.gd` |
| 4. Resources tab | M6 | `scenes/ui/resources_tab.tscn`, `scripts/ui/resources_tab.gd`, `tests/test_resources_tab.gd` |
| 5. Subordinates tab | M7 | `scenes/ui/subordinates_tab.tscn`, `scripts/ui/subordinates_tab.gd`, `tests/test_subordinates_tab.gd` |
| 6. Tasks tab | M8, M9 except the messages | `scenes/ui/tasks_tab.tscn`, `scripts/ui/tasks_tab.gd`, `tests/test_tasks_tab.gd` |
| 7. Events Log tab | M10 | `scenes/ui/events_tab.tscn`, `scripts/ui/events_tab.gd`, `tests/test_events_tab.gd` |
| 8. Main screen, needs parts 1 to 7 | M1, M5, the messages in M9, M11, M12 | `scenes/main.tscn`, `scripts/main.gd`, `scenes/ui/theme.tres`, `tests/test_main_screen.gd` |

Part 8 replaces the contents of the placeholder scene and script. After that,
`scripts/counter.gd` and `tests/test_counter.gd` are unused, and removing them is
step 4 of Stage P in `hub/roadmap.md`. `project.godot` needs no change: it already
has the window title and the main scene.

### How the parts connect

These names are porting choices. They are fixed here so that the parts can be
built apart and still fit.

**`TickClock`** extends `RefCounted`. It knows nothing about the game.

| Member | Meaning |
|---|---|
| `enum Speed { NONE, SLOW, NORMAL, FAST }` | |
| `speed: Speed`, `running: bool` | Start as `NONE` and `false` |
| `set_speed(new_speed: Speed) -> void` | Choose a speed; if running, start a new wait |
| `toggle() -> void` | Play or pause |
| `stop() -> void` | Pause and throw away the wait; keep the speed |
| `advance(seconds: float) -> bool` | Add time to the wait. When the wait is over, return `true` and start a new wait from zero. Otherwise, or when paused, return `false`. |

**Panels and tabs.** Every root is a `Control` node.

| Part | Method | Signals |
|---|---|---|
| Status, Resources, Subordinates, Events Log | `refresh(game: GameState) -> void` | none |
| Tasks | `refresh(game: GameState) -> void` | `assign_requested(subordinate_id: String, task_id: String)`, with `""` for an empty box |
| Clock controls | `refresh(clock: TickClock) -> void` | `play_pause_pressed`, `speed_pressed(speed: TickClock.Speed)`, `tick_pressed`, `new_game_pressed` |

**The main screen** owns the generator, the `GameState`, the `TickClock` and the
two dialogs. It connects the signals and has these methods:

| Method | Meaning |
|---|---|
| `start(rng: RandomNumberGenerator) -> void` | Make the game with this generator and refresh. `_ready` calls it with a new, randomized one. |
| `_process(delta: float) -> void` | If `clock.advance(delta)` is `true`, do one tick and refresh. |

**Node names used by tests.** Each has "Access as Unique Name" turned on.

| Scene | Nodes |
|---|---|
| Status | `%DayLabel`, `%TributeLabel` |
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
- **`OptionButton` chooses the first item by itself** when an item is added to an
  empty one, and `clear()` loses the choice. After refilling a box, restore the
  choice by id. If nothing is chosen, use `select(-1)`. If the chosen task is
  gone, use `select(-1)` and then set `text` to its name. The tab therefore keeps
  the chosen id and name itself.
- **`queue_free` leaves the old entries in the list** until the end of the frame.
  Use `remove_child` and then `free`.

## How to test

### Headless tests

Each test instantiates its own scene, does not add it to the tree, and calls
`free()` on it at the end. A test "presses" a button with `pressed.emit()`. This
works even on a disabled button, so check `disabled` separately.

"Seed 2 game" means `GameState.new(rng)` with a generator with `seed = 2`. Its
subordinates are listed in `subordinates.md`, T4. The texts of a list entry are
the `text` values of the labels under it, from top to bottom.

**Clock: `tests/test_tick_clock.gd`** (M3)

| Test | Steps, on a new `TickClock` | Expected |
|---|---|---|
| T1 | none | `speed` `NONE`, `running` `false` |
| T2 | `toggle()`, `advance(10.0)` | `running` stays `false`; returns `false` |
| T3 | `set_speed(SLOW)`, `advance(10.0)` | `running` `false`; returns `false` |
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
| 7 | 1 | 30 | `Day 7` | `[!] Imperial Tribute Due: 1 days (30 Materials)` |
| 8 | 30 | 45 | `Day 8` | `Imperial Tribute Due: 30 days (45 Materials)` |

**Clock controls: `tests/test_clock_panel.gd`** (M4)

**T12.** Refresh with a clock in each state:

| Clock | Play/Pause | Speed label | Disabled speed buttons |
|---|---|---|---|
| new | `Play` | `Speed: Paused` | none |
| Slow, paused | `Play` | `Speed: Paused` | none |
| Slow, running | `Pause` | `Speed: Slow` | Slow |
| Normal, running | `Pause` | `Speed: Normal` | Normal |
| Fast, running | `Pause` | `Speed: Fast` | Fast |
| Fast, then paused | `Play` | `Speed: Paused` | none |

Play/Pause, Single Tick and New Game are enabled in every row.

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

**Tasks: `tests/test_tasks_tab.gd`** (M8, M9)

**T17.** Seed 2 game. `%List` has four children, in the order of `tasks.md`, K5.
The texts of the first are `Improve Mining Operations (Logistics)`,
`0/15 (0.0%)` and `Description: Increase mineral extraction efficiency`, with no
"Assigned to" line.

**T18.** Set the progress of `mining` to 10, `patrol` to 1 and `audit` to 4, and
assign `illyana` to `audit`. Refresh. The progress texts are `10/15 (66.7%)`,
`1/12 (8.3%)`, `0/20 (0.0%)` and `4/5 (80.0%)`, and the bar values match them to
within 0.1. Only the `audit` entry has an `Assigned to: Courtier Illyana` line,
between its progress and its description.

**T19.** Set the `description` of `mining` to `""` and refresh. Its entry has no
line starting with `Description:`.

**T20.** After the first refresh, both boxes have nothing chosen (`selected` is
-1). The subordinate box lists the three names and the task box the four names,
in order. Assign `vex` to `mining` and refresh: the choices are the same.

**T21.** Press Assign with both boxes empty: the signal carries `""` and `""`.
Choose Courtier Illyana only: `illyana` and `""`. Choose the audit as well:
`illyana` and `audit`. To choose in a test, call `select(index)` and then
`item_selected.emit(index)`.

**T22.** With both chosen as at the end of T21, refresh: both choices are the
same. Assign `illyana` to `audit` in the game, tick five times and refresh. The
task box has three choices, its `text` is still
`Test Action: Administrative Audit`, and Assign still sends `illyana` and `audit`.
Refresh with a new `GameState`: four choices, and the audit is the selected one.

**Events Log: `tests/test_events_tab.gd`** (M10)

**T23.** Replace `events_log` with the given lines and refresh. Read
`get_parsed_text()` and ignore empty lines.

| Log | Shown |
|---|---|
| empty | nothing |
| `line 1` to `line 50` | `line 1` to `line 50` |
| `line 1` to `line 51` | `line 2` to `line 51` |
| `line 1` to `line 60` | `line 11` to `line 60` |
| one line, `Day 2: [b]x[/b]` | `Day 2: [b]x[/b]` |

After each refresh `events_log` itself is unchanged.

**Main screen: `tests/test_main_screen.gd`** (M1, M3, M5, M9, M11)

Each test instantiates `scenes/main.tscn` and calls `start(rng)` with seed 2. No
random event happens in the first five ticks with this seed. "Day" means the
text of the day label. "Message" means the title and text of `%MessageDialog`.

**T24, launch.** `%Tabs` has the titles `Resources`, `Subordinates`, `Tasks` and
`Events Log`, and the first is open. Day is `Day 1`, and the texts of T11 (first
row), T12 (first row), T14, T15 and T17 are shown.

**T25, the clock table.** In order, on one screen:

| Step | Day after it |
|---|---|
| Press Play, `_process(10.0)` | `Day 1`; the button still says `Play` |
| Press Single Tick | `Day 2` |
| Press Slow, `_process(10.0)` | `Day 2` |
| Press Play, `_process(1.5)` | `Day 2` |
| Press Single Tick | `Day 3` |
| `_process(0.5)` (the wait was not restarted) | `Day 4` |
| `_process(1.5)`, press Fast, `_process(0.25)` | `Day 4`; Fast is disabled |
| `_process(0.25)` | `Day 5` |
| Press Pause, `_process(10.0)` | `Day 5` |

**T26, New Game.** Assign `illyana` to `audit`, press Fast, press Play, call
`_process(0.5)` twice, open the Tasks tab, and press New Game. The dialog has the
title and text in M5.

- Emit the dialog's `canceled` signal: `Day 3`, still running, `Speed: Fast`.
- Press New Game again and emit `confirmed`: `Day 1`, `Materials: 50`, an empty
  log, four tasks at 0, nobody assigned, `Play`, `Speed: Paused`, and the Tasks
  tab still open. `_process(10.0)` leaves it at `Day 1`.
- Press Play and `_process(0.5)`: `Day 2`, so the speed was kept.

**T27, messages.** In order, pressing Assign each time:

| Chosen | Message |
|---|---|
| nothing | `Assignment`: `Please select both a subordinate and a task` |
| Courtier Illyana only | the same |
| Courtier Illyana and the audit | `Assignment`: `Courtier Illyana assigned to Test Action: Administrative Audit` |
| the same again | the same success message |
| Courtier Illyana and Noble Relations | `Assignment Failed`: `Could not assign subordinate to task` |
| Administrator Vex and the audit | the same refusal |

After the third row, and with no tick, the Subordinates tab shows Illyana working
on the audit and the Tasks tab shows the audit assigned to Illyana. The day and
the log do not change in any row.

**T28, walkthrough.** Choose Courtier Illyana and the audit, press Assign, press
Slow, press Play, then call `_process(2.0)` five times. After each call:

| Call | Day | Tribute line | Audit | Materials | Biologics | Minerals |
|---|---|---|---|---|---|---|
| 1 | `Day 2` | `Imperial Tribute Due: 6 days (30 Materials)` | `1/5 (20.0%)` | 51 | 31 | 20 |
| 2 | `Day 3` | `Imperial Tribute Due: 5 days (30 Materials)` | `2/5 (40.0%)` | 54 | 32 | 22 |
| 3 | `Day 4` | `Imperial Tribute Due: 4 days (30 Materials)` | `3/5 (60.0%)` | 55 | 34 | 24 |
| 4 | `Day 5` | `[!] Imperial Tribute Due: 3 days (30 Materials)` | `4/5 (80.0%)` | 56 | 35 | 24 |
| 5 | `Day 6` | `[!] Imperial Tribute Due: 2 days (30 Materials)` | not in the list | 58 | 37 | 26 |

The log then shows exactly:

```
Day 2: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 3: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 4: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 5: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Courtier Illyana made 1 progress on Test Action: Administrative Audit
Day 6: Task 'Test Action: Administrative Audit' completed!
```

Illyana's entry no longer has a "Working on" part. Pressing Assign again, with the
choices unchanged, gives the refusal message.

**By reading the code** (M1). No file in `scripts/ui/`, nor `scripts/main.gd`,
sets a field of a simulation object or calls one of its methods that changes
state, other than the three calls in M1. Nothing in `scripts/sim/` names a file
or class from the interface.

### What a person must look at

Run the game in a window.

- **P1.** All text is readable: light on dark, nothing cut off or overlapping, on
  every tab. Headings and names stand out.
- **P2.** The layout follows "What the player sees": status on the left, controls
  on the right, tabs below.
- **P3.** Against a watch, ten ticks take about 20 seconds on Slow, 10 on Normal
  and 5 on Fast.
- **P4.** The disabled speed button looks different from the other two.
- **P5.** The messages and the New Game question appear in front, can be read, and
  close with their buttons.
- **P6.** In a small window, the Subordinates and Tasks lists scroll to their last
  line.
- **P7.** With more than a screenful of log entries, the newest is visible after
  each tick, and also when the Events Log tab is opened after ticks that happened
  while another tab was open. Scrolling up works until the next refresh.
- **P8.** Lists do not flicker or show old and new entries together on Fast.

### Walkthrough for a person

Dice pools, needs and resource amounts differ each time, because the generator is
randomized.

1. **Launch.** The screen shows `Day 1`,
   `Imperial Tribute Due: 7 days (30 Materials)`, `Speed: Paused`, and the
   Resources tab with 50, 30 and 20.
2. **Press Play.** Nothing happens, because no speed is chosen.
3. **Open Tasks.** There are four tasks at 0.0%. Both boxes are empty.
4. **Assign.** Choose `Courtier Illyana` and `Test Action: Administrative Audit`
   and press Assign. The message says
   `Courtier Illyana assigned to Test Action: Administrative Audit`. Close it. The
   audit now has the line `Assigned to: Courtier Illyana`.
5. **Press Slow, then Play.** The button now says `Pause`, the indicator says
   `Speed: Slow`, and Slow is disabled.
6. **Watch.** Every 2 seconds the day goes up by one and the audit gains 20.0%. On
   `Day 5` the tribute line gets its `[!]` mark.
7. **After five ticks,** on `Day 6`, the audit leaves the list. Press Pause. If
   you are late and more days pass, the next step still holds.
8. **Open Events Log.** It has the six lines listed in T28, ending with
   `Day 6: Task 'Test Action: Administrative Audit' completed!`. Lines about
   random events may come between or after them.
9. **Open Subordinates.** `Courtier Illyana` no longer has a "Working on" part.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Should a speed be chosen at launch?** In the prototype Play does nothing
   until the player picks a speed, with no hint why. Default: keep that.
2. **Should the chosen speed be visible while paused?** In the prototype the
   indicator says `Speed: Paused` and no button is marked, so choosing a speed
   while paused looks as if it did nothing. Default: keep that.
3. **Is a warning wanted when Materials are too low for the coming tribute?** The
   prototype has a pop-up for it that can never appear, because the counter is
   always reset before the check in `_advance_tick`. Default: leave it out. The
   `[!]` mark and the log are the only notices.
4. **Pick from a list, or allow typing?** The prototype's boxes accept typed text.
   Default: pick from the list only.
5. **Should the clock stop while a message or the New Game question is open?** The
   prototype has no code to stop it, but this was read from the code, not watched
   on a real message window. Default: it keeps running.
6. **Should the log stay where the player scrolled to?** The prototype jumps to
   the end at every refresh, so older entries are hard to read while the clock
   runs. Default: keep that.
7. **Should older entries be reachable?** Only the last 50 are shown, though the
   simulation keeps them all. Default: 50.
8. **Should a finished task be cleared from the task box?** Default: no, as in the
   prototype. Assigning it is refused.
9. **Should `1 days` read `1 day`?** Default: keep `1 days`.
10. **Is the plain text in place of emoji acceptable?** Default: `[!]`,
    `(fulfilled)` and `(not fulfilled)`.
11. **Names.** The file, class, method, signal and node names under "Parts that
    can be built separately" are this spec's choice. Default: use them as written.
