![FeelingPeckish](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/banner.png)

# FeelingPeckish

**A silly little reminder to eat when your food buff runs out.**

FeelingPeckish watches your "Well Fed" buff. The moment it runs out, you get
a silly line in your own chat frame. Still not eating a minute later? It nags
you once more. That is the whole addon.

> **FeelingPeckish:** Your stomach just rolled Need on everything.
>
> **FeelingPeckish:** Still peckish: The bread is calling. Answer the bread.

## What it does

- **Tells you when Well Fed runs out**, with a silly line from one of four
  lists (about 225 lines) matched to the moment: usual, after a fight, after
  a flight and raids. You never get the same line twice in a row.
- **Reminds you if you have not eaten.** By default once, 60 seconds later.
  You choose how often and how many times, or let it nag until you eat.
- **Only you see it.** Messages go to your own chat frame. Nothing is ever
  sent to say, party, raid, guild or any other channel.
- **Knows when to be quiet.** No messages while you are dead, resting in a
  city or an inn, or in a battleground. On a flight path, reminders wait; if
  one came due in the air, you get it when you land. All of these are
  switches you can turn off.
- **Stays out of your fights.** If the buff runs out mid-combat, it waits and
  tells you once when the fight is over.
- **Click or type.** A little turkey on your minimap opens the settings, or
  type `/peckish`. You can hide the button if your minimap is full.
- **Tiny.** One small settings window and no libraries.

![A falloff message and a reminder in the chat frame](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/chat-falloff.png)

![One message after a fight](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/chat-combat.png)

## In the game

Straight from the chat frame:

![A real falloff message](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-falloff.png)

![A real reminder](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-reminder.png)

And the button on the minimap:

![The turkey button on the minimap](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-minimap.png)

It also turns up in minimap button bars, such as MinimapButtonButton:

![The turkey button in a minimap button bar, with its tooltip](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-buttonbar.png)

## Commands

| Command | What it does |
|---------|--------------|
| `/peckish` | Open the settings window |
| `/peckish on` | Turn the messages on |
| `/peckish off` | Turn the messages off |
| `/peckish test` | Print a sample message |

`/peck` works too, for when you are too hungry to type the whole word.

## Settings

Click the turkey on your minimap, or type `/peckish`. Nothing changes until
you press Accept.

![The settings window](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/settings.png)

- Snack alerts on or off
- Stay quiet while dead or a ghost
- Stay quiet while resting in a city or an inn
- Stay quiet on a flight path or in a battleground
- Reminders: every 30 seconds to 10 minutes, 1 to 10 times, or until you eat
- Show or hide the minimap button

Settings are saved for your whole account.

## Good to know

- Made for **World of Warcraft: Forever**.
- **English game clients only** for now: the addon looks for a buff named
  exactly "Well Fed".
- The pictures under "In the game" are real screenshots. The others are
  illustrations.

## Help and feedback

- [User guide](https://github.com/ChrisMiho/FeelingPeckish/blob/main/docs/GUIDE.md)
- [Report a problem or suggest a phrase](https://github.com/ChrisMiho/FeelingPeckish/issues)
- [Source code](https://github.com/ChrisMiho/FeelingPeckish) (MIT licence)
