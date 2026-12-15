# Publishing FeelingPeckish on CurseForge

Everything for the CurseForge page lives in this folder. Nothing here ships
in the addon zip.

| File | Use |
|------|-----|
| `description.md` | The project description. Paste it into the Description box with the editor set to Markdown |
| `images/logo.png` | Project logo (512 x 512) |
| `images/banner.png` | Banner at the top of the description (1200 x 400) |
| `images/chat-falloff.png`, `chat-combat.png`, `settings.png` | Pictures for the description and the Images tab |
| `images/shot-falloff.png`, `shot-reminder.png`, `shot-minimap.png`, `shot-buttonbar.png` | Real game screenshots, cropped to the addon's own lines and button so no other player's chat or name is shown |
| `images/src/` | The HTML the pictures are drawn from. Redraw with `scripts/render-images.sh` |

The `shot-` pictures are real; the rest are illustrations, and the
description says which is which. For more real screenshots: `/peckish test` prints a message
on demand, and `/peckish` opens the window.

## Fields for the "Create project" form

| Field | Value |
|-------|-------|
| Name | FeelingPeckish |
| Summary | A silly message in your own chat frame when your Well Fed food buff runs out, and a reminder if you still have not eaten. |
| Game | World of Warcraft |
| Class | Addons |
| Main category | Buffs & Debuffs |
| Extra categories | Chat & Communication, Miscellaneous |
| Licence | MIT License |
| Source | https://github.com/ChrisMiho/FeelingPeckish |
| Issues | https://github.com/ChrisMiho/FeelingPeckish/issues |
| Logo | `images/logo.png` |
| Description | `description.md` |

Category names on the site may differ a little; pick the closest.

## Checklist

Steps only you can do, in order:

1. Sign in at <https://authors.curseforge.com> and create the project with
   the fields above. Accept the author terms yourself.
2. Paste `description.md` as the description. Its pictures load from GitHub,
   so they appear once the repo's `main` branch has this folder. Check the
   preview.
3. Upload the pictures to the project's Images tab as well, so they show in
   the gallery.
4. Upload the first file by hand: the zip from the
   [latest GitHub release](https://github.com/ChrisMiho/FeelingPeckish/releases/latest).
   Release type: Release. Game version: the one for World of Warcraft:
   Forever. Paste the 1.0.0 and later sections of `CHANGELOG.md` as the
   changelog.
5. Submit for review. New projects and first files wait for a moderator.

### Automatic uploads for later releases

Set up: `FeelingPeckish.toc` has `## X-Curse-Project-ID: 1873809` and the
repository has a `CF_API_KEY` secret holding a CurseForge API token
(<https://authors.curseforge.com/account/api-tokens>). Never commit the token.
To replace it: Settings > Secrets and variables > Actions > `CF_API_KEY`.

Each `v*` tag then uploads `FeelingPeckish-<version>` to the project. The
project ID is also pinned in `.github/workflows/release.yml`; the release
stops before uploading if the two disagree, so change both together.

## Before each release

- `luacheck .` and `busted` pass.
- The in-game checks in `PRD.md` section 4.3 that the change touches.
- `CHANGELOG.md` has the new version heading at the top, matching the tag,
  and nothing left under `## [Unreleased]`.
- If the page text or pictures changed, update them on CurseForge too; the
  site does not read this folder.
