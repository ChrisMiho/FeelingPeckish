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

- **Speaks up when Well Fed runs out**, with one of about 225 silly lines.
- **Nags you if you have not eaten**, once after 60 seconds or as you like.
- **Only you see it.** Your own chat frame, never a chat channel.
- **Knows when to be quiet**: dead, resting, flying or in a battleground.
- **Stays out of your fights**, and tells you once the fight is over.
- **Tiny.** One small settings window and no libraries.

![A falloff message and a reminder in the chat frame](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/chat-falloff.png)

![One message after a fight](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/chat-combat.png)

## In the game

Straight from the chat frame:

![A real falloff message](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-falloff.png)

![A real reminder](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/shot-reminder.png)

## Commands

| Command | What it does |
|---------|--------------|
| `/peckish` or `/peck` | Open the settings window |
| `/peckish on` or `/peck on` | Turn the messages on |
| `/peckish off` or `/peck off` | Turn the messages off |
| `/peckish test` or `/peck test` | Print a sample message |

## Settings

Type `/peckish` to open the settings. Nothing changes until you press Accept.

![The settings window](https://raw.githubusercontent.com/ChrisMiho/FeelingPeckish/main/docs/curseforge/images/settings.png)

- Snack alerts on or off
- Stay quiet while dead or a ghost
- Stay quiet while resting in a city or an inn
- Stay quiet on a flight path or in a battleground
- Reminders: every 30 seconds to 10 minutes, 1 to 10 times, or until you eat

Settings are saved for your whole account.

## Good to know

- Made for **World of Warcraft: Forever**.
- **English game clients only** for now: it looks for a buff named "Well Fed".
- The pictures under "In the game" are real; the others are illustrations.

## Help and feedback

- [User guide](https://github.com/ChrisMiho/FeelingPeckish/blob/main/docs/GUIDE.md)
- [Report a problem or suggest a phrase](https://github.com/ChrisMiho/FeelingPeckish/issues)
- [Source code](https://github.com/ChrisMiho/FeelingPeckish) (MIT licence)
