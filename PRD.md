# FeelingPeckish — Product requirements

Status: v1.3.0 (2026-12-15) adds four themed phrase lists (section 5) and
stays quiet on flight paths and in battlegrounds (sections 3.2, 3.3).
v1.2.1 and v1.2.2 make the minimap button
work with button-bar addons (section 3.9). v1.2.0 added that button.
v1.1.0 added the short command `/peck` (section 3.6).
v1.0.0, the first CurseForge release: one message per
falloff, also in combat (section 3.1), and `/peckish test` (3.6). v0.3.0
noticed Well Fed running out in combat; v0.2.0 added the settings window
(sections 3.2, 3.3, 3.6 to 3.8). See section 4.3 for in-game testing.

## 1. What it is

A tiny joke addon for World of Warcraft: Forever. When your food buff
("Well Fed") falls off, it prints a silly message in your own chat frame. If
you still have not eaten a minute later, it nags you once more. The reminder
is configurable in one small settings window: how often, how many times, or
until you eat. That is all.

Target client: WoW Forever (`_forever_` install, Interface 16001, modern
retail API such as `C_UnitAuras` and `C_Timer`). Lua 5.1.

## 2. Goals and non-goals

Goals
- Notice the moment Well Fed falls off and say something funny about it.
- Remind the player if they still have not eaten. By default: once, 60
  seconds later. The player can change the interval and the count, or repeat
  until they eat.
- Stay out of the way: one small settings window, a minimap button that
  opens it (and can be hidden), and nothing else. No messages when it would
  be silly or annoying.
- Every rule that decides when the addon speaks is a toggle or slider in that
  window. The defaults behave exactly like v0.1.0.
- Settings, including the on/off switch, survive `/reload` and logout.

Non-goals
- Sending anything to a chat channel. No `/s`, `/e`, party, raid, guild or
  whisper. Messages go only to the player's own chat frame. Addons cannot
  auto-post to say or yell outside instances anyway, and the joke is for the
  player, not their neighbours.
- An Interface options entry, profiles, or any window other than the one
  settings window. (The minimap button of section 3.9 only opens that
  window.)
- Editing the phrases or changing the message colour.
- Libraries or dependencies (no Ace, no LibStub).
- Telling the player which food to eat, or tracking other buffs.

## 3. Behaviour

### 3.1 Detecting the food buff

- The player "has the buff" when any helpful aura on unit `player` is named
  exactly `Well Fed`.
- Listen to `UNIT_AURA` for unit `"player"` only. On each event, one frame
  later (`C_Timer.After(0)`, so the dead state has settled after a death and
  a burst of events is handled once), rescan the player's helpful buffs and
  compare with the last known state.
- Only the transition **had it -> lost it** triggers a falloff. Logging in,
  `/reload` or zoning without the buff never prints anything.
- On `PLAYER_ENTERING_WORLD` (login, `/reload` and every loading screen)
  record the current state as the starting point without printing. If buffs
  cannot be read at that moment, the state stays unknown and the next
  readable check sets the starting point.
- On `PLAYER_LEAVING_WORLD` forget the state, so a loading screen that
  briefly reports no buffs only sets a new baseline.
- Buffs are read with `C_UnitAuras.GetAuraDataByIndex`, falling back to
  `UnitBuff` if the client lacks it. Newer clients can hide auras as "secret"
  (possible in combat): `GetAuraDataByIndex` then raises an error for addon
  code, or an aura name is a secret value (`issecretvalue`). Either way the
  error is caught (no error popup), the state is unknown and nothing is
  decided until the next readable change. Only that "secret" error is caught:
  any other error still raises, so a real bug shows up instead of the addon
  silently going quiet.
- **Running out in combat.** Whenever buffs can be read, remember when Well
  Fed runs out (its `expirationTime`), and set a timer for just after that
  moment. If buffs are hidden when that time has passed, Well Fed is taken
  to be gone, but nothing is printed yet: the player can't eat in combat, and
  the message is owed at the next readable check. (Up to v0.3.0 a message
  was printed here as well, so a fight that ended soon after gave two
  messages in a row.)
