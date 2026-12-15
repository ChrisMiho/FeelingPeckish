# Themed phrase lists and quiet places: design

Date: 2026-12-15. Status: for approval.

## Why

FeelingPeckish has one list of 50 phrases for every moment, so a combat joke
can turn up after a fight and a raid joke out in the open world. The player
wants more phrases that fit the moment, and two new situations where the
addon should hold its tongue: battlegrounds, and flight paths (a 30 s
reminder interval on a 10 minute flight means twenty reminders the player can
do nothing about).

The addon is for **World of Warcraft: Forever** only. Forever is not plain
vanilla: it is set in WoW's first year (level 60, no expansions) but adds its
own zones, dungeons, raids and a race. Every reference must exist in Forever.

## Goals

- Four phrase lists, each matched to a moment: general (75), after combat
  (50), after a flight (50), raid (50). 225 phrases in all, up from 50.
- A new quiet setting for flight paths and one for battlegrounds.
- Keep the core rule: **nothing starts until the player's Well Fed is seen to
  run out.** Logging in without the buff stays silent. None of the new cases
  (landing, leaving a battleground, being in a raid) ever starts a message or
  a reminder series by itself; they only change when, or in which flavour, a
  message already owed is printed.

## Non-goals

- No Horde/Alliance setting and no faction-specific jokes.
- No per-raid lists yet (later, maybe).
- No arena handling: Forever has no arenas.
- No change to the dead rule. The resting rule changes only for a reminder
  that is already waiting (see "Resting after a flight or battleground").

## Anti-goals (a failure even if it works)

- A joke that names something not in Forever (Fish Feast, pandaren, arenas,
  flying mounts) or treats a raid that hasn't shipped yet (Molten Core and
  the other original raids) as if it were open.
- A message that appears after login, a loading screen or landing when the
  player never ran out of Well Fed.
- A flood of messages after a long flight.

## Approaches

1. **Extend the existing hold (chosen, my call; the player did not object).**
   A reminder that comes due while buffs are hidden in combat already waits,
   uncounted, and prints when the fight ends. Flights and battlegrounds use
   the same mechanism with more reasons to hold and more release triggers.
   One way of holding, already tested.
2. **Poll on each reminder tick** and skip while flying. Rejected: a landing
   reminder can be up to one interval late (up to 10 minutes), and it adds a
   second, different way of holding.
3. **Pause the timer** while flying and resume it on landing. Rejected: the
   player wanted a reminder as they land, not one interval after.

## Behaviour

### Where the player is

`Core` gets three more facts in its state table, read in `Init.lua`:

| Fact | API (Forever has the retail API) |
|------|------|
| `onTaxi` | `UnitOnTaxi("player")` |
| `inBattleground` | `select(2, IsInInstance()) == "pvp"` |
| `inRaid` | `select(2, IsInInstance()) == "raid"` |

### Settings (both new, both on by default, my call)

| Key | Window label | Default |
|-----|--------------|---------|
| `quietOnTaxi` | **On a flight path** | `true` |
| `quietInBattleground` | **In a battleground** | `true` |

Both sit under the existing **Stay quiet while** header, after "Dead or a
ghost" and "Resting (city or inn)". `Core.normalizeSettings` fills them in for
existing saved variables. They are part of the window's draft like the other
tick boxes.

### Flight paths (`quietOnTaxi` ticked)

- Well Fed running out mid-flight: the falloff message prints at once, as now
  (general list, or raid list rules do not apply in the air).
- A reminder that comes due while `onTaxi` is **held**: not printed, not
  counted (same as the combat hold).
- Landing releases it: the held reminder is counted and printed as
  `Still peckish: <phrase from the after-flight list>`, and the series goes
  on at the normal interval from there.
- At most one held reminder exists, so a long flight gives one message on
  landing, never a burst.
- If the player eats before landing, the held reminder is dropped silently
  (as now: Well Fed back ends the series).
- If the landing spot is resting (a city) and `quietWhenResting` is on, the
  reminder keeps waiting until the player leaves the resting area (see
  below).
- Unticked: reminders print in the air as today.

### Battlegrounds (`quietInBattleground` ticked)

- Well Fed running out inside a battleground: no falloff message. The series
  is still armed (like dead or resting today).
- Reminders that come due inside are held (not counted, not printed).
- Leaving the battleground releases the held reminder: it is counted and
  printed (general list), and the series goes on at the normal interval.
- If no reminder came due inside, nothing prints on leaving; the first
  reminder comes at its normal time.
