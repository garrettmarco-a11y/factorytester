# The main screen

One window shows the state of the game and lets the player run the clock, assign
subordinates to tasks and start again.

Source: the `GDSAGui` class in `reference/grimdark_system_admin.py`. Each rule
names the function it was read from. In this file a bare name such as
`_set_speed` means `GDSAGui._set_speed`.

`hub/decisions.md`, "Changes from the prototype", overrides `reference/`. Where
this file follows it, it says **Changed** and names the entry:

| Entry in `hub/decisions.md` | Rules here |
|---|---|
| Default speed | M3, M5 |
| A chosen speed is visible while paused | M4 |
| The whole log can be read | M10 |
| A failed tribute ends the game | M3, M4, M9, M13, M15 |
| Low Materials alert | M14, M15 |
| Grammar | M2 |

Related specs:

- `daily-tick.md`: what a tick does, a new `GameState`, the log as a list.
- `tasks.md`: the starting tasks, and when an assignment is accepted or refused.
- `subordinates.md`, `dice-pools.md`: needs, area names, and the text of a pool.
- `resources.md`, `imperial-tribute.md`, `random-events.md`: the values shown.
  `imperial-tribute.md` also says when a tribute has failed and when Materials
  are low.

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
- read the whole log, back to its first entry;
- start a new game.

At launch it is day 1, the clock is paused with Slow chosen, nothing is chosen in
the assignment boxes, and the log is empty. Pressing Play runs the clock at Slow.

Two things stop the clock by themselves, each with a message: Materials that are
too low 3 days before a tribute (M14), and a tribute that was not paid, which
ends the game (M13).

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
- It asks the simulation two questions, which change nothing:
  `game.is_game_over()` and
  `game.tribute.is_low_materials_alert(game.resources)`. It never works out
  either answer itself, for example from the days left or the Materials held.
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
| Tribute, more than 3 days left | `Imperial Tribute Due: <days> <unit> (<amount> Materials)` |
| Tribute, 3 days or fewer left | `[!] Imperial Tribute Due: <days> <unit> (<amount> Materials)` |

- `<days>` is `tribute.days_until_due` and `<amount>` is `tribute.amount`.
- `[!] ` stands for the prototype's warning emoji.
- `<unit>` is `day` when `<days>` is exactly 1, and `days` for every other number,
  including 0. **Changed** (Grammar): the prototype always writes `days`.
- After a missed tribute the countdown stays at 0, so the line reads
  `[!] Imperial Tribute Due: 0 days (30 Materials)` until a new game. **Changed**
  (A failed tribute ends the game): the prototype never shows 0.
- The mark depends only on the days left, not on whether there are enough
  Materials.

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
| The game is over (M13), whatever is chosen | none | none | no |

- With a box empty, or after game over, the simulation is not called.
- After game over the Assign button is disabled. The two boxes still work and keep
  their choices. **Changed** (A failed tribute ends the game).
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
| Play, Pause, or choosing a speed | the clock controls only | `_start_automation`, `_pause_automation`, `_set_speed` |
| A press that is ignored after game over | nothing | M13 |

- After a tick, the order is: ask the two questions in M1, pause the clock if
  either answer is `true`, refresh, then show the message. The player therefore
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

**Changed** (A failed tribute ends the game). In the prototype a missed tribute
only logs a line, and play goes on.

After each tick, automatic or by hand, the screen asks `game.is_game_over()`. If
it is `true`:

1. The clock pauses. The chosen speed stays in the indicator.
2. Everything is refreshed. The countdown shows 0 days, and the last line of the
   log is the missed line from `imperial-tribute.md`.
3. One message appears, with an OK button that only closes it:

| Title | Text |
|---|---|
| `Game Over` | `The Imperial tribute was not paid. The game is over. Press New Game to play again.` |

Until a new game is confirmed:

- Play/Pause, Slow, Normal, Fast, Single Tick and Assign are disabled and do
  nothing. The main screen also ignores these presses if they arrive anyway: it
  changes nothing, refreshes nothing and shows no message.
- New Game works. After Yes everything is enabled again. After No the game is
  still over.
- The tabs can be opened, the lists and the log can be scrolled, and the two
  assignment boxes can be used.
- The message does not come back, because no further tick can happen.

**Who knows what.** The main screen gives the clock controls the answer as an
argument, because they never see the game. The Tasks tab already gets the game in
`refresh`, and reads `game.is_game_over()` there. Neither decides anything, and
both still report every press. Only the main screen ignores presses.

