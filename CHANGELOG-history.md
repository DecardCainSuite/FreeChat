# Free Chat — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Chat 0.4.0

- **Options window**: a side list of short pages (Chat, Look, Layout, More, Profiles) in one column; every slider, list and box starts at the same place, long labels no longer run under the controls.
- `/fchat taint` no longer counts the mark the game's own /command completion leaves on the edit box while you type the command.
- With "Free Chat look" off, the windows get back the game's own background opacity (they turned solid black).
- Safer edit box: Free Chat no longer listens to the game's edit box events (show, hide, before sending). On this client, the rest of the game's code then ran as Free Chat, which `/fchat taint` showed after every message. The sent lines are now kept on the Enter key.
- `/fchat taint` no longer counts the tooltip lines the game names while Free Chat shows a tooltip (harmless for the chat).
- Fixed: /reload (and every "Apply and reload" button of the suite) did nothing once Free Chat was loaded: its aliases emptied the game's list of slash commands, which the game then treated as unsafe.
- **New look**: a background of your choice behind each chat window: Braise (graphite, fades out at rest), Glass (text only, a light glass when the mouse is over it or you type) or none. Text only during a fight (option). Separate windows on one row share one background with thin separators.
- **Flat tabs** with an orange line under the selected one and an unread count in the colour of the last message. Tabs shown always, on mouse over or never.
- **Each chat window can have its own settings** (Windows tab): background, opacity at rest and on mouse over, fading of old lines, tabs, text size, shared background, unread count. Or "As the Look tab".
- **Chat buttons, one by one**: friends (with the number online), channels, voice, emotes, copy, search, settings, back to the bottom, lock, rolls, mentions. Each one on or off, in the order you choose. The bar goes left or right of the window (outside or inside), in the tab row, next to the edit box, or anywhere (Shift+drag). Shown always, on mouse over (fades 2 s after the mouse leaves) or never. The game's own chat buttons are hidden while the Free Chat look is on.
- **Edit box**: flat, with the channel's colour on its border and its name at the left ("GUILD", "TO MEGAS MAGISOS"), a letter counter (n / 255), and five places: under the window, above the tabs, at the top inside the window, anywhere (`/fchat unlock`, with its own width), or under the window you point at.
- **Channel grid** (Channels tab): every kind of message and every chat window on one grid; click to show or hide. Marks the kinds you would see twice or nowhere.
- **Search** a chat window (button, `/fchat search` or a key binding): only the lines with your words, the words in orange.
- **"12 new"** when you scrolled up: one click back to the newest line.
- **Mouse wheel**: several lines per step (3 by default); Ctrl+wheel = one page.
- **Item icons** before item links; **raid icons** ({skull}, {rt1}...) in public channels too.
- **[Invite]** after a whisper that asks for one ("inv", your own words).
- **Sounds** for guild, officer, party, raid and instance messages (off by default).
- **One tab per person** who whispers you (option).
- **Key bindings**: next / previous tab, copy, search, back to the bottom, answer the last whisper.
- Text: font, size and outline of the chat windows; the session bar becomes plain text in the tab row.
- **Text drawn by Free Chat** (beta, off by default, Look tab): an aligned time column (click a time to copy its line), short channel names ([2. Trade] becomes [T] or [2]), space between lines, **side tabs** (Tabs: Side), and the lines printed by the addons you name hidden (e.g. Details, DBM). During raid encounters and other chat lockdowns the game's own text comes back by itself.
- **Aliases**: short slash commands of your own (`fc = fchat`, `rl = reload`).
- Chat bubble text size.
- **Safe, Auto and Full modes** (Extras tab, `/fchat mode`). In raid encounters and other chat lockdowns the game drops messages if an addon opened the edit box. Safe: the features that do (reply bar clicks, /tt and /tf, [Whisper] links, name clicks in the text drawn by Free Chat) are off; the reply bar asks you to press R. Auto (default): everything in the open world, safe inside instances. Full: everything, everywhere.
- **Taint check** (`/fchat taint`, Extras > Check now): tells you, anywhere, whether Free Chat left anything on the edit boxes or in the game's globals, so you can test a feature without a dungeon. `/fchat taintlog on` turns on the game's own taint log.
