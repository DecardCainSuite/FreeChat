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

![Chat window with a clickable link and the copy box](https://raw.githubusercontent.com/DecardCainSuite/FreeChat/main/curseforge/page/chat.webp)

The game's chat, with the things I found missing. It is still Blizzard's chat underneath, so Edit Mode, the combat log and your other chat addons keep working.

### Answer the right person

The last people who whispered you are buttons under the typing box, with a count of unread messages. Press Tab to go from one to the next.

![Reply bar with three names](https://raw.githubusercontent.com/DecardCainSuite/FreeChat/main/curseforge/page/reply.webp)

### A tab for what you gain

Loot, XP, reputation and money, one short line each. The bar on top shows gold per hour, XP per hour and the time left to your next level.

![The Gains tab](https://raw.githubusercontent.com/DecardCainSuite/FreeChat/main/curseforge/page/gains.webp)

### Loot rolls

One small window per item: roll, see the time left, and see who rolled what.

![A roll window for Ravager](https://raw.githubusercontent.com/DecardCainSuite/FreeChat/main/curseforge/page/rolls.webp)

### Choose what goes where

One grid for every kind of message and every window. It also warns you when a message shows nowhere.

![The Channels page](https://raw.githubusercontent.com/DecardCainSuite/FreeChat/main/curseforge/page/channels.webp)

Web links can be clicked to copy them, your name is highlighted when someone says it, and the arrow keys bring back what you typed.

`/fchat` opens the options. `/fchat setup` makes ready-made windows for you.

## What's new

**0.10.3**

- If you move or resize the main window in Edit Mode, it stays that way

**0.10.2**

- `/tt` and `/tf` whisper your target or focus by full name
- Players who share your first name are not mistaken for you any more

**0.10.0**

- Loot rolls fit on one line per item. Click it to see who rolled what

---

Found a bug, or something missing? Tell me in the comments or on [GitHub](https://github.com/DecardCainSuite/FreeChat/issues).

Most windows on this page are drawn from the addon's own code, with sample data.


## Support my work

I make these addons on my own and they are free. If they are useful to you and you want to help, thank you!

[![Ko-fi](https://raw.githubusercontent.com/DecardCainSuite/FreeHub/main/curseforge/page/kofi.png)](https://ko-fi.com/decardcain)[![PayPal](https://raw.githubusercontent.com/DecardCainSuite/FreeHub/main/curseforge/page/paypal.png)](https://paypal.me/flocautank)