- **Combat ends** (`PLAYER_REGEN_ENABLED`): check buffs again. If they are
  still hidden, retry once a second up to 5 times, then wait for the next
  aura change. At the first readable check after Well Fed ran out while
  hidden:
  - still no Well Fed and the addon is on: print
    `Fight's over, no more Well Fed: <phrase>` (unless suppressed) and, with
    `remindersOn`, start the reminder series from now. This is the falloff
    message, not a reminder, and does not count toward `reminderCount`. If
    the player is still in combat at that check (`InCombatLockdown()`), the
    message is the plain `<phrase>` instead, from the falloff's list (the
    combat lines say the fight is over).
  - Well Fed is there after all: print nothing.
- **One message per falloff.** Every falloff prints at most one falloff
  message: either the plain one or the "Fight's over" one, never both.
- If Well Fed disappears early in a fight (death, cancelled), the addon
  can't tell until combat ends; then it is a normal falloff: one message and
  the series starts from that moment.
- The scan reads at most 255 buffs; if it finds no end by then, the state is
  unknown. A buff without a name does not end the scan.
- v1 limitation: matching is by English name, so non-English clients will not
  detect the buff. A later version may match by spell ID list or icon.

### 3.2 Suppression

A message (falloff or reminder) is skipped when any of these is true at the
moment it would print. The quiet rules are toggles (section 3.7), all on by
default:

| Condition | API | Setting | Reason |
|-----------|-----|---------|--------|
| Addon is off | `FeelingPeckishDB.enabled == false` | `enabled` | Player asked for quiet |
| Dead or ghost | `UnitIsDeadOrGhost("player")` | `quietWhenDead` | Buffs drop on death; not funny |
| Resting | `IsResting()` | `quietWhenResting` | In a city or inn you are probably about to eat |
| In a battleground | `select(2, IsInInstance()) == "pvp"` | `quietInBattleground` | Busy fighting; the falloff message is skipped, the series still starts |

A quiet toggle that is unticked removes that row: the message prints even
while dead (or resting, or in a battleground).

Flight paths are not in this table: a falloff on a flight path prints as
normal. Only reminders are held there (section 3.3), when `quietOnTaxi`
(`UnitOnTaxi("player")`) is on. Battlegrounds also hold reminders (3.3).

### 3.3 Reminders

Reminders form a series. With the default settings the series is one
reminder 60 seconds after the falloff, exactly as in v0.1.0.

- On a falloff (buff lost while the addon is on and `remindersOn`), start a
  series: the first reminder is due `reminderInterval` seconds later, using
  `C_Timer.NewTimer`, **even if the falloff message itself was suppressed**
  for being dead, resting or in a battleground. Each reminder checks the
  conditions when it comes due, so a player who dies, releases and runs out
  of town without eating still gets nagged.
- Each time a reminder comes due:
  - If the player has Well Fed again, the series ends silently.
  - Otherwise, if no suppression applies, print `Still peckish: <phrase>`.
    If one applies, skip the message silently.
  - Either way it counts toward `reminderCount`. A skipped reminder is not
    made up later. (With one reminder, that is v0.1.0: one skipped reminder
    means no reminder.)
  - If `remindUntilFed` is on, or fewer than `reminderCount` reminders have
    come due, schedule the next one `reminderInterval` seconds later.
    Otherwise the series ends.
  - If the buff state cannot be read at that moment (hidden "secret" auras,
    e.g. in combat), the reminder is held, not counted, and comes due as
    above at the first readable check (normally when combat ends).
- Cancel the series when the buff comes back, when the addon is turned off
  (by command or by Accept), when a new falloff restarts it, or when Accept
  turns `remindersOn` off. Only one series and one timer exist at a time.
