## 1.2.2
- KennyShared 2.0.1: settings load safely after going back to an older version of the addon; saved data from a newer version no longer causes a Lua error on login.

## 1.2.1

- Verify the completed damage meter session before recording a fight, and discard pending observations on reset.

## 1.2.0

- Lava-themed scoreboard with class-colored names, relative damage bars, champion header, death column, season and personal history tabs.
- Direct report, alert, solo and scale controls. Existing tally and history retained.
- New clean or unavailable fight results no longer masquerade as a previous fight; unknown deaths stay unknown and reset refreshes immediately.

# Changelog

## 1.1.0
- `/lava history` displays the last ten observed fights, personal median avoidable damage and observed deaths; up to 100 entries kept locally. Missing personal rows are not treated as zero.
- Prevents repeat processing of the same identified damage-meter session; never posts history automatically.

## 1.0.2
- New store and in-game icon.

## 1.0.1
- Checks for the built-in damage meter at login and says so if it is missing.
- `/lava debug` checks your setup: client version, every game API the addon needs, and which of Kenny's other addons it is working with.
- A loud chat warning if this client is missing an API the addon needs, instead of failing silently.
- English text now lives in `Locales/enUS.lua`, ready for translations.
- Shared code (KennyShared) is identical in every addon of the family and checked in CI, along with every Blizzard API call (against the Forever UI source) and every DBM/BigWigs/Questie API call (against their source).

## 1.0.0 (first release)
- First release. Details! toolbar plugin and board: avoidable damage taken and deaths per fight from C_DamageMeter, with class colours.
- Lava Lords season tally, a local champion line after group fights, and `/lava report` (top 3, only when you type it).
- Game version: WoW: Forever 1.60.1 (Interface 16001).
