# Themed phrases and quiet places Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Four phrase lists matched to the moment (general, after combat, after a flight, raid) and two new quiet settings (flight paths, battlegrounds) that hold reminders instead of skipping them.

**Architecture:** All decisions stay pure in `src/Core.lua`: the state table gains `onTaxi`, `inBattleground` and `inRaid`; `Core.reminderDue` learns more reasons to hold and records the latest one on the series; a new `Core.listFor` picks the phrase list. `src/Init.lua` only reads those facts from the game, releases a held reminder on landing, on a loading screen ending and on leaving a resting area, and prints from the list Core names. `src/Phrases.lua` holds the four lists.

**Tech Stack:** Lua 5.1, WoW Forever client API (Interface 16001), busted, luacheck.

**Spec:** `docs/superpowers/specs/2026-12-15-themed-phrases-and-quiet-places-design.md`

## Global Constraints

- Project rules in `CLAUDE.md` apply: pure logic in Core/Phrases with busted tests through `LoadAddonFile`; game calls only in `Init.lua` / `Options.lua`; every WoW API used goes in `read_globals` in `.luacheckrc`; messages only to `DEFAULT_CHAT_FRAME`; tabs for indentation; no libraries.
- Nothing ever starts without a falloff of a Well Fed the addon saw: landing, loading screens, leaving a city or battleground only release a reminder already held by a running series.
- New settings: `quietOnTaxi = true`, `quietInBattleground = true`; labels **On a flight path**, **In a battleground**, under **Stay quiet while**, after the two existing boxes.
- List keys and target sizes: `general` 75, `combat` 50, `flight` 50, `raid` 50. Targets only; tests check non-empty, unique, each phrase 1–70 characters (phrase alone, no tag or prefix).
- Phrases reference only things in WoW Forever (spec, "Forever flavour"). Banned: Fish Feast, pandaren, arena, flying mounts, Northrend, Shattrath, "not prepared", Bonestorm, Mag'har. No faction-specific jokes, nothing profane. The original raids may appear only as "not here yet" jokes (two or three, raid list).
- Prefixes unchanged: reminders `Still peckish: `, after combat `Fight's over, no more Well Fed: ` (only when out of combat, as today).
- Lint and tests must pass: `luacheck .` and `busted`.

## Review Focus

1. Logging in, zoning, landing or leaving a battleground with no running series must print nothing. (Task 4: release is a no-op without a series; Task 2 test "holds and releases only a series").
2. Landing in a city with a reminder held for the flight: it keeps waiting, then prints from `general` on leaving the city, not from `flight`. (Task 2 test.)
3. A reminder coming due in a city with nothing held is counted and skipped, as before; resting alone never starts a hold. (Task 2 test.)
4. Eating, or turning the addon or reminders off, while a reminder is held: the series ends silently and the hold reason is cleared. (Task 2 test.)
5. Saved settings from 1.2.x (no new keys) load with both new quiet settings on. (Task 1 test.)

---

### Task 1: New settings and battleground silence for the falloff

**Files:**
- Modify: `src/Core.lua` (`Core.DEFAULTS`, `Core.canSpeak`)
- Test: `spec/Core_spec.lua`

**Interfaces:**
- Produces: `Core.DEFAULTS.quietOnTaxi`, `Core.DEFAULTS.quietInBattleground` (both `true`). State tables now may carry `onTaxi`, `inBattleground`, `inRaid` (booleans; missing = false). `Core.canSpeak(state, settings)` is also false when `state.inBattleground and settings.quietInBattleground`. `onTaxi` does **not** affect `canSpeak` (a falloff in the air prints).

- [ ] **Step 1: Write the failing tests** in `spec/Core_spec.lua`:
  - `normalizeSettings` "fills the new quiet settings for 1.2.x saves": `Core.normalizeSettings({ enabled = true })` gives `quietOnTaxi == true` and `quietInBattleground == true`; a saved `false` stays `false`.
  - `canSpeak` "is quiet in a battleground when asked": false for `state({ inBattleground = true })` with defaults; true with `quietInBattleground = false`.
  - `canSpeak` "still speaks on a flight path": true for `state({ onTaxi = true })` with defaults.
  - `onAuraChange` "arms but stays quiet when Well Fed runs out in a battleground": tracker had the buff, state `{ hasBuff = false, inBattleground = true }` → `announce == false`, `arm == true`.
- [ ] **Step 2: Run `busted spec/Core_spec.lua`.** Expected: the new tests fail.
- [ ] **Step 3: Add the two defaults and the battleground clause to `Core.canSpeak`.** Update the `state:` comment on `canSpeak` and `onAuraChange` to list the new fields.
- [ ] **Step 4: Run `busted` and `luacheck .`.** Expected: all pass.
- [ ] **Step 5: Commit** `src/Core.lua spec/Core_spec.lua`: "Core: quiet-on-flight and quiet-in-battleground settings".

### Task 2: Hold reasons and which list a message uses

