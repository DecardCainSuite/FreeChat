# Free Chat — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Chat 0.10.4

- **New icon**: the whole Free suite has new icons, one object per addon in the same colours, easier to tell apart in the AddOns list and in Free Hub.

## Free Chat 0.10.3

- **Main chat window**: with the Free UI layout, a place or a size you save in the game's Edit Mode is kept. It used to go back to the layout's place at once.

## Free Chat 0.10.2

- **Your own messages** are recognised by your full name (first name and surname): they no longer count as mentions or play a sound, and players with the same first name are not taken for you.
- **/tt and /tf** whisper your target or focus by its full name.
- **Name colours**: two players with the same first name no longer share a class colour.

## Free Chat 0.10.1

- **Drop-down lists in Free Hub**: clicking a line of an open list works again.

## Free Chat 0.10.0

- **Item rolls on one line**: under each item, one line shows your choice and your number, the winner, and how many of the others chose Need and Greed. Click it to unfold who rolled what, and again to fold it; your choice is remembered (also in Chat > Rolls and whispers).
- **With Free BiS**: its strip (rank and gain for each spec) sits between the item and the rolls.

## Free Chat 0.9.0

- **Chat tools**: a tab with unread lines can pulse until you open it (Look, off by default); repeated drunk messages, duel requests and spell links can be shown once per repeat window (Cleaning, off by default); Layout > Tab contents chooses the kinds of messages each tab shows.
- **Bubble text size**: setting the bubble size back to 0 now restores the game's own bubble text size (remembered for the session).

## Free Chat 0.8.0

- **Short channel names in the game's windows**: [S], [Y], [GU] and [SV] also in the game's own chat windows (on by default, switch in Reading); zone and language suffixes are shortened too (T-L for Trade (Local)).
- **Quieter in combat**: messages held during a fight are shown quietly, and focus is released from hidden edit boxes.

## Free Chat 0.7.0

- **Item rolls**: a window for each item you can roll on, opened by the game with Need, Greed and Pass buttons, a timer, the list of who rolled what (winner first), and the chat lines about the item. Drag a window anywhere; its place is remembered. Hover the item's icon or name for its tooltip, and hold Shift to compare it with what you wear. Right-click a window to close it. Option in Chat > Rolls and whispers, with a choice to hide the game's own roll windows.
- **Short channel names**: say and yell lines get [S] and [Y]; Guild is [GU] and Services [SV], so every short name is different.
- **Whispers**: Tab and Shift+Tab in a whisper box turn through the people on the reply bar, newest first, instead of always going back to the last one. The reply bar sits under the typing box, so it no longer covers the last chat lines.

- **Item rolls**: a window for each item you can roll on, opened by the game with Need, Greed and Pass buttons, a timer, and the chat lines about the item (who picked what, the winner). Option in Chat > Rolls and whispers.
- **Short channel names**: say and yell lines get [S] and [Y]; Guild is [GU] and Services [SV], so every short name is different.
- **Whispers**: Tab and Shift+Tab in a whisper box turn through the people on the reply bar, newest first, instead of always going back to the last one. The reply bar sits under the typing box, so it no longer covers the last chat lines.

## Free Chat 0.5.2