- **Holds.** A reminder that comes due is held, not counted and not printed,
  for the first of these reasons that applies:
  - `combat`: buffs cannot be read (see above).
  - `taxi`: the player is on a flight path and `quietOnTaxi` is on.
  - `battleground`: the player is in a battleground and
    `quietInBattleground` is on.
  - `resting`: only for a reminder already held for a flight or a
    battleground, while the player is resting and `quietWhenResting` is on.
    Resting alone never holds a reminder (it is counted and skipped, as
    above), and a reminder held only for combat does not wait through a city.
  At most one reminder is held, so a long flight gives one message on
  landing, not a burst. The series records the latest reason it was held
  for, and that reason picks the phrase list (section 3.4).
- **Releases.** A held reminder is tried again, with the current state, at:
  - a readable aura check (combat ends, as above);
  - `PLAYER_CONTROL_GAINED` (landing), retried once a second, up to 5 times,
    while still held for the flight (a reminder that comes due and is held
    for the flight during those retries keeps them going);
  - `PLAYER_ENTERING_WORLD` (a loading screen ends, for example leaving a
    battleground);
  - `PLAYER_UPDATE_RESTING` (leaving a city or inn);
  - Accept in the settings window.
  If a reason still applies (or a new one does), it stays held. Otherwise it
  is counted, and printed unless a quiet rule such as dead applies, and the
  series goes on at the normal interval. If
  the player has Well Fed again, the held reminder is dropped silently.
- A falloff in a battleground (with the box ticked) prints nothing but still
  starts the series. If no reminder came due inside, nothing prints on
  leaving, and the first reminder comes at its normal time. The falloff
  message is never made up afterwards; the reminder is the catch-up.
- Nothing here starts a series by itself: landing, leaving a battleground or
  entering a raid only change when, or in which flavour, a message already
  owed is printed.
- Accept while a series is running (section 3.8): the pending reminder keeps
  its time. Later reminders use the new interval, count and until-fed
  settings. If the new count is already used up, the series ends after the
  pending reminder. Accept turning the addon or reminders off cancels the
  series.
- Loading screens, login and `/reload` only set a baseline and never start a
  series. A `/reload` drops any running series.

### 3.4 Messages

- Printed with `DEFAULT_CHAT_FRAME:AddMessage`, prefixed with a coloured tag,
  e.g. `|cffffa500FeelingPeckish:|r <phrase>`.
- Falloff: `FeelingPeckish: <phrase>`.
- Reminder: `FeelingPeckish: Still peckish: <phrase>`.
- Falloff while buffs were hidden in combat (section 3.1), printed when the
  fight ends: `FeelingPeckish: Fight's over, no more Well Fed: <phrase>`.
- Phrases come from four lists matched to the moment (section 5, about 225
  lines in all), chosen at random. Each list has its own picker, so no list
  repeats a phrase twice in a row. The moment wins over the place:

| Message | List | Prefix |
|---------|------|--------|
| Falloff in a raid, not in combat | `raid` | none |
| Falloff anywhere else, not in combat | `general` | none |
| Falloff that happened in combat, printed after | `combat` | `Fight's over, no more Well Fed: ` |
| Falloff that happened in combat, read while still in combat | `raid` in a raid, else `general` | none |
| Reminder released on landing (latest hold reason: flight) | `flight` | `Still peckish: ` |
| Reminder in a raid | `raid` | `Still peckish: ` |
| Any other reminder (including one released after a battleground or a city) | `general` | `Still peckish: ` |
| `/peckish test` | `general` | none |

A raid is an instance of type `raid` (`select(2, IsInInstance())`).

### 3.5 Loaded message

Once per login or `/reload` (`PLAYER_LOGIN`, not every loading screen), print
one line so the player knows the addon is running, with the version from the
`.toc` and the current state:

- On: `FeelingPeckish: loaded v0.1.0. Snack alerts are on. /peckish off to mute.`
- Off: `FeelingPeckish: loaded v0.1.0. Snack alerts are off. /peckish on to arm them.`

It prints even when the addon is off. In a dev build the version is the
commit hash.

### 3.6 Commands