**Files:**
- Modify: `src/Core.lua` (`Core.newSeries`, `Core.reminderDue`, new `Core.listFor`)
- Test: `spec/Core_spec.lua`

**Interfaces:**
- Consumes: Task 1's settings and state fields.
- Produces:
  - `Core.newSeries()` → `{ due = 0, heldFor = nil }`.
  - `Core.reminderDue(series, state, settings)` → one of
    - `{ print = false, again = false }` (fed again, or addon/reminders off; also clears `series.heldFor`),
    - `{ print = false, again = false, hold = true }` (held, not counted; sets `series.heldFor` to the reason),
    - `{ print = bool, again = bool, list = <key> }` (counted; `list` is set when `print` is true; clears `series.heldFor`).
  - Hold reasons, checked in this order, first match wins for *this* call, and the series keeps the latest one: `"combat"` (`state.hasBuff == nil`), `"taxi"` (`state.onTaxi and settings.quietOnTaxi`), `"battleground"` (`state.inBattleground and settings.quietInBattleground`), `"resting"` (only when `series.heldFor ~= nil`, `state.resting` and `settings.quietWhenResting`).
  - `Core.listFor(moment, state, heldFor)` → `"general" | "combat" | "flight" | "raid"`. `moment` is `"falloff"`, `"afterCombat"` or `"reminder"`. Rules: `afterCombat` → `"combat"`; `reminder` with `heldFor == "taxi"` → `"flight"`; otherwise `"raid"` when `state.inRaid`, else `"general"`.

- [ ] **Step 1: Write the failing tests** in the `reminderDue` describe (keep every existing test passing; the one asserting `{ print = true, again = false }` now also gets `list = "general"`, so update those expectations):
  - "holds on a flight path without counting, then uses the flight list": `state({ onTaxi = true })` → hold, `due == 0`, `heldFor == "taxi"`; then `state()` → `{ print = true, again = false, list = "flight" }`, `due == 1`, `heldFor == nil`.
  - "prints in the air when quietOnTaxi is off": `state({ onTaxi = true })`, `settings({ quietOnTaxi = false })` → `print = true`, `list = "general"`.
  - "holds in a battleground, then uses the general list": `inBattleground` → hold `"battleground"`; then `state()` → `list = "general"`.
  - "keeps a held reminder waiting while resting, then general" (Review Focus 2): taxi hold; then `state({ resting = true })` → hold, `heldFor == "resting"`; then `state()` → `list = "general"`.
  - "a later flight wins over the city": taxi → resting → taxi holds; then `state()` → `list = "flight"`.
  - "resting alone never starts a hold" (Review Focus 3): fresh series, `state({ resting = true })` → `print == false`, `hold == nil`, `list == nil`, `due == 1`, `heldFor == nil`.
  - "holds and releases only a series" (Review Focus 1): covered in Init by the `if not series` guard; here assert `Core.newSeries().heldFor == nil`.
  - "eating or switching off while held ends it and forgets the reason" (Review Focus 4): taxi hold, then `state({ hasBuff = true })` → `{ print = false, again = false }`, `heldFor == nil`; same with `settings({ enabled = false })` and `settings({ remindersOn = false })`.
  - "in a raid uses the raid list": `state({ inRaid = true })` → `list = "raid"`.
  - New `describe("listFor")`: falloff in raid → `"raid"`; falloff elsewhere → `"general"`; afterCombat in raid → `"combat"`; reminder with heldFor `"taxi"` in raid → `"flight"`; reminder heldFor `"resting"` → `"general"`; reminder heldFor `"combat"` in raid → `"raid"`.
- [ ] **Step 2: Run `busted spec/Core_spec.lua`.** Expected: new tests fail.
- [ ] **Step 3: Implement `Core.listFor` and extend `Core.newSeries` / `Core.reminderDue`** as in Interfaces. Update the comment above `reminderDue` to describe the reasons and that `heldFor` is the latest one.
- [ ] **Step 4: Run `busted` and `luacheck .`.** Expected: all pass.
- [ ] **Step 5: Commit** `src/Core.lua spec/Core_spec.lua`: "Core: hold reminders on flights and in battlegrounds; pick the phrase list".

### Task 3: The four phrase lists

**Files:**
- Modify: `src/Phrases.lua` (replace `Phrases.list` with `Phrases.lists`)
- Modify: `PRD.md` section 5 (describe the lists; stop copying phrases)
- Test: `spec/Phrases_spec.lua`

**Interfaces:**
- Produces: `Phrases.lists = { general = {...}, combat = {...}, flight = {...}, raid = {...} }`. `Phrases.newPicker(rand, list)` unchanged except its default `list` becomes `Phrases.lists.general`. `Phrases.list` is removed.