### M14. Low Materials alert

**Changed** (Low Materials alert). The prototype has a pop-up for this that can
never appear; see "Left out".

After each tick, automatic or by hand, the screen asks
`game.tribute.is_low_materials_alert(game.resources)`. If it is `true`:

1. The clock pauses and keeps the chosen speed. If it was paused already, it
   stays paused.
2. Everything is refreshed.
3. One message appears, with an OK button that only closes it:

| Title | Text |
|---|---|
| `Low Materials` | `The Imperial tribute is due in <days> days. It needs <amount> Materials, and you have <materials>.` |

- `<days>` is `tribute.days_until_due`, which is always 3 here, `<amount>` is
  `tribute.amount`, and `<materials>` is `resources.materials` after the tick.
- The question is asked only after a tick. A refresh, an assignment, Play and New
  Game never ask it. The countdown is at 3 after only one tick per tribute, so
  the alert appears at most once per tribute.
- Afterwards play goes on as usual. Play runs the clock at the chosen speed after
  a full wait, and nothing else is disabled.
- The alert is about the Materials held now, not a forecast. They may still grow
  to the amount in the last 3 days.

### M15. Windows that overlap

The clock can run behind an assignment message or the New Game question, so the
alert or the game-over message can come due while a window is open. Only one
window is shown at a time, and the later message waits. In every row the clock
pauses, and the screen behind is refreshed, at the tick and not when the message
appears.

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
- **Tribute paid.** The countdown goes from `1 day` to `30 days` and the mark goes
  away. (`_update_status`)
- **Tribute missed.** The countdown goes from `1 day` to `0 days`, the mark stays,
  and the game is over (M13).
- **Exactly enough Materials at 3 days.** With 30 held and 30 due there is no
  alert. With 29 there is.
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
  itself in place of the name. This is a porting choice: the prototype stores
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

### Stage Q changes

Q1 to Q4 share no file and can be built side by side. Q5 comes last. "The
simulation" means the order that adds `ImperialTribute.failed`,
`GameState.is_game_over()` and `ImperialTribute.is_low_materials_alert()`.

| Part | Rules | Files | Existing tests it breaks and must update | New tests | Needs first |
|---|---|---|---|---|---|
| Q1. Wording | M2 | `scripts/ui/status_panel.gd`, `tests/test_status_panel.gd` | T11 | none | nothing |
| Q2. Whole log | M10 | `scripts/ui/events_tab.gd`, `tests/test_events_tab.gd` | T23, both methods | S1 to S9, by hand | nothing |
| Q3. Default speed and paused indicator | M3, M4 and M5, except game over in the main screen | `scripts/ui/tick_clock.gd`, `scripts/ui/clock_panel.gd`, `scenes/ui/clock_panel.tscn`, `scripts/main.gd`, `tests/test_tick_clock.gd`, `tests/test_clock_panel.gd`, `tests/test_main_screen.gd` | T1, T2 and T12. The test that chooses `NONE` while running is removed. In the main screen: T24, T25 and `test_t26_new_game`. | none | nothing |
| Q4. Tasks tab after game over | M9 and M13, the Assign button | `scripts/ui/tasks_tab.gd`, `tests/test_tasks_tab.gd` | none | T29 | the simulation |
| Q5. Game over, alert and waiting messages | M1, M9 and M11 where they changed, M13, M14, M15 | `scripts/main.gd`, `scenes/main.tscn`, `tests/test_main_screen.gd` | none | T30 to T35; W1 to W6, by hand | Q3, Q4 and the simulation |

- In Q3, `test_tick_clock.gd` and `test_clock_panel.gd` do not even load once
  `NONE` is gone, so every use of it in them must go too.
- Q3 already gives the clock controls their `game_over` argument, with `false` as
  its default, so it does not need the simulation. Q5 passes the real answer.
- `tests/test_main_screen.gd` also checks status, log and task texts, but none
  that Q1, Q2 or Q4 changes.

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
| Status, Resources, Subordinates, Events Log | `refresh(game: GameState) -> void` | none |
| Tasks | `refresh(game: GameState) -> void`. It also reads `game.is_game_over()`, to disable Assign. | `assign_requested(subordinate_id: String, task_id: String)`, with `""` for an empty box |
| Clock controls | `refresh(clock: TickClock, game_over: bool = false) -> void`. The caller says whether the game is over. | `play_pause_pressed`, `speed_pressed(speed: TickClock.Speed)`, `tick_pressed`, `new_game_pressed` |