- The falloff message itself is never made up after leaving; the reminder is
  the catch-up (the player's call).
- Unticked: battlegrounds behave like anywhere else.
- Covers every battleground in Forever: Warsong Gulch, Arathi Basin, Alterac
  Valley and the new Darkspear Islands, via the instance type, not by name.

### Resting after a flight or battleground (the player's call)

A reminder already waiting because of a flight or a battleground is not used
up by landing in, or returning to, a resting area. While the player is
resting and `quietWhenResting` is on, it keeps waiting, uncounted. When they
leave the resting area it is counted and printed from the general list (raid
list if that happens in a raid): a flight joke would feel off by then. Eating
first drops it silently.

Reminders that come due while resting with no reminder already waiting are
unchanged: counted, not printed (PRD 3.3). So resting only holds a reminder
that is already held; it never starts holding one by itself.

### Holding, in general

`Core.reminderDue` returns `hold` when any of these is true, and the reminder
is neither printed nor counted:

- buffs cannot be read (`hasBuff == nil`, combat) (existing);
- `onTaxi` and `quietOnTaxi`;
- `inBattleground` and `quietInBattleground`;
- the reminder is already held (for taxi or battleground), the player is
  `resting` and `quietWhenResting` is on.

It also says **why** it held (`"combat"`, `"taxi"`, `"battleground"`), and the
series remembers the reason so the released reminder can use the right list.
The series records the **latest** reason it is held for (the player's
call): the flavour matches whatever the player has just come out of, not
where the wait began. Examples:

- Fly, land in the open: after-flight list.
- Fly, land in a city, walk out: general list.
- Fly, land in a city, take another flight, land in the open: after-flight
  list.
- Battleground, back to a city, walk out: general list.
- Battleground, city, battleground, city... never walking out: it waits the
  whole time (only one reminder ever waits; the series does not tick on
  while held). It prints once, from the general list, when the player
  finally walks out of the city, or, from the general list, on leaving a
  battleground into a spot that is not resting. Eating at any point drops it.
- Held only for combat: general list (raid list in a raid).

Battlegrounds have no list of their own for now; a reminder released on
leaving one uses the general list.

Release triggers in `Init.lua`, each calling the same "try the held reminder
again" path that the combat hold uses today:

- a readable aura check (existing, combat);
- `PLAYER_CONTROL_GAINED` (landing), checked one frame later so `UnitOnTaxi`
  has settled;
- `PLAYER_ENTERING_WORLD` (end of a loading screen, e.g. leaving a
  battleground);
- `PLAYER_UPDATE_RESTING` (leaving a city or inn).

A release re-asks `Core.reminderDue` with the current state, so a reminder
held for one reason that still applies (or now applies for another) stays
held.

### Which list a message comes from

The moment wins over the place:

| Message | List | Prefix |
|---------|------|--------|
| Falloff in a raid, not in combat | raid | none |
| Falloff anywhere else, not in combat | general | none |
| Falloff that happened in combat, printed after | after combat | `Fight's over, no more Well Fed: ` (existing) |
| Reminder released on landing (latest hold reason: flight) | after flight | `Still peckish: ` |
| Reminder in a raid | raid | `Still peckish: ` |
| Any other reminder | general | `Still peckish: ` |
| `/peckish test` | general | none |

The choice is a pure function in `Core` (moment, state, hold reason) returning
a list key. Each list has its own picker, so no list repeats back-to-back.

## Phrases

### Sizes

General 75, after combat 50, after a flight 50, raid 50. These are targets,
not exact counts (my call): tests check that each list is non-empty, has no
duplicates and keeps the length rule, so the player can cut or add phrases
without touching tests. The first drafts are written by Claude; the player
reviews them in the diff before tagging a release (releases are only ever
tagged by the player, so no extra pause is built in). A phrase may appear in
more than one list.

### Rules for every phrase

- Short: at most 70 characters for the phrase itself, not counting the
  coloured tag or any prefix (the existing test's rule, kept; my call).
  Phrases for lists that get a long prefix (after combat) lean shorter, but
  that is a drafting aim, not a tested limit.
- Fits after its prefix where it has one ("Still peckish: ...",
  "Fight's over, no more Well Fed: ...").
- No faction-specific jokes, nothing profane, no real people.
- Only references confirmed for Forever (below). No stat numbers: Forever
  changed many food buffs.
- No quoting of song lyrics or long lines from other works.

### Forever flavour (from research on 2026-12-15)

Confirmed by Blizzard or several sources unless marked.

- **Forever itself:** launched 4 Nov 2026; level 60; no flying mounts; no
  expansions planned. New zones: Mount Hyjal, Shen'dralas, the Riverglades,
  Zephras Isle. New race: Skyborne. New Camping system with craftable
  campfires and campsite buffs. Player in-joke: "Forever" = how long logging
  in took at launch (use lightly; the launch was mostly smooth).
- **Raids live now:** Onyxia's Lair (40), Hyjal Summit (20, new),
  The Barrow Deeps (10, new; the prison that held Illidan). The original
  raids (Molten Core, Blackwing Lair, Zul'Gurub, AQ, Naxxramas) are **not in
  the game yet but are expected later** (the player's word; Blizzard's
  roadmap promises a "revamped iconic raid" without naming it). Until one
  ships, its phrases are only "it's coming" jokes, at most two or three in
  the raid list (Ragnaros's "TOO SOON!" fits perfectly). When one does ship,
  add a batch of phrases for it in a small follow-up release; that is also
  the natural moment for per-raid lists. New raids' boss names come only from fan sites that disagree:
  do not name them either; joke about the raids by name. Onyxia memes are
  safe: "many whelps", "50 DKP minus", deep breaths, fire.
- **Generic raid life (safe):** DKP, the raid leader, wipes, repair bills,
  consumables, attunement, trash pulls, loot council, "LF healer".
- **Battlegrounds:** Warsong Gulch, Arathi Basin, Alterac Valley, Darkspear
  Islands (new, 15 v 15). Not needed in phrases (battlegrounds are quiet),
  but fine in general jokes.
- **Flights:** flight masters, gryphons, wind riders, hippogryphs (mind
  faction: prefer "your ride", "the flight master", "the bird"); long
  cross-continent flights; boats and zeppelins; new ship routes. The flight
  network is famously clunky.
- **Food, classic (in Forever's recipe lists):** Dirge's Kickin' Chimaerok
  Chops, Dirge Quikcleave (Gadgetzan), Runn Tum Tuber Surprise, Smoked Desert
  Dumplings, Monster Omelet, Tender Wolf Steak, Mightfish Steak, Nightfin
  Soup, Spiced Chili Crab, Grilled Squid, Curiously Tasty Omelet, Spider
  Sausage, Roast Raptor, Westfall Stew (murloc eyes, okra), Redridge Goulash
  and Chef Breanna, Murloc Fin Soup, Crocolisk Gumbo, Savory Deviate Delight,
  Dragonbreath Chili, Gingerbread Cookie, Egg Nog, Thistle Tea, Clamlette
  Surprise, Cookie the murloc cook (Deadmines).
- **Food, vendor and mage:** Moonberry Juice, Morning Glory Dew, Alterac
  Swiss, Homemade Cherry Pie, Conjured Cinnamon Roll, Conjured Crystal Water;
  begging mages for food and water.
- **Food, new in Forever:** herbal teas (Peace Tea, Royal Tea, Root Tea,
  Triage Tea, Sunny Tea), smoothies from the Azeroth Commerce Authority
  (including Mrrggl Smrrthle), Skywall Souffle, Tasty Raptor Bites, Plain Ol'
  Paletusk, Plated Armorfish, Sweetpaw Jam, Prehistoric Pulled Raptor, Clam
  Linguine, Flank au Poivre, Cookie's Feast, the Iron Oven, campfire kits.
- **Timeless 1–60 jokes:** Leeroy Jenkins, Barrens chat, Mankrik's wife (no
  answer: the reveal is post-vanilla), "You no take candle!", Hogger,
  "Soon", "Can I have your stuff?", ninja looting, Need before Greed, corpse
  runs, "oom, drinking".
- **Avoid (post-vanilla):** Fish Feast, pandaren, arenas, flying, "You are
  not prepared", "Merely a setback", Bonestorm, Shattrath, Northrend,
  Mag'har food.
- **Well Fed gives +5% XP** in Forever (confirmed by the player). A few
  "there goes your bonus XP" jokes go in the general list.
- **Held reminders** take the list of the latest thing they waited on (see
  "Holding, in general").

### Changes to the existing 50

Kept in the general list, except:

- "Feast time? Feast time. Someone drop a fish feast." Fish Feast is Wrath.
  Replace.
- "Snack break! Doctor's orders. The doctor is a pandaren." Pandaren are
  post-vanilla. Replace.
- Phrases that only fit one moment move to that list (for example "Your
  stomach has entered combat." suits the after-combat list less than the
  general one; judged per phrase while drafting).

## Spec and docs

- `PRD.md` section 5 stops copying every phrase. It describes the four lists
  (purpose, size, rules above); the phrases live only in `src/Phrases.lua`.
  `CLAUDE.md` and the comment at the top of `Phrases.lua` change to match.
- `PRD.md` sections 3.2 (suppression), 3.3 (holding), 3.4 (messages), 3.7
  (saved settings), 3.8 (window) and 4.3 (in-game checks) are updated.
- `CHANGELOG.md` gets lines under Unreleased; `docs/GUIDE.md` mentions the two
  new tick boxes.

## In-game checks to add (PRD 4.3)

- Fly a long flight path with a 30 s interval after Well Fed runs out: nothing
  in the air, one "Still peckish" on landing, then reminders resume.
- Well Fed runs out mid-flight: the falloff message prints in the air.
- Untick "On a flight path": reminders print in the air.
- Well Fed runs out in a battleground: nothing inside; after leaving, one
  reminder (if one came due inside), then normal reminders.
- Untick "In a battleground": messages print inside as anywhere else.
- In Onyxia's Lair (or any raid), let it run out out of combat: a raid-flavoured
  message.
- Let Well Fed run out, fly to a city with a 30 s interval: nothing in the
  air, nothing in the city; one "Still peckish" (general flavour) on walking
  out of the city.
- Log in without Well Fed, fly, land, enter and leave a battleground: nothing
  is ever printed.

## Left to the builder

- Exact code shape of the hold reason and release path, file by file, as long
  as decisions stay pure in `Core.lua` with busted tests and game calls stay in
  `Init.lua` / `Options.lua`.
- Whether the four lists stay in `src/Phrases.lua` or move to their own data
  file(s) (any new file goes in the `.toc`).
- Window spacing for the two extra tick boxes.
- Declaring `UnitOnTaxi`, `IsInInstance` and any new event in `.luacheckrc`.
