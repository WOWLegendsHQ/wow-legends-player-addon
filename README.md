# WoW Legends — Player Addon

[![Latest release](https://img.shields.io/github/v/release/WOWLegendsHQ/wow-legends-player-addon?style=flat-square&color=33aa33)](https://github.com/WOWLegendsHQ/wow-legends-player-addon/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/WOWLegendsHQ/wow-legends-player-addon/total?style=flat-square)](https://github.com/WOWLegendsHQ/wow-legends-player-addon/releases)
[![WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a%20WotLK-0070dd?style=flat-square)](https://wow-legends.eu)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square)](LICENSE)

In-game player toolkit for **[WoW Legends](https://wow-legends.eu/)** (WotLK 3.3.5a / AzerothCore). Build and command a party of AI bots, set their roles, run dungeons, tune your own XP rate, manage your personal Companion and opt into Hardcore — every command one click away, with input fields and dropdowns right next to it.

> **Made for the [WoW Legends](https://wow-legends.eu/) repack** — a free, self-hosted Wrath of the Lich King (3.3.5a) world with hundreds of AI-driven bots, an AI companion that chats back, hardcore mode, and a one-click installer. Get the server and client at **[wow-legends.eu](https://wow-legends.eu/)**.

### ⬇ [Download the latest release](https://github.com/WOWLegendsHQ/wow-legends-player-addon/releases/latest/download/WoWLegendsPlayer.zip)

> **Playing on repack v1.9.0 (out 13 December 2026, 17:00 UTC) or newer?** Get the **[WoW Legends UI addon](https://github.com/WOWLegendsHQ/wow-legends-ui-addon)** too: live bars for town raids and capital battles, map markers, and a window for the realm's own features. The two run side by side — this one is for commanding your bots.

It shares its look and feel with the **[GM addon](https://github.com/WOWLegendsHQ/wow-legends-gm-addon)** — same left menu + top tabs, same widgets and colours. The addon only ever *sends your own commands*: it needs **no special permissions** and never elevates anything.

---

## Screenshots

![The Companion tab — your one permanent battle companion](pl_companion.jpg)
*The ★ Companion tab — your one permanent battle companion, created with race and class dropdowns.*

![The Bots tab — build and command your bot party](pl_bots.jpg)
*The Bots tab — build your party with `.playerbots`, then command it with one-click `$` orders.*

---

## Highlights

- **★ Companion** — your ONE permanent battle companion that fights at your side, chats, and remembers you. Create it with race and class dropdowns, then drive it like any bot.
- **PlayerBot command center** — build a party (`.playerbots`), then command your bots with one-click `$` orders (movement, combat, roles/specs, gear, loot) through a **Party / Whisper** scope switch, plus a guided **Dungeon** run flow and a **Speak** guide to the plain-English orders.
- **Dungeon Clear** *(repack v1.4.0)* — let a tank bot run the whole dungeon while you play along: start / stop / pause / skip, a pull-mode picker, boss roster and spectate. The addon also prints the tank's run announcements in your chat as `[DungeonClear]` lines — they ride a hidden addon channel a stock client never shows.
- **Per-bot spec dropdown** — target a bot and pick its build from a list (Tank / Healer builds tagged): it swaps spec **and re-gears itself**. Uses the exact premade build names (`prot pve`, not "protection"), so no more *Spec not found*.
- **Warband Camp** *(repack v1.5.0)* — manage your account's camp by buttons: claim the ground you stand on, travel to it, visit friends' camps, gather your alts, and furnish it from a **categorized catalogue of 69 props** with two dropdowns and a Place button. Breaking camp double-confirms; the panel greys itself out on realms that have camps disabled. On repack v1.9.0 and newer the tab follows your camp live, without a line in your chat.
- **Camp staff** *(repack v1.6.0 / v1.7.0)* — hire a **banker, merchant, barmaid, steward or a guard** into your camp from the same dropdown: up to 6 of them, counted separately from your props. Guards take your faction and defend the place; the services are neutral, so any visitor can use them. **Turn left / Turn right / Face me** buttons rotate the prop nearest you *(v1.7.0)*.
- **Speech over enemy nameplates** — with enemy nameplates on (V), the game draws no chat bubble over that unit. The addon draws one: what a bot, NPC or player says or yells appears above their nameplate for a few seconds. Never over friendly plates (the game already bubbles those) and never when two plates share the name. On by default; `/wlp bubbles` turns it off and on. Idea and test: **Cazius**.
- **Most Wanted** *(repack v1.8.0, created and designed by Cazius)* — check the price on your head, your wanted level and your Bounty Coins, or the realm's Most Wanted board, from the Hardcore tab.
- **Back to where I was** *(repack v1.8.0)* — after travelling to a camp, one button takes you back to exactly where you left from.
- **Build my group** *(repack v1.7.0)* — pick a size (and optionally a dungeon) and the server fills your missing tanks, healers and DPS with geared bots from anywhere in the world. Realm owners can cap the size in the open world and in towns *(v1.9.0)*; name a raid and the full group waits at its entrance.
- **Ask for a group out loud** *(repack v1.6.0)* — one button says `lfg` (or `lfg 10`) where you stand, and bots nearby who fit whisper you their class, spec and level. Your realm's owner decides whether it is on.
- **Your own XP rate** — a slider sets how fast you level: 1 = Blizzlike, up to your realm's own maximum. Or freeze your level and gain no XP at all.
- **Hardcore** — opt a level-1 character into permadeath (with a loud confirm), and challenge other hardcore players to lethal **Mak'gora** duels.
- **Quality of life** — current-target readout, danger-command confirmations, favorites, command history, a draggable panel + launcher, dropdowns for fixed choices (race, class, gender, roll, raid icon, …), and remembered input values.

---

## Languages
**English**, **Spanish**, **German** and **Russian** are included, and any other language can be added with one more file in `Locales`. The addon follows your game client (a Latin American client gets the Spanish texts); the box at the bottom right of the window (or `/wlp lang esES`) picks another one. Russian also shows on a client that is not Russian.

Want it in your language? Copy `Locales/enUS.lua`, rename the copy (e.g. `frFR.lua`), translate the right-hand side and restart the game. Nothing else has to be changed, and whatever you leave out stays English. The steps are in [`Locales/README.txt`](WoWLegendsPlayer/Locales/README.txt). Send us your file and we ship it with your name.

Commands, the phrases your bots listen to and the server's own replies stay English.

---

## Install

1. Download **[`WoWLegendsPlayer.zip`](https://github.com/WOWLegendsHQ/wow-legends-player-addon/releases/latest/download/WoWLegendsPlayer.zip)**.
2. Extract the `WoWLegendsPlayer` folder into your client's AddOns directory:
   ```
   World of Warcraft\Interface\AddOns\WoWLegendsPlayer\
   ```
   The path `…\Interface\AddOns\WoWLegendsPlayer\WoWLegendsPlayer.toc` must exist.
3. Launch the game and enable **WoW Legends Player** on the character-select AddOns screen.
4. Log in. Click the button by the minimap, or type **`/wlp`** (also `/bots`, `/wlplayer`).

---

## Two command types

WoW Legends bots respond to **two** kinds of command, and the addon sends each one correctly:

| Type | Prefix | Sent as | Example |
|------|--------|---------|---------|
| **Dot-command** | `.` | chat line | `.xp set 5`, `.companion create orc warrior Grom` |
| **Bot order** | `$` | whisper to a bot, or party/raid chat for all your bots | `$follow`, `$attack`, `$talents spec arms pve` |

A plain (no-`$`) whisper to a bot is **AI chat** — the bot talks back in character, it is *not* an order. The **Bots** tab has a scope selector — *All my bots (party)* or *Targeted bot (whisper)* — so every `$` order goes to the right place.

---

## Tabs

| Tab | What's inside |
|---|---|
| **★ Companion** | Your permanent battle companion: status, summon / dismiss / forget, and a faction-aware Create row with race + class dropdowns |
| **Bots** | Party builder (`.playerbots`), `$` orders, a **per-bot spec dropdown** (target a bot, pick its build — it re-gears itself), gear & loot, the dungeon-run flow, an **Ask for a group** button that speaks `lfg` out loud *(v1.6.0)*, and the plain-English **Speak** guide — with a **Party / Whisper** scope switch. Sub-tabs: Party · Roles · Combat · Items · Dungeon · Speak |
| **Dungeon Clear** | A tank bot runs the dungeon for your group *(repack v1.4.0)*: on / off / pause / skip, pull mode, status, boss roster, send-to-boss, settings and spectate — plus `[DungeonClear]` chat announcements |
| **★ Warband** | Your account's camp *(repack v1.5.0)*: claim / travel / visit / break (double-confirmed), gather alts, and place any of 69 props via category + prop dropdowns, with a live N-of-cap gauge — plus **camp staff** *(v1.6.0)*: banker, merchant, barmaid, guards, up to 6, counted apart from the props |
| **★ XP Rate** | A slider up to the realm's maximum, an exact-rate field, and view / freeze / resume / reset for your personal XP rate |
| **★ Hardcore** | Opt into permadeath (`.hardcore on`, with a permadeath confirm) and Mak'gora duels — plus **Most Wanted** *(v1.8.0, by Cazius)*: your bounty and the board |
| **Favorites** / **History** | Pinned commands, and the last commands you sent (click to re-run) |

Sections automatically use one or two columns based on their content.

---

## How to use

| Action | Result |
|---|---|
| **Click** a command | Runs it with the values in the input fields |
| **Enter** in a field | Runs that row |
| **Hover** a command | Shows the exact line, its help, and whether it's your command (`.`) or a bot order (`$`) |
| **Shift-click** | Drops the built command into the chat box to edit before sending |
| **Right-click** | Pin / unpin to **Favorites** |
| **Shift-drag** the minimap button | Move the launcher |

A coloured pip on each row shows the kind of command: cyan = your command (`.`), tan = a bot order (`$`), orange ★ = a WoW Legends exclusive (Companion / XP / Hardcore). Destructive actions (remove all bots, forget companion, Mak'gora, Hardcore) ask for confirmation first; Hardcore gets its own permadeath warning. The header shows your current **target**, since several actions fall back to it when a name field is blank.

### Slash commands

`/wlp` (also `/bots`, `/wlplayer`) toggles the panel. Sub-commands: `reset` (recenter panel + button), `show` / `hide`, `debug` (module load status), `bubbles` (turn speech over enemy nameplates off / on; `bubbles on` / `bubbles off` set it), `lang deDE` (choose the language; `lang auto` follows the game client).

---

## Compatibility

- WoW client **3.3.5a** (interface `30300`). It will not load on other clients without changing the TOC.
- Built for **AzerothCore** (the WoW Legends Playerbot branch). Commands are sent as ordinary chat; the server intercepts dot-commands before broadcasting them.
- No external libraries — only the stock 3.3.5a UI API.
- Panels cover the player and PlayerBot command set only — GM-only commands are intentionally excluded.

## Credits

Built for [WoW Legends](https://wow-legends.eu/). Runs on [AzerothCore](https://www.azerothcore.org/) and the [mod-playerbots](https://github.com/liyunfan1223/mod-playerbots) project.

## License

[MIT](LICENSE).