**The main screen** owns the generator, the `GameState`, the `TickClock` and the
two dialogs. It connects the signals and has these methods:

| Method | Meaning |
|---|---|
| `start(rng: RandomNumberGenerator) -> void` | Make the game with this generator and a new `TickClock`, empty the list of waiting messages, and refresh. `_ready` calls it with a new, randomized generator. A confirmed New Game calls it with the same one as before. |
| `_process(delta: float) -> void` | If `clock.advance(delta)` is `true`, do one tick as in M11. |
| `show_waiting_message() -> void` | If neither dialog is visible and a message is waiting, put the oldest one in `%MessageDialog` and open it. Otherwise do nothing. Tests call it by this name. |

The main screen keeps the waiting messages in a list. Every message goes through
that list: add it, then call `show_waiting_message()`. With no window open it
therefore appears at once.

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

## How to test

### Headless tests

Each test instantiates its own scene, does not add it to the tree, and calls
`free()` on it at the end. A test "presses" a button with `pressed.emit()`. This
works even on a disabled button, so check `disabled` separately.

T29 to T35 need the simulation members listed under "Stage Q changes". The other
tests do not.

"Seed 2 game" means `GameState.new(rng)` with a generator with `seed = 2`. Its
subordinates are listed in `subordinates.md`, T4. The texts of a list entry are
the `text` values of the labels under it, from top to bottom.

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
| 8 | 30 | 45 | `Day 8` | `Imperial Tribute Due: 30 days (45 Materials)` |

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

Each test instantiates `scenes/main.tscn` and calls `start(rng)` with seed 2. No
random event happens in the first five ticks with this seed. "Day" means the
text of the day label. "Message" means the title and text of `%MessageDialog`,
compared whole. The dialog keeps its last title and text after it is closed, so
set both to `""` before a step that must not show a message.

**T24, launch.** `%Tabs` has the titles `Resources`, `Subordinates`, `Tasks` and
`Events Log`, and the first is open. Day is `Day 1`, and the texts of T11 (first
row), T12 (first row), T14, T15 and T17 are shown.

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
  log, four tasks at 0, nobody assigned, `Play`, `Speed: Slow (paused)`, only Slow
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
| Courtier Illyana and Noble Relations | `Assignment Failed`: `Could not assign subordinate to task` |
| Administrator Vex and the audit | the same refusal |

After the third row, and with no tick, the Subordinates tab shows Illyana working
on the audit and the Tasks tab shows the audit assigned to Illyana. The day and
the log do not change in any row.

**T28, walkthrough.** Choose Courtier Illyana and the audit, press Assign, press
Play, then call `_process(2.0)` five times. After each call:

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

**T30, the alert.** After `start`, set `game.resources.materials` to the first
column. Then do four ticks: once with Play and `_process(2.0)` four times, and
once, on a new screen, with four presses of Single Tick.

| Materials at the start | After the fourth tick | Message | Clock controls |
|---|---|---|---|
| 23 | `Day 5`, `Materials: 29` | `Low Materials`: `The Imperial tribute is due in 3 days. It needs 30 Materials, and you have 29.` | `Play`, `Speed: Slow (paused)`, only Slow disabled, both ways |
| 24 | `Day 5`, `Materials: 30` | none | With Play: `Pause`, `Speed: Slow`. By hand: `Play`, `Speed: Slow (paused)`. |

No message is set by the first three ticks. In both rows the tribute line after the
fourth is `[!] Imperial Tribute Due: 3 days (30 Materials)`.

**T31, once per tribute.** Start with 23 Materials. Press Fast, press Play and call
`_process(0.5)` four times: the alert of T30, with `Play` and
`Speed: Fast (paused)`. Clear the message, then:

| Step | Day | Tribute line | Materials | Message |
|---|---|---|---|---|
| `_process(10.0)` | `Day 5` | `[!] Imperial Tribute Due: 3 days (30 Materials)` | 29 | none |
| Assign Courtier Illyana to the audit | `Day 5` | the same | 29 | only the assignment message; clear it |
| Press Play, `_process(0.5)` | `Day 6` | `[!] Imperial Tribute Due: 2 days (30 Materials)` | 31 | none |
| `_process(0.5)` | `Day 7` | `[!] Imperial Tribute Due: 1 day (30 Materials)` | 34 | none |
| `_process(0.5)` | `Day 8` | `Imperial Tribute Due: 30 days (30 Materials)` | 5 | none |

