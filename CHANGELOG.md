# Changelog

All notable changes to this addon are listed here.
Versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.3.0] - 2026-12-15

- New: four themed phrase lists (225 phrases, with World of Warcraft: Forever
  flavour): the usual ones, after a fight, after a flight, and for raids.
- New: quiet on flight paths. Reminders wait while you fly. If one came due
  in the air, you get it when you land. Untick "On a flight path" to hear
  them in the air.
- New: quiet in battlegrounds. Nothing prints inside, and a reminder that
  came due waits until you leave. Untick "In a battleground" to turn it off.

## [1.2.2] - 2026-12-13

- Fix: the minimap button's tooltip no longer says "Drag to move this
  button." when a button-bar addon holds the button, since it can't be
  dragged there.

## [1.2.1] - 2026-12-13

- Fix: addons that gather minimap buttons into a bar (such as
  MinimapButtonButton) now pick up the turkey button too. Before, it stayed
  on the minimap.

## [1.2.0] - 2026-12-13

- New: a minimap button (a roast turkey). Click it to open the settings
  window; drag it to move it around the minimap. Don't want it? Untick
  "Show the minimap button" in the settings.
- The addon-list icon is now the same turkey.

## [1.1.0] - 2026-12-13

- New: `/peck` is a short form of `/peckish`. It takes the same words:
  `/peck`, `/peck on`, `/peck off`, `/peck test`.

## [1.0.0] - 2026-12-13

First release on CurseForge.

- Fix: Well Fed running out during a fight no longer gives two messages. The
  addon now stays quiet during the fight and prints one message when combat
  ends ("Fight's over, no more Well Fed: ..."), then reminds you as usual.
- That end-of-fight message now also prints when reminders are turned off.
  Before, it was skipped.
- New: `/peckish test` prints a sample message, so you can see what the
  addon looks like without waiting for your food buff to run out.
- The addon now has an icon in the game's addon list.
- A user guide: see `docs/GUIDE.md` on GitHub.

## [0.3.0] - 2026-11-11

- Well Fed running out during a fight is now noticed: the message prints
  right away, then "Fight's over, still no Well Fed" when combat ends, and
  the reminders count from the end of the fight.
- A reminder that comes due during a fight now waits and prints when combat
  ends, instead of being skipped.
- Fix: a buff with no name in your buff list no longer hides Well Fed from
  the addon (which could print a false "buff gone" message).
- Fix: unexpected Lua errors while reading buffs are no longer hidden, so a
  real problem shows up instead of the addon silently going quiet.

## [0.2.1] - 2026-11-11

- Fix: no more "Auras cannot be accessed when secret while tainted by
  'FeelingPeckish'" Lua errors (seen in combat). While buffs are hidden the
  addon now just waits for the next change it can read.

## [0.2.0] - 2026-11-10

- A small settings window: type `/peckish` to open it.
- Toggles to stay quiet while dead or while resting.
- Repeating reminders: choose the interval and how many, or keep reminding
  until you eat.
- Defaults are unchanged from 0.1.0: nothing differs until you change a setting.

## [0.1.0] - 2026-11-10

- Project setup: build, lint, test and release tooling.
- A silly message in your chat frame when your Well Fed buff falls off, and one
  reminder 60 seconds later if you have not eaten. Quiet while dead or resting.
- `/peckish on` and `/peckish off`, saved between sessions.
- A "loaded" line in chat at login showing the version and whether alerts are on.
