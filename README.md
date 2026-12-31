# Shuckster

[![CI](https://github.com/Langmans/Shuckster/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Shuckster/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Opens the clams, boxes and bags of loot in your bags.

> [!NOTE]
> **Inspiration:** my own OnlyClams, which opened four kinds of clams. I wanted everything that can be opened
> to open, without a list to keep up.

- **What it opens:** every item whose tooltip says "Right Click to Open", one a second. There is no list to keep up to
  date. A box that is locked, or needs a key, waits until somebody
  opened the lock.
- **When it doesn't:** in combat, in stealth, while you cast or are dead, with an item on the cursor, during looting,
  and at a merchant, the bank, the mailbox or a trade, where a click would sell or give the item.
- **Room:** nothing is opened with fewer free slots than you set, two at first. Quivers and the like don't count.
- **Leave alone:** drag an item in the options, or `/shk leave <link>`, and it stays shut. What won't open after three
  tries is left alone by itself, until you log in again or type `/shk open`.

With the game's auto loot off, the loot window opens as for any other click, and the next item waits until it closes.

| Command | |
|---|---|
| `/shk open` | opens everything now, also when switched off |
| `/shk leave <link or ID>` | leaves an item alone, or no more |
| `/shk options` | the options |

## Options

![The options of Shuckster: Open what is in the bags; Say in the chat what is opened; Free slots needed; Leave alone](docs/options.svg)

## Development

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/Shuckster/blob/main/Licenses/README.md).