The clock still runs after the last step. Then press Pause, set
`tribute.days_until_due` to 4 and `resources.materials` to 0, and press Single
Tick: the alert appears again, for the next tribute. Its text ends in
`you have 1.`

**T32, game over.** Set `game.resources.materials` to 0 after `start`. Press Single
Tick three times. Choose Courtier Illyana and the audit, and press Assign. Press
Play and call `_process(2.0)`: `Day 5`, and the alert, ending in `you have 6.`
Clear the message, press Play, and call `_process(2.0)` twice: `Day 7`, no message.
Call it once more:

- `Day 8`, `[!] Imperial Tribute Due: 0 days (30 Materials)`, `Materials: 12`,
  `Biologics: 40`, `Minerals: 27`;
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

**T33, blocked controls.** Go on from T32. Choose Administrator Vex and Improve
Mining Operations, which are both free, and clear the message. Then press
Play/Pause, Slow, Normal, Fast, Single Tick and Assign, one at a time, with
`_process(10.0)` after each. After each one, these are all as they were: the day,
the resources, the log, the texts of the Subordinates and Tasks tabs, the clock
controls, `clock.speed`, `clock.running` and `game.rng.state`. No message is set.

**T34, New Game after game over.** Go on from T33.

- Press New Game and emit `canceled`: still `Day 8`, with the same buttons
  disabled.
- Press New Game and emit `confirmed`: `Day 1`, `Materials: 50`, an empty log,
  `Speed: Slow (paused)`, only Slow disabled, and Assign enabled.
- Press Assign: `Assignment`: `Administrator Vex assigned to Improve Mining
  Operations` (one line).
- Press Play and `_process(2.0)`: `Day 2`. Press Single Tick: `Day 3`. Press Fast:
  `Speed: Fast`.

**T35, waiting messages.** Set a dialog's `visible` directly to stand for an open
window. Each row starts with a new screen, 23 Materials and three presses of Single
Tick.

| Steps | Message |
|---|---|
| Set the question `visible`, press Single Tick | none; `Day 5` |
| then hide it, call `show_waiting_message()` | the alert of T30 |
| then clear it, call `show_waiting_message()` | none |
| Press Assign with nothing chosen, set the message dialog `visible`, press Single Tick | still `Assignment`: `Please select both a subordinate and a task`; `Day 5` |
| then hide it, call `show_waiting_message()` | the alert of T30 |
| Set the question `visible`, press Single Tick, hide it, emit `confirmed`, call `show_waiting_message()` | none; `Day 1` |

Rows that begin with "then" go on from the row above.

**By reading the code** (M1). No file in `scripts/ui/`, nor `scripts/main.gd`,
sets a field of a simulation object or calls one of its methods that changes
state, other than the three calls in M1. None of them compares the days left or
the Materials held to decide on the alert or the end of the game: the main screen
asks the two questions in M1, the Tasks tab asks `is_game_over()`, and the clock
controls use only their argument. Nothing in `scripts/sim/` names a file or class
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

**Windows (M15).** Add `scenes/main.tscn` to `root`, call `start` with seed 2, set
Materials to 0 and press Single Tick three times. The next tick brings the alert,
and three more after it bring the end of the game. No step may print an error.

| Check | Steps | Expected |
|---|---|---|
| W1 | Press Assign with nothing chosen, do a tick, press OK. | The assignment message stays until OK; then the alert is visible. After its OK no window is open. |
| W2 | As W1, but close the first with X: `notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)` on the dialog. | The same |
| W3 | Press New Game, do a tick, answer No. Do it again, closing with X. | Only the question is visible, and the day behind it is `Day 5`; then the alert |
| W4 | Press New Game, do a tick, answer Yes. | `Day 1`, no window open, and none later |
| W5 | Go on to `Day 7`, press Play and New Game, let the tick to `Day 8` come, answer No. | Only the question; then the game-over message, once |
| W6 | With a message open, push a mouse click on the New Game button to `root`. Close the message and click again. | Nothing; then the question opens |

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
  close with their buttons. This includes the alert and the game-over message.
- **P6.** In a small window, the Subordinates and Tasks lists scroll to their last
  line.
- **P7.** With more than a screenful of log entries, the newest is visible after
  each tick, and also when the Events Log tab is opened after ticks that happened
  while another tab was open. After scrolling up with the wheel or the bar, the
  text stays still while the clock runs, and the first entry can be reached. Back
  at the end, the view follows again.