| Command | Effect | Confirmation printed |
|---------|--------|----------------------|
| `/peckish on` | Enable, save | `FeelingPeckish: on. Snack alerts armed.` |
| `/peckish off` | Disable, save, cancel any running reminder series | `FeelingPeckish: off. Starve in peace.` |
| `/peckish` (empty or only spaces) | Open the settings window, or close it if it is open | None |
| `/peckish test` | Nothing changes | A sample falloff message, `FeelingPeckish: <phrase>`, printed even when the addon is off or a quiet rule applies |
| anything else | Nothing changes | `FeelingPeckish: <on or off>. /peckish (or /peck) opens settings. Also: /peckish on, /peckish off, /peckish test` |

`/peck` is a short form of `/peckish` and takes the same arguments
(`/peck`, `/peck on`, `/peck off`, `/peck test`).
Arguments are trimmed and case-insensitive. If the settings window is open
when `/peckish on` or `/peckish off` runs, its "Snack alerts on" box updates
to match.

### 3.7 Saved settings

SavedVariables: `FeelingPeckishDB`. Defaults reproduce v0.1.0.

| Key | Type | Default | Valid |
|-----|------|---------|-------|
| `enabled` | boolean | `true` | |
| `quietWhenDead` | boolean | `true` | |
| `quietWhenResting` | boolean | `true` | |
| `quietOnTaxi` | boolean | `true` | |
| `quietInBattleground` | boolean | `true` | |
| `remindersOn` | boolean | `true` | |
| `reminderInterval` | number (seconds) | `60` | 30 to 600, multiple of 30 |
| `reminderCount` | number | `1` | 1 to 10, whole number |
| `remindUntilFed` | boolean | `false` | |
| `minimapButton` | boolean | `true` | |
| `minimapAngle` | number (degrees) | `215` | 0 to 359, whole number |

On `ADDON_LOADED` for this addon every field is normalised:

- Missing or invalid (wrong type) falls back to the default.
- A number is clamped to its range, then rounded to the nearest valid step
  (ties round up).
- A non-number, or NaN, falls back to the default.
- Unknown extra keys are left alone.

Settings change only when the player presses Accept (section 3.8) or runs
`/peckish on` or `/peckish off`. The one exception is `minimapAngle`, which
changes as the player drags the minimap button (section 3.9).

### 3.8 Settings window

Opened by `/peckish`. Built plain (`CreateFrame` and Blizzard templates, no
libraries), on first open. Top to bottom:

- Title "FeelingPeckish" and a close box.
- Tick box **Snack alerts on** (`enabled`).
- Header **Stay quiet while**: tick boxes **Dead or a ghost**
  (`quietWhenDead`), **Resting (city or inn)** (`quietWhenResting`),
  **On a flight path** (`quietOnTaxi`) and **In a battleground**
  (`quietInBattleground`). The window is 462 high.
- Header **Reminders**:
  - Tick box **Send reminders** (`remindersOn`).
  - Slider **Every**: 30 s to 10 min in 30 s steps, shown as "30 s",
    "1 min", "2 min 30 s".
  - Slider **How many**: 1 to 10.
  - Tick box **Keep reminding until I eat** (`remindUntilFed`). When ticked,
    the "How many" slider is greyed out and disabled.
  - When "Send reminders" is unticked, both sliders and the "until I eat" box
    are greyed out and disabled.
- Header **Minimap**: tick box **Show the minimap button**
  (`minimapButton`).
- Buttons **Accept** and **Close**, bottom right.

Behaviour:

- Opening loads the saved settings into the controls. Edits are a draft.
  Nothing changes until **Accept**. The draft holds only the settings the
  window has a control for, so Accept never undoes a drag of the minimap
  button made while the window was open.
- **Accept** saves the draft to `FeelingPeckishDB`, applies it and closes the
  window. Series rules are in section 3.3.
- **Close**, the close box and Escape (the frame is in `UISpecialFrames`)
  discard the draft and close without asking.
- It looks like a standard game dialog, is movable by dragging and is
  clamped to the screen. Its position is not saved.
- It can be opened in combat: it uses only plain frames and no protected API.

### 3.9 Minimap button

For players who would rather click than type a command.