- [ ] **Step 1: Rewrite the list tests** in `spec/Phrases_spec.lua`:
  - "has the four lists": keys exactly `general`, `combat`, `flight`, `raid`.
  - For each list, "is non-empty, unique and short": each entry a string, 1–70 characters, no duplicates within the list.
  - "mentions nothing that isn't in Forever": no phrase in any list contains (case-insensitive) `fish feast`, `pandaren`, `arena`, `flying mount`, `northrend`, `shattrath`, `not prepared`, `bonestorm`, `mag'har`.
  - "PRD.md section 5 names every list key": the section text contains each of the four keys.
  - Remove "matches the list in PRD.md section 5"; change "can reach every phrase" to use `#Phrases.lists.general`.
- [ ] **Step 2: Run `busted spec/Phrases_spec.lua`.** Expected: fails (no `Phrases.lists`).
- [ ] **Step 3: Write the lists** in `src/Phrases.lua`, following the spec's "Phrases" section (sizes, rules, Forever flavour, changes to the existing 50). General keeps the existing 50 minus the Fish Feast and pandaren lines, plus about 27 new (including a few "there goes your 5% bonus XP" jokes). After-combat phrases must read well after `Fight's over, no more Well Fed: `; flight and reminder phrases after `Still peckish: `. Update the file's header comment (no longer mirrors PRD).
- [ ] **Step 4: Rewrite `PRD.md` section 5**: one short paragraph per list (key, purpose, target size), the phrase rules and the banned list; say the phrases live only in `src/Phrases.lua`.
- [ ] **Step 5: Run `busted` and `luacheck .`.** Expected: all pass.
- [ ] **Step 6: Commit** `src/Phrases.lua spec/Phrases_spec.lua PRD.md`: "Phrases: general, after-combat, after-flight and raid lists".

### Task 4: Game wiring and the settings window

**Files:**
- Modify: `src/Init.lua`, `src/Options.lua`, `.luacheckrc`

**Interfaces:**
- Consumes: `Core.reminderDue` result `list`, `Core.listFor`, `Phrases.lists`, the two new settings.

- [ ] **Step 1: State.** In `context()` add `onTaxi = UnitOnTaxi("player") and true or false`, and from `local _, instanceType = IsInInstance()`: `inBattleground = instanceType == "pvp"`, `inRaid = instanceType == "raid"`. Add `UnitOnTaxi` and `IsInInstance` to `read_globals`.
- [ ] **Step 2: Pickers.** Replace the single `pickPhrase` with one picker per key in `Phrases.lists` and a local `pick(key)`. Falloff prints `pick(Core.listFor("falloff", state))`; after combat prints the existing prefix logic with `pick("combat")`; reminders print `REMINDER_PREFIX .. pick(result.list)`; `/peckish test` prints `pick("general")`.
- [ ] **Step 3: Release.** Factor the existing "if `reminderHeld` and `series` then clear and call `onReminderDue()`" into `local function releaseHeld()`. Keep the call at the end of `checkAuras`. Also call it from: `PLAYER_CONTROL_GAINED` (via `C_Timer.After(0, releaseHeld)`, so `UnitOnTaxi` has settled), `PLAYER_ENTERING_WORLD` (after the baseline), and `PLAYER_UPDATE_RESTING`. Register the two new events. `releaseHeld` does nothing without a series (Review Focus 1).
- [ ] **Step 4: Window.** In `Options.lua` add `addCheck("quietOnTaxi", "On a flight path", 22, -134)` and `addCheck("quietInBattleground", "In a battleground", 22, -160)`; move every control below down by 52 and `HEIGHT` from 410 to 462.
- [ ] **Step 5: Run `busted` and `luacheck .`.** Expected: all pass.
- [ ] **Step 6: Build** with `scripts/build.sh` (main checkout) and confirm `/reload` in game loads without errors (the user checks in game).
- [ ] **Step 7: Commit** `src/Init.lua src/Options.lua .luacheckrc`: "Hold reminders on flights and in battlegrounds; themed messages".

### Task 5: Spec, guide and changelog

**Files:**
- Modify: `PRD.md` (3.2, 3.3, 3.4, 3.7, 3.8, 4.3), `CLAUDE.md` (intro and in-game list), `docs/GUIDE.md`, `CHANGELOG.md`

- [ ] **Step 1: PRD.** 3.2: rows for battleground (silences the falloff) and the flight/battleground hold. 3.3: the hold reasons, latest reason wins, resting keeps an already-held reminder, release triggers. 3.4: the message/list table from the spec. 3.7: the two keys and defaults. 3.8: the two boxes. 4.3: the spec's "In-game checks to add".
- [ ] **Step 2: CLAUDE.md** intro sentence: "quiet while dead, resting, on a flight path or in a battleground"; add two in-game checks (long flight, battleground). **GUIDE.md**: the two tick boxes. **CHANGELOG.md** under Unreleased: four themed phrase lists (225 phrases, Forever flavour); quiet on flight paths (one reminder on landing); quiet in battlegrounds (reminder after leaving).
- [ ] **Step 3: Run `busted` and `luacheck .`.** Expected: all pass.
- [ ] **Step 4: Commit** the four files: "Docs: themed phrases and quiet places".