- **P8.** Lists do not flicker or show old and new entries together on Fast.

### Walkthrough for a person

Dice pools, needs and resource amounts differ each time, because the generator is
randomized.

1. **Launch.** The screen shows `Day 1`,
   `Imperial Tribute Due: 7 days (30 Materials)`, `Speed: Slow (paused)`, Slow
   disabled, and the Resources tab with 50, 30 and 20.
2. **Press Fast, then Slow.** The indicator says `Speed: Fast (paused)` and then
   `Speed: Slow (paused)`, and the disabled button changes with it. The day does
   not change.
3. **Open Tasks.** There are four tasks at 0.0%. Both boxes are empty.
4. **Assign.** Choose `Courtier Illyana` and `Test Action: Administrative Audit`
   and press Assign. The message says
   `Courtier Illyana assigned to Test Action: Administrative Audit`. Close it. The
   audit now has the line `Assigned to: Courtier Illyana`.
5. **Press Play.** The button now says `Pause`, the indicator says `Speed: Slow`,
   and Slow is disabled.
6. **Watch.** Every 2 seconds the day goes up by one and the audit gains 20.0%. On
   `Day 5` the tribute line gets its `[!]` mark.
7. **After five ticks,** on `Day 6`, the audit leaves the list. Press Pause. If
   you are late and more days pass, the next step still holds.
8. **Open Events Log.** It has the six lines listed in T28, ending with
   `Day 6: Task 'Test Action: Administrative Audit' completed!`. Lines about
   random events may come between or after them.
9. **Open Subordinates.** `Courtier Illyana` no longer has a "Working on" part.
10. **Tribute.** Press Single Tick until `Day 7`: the line says `1 day`. Press it
    again: the tribute is paid and the line says `30 days`.
11. **Read the log.** Assign all three subordinates, press Fast and Play, and open
    Events Log. When the text fills the tab, scroll up: it stays still while the
    day goes on. Scroll to the end: it follows again.
12. **New Game.** While it runs at Fast, press New Game and Yes. It is `Day 1`,
    `Speed: Slow (paused)`, and the log is empty.

**The alert and the end of the game** do not come up in ordinary play with today's
numbers (open question 7). To see them, change `amount` from 30 to 100 in
`scripts/sim/imperial_tribute.gd` on your own copy, and undo it afterwards.

13. **Alert.** Press Play. On `Day 5` the clock pauses and the `Low Materials`
    message names 3 days, 100 Materials and the amount you hold. Close it and
    press Play. It does not come back.
14. **Game over.** On `Day 8` the clock stops and the `Game Over` message appears.
    Close it. Only New Game, the tabs, the lists and the two boxes respond. The
    last line of the log is the missed tribute.
15. **New Game,** then Yes. It is `Day 1`, and all the controls work.
16. **Overlap.** Press Play, then New Game, and leave the question open past
    `Day 5`. The day stops there. Answer No: the `Low Materials` message appears.

## Open questions

Each has a default, so none of them blocks the builder.

1. **Pick from a list, or allow typing?** The prototype's boxes accept typed text.
   Default: pick from the list only.
2. **Should the clock stop while an assignment message or the New Game question is
   open?** The prototype has no code to stop it, but this was read from the code,
   not watched on a real message window. Default: it keeps running.
3. **Should a finished task be cleared from the task box?** Default: no, as in the
   prototype. Assigning it is refused.
4. **Is the plain text in place of emoji acceptable?** Default: `[!]`,
   `(fulfilled)` and `(not fulfilled)`.
5. **Names.** The file, class, method, signal and node names under "Parts that
   can be built separately" are this spec's choice. Default: use them as written.
6. **Should New Game go back to Slow, or keep the last speed?** The decision says
   that a new game starts with Slow chosen, which is read here as covering New
   Game as well as launch. Default: back to Slow.
7. **Should the alert and the end of the game be reachable now?** In 1,000
   simulated games of 187 ticks, with nobody assigned, neither ever happened: 50
   Materials at the start and about 2 more each day are more than the tribute
   takes. Default: leave the numbers alone, because Stage Q rules out balance
   changes.
8. **Is a disabled button the right mark for the chosen speed while paused?**
   Default: yes, the same as while running.
9. **Are the texts of the two new messages right?** Default: as in M13 and M14.
10. **Should a message wait while another window is open?** Default: yes, and it is
    thrown away if New Game is confirmed first (M15). A player who answers Yes
    then never sees that the old game had ended.
