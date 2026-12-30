# Free Chat — CurseForge

## Fields

- **Project name:** Free Chat
- **Summary:** Chat that knows your game: a Gains tab with gold and XP per hour, a reply bar for whispers, clickable links, copy, mentions, a roll tracker and ready-made chat windows.
- **Main category:** Chat & Communication
- **Extra categories:** Miscellaneous
- **Logo:** `images/FreeChat-logo-1024.png` (the 400 px version is there if needed)

## Gallery (title — description)

1. `images/fchat_1.png` — **Free Chat** — The game's own chat, easier to read and quicker to answer. It keeps Blizzard's chat windows: Edit Mode, the combat log and other addons keep working.
2. `images/fchat_2.png` — **Gains, in short lines** — Loot, XP, reputation, skills and money as one short line each, in any client language.
3. `images/fchat_3.png` — **Answer in one click** — The last people who whispered you, as buttons under the typing box, with unread counts.
4. `images/fchat_4.png` — **Names and links** — Hover a name in chat: class, level, guild rank, note, the main they are an alt of. Web addresses become clickable and open a copy box.
5. `images/fchat_5.png` — **Every message in its window** — One grid, sorted like the game's chat settings: click to show or hide a kind of message in a window.
6. `images/fchat_6.png` — **Loot rolls** — One small window per item: Need, Greed or Pass, the time left, and who rolled what.

The slides have dashed frames waiting for screenshots: see `curseforge/shots/README.md`, then run `python3 curseforge/build_gallery.py` from the repo root.

---

## Description (paste into the Markdown editor)

# Free Chat

The game's own chat, made easier to read and to answer, for WoW Forever. Free Chat keeps Blizzard's chat windows (Edit Mode, the combat log and other addons keep working) and adds what they lack.

## Gains, in short lines

- Loot: `+ [Linen Cloth] x3`. Others' loot is dimmed.
- XP with the mob's name and the rested bonus, reputation up and down, skills, money, currencies and quest rewards, each one line.
- Works in every client language: the lines are read with the game's own message formats.

## Session ledger

A thin bar on top of the window that shows loot: **gold per hour**, **XP per hour**, **time to the next level**, reputation gained and good items of the session. Hover it for the details (gold earned and spent, XP, items, reputation per faction). A session starts when you log in; a /reload keeps it.

## Answer faster

- **Reply bar**: the last people who whispered you, as buttons under the typing box, with how many whispers are unread. One click answers, even when the name has a space.
- **Up / Down** bring back what you sent, kept between sessions.

## Typing box

- Flat box in the colour of the channel you write in, with a short label ("1. GENERAL", "TO Name", Battle.net friends included) and a character counter.
- The text starts right after the label.

## Links and copy

- Web addresses (http, www, discord.gg, IP:port, e-mail) become clickable and open a box to copy them.
- Hover an item, spell or quest link to see its tooltip.
- Alt-click a name to invite, Ctrl-click to copy the full name.
- A small "C" button in the corner of every chat window copies its text.

## Mentions and rolls

- Your name, your other characters' names and your own words are highlighted, with an optional sound and a short message on screen. Every mention is kept in a list.
- `/roll` results in a small table, best first.
- **Item rolls** on one line under each item: your choice and number, the winner, and how many of the others chose Need and Greed. Click it to see who rolled what.

## Ready-made chat windows

Chat, Combat, Guild, Gains and Whispers: as tabs of one window, or as separate windows placed for your screen size. Free Chat asks once; `/fchat setup` asks again.

## Channel list

- Join a channel (with its password), leave it, see which windows show it.
- Run the channels you own or moderate from a menu: invite, password, announcements, owner, moderators, kick, ban, unban (names with a space work).
- Choose which window shows each channel and each kind of message on the **Channels** page: grouped and named as in the game's chat settings (Player messages, Combat, Player vs. Player, Other, Creature messages), one column per window, and a warning for what shows nowhere or twice.

## Less noise

- A tab with unread lines can pulse until you open it.
- Repeated drunk messages, duel requests and spell links can be shown only once in a while.
- **Tab contents** (Layout page): choose the kinds of messages each tab shows.

## Safe with the game

Free Chat never replaces a function of the game's chat and never reads or changes a message the game keeps secret (encounters, challenge modes, PvP matches): those pass through untouched.

## Commands

`/fchat` options · `/fchat copy` · `/fchat mentions` · `/fchat rolls` · `/fchat setup` · `/fchat ledger reset`

Part of the **Free suite** (Free Hub, Free UI, Free Unit Frames, Free Bars, Free Swing, Free Minimap, Free Nameplates, Free Tooltip, Free Bags, Free Data Bars, Free Threat, Free Auras, Free Auction, Free Guild, Free LFG, Free Rank, Free BiS, Free QoL, Free Bugs): options open in Free Hub when it is installed.