- **Channels page**: the window names above the squares are written on a slant, so every name can be read and the columns keep their width.
- **Channels page in the game's order**: the kinds of messages are grouped and named as in the game's chat settings (Player messages, Combat, Player vs. Player, Other, Creature messages), one row each (Party and Party leader apart...), and the kinds this client adds (guild Discord chat...) are read from the game.
- **Setup wizard**: every kind of message gets a window, the newer ones included (voice transcription, target icons, ping, appearance collection, this client's own kinds).
- **Typing box**: the text now starts right after the short channel label ("1. GENERAL") instead of where the game's full channel name would end.
- **Battle.net whispers**: the label shows your friend's name instead of a code ("TO |KS23|K").
- **Hidden values**: the inbox's "away" check and the session gold count skip a value the game hides instead of erroring.

## Free Chat 0.5.1

- **Profiles under your full name**: names have a space on this server and the game gave the first name only, so two characters with the same first name (Decard Exe, Decard Cainn) shared their profile. Each character is now known by its full name and takes over the profile it had (its own copy when it was its old personal profile).
- **Windows in combat**: the options window closes when a fight starts and opens again when it ends (open in a fight, it could not be closed and Escape only emptied it).
- **Unlock all**: this addon's move mode now also opens and closes with Free Hub's "Unlock all frames" button (or /free unlock, /free lock); its own unlock stays as before.
- **Fixed**: 0.5.0 broke the game's dialogs and then the Escape menu, the spellbook and the action bars ("FreeChat tried to call the protected function...", ForceQuit / EquipPendingItem refused). The channel list now asks for names in its own small box and no longer touches the game's dialogs.

## Free Chat 0.5.0

- **Channel list** (Layout page): join a channel (with its password), leave one, see which windows show it ("in no window" in red), and run the channels you own or moderate from a Manage menu: invite, password, announcements, owner, moderators, kick, ban, unban. Player names with a space work. The list follows joins and leaves made anywhere.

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

## Free Chat 0.3.0

- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- Up / Down now bring back your slash commands too (/reload, /fnp...), not only what you said. Secure commands (/cast...) stay out.
- **Session bar**: choose the chat window it sits on (Gains tab of the options: "Window"). It now sits in the window's tab row, after the tabs, so it never covers chat lines.
- **Separate windows**: Guild, Whispers and Gains are placed again once the game has finished opening them (they could all end up on top of each other).
- Number boxes next to sliders: the slider follows what you type, and leaving the box keeps the value (no need to press Enter).
- Free UI layout: the extra windows (Guild, Whispers, Log) lose their side button bar (it only held the minimize button) and go down to the bottom (no room kept for an edit box they never show): more room for text.
- Free UI layout: side by side, the chat windows no longer overlap at their edges (their background, scroll bar, tabs and edit box now fit in their own place).
- **Free UI layout**: the Free UI addon can set up the chat for its layout: Chat at the bottom left, Guild, Whispers and Log in tabs or in windows side by side, depending on the screen. The chat goes back to its place after the game's Edit Mode.
- Characters are saved with their realm again (a first login could save them as "Name - ").

## Free Chat 0.2.0

- **Names in class colour inside messages**: players you know (guild, friends, group, people you target or who talk) are coloured by class when someone writes their name, names with a space included.
- **Name card on hover**: hover a player's name in chat to see their class and level, guild rank, guild note, the main they are an alt of (from a note like "Main: Name" or "Alt of Name"), and the last lines they said.
- **Whisper inbox**: whispers received while you fight or are away are summed up when you are back ("3 whispers while you were fighting: Megas Magisos (2), Cold"); click to open the Whispers tab.
- **[Whisper] on group searches**: posts like "LFM Deadmines need heal" in public channels get a [Whisper] link that opens a whisper to the poster with your class and level already typed.
- The setup wizard of Free Hub asks about the chat windows when it is installed (Free Chat then does not ask again).

## Free Chat 0.1.0

First version.

- **Gains in short lines**: loot (`+ [Linen Cloth] x3`), others' loot dimmed, money, currencies, XP with the mob's name and rested bonus, reputation up and down, skills, quest rewards. Works in every client language (built from the game's own message formats).
- **Session ledger**: a thin bar on top of the window that shows loot, with gold per hour, XP per hour, time to the next level, reputation gained and green-or-better items. Hover for details, right-click twice for a new session.
- **Reply bar**: the last people who whispered you, as buttons above the typing box, with unread counts. One click answers, even when the name has a space.
- **Up / Down** bring back what you sent, kept between sessions. Secure commands are never kept; during chat lockdown the game's own Alt+Up / Alt+Down stay in charge.
- **Clickable web addresses** (http, www, discord.gg, IP:port, e-mail) open a box to copy them. Item, spell and quest links show their tooltip on hover. Alt-click a name to invite, Ctrl-click to copy the full name.
- `/tt` and `/tf` whisper your target or focus (with an optional message).
- **Copy a chat window**: a small "C" button in the corner of the window under the mouse, or `/fchat copy`.
- **Mentions**: your name, your other characters' names and your own words are highlighted, with an optional sound and a short message on screen. Every mention is kept in a list (`/fchat mentions`).
- **Roll tracker**: `/roll` results in a small table, best first; rolls outside 1-100 are shown apart.
- **Cleaner chat**: empty system lines (sent by WoW Forever) are dropped; the same message from the same player within 30 seconds is shown once.
- **Ready-made chat windows**: Chat, Combat, Guild, Gains and Whispers, either as tabs of one window or as separate windows placed for your screen size. Asked once, or `/fchat setup`.
- Options in Free Hub (or `/fchat`), per-character profiles with export and import.

## Free Chat 0.5.0

- **Channel list** (Layout page): join a channel (with its password), leave one, see which windows show it ("in no window" in red), and run the channels you own or moderate from a Manage menu: invite, password, announcements, owner, moderators, kick, ban, unban. Player names with a space work. The list follows joins and leaves made anywhere.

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

## Free Chat 0.3.0

- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- Up / Down now bring back your slash commands too (/reload, /fnp...), not only what you said. Secure commands (/cast...) stay out.
- **Session bar**: choose the chat window it sits on (Gains tab of the options: "Window"). It now sits in the window's tab row, after the tabs, so it never covers chat lines.
- **Separate windows**: Guild, Whispers and Gains are placed again once the game has finished opening them (they could all end up on top of each other).
- Number boxes next to sliders: the slider follows what you type, and leaving the box keeps the value (no need to press Enter).
- Free UI layout: the extra windows (Guild, Whispers, Log) lose their side button bar (it only held the minimize button) and go down to the bottom (no room kept for an edit box they never show): more room for text.
- Free UI layout: side by side, the chat windows no longer overlap at their edges (their background, scroll bar, tabs and edit box now fit in their own place).
- **Free UI layout**: the Free UI addon can set up the chat for its layout: Chat at the bottom left, Guild, Whispers and Log in tabs or in windows side by side, depending on the screen. The chat goes back to its place after the game's Edit Mode.
- Characters are saved with their realm again (a first login could save them as "Name - ").

## Free Chat 0.2.0

- **Names in class colour inside messages**: players you know (guild, friends, group, people you target or who talk) are coloured by class when someone writes their name, names with a space included.
- **Name card on hover**: hover a player's name in chat to see their class and level, guild rank, guild note, the main they are an alt of (from a note like "Main: Name" or "Alt of Name"), and the last lines they said.
- **Whisper inbox**: whispers received while you fight or are away are summed up when you are back ("3 whispers while you were fighting: Megas Magisos (2), Cold"); click to open the Whispers tab.
- **[Whisper] on group searches**: posts like "LFM Deadmines need heal" in public channels get a [Whisper] link that opens a whisper to the poster with your class and level already typed.
- The setup wizard of Free Hub asks about the chat windows when it is installed (Free Chat then does not ask again).

## Free Chat 0.1.0

First version.

- **Gains in short lines**: loot (`+ [Linen Cloth] x3`), others' loot dimmed, money, currencies, XP with the mob's name and rested bonus, reputation up and down, skills, quest rewards. Works in every client language (built from the game's own message formats).
- **Session ledger**: a thin bar on top of the window that shows loot, with gold per hour, XP per hour, time to the next level, reputation gained and green-or-better items. Hover for details, right-click twice for a new session.
- **Reply bar**: the last people who whispered you, as buttons above the typing box, with unread counts. One click answers, even when the name has a space.
- **Up / Down** bring back what you sent, kept between sessions. Secure commands are never kept; during chat lockdown the game's own Alt+Up / Alt+Down stay in charge.
- **Clickable web addresses** (http, www, discord.gg, IP:port, e-mail) open a box to copy them. Item, spell and quest links show their tooltip on hover. Alt-click a name to invite, Ctrl-click to copy the full name.
- `/tt` and `/tf` whisper your target or focus (with an optional message).
- **Copy a chat window**: a small "C" button in the corner of the window under the mouse, or `/fchat copy`.
- **Mentions**: your name, your other characters' names and your own words are highlighted, with an optional sound and a short message on screen. Every mention is kept in a list (`/fchat mentions`).
- **Roll tracker**: `/roll` results in a small table, best first; rolls outside 1-100 are shown apart.
- **Cleaner chat**: empty system lines (sent by WoW Forever) are dropped; the same message from the same player within 30 seconds is shown once.
- **Ready-made chat windows**: Chat, Combat, Guild, Gains and Whispers, either as tabs of one window or as separate windows placed for your screen size. Asked once, or `/fchat setup`.
- Options in Free Hub (or `/fchat`), per-character profiles with export and import.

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
