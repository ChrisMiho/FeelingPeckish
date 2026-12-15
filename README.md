# FeelingPeckish

A World of Warcraft: Forever addon that notices when your "Well Fed" food buff
runs out and prints a silly message in your own chat frame, plus one reminder
60 seconds later if you still have not eaten (configurable). Only you see the
messages; nothing is ever sent to a chat channel. One small settings window,
a minimap button to open it, no libraries.

![FeelingPeckish banner](docs/curseforge/images/banner.png)

Status: v1.2.2. New here? Read the [user guide](docs/GUIDE.md). The design is
in [PRD.md](PRD.md).

## Commands

| Command | What it does |
|---------|--------------|
| `/peckish` | Open the settings window (again to close it) |
| `/peckish on` | Turn the messages on |
| `/peckish off` | Turn the messages off |
| `/peckish test` | Print a sample message |

`/peck` is a short form: `/peck`, `/peck on`, `/peck off`, `/peck test`.
The turkey button on the minimap opens the same settings window.

The settings are saved per account in `FeelingPeckishDB`.

## Install (players)

1. Download the latest `FeelingPeckish-<version>-forever.zip` from the
   [Releases](../../releases) page.
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns\`, so you end up
   with `...\AddOns\FeelingPeckish\FeelingPeckish.toc`.
3. Restart the game or type `/reload`.

Use the Releases zip rather than GitHub's "Code > Download ZIP" button: the
release has the version stamped in and leaves out the development files.

## Development

### Tools

- Git and the GitHub CLI
- VS Code with the extensions in `.vscode/extensions.json`
- LuaJIT and LuaRocks (Lua 5.1, same as the game)
- `luarocks install luacheck 1.2.0-1` and `luarocks install busted 2.3.0-1`
  (the versions CI uses)
- Git Bash (comes with Git for Windows) for the scripts in `scripts/`

### Build

In VS Code press `Ctrl+Shift+B` (task "Build and install"), or from Git Bash:

```bash
scripts/build.sh
```

Each build runs the same packager as a release, then:

1. writes `.release/FeelingPeckish-<version>.zip`, which holds one
   `FeelingPeckish` folder to unzip into `Interface\AddOns`, and
2. replaces `Interface\AddOns\FeelingPeckish` in your game with the build.
   Type `/reload` in game to load it.

`scripts/build.sh --no-install` (task "Build zip only") skips step 2. If your
game is not in the default folder, set `WOW_ADDONS_DIR` to your `AddOns` path.

The version is the git tag on a tagged commit, or the short commit hash
otherwise. New files must be `git add`ed before they appear in a build; the
script warns about any that are not.

### Everyday checks

```bash
luacheck .
busted
```

In VS Code these are the "Lint and test" task. CI runs the same two commands on
every push and pull request.

### Layout

| Path | What it is |
|------|------------|
| `FeelingPeckish.toc` | Addon manifest: load order, version, SavedVariables |
| `src/` | Addon code. Pure logic files have no WoW API calls and are unit tested |
| `spec/` | busted unit tests |
| `scripts/` | Developer scripts (not shipped) |
| `docs/GUIDE.md` | User guide |
| `docs/curseforge/` | The CurseForge page: description, images and a publishing checklist |
| `.pkgmeta` | Packager config: files to leave out of the zip |

### Releasing

1. Move the `Unreleased` notes in `CHANGELOG.md` under a new version heading
   such as `## [1.3.0] - 2026-12-20`, and leave `## [Unreleased]` empty.
2. Commit, then tag and push:

   ```bash
   git tag -a v1.3.0 -m "v1.3.0"
   git push origin main --follow-tags
   ```

3. The Release workflow builds `FeelingPeckish-<version>.zip`, attaches it to
   a GitHub release titled `FeelingPeckish <version>` and uploads it to
   CurseForge (see [docs/curseforge/README.md](docs/curseforge/README.md)).
   The shipped changelog starts at the new version, without `Unreleased`.

   The workflow stops before uploading anything if the addon name or
   CurseForge project ID in the repo is not FeelingPeckish's, if notes are
   still listed under `Unreleased`, or if the top changelog heading does not
   match the tag. Fix the problem, then move the tag:
   `git tag -d v1.3.0`, `git push origin :refs/tags/v1.3.0`, and tag again.

## Licence

MIT. See [LICENSE](LICENSE).
