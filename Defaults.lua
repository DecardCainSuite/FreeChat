-- Free Chat - settings shipped with the addon (Decard's choices). Used only for a new profile.
-- Everything here is a plain value: Core.lua fills in any key a profile is missing.

local ADDON, ns = ...

ns.DEFAULTS = {
    -- links
    urls = true,               -- web addresses, discord.gg, IP:port become clickable (opens a copy box)
    hoverTips = true,          -- hovering an item / spell / quest link shows its tooltip
    nameClicks = true,         -- Alt-click a name = invite, Ctrl-click = copy the full name

    -- cleaning
    dropEmptySystem = true,    -- Forever sends empty system lines: drop them
    spamThrottle = true,       -- same text from the same player within spamWindow seconds is shown once
    spamWindow = 30,
    spamTypes = { drunk = false, duel = false, spell = false },  -- repeats of these kinds shown once per spamWindow (off)

    -- gains (short lines in the Gains tab)
    gains = { loot = true, lootOthers = true, money = true, currency = true, xp = true, rep = true, skill = true, quest = true },
    ledger = true,             -- session bar on top of the window that shows loot
    ledgerWindow = "AUTO",     -- AUTO (the Gains window, else the one that shows loot) | a chat window's name

    -- mentions
    mentions = true,
    mentionWords = "",         -- extra words, comma separated (your name and character names are always included)
    mentionSound = true,
    mentionToast = true,

    -- rolls
    rolls = true,
    rollsAutoShow = true,      -- open the roll table on the first roll in a group
    itemRolls = true,          -- a window per item you can roll on (Need / Greed / Pass), opened by the game
    itemRollsHideNative = true, -- hide the game's own roll windows while the item windows are on
    itemRollsFolded = true,    -- the rolls of an item on one line; its arrow shows who rolled what

    -- typing box
    history = true,            -- Up / Down recall what you sent, kept between sessions
    historySize = 200,

    -- reply bar
    replyBar = true,
    replyChips = 3,

    -- names and whispers
    classColorsInText = true,  -- names of known players in class colour inside messages
    nameHover = true,          -- hovering a name shows class, level, guild rank, note, main and their last lines
    inbox = true,              -- sum up the whispers received while fighting or away
    lfgLinks = true,           -- [Whisper] after group-search messages in public channels

    -- windows
    windowLayout = "ASK",      -- ASK (the first time) | ALL (one window, tabs) | SPLIT (one window per kind)
    font = "ARIALN",

    -- look (0.4): the general settings; each chat window may override them in windows[<window name>]
    look = {
        skin = true,           -- false = the game's own look (nothing below is applied)
        bg = "VERRE",          -- BRAISE (graphite, fades out at rest) | VERRE (text only, glass on hover) | NONE
        idle = 0,              -- background opacity at rest, in % (BRAISE presets 35)
        hover = 50,            -- background opacity when the mouse is over the window or you type, in %
        combatHide = true,     -- in a fight: text only
        tabs = "HOVER",        -- ALWAYS | HOVER | NEVER
        badges = true,         -- unread counts on tabs, in the colour of the last message
        flashTabs = false,     -- a tab with unread lines pulses softly until it is opened (off)
        fontSize = 14,
        outline = "NONE",      -- LibFreeMedia outline keys (NONE = shadow)
        fade = 0,              -- seconds before old lines fade out; 0 = never
        strip = true,          -- separate windows on one row share one background with thin separators
        grips = "HOVER",       -- resize grips: HOVER | ALWAYS
        timestamp = true,      -- clickable time column is for later (layer B); this only keeps the setting
    },
    windows = {},              -- [window name] = { bg, idle, hover, fade, tabs, buttons, editbox, fontSize, strip }
    tabGroups = {},            -- [tab name] = list of message kinds it shows; empty = the built-in set (Windows.lua)

    -- buttons (0.4)
    buttons = {
        order = { "friends", "channels", "voice", "emote", "copy", "search", "settings", "bottom", "lock", "rolls", "mentions" },
        off = { voice = true, emote = true, lock = true, rolls = true, mentions = true },
        pos = "LEFT_OUT",      -- LEFT_OUT | LEFT_IN | RIGHT_OUT | RIGHT_IN | TABS | BOTTOM | FREE
        mode = "HOVER",        -- ALWAYS | HOVER | NEVER
        free = nil,            -- { x, y } from the bottom-left of the screen when pos = FREE
    },

    -- edit box (0.4)
    editbox = {
        skin = true,
        pos = "BELOW",         -- BELOW | ABOVE (over the tabs) | TOP (inside, under the tabs) | FREE | FOLLOW
        label = true,          -- channel name at the left of the box
        counter = true,        -- n / 255
        color = "BOTH",        -- channel colour on: BOTH | BORDER | LABEL | NONE
        height = 26,
        free = nil,            -- { x, y, w } when pos = FREE
    },

    -- text drawn by Free Chat (0.6, off by default): time column, short channel names, spacing, hidden addons
    display = {
        on = false,
        timeColumn = true,     -- aligned time column (replaces the game's timestamps while on)
        timeFormat = "%H:%M",
        clickTime = true,      -- click the time to copy the line
        channels = "SHORT",    -- NONE | NUMBER ([2]) | SHORT ([T], [G], [P]...)
        spacing = 2,           -- pixels between lines
        hideAddons = "",       -- lines printed by these addons are not shown (comma separated)
        savedTs = nil,         -- the game's timestamp setting, put back when the display is switched off
    },

    -- comfort (0.5)
    newPill = true,            -- "12 new" pill when you scrolled up
    wheelLines = 3,            -- lines per mouse wheel step (the game: 1)
    wheelJumps = true,         -- Shift+wheel = top / bottom, Ctrl+wheel = one page
    itemIcons = true,          -- small item icon before item links
    raidIcons = true,          -- {star}, {skull}, {rt1}... become icons in every channel
    nativeShort = true,        -- short channel names in the game's own windows: [T] [G] [S] [Y] [GU] (not when Free Chat draws the text)
    inviteLinks = true,        -- [Invite] after a whisper that asks for one
    inviteWords = "inv, invite, 1",
    sounds = { whisper = false, guild = false, officer = false, party = false, raid = false, instance = false },
    whisperTabs = false,       -- one tab per person who whispers you (the game's "new tab" mode)
    bubbleSize = 0,
    -- safety: features that open the edit box from addon code (reply bar, /tt, [Whisper], names in drawn text)
    safety = "AUTO",           -- SAFE | AUTO (full outside instances, safe inside) | FULL
    safetyNotice = true,       -- say it when auto mode switches            -- text size of chat bubbles (0 = the game's)
    aliases = "",              -- "fc = fchat, rl = reload": short slash commands
}