- A small round button on the edge of the minimap, in the usual minimap
  button style, showing the game's own roast turkey icon
  (`Interface\Icons\INV_Thanksgiving_Turkey`, the Slow-Roasted Turkey).
  Built plain: game textures only, no library.
- **Click** (left or right): opens the settings window, or closes it if it
  is open. Exactly what `/peckish` does.
- **Drag** (left button): the button follows the cursor around the edge of
  the minimap. Its place is `minimapAngle`, saved as it moves, so it is kept
  across `/reload` and logout. Default: lower left (215 degrees, counted
  counter-clockwise from east). The edge is taken to be a circle of the
  minimap's half width plus 5; square minimaps from other addons are not
  catered for.
- **Tooltip**: "FeelingPeckish", "Click to open the settings.", "Drag to
  move this button." The drag line is left out when the button's parent is
  no longer the minimap, that is, when a button-bar addon has taken it.
- Shown by default. **Show the minimap button** in the settings window
  hides or shows it on Accept. When hidden, `/peckish` still opens the
  window, so the tick box can always be reached.
- It is shown even when the addon is off (`enabled == false`): it is the
  way to turn it back on.
- Created at `PLAYER_LOGIN`, and only if it is to be shown.
- **Button-bar addons.** The frame has the global name
  `FeelingPeckishMinimapButton` and its icon texture is in `button.icon`, so
  addons that gather minimap buttons into a bar or bag (for example
  MinimapButtonButton, which collects named children of the minimap whose
  name contains `MinimapButton`) pick it up like any other. Once such an
  addon has taken the button, where it sits and whether it can be dragged
  are that addon's business; a click still opens the settings window.

## 4. Engineering

### 4.1 File layout

