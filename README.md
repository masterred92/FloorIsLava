<p align="center"><img src="media/logo.png" alt="Floor is Lava logo" width="200"></p>

# Floor is Lava (WoW: Forever) v1.2.1

Open `/lava` to see the last fight, season Lava Lords and your own recent damage history in three visual tabs.

[![MasterRed](https://img.shields.io/badge/MasterRed-Play%20smarter%20%7C%20Know%20more-DB353A?labelColor=141416)](https://github.com/masterred92) ![Independent developer](https://img.shields.io/badge/Independent-Developer-E7E7EA?labelColor=141416)

**See who stood in the fire, then track your own improvement.**

[Explore the MasterRed addon collection](https://github.com/masterred92)


[![Tests](https://github.com/masterred92/FloorIsLava/actions/workflows/tests.yml/badge.svg)](https://github.com/masterred92/FloorIsLava/actions/workflows/tests.yml) [![WoW: Forever](https://img.shields.io/badge/WoW%3A%20Forever-Interface%2016001-c8a165)](https://github.com/masterred92/FloorIsLava/blob/main/FloorIsLava.toc) [![Release](https://img.shields.io/github/v/release/masterred92/FloorIsLava?label=release)](https://github.com/masterred92/FloorIsLava/releases) [![License: MIT](https://img.shields.io/github/license/masterred92/FloorIsLava)](https://github.com/masterred92/FloorIsLava/blob/main/LICENSE)

Somebody always stands in the fire. **Floor is Lava** shows who, after every group fight.

- **The board:** avoidable damage taken and deaths for the last fight, read from the game's own damage meter data, ranked with class colours, relative damage bars and a highlighted Lava Lord. Open it from its button on the Details! toolbar or with `/lava`.
- **My history:** ten recent recorded fights with relative damage bars, observed median and readable death counts. Missing data is marked —, not zero.
- **Controls:** report, alerts, group/solo mode and scale are accessible directly on the board.
- **Lava Lords:** a season tally of who topped the board most often, kept until you reset it.
- **Champion line:** after each group fight, a line in *your* chat names the top lava-stander. Only you see it.
- **`/lava report`:** posts the top 3 to party or raid, only when you type it.
- Group fights only by default (`/lava solo` to count solo fights too). It never posts on its own and doesn't send addon messages.

<p align="center"><img src="media/screenshots/banner.png" alt="Floor is Lava preview" width="560"></p>
<p align="center"><img src="media/screenshots/mockup-board.png" alt="Floor is Lava preview" width="560"></p>

**Needs:** Required: [Details! Damage Meter](https://www.curseforge.com/wow/addons/details). The numbers come from the game's own damage meter data (C_DamageMeter).

**Works with:** Uses the Forever client's built-in damage meter, so it works alongside Details! or any other meter.

## Download
- **CurseForge:** https://www.curseforge.com/wow/addons/floor-is-lava. Author: [MasterRed92](https://www.curseforge.com/members/masterred92/projects).
- **Wago Addons:** https://addons.wago.io/addons/floorislava.
- **GitHub:** [Releases](https://github.com/masterred92/FloorIsLava/releases) · [Issues](https://github.com/masterred92/FloorIsLava/issues)
- **More by Kenny:** [BRBoss](https://github.com/masterred92/BRBoss) · [WipeAndWin](https://github.com/masterred92/WipeAndWin) · [all WoW: Forever addons](https://github.com/masterred92/wow-forever-addons)

## Gallery guide

Capture the updated board after an actual group fight, the Lava Lords season tab, and the My history tab. Existing preview images below the description are illustrative mockups, not live screenshots.

## Commands
`/lava` board · `/lava report` · `/lava solo` · `/lava quiet` · `/lava history` · `/lava reset`

## Install
Put the `FloorIsLava` folder in `World of Warcraft\_forever_\Interface\AddOns\` and restart the game or `/reload`.

## In-game test checklist (launch day)
1. Details! shows a Floor is Lava button on its toolbar, and the icon is in the AddOns list.
2. Do a dungeon pull in a group, take some avoidable damage, and leave combat: within 2 s a champion line prints and `/lava` shows the board.
3. If the board stays empty after fights where people clearly stood in fire, the Forever client's avoidable-damage data may not be filled in. Run `/lava solo` and test again, then report it.
4. `/lava report` posts the top 3 to party.
5. `/reload` keeps the tally.

## Licence
MIT. Written from scratch; no code copied from other addons. Free, no paid features. It doesn't automate gameplay: everything it does is a reaction you can see or something you typed.

## Development
`tests/run.sh [path-to-wow-ui-source-forever]` runs `luac -p`, luacheck, the mock-client tests and (with a path) an API check against Blizzard's Forever UI source and the host addons' source. GitHub Actions runs the tests on every push. Releases are packaged by [BigWigsMods/packager](https://github.com/BigWigsMods/packager) only when a `v*` tag is pushed.

## More from MasterRed

- [BRBoss](https://github.com/masterred92/BRBoss)
- [Parchment Bars](https://github.com/masterred92/ParchmentBars)
