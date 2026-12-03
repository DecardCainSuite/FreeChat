## Free Chat 0.3.0 (in progress, not published)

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
