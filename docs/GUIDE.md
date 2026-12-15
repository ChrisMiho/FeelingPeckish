# FeelingPeckish user guide

FeelingPeckish watches your "Well Fed" food buff. When it runs out, the addon
prints a silly line in your chat frame, and reminds you if you still have not
eaten. Only you see the messages. Nothing is ever sent to say, party, raid,
guild or any other channel.

## Install

**With the CurseForge app:** search for FeelingPeckish, press Install, and
pick your World of Warcraft: Forever install.

**By hand:**

1. Download the latest zip from CurseForge or from the
   [GitHub releases page](https://github.com/ChrisMiho/FeelingPeckish/releases).
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns\`. You should
   end up with `...\AddOns\FeelingPeckish\FeelingPeckish.toc`.
3. Restart the game, or type `/reload` if it is already running.

When you log in you will see one line in chat, such as
`FeelingPeckish: loaded v1.2.2. Snack alerts are on. /peckish off to mute.`
That is how you know it is working.

## What you will see

| When | Message |
|------|---------|
| Well Fed runs out, or you cancel it | `FeelingPeckish: <a silly line>` |
| You still have not eaten 60 seconds later | `FeelingPeckish: Still peckish: <a silly line>` |
| Well Fed ran out during a fight | Nothing during the fight. When it ends: `FeelingPeckish: Fight's over, no more Well Fed: <a silly line>` |
| A reminder came due while you were flying | Nothing in the air. As you land: `FeelingPeckish: Still peckish: <a flight joke>` |

There are four lists of silly lines (about 225 in all), matched to the moment:
the usual ones, after a fight, after a flight, and for raids. They are picked
at random, and you never get the same one twice in a row from a list. Type `/peckish test` to see one right now.

Eating again stops the reminders at once.

## Commands

| Command | What it does |
|---------|--------------|
| `/peckish` | Opens the settings window. Type it again to close the window |
| `/peckish on` | Turns the messages on |
| `/peckish off` | Turns the messages off, and drops any reminder that was waiting |
| `/peckish test` | Prints a sample message. It changes nothing |

In a hurry? `/peck` does the same as `/peckish`: `/peck`, `/peck on`,
`/peck off`, `/peck test`.

## The minimap button

Prefer clicking to typing? Look for the little roast turkey on the edge of
your minimap, at the lower left.

- **Click** it to open the settings window. Click again to close it.
- **Drag** it to slide it around the minimap. It stays where you leave it.
- Using an addon that gathers minimap buttons into a bar or bag? The turkey
  goes in there with the rest.
- Do not want it? Untick "Show the minimap button" in the settings. You can
  always get the window back with `/peckish`.

## Settings

Click the minimap button or type `/peckish` to open the window. Nothing changes until you press
**Accept**. **Close**, the ✕ and Escape throw your changes away.

![The settings window](curseforge/images/settings.png)

| Setting | Default | What it does |
|---------|---------|--------------|
| Snack alerts on | On | The main switch, the same as `/peckish on` and `/peckish off` |
| Stay quiet while: Dead or a ghost | On | No messages while you are dead |
| Stay quiet while: Resting (city or inn) | On | No messages in a city or an inn, where you are probably about to eat anyway |
| Stay quiet while: On a flight path | On | Reminders wait while you fly. If one came due in the air, you get it when you land. The message when Well Fed runs out still prints in the air |
| Stay quiet while: In a battleground | On | No messages in a battleground. A reminder that came due inside waits and prints when you leave |
| Send reminders | On | Remind you after the first message if you still have not eaten |
| Every | 1 min | The time between reminders, from 30 seconds to 10 minutes |
| How many | 1 | How many reminders you get, from 1 to 10 |
| Keep reminding until I eat | Off | Ignore "How many" and keep going until you have Well Fed again |
| Show the minimap button | On | Show or hide the turkey button on the minimap |

Settings are saved for your whole account and survive `/reload` and logging
out.

## Good to know

- **Fights.** You cannot eat in combat, so the addon says nothing during a
  fight. If the buff runs out mid-fight you get one message when the fight
  ends. A reminder that comes due during a fight also waits for the end.
- **Quiet rules and reminders.** If the first message was skipped because you
  were dead or in town, the reminder is still on its way. Leave town without
  eating and it will find you.
- **Loading screens.** Logging in, `/reload` and zoning never count as losing
  the buff. A `/reload` also drops any reminder that was waiting.
- **English clients only, for now.** The addon looks for a buff named exactly
  "Well Fed". On a game client in another language it will not see the buff.

## Troubleshooting

**I never get a message.**
Check the login line says "Snack alerts are on" (if not, `/peckish on`).
Type `/peckish test`: if a line appears, the addon is working. Then check
whether you were dead, resting in a city or inn, or in a battleground when
the buff ran out; all of these are quiet by default. Finally, make sure your food gives a buff named
exactly "Well Fed".

**There is no login line at all.**
The addon did not load. Check the folder is
`Interface\AddOns\FeelingPeckish` with `FeelingPeckish.toc` directly inside,
and that it is ticked in the AddOns list on the character screen.

**I hid the minimap button and want it back.**
Type `/peckish`, tick "Show the minimap button" and press Accept.

**It is too chatty.**
Open `/peckish` and untick "Send reminders", or lower "How many".

**It is not chatty enough.**
Tick "Keep reminding until I eat" and set "Every" to 30 seconds. You asked.

**Something else is wrong.**
Please open an issue at
<https://github.com/ChrisMiho/FeelingPeckish/issues> and say what you did,
what you saw, and the version from the login line.