| File | Role |
|------|------|
| `FeelingPeckish.toc` | Interface 16001, `## SavedVariables: FeelingPeckishDB`, an addon-list icon from the game's own icons (`IconTexture`), loads the files below in order |
| `src/Phrases.lua` | The four phrase lists and the no-repeat random picker. Pure; the random source is injectable for tests |
| `src/Core.lua` | Pure logic. Settings defaults and normalisation, the quiet rules, the reminder-series decisions (arm on falloff; print, repeat or stop when a reminder is due), control greying, interval text and `/peckish` argument parsing. No WoW API calls |
| `src/Options.lua` | Game code: the settings window. Builds it on first open, holds the draft, calls `ns.applySettings` on Accept. Loaded after `Core.lua`, before `Init.lua` |
| `src/MinimapButton.lua` | Game code: the minimap button. Loaded after `Options.lua`, before `Init.lua`. The position maths (`minimapOffset`, `minimapAngle`) is in `Core.lua` |
| `src/Init.lua` | Thin glue: event frame (`ADDON_LOADED`, `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `PLAYER_LEAVING_WORLD`, `PLAYER_REGEN_ENABLED`, `PLAYER_CONTROL_GAINED`, `PLAYER_UPDATE_RESTING`, `UNIT_AURA`), `C_Timer`, slash command, SavedVariables, printing |
| `spec/` | busted tests for `Phrases` and `Core` |

Load order in the `.toc`: `Phrases`, `Core`, `Options`, `MinimapButton`,
`Init`.

Every file starts with `local addonName, ns = ...` (or `local _, ns = ...`)
and shares through `ns`. No globals except `FeelingPeckishDB`, the
`SLASH_FEELINGPECKISH1`, `SLASH_FEELINGPECKISH2` and
`SlashCmdList.FEELINGPECKISH` globals the slash command needs, and the frame names
`FeelingPeckishOptionsFrame` (settings window) and
`FeelingPeckishMinimapButton` (minimap button). (Named Blizzard templates also create child
globals with that prefix, such as the frame's close button.)

### 4.2 Tooling and release

- luacheck and busted, run in CI on GitHub Actions for every push and PR.
- `scripts/build.sh` runs the BigWigsMods packager, writes the zip to
  `.release/`, and installs into
  `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\FeelingPeckish`.
- Releases: push a `v*` tag; the Release workflow attaches the zip to a GitHub
  release. Once the `.toc` has `## X-Curse-Project-ID` and the repo has a
  `CF_API_KEY` secret, the same run uploads the zip to CurseForge
  (`docs/curseforge/README.md`).
- Repo: github.com/ChrisMiho/FeelingPeckish (public, MIT).

### 4.3 What only a human can test in game

1. Eat food, get Well Fed, then right-click the buff off (fastest) or wait it
   out: a falloff message appears in your chat frame only.
2. With default settings, stay unfed for 60 s: exactly one `Still peckish:`
   reminder, and no more after it.
3. Lose the buff, eat again within 60 s: no reminder.
4. With default settings, lose the buff in a city or inn: no falloff message;
   leave town before 60 s is up and the reminder appears; stay and it does not.
5. With default settings, die with the buff: no message; still dead or a
   ghost at 60 s: no reminder.
6. `/reload` or log in without the buff: nothing prints.
7. `/peckish off`, `/reload`, lose the buff: silent. `/peckish on` restores it.
8. `/peckish off` while a reminder is pending: the reminder never fires.
9. Watch several falloffs: no phrase repeats back-to-back.
10. Log in or `/reload`: one `loaded` line with the version and on/off state;
    zoning through a loading screen does not print it again.
11. `/peckish` opens the window with the v0.1.0 defaults. Escape, the close
    box and Close discard changes. Accept saves and closes.
12. Untick "Resting", Accept, lose Well Fed in a city: the message prints.
13. Set the interval to 30 s and the count to 3, Accept: three reminders 30 s
    apart, then silence.
14. Tick "Keep reminding until I eat": reminders keep coming until you eat,
    then stop.
15. Untick "Send reminders": only the falloff message prints.
16. `/reload`: all settings are kept. `/peckish off` with the window open
    unticks "Snack alerts on".
17. Let Well Fed run out during a fight (check its time left first):
    nothing prints during the fight. When combat ends, one
    `Fight's over, no more Well Fed:` message prints, and with defaults one
    reminder follows 60 s after that. No second message at the end of the
    fight, however long or short the fight was.
18. Lose Well Fed out of combat, then be in a fight when the 60 s reminder is
    due: no reminder during the fight; it prints as soon as combat ends.
19. Die with Well Fed in a fight (quiet when dead off): one normal falloff
    message when combat ends, no "Fight's over" line.
20. `/peckish test` prints one sample message, also with `/peckish off` and
    while resting. `/peckish banana` prints the on/off state and the usage
    line.
21. The addon list (character select > AddOns) shows a roast turkey icon
    next to FeelingPeckish. A question mark or no icon is harmless; report
    it.
22. With "Send reminders" unticked, let Well Fed run out during a fight: the
    one `Fight's over` message still prints when combat ends, and no
    reminder follows.
23. `/peck` opens the settings window, and `/peck test`, `/peck off` and
    `/peck on` behave exactly like their `/peckish` forms.
24. A round button with a roast turkey sits at the lower left of the
    minimap. Hovering shows the three-line tooltip. A click opens the
    settings window and another click closes it.
25. Drag the button: it slides around the minimap's edge and stays where
    you let go. `/reload`: it is still there. Dragging does not open the
    window.
26. Open the window, drag the button somewhere else, press Accept: the
    button stays where you dragged it.
27. Untick "Show the minimap button", Accept: the button disappears, and is
    still gone after `/reload`. `/peckish`, tick it, Accept: it is back in
    the same place.
28. `/peckish off`: the button stays, and still opens the window.
29. With a button-bar addon such as MinimapButtonButton installed: after
    `/reload` the turkey is in its bar with the other buttons, not on the
    minimap, and clicking it there opens the settings window. Its tooltip
    there has two lines, without "Drag to move this button."
30. Fly a long flight path with a 30 s interval after Well Fed runs out:
    nothing in the air, one `Still peckish:` on landing (a flight line),
    then reminders resume.
31. Well Fed runs out mid-flight: the falloff message prints in the air.
32. Untick "On a flight path", Accept: reminders print in the air.
33. Well Fed runs out in a battleground: nothing inside. After leaving, one
    reminder (if one came due inside), then normal reminders.
34. Untick "In a battleground", Accept: messages print inside as anywhere
    else.
35. In Onyxia's Lair (or any raid), let Well Fed run out while out of combat: a
    raid-flavoured message.
36. Let Well Fed run out, then fly to a city with a 30 s interval: nothing in
    the air, nothing in the city; one `Still peckish:` (general flavour) on
    walking out of the city.
37. Log in without Well Fed, fly, land, enter and leave a battleground:
    nothing is ever printed.

## 5. Phrases

The phrases live only in `src/Phrases.lua`, in four lists under
`Phrases.lists`. The list notes below say when each is used. Each list
has its own picker, so no list repeats a phrase back-to-back. Sizes are
targets, not exact counts: add or cut phrases freely, keeping each list
non-empty and free of duplicates. A phrase may appear in more than one list.

- **`general`** (about 75): Well Fed ran out in the world, most reminders
  (after `Still peckish: `) and `/peckish test`. Lines must read fine alone and
  after that prefix. Includes a few "there goes your bonus XP" jokes (Well Fed
  gives bonus XP from kills in Forever).
- **`combat`** (about 50): printed after `Fight's over, no more Well Fed: ` when
  Well Fed ran out mid-fight. Lean shorter, since the prefix is long.
- **`flight`** (about 50): printed after `Still peckish: ` the moment the
  player lands from a flight path. Faction-neutral words: "the flight master",
  "your ride", "the bird".
- **`raid`** (about 50): Well Fed ran out in a raid (Onyxia's Lair, Hyjal
  Summit, The Barrow Deeps), and reminders in a raid after `Still peckish: `.
  Raid life: DKP, the raid leader, wipes, repair bills, consumables,
  attunement, trash, loot council. At most two or three "that raid is coming,
  not here yet" jokes.

Rules for every phrase:

- At most 70 characters, not counting the coloured tag or any prefix (tested).
- Reads well after its prefix where it has one.
- Silly, warm, PG, one chat line. No faction-specific jokes, nothing profane,
  no real people, no song lyrics or long quotes from other works.
- Only references that exist in WoW Forever (see the design spec
  `docs/superpowers/specs/2026-12-15-themed-phrases-and-quiet-places-design.md`,
  "Forever flavour"). No food-buff stat numbers apart from the confirmed
  +5% XP. Do not name bosses of the new
  raids, and do not treat raids that are not in the game yet as live.
- Banned (post-vanilla, tested case-insensitively): Fish Feast, pandaren,
  arenas, flying mounts, Northrend, Shattrath, "not prepared", Bonestorm,
  Mag'har. Also avoid "Merely a setback" and anything from later expansions.

## 6. Roadmap

| Version | Adds |
|---------|------|
| v0.1.0 | The original behaviour: one on/off switch and a single reminder after 60 s |
| v0.2.0 | Settings window, quiet toggles, repeating reminders |
| v0.2.1 | Fix: no Lua error when buffs are hidden ("secret") in combat |
| v0.3.0 | Well Fed running out in combat is noticed: message in combat and again when it ends; reminders due in combat wait for it to end |
| v1.0.0 | First CurseForge release. One message per falloff (no message mid-fight), `/peckish test`, addon-list icon |
| v1.1.0 | `/peck` as a short form of `/peckish` |
| v1.2.0 | Minimap button that opens the settings window |
| v1.2.1 | Fix: the minimap button has a name, so button-bar addons collect it |
| v1.2.2 | Fix: no "Drag to move" tooltip line while a button-bar addon holds the button |
| v1.3.0 | Four themed phrase lists (general, after combat, after a flight, raid); quiet on flight paths and in battlegrounds |

Later ideas (not committed)
- Match Well Fed by spell ID or icon so non-English clients work.
- An optional sound with the falloff message.
- Seasonal phrase packs.
